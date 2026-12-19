AddCSLuaFile()

local hook = hook
local player = player
local table = table
local timer = timer

local AddHook = hook.Add
local PlayerIterator = player.Iterator
local TableInsert = table.insert

local ROLE = {}

ROLE.nameraw = "hyde"
ROLE.name = "Hyde"
ROLE.nameplural = "Hydes"
ROLE.nameext = "a Hyde"
ROLE.nameshort = "hyd"

ROLE.desc = [[You are {role}! You are the
result of an experiment gone wrong
which causes the good version of
yourself, Dr. Jekyll, to transform
into you periodically.]]
ROLE.shortdesc = "Periodically changes into the good Dr. Jekyll"

ROLE.team = ROLE_TEAM_TRAITOR
ROLE.blockspawnconvars = true
ROLE.blockhealthconvars = true

AddHook("TTTRoleSpawnsArtificially", "Jekyll_TTTRoleSpawnsArtificially", function(role)
    if role == ROLE_HYDE and util.CanRoleSpawn(ROLE_JEKYLL) then
        return true
    end
end)

ROLE.convars = {
    {
        cvar = "ttt_hyde_change_time",
        type = ROLE_CONVAR_TYPE_NUM,
        decimal = 0
    }
}

ROLE.translations = {
    ["english"] = {
        ["hyde_hud"] = "Transform in: {time}"
    }
}

-------------
-- CONVARS --
-------------

local hyde_change_time = CreateConVar("ttt_hyde_change_time", "0", FCVAR_REPLICATED, "How long (in seconds) before Hyde changes back to Jekyll. 0 = use the value of \"ttt_jekyll_change_time\"", 0, 180)


if SERVER then

    -------------------
    -- ROLE FEATURES --
    -------------------

    ROLE.onroleassigned = function(ply)
        local change_time = hyde_change_time:GetInt()
        if change_time == 0 then
            change_time = GetConVar("ttt_jekyll_change_time"):GetInt()
        end
        timer.Create("TTTHydeTransform_" .. ply:SteamID(), change_time, 1, function()
            ply:SetRole(ROLE_JEKYLL)
            SendFullStateUpdate()
            ply:QueueMessage(MSG_PRINTBOTH, ROLE_STRINGS[ROLE_JEKYLL] .. " has taken back control... for now")
        end)
        ply:SetProperty("TTTHydeTransformTime", CurTime() + change_time, ply)
        timer.Remove("TTTJekyllTransform_" .. ply:SteamID())
        ply:ClearProperty("TTTJekyllTransformTime", ply)
    end

    local function Hyde_DoPlayerDeath(ply, attacker, dmginfo)
        if GetRoundState() ~= ROUND_ACTIVE then return end
        if not IsPlayer(ply) then return end

        local traitor_alive, _, _, _, _ = player.TeamLivingCount()
        if traitor_alive== 1 then
            for _, p in PlayerIterator() do
                if not IsPlayer(p) then continue end
                if not p:IsActiveHyde() then continue end
                p:QueueMessage(MSG_PRINTBOTH, "You're the last remaining traitor and have permanently wrested control from " .. ROLE_STRINGS[ROLE_JEKYLL])
                timer.Remove("TTTHydeTransform_" .. p:SteamID())
                p:ClearProperty("TTTHydeTransformTime", p)
            end
        end
    end

    -------------
    -- CLEANUP --
    -------------

    AddHook("TTTPrepareRound", "Trainer_PrepareRound", function()
        for _, v in PlayerIterator() do
            v:ClearProperty("TTTHydeTransformTime", v)
            timer.Remove("TTTHydeTransform_" .. v:SteamID64())
        end
    end)

    ------------------
    -- REGISTRATION --
    ------------------

    ROLE.registeredhooks = {
        ["DoPlayerDeath"] = Hyde_DoPlayerDeath
    }

end

