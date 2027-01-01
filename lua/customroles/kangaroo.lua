AddCSLuaFile()

local plymeta = FindMetaTable("Player")
if not plymeta then return end

local hook = hook
local player = player
local table = table

local AddHook = hook.Add
local PlayerIterator = player.Iterator
local TableInsert = table.insert

local ROLE = {}

ROLE.nameraw = "kangaroo"
ROLE.name = "Kangaroo"
ROLE.nameplural = "Kangaroos"
ROLE.nameext = "a Kangaroo"
ROLE.nameshort = "roo"

ROLE.desc = [[You are {role}! As {adetective}, HQ has given
you special resources to find the {traitors}.

You can protect another player by grabbing
them and placing them in your pouch.

You can let them out at any time, and
they can choose to leave after being in
your pouch for some time.

Press {menukey} to receive your equipment!]]
ROLE.shortdesc = "Can grab a player and put them in their pouch for protection"

ROLE.team = ROLE_TEAM_DETECTIVE

ROLE.convars = {
    {
        cvar = "ttt_kangaroo_jump_bonus",
        type = ROLE_CONVAR_TYPE_NUM,
        decimal = 0
    },
    {
        cvar = "ttt_kangaroo_melee_damage_bonus",
        type = ROLE_CONVAR_TYPE_NUM,
        decimal = 2
    },
    {
        cvar = "ttt_kangaroo_melee_push_bonus",
        type = ROLE_CONVAR_TYPE_NUM,
        decimal = 0
    },
    {
        cvar = "ttt_kangaroo_release_time",
        type = ROLE_CONVAR_TYPE_NUM,
        decimal = 0
    }
}

ROLE.translations = {
    ["english"] = {
        ["roo_grabber_help_pri"] = "{primaryfire} to grab a player.",
        ["roo_grabber_help_sec"] = "{secondaryfire} to let them go.",
        ["kangaroo_hud_holding"] = "Holding: {name}",
        ["kangaroo_hud_held"] = "Held by: {name}"
    }
}

-------------
-- CONVARS --
-------------

local kangaroo_release_time = CreateConVar("ttt_kangaroo_release_time", "15", FCVAR_REPLICATED, "The amount of time (in seconds) before a held player can release themselves", 1, 120)
local kangaroo_jump_bonus = CreateConVar("ttt_kangaroo_jump_bonus", "40", FCVAR_REPLICATED, "The amount of extra jump power a kangaroo should have", 0, 320)
local kangaroo_melee_damage_bonus = CreateConVar("ttt_kangaroo_melee_damage_bonus", "1", FCVAR_REPLICATED, "Damage bonus that the kangaroo has when using melee weapons (e.g. 0.5 = 50% extra damage)", 0, 1)
local kangaroo_melee_push_bonus = CreateConVar("ttt_kangaroo_melee_push_bonus", "395", FCVAR_REPLICATED, "The amount of extra melee push power a kangaroo should have", 0, 790)

