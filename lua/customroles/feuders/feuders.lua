local hook = hook
local math = math
local player = player
local table = table
local timer = timer

local AddHook = hook.Add
local TableInsert = table.insert
local PlayerIterator = player.Iterator

-------------
-- CONVARS --
-------------

local feuders_spawn_chance = CreateConVar("ttt_feuders_spawn_chance", "0.1", FCVAR_REPLICATED)
local feuders_min_players = CreateConVar("ttt_feuders_min_players", "0", FCVAR_REPLICATED)

local feuders_enabled = GetConVar("ttt_feuders_enabled")

----------------
-- INITIALIZE --
----------------

AddHook("Initialize", "Feuders_Initialize", function()
    EVENT_FEUDERCHANGED = GenerateNewEventID(ROLE_HATFIELD)
    EVENTS_BY_ROLE[ROLE_MCCOY] = EVENTS_BY_ROLE[ROLE_HATFIELD]
end)

-------------------
-- ROLE SPAWNING --
-------------------

AddHook("TTTSelectRoles", "Feuders_TTTSelectRoles", function()
    local players = {}
    local choices = {}
    local innocents = {}
    local traitors = {}
    local specialInnocents = {}
    local specialTraitors = {}

    for _, p in PlayerIterator() do
        if IsValid(p) and not p:IsSpec() then
            TableInsert(players, p)
            if p:GetRole() == ROLE_NONE then
                TableInsert(choices, p)
            elseif p:IsInnocent() then
                TableInsert(innocents, p)
            elseif p:IsTraitor() then
                TableInsert(traitors, p)
            elseif p:IsInnocentTeam() and not p:IsDetectiveTeam() then
                TableInsert(specialInnocents, p)
            elseif p:IsTraitorTeam() then
                TableInsert(specialTraitors, p)
            end
        end
    end

    local forcedHatfield = false
    local forcedMcCoy = false

    for _, p in PlayerIterator() do
        local forcedRole = p:GetForcedRole()
        if forcedRole and table.HasValue(choices, p) then
            table.RemoveByValue(choices, p)
        end

        if forcedRole == ROLE_HATFIELD or p:IsHatfield() then
            forcedHatfield = true
        elseif forcedRole == ROLE_MCCOY or p:IsMcCoy() then
            forcedMcCoy = true
        end
    end

    -- If both feuders have been forced we can stop here
    if forcedHatfield and forcedMcCoy then return
    -- If neither feuder has been forced then we spawn them as normal
    elseif not forcedHatfield and not forcedMcCoy then
        if not feuders_enabled:GetBool() then return end
        if math.random() > feuders_spawn_chance:GetFloat() then return end
        if feuders_min_players:GetInt() ~= 0 and #players < feuders_min_players:GetInt() then return end
        if #choices < 2 then return end

        table.Shuffle(choices)
        choices[1]:SetRole(ROLE_HATFIELD)
        choices[2]:SetRole(ROLE_MCCOY)
    -- If only one feuder has been forced then we should try to spawn the other prioritizing unassigned players, then vanilla roles, then special roles
    else
        if forcedHatfield then
            if #choices > 0 then
                table.Shuffle(choices)
                choices[1]:SetRole(ROLE_MCCOY)
            elseif #traitors > 0 then
                table.Shuffle(traitors)
                traitors[1]:SetRole(ROLE_MCCOY)
            elseif #specialTraitors > 0 then
                table.Shuffle(specialTraitors)
                specialTraitors[1]:SetRole(ROLE_MCCOY)
            end
        else
            if #choices > 0 then
                table.Shuffle(choices)
                choices[1]:SetRole(ROLE_HATFIELD)
            elseif #innocents > 0 then
                table.Shuffle(innocents)
                innocents[1]:SetRole(ROLE_HATFIELD)
            elseif #specialInnocents > 0 then
                table.Shuffle(specialInnocents)
                specialInnocents[1]:SetRole(ROLE_HATFIELD)
            end
        end
    end
end)