if CLIENT then

    local surface = surface

    ---------
    -- HUD --
    ---------

    local function Hyde_TTTHUDInfoPaint(ply, label_left, label_top, active_labels)
        if not ply.TTTHydeTransformTime then return end

        local remaining = ply.TTTHydeTransformTime - CurTime()
        if remaining <= 0 then return end

        surface.SetFont("TabLarge")
        surface.SetTextColor(255, 255, 255, 230)

        local text = LANG.GetParamTranslation("hyde_hud", { time = util.SimpleTime(remaining, "%02i:%02i") })
        local _, h = surface.GetTextSize(text)

        -- Move this up based on how many other labels there are
        label_top = label_top + (20 * #active_labels)

        surface.SetTextPos(label_left, ScrH() - label_top - h)
        surface.DrawText(text)

        -- Track that the label was added so others can position accurately
        TableInsert(active_labels, "hyde")
    end

    ---------------
    -- TARGET ID --
    ---------------

    local function Hyde_TTTTargetIDPlayerBlockIcon(ply, cli)
        if (cli:IsHyde() and ply:IsTraitorTeam()) or
            (cli:IsTraitorTeam() and ply:IsHyde()) then
            return true
        end
    end

    local function Hyde_TTTTargetIDPlayerRing(ent, cli, visible)
        if not IsPlayer(ent) then return end

        if (cli:IsHyde() and ent:IsTraitorTeam()) or
            (cli:IsTraitorTeam() and ent:IsHyde()) then
            return false
        end
    end

    local function Hyde_TTTTargetIDPlayerText(ent, cli, text, col)
        if not IsPlayer(ent) then return end

        if (cli:IsHyde() and ent:IsTraitorTeam()) or
            (cli:IsTraitorTeam() and ent:IsHyde()) then
            return false
        end
    end

    ROLE.istargetidoverridden = function(ply, target)
        if GetRoundState() < ROUND_ACTIVE then return end
        if not IsPlayer(target) then return end

        local visible = not ((target:IsHyde() and ply:IsTraitorTeam()) or (target:IsTraitorTeam() and ply:IsHyde()))
        ------ icon,    ring,    text
        return visible, visible, visible
    end

    ----------------
    -- SCOREBOARD --
    ----------------

    local function Hyde_TTTScoreboardRowColorForPlayer(ply)
        local client = LocalPlayer()
        if (client:IsHyde() and ply:IsTraitorTeam()) or
            (client:IsTraitorTeam() and ply:IsHyde()) then
            return ROLE_NONE
        end
    end

    ROLE.isscoreboardinfooverridden = function(ply, target)
        if GetRoundState() < ROUND_ACTIVE then return end
        if not IsPlayer(target) then return end

        local visible = not ((target:IsHyde() and ply:IsTraitorTeam()) or (target:IsTraitorTeam() and ply:IsHyde()))
        ------ name,  role
        return false, visible
    end

    --------------
    -- TUTORIAL --
    --------------

    AddHook("TTTTutorialRoleText", "Hyde_TTTTutorialRoleText", function(role, titleLabel)
        if role ~= ROLE_HYDE then return end

        local roleColor = ROLE_COLORS[ROLE_HYDE]
        local html = "The " .. ROLE_STRINGS[ROLE_HYDE] .. " is a member of the <span style='color: rgb(" .. roleColor.r .. ", " .. roleColor.g .. ", " .. roleColor.b .. ")'>traitor team</span> harboring a light secret..."

        local change_time = hyde_change_time:GetInt()
        if change_time == 0 then
            change_time = GetConVar("ttt_jekyll_change_time"):GetInt()
        end
        local plural = ""
        if change_time > 1 then
            plural = "s"
        end
        html = html .. "<span style='display: block; margin-top: 10px;'>" .. ROLE_STRINGS[ROLE_JEKYLL] .. " regains control and <span style='color: rgb(" .. roleColor.r .. ", " .. roleColor.g .. ", " .. roleColor.b .. ")'>from " .. ROLE_STRINGS[ROLE_HYDE] .. "</span> after " .. change_time .. " second" .. plural .. ".</span>"

        return html
    end)

    ------------------
    -- REGISTRATION --
    ------------------

    ROLE.registeredhooks = {
        ["TTTHUDInfoPaint"] = Hyde_TTTHUDInfoPaint,
        ["TTTScoreboardRowColorForPlayer"] = Hyde_TTTScoreboardRowColorForPlayer,
        ["TTTTargetIDPlayerBlockIcon"] = Hyde_TTTTargetIDPlayerBlockIcon,
        ["TTTTargetIDPlayerRing"] = Hyde_TTTTargetIDPlayerRing,
        ["TTTTargetIDPlayerText"] = Hyde_TTTTargetIDPlayerText
    }

end

RegisterRole(ROLE)