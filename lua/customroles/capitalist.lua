AddCSLuaFile()

local hook = hook
local net = net
local player = player
local table = table

local AddHook = hook.Add
local PlayerIterator = player.Iterator
local TableInsert = table.insert

local ROLE = {}

ROLE.nameraw = "capitalist"
ROLE.name = "Capitalist"
ROLE.nameplural = "Capitalists"
ROLE.nameext = "a Capitalist"
ROLE.nameshort = "cap"

ROLE.desc = [[You are {role}! You cause shop prices
to double! But if someone were to slip
you a little money... maybe that
would change for them.]]
ROLE.shortdesc = "Causes inflated shop prices, unless they are bribed"

ROLE.team = ROLE_TEAM_INDEPENDENT

ROLE.shop = {"weapon_doc_cure", "weapon_ttt_health_station", "weapon_ttt_medkit"}

ROLE.haspassivewin = true
ROLE.startingcredits = 1

ROLE.convars = {
    {
        cvar = "ttt_capitalist_warn",
        type = ROLE_CONVAR_TYPE_BOOL
    }
}

ROLE.translations = {
    ["english"] = {
        ["capitalist_bribe_name"] = "Bribe",
        ["capitalist_bribe_tooltip"] = "Bribe {capitalist} to lower shop prices",
        ["capitalist_bribe_menutitle"] = "Bribe {capitalist}",
        ["capitalist_bribe_no_credits"] = "No credits available for bribe",
        ["capitalist_bribe_message"] = "Send a bribe to the {capitalist} to lower the equipment shop prices.\nIf another team bribes the {capitalist} later, however, you'll lose the discount.",
        ["capitalist_bribe_active_message"] = "Your team has already bribed the {capitalist} most recently.\nCome back later if that changes.",
        ["capitalist_bribe_send"] = "Send Bribe",
        ["capitalist_bribe_dead"] = "The {capitalist} is dead, a bribe would have no effect",
        ["ev_capitalist"] = "{nick} ({role}) changed to the {teamname} team"
    }
}

-------------
-- CONVARS --
-------------

local capitalist_warn = CreateConVar("ttt_capitalist_warn", "1", FCVAR_REPLICATED, "Whether to announce that there is a capitalist in the round", 0, 1)

----------
-- SHOP --
----------

local safeTeam
local function Capitalist_TTTPlayerEquipmentCost(ply)
    if ply:IsCapitalist() then return end
    if not player.IsRoleLiving(ROLE_CAPITALIST) then return end

    if ply:GetRoleTeam(true) == safeTeam then
        return 1
    end
    return 2
end

-----------------
-- TEAM CHANGE --
-----------------

local function SetCapitalistTeam(plyName, sourceRole)
    local roleTeam = player.GetRoleTeam(sourceRole, true)
    TRAITOR_ROLES[ROLE_CAPITALIST] = roleTeam == ROLE_TEAM_TRAITOR
    INNOCENT_ROLES[ROLE_CAPITALIST] = roleTeam == ROLE_TEAM_INNOCENT
    MONSTER_ROLES[ROLE_CAPITALIST] = roleTeam == ROLE_TEAM_MONSTER
    JESTER_ROLES[ROLE_CAPITALIST] = roleTeam == ROLE_TEAM_JESTER
    INDEPENDENT_ROLES[ROLE_CAPITALIST] = roleTeam == ROLE_TEAM_INDEPENDENT

    -- Jesters and Independents aren't really teams so we use this
    -- to mark the specific source role as our ally
    if JESTER_ROLES[ROLE_CAPITALIST] or INDEPENDENT_ROLES[ROLE_CAPITALIST] then
        ROLE_ALLIED_ROLES[ROLE_CAPITALIST] = {sourceRole}
    end

    UpdateRoleColours()

    if SERVER then
        net.Start("TTT_CapitalistTeamChange")
            net.WriteInt(sourceRole, util.RoleBits())
            net.WriteString(plyName)
        net.Broadcast()
    end
end

AddHook("TTTPrepareRound", "Capitalist_Cleanup_TTTPrepareRound", function()
    TRAITOR_ROLES[ROLE_CAPITALIST] = false
    MONSTER_ROLES[ROLE_CAPITALIST] = false
    JESTER_ROLES[ROLE_CAPITALIST] = false
    INNOCENT_ROLES[ROLE_CAPITALIST] = false
    INDEPENDENT_ROLES[ROLE_CAPITALIST] = true
    ROLE_ALLIED_ROLES[ROLE_CAPITALIST] = nil

    safeTeam = nil
end)

