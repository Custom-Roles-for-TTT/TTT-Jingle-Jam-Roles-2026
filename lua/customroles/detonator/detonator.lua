AddCSLuaFile()

local ents = ents
local hook = hook
local ipairs = ipairs
local math = math
local player = player
local timer = timer

local AddHook = hook.Add
local FindEntsByClass = ents.FindByClass
local PlayerIterator = player.Iterator
local MathRandom = math.random

-------------
-- CONVARS --
-------------

local detonator_plant_float_time = CreateConVar("ttt_detonator_plant_float_time", "3", FCVAR_NONE, "The amount of time (in seconds) it takes for the detonator to lose their target after getting out of range", 0, 60)
local detonator_plant_cooldown = CreateConVar("ttt_detonator_plant_cooldown", "3", FCVAR_NONE, "The amount of time (in seconds) the detonator's bomb planting goes on cooldown for after they lose their target", 0, 60)
local detonator_plant_require_los = CreateConVar("ttt_detonator_plant_require_los", "1")
local detonator_plant_distance = CreateConVar("ttt_detonator_plant_distance", "250", FCVAR_NONE, "The maximum distance away the bomb planting target can be", 50, 1000)
local detonator_beep_delay = CreateConVar("ttt_detonator_beep_delay", "5", FCVAR_NONE, "How often (in seconds) someone who has a bomb planted on them should beep", 0, 60)

local detonator_plant_time = GetConVar("ttt_detonator_plant_time")
local detonator_plant_notify_delay_min = GetConVar("ttt_detonator_plant_notify_delay_min")
local detonator_plant_notify_delay_max = GetConVar("ttt_detonator_plant_notify_delay_max")
local detonator_plant_corpses = GetConVar("ttt_detonator_plant_corpses")

----------------
-- INITIALIZE --
----------------

AddHook("Initialize", "Detonator_Initialize", function()
    EVENT_DETONATORDETONATED = GenerateNewEventID(ROLE_DETONATOR)
end)

---------------------
-- PLAYER PLANTING --
---------------------

local function FindDetonatorTarget(detonator, plantDistanceSqr)
    local closest_ply
    local closest_ply_dist = -1
    local planted_count = 0
    local alive_count = 0
    local plant_require_los = detonator_plant_require_los:GetBool()
    for _, p in PlayerIterator() do
        if p == detonator then continue end
        if not p:Alive() or p:IsSpec() then continue end
        if p:IsTraitorTeam() then continue end

        alive_count = alive_count + 1
        local plant_stage = p:GetNWInt("TTTDetonatorPlantStage", DETONATOR_UNPLANTED)
        if plant_stage == DETONATOR_PLANTED then
            planted_count = planted_count + 1
        end
        if plant_stage ~= DETONATOR_UNPLANTED then continue end

        local distance = p:GetPos():DistToSqr(detonator:GetPos())
        if distance < plantDistanceSqr and (closest_ply_dist == -1 or distance < closest_ply_dist) then
            if plant_require_los and not detonator:IsLineOfSightClear(p) then continue end
            closest_ply_dist = distance
            closest_ply = p
        end
    end

    -- If we didn't find a player, find the closest ragdoll belonging to a dead player instead
    if not IsPlayer(closest_ply) and detonator_plant_corpses:GetBool() then
        for _, rag in ipairs(FindEntsByClass("prop_ragdoll")) do
            if rag:GetNWBool("TTTDetonatorPlanted", false) then continue end

            local p = CORPSE.GetPlayer(rag)
            if p == detonator then continue end
            if not IsPlayer(p) or p:Alive() or not p:IsSpec() then continue end
            if p:IsTraitorTeam() then continue end

            local plant_stage = p:GetNWInt("TTTDetonatorPlantStage", DETONATOR_UNPLANTED)
            if plant_stage ~= DETONATOR_UNPLANTED then continue end

            local distance = rag:GetPos():DistToSqr(detonator:GetPos())
            if distance < plantDistanceSqr and (closest_ply_dist == -1 or distance < closest_ply_dist) then
                if plant_require_los and not detonator:IsLineOfSightClear(rag) then continue end
                closest_ply_dist = distance
                closest_ply = p
            end
        end
    end

    if IsPlayer(closest_ply) then
        detonator:SetNWString("TTTDetonatorPlantTarget", closest_ply:SteamID64())
    end

    -- Return whether we've planted all living players (except ourselves and our allies)
    return alive_count == planted_count
