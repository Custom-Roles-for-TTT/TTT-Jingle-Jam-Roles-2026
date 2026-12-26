AddCSLuaFile()

local hook = hook
local ipairs = ipairs
local net = net
local player = player
local table = table

local AddHook = hook.Add
local RemoveHook = hook.Remove
local PlayerIterator = player.Iterator
local TableInsert = table.insert

local ROLE = {}

ROLE.nameraw = "trainer"
ROLE.name = "Trainer"
ROLE.nameplural = "Trainers"
ROLE.nameext = "a Trainer"
ROLE.nameshort = "trn"

ROLE.desc = [[You are {role}! Use your Friend Cube to capture
a Friend and force them to battle a target for you.

If they kill the target, you get a secondary win for the round.

Be careful, though! If they die, so do you!]]
ROLE.shortdesc = "Can capture a Friend and force them to battle for you"

ROLE.team = ROLE_TEAM_JESTER

ROLE.convars = {
    {
        cvar = "ttt_trainer_battle_time",
        type = ROLE_CONVAR_TYPE_NUM,
        decimal = 0
    },
    {
        cvar = "ttt_trainer_damage_scale",
        type = ROLE_CONVAR_TYPE_NUM,
        decimal = 2
    }
}

ROLE.translations = {
    ["english"] = {
        ["trainer_friend_hud"] = "Captured Friend: {name}",
        ["trainer_battle_hud"] = "Battle time remaining: {time}",
        ["ev_win_trainer"] = "The {role} and their Friend battled their way to victory!",
        ["ev_trainer_capture"] = "{trainer} captured a Friend: {friend}",
        ["score_trainer_captured"] = "Captured",
        ["hilite_win_trainer"] = "THE {trainer} AND THEIR {friend} WIN"
    }
}

-- Track when the trainer wins
local trainer_wins = false
local function ResetTrainerWin()
    trainer_wins = false
end
AddHook("TTTPrepareRound", "Trainer_WinTracking_TTTPrepareRound", ResetTrainerWin)
AddHook("TTTBeginRound", "Trainer_WinTracking_TTTBeginRound", ResetTrainerWin)

local function IsLivingPlayer(ply)
    return IsPlayer(ply) and ply:Alive() and not ply:IsSpec()
end

-------------
-- CONVARS --
-------------

local battle_time = CreateConVar("ttt_trainer_battle_time", "30", FCVAR_REPLICATED, "How long (in seconds) a battle should last at maximum. 0 = no maximum", 0, 180)

