AddCSLuaFile()

local hook = hook
local net = net
local player = player
local timer = timer
local util = util

local AddHook = hook.Add
local PlayerIterator = player.Iterator

util.AddNetworkString("TTT_ChangelingTargetSelected")

------------------
-- ROLE CONVARS --
------------------

local changeling_change_time = GetConVar("ttt_changeling_change_time")

-------------------
-- ROLE FEATURES --
-------------------

local function ClearState(ply)
    timer.Remove("TTTChangelingChange_" .. ply:SteamID64())
    ply:ClearProperty("TTTChangelingChangeTime", ply)
end

net.Receive("TTT_ChangelingTargetSelected", function(len, ply)
    local target = net.ReadPlayer()
    if not IsPlayer(target) then return end

    local targetRole = target:GetRole()
    local change_time = changeling_change_time:GetInt()
    ply:SetProperty("TTTChangelingChangeTime", CurTime() + change_time, ply)
    timer.Create("TTTChangelingChange_" .. ply:SteamID64(), change_time, 1, function()
        ply:SetRole(targetRole)
        if IsPlayer(target) and target:IsActiveTraitorTeam() then
            target:SetRole(ROLE_CHANGELING)
        end
        ClearState(ply)
        SendFullStateUpdate()
    end)

    ply:QueueMessage(MSG_PRINTBOTH, "You will change into " .. target:Nick() .. "'s role in " .. change_time .. "s")
    if target:IsActiveTraitorTeam() then
        target:QueueMessage(MSG_PRINTBOTH, ROLE_STRINGS_EXT[ROLE_CHANGELING] .. " is stealing your role. You have " .. change_time .. "s to stop them!")
    end
end)

local function Changeling_DoPlayerDeath(ply, attacker, dmginfo)
    if GetRoundState() ~= ROUND_ACTIVE then return end
    if not IsPlayer(ply) then return end
    ClearState(ply)
end

------------------
-- REGISTRATION --
------------------

ROLE_REGISTERED_HOOKS[ROLE_CHANGELING] = {
    ["DoPlayerDeath"] = Changeling_DoPlayerDeath
}

-------------
-- CLEANUP --
-------------

AddHook("TTTPrepareRound", "Changeling_PrepareRound", function()
    for _, v in PlayerIterator() do
        ClearState(v)
    end
end)