end

local detonator_early_detonate
local function Detonator_Plant_Think()
    -- Make sure we have this cached when it's available
    if not detonator_early_detonate then
        detonator_early_detonate = GetConVar("ttt_detonator_early_detonate")
    end
    local early_detonate = detonator_early_detonate and detonator_early_detonate:GetBool() or false
    local plant_time = detonator_plant_time:GetInt()
    local plant_distance = detonator_plant_distance:GetFloat()
    local plant_notify_delay_min = detonator_plant_notify_delay_min:GetInt()
    local plant_notify_delay_max = detonator_plant_notify_delay_max:GetInt()
    local plant_float_time = detonator_plant_float_time:GetInt()
    local plant_cooldown = detonator_plant_cooldown:GetInt()
    local plant_require_los = detonator_plant_require_los:GetBool()
    if plant_notify_delay_min > plant_notify_delay_max then
        plant_notify_delay_min = plant_notify_delay_max
    end

    -- Use the square distance because vec:DistToSqr(vec) is more efficient than vec:Distance(vec)
    local plantDistanceSqr = plant_distance * plant_distance

    for _, p in PlayerIterator() do
        if not p:IsActiveDetonator() then continue end
        if p.TTTDetonatorPlantDisabled then continue end
        if p:GetNWBool("TTTDetonatorPlantComplete", false) then continue end

        local start_time = p:GetNWFloat("TTTDetonatorPlantStartTime", -1)
        local target_sid64 = p:GetNWString("TTTDetonatorPlantTarget", "")
        local target = player.GetBySteamID64(target_sid64)

        -- If this role has their ability disabled, clear any set tracking variables and continue
        -- Clearing the state is required to get the progress bar to disappear if they were
        -- actively planting when it begins
        if p:IsRoleAbilityDisabled() then
            -- Only set these if they have a value to remove
            if start_time ~= -1 then
                p:SetNWFloat("TTTDetonatorPlantStartTime", -1)
                p:SetNWFloat("TTTDetonatorPlantLostTime", -1)
            end

            if #target_sid64 > 0 then
                p:SetNWString("TTTDetonatorPlantTarget", "")
                if IsPlayer(target) then
                    target:SetNWInt("TTTDetonatorPlantStage", DETONATOR_UNPLANTED)
                    target:SetNWInt("TTTDetonatorPlantTime", -1)
                end
            end
            -- Use a server-side property to track this so we can short-circuit the processing loop and prevent repeated hook calls
            p.TTTDetonatorPlantDisabled = true
            continue
        end

        if not IsPlayer(target) then
            local complete = FindDetonatorTarget(p, plantDistanceSqr)
            if complete then
                p:SetNWBool("TTTDetonatorPlantComplete", true)

                local message = "You've planted bombs on everyone."
                if not early_detonate then
                    message = message .. " Your detonator is now active!"
                end
                p:QueueMessage(MSG_PRINTBOTH, message)
            end
            continue
        end

        local stage = target:GetNWInt("TTTDetonatorPlantStage", DETONATOR_UNPLANTED)

        local target_pos = target:GetPos()
        local target_dead = not target:Alive() or target:IsSpec()
        local target_rag = nil
        local los_ent = target
        -- If the target is dead, use their ragdoll instead
        if target_dead then
            if detonator_plant_corpses:GetBool() then
                target_rag = target.server_ragdoll or target:GetRagdollEntity()
                if not IsValid(target_rag) then continue end

                target_pos = target_rag:GetPos()
                los_ent = target_rag
            else
                if stage ~= DETONATOR_PLANTING_LOST and plant_cooldown > 0 then
                    target:SetNWInt("TTTDetonatorPlantStage", DETONATOR_PLANTING_LOST)
                    -- Wait for the cooldown after losing before resetting
                    p:SetNWFloat("TTTDetonatorPlantStartTime", CurTime() + plant_cooldown)
                elseif CurTime() > start_time or plant_cooldown == 0 then
                    -- After the buffer time has passed, reset the variables for both the target and the detonator
                    p:SetNWString("TTTDetonatorPlantTarget", "")
                    p:SetNWFloat("TTTDetonatorPlantStartTime", -1)
                    target:SetNWInt("TTTDetonatorPlantStage", DETONATOR_UNPLANTED)
                end
                continue
            end
        end

        local distance = target_pos:DistToSqr(p:GetPos())
        if stage == DETONATOR_UNPLANTED then
            p:SetNWFloat("TTTDetonatorPlantStartTime", CurTime())
            target:SetNWInt("TTTDetonatorPlantStage", DETONATOR_PLANTING)
        elseif stage == DETONATOR_PLANTING then
            if distance > plantDistanceSqr or (plant_require_los and not p:IsLineOfSightClear(los_ent)) then
                target:SetNWInt("TTTDetonatorPlantStage", DETONATOR_PLANTING_LOSING)
                p:SetNWFloat("TTTDetonatorPlantLostTime", CurTime() + plant_float_time)
            end
        elseif stage == DETONATOR_PLANTING_LOSING then
            if CurTime() > p:GetNWFloat("TTTDetonatorPlantLostTime", -1) then
                if plant_cooldown > 0 then
                    target:SetNWInt("TTTDetonatorPlantStage", DETONATOR_PLANTING_LOST)
                    -- Wait for the cooldown after losing before resetting
                    p:SetNWFloat("TTTDetonatorPlantStartTime", CurTime() + plant_cooldown)
                else
                    p:SetNWString("TTTDetonatorPlantTarget", "")
                    p:SetNWFloat("TTTDetonatorPlantStartTime", -1)
                    target:SetNWInt("TTTDetonatorPlantStage", DETONATOR_UNPLANTED)
                end
            else
                if distance <= plantDistanceSqr and (not plant_require_los or p:IsLineOfSightClear(los_ent)) then
                    target:SetNWInt("TTTDetonatorPlantStage", DETONATOR_PLANTING)
                    p:SetNWFloat("TTTDetonatorPlantLostTime", -1)
                end
            end
        elseif stage == DETONATOR_PLANTING_LOST then
            if CurTime() > start_time then
                p:SetNWString("TTTDetonatorPlantTarget", "")
                p:SetNWFloat("TTTDetonatorPlantStartTime", -1)
                target:SetNWInt("TTTDetonatorPlantStage", DETONATOR_UNPLANTED)
            end
        end

        -- If we're done planting, mark the target and reset the detonator state
        if (stage == DETONATOR_PLANTING or stage == DETONATOR_PLANTING_LOSING) and CurTime() - start_time > plant_time then
            target:SetNWInt("TTTDetonatorPlantStage", DETONATOR_PLANTED)
            target:SetNWInt("TTTDetonatorPlantTime", CurTime())
            if IsValid(target_rag) then
                target_rag:SetNWBool("TTTDetonatorPlanted", true)
            end
            p:SetNWFloat("TTTDetonatorPlantStartTime", -1)
            p:SetNWString("TTTDetonatorPlantTarget", "")

            -- Send message (after a random delay) that this player has had a bomb planted on them, but only if it's enabled
            if plant_notify_delay_min > 0 then
                local delay = MathRandom(plant_notify_delay_min, plant_notify_delay_max)
                timer.Create("TTTDetonatorNotifyDelay_" .. target_sid64, delay, 1, function()
                    if not IsPlayer(target) then return end
                    if not target:Alive() or target:IsSpec() then return end

                    local message = "The " .. ROLE_STRINGS[ROLE_DETONATOR] .. " has planted a bomb on you"
                    if target_dead then
                        message = message .. "r corpse"
                    end
                    message = message .. "!"
                    target:QueueMessage(MSG_PRINTBOTH, message)
                end)
            end
        end
    end