AddHook("TTTBeginRound", "Feuders_TTTBeginRound", function()
    -- Delay this a frame so other hooks have a chance to change roles first
    timer.Simple(0, function()
        local hatfields = {}
        local mcCoys = {}
        for _, p in PlayerIterator() do
            if p:IsHatfield() then
                TableInsert(hatfields, p)
            elseif p:IsMcCoy() then
                TableInsert(mcCoys, p)
            end
        end

        -- If we don't have at least one of each feuder at the start of the round, change them to regular innocents and traitors
        if #hatfields == 0 or #mcCoys == 0 then
            for _, p in ipairs(hatfields) do
                p:SetRole(ROLE_INNOCENT)
            end
            for _, p in ipairs(mcCoys) do
                p:SetRole(ROLE_TRAITOR)
            end
            SendFullStateUpdate()
            return
        end

        local message

        if #hatfields == 1 then
            message = hatfields[1]:Nick() .. " is a dirty " .. ROLE_STRINGS[ROLE_HATFIELD] .. "."
        else
            message = "There are multiple " .. ROLE_STRINGS_PLURAL[ROLE_HATFIELD] .. "! They are " .. util.FormattedList(hatfields, function(ply) return ply:Nick() end) .. "."
        end
        for _, p in ipairs(mcCoys) do
            p:QueueMessage(MSG_PRINTBOTH, message)
            if #mcCoys >= 2 then
                local fellowMcCoys = table.Copy(mcCoys)
                table.RemoveByValue(fellowMcCoys, p)
                if #fellowMcCoys == 1 then
                    message = fellowMcCoys[1]:Nick() .. " is a fellow " .. ROLE_STRINGS[ROLE_MCCOY] .. "!"
                else
                    message = util.FormattedList(fellowMcCoys, function(ply) return ply:Nick() end) .. " are fellow " .. ROLE_STRINGS_PLURAL[ROLE_MCCOY] .. "!"
                end
                p:QueueMessage(MSG_PRINTBOTH, message)
            end
        end

        if #mcCoys == 1 then
            message = mcCoys[1]:Nick() .. " is a rotten " .. ROLE_STRINGS[ROLE_MCCOY] .. "."
        else
            message = "There are multiple " .. ROLE_STRINGS_PLURAL[ROLE_MCCOY] .. "! They are " .. util.FormattedList(mcCoys, function(ply) return ply:Nick() end) .. "."
        end
        for _, p in ipairs(hatfields) do
            p:QueueMessage(MSG_PRINTBOTH, message)
            if #hatfields >= 2 then
                local fellowHatfields = table.Copy(hatfields)
                table.RemoveByValue(fellowHatfields, p)
                if #fellowHatfields == 1 then
                    message = fellowHatfields[1]:Nick() .. " is a fellow " .. ROLE_STRINGS[ROLE_HATFIELD] .. "!"
                else
                    message = util.FormattedList(fellowHatfields, function(ply) return ply:Nick() end) .. " are fellow " .. ROLE_STRINGS_PLURAL[ROLE_HATFIELD] .. "!"
                end
                p:QueueMessage(MSG_PRINTBOTH, message)
            end
        end
    end)
end)

------------------
-- DEATH CHECKS --
------------------

local function Feuders_PlayerDeath(victim, infl, attacker)
    if GetRoundState() ~= ROUND_ACTIVE then return end

    -- If they have changed teams
    if not INDEPENDENT_ROLES[ROLE_HATFIELD] or not INDEPENDENT_ROLES[ROLE_MCCOY] then return end
    -- Or remained independent but with new allies, then they've already been activated
    if ROLE_ALLIED_ROLES[ROLE_HATFIELD] or ROLE_ALLIED_ROLES[ROLE_MCCOY] then return end

    if not IsPlayer(victim) then return end
    if not victim:IsFeuder() then return end
    if not IsPlayer(attacker) then return end

    -- When a feuder is killed, the opposite role changes to the team of the role that killed them
    local targetRole
    if victim:IsHatfield() then
        targetRole = ROLE_MCCOY
    else
        targetRole = ROLE_HATFIELD
    end

    for _, p in PlayerIterator() do
        if not p:IsRole(targetRole) then continue end
        -- Shouldn't be possible, but just in case
        if p == attacker then continue end

        SetFeuderTeam(p, attacker:GetRole())
        p:QueueMessage(MSG_PRINTBOTH, attacker:Nick() .. " has killed that DARN " .. victim:Nick() .. ", so you've joined their team!")
        p:QueueMessage(MSG_PRINTBOTH, "Time to start passin' out weapons from yer stash")
    end

    attacker:QueueMessage(MSG_PRINTBOTH, "You killed " .. ROLE_STRINGS_EXT[victim:GetRole()] .. " so the " .. ROLE_STRINGS[targetRole] .. " has joined your team!")
end

------------------------
-- ROLE CHANGE CHECKS --
------------------------