if SERVER then

    --------------
    -- GRABBING --
    --------------

    KANGAROO = {
        playerWeapons = {}
    }

    local function Kangaroo_KeyPress(ply, key)
        if not IsPlayer(ply) then return end
        if key ~= IN_USE then return end
        if not ply:Alive() or ply:IsSpec() then return end

        local startTime = ply.TTTKangarooGrabStart
        if not startTime then return end

        local duration = kangaroo_release_time:GetInt()
        if startTime + duration > CurTime() then return end

        local kangaroo = player.GetBySteamID64(ply.TTTKangarooGrabbed)
        if not kangaroo or not IsPlayer(kangaroo) then return end

        kangaroo:ReleaseKangarooPlayer("You have jumped out of the " .. ROLE_STRINGS[ROLE_KANGAROO] .. "'s pouch!")
    end

    function plymeta:ReleaseKangarooPlayer(message)
        local grabbed = player.GetBySteamID64(self.TTTKangarooHeld)
        if not grabbed or not IsPlayer(grabbed) then return end

        local hp = grabbed:Health()
        local maxhealth = grabbed:GetMaxHealth()

        -- Set this to prevent the player from getting their loadout back
        grabbed.Resurrecting = true
        grabbed:ClearProperty("TTTKangarooGrabbed", grabbed)
        grabbed:ClearProperty("TTTKangarooGrabStart", grabbed)
        self:ClearProperty("TTTKangarooHeld", self)
        grabbed:SetParent(nil)
        grabbed:SpectateEntity(nil)
        grabbed:UnSpectate()
        grabbed:DrawViewModel(true)
        grabbed:DrawWorldModel(true)
        grabbed:SetNoDraw(false)
        if IsValid(grabbed.hat) then
            grabbed.hat:SetNoDraw(false)
        end
        grabbed:Spawn()
        grabbed:SetHealth(hp)
        grabbed:SetMaxHealth(maxhealth)

        if grabbed.TTTKangarooEquipment then
            grabbed.equipment_items = grabbed.TTTKangarooEquipment
            grabbed:SendEquipment()
            grabbed.TTTKangarooEquipment = nil
        end
        if grabbed.TTTKangarooCredits then
            grabbed:SetCredits(grabbed.TTTKangarooCredits)
            grabbed.TTTKangarooCredits = nil
        end
        local pos = self:GetPos()
        grabbed:SetPos(FindRespawnLocation(pos) or pos)
        grabbed:SetEyeAngles(Angle(0, self:GetAngles().y, 0))

        local sID64 = grabbed:SteamID64()
        for _, data in ipairs(KANGAROO.playerWeapons[sID64]) do
            local wep = grabbed:Give(data.class)
            if not IsValid(wep) then continue end

            if wep.SetClip1 then
                wep:SetClip1(data.clip1)
            end

            if wep.SetClip2 then
                wep:SetClip2(data.clip2)
            end

            if TTTPAP and data.PAPUpgrade then
                TTTPAP:ApplyUpgrade(wep, data.PAPUpgrade)
            end
        end
        KANGAROO.playerWeapons[sID64] = nil

        grabbed:QueueMessage(MSG_PRINTBOTH, message)
    end

    local function Kangaroo_PlayerDeath(victim, infl, attacker)
        if not IsPlayer(victim) then return end
        if not victim:IsKangaroo() then return end

        victim:ReleaseKangarooPlayer(victim:Nick() .. " died and you have been dropped!")
    end

    local function Kangaroo_PlayerDisconnected(ply)
        if not ply:IsKangaroo() then return end

        ply:ReleaseKangarooPlayer(ply:Nick() .. " disconnected and you have been dropped!")
    end

    local function Kangaroo_TTTOnRoleAbilityDisabled(ply)
        if not IsPlayer(ply) then return end
        if not ply:IsKangaroo() then return end

        ply:ReleaseKangarooPlayer(ply:Nick() .. " felt weak and dumped you out!")
    end

    local function Kangaroo_PlayerCanPickupWeapon(ply, wep)
        if not IsValid(ply) then return end

        if ply.TTTKangarooGrabbed then return false end
    end

    local function Kangaroo_TTTCanUseTraitorButton(ent, ply)
        if not IsValid(ply) then return end

        if ply.TTTKangarooGrabbed then return false end
    end

    -------------
    -- CLEANUP --
    -------------

    local defaultJumpPower = 160
    AddHook("TTTPrepareRound", "Kangaroo_PrepareRound", function()
        for _, v in PlayerIterator() do
            v:SetJumpPower(defaultJumpPower)
            v.TTTKangarooCredits = nil
            v.TTTKangarooEquipment = nil
            v:ClearProperty("TTTKangarooGrabbed", v)
            v:ClearProperty("TTTKangarooGrabStart", v)
            v:ClearProperty("TTTKangarooHeld", v)
        end
        table.Empty(KANGAROO.playerWeapons)
    end)

    ----------------
    -- JUMP POWER --
    ----------------

    AddHook("TTTPlayerRoleChanged", "Kangaroo_TTTPlayerRoleChanged", function(ply, oldRole, newRole)
        if oldRole == ROLE_KANGAROO then
            ply:ReleaseKangarooPlayer(ply:Nick() .. " lost their strength and dumped you out!")
            ply:SetJumpPower(defaultJumpPower)
        elseif newRole == ROLE_KANGAROO then
            local jump_bonus = kangaroo_jump_bonus:GetInt()
            if jump_bonus > 0 then
                ply:SetJumpPower(defaultJumpPower + jump_bonus)
            end
        end
    end)

    ------------------
    -- MELEE DAMAGE --
    ------------------

    local function Kangaroo_ScalePlayerDamage(ply, hitgroup, dmginfo)
        if GetRoundState() ~= ROUND_ACTIVE then return end
        if not IsPlayer(ply) then return end

        local att = dmginfo:GetAttacker()
        if not IsPlayer(att) then return end
        if ply == att then return end
        if not att:IsKangaroo() then return end

        -- Only scale melee damage
        if not dmginfo:IsDamageType(DMG_CLUB) and not dmginfo:IsDamageType(DMG_SLASH) then return end

        local scale = kangaroo_melee_damage_bonus:GetFloat()
        dmginfo:ScaleDamage(1 + scale)
    end

    ----------------
    -- PUSH FORCE --
    ----------------

    local function Kangaroo_TTTPlayerPushForce(ply, pusher, pushforce)
        if GetRoundState() ~= ROUND_ACTIVE then return end
        if not IsPlayer(pusher) then return end
        if not pusher:IsKangaroo() then return end

        local melee_push_bonus = kangaroo_melee_push_bonus:GetInt()
        if melee_push_bonus <= 0 then return end

        return pushforce + melee_push_bonus
    end

    ------------------
    -- REGISTRATION --
    ------------------

    ROLE.registeredhooks = {
        ["KeyPress"] = Kangaroo_KeyPress,
        ["PlayerCanPickupWeapon"] = Kangaroo_PlayerCanPickupWeapon,
        ["PlayerDeath"] = Kangaroo_PlayerDeath,
        ["PlayerDisconnected"] = Kangaroo_PlayerDisconnected,
        ["ScalePlayerDamage"] = Kangaroo_ScalePlayerDamage,
        ["TTTCanUseTraitorButton"] = Kangaroo_TTTCanUseTraitorButton,
        ["TTTOnRoleAbilityDisabled"] = Kangaroo_TTTOnRoleAbilityDisabled,
        ["TTTPlayerPushForce"] = Kangaroo_TTTPlayerPushForce
    }

