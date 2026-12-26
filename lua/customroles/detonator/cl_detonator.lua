local hook = hook
local surface = surface
local table = table
local util = util

local AddHook = hook.Add
local TableInsert = table.insert

local client

-------------
-- CONVARS --
-------------

local detonator_plant_time = GetConVar("ttt_detonator_plant_time")
local detonator_plant_notify_delay_min = GetConVar("ttt_detonator_plant_notify_delay_min")
local detonator_plant_notify_delay_max = GetConVar("ttt_detonator_plant_notify_delay_max")
local detonator_plant_corpses = GetConVar("ttt_detonator_plant_corpses")
local detonator_early_detonate = GetConVar("ttt_detonator_early_detonate")
local hide_role = GetConVar("ttt_hide_role")

---------------
-- TARGET ID --
---------------

-- Show plant icon over all unplanted players
local function Detonator_TTTTargetIDPlayerTargetIcon(ply, cli, showJester)
    if cli:IsDetonator() and not ply:IsTraitorTeam() and not cli:GetNWBool("TTTDetonatorPlantComplete", false) and ply:GetNWInt("TTTDetonatorPlantStage", DETONATOR_UNPLANTED) < DETONATOR_PLANTED then
        return "plant", false, ROLE_COLORS_SPRITE[ROLE_DETONATOR], "down"
    end
end

-- Show "PLANTED" label on players who have been planted
local function Detonator_TTTTargetIDPlayerText(ent, cli, text, col, secondaryText)
    if GetRoundState() < ROUND_ACTIVE then return end
    if not IsPlayer(ent) and not IsRagdoll(ent) then return end
    if not cli:IsDetonator() then return end

    -- If this is a player, check their planted state
    if IsPlayer(ent) then
        local state = ent:GetNWInt("TTTDetonatorPlantStage", DETONATOR_UNPLANTED)
        if state ~= DETONATOR_PLANTED then return end
    -- Otherwise if this is a ragdoll we just need to check the flag on it directly
    elseif IsRagdoll(ent) and not ent:GetNWBool("TTTDetonatorPlanted", false) then
        return
    end

    local T = LANG.GetTranslation
    if text == nil then
        return T("dnrplant_planted"), ROLE_COLORS[ROLE_TRAITOR]
    end
    return text, col, T("dnrplant_planted"), ROLE_COLORS[ROLE_TRAITOR]
end

-- NOTE: ROLE_IS_TARGETID_OVERRIDDEN is not required since only secondary text is being changed and that is not tracked there

----------------
-- SCOREBOARD --
----------------

-- Show "PLANTED" label on the players who have been planted
local function Detonator_TTTScoreboardPlayerName(ply, cli, text)
    if GetRoundState() < ROUND_ACTIVE then return end
    if not cli:IsDetonator() then return end

    local state = ply:GetNWInt("TTTDetonatorPlantStage", DETONATOR_UNPLANTED)
    if state ~= DETONATOR_PLANTED then return end

    local T = LANG.GetTranslation
    return text .. " (" .. T("dnrplant_planted") .. ")"
end

ROLE_IS_SCOREBOARD_INFO_OVERRIDDEN[ROLE_DETONATOR] = function(ply, target)
    if not ply:IsDetonator() then return end
    if not IsPlayer(target) then return end

    local state = target:GetNWInt("TTTDetonatorPlantStage", DETONATOR_UNPLANTED)
    if state ~= DETONATOR_PLANTED then return end

    ------ name, role
    return true, false
end

--------------------
-- BODY SEARCHING --
--------------------

local function Detonator_TTTBodySearchPopulate(search, raw)
    local rag = Entity(raw.eidx)
    if not IsValid(rag) then return end

    local ply = CORPSE.GetPlayer(rag)
    if not IsPlayer(ply) then return end

    local state = ply:GetNWInt("TTTDetonatorPlantStage", DETONATOR_UNPLANTED)
    if state ~= DETONATOR_PLANTED then return end

    local plantTime = ply:GetNWInt("TTTDetonatorPlantTime", -1)
    if plantTime < 0 then return end

    local time = util.SimpleTime(CurTime() - plantTime, "%02i:%02i")
    local message = LANG.GetParamTranslation("detonator_body_planted", {time = time, adetonator = ROLE_STRINGS_EXT[ROLE_DETONATOR]})

    search["detonatorplant"] = {
        text = message,
        img = "vgui/ttt/icon_detonatorplant",
        text_icon = time,
        p = 10
    }