if SERVER then

    util.AddNetworkString("TTT_CapitalistTeamChange")
    util.AddNetworkString("TTT_CapitalistBribe")

    ------------------
    -- ANNOUNCEMENT --
    ------------------

    -- Warn other players that there is a capitalist
    AddHook("TTTBeginRound", "Capitalist_Announce_TTTBeginRound", function()
        if not capitalist_warn:GetBool() then return end

        timer.Simple(1.5, function()
            local hasCapitalist = false
            for _, v in PlayerIterator() do
                if v:IsCapitalist() then
                    hasCapitalist = true
                end
            end

            if hasCapitalist then
                for _, v in PlayerIterator() do
                    -- Warn this player about the Capitalist
                    if not v:IsCapitalist() then
                        v:QueueMessage(MSG_PRINTBOTH, "There is " .. ROLE_STRINGS_EXT[ROLE_CAPITALIST] .. ".")
                    end
                end
            end
        end)
    end)

    -----------
    -- BRIBE --
    -----------

    AddHook("Initialize", "Capitalist_Initialize", function()
        EVENT_CAPITALISTCHANGED = GenerateNewEventID(ROLE_CAPITALIST)
    end)

    local totalBribe = 0
    local function DoBribe(ply)
        if not IsPlayer(ply) then return end
        if ply:GetCredits() <= 0 then return end

        local cap = player.GetLivingRole(ROLE_CAPITALIST)
        if not IsPlayer(cap) then return end

        local roleTeam = ply:GetRoleTeam(true)
        if roleTeam == safeTeam then return end

        for _, p in PlayerIterator() do
            if p == cap then
                p:QueueMessage(MSG_PRINTBOTH, ply:Nick() .. " has bribed you and you've joined their team!")
                continue
            end
            local pTeam = p:GetRoleTeam(true)
            if pTeam ~= roleTeam then continue end
            p:QueueMessage(MSG_PRINTBOTH, "The " .. ROLE_STRINGS[ROLE_CAPITALIST] .. " has joined your team and given you a shop discount!")
        end

        totalBribe = totalBribe + 1
        ply:SubtractCredits(1)
        safeTeam = roleTeam
        SetCapitalistTeam(cap:Nick(), ply:GetRole())

        net.Start("TTT_CapitalistBribe")
            net.WriteUInt(roleTeam, 3)
        net.Broadcast()
    end

    net.Receive("TTT_CapitalistBribe", function(len, ply)
        DoBribe(ply)
    end)

    local function GetTargetPlayerByName(name)
        name = utf8.lower(name)
        for _, v in PlayerIterator() do
            if IsValid(v) and v:IsActive() and utf8.lower(v:Nick()) == name then
                return v
            end
        end
    end
    concommand.Add("ttt_capitalist_bribe_from", function(ply, cmd, args)
        if #args < 1 then return end

        local target_name = args[1]
        local target = GetTargetPlayerByName(target_name)
        if not IsPlayer(target) then
            print("No player named " .. target_name .. " found")
            return
        end
        DoBribe(target)
    end, nil, "Test command for bribing on behalf of other players", FCVAR_CHEAT)

    -- Drop bribe on death
    local function Capitalist_PostPlayerDeath(ply)
        if not IsPlayer(ply) then return end
        if not ply:IsCapitalist() then return end

        local body = ply.server_ragdoll or ply:GetRagdollEntity()
        if not IsValid(body) then return end

        CORPSE.SetCredits(body, totalBribe)
        totalBribe = 0
    end

    ------------------
    -- REGISTRATION --
    ------------------

    ROLE.registeredhooks = {
        ["PostPlayerDeath"] = Capitalist_PostPlayerDeath,
        ["TTTPlayerEquipmentCost"] = Capitalist_TTTPlayerEquipmentCost
    }

end