if SERVER then

    util.AddNetworkString("TTT_TrainerSetWin")
    util.AddNetworkString("TTT_TrainerCapture")
    util.AddNetworkString("TTT_TrainerCaptureEffect")
    util.AddNetworkString("TTT_ResetTrainerWins")

    -------------
    -- CONVARS --
    -------------

    local damage_scale = CreateConVar("ttt_trainer_damage_scale", "1.5", FCVAR_NONE, "The damage scale for a Trainer's Friend when attacking their assigned target", 1, 3)

    ----------------
    -- WIN CHECKS --
    ----------------

    local function Trainer_TTTWinCheckComplete(win_type)
        if win_type == WIN_NONE then return end
        if not trainer_wins then return end
        if not player.IsRoleLiving(ROLE_TRAINER) then return end

        net.Start("TTT_TrainerSetWin")
        net.Broadcast()
    end

    AddHook("Initialize", "Trainer_Initialize", function()
        WIN_TRAINER = GenerateNewWinID(ROLE_TRAINER)
        EVENT_TRAINER_CAPTURE = GenerateNewEventID(ROLE_TRAINER)
    end)

    -------------------
    -- ROLE FEATURES --
    -------------------

    local function Trainer_ScalePlayerDamage(ply, hitgroup, dmginfo)
        if GetRoundState() ~= ROUND_ACTIVE then return end
        if not IsPlayer(ply) then return end

        local att = dmginfo:GetAttacker()
        if not IsPlayer(att) then return end
        if ply == att then return end
        if not att.TTTIsTrainerFriend then return end

        -- A Trainer's Friend can only damage their assigned target
        if att.TTTTrainerTarget ~= ply then
            dmginfo:SetDamage(0)
            dmginfo:ScaleDamage(0)
            return
        end

        if att:IsRoleAbilityDisabled() then return end

        -- Otherwise scale the damage by the convar value
        dmginfo:ScaleDamage(damage_scale:GetFloat())
    end

    local function Trainer_DoPlayerDeath(ply, attacker, dmginfo)
        if GetRoundState() ~= ROUND_ACTIVE then return end
        if not IsPlayer(ply) then return end

        -- If the Trainer dies, clear target state
        if ply:IsTrainer() and ply:TrainerHasFriend() then
            local friend = ply.TTTTrainerFriend
            if IsPlayer(friend.TTTTrainerTarget) then
                friend.TTTTrainerTarget:ClearProperty("TTTIsTrainerFriendTarget", {ply, friend})
                friend:ClearProperty("TTTTrainerTarget", {ply, friend})
            end
            friend:QueueMessage(MSG_PRINTBOTH, "Your " .. ROLE_STRINGS[ROLE_TRAINER] .. " has been killed and they take you with them")
            friend:Kill()
        end

        -- If the Trainer's Friend dies
        if ply.TTTIsTrainerFriend and IsPlayer(ply.TTTTrainer) then
            -- Kill the trainer that they belong to too
            ply.TTTTrainer:QueueMessage(MSG_PRINTBOTH, "Your " .. ROLE_STRINGS[ROLE_FRIEND] .. " has lost their battle")
            ply.TTTTrainer:Kill()
        end

        -- If a Trainer's Friend's target dies, the battle is over
        if ply.TTTIsTrainerFriendTarget then
            for _, p in PlayerIterator() do
                if not p:IsActiveTrainer() then continue end
                if not p:TrainerHasFriend() then continue end

                -- If the player who died was a Trainer's Friend's target, return that Friend to the Friend Cube
                if p.TTTTrainerFriend.TTTTrainerTarget == ply then
                    ply.TTTTrainerKilled = p
                    trainer_wins = true
                    p:QueueMessage(MSG_PRINTBOTH, "Your " .. ROLE_STRINGS[ROLE_FRIEND] .. " has won their battle! You can now relax... or risk a few more battles for fun")
                    p:TrainerReturn()
                end
            end
        end
    end

    local function Trainer_PlayerCanPickupWeapon(ply, wep)
        if not IsValid(ply) then return end

        if ply.TTTIsTrainerFriend and not IsPlayer(ply.TTTTrainerTarget) then return false end
    end

    -----------
    -- KARMA --
    -----------

    -- Prevent karma changes for Trainer's Friend
    local function Trainer_TTTKarmaGivePenalty(ply, penalty, victim)
        if IsPlayer(victim) and ply.TTTIsTrainerFriend then
            return true
        end
    end
    local function Trainer_TTTKarmaGiveReward(ply, reward, victim)
        if IsPlayer(victim) and ply.TTTIsTrainerFriend then
            return true
        end
    end

    ----------------------
    -- PLAYER FUNCTIONS --
    ----------------------

    local plymeta = FindMetaTable("Player")
    if not plymeta then return end

    local capturesound = Sound("trainer/return.mp3")
    local releasesound = Sound("trainer/summon.mp3")

    local playerWeapons = {}

    local function DoCapture(trainer, target)
        net.Start("TTT_TrainerCaptureEffect")
            net.WriteBool(true)
            net.WriteVector(target:GetPos())
        net.Broadcast()

        target:EmitSound(capturesound)

        target:Spectate(OBS_MODE_CHASE)
        target:SpectateEntity(trainer)
        target:DrawViewModel(false)
        target:DrawWorldModel(false)
        target:SetNoDraw(true)
        if IsValid(target.hat) then
            target.hat:SetNoDraw(true)
        end

        local sID64 = target:SteamID64()

        playerWeapons[sID64] = {}

        local active = target:GetActiveWeapon()
        for _, v in pairs(target:GetWeapons()) do
            local class = WEPS.GetClass(v)
            TableInsert(playerWeapons[sID64], {
                class = class,
                clip1 = v:Clip1(),
                clip2 = v:Clip2(),
                PAPUpgrade = v.PAPUpgrade,
                active = v == active
            })
            target:StripWeapon(class)
        end

        target:SetFOV(0, 0.2)

        target.TTTTraitorCredits = target:GetCredits()
        target.TTTTraitorEquipment = target.equipment_items
    end

    function plymeta:TrainerHasFriend()
        return IsLivingPlayer(self.TTTTrainerFriend)
    end

    function plymeta:TrainerCapture(target)
        if not IsLivingPlayer(target) then return end
        if target.TTTIsTrainerFriend then return end
        if self:TrainerHasFriend() then return end
        if not self:IsActiveTrainer() then return end
        if self:IsRoleAbilityDisabled() then return end

        DoCapture(self, target)

        net.Start("TTT_TrainerCapture")
            net.WriteString(self:Nick())
            net.WriteString(target:Nick())
        net.Broadcast()

        target:QueueMessage(MSG_PRINTBOTH, "You have been captured by " .. ROLE_STRINGS_EXT[ROLE_TRAINER] .. "!")
        self:SetProperty("TTTTrainerFriend", target)
        target.TTTTrainer = self
        target.TTTIsTrainerFriend = true
        target:SetRole(ROLE_FRIEND)
        target:StripRoleWeapons()
        SendFullStateUpdate()
    end

    function plymeta:TrainerBattle(target, pos, ang)
        if not IsLivingPlayer(target) then return end
        if not self:TrainerHasFriend() then return end
        if not self:IsActiveTrainer() then return end
        if self:IsRoleAbilityDisabled() then return end

        local friend = self.TTTTrainerFriend

        -- SELF

        local wep = self:GetWeapon("weapon_trn_friendcube")
        if IsValid(wep) then
            if wep.PAPUpgrade then
                self.TTTTrainerPAPUpgrade = wep.PAPUpgrade
            end
            wep:Remove()
        end

        -- TARGET

        target:SetProperty("TTTIsTrainerFriendTarget", true, {self, friend})

        -- FRIEND

        friend:QueueMessage(MSG_PRINTBOTH, "Your " .. ROLE_STRINGS[ROLE_TRAINER] .. " is sending you to battle " .. target:Nick() .. "!")
        friend:SetProperty("TTTTrainerTarget", target, {self, friend})

        local hp = friend:Health()
        local maxhealth = friend:GetMaxHealth()

        -- Set this to prevent the player from getting their loadout back
        friend.Resurrecting = true
        friend:SetParent(nil)
        friend:SpectateEntity(nil)
        friend:UnSpectate()
        friend:DrawViewModel(true)
        friend:DrawWorldModel(true)
        friend:SetNoDraw(false)
        if IsValid(friend.hat) then
            friend.hat:SetNoDraw(false)
        end
        friend:Spawn()
        friend:SetHealth(hp)
        friend:SetMaxHealth(maxhealth)

        if friend.TTTTrainerEquipment then
            friend.equipment_items = friend.TTTTrainerEquipment
            friend:SendEquipment()
            friend.TTTTrainerEquipment = nil
        end
        if friend.TTTTrainerCredits then
            friend:SetCredits(friend.TTTTrainerCredits)
            friend.TTTTrainerCredits = nil
        end

        timer.Simple(0, function()
            if not IsValid(friend) then return end
            friend:SetPos(pos)
            friend:SetEyeAngles(Angle(0, ang.y, 0))
        end)

        local sID64 = friend:SteamID64()
        local active
        for _, data in ipairs(playerWeapons[sID64]) do
            wep = friend:Give(data.class)
            if not IsValid(wep) then continue end

            if wep.SetClip1 then
                wep:SetClip1(data.clip1)
            end

            if wep.SetClip2 then
                wep:SetClip2(data.clip2)
            end

            if data.active then
                active = data.class
            end

            if TTTPAP and data.PAPUpgrade then
                TTTPAP:ApplyUpgrade(wep, data.PAPUpgrade)
            end
        end
        playerWeapons[sID64] = nil

        if active then
            friend:SelectWeapon(active)
        end

        net.Start("TTT_TrainerCaptureEffect")
            net.WriteBool(false)
            net.WriteVector(pos)
        net.Broadcast()

        friend:EmitSound(releasesound)

        -- Start a timer to automatically return the player to their cube if the battle isn't over yet
        local battleTime = battle_time:GetInt()
        if battleTime > 0 then
            friend:SetProperty("TTTTrainerBattleEnd", CurTime() + battleTime, {self, friend})

            local trainer = self
            timer.Create("TTTTrainerBattleTime_" .. sID64, battleTime, 1, function()
                if not IsPlayer(trainer) then return end
                trainer:TrainerReturn()
            end)
        end
    end

    function plymeta:TrainerReturn()
        if not self:TrainerHasFriend() then return end

        local friend = self.TTTTrainerFriend
        timer.Remove("TTTTrainerBattleTime_" .. friend:SteamID64())
        DoCapture(self, friend)
        friend:QueueMessage(MSG_PRINTBOTH, "Battle over! Time for a nice rest in your Friend Cube")
        friend.TTTTrainerTarget:ClearProperty("TTTIsTrainerFriendTarget", {self, friend})
        friend:ClearProperty("TTTTrainerTarget", {self, friend})

        -- If this was PAP'd, reapply the upgrade, heal the Friend, and give them maximum ammo
        local wep = self:Give("weapon_trn_friendcube")
        if TTTPAP and self.TTTTrainerPAPUpgrade then
            TTTPAP:ApplyUpgrade(wep, self.TTTTrainerPAPUpgrade)

            friend:SetHealth(friend:GetMaxHealth())
            for weap, _ in ipairs(friend:GetWeapons()) do
                if weap.Primary and weap.Primary.ClipSize and weap.Primary.ClipSize > 0 then
                    weap:SetClip1(weap.Primary.ClipSize)
                end

                if weap.Secondary and weap.Secondary.ClipSize and weap.Secondary.ClipSize > 0 then
                    weap:SetClip2(weap.Secondary.ClipSize)
                end
            end
        end

        self:SelectWeapon("weapon_trn_friendcube")
    end

    -------------
    -- CLEANUP --
    -------------

    AddHook("TTTPrepareRound", "Trainer_PrepareRound", function()
        for _, v in PlayerIterator() do
            v:ClearProperty("TTTTrainerFriend")
            v:ClearProperty("TTTTrainerTarget")
            v:ClearProperty("TTTIsTrainerFriendTarget")
            v.TTTTrainer = nil
            v.TTTTrainerKilled = nil
            v.TTTIsTrainerFriend = nil
            v.TTTTrainerCredits = nil
            v.TTTTrainerEquipment = nil
            v.TTTTrainerPAPUpgrade = nil
            timer.Remove("TTTTrainerBattleTime_" .. v:SteamID64())
        end

        net.Start("TTT_ResetTrainerWins")
        net.Broadcast()
    end)

    AddHook("TTTBeginRound", "Trainer_TTTBeginRound", function()
        net.Start("TTT_ResetTrainerWins")
        net.Broadcast()
    end)

    local function Trainer_TTTEndRound()
        table.Empty(playerWeapons)
    end

    ------------------
    -- REGISTRATION --
    ------------------

    ROLE.registeredhooks = {
        ["DoPlayerDeath"] = Trainer_DoPlayerDeath,
        ["PlayerCanPickupWeapon"] = Trainer_PlayerCanPickupWeapon,
        ["ScalePlayerDamage"] = Trainer_ScalePlayerDamage,
        ["TTTEndRound"] = Trainer_TTTEndRound,
        ["TTTKarmaGivePenalty"] = Trainer_TTTKarmaGivePenalty,
        ["TTTKarmaGiveReward"] = Trainer_TTTKarmaGiveReward,
        ["TTTWinCheckComplete"] = Trainer_TTTWinCheckComplete
    }