end

-------------
-- SCORING --
-------------

-- Register the scoring events for the detonator
AddHook("TTTSyncEventIDs", "Detonator_TTTSyncEventIDs", function()
    EVENT_DETONATORDETONATED = EVENTS_BY_ROLE[ROLE_DETONATOR]
    local detonator_icon = Material("icon16/asterisk_orange.png")
    local Event = CLSCORE.DeclareEventDisplay
    local PT = LANG.GetParamTranslation

    Event(EVENT_DETONATORDETONATED, {
        text = function(e)
            return PT("ev_dnrondetonate", {detonator = ROLE_STRINGS[ROLE_DETONATOR]})
        end,
        icon = function(e)
            return detonator_icon, "Detonated"
        end})
end)

net.Receive("TTT_DetonatorDetonated", function(len)
    CLSCORE:AddEvent({
        id = EVENT_DETONATORDETONATED
    })
end)

-----------------
-- PLANTING HUD --
-----------------

local function Detonator_HUDPaint()
    if not client then
        client = LocalPlayer()
    end

    if not IsValid(client) or client:IsSpec() or GetRoundState() ~= ROUND_ACTIVE then return end
    if not client:IsDetonator() then return end

    local target_sid64 = client:GetNWString("TTTDetonatorPlantTarget", "")
    if not target_sid64 or #target_sid64 == 0 then return end

    local target = player.GetBySteamID64(target_sid64)
    if not IsPlayer(target) then return end

    local state = target:GetNWInt("TTTDetonatorPlantStage", DETONATOR_UNPLANTED)
    if state == DETONATOR_UNPLANTED then return end

    local plant_time = detonator_plant_time:GetInt()
    local end_time = client:GetNWFloat("TTTDetonatorPlantStartTime", -1) + plant_time

    local x = ScrW() / 2.0
    local y = ScrH() / 2.0

    y = y + (y / 3)

    local w = 300
    local T = LANG.GetTranslation
    local PT = LANG.GetParamTranslation

    if state == DETONATOR_PLANTING_LOST then
        local color = Color(200 + math.sin(CurTime() * 32) * 50, 0, 0, 155)
        CRHUD:PaintProgressBar(x, y, w, color, T("dnrplant_failed"), 1)
    elseif state >= DETONATOR_PLANTING then
        if end_time < 0 then return end

        local placeholder = "dnrplant_planting"
        if not target:Alive() or target:IsSpec() then
            placeholder = "dnrplant_planting_corpse"
        end
        local text = PT(placeholder, {target = target:Nick()})
        local color = Color(0, 255, 0, 155)
        if state == DETONATOR_PLANTING_LOSING then
            color = Color(255, 255, 0, 155)
        end

        local progress = math.min(1, 1 - ((end_time - CurTime()) / plant_time))
        CRHUD:PaintProgressBar(x, y, w, color, text, progress)
    end
end

