AddCSLuaFile()

local hook = hook
local math = math
local player = player
local table = table
local util = util

local AddHook = hook.Add
local MathMax = math.max
local PlayerIterator = player.Iterator
local TableInsert = table.insert

local ROLE = {}

ROLE.nameraw = "cryptozoologist"
ROLE.name = "Cryptozoologist"
ROLE.nameplural = "Cryptozoologists"
ROLE.nameext = "a Cryptozoologist"
ROLE.nameshort = "cyz"

ROLE.desc = [[You are {role}! Use your Tranq. Dart Gun
to knock other players unconscious while
you tag them for further study.

Tag all other players (or their corpses) to win!]]
ROLE.shortdesc = "Can tranquilize other players in order to tag them for study"

ROLE.team = ROLE_TEAM_INDEPENDENT

ROLE.convars = {
    {
        cvar = "ttt_cryptozoologist_tag_time",
        type = ROLE_CONVAR_TYPE_NUM,
        decimal = 0
    }
}

ROLE.translations = {
    ["english"] = {
        ["cryptozoologist_unconscious"] = "Unconscious",
        ["cryptozoologist_tag_progress"] = "TAGGING: {time}",
        ["cryptozoologist_tagged"] = "TAGGED",
        ["cryptozoologist_tag_hint"] = "Hold {usekey} to tag"
    }
}

-------------
-- CONVARS --
-------------

local cryptozoologist_tag_time = CreateConVar("ttt_cryptozoologist_tag_time", "3", FCVAR_REPLICATED, "How long (in seconds) the Cryptozoologist needs to concentrate to tag a player", 1, 10)

if SERVER then

    -------------------
    -- ROLE FEATURES --
    -------------------

    local function GetCurrentTarget(ply)
        local tr = util.TraceLine({
            start = ply:GetShootPos(),
            endpos = ply:GetShootPos() + ply:GetAimVector() * 84,
            filter = ply,
            mask = MASK_SHOT
        })

        if not tr.Hit or not IsRagdoll(tr.Entity) then return end
        -- Support targeting ragdolled players and corpses
        return tr.Entity.ragdolled_ply or CORPSE.GetPlayer(tr.Entity)
    end

    local function Cryptozoologist_KeyPress(ply, key)
        if not IsPlayer(ply) then return end
        if not ply:IsCryptozoologist() then return end
        if key ~= IN_USE then return end

        local victim = GetCurrentTarget(ply)
        if not IsPlayer(victim) then return end
        if victim.TTTCryptozoologistTagged then return end
        if victim.TTTCryptozoologistTagStart then return end
        if victim.TTTCryptozoologistTarget then return end

        victim:SetProperty("TTTCryptozoologistTagStart", CurTime(), ply)
        ply:SetProperty("TTTCryptozoologistTarget", victim:SteamID64(), ply)
    end

    local function Cryptozoologist_KeyRelease(ply, key)
        if not IsPlayer(ply) then return end
        if not ply:IsCryptozoologist() then return end
        if key ~= IN_USE then return end

        local targetSid64 = ply.TTTCryptozoologistTarget
        local target = player.GetBySteamID64(targetSid64)
        if target and IsPlayer(target) then
            target:ClearProperty("TTTCryptozoologistTagStart", ply)
        end

        ply:ClearProperty("TTTCryptozoologistTarget", ply)
    end

    local function Cryptozoologist_TTTPlayerAliveThink(ply)
        if not ply:IsCryptozoologist() then return end
        if not ply.TTTCryptozoologistTarget then return end

        local target = GetCurrentTarget(ply)
        -- If we no longer have a target or the target has changed, stop tracking
        if not IsPlayer(target) or target:SteamID64() ~= ply.TTTCryptozoologistTarget then
            local prevTargetSid64 = ply.TTTCryptozoologistTarget
            local prevTarget = player.GetBySteamID64(prevTargetSid64)
            if IsPlayer(prevTarget) then
                prevTarget:ClearProperty("TTTCryptozoologistTagStart", ply)
            end
            ply:ClearProperty("TTTCryptozoologistTarget", ply)
            return
        end

        -- We've done this for long enough, mark the player as tagged, then unragdoll them
        if (target.TTTCryptozoologistTagStart + cryptozoologist_tag_time:GetInt()) <= CurTime() then
            if not ply:IsRoleAbilityDisabled() then
                target:SetProperty("TTTCryptozoologistTagged", true, ply)
            end
            target:ClearProperty("TTTCryptozoologistTagStart", ply)
            target.TTTCryptozoologistRagdolled = nil
            target:UnRagdoll()
        end
    end

    -- If the cryptozoologist is killed, unragdoll anybody they left lying around
    local function Cryptozoologist_DoPlayerDeath(ply, attacker, dmginfo)
        if GetRoundState() ~= ROUND_ACTIVE then return end
        if not IsPlayer(ply) then return end

        -- Clear the ragdoll tracker state on death too
        ply.TTTCryptozoologistRagdolled = nil

        if not ply:IsCryptozoologist() then return end

        for _, v in PlayerIterator() do
            if not IsPlayer(v) then continue end
            if not v.TTTCryptozoologistRagdolled then continue end
            v.TTTCryptozoologistRagdolled = nil
            v:UnRagdoll()
        end
    end

    -------------
    -- CLEANUP --
    -------------

    AddHook("TTTPrepareRound", "Cryptozoologist_PrepareRound", function()
        for _, v in PlayerIterator() do
            v:ClearProperty("TTTCryptozoologistTagStart")
            v:ClearProperty("TTTCryptozoologistTagged")
            v:ClearProperty("TTTCryptozoologistTarget", v)
            v.TTTCryptozoologistRagdolled = nil
        end
    end)

    ------------------
    -- REGISTRATION --
    ------------------

    ROLE.registeredhooks = {
        ["DoPlayerDeath"] = Cryptozoologist_DoPlayerDeath,
        ["KeyPress"] = Cryptozoologist_KeyPress,
        ["KeyRelease"] = Cryptozoologist_KeyRelease,
        ["TTTPlayerAliveThink"] = Cryptozoologist_TTTPlayerAliveThink
    }