end

local beep = Sound("weapons/c4/c4_beep1.wav")
local function Detonator_TTTPlayerAliveThink(ply)
    local beep_delay = detonator_beep_delay:GetInt()
    if beep_delay <= 0 then return end
    if ply.TTTDetonatorNextBeep and ply.TTTDetonatorNextBeep > CurTime() then return end

    local pos
    if ply:GetNWInt("TTTDetonatorPlantStage", DETONATOR_UNPLANTED) == DETONATOR_PLANTED then
        pos = ply:GetPos()
    else
         local rag = ply.server_ragdoll or ply:GetRagdollEntity()
         if IsValid(rag) and rag:GetNWBool("TTTDetonatorPlanted", false) then
            pos = rag:GetPos()
         end
    end

    if not pos then return end

    ply.TTTDetonatorNextBeep = CurTime() + beep_delay
    sound.Play(beep, pos, 100, 100, 1)
end

local function Detonator_TTTOnRoleAbilityEnabled(ply)
    if not IsPlayer(ply) or not ply:IsDetonator() then return end
    ply.TTTDetonatorPlantDisabled = false
end

AddHook("TTTPlayerRoleChanged", "Detonator_ClearNotifications_TTTPlayerRoleChanged", function(ply, oldRole, newRole)
    if not ply:Alive() or ply:IsSpec() then return end

    -- If we no longer have an detonator, clear any notification delays that remain
    if oldRole == ROLE_DETONATOR and oldRole ~= newRole then
        for _, v in PlayerIterator() do
            timer.Remove("TTTDetonatorNotifyDelay_" .. v:SteamID64())
        end
    end
end)