AddHook("TTTPlayerRoleChanged", "Feuders_TTTPlayerRoleChanged", function(ply, oldRole, newRole)
    -- If someone changes to a feuder after the round starts, handle that specific case
    if GetRoundState() == ROUND_ACTIVE and (newRole == ROLE_HATFIELD or newRole == ROLE_MCCOY) then
        local hatfields = {}
        local mcCoys = {}
        local otherFeuders = {}
        for _, p in PlayerIterator() do
            if not p:IsActiveFeuder() then continue end

            if p ~= ply then
                TableInsert(otherFeuders, p)
            end

            if p:IsHatfield() then
                TableInsert(hatfields, p)
            elseif p:IsMcCoy() then
                TableInsert(mcCoys, p)
            end
        end

        -- If we don't have both kinds of feuder, change this player
        -- to a vanilla role on different teams
        if #hatfields == 0 or #mcCoys == 0 then
            local role
            if newRole == ROLE_HATFIELD then
                role = ROLE_INNOCENT
            else
                role = ROLE_TRAITOR
            end
            ply:SetRole(role)
            SendFullStateUpdate()
            return
        end

        -- Remove this player so we don't tell them about themselves
        table.RemoveByValue(hatfields, ply)
        table.RemoveByValue(mcCoys, ply)

        -- Otherwise let everyone know about the new feuder
        local message = "You have a new " .. ROLE_STRINGS[ply:GetRole()] .. ", " .. ply:Nick() .. "!"
        for _, p in ipairs(otherFeuders) do
            p:QueueMessage(MSG_PRINTBOTH, message)
        end

        -- And let the new feuder know about their feuders
        if #hatfields > 0 then
            if #hatfields == 1 then
                message = hatfields[1]:Nick() .. " is a dirty " .. ROLE_STRINGS[ROLE_HATFIELD] .. "."
            else
                message = "There are multiple " .. ROLE_STRINGS_PLURAL[ROLE_HATFIELD] .. "! They are " .. util.FormattedList(hatfields, function(p) return p:Nick() end) .. "."
            end
            ply:QueueMessage(MSG_PRINTBOTH, message)
        end

        if #mcCoys > 0 then
            if #mcCoys == 1 then
                message = mcCoys[1]:Nick() .. " is a rotten " .. ROLE_STRINGS[ROLE_MCCOY] .. "."
            else
                message = "There are multiple " .. ROLE_STRINGS_PLURAL[ROLE_MCCOY] .. "! They are " .. util.FormattedList(mcCoys, function(p) return p:Nick() end) .. "."
            end
            ply:QueueMessage(MSG_PRINTBOTH, message)
        end
        return
    end
end)

---------------------
-- DAMAGE BLOCKING --
---------------------

local function Feuders_EntityTakeDamage(target, dmginfo)
    if not IsPlayer(target) then return end
    if not target:IsFeuder() then return end

    local att = dmginfo:GetAttacker()
    if not IsPlayer(att) then return end

    if att:IsFeuder() then
        dmginfo:ScaleDamage(0)
        dmginfo:SetDamage(0)
        return
    end
end

----------------
-- HITMARKERS --
----------------

local function Feuders_TTTDrawHitMarker(victim, dmginfo)
    local att = dmginfo:GetAttacker()
    if not IsPlayer(att) or not IsPlayer(victim) then return end

    if att:IsFeuder() and victim:IsFeuder() then
        return true, false, true, false
    end
end

-------------------
-- ROLE FEATURES --
-------------------

local function Feuder_TTTCanOrderEquipment(ply, id, is_item)
    if ply:IsFeuder() then
        -- Create crate
        local crate = ents.Create("ttt_feuder_crate")
        if not crate:IsValid() then return false end

        -- Technically need to check if the feuder is actually allowed to buy the item here before loading it but this will only matter if people specifically try to break the role with console commands
        ply:AddCredits(-1)
        ply:AddBought(id)

        local ang = ply:EyeAngles()
        crate:SetPos(ply:GetShootPos() + ang:Forward() * 50 + ang:Right() * 1 - ang:Up() * 1)
        crate:SetItem(id)
        crate:SetPlacer(ply)
        crate:Spawn()

        return false
    end
end

local blockedEvents = {
    ["blackmarket"] = "makes their role unusable",
    ["future"] = "can't consistently work with the dynamic shop events"
}
local function Feuder_TTTRandomatCanEventRun(event)
    if not blockedEvents[event.Id] then return end

    for _, ply in PlayerIterator() do
        if ply:IsFeuder() then
            return false, "There is " .. ROLE_STRINGS_EXT[ply:GetRole()] .. " in the round and this event " .. blockedEvents[event.Id]
        end
    end
end

-------------
-- CLEANUP --
-------------

AddHook("TTTPrepareRound", "Feuder_PrepareRound", function()
    for _, v in PlayerIterator() do
        v:SetNWBool("TTTFeuderLooted", false)
    end
end)

------------------
-- REGISTRATION --
------------------

local hooks = {
    ["EntityTakeDamage"] = Feuders_EntityTakeDamage,
    ["PlayerDeath"] = Feuders_PlayerDeath,
    ["TTTCanOrderEquipment"] = Feuder_TTTCanOrderEquipment,
    ["TTTDrawHitMarker"] = Feuders_TTTDrawHitMarker,
    ["TTTRandomatCanEventRun"] = Feuder_TTTRandomatCanEventRun
}

ROLE_REGISTERED_HOOKS[ROLE_HATFIELD] = hooks
ROLE_REGISTERED_HOOKS[ROLE_MCCOY] = hooks