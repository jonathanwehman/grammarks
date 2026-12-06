-- Gram Marks: a small card when you log in that says how to mark, then fades away.
-- Click it to close it early. Turn it off in /gm.
local _, ns = ...

local card

local function Build()
    card = CreateFrame("Button", "GramMarksSplash", UIParent)
    card:SetSize(320, 96)
    card:SetPoint("TOP", UIParent, "TOP", 0, -140)
    card:SetFrameStrata("DIALOG")
    ns.Fill(card, { 0.075, 0.078, 0.086 }, 0.92)
    ns.Border(card, { 0, 0, 0 }, 1)
    local line = ns.Tex(card, "ARTWORK", ns.ACCENT, 1)
    line:SetHeight(2); line:SetPoint("TOPLEFT", 1, -1); line:SetPoint("TOPRIGHT", -1, -1)

    local logo = card:CreateTexture(nil, "ARTWORK")
    logo:SetTexture("Interface\\AddOns\\GramMarks\\Media\\icon")
    logo:SetSize(40, 40)
    logo:SetPoint("LEFT", 16, 0)

    card.title = ns.Label(card, 16, ns.TEXT, "|cffff4fa3Gram|r Marks")
    card.title:SetPoint("TOPLEFT", logo, "TOPRIGHT", 12, 2)
    card.mark = ns.Label(card, 12, ns.TEXT, "")
    card.mark:SetPoint("TOPLEFT", card.title, "BOTTOMLEFT", 0, -6)
    card.clear = ns.Label(card, 11, ns.MUTED, "")
    card.clear:SetPoint("TOPLEFT", card.mark, "BOTTOMLEFT", 0, -3)

    -- the marks in your cycle, small, along the right
    card.icons = {}
    for i = 1, 8 do
        local t = card:CreateTexture(nil, "ARTWORK")
        t:SetSize(12, 12)
        card.icons[i] = t
    end

    card:RegisterForClicks("AnyUp")
    card:SetScript("OnClick", function(self) self:Hide() end)

    -- fade: hold, then ease out
    card:SetScript("OnUpdate", function(self, e)
        self.t = (self.t or 0) + e
        local hold, fade = 6, 1.2
        if self.t > hold then
            local a = 1 - (self.t - hold) / fade
            if a <= 0 then self:Hide() else self:SetAlpha(a) end
        end
    end)
end

function ns.ShowSplash()
    if not card then Build() end
    card.mark:SetText("|cffff4fa3" .. ns.KeyText() .. "|r a mob to mark it")
    card.clear:SetText(ns.KeyText(true) .. " to clear  ·  /gm settings")
    local n = 0
    for _, mark in ipairs(ns.db.order) do
        if ns.db.use[mark] then
            n = n + 1
            ns.MarkIcon(card.icons[n], mark)
            card.icons[n]:Show()
        end
    end
    -- line them up along the bottom right
    for i = 1, n do
        card.icons[i]:ClearAllPoints()
        card.icons[i]:SetPoint("BOTTOMRIGHT", card, "BOTTOMRIGHT", -10 - (n - i) * 14, 9)
    end
    for i = n + 1, 8 do card.icons[i]:Hide() end
    card.t = 0
    card:SetAlpha(1)
    card:Show()
end