local function Detonator_TTTHUDInfoPaint(cli, label_left, label_top, active_labels)
    if detonator_early_detonate:GetBool() then return end
    if hide_role:GetBool() then return end

    if cli:IsDetonator() and cli:GetNWBool("TTTDetonatorPlantComplete", false) then
        surface.SetFont("TabLarge")
        surface.SetTextColor(255, 255, 255, 230)

        local text = LANG.GetTranslation("detonator_hud")
        local _, h = surface.GetTextSize(text)

        -- Move this up based on how many other labels there are
        label_top = label_top + (20 * #active_labels)

        surface.SetTextPos(label_left, ScrH() - label_top - h)
        surface.DrawText(text)

        -- Track that the label was added so others can position accurately
        TableInsert(active_labels, "detonator")
    end
end

local function Detonator_Weapon_TTTHUDInfoPaint(cli, label_left, label_top, active_labels)
    local detonator = cli:GetWeapon("weapon_dnr_detonator")
    if not IsValid(detonator) then return end
    if not detonator:GetOnDeath() then return end

    surface.SetFont("TabLarge")
    surface.SetTextColor(255, 255, 255, 230)

    local text = LANG.GetTranslation("detonator_ondeath_hud")
    local _, h = surface.GetTextSize(text)

    -- Move this up based on how many other labels there are
    label_top = label_top + (20 * #active_labels)

    surface.SetTextPos(label_left, ScrH() - label_top - h)
    surface.DrawText(text)

    -- Track that the label was added so others can position accurately
    TableInsert(active_labels, "detonator_weapon")
end

--------------
-- TUTORIAL --
--------------


AddHook("TTTTutorialRoleText", "Detonator_TTTTutorialRoleText", function(role, titleLabel)
    if role == ROLE_DETONATOR then
        local roleColor = ROLE_COLORS[ROLE_TRAITOR]
        local html = "The " .. ROLE_STRINGS[ROLE_DETONATOR] .. " is a member of the <span style='color: rgb(" .. roleColor.r .. ", " .. roleColor.g .. ", " .. roleColor.b .. ")'>" .. LANG.GetTranslation("traitor") .. " team</span> whose goal is to help their team win by any means necessary."

        html = html .. "<span style='display: block; margin-top: 10px;'>To help accomplish this, they can <span style='color: rgb(" .. roleColor.r .. ", " .. roleColor.g .. ", " .. roleColor.b .. ")'>plant bombs on players</span> by standing near them.</span>"

        local early_detonate = detonator_early_detonate:GetBool()
        if early_detonate then
            html = html .. "<span style='display: block; margin-top: 10px;'>They can use their detonator to <span style='color: rgb(" .. roleColor.r .. ", " .. roleColor.g .. ", " .. roleColor.b .. ")'>explode</span> all the planted players at any time. The detonator can only be used once, though, so plan accordingly.</span>"
        else
            html = html .. "<span style='display: block; margin-top: 10px;'>Once every enemy player has had a bomb planted on them, they can use their detonator to <span style='color: rgb(" .. roleColor.r .. ", " .. roleColor.g .. ", " .. roleColor.b .. ")'>explode</span> all the planted players.</span>"
        end

        -- Show a warning about the notification delay if its enabled
        local delay_min = detonator_plant_notify_delay_min:GetInt()
        local delay_max = detonator_plant_notify_delay_max:GetInt()
        if delay_min > delay_max then
            delay_min = delay_max
        end

        if delay_min > 0 then
            html = html .. "<span style='display: block; margin-top: 10px;'>Be careful though! Players <span style='color: rgb(" .. roleColor.r .. ", " .. roleColor.g .. ", " .. roleColor.b .. ")'>are notified that a bomb was planted on them</span> after a short delay. Be sure to be sneaky or blend in with other players to disguise that you are the " .. ROLE_STRINGS[ROLE_DETONATOR] .. ".</span>"
        end

        if detonator_plant_corpses:GetBool() then
            html = html .. "<span style='display: block; margin-top: 10px;'>You can also <span style='color: rgb(" .. roleColor.r .. ", " .. roleColor.g .. ", " .. roleColor.b .. ")'>plant bombs on player corpses</span>"
            if not early_detonate then
                html = html .. ", but they are not required to activate your detonator"
            end
            html = html .. ".</span>"
        end

        return html
    end
end)

------------------
-- REGISTRATION --
------------------

ROLE_REGISTERED_HOOKS[ROLE_DETONATOR] = {
    ["HUDPaint"] = Detonator_HUDPaint,
    ["TTTBodySearchPopulate"] = Detonator_TTTBodySearchPopulate,
    ["TTTHUDInfoPaint"] = {
        ["Detonator_Detonator_TTTHUDInfoPaint"] = Detonator_Weapon_TTTHUDInfoPaint,
        ["Detonator_TTTHUDInfoPaint"] = Detonator_TTTHUDInfoPaint
    },
    ["TTTScoreboardPlayerName"] = Detonator_TTTScoreboardPlayerName,
    ["TTTTargetIDPlayerTargetIcon"] = Detonator_TTTTargetIDPlayerTargetIcon,
    ["TTTTargetIDPlayerText"] = Detonator_TTTTargetIDPlayerText
}