end

if CLIENT then

    ---------
    -- HUD --
    ---------

    local client
    local barColor = Color(0, 255, 0, 155)
    local function Cryptozoologist_HUDPaint()
        if GetRoundState() ~= ROUND_ACTIVE then return end
        if not IsPlayer(client) then
            client = LocalPlayer()
        end
        if not IsPlayer(client) then return end

        if not client:Alive() or client:IsSpec() then return end
        if not client:IsActiveCryptozoologist() then return end

        local targetSid64 = client.TTTCryptozoologistTarget
        if not targetSid64 or #targetSid64 == 0 then return end

        local target = player.GetBySteamID64(targetSid64)
        if not IsPlayer(target) then return end

        if not target.TTTCryptozoologistTagStart then return end

        local total = cryptozoologist_tag_time:GetInt()
        local remaining = total - MathMax(0, CurTime() - target.TTTCryptozoologistTagStart)
        if remaining <= 0 then return end

        local x = ScrW() / 2.0
        local y = ScrH() / 2.0
        y = y + (y / 3)

        local message = LANG.GetParamTranslation("cryptozoologist_tag_progress", { time = util.SimpleTime(remaining, "%02i:%02i") })
        local progress = 1 - (remaining / total)

        CRHUD:PaintProgressBar(x, y, 300, barColor, message, progress)
    end

    ---------------
    -- TARGET ID --
    ---------------

    local function Cryptozoologist_TTTTargetIDPlayerText(ent, cli, text, col, secondary_text)
        if cli:IsCryptozoologist() and IsPlayer(ent) and ent.TTTCryptozoologistTagged then
            return LANG.GetTranslation("cryptozoologist_tagged"), ROLE_COLORS_RADAR[cli:GetRole()], secondary_text
        end
    end

    ROLE.istargetidoverridden = function(ply, target, showJester)
        if not ply:IsCryptozoologist() then return end
        if not IsPlayer(target) then return end

        ------ icon,  ring,  text
        return false, false, target.TTTCryptozoologistTagged
    end

    local function Cryptozoologist_OnEntityCreated(ent)
        if not IsRagdoll(ent) then return end

        if not client then
            client = LocalPlayer()
        end

        -- Get the default hints to fallback to
        local classHints = GAMEMODE.GetClassHints()
        ent.TargetIDHint = function(rag)
            local ply = rag.ragdolled_ply or CORPSE.GetPlayer(rag)
            -- Only a Cryptozoologist looking at an untagged player gets the new hint
            if IsPlayer(client) and client:IsCryptozoologist() and IsPlayer(ply) and not ply.TTTCryptozoologistTagged then
                return {
                    name = "cryptozoologist_unconscious",
                    hint = "cryptozoologist_tag_hint",
                    fmt = function(tgt, txt)
                        return LANG.GetParamTranslation(txt, { usekey = Key("+use", "USE") })
                    end
                }
            end

            -- If this is a ragdolled player, not a corpse, then show them as unconscious
            if ply:IsRagdolled() then
                return {
                    name = "cryptozoologist_unconscious"
                }
            end
            return classHints["prop_ragdoll"]
        end
    end

    ----------------
    -- WIN CHECKS --
    ----------------

    local function Cryptozoologist_TTTScoringSecondaryWins(wintype, secondary_wins)
        for _, p in PlayerIterator() do
            if not IsPlayer(p) then continue end
            if p:IsCryptozoologist() then continue end

            -- If this player isn't tagged, the Cryptozoologist doesn't win
            if not p.TTTCryptozoologistTagged then
                return
            end
        end

        TableInsert(secondary_wins, ROLE_CRYPTOZOOLOGIST)
    end

    ----------------
    -- SCOREBOARD --
    ----------------

    -- Show "TAGGED" label on the players who have been tagged
    local function Cryptozoologist_TTTScoreboardPlayerName(ply, cli, text)
        if GetRoundState() < ROUND_ACTIVE then return end
        if not cli:IsCryptozoologist() then return end
        if not ply.TTTCryptozoologistTagged then return end

        return text .. " (" .. LANG.GetTranslation("cryptozoologist_tagged") .. ")"
    end

    ROLE.isscoreboardinfooverridden = function(ply, target)
        if not ply:IsCryptozoologist() then return end
        if not IsPlayer(target) then return end
        if not target.TTTCryptozoologistTagged then return end

        ------ name, role
        return true, false
    end

    --------------
    -- TUTORIAL --
    --------------

    AddHook("TTTTutorialRoleText", "Cryptozoologist_TTTTutorialRoleText", function(role, titleLabel)
        if role ~= ROLE_CRYPTOZOOLOGIST then return end

        local T = LANG.GetTranslation
        local roleColor = GetRoleTeamColor(ROLE_TEAM_INDEPENDENT)

        local html = "The " .. ROLE_STRINGS[ROLE_CRYPTOZOOLOGIST] .. " is an <span style='color: rgb(" .. roleColor.r .. ", " .. roleColor.g .. ", " .. roleColor.b .. ")'>" .. T("independent") .. " role</span> who can use their Tranq. Dart Gun to ragdoll other players."

        local tag_time = cryptozoologist_tag_time:GetInt()
        local plural = ""
        if tag_time > 0 then
            plural = "s"
        end
        html = html .. "<span style='display: block; margin-top: 10px;'>Once a player has been ragdolled, the " .. ROLE_STRINGS[ROLE_CRYPTOZOOLOGIST] .. "<span style='color: rgb(" .. roleColor.r .. ", " .. roleColor.g .. ", " .. roleColor.b .. ")'>can tag them</span>. by holding " .. Key("+use", "USE") .. " on the ragdoll for " .. tag_time .. " second" .. plural .. ".</span>"

        return html
    end)

    ------------------
    -- REGISTRATION --
    ------------------

    ROLE.registeredhooks = {
        ["HUDPaint"] = Cryptozoologist_HUDPaint,
        ["OnEntityCreated"] = Cryptozoologist_OnEntityCreated,
        ["TTTScoreboardPlayerName"] = Cryptozoologist_TTTScoreboardPlayerName,
        ["TTTScoringSecondaryWins"] = Cryptozoologist_TTTScoringSecondaryWins,
        ["TTTTargetIDPlayerText"] = Cryptozoologist_TTTTargetIDPlayerText
    }

end

RegisterRole(ROLE)