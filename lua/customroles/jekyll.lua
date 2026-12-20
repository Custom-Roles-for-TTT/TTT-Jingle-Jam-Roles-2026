AddCSLuaFile()

local hook = hook
local player = player
local table = table
local timer = timer

local AddHook = hook.Add
local PlayerIterator = player.Iterator
local TableInsert = table.insert

local ROLE = {}

ROLE.nameraw = "jekyll"
ROLE.name = "Jekyll"
ROLE.nameplural = "Jekylls"
ROLE.nameext = "a Jekyll"
ROLE.nameshort = "jek"

ROLE.desc = [[You are {role}! You harbor a dark
secret... you sometimes change
into an evil version of yourself
called Mr. Hyde.]]
ROLE.shortdesc = "Periodically changes into the evil Mr. Hyde"

ROLE.team = ROLE_TEAM_INNOCENT

ROLE.convars = {
    {
        cvar = "ttt_jekyll_change_time",
        type = ROLE_CONVAR_TYPE_NUM,
        decimal = 0
    },
    {
        cvar = "ttt_jekyll_credits_starting",
        type = ROLE_CONVAR_TYPE_NUM,
        decimal = 0
    }
}

ROLE.translations = {
    ["english"] = {
        ["jekyll_hud"] = "Transform in: {time}"
    }
}

-------------
-- CONVARS --
-------------

local jekyll_change_time = CreateConVar("ttt_jekyll_change_time", "60", FCVAR_REPLICATED, "How long (in seconds) before Jekyll changes to Hyde", 1, 180)
-- Create this so Mr. Hyde has credits when the switch happens
CreateConVar("ttt_jekyll_credits_starting", "2", FCVAR_REPLICATED)

if SERVER then

    -------------------
    -- ROLE FEATURES --
    -------------------

    ROLE.onroleassigned = function(ply)
        local change_time = jekyll_change_time:GetInt()
        timer.Create("TTTJekyllTransform_" .. ply:SteamID(), change_time, 1, function()
            ply:SetRole(ROLE_HYDE)
            SendFullStateUpdate()
            ply:QueueMessage(MSG_PRINTBOTH, ROLE_STRINGS[ROLE_HYDE] .. " has taken control...")
        end)
        ply:SetProperty("TTTJekyllTransformTime", CurTime() + change_time, ply)
        timer.Remove("TTTHydeTransform_" .. ply:SteamID())
        ply:ClearProperty("TTTHydeTransformTime", ply)
    end

    local function Jekyll_DoPlayerDeath(ply, attacker, dmginfo)
        if GetRoundState() ~= ROUND_ACTIVE then return end
        if not IsPlayer(ply) then return end

        local _, innocent_alive, _, _, _ = player.TeamLivingCount()
        if innocent_alive == 1 then
            for _, p in PlayerIterator() do
                if not IsPlayer(p) then continue end
                if not p:IsActiveJekyll() then continue end
                p:QueueMessage(MSG_PRINTBOTH, "You're the last remaining innocent and have permanently wrested control from " .. ROLE_STRINGS[ROLE_HYDE])
                timer.Remove("TTTJekyllTransform_" .. p:SteamID())
                p:ClearProperty("TTTJekyllTransformTime", p)
            end
        end
    end

    -------------
    -- CLEANUP --
    -------------

    AddHook("TTTPrepareRound", "Trainer_PrepareRound", function()
        for _, v in PlayerIterator() do
            v:ClearProperty("TTTJekyllTransformTime", v)
            timer.Remove("TTTJekyllTransform_" .. v:SteamID64())
        end
    end)

    ------------------
    -- REGISTRATION --
    ------------------

    ROLE.registeredhooks = {
        ["DoPlayerDeath"] = Jekyll_DoPlayerDeath
    }

end

if CLIENT then

    local surface = surface

    ---------
    -- HUD --
    ---------

    local function Jekyll_TTTHUDInfoPaint(ply, label_left, label_top, active_labels)
        if not ply.TTTJekyllTransformTime then return end

        local remaining = ply.TTTJekyllTransformTime - CurTime()
        if remaining <= 0 then return end

        surface.SetFont("TabLarge")
        surface.SetTextColor(255, 255, 255, 230)

        local text = LANG.GetParamTranslation("jekyll_hud", { time = util.SimpleTime(remaining, "%02i:%02i") })
        local _, h = surface.GetTextSize(text)

        -- Move this up based on how many other labels there are
        label_top = label_top + (20 * #active_labels)

        surface.SetTextPos(label_left, ScrH() - label_top - h)
        surface.DrawText(text)

        -- Track that the label was added so others can position accurately
        TableInsert(active_labels, "jekyll")
    end

    --------------
    -- TUTORIAL --
    --------------

    AddHook("TTTTutorialRoleText", "Jekyll_TTTTutorialRoleText", function(role, titleLabel)
        if role ~= ROLE_JEKYLL then return end

        local roleColor = ROLE_COLORS[ROLE_JEKYLL]
        local html = "The " .. ROLE_STRINGS[ROLE_JEKYLL] .. " is a member of the <span style='color: rgb(" .. roleColor.r .. ", " .. roleColor.g .. ", " .. roleColor.b .. ")'>innocent team</span> harboring a dark secret..."

        local change_time = jekyll_change_time:GetInt()
        local plural = ""
        if change_time > 1 then
            plural = "s"
        end
        html = html .. "<span style='display: block; margin-top: 10px;'>" .. ROLE_STRINGS[ROLE_JEKYLL] .. " loses control and <span style='color: rgb(" .. roleColor.r .. ", " .. roleColor.g .. ", " .. roleColor.b .. ")'>changes to " .. ROLE_STRINGS[ROLE_HYDE] .. "</span> after " .. change_time .. " second" .. plural .. ".</span>"

        return html
    end)

    ------------------
    -- REGISTRATION --
    ------------------

    ROLE.registeredhooks = {
        ["TTTHUDInfoPaint"] = Jekyll_TTTHUDInfoPaint
    }

end

RegisterRole(ROLE)