end

if CLIENT then

    ---------
    -- HUD --
    ---------

    local function Kangaroo_TTTHUDInfoPaint(cli, label_left, label_top, active_labels)
        if not cli.TTTKangarooGrabbed and not cli.TTTKangarooHeld then return end

        local text
        local name
        if cli.TTTKangarooGrabbed then
            local kangaroo = player.GetBySteamID64(cli.TTTKangarooGrabbed)
            if kangaroo and IsPlayer(kangaroo) then
                text = "kangaroo_hud_held"
                name = kangaroo:Nick()
            end
        elseif cli.TTTKangarooHeld then
            local grabbed = player.GetBySteamID64(cli.TTTKangarooHeld)
            if grabbed and IsPlayer(grabbed) then
                text = "kangaroo_hud_holding"
                name = grabbed:Nick()
            end
        end

        if not text or not name then return end

        surface.SetFont("TabLarge")
        surface.SetTextColor(255, 255, 255, 230)

        text = LANG.GetParamTranslation(text, { name = name })
        local _, h = surface.GetTextSize(text)

        -- Move this up based on how many other labels there are
        label_top = label_top + (20 * #active_labels)
        label_left = label_left + 20

        surface.SetTextPos(label_left, ScrH() - label_top - h)
        surface.DrawText(text)

        -- Track that the label was added so others can position accurately
        TableInsert(active_labels, "kangaroo")
    end

    surface.CreateFont("KangarooRelease", {
        font = "Trebuchet24",
        size = 18,
        weight = 600
    })

    local client
    local margin = 10
    local width, height = 200, 25
    local x = ScrW() / 2 - width / 2
    local y = margin / 2 + height
    local colors = {
        background = Color(30, 60, 100, 222),
        fill = Color(75, 150, 255, 255)
    }
    local function Kangaroo_HUDPaint()
        if not IsPlayer(client) then
            client = LocalPlayer()
        end
        if not IsPlayer(client) then return end
        if not client:Alive() or client:IsSpec() then return end

        local startTime = client.TTTKangarooGrabStart
        if not startTime then return end

        local duration = kangaroo_release_time:GetInt()
        local percentage = (CurTime() - startTime) / duration
        CRHUD:PaintBar(8, x, y, width, height, colors, percentage)
        draw.TextShadow({
            text = "The " .. ROLE_STRINGS[ROLE_KANGAROO] .. " has a hold of you!",
            font = "KangarooRelease",
            pos = { ScrW() / 2, y - height + 3 },
            color = COLOR_WHITE,
            xalign = TEXT_ALIGN_CENTER
        }, 1, 255)
        draw.SimpleText("RELEASE PROGRESS", "KangarooRelease", ScrW() / 2, y + 3, COLOR_WHITE, TEXT_ALIGN_CENTER)
        if percentage >= 1 then
            draw.TextShadow({
                text = "Press " .. Key("+use", "USE") .. " to release yourself",
                font = "KangarooRelease",
                pos = { ScrW() / 2, y + height + 3 },
                color = COLOR_WHITE,
                xalign = TEXT_ALIGN_CENTER
            }, 1, 255)
        end
    end

    --------------
    -- TUTORIAL --
    --------------

    AddHook("TTTTutorialRoleText", "Kangaroo_TTTTutorialRoleText", function(role, titleLabel)
        if role ~= ROLE_KANGAROO then return end

        local T = LANG.GetTranslation
        local roleColor = ROLE_COLORS[ROLE_DETECTIVE]

        local html = "The " .. ROLE_STRINGS[ROLE_KANGAROO] .. " is a <span style='color: rgb(" .. roleColor.r .. ", " .. roleColor.g .. ", " .. roleColor.b .. ")'>" .. T("detective") .. " role</span> who has the ability to grab another player and put them in their pouch for protection."

        html = html .. "<span style='display: block; margin-top: 10px;'>Players in the " .. ROLE_STRINGS[ROLE_KANGAROO] .. "'s pouch <span style='color: rgb(" .. roleColor.r .. ", " .. roleColor.g .. ", " .. roleColor.b .. ")'>can be released</span> at any time, but also can <span style='color: rgb(" .. roleColor.r .. ", " .. roleColor.g .. ", " .. roleColor.b .. ")'>release themselves</span> after " .. kangaroo_release_time:GetInt() .. " second(s).</span>"

        local bonuses = {}
        local jump_bonus = kangaroo_jump_bonus:GetInt()
        if jump_bonus > 0 then
            TableInsert(bonuses, "jump height")
        end

        local melee_damage_bonus = kangaroo_melee_damage_bonus:GetFloat()
        if melee_damage_bonus > 0 then
            TableInsert(bonuses, "melee damage")
        end

        local melee_push_bonus = kangaroo_melee_push_bonus:GetInt()
        if melee_push_bonus > 0 then
            TableInsert(bonuses, "melee push force")
        end

        if #bonuses > 0 then
            html = html .. "<span style='display: block; margin-top: 10px;'>The " .. ROLE_STRINGS[ROLE_KANGAROO] .. " <span style='color: rgb(" .. roleColor.r .. ", " .. roleColor.g .. ", " .. roleColor.b .. ")'>has the following bonuses</span>:<ul>"
            for _, b in ipairs(bonuses) do
                html = html .. "<li>" .. b .. "</li>"
            end
            html = html .. "</ul></span>"
        end

        return html
    end)

    ------------------
    -- REGISTRATION --
    ------------------

    ROLE.registeredhooks = {
        ["HUDPaint"] = Kangaroo_HUDPaint,
        ["TTTHUDInfoPaint"] = Kangaroo_TTTHUDInfoPaint
    }

end

RegisterRole(ROLE)