local function Detonator_TTTPlayerSpawnForRound(ply, dead_only)
    if dead_only and ply:Alive() and not ply:IsSpec() then return end

    -- Player is respawning that has not been planted
    if ply:GetNWInt("TTTDetonatorPlantStage", DETONATOR_UNPLANTED) == DETONATOR_UNPLANTED then
        local message = "You've detected a new target player! Plant a bomb on them!"
        -- Reset any detonator who has been flagged as "complete"
        for _, p in PlayerIterator() do
            if not p:IsDetonator() then continue end
            -- Don't reset the flag on a player that already used their detonator
            if not p:HasWeapon("weapon_dnr_detonator") then continue end

            if p:GetNWBool("TTTDetonatorPlantComplete", false) then
                p:SetNWBool("TTTDetonatorPlantComplete", false)

                -- Let the detonator know they have more work to do
                if p:IsActive() then
                    p:QueueMessage(MSG_PRINTBOTH, message)
                end
            end
        end
    end
end

-------------
-- CLEANUP --
-------------

AddHook("TTTPrepareRound", "Detonator_TTTPrepareRound", function()
    for _, v in PlayerIterator() do
        v.TTTDetonatorPlantDisabled = nil
        v.TTTDetonatorLastBeep = nil
        v:SetNWInt("TTTDetonatorPlantStage", DETONATOR_UNPLANTED)
        v:SetNWInt("TTTDetonatorPlantTime", -1)
        v:SetNWString("TTTDetonatorPlantTarget", "")
        v:SetNWFloat("TTTDetonatorPlantStartTime", -1)
        v:SetNWFloat("TTTDetonatorPlantLostTime", -1)
        v:SetNWBool("TTTDetonatorPlantComplete", false)
        timer.Remove("TTTDetonatorNotifyDelay_" .. v:SteamID64())
    end
end)

------------------
-- REGISTRATION --
------------------

ROLE_REGISTERED_HOOKS[ROLE_DETONATOR] = {
    ["Think"] = Detonator_Plant_Think,
    ["TTTPlayerAliveThink"] = Detonator_TTTPlayerAliveThink,
    ["TTTOnRoleAbilityEnabled"] = Detonator_TTTOnRoleAbilityEnabled,
    ["TTTPlayerSpawnForRound"] = Detonator_TTTPlayerSpawnForRound
}