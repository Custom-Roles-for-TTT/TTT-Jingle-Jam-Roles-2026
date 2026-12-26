local hook = hook
local net = net
local player = player
local surface = surface
local table = table
local vgui = vgui

local AddHook = hook.Add
local PlayerIterator = player.Iterator
local TableInsert = table.insert
local VguiCreate = vgui.Create

------------------
-- ROLE CONVARS --
------------------

local changeling_change_time = GetConVar("ttt_changeling_change_time")

-------------------
-- ROLE FEATURES --
-------------------

local client
local target
local function Changeling_TTTEquipmentTabs(dsheet, dframe)
    if not client then
        client = LocalPlayer()
    end

    if not client:IsActiveChangeling() then return end

    local padding = dsheet:GetPadding()
    local tabHeight = 20
    local T = LANG.GetTranslation

    local dform = VguiCreate("DForm", dsheet)
    dform:SetName(T("changeling_target_label"))
    dform:StretchToParent(padding, padding + tabHeight, padding, padding)
    dform:SetAutoSize(false)

    local dtargetbox = VguiCreate("DComboBox", dform)
    local function UpdateTargetsList()
        if not IsValid(dtargetbox) then return end
        dtargetbox:Clear()
        dtargetbox:SetValue(T("changeling_target_placeholder"))
        for _, p in PlayerIterator() do
            if p == client then continue end
            if not IsPlayer(p) then continue end
            -- No detectives or promoted detective-likes
            if p:IsDetectiveLike() then continue end
            -- No players with known roles from corpse searching
            if p.search_result and p.search_result.role > ROLE_NONE then continue end
            -- No players with known roles from activation
            if p:ShouldRevealRoleWhenActive() and p:IsRoleActive() then continue end

            local sid64 = p:SteamID64()
            dtargetbox:AddChoice(p:Nick(), sid64, client.TTTChangelingChangeTime and target and sid64 == target:SteamID64())
        end
    end
    UpdateTargetsList()
    local dselect
    function dtargetbox:OnSelect(idx, val, data)
        local tgt = player.GetBySteamID64(data)
        local disabled = (not data or #data == 0) or not IsPlayer(tgt)
        if disabled then
            target = nil
        else
            target = tgt
        end

        dselect:SetEnabled(not disabled)
    end
    if client.TTTChangelingChangeTime then
        dtargetbox:SetEnabled(false)
    end
    dform:AddItem(dtargetbox)

    dselect = vgui.Create("DButton", dform)
    dselect:SetText(T("changeling_target_select"))
    dselect:SizeToContents()
    dselect:SetSize(dselect:GetWide() + (padding * 2), 25)
    dselect:SetEnabled(false)
    function dselect:DoClick()
        dtargetbox:SetEnabled(false)
        dselect:SetEnabled(false)
        net.Start("TTT_ChangelingTargetSelected")
            net.WritePlayer(target)
        net.SendToServer()
    end
    dform:AddItem(dselect)
    dselect:MoveBelow(dtargetbox, padding)

    return true
end

---------
-- HUD --
---------

local function Changeling_TTTHUDInfoPaint(cli, label_left, label_top, active_labels)
    if not cli.TTTChangelingChangeTime then return end

    surface.SetFont("TabLarge")
    surface.SetTextColor(255, 255, 255, 230)

    local remaining = cli.TTTChangelingChangeTime - CurTime()
    local text = LANG.GetParamTranslation("changeling_hud", { time = util.SimpleTime(remaining, "%02i:%02i") })
    local _, h = surface.GetTextSize(text)

    -- Move this up based on how many other labels there are
    label_top = label_top + (20 * #active_labels)
    label_left = label_left + 20

    surface.SetTextPos(label_left, ScrH() - label_top - h)
    surface.DrawText(text)

    -- Track that the label was added so others can position accurately
    TableInsert(active_labels, "changeling")
end

--------------
-- TUTORIAL --
--------------

AddHook("TTTTutorialRoleText", "Changeling_TTTTutorialRoleText", function(role, titleLabel)
    if role == ROLE_CHANGELING then
        local roleColor = ROLE_COLORS[ROLE_INNOCENT]
        local html = "The " .. ROLE_STRINGS[ROLE_CHANGELING] .. " is a member of the <span style='color: rgb(" .. roleColor.r .. ", " .. roleColor.g .. ", " .. roleColor.b .. ")'>innocent team</span> who can choose another player to become their role."

        local change_time = changeling_change_time:GetInt()
        local plural = ""
        if change_time > 1 then
            plural = "s"
        end
        html = html .. "<span style='display: block; margin-top: 10px;'>The " .. ROLE_STRINGS[ROLE_CHANGELING] .. " will change to their target's role <span style='color: rgb(" .. roleColor.r .. ", " .. roleColor.g .. ", " .. roleColor.b .. ")'>after " .. change_time .. " second" .. plural .. "</span>, assuming they live that long.</span>"

        return html
    end
end)

------------------
-- REGISTRATION --
------------------

ROLE_REGISTERED_HOOKS[ROLE_CHANGELING] = {
    ["TTTEquipmentTabs"] = Changeling_TTTEquipmentTabs,
    ["TTTHUDInfoPaint"] = Changeling_TTTHUDInfoPaint
}