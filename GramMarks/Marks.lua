-- Gram Marks: hover a mob, press your button. Wheel mode: a ring of marks pops up at
-- your mouse, click one. Cycle mode: the mob gets the next mark each press.
-- Raid marking is a protected action on the modern client, so this uses a secure
-- button bound to your mouse key. It works in combat too.
local _, ns = ...

local markBtn, clearBtn, owner, wheel

-- WoW wants modifiers in the order ALT-CTRL-SHIFT-
local function KeyString(mods, button)
    local s = ""
    if mods.ALT then s = s .. "ALT-" end
    if mods.CTRL then s = s .. "CTRL-" end
    if mods.SHIFT then s = s .. "SHIFT-" end
    return s .. button
end

local function Keys()
    local d = ns.db
    local m = {}
    if d.modifier ~= "NONE" then m[d.modifier] = true end
    local markKey = KeyString(m, d.button)
    local c = { ALT = m.ALT, CTRL = m.CTRL, SHIFT = m.SHIFT }
    if d.modifier == "CTRL" then c.ALT = true else c.CTRL = true end
    return markKey, KeyString(c, d.button)
end
ns.Keys = Keys

-- write the cycle into the button (out of combat only)
local function LoadOrder()
    if InCombatLockdown() or not markBtn then return false end
    local n = 0
    for _, mark in ipairs(ns.db.order) do
        if ns.db.use[mark] then
            n = n + 1
            markBtn:SetAttribute("gm-order-" .. n, mark)
        end
    end
    if n == 0 then n = 1; markBtn:SetAttribute("gm-order-1", 8) end
    markBtn:SetAttribute("gm-count", n)
    markBtn:SetAttribute("gm-index", 0)
    markBtn:SetAttribute("marker", markBtn:GetAttribute("gm-order-1"))
    markBtn:SetAttribute("gm-mode", ns.db.mode)
    if ns.db.mode == "wheel" then
        -- the press targets the mob; the wheel buttons then mark your target
        markBtn:SetAttribute("macrotext", "/target [@mouseover,exists]")
    else
        markBtn:SetAttribute("macrotext", "/tm [@mouseover,exists] " .. markBtn:GetAttribute("gm-order-1"))
    end
    if wheel then
        for _, b in ipairs(wheel.btns) do b:SetShown(ns.db.use[b.mark] and true or false) end
    end
    return true
end

local function Bind()
    if InCombatLockdown() or not owner then return false end
    ClearOverrideBindings(owner)
    local markKey, clearKey = Keys()
    SetOverrideBindingClick(owner, true, markKey, "GramMarksButton", "LeftButton")
    SetOverrideBindingClick(owner, true, clearKey, "GramMarksClear", "LeftButton")
    return true
end

