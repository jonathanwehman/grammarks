-- Gram Marks: hover a mob, press your button, it gets the next raid mark.
-- Raid marking is a protected action on the modern client, so this uses a secure
-- button bound to your mouse key. It works in combat too.
local _, ns = ...

local markBtn, clearBtn, owner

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

    markBtn = CreateFrame("Button", "GramMarksButton", UIParent, "SecureActionButtonTemplate, SecureHandlerBaseTemplate")
    markBtn:RegisterForClicks("AnyDown")
    markBtn:SetAttribute("type", "raidtarget")
    markBtn:SetAttribute("action", "set")
    markBtn:SetAttribute("unit", "mouseover")
    -- runs in the game's secure sandbox before every press: pick the next mark in the cycle
    SecureHandlerWrapScript(markBtn, "OnClick", markBtn, [[
        if not UnitExists("mouseover") then return false end
        local n = self:GetAttribute("gm-count") or 1
        local i = (self:GetAttribute("gm-index") or 0) + 1
        if i > n then i = 1 end
        self:SetAttribute("gm-index", i)
        self:SetAttribute("marker", self:GetAttribute("gm-order-" .. i))
    ]])

    clearBtn = CreateFrame("Button", "GramMarksClear", UIParent, "SecureActionButtonTemplate")
    clearBtn:RegisterForClicks("AnyDown")
    clearBtn:SetAttribute("type", "raidtarget")
    clearBtn:SetAttribute("action", "clear")
    clearBtn:SetAttribute("unit", "mouseover")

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