end

if CLIENT then

    local halo = halo
    local math = math
    local surface = surface

    local HaloAdd = halo.Add
    local MathCos = math.cos
    local MathPi = math.pi
    local MathRand = math.Rand
    local MathSin = math.sin

    -------------
    -- CONVARS --
    -------------

    local hide_role = GetConVar("ttt_hide_role")

    -------------
    -- EFFECTS --
    -------------

    local client = nil

    local captureVelocity = Vector(0, 0, 20)
    local releaseVelocity = Vector(0, 0, 20)
    local effectMax = 1.5
    local effectCapture
    local effectPos
    local effectStart
    net.Receive("TTT_TrainerCaptureEffect", function()
        effectCapture = net.ReadBool()
        effectPos = net.ReadVector()
        effectStart = CurTime()
    end)

    local function Trainer_Effect_TTTPlayerAliveClientThink(cli, ply)
        if not effectStart then return end

        -- Change the radius over time so it appears to go in or out, based on whether we're doing a capture or release
        local radius = CurTime() - effectStart
        if effectCapture then
            radius = effectMax - radius
        end

        if radius > 0 and radius < effectMax then
            local pos = effectPos
            if not ply.TrainerEffectEmitter then ply.TrainerEffectEmitter = ParticleEmitter(pos) end
            if not ply.TrainerEffectNextPart then ply.TrainerEffectNextPart = CurTime() end
            if not ply.TrainerEffectDir then ply.TrainerEffectDir = 0 end
            pos = effectPos + Vector(0, 0, 30)
            radius = radius * UNITS_PER_METER

            -- Use DistToSqr as it's more efficient and this is called very frequently
            -- 9000000 = 3000^2
            if ply.TrainerEffectNextPart < CurTime() and cli:GetPos():DistToSqr(pos) <= 9000000 then
                for _ = 1, 24 do
                    ply.TrainerEffectEmitter:SetPos(pos)
                    ply.TrainerEffectNextPart = CurTime() + 0.02
                    ply.TrainerEffectDir = ply.TrainerEffectDir + MathPi / 12
                    local vec = Vector(MathSin(ply.TrainerEffectDir) * radius, MathCos(ply.TrainerEffectDir) * radius, 10)
                    local particle = ply.TrainerEffectEmitter:Add("particle/wisp.vmt", pos + vec)
                    particle:SetVelocity(effectCapture and captureVelocity or releaseVelocity)
                    particle:SetDieTime(0.5)
                    particle:SetStartAlpha(200)
                    particle:SetEndAlpha(0)
                    particle:SetStartSize(3)
                    particle:SetEndSize(2)
                    particle:SetRoll(MathRand(0, MathPi))
                    particle:SetRollDelta(0)
                    local color = ROLE_COLORS[ROLE_TRAINER]
                    particle:SetColor(color.r, color.g, color.b)
                end
                ply.TrainerEffectDir = ply.TrainerEffectDir + 0.02
            end
        else
            if ply.TrainerEffectEmitter then
                ply.TrainerEffectEmitter:Finish()
                ply.TrainerEffectEmitter = nil
                ply.TrainerEffectDir = nil
                ply.TrainerEffectNextPart = nil
            end
            effectStart = nil
        end
    end

    ------------------
    -- HIGHLIGHTING --
    ------------------

    local vision_enabled = false

    local function EnableTrainerTargetHighlights()
        AddHook("PreDrawHalos", "Trainer_Highlight_PreDrawHalos", function()
            HaloAdd({client.TTTTrainerFriend.TTTTrainerTarget}, ROLE_COLORS[ROLE_TRAITOR], 1, 1, 1, true, true)
            HaloAdd({client.TTTTrainerFriend}, ROLE_COLORS[ROLE_INNOCENT], 1, 1, 1, true, true)
        end)
    end

    local function EnableFriendTargetHighlights()
        AddHook("PreDrawHalos", "Trainer_Highlight_PreDrawHalos", function()
            HaloAdd({client.TTTTrainerTarget}, ROLE_COLORS[ROLE_TRAITOR], 1, 1, 1, true, true)
        end)
    end

    AddHook("TTTUpdateRoleState", "Trainer_Highlight_TTTUpdateRoleState", function()
        client = LocalPlayer()

        -- Disable highlights on role change
        if vision_enabled then
            RemoveHook("PreDrawHalos", "Trainer_Highlight_PreDrawHalos")
            vision_enabled = false
        end
    end)

    local function Trainer_Highlight_Think()
        if not IsLivingPlayer(client) then return end

        if client:IsTrainer() and IsLivingPlayer(client.TTTTrainerFriend) and IsLivingPlayer(client.TTTTrainerFriend.TTTTrainerTarget) and not client:IsRoleAbilityDisabled() then
            if not vision_enabled then
                EnableTrainerTargetHighlights()
                vision_enabled = true
            end
        elseif client:IsFriend() and IsLivingPlayer(client.TTTTrainerTarget) and not client:IsRoleAbilityDisabled() then
            if not vision_enabled then
                EnableFriendTargetHighlights()
                vision_enabled = true
            end
        else
            vision_enabled = false
        end

        if not vision_enabled then
            RemoveHook("PreDrawHalos", "Trainer_Highlight_PreDrawHalos")
        end
    end

    ROLE.istargethighlighted = function(ply, target)
        if not IsLivingPlayer(target) then return end

        if ply:IsTrainer() then
            local friend = client.TTTTrainerFriend
            if not IsLivingPlayer(friend) then return end

            local highlighted = target == friend
            if IsLivingPlayer(friend.TTTTrainerTarget) then
                highlighted = highlighted or target == friend.TTTTrainerTarget
            end

            return highlighted
        elseif ply:IsFriend() then
            return target == ply.TTTTrainerTarget
        end
        return false
    end

    ---------------
    -- TARGET ID --
    ---------------

    -- Show skull icon over the target's head
    local function Trainer_TTTTargetIDPlayerTargetIcon(ply, cli, showJester)
        if (cli:IsTrainer() or cli:IsFriend()) and ply.TTTIsTrainerFriendTarget and not cli:IsRoleAbilityDisabled() then
            return "kill", true, ROLE_COLORS_SPRITE[cli:GetRole()], "down"
        end
    end

    local function Trainer_TTTTargetIDPlayerText(ent, cli, text, col, secondary_text)
        if (cli:IsTrainer() or cli:IsFriend()) and IsPlayer(ent) and ent.TTTIsTrainerFriendTarget and not cli:IsRoleAbilityDisabled() then
            return LANG.GetTranslation("target_current_target"), ROLE_COLORS_RADAR[cli:GetRole()], secondary_text
        end
    end

    ROLE.istargetidoverridden = function(ply, target, showJester)
        if not ply:IsTrainer() and not ply:IsFriend() then return end
        if not IsPlayer(target) then return end
        if ply:IsRoleAbilityDisabled() then return end

        ------ icon,  ring,  text
        return false, false, target.TTTIsTrainerFriendTarget
    end

    ---------
    -- HUD --
    ---------

    local function DrawBattleHUD(ply, label_left, label_top, active_labels)
        local remaining = ply.TTTTrainerBattleEnd - CurTime()
        if remaining <= 0 then return end

        surface.SetFont("TabLarge")
        surface.SetTextColor(255, 255, 255, 230)

        local text = LANG.GetParamTranslation("trainer_battle_hud", { time = util.SimpleTime(remaining, "%02i:%02i") })
        local _, h = surface.GetTextSize(text)

        -- Move this up again for the label we just rendered
        label_top = label_top + 20

        surface.SetTextPos(label_left, ScrH() - label_top - h)
        surface.DrawText(text)

        -- Track that the label was added so others can position accurately
        TableInsert(active_labels, "trainerBattle")
    end

    local function Trainer_TTTHUDInfoPaint(cli, label_left, label_top, active_labels)
        if hide_role:GetBool() then return end

        local friend = cli.TTTTrainerFriend
        if cli:IsTrainer() and IsLivingPlayer(friend) then
            surface.SetFont("TabLarge")
            surface.SetTextColor(255, 255, 255, 230)

            local text = LANG.GetParamTranslation("trainer_friend_hud", { name = friend:Nick() })
            local _, h = surface.GetTextSize(text)

            -- Move this up based on how many other labels there are
            label_top = label_top + (20 * #active_labels)

            surface.SetTextPos(label_left, ScrH() - label_top - h)
            surface.DrawText(text)

            -- Track that the label was added so others can position accurately
            TableInsert(active_labels, "trainerFriend")

            if IsLivingPlayer(friend.TTTTrainerTarget) then
                DrawBattleHUD(friend, label_left, label_top, active_labels)
            end
        elseif IsLivingPlayer(cli.TTTTrainerTarget) then
            DrawBattleHUD(cli, label_left, label_top, active_labels)
        end
    end

    -------------
    -- SCORING --
    -------------

    AddHook("TTTSyncWinIDs", "Trainer_TTTSyncWinIDs", function()
        WIN_TRAINER = WINS_BY_ROLE[ROLE_TRAINER]
    end)

    AddHook("TTTSyncEventIDs", "Trainer_TTTSyncEventIDs", function()
        EVENT_TRAINER_CAPTURE = EVENTS_BY_ROLE[ROLE_TRAINER]
        local capture_icon = Material("icon16/group_link.png")
        local Event = CLSCORE.DeclareEventDisplay
        local PT = LANG.GetParamTranslation
        Event(EVENT_TRAINER_CAPTURE, {
            text = function(e)
                return PT("ev_trainer_capture", {trainer = e.trn, friend = e.fnd})
            end,
            icon = function(e)
                return capture_icon, "Captured"
            end})
    end)

    net.Receive("TTT_TrainerSetWin", function()
        -- Log the win event with an offset to force it to the end
        trainer_wins = true
        CLSCORE:AddEvent({
            id = EVENT_FINISH,
            win = WIN_TRAINER
        }, 1)
    end)

    net.Receive("TTT_ResetTrainerWins", ResetTrainerWin)

    local function Trainer_TTTEventFinishText(e)
        if e.win == WIN_TRAINER then
            return LANG.GetParamTranslation("ev_win_trainer", { role = string.lower(ROLE_STRINGS[ROLE_TRAINER]) })
        end
    end

    local function Trainer_TTTEventFinishIconText(e, win_string, role_string)
        if e.win == WIN_TRAINER then
            return win_string, ROLE_STRINGS[ROLE_TRAINER]
        end
    end

    net.Receive("TTT_TrainerCapture", function()
        local trainer = net.ReadString()
        local friend = net.ReadString()
        CLSCORE:AddEvent({
            id = EVENT_TRAINER_CAPTURE,
            trn = trainer,
            fnd = friend
        })
    end)

    -- Show who the Trainer captured (if anyone)
    local function Trainer_TTTScoringSummaryRender(ply, roleFileName, groupingRole, roleColor, name, startingRole, finalRole)
        if not IsPlayer(ply) then return end

        if ply:IsTrainer() and IsPlayer(ply.TTTTrainerFriend) then
            return roleFileName, groupingRole, roleColor, name, ply.TTTTrainerFriend:Nick(), LANG.GetTranslation("score_trainer_captured")
        end
    end

    ----------------
    -- SCOREBOARD --
    ----------------

    local function Trainer_TTTScoreboardPlayerRole(ply, cli, color, roleFileName)
        if cli:IsTrainer() and ply:IsFriend() then
            return ROLE_COLORS_SCOREBOARD[ROLE_FRIEND], ROLE_STRINGS_SHORT[ROLE_FRIEND]
        elseif cli:IsFriend() and ply:IsTrainer() then
            return ROLE_COLORS_SCOREBOARD[ROLE_TRAINER], ROLE_STRINGS_SHORT[ROLE_TRAINER]
        end
    end

    ROLE.isscoreboardinfooverridden = function(ply, target)
        ------ name,  role
        return false, (ply:IsTrainer() and target:IsFriend()) or (ply:IsFriend() and target:IsTrainer())
    end

    ----------------
    -- WIN CHECKS --
    ----------------

    local function Trainer_TTTScoringSecondaryWins(wintype, secondary_wins)
        if trainer_wins then
            TableInsert(secondary_wins, {
                rol = ROLE_TRAINER,
                txt = LANG.GetParamTranslation("hilite_win_trainer", { trainer = string.upper(ROLE_STRINGS[ROLE_TRAINER]), friend = string.upper(ROLE_STRINGS[ROLE_FRIEND])}),
                col = ROLE_COLORS[ROLE_TRAINER]
            })
        end
    end

    --------------
    -- TUTORIAL --
    --------------

    AddHook("TTTTutorialRoleText", "Trainer_TTTTutorialRoleText", function(role, titleLabel)
        if role ~= ROLE_TRAINER then return end

        local T = LANG.GetTranslation
        local roleColor = GetRoleTeamColor(ROLE_TEAM_JESTER)

        local html = "The " .. ROLE_STRINGS[ROLE_TRAINER] .. " is a <span style='color: rgb(" .. roleColor.r .. ", " .. roleColor.g .. ", " .. roleColor.b .. ")'>" .. T("jester") .. " role</span> who has the ability to capture a " .. ROLE_STRINGS[ROLE_FRIEND] .. " and <s>force</s><em>encourage</em> them to battle for you."

        html = html .. "<span style='display: block; margin-top: 10px;'>A " .. ROLE_STRINGS[ROLE_FRIEND] .. " can be captured by <span style='color: rgb(" .. roleColor.r .. ", " .. roleColor.g .. ", " .. roleColor.b .. ")'>throwing the Friend Cube</span> at another player.</span>"

        html = html .. "<span style='display: block; margin-top: 10px;'>Once a " .. ROLE_STRINGS[ROLE_FRIEND] .. " is captured, throwing the Friend Cube at a different player will <span style='color: rgb(" .. roleColor.r .. ", " .. roleColor.g .. ", " .. roleColor.b .. ")'>start a "
        local battleTime = battle_time:GetFloat()
        if battleTime > 0 then
            html = html .. battleTime .. "s "
        end
        html = html .. "battle to the death</span>!</span>"

        html = html .. "<span style='display: block; margin-top: 10px;'>During a battle, the " .. ROLE_STRINGS[ROLE_FRIEND] .. " <span style='color: rgb(" .. roleColor.r .. ", " .. roleColor.g .. ", " .. roleColor.b .. ")'>can only damage the target</span>.</span>"
        html = html .. "<span style='display: block; margin-top: 10px;'>If the " .. ROLE_STRINGS[ROLE_FRIEND] .. " <span style='color: rgb(" .. roleColor.r .. ", " .. roleColor.g .. ", " .. roleColor.b .. ")'>wins the battle</span>, they and the " .. ROLE_STRINGS[ROLE_TRAINER] .. " gets a secondary round win.</span>"
        html = html .. "<span style='display: block; margin-top: 10px;'>However, if the " .. ROLE_STRINGS[ROLE_FRIEND] .. " or " .. ROLE_STRINGS[ROLE_TRAINER] .. " <span style='color: rgb(" .. roleColor.r .. ", " .. roleColor.g .. ", " .. roleColor.b .. ")'>die during the round</span>, their partner dies too and they both lose the round!</span>"

        return html
    end)

    ------------------
    -- REGISTRATION --
    ------------------

    ROLE.registeredhooks = {
        ["Think"] = Trainer_Highlight_Think,
        ["TTTEventFinishText"] = Trainer_TTTEventFinishText,
        ["TTTEventFinishIconText"] = Trainer_TTTEventFinishIconText,
        ["TTTHUDInfoPaint"] = Trainer_TTTHUDInfoPaint,
        ["TTTPlayerAliveClientThink"] = Trainer_Effect_TTTPlayerAliveClientThink,
        ["TTTScoreboardPlayerRole"] = Trainer_TTTScoreboardPlayerRole,
        ["TTTScoringSecondaryWins"] = Trainer_TTTScoringSecondaryWins,
        ["TTTScoringSummaryRender"] = Trainer_TTTScoringSummaryRender,
        ["TTTTargetIDPlayerTargetIcon"] = Trainer_TTTTargetIDPlayerTargetIcon,
        ["TTTTargetIDPlayerText"] = Trainer_TTTTargetIDPlayerText
    }
end

RegisterRole(ROLE)