function ns.BuildMarker()
    owner = CreateFrame("Frame", "GramMarksOwner", UIParent)

    -- marks with the game's own /tm (target marker) command, like a macro would
    markBtn = CreateFrame("Button", "GramMarksButton", UIParent, "SecureActionButtonTemplate, SecureHandlerBaseTemplate")
    markBtn:RegisterForClicks("AnyUp", "AnyDown")
    markBtn:SetAttribute("type", "macro")
    markBtn:SetAttribute("macrotext", "/tm [@mouseover,exists] 8")
    -- runs in the game's secure sandbox on every click: on the press, pick the next mark.
    -- The game fires the macro once (on press or release, depending on your key setting).
    SecureHandlerWrapScript(markBtn, "OnClick", markBtn, [[
        if not down then return end
        if not UnitExists("mouseover") then return false end
        if self:GetAttribute("gm-mode") == "wheel" then
            local w = self:GetFrameRef("wheel")
            w:ClearAllPoints()
            w:SetPoint("CENTER", "$cursor")
            w:Show()
            w:RegisterAutoHide(1.2)
            w:AddToAutoHide(self:GetFrameRef("clear"))
            return
        end
        local n = self:GetAttribute("gm-count") or 1
        local i = (self:GetAttribute("gm-index") or 0) + 1
        if i > n then i = 1 end
        self:SetAttribute("gm-index", i)
        local mark = self:GetAttribute("gm-order-" .. i) or 8
        self:SetAttribute("marker", mark)
        self:SetAttribute("macrotext", "/tm [@mouseover,exists] " .. mark)
    ]])

    clearBtn = CreateFrame("Button", "GramMarksClear", UIParent, "SecureActionButtonTemplate")
    clearBtn:RegisterForClicks("AnyUp", "AnyDown")
    clearBtn:SetAttribute("type", "macro")
    clearBtn:SetAttribute("macrotext", "/tm [@mouseover,exists] 0")

    -- the wheel: 8 marks in a ring around your mouse (the middle stays empty so the
    -- press still lands on the mob), clear underneath. Secure, so it works in combat.
    wheel = CreateFrame("Frame", "GramMarksWheel", UIParent, "SecureHandlerBaseTemplate")
    wheel:SetSize(132, 132)
    wheel:SetFrameStrata("DIALOG")
    wheel:SetClampedToScreen(true)
    wheel:Hide()
    local ring = wheel:CreateTexture(nil, "BACKGROUND")
    ring:SetTexture("Interface\\AddOns\\GramMarks\\Media\\circle")
    ring:SetAllPoints()
    ring:SetVertexColor(0.07, 0.075, 0.085, 0.55)
    local function WheelButton(name, macro, label)
        local b = CreateFrame("Button", name, wheel, "SecureActionButtonTemplate, SecureHandlerBaseTemplate")
        b:SetSize(30, 30)
        -- listen to both press and release: the game uses whichever your
        -- "cast on key down" setting says, and ignores the other
        b:RegisterForClicks("AnyUp", "AnyDown")
        b:SetAttribute("type", "macro")
        b:SetAttribute("macrotext", macro)
        ns.Fill(b, { 0.085, 0.088, 0.096 }, 0.95)
        ns.Border(b, { 0, 0, 0 }, 1)
        b:SetScript("OnEnter", function(self) self:SetBorderColor(ns.ACCENT[1], ns.ACCENT[2], ns.ACCENT[3], 1) end)
        b:SetScript("OnLeave", function(self) self:SetBorderColor(0, 0, 0, 1) end)
        -- close the wheel on the release, after the mark has gone on
        -- (the game hands this bit self, message, button, down by name)
        SecureHandlerWrapScript(b, "OnClick", b, "return nil, true", [[
            if not down then self:GetParent():Hide() end
        ]])
        return b
    end
    wheel.btns = {}
    local ringOrder = { 8, 7, 6, 5, 4, 3, 2, 1 }   -- Skull at the top, clockwise
    for i, mark in ipairs(ringOrder) do
        local b = WheelButton("GramMarksWheel" .. mark, "/tm [@target] " .. mark)
        local a = math.rad(90 - (i - 1) * 45)
        b:SetPoint("CENTER", wheel, "CENTER", math.cos(a) * 48, math.sin(a) * 48)
        b.icon = b:CreateTexture(nil, "ARTWORK")
        b.icon:SetSize(20, 20); b.icon:SetPoint("CENTER")
        ns.MarkIcon(b.icon, mark)
        b.mark = mark
        wheel.btns[i] = b
    end
    local clear = WheelButton("GramMarksWheelClear", "/tm [@target] 0")
    clear:SetSize(52, 20)
    clear:SetPoint("TOP", wheel, "BOTTOM", 0, -2)
    local cl = ns.Label(clear, 11, ns.MUTED, "Clear")
    cl:SetPoint("CENTER")
    SecureHandlerSetFrameRef(markBtn, "wheel", wheel)
    SecureHandlerSetFrameRef(markBtn, "clear", clear)

    -- settings changes made in combat wait until it ends
    local ev = CreateFrame("Frame")
    ev:RegisterEvent("PLAYER_REGEN_ENABLED")
    ev:SetScript("OnEvent", function()
        if ns.pending then ns.Refresh() end
        if ns.db.resetAfterCombat and markBtn then markBtn:SetAttribute("gm-index", 0) end
    end)

    ns.Refresh()
end

function ns.Refresh()
    if not markBtn then return end
    if InCombatLockdown() then ns.pending = true return end
    ns.pending = false
    LoadOrder()
    Bind()
    if ns.RefreshOptions then ns.RefreshOptions() end
end

-- start the cycle over from the first mark
function ns.RestartCycle()
    if markBtn and not InCombatLockdown() then markBtn:SetAttribute("gm-index", 0) end
end