if CLIENT then

    ----------------
    -- WIN CHECKS --
    ----------------

    local function GetAlliedRole(ply)
        local role = ply:GetRole()
        local allies = ROLE_ALLIED_ROLES[role]
        if not allies or #allies ~= 1 then return end
        return allies[1]
    end

    -- If the capitalist's ally has their own win, show them as winning also for clarity
    local function Capitalist_TTTScoringSecondaryWins(wintype, secondary_wins)
        local cap = player.GetLivingRole(ROLE_CAPITALIST)
        if not IsPlayer(cap) then return end

        local ally = GetAlliedRole(cap)
        if not ally then return end
        if not WINS_BY_ROLE[ally] then return end
        if WINS_BY_ROLE[ally] ~= wintype then return end

        TableInsert(secondary_wins, ROLE_CAPITALIST)
    end

    -----------
    -- BRIBE --
    -----------

    net.Receive("TTT_CapitalistBribe", function()
        safeTeam = net.ReadUInt(3)
    end)

    -- Create "Bribe" tab
    local function CreateBribeMenu(dsheet)
        local GetTranslation = LANG.GetTranslation
        local GetParamTranslation = LANG.GetParamTranslation
        local dform = vgui.Create("DForm", dsheet)
        dform:SetName(GetParamTranslation("capitalist_bribe_menutitle", { capitalist = ROLE_STRINGS_EXT[ROLE_CAPITALIST] }))
        dform:StretchToParent(0, 0, 0, 0)
        dform:SetAutoSize(false)

        local ply = LocalPlayer()
        if ply:GetCredits() <= 0 then
            dform:Help(GetTranslation("capitalist_bribe_no_credits"))
            return dform
        end

        local dlbl = vgui.Create("DLabel", dform)
        dlbl:SetText(GetParamTranslation("capitalist_bribe_message", { capitalist = ROLE_STRINGS[ROLE_CAPITALIST] }))
        dlbl:SizeToContents()
        dform:AddItem(dlbl)

        local bribed = ply:GetRoleTeam(true) == safeTeam
        if bribed then
            local dactivelbl = vgui.Create("DLabel", dform)
            dactivelbl:SetText(GetParamTranslation("capitalist_bribe_active_message", { capitalist = ROLE_STRINGS[ROLE_CAPITALIST] }))
            dactivelbl:SizeToContents()
            dform:AddItem(dactivelbl)
        end

        local bw, bh = 100, 20
        local dsubmit = vgui.Create("DButton", dform)
        dsubmit:SetSize(bw, bh)
        dsubmit:SetText(GetTranslation("capitalist_bribe_send"))
        dsubmit:SetDisabled(bribed)
        if not player.IsRoleLiving(ROLE_CAPITALIST) then
            dsubmit:SetDisabled(true)
            dsubmit:SetTooltip(GetParamTranslation("capitalist_bribe_dead", { capitalist = ROLE_STRINGS[ROLE_CAPITALIST] }))
        end
        dsubmit.DoClick = function()
            net.Start("TTT_CapitalistBribe")
            net.SendToServer()
            RunConsoleCommand("ttt_cl_traitorpopup_close")
        end
        dform:AddItem(dsubmit)

        return dform
    end

    local function Capitalist_TTTEquipmentTabs(dsheet)
        local dbribe = CreateBribeMenu(dsheet)
        dsheet:AddSheet(LANG.GetTranslation("capitalist_bribe_name"), dbribe, "icon16/money_dollar.png", false, false, LANG.GetParamTranslation("capitalist_bribe_tooltip", { capitalist = ROLE_STRINGS_EXT[ROLE_CAPITALIST] }))
        return true
    end

    -------------
    -- SCORING --
    -------------

    net.Receive("TTT_CapitalistTeamChange", function()
        local sourceRole = net.ReadInt(util.RoleBits())
        local roleTeam = player.GetRoleTeam(sourceRole, true)
        local roleTeamName = GetRoleTeamName(roleTeam)
        local plyName = net.ReadString()
        CLSCORE:AddEvent({
            id = EVENT_CAPITALISTCHANGED,
            nic = plyName,
            tname = roleTeamName
        })

        SetCapitalistTeam(plyName, sourceRole)
    end)

    AddHook("TTTSyncEventIDs", "Capitalist_TTTSyncEventIDs", function()
        EVENT_CAPITALISTCHANGED = EVENTS_BY_ROLE[ROLE_CAPITALIST]

        local user_icon = Material("icon16/user_gray.png")
        local Event = CLSCORE.DeclareEventDisplay
        local PT = LANG.GetParamTranslation

        Event(EVENT_CAPITALISTCHANGED, {
            text = function(e)
                return PT("ev_capitalist", {
                    nick = e.nic,
                    role = ROLE_STRINGS_EXT[ROLE_CAPITALIST],
                    teamname = e.tname
                })
            end,
            icon = function(e)
                return user_icon, "Changed Teams"
            end})
    end)

    --------------
    -- TUTORIAL --
    --------------

    AddHook("TTTTutorialRoleText", "Capitalist_TTTTutorialRoleText", function(role, titleLabel)
        if role ~= ROLE_CAPITALIST then return end

        local T = LANG.GetTranslation
        local roleColor = GetRoleTeamColor(ROLE_TEAM_INDEPENDENT)

        local html = "The " .. ROLE_STRINGS[ROLE_CAPITALIST] .. " is an <span style='color: rgb(" .. roleColor.r .. ", " .. roleColor.g .. ", " .. roleColor.b .. ")'>" .. T("independent") .. " role</span> who hikes up the prices of items in the equipment shop."

        html = html .. "<span style='display: block; margin-top: 10px;'>When the " .. ROLE_STRINGS[ROLE_CAPITALIST] .. " is bribed, they <span style='color: rgb(" .. roleColor.r .. ", " .. roleColor.g .. ", " .. roleColor.b .. ")'>join the team</span> of the player that bribed them, and <span style='color: rgb(" .. roleColor.r .. ", " .. roleColor.g .. ", " .. roleColor.b .. ")'>lower shop prices</span> for the whole team.</span>"

        if capitalist_warn:GetBool() then
            html = html .. "<span style='display: block; margin-top: 10px;'>At the start of the round, <span style='color: rgb(" .. roleColor.r .. ", " .. roleColor.g .. ", " .. roleColor.b .. ")'>everyone is warned</span> that there is " .. ROLE_STRINGS_EXT[ROLE_CAPITALIST] .. ".</span>"
        end

        return html
    end)

    ------------------
    -- REGISTRATION --
    ------------------

    ROLE.registeredhooks = {
        ["TTTEquipmentTabs"] = Capitalist_TTTEquipmentTabs,
        ["TTTPlayerEquipmentCost"] = Capitalist_TTTPlayerEquipmentCost,
        ["TTTScoringSecondaryWins"] = Capitalist_TTTScoringSecondaryWins
    }

end

RegisterRole(ROLE)