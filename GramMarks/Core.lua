-- Gram Marks: settings, fonts and the shared flat style (same look as the other Gram addons).
local ADDON, ns = ...
ns.version = "1.1.2"

ns.FLAT = "Interface\\Buttons\\WHITE8X8"
ns.ACCENT = { 1, 0.31, 0.64 }        -- ff4fa3
ns.TEXT = { 0.92, 0.92, 0.94 }
ns.MUTED = { 0.62, 0.62, 0.66 }

-- raid marks, in the game's numbering: 1 Star ... 8 Skull
ns.MARKS = { "Star", "Circle", "Diamond", "Triangle", "Moon", "Square", "Cross", "Skull" }

ns.defaults = {
    mode = "wheel",            -- "wheel" (pick from a ring) or "cycle" (next mark each press)
    modifier = "SHIFT",        -- SHIFT, CTRL, ALT or NONE
    button = "BUTTON3",        -- BUTTON3 middle, BUTTON4, BUTTON5
    order = { 8, 7, 6, 5, 4, 3, 2, 1 },  -- Skull first, then Cross, Square ...
    use = { true, true, true, true, true, true, true, true },  -- [mark] = in the cycle?
    resetAfterCombat = true,   -- start again from the first mark after each fight
    splash = true,             -- little card when you log in
}

local function Copy(t)
    if type(t) ~= "table" then return t end
    local o = {}
    for k, v in pairs(t) do o[k] = Copy(v) end
    return o
end
local function Fill(dst, src)
    for k, v in pairs(src) do
        if dst[k] == nil then dst[k] = Copy(v)
        elseif type(v) == "table" and type(dst[k]) == "table" then Fill(dst[k], v) end
    end
end

function ns.Get(k) return ns.db and ns.db[k] end
function ns.Set(k, v)
    ns.db[k] = v
    if ns.Refresh then ns.Refresh() end
end
function ns.Reset()
    wipe(ns.db)
    Fill(ns.db, ns.defaults)
    if ns.Refresh then ns.Refresh() end
end

-------------------------------------------------------------------------------
-- fonts: Expressway from whatever addon has it (a paid font, never shipped)
-------------------------------------------------------------------------------
local EXPRESSWAY = {
    "Interface\\AddOns\\EllesmereUI\\media\\fonts\\Expressway.TTF",
    "Interface\\AddOns\\ElvUI\\Core\\Media\\Fonts\\Expressway.ttf",
    "Interface\\AddOns\\ElvUI\\Media\\Fonts\\Expressway.ttf",
}
local function AddonLoaded(name)
    local f = C_AddOns and C_AddOns.IsAddOnLoaded or IsAddOnLoaded
    if not f then return false end
    local ok, loaded = pcall(f, name)
    return ok and loaded and true or false
end
local font
function ns.Font()
    if font then return font end
    local lsm = LibStub and LibStub("LibSharedMedia-3.0", true)
    font = lsm and lsm:Fetch("font", "Expressway", true)
    if not font then
        local probe = CreateFrame("Frame"):CreateFontString()
        for _, p in ipairs(EXPRESSWAY) do
            local owner = p:match("^Interface\\AddOns\\([^\\]+)\\")
            if owner and AddonLoaded(owner) then
                local ok, res = pcall(probe.SetFont, probe, p, 12, "")
                if ok and res ~= false and probe:GetFont() then font = p break end
            end
        end
    end
    font = font or "Fonts\\ARIALN.TTF"
    return font
end

-------------------------------------------------------------------------------
-- flat style helpers (used by the settings window and the splash)
-------------------------------------------------------------------------------
function ns.Tex(parent, layer, col, a)
    local t = parent:CreateTexture(nil, layer or "BACKGROUND")
    t:SetTexture(ns.FLAT)
    t:SetVertexColor(col[1], col[2], col[3], a or col[4] or 1)
    return t
end
function ns.Fill(f, col, a)
    local t = ns.Tex(f, "BACKGROUND", col, a)
    t:SetAllPoints()
    f.fill = t
    return t
end
function ns.Border(f, col, size, layer)
    local edges = {}
    for i = 1, 4 do edges[i] = ns.Tex(f, layer or "OVERLAY", col or { 0, 0, 0 }, 1) end
    f.edges = edges
    function f:SetBorder(sz, r, g, b, a)
        sz = math.max(0, sz or 1)
        local e = self.edges
        for _, t in ipairs(e) do t:ClearAllPoints(); t:SetVertexColor(r or 0, g or 0, b or 0, a or 1); t:SetShown(sz > 0) end
        e[1]:SetPoint("TOPLEFT"); e[1]:SetPoint("TOPRIGHT"); e[1]:SetHeight(sz)
        e[2]:SetPoint("BOTTOMLEFT"); e[2]:SetPoint("BOTTOMRIGHT"); e[2]:SetHeight(sz)
        e[3]:SetPoint("TOPLEFT"); e[3]:SetPoint("BOTTOMLEFT"); e[3]:SetWidth(sz)
        e[4]:SetPoint("TOPRIGHT"); e[4]:SetPoint("BOTTOMRIGHT"); e[4]:SetWidth(sz)
    end
    function f:SetBorderColor(r, g, b, a)
        for _, t in ipairs(self.edges) do t:SetVertexColor(r, g, b, a or 1) end
    end
    f:SetBorder(size or 1, (col or {})[1], (col or {})[2], (col or {})[3], 1)
    return edges
end
function ns.Label(parent, size, col, text)
    local fs = parent:CreateFontString(nil, "OVERLAY")
    fs:SetFont(ns.Font(), size or 12, "")
    col = col or ns.TEXT
    fs:SetTextColor(col[1], col[2], col[3])
    fs:SetShadowColor(0, 0, 0, 1)
    fs:SetShadowOffset(1, -1)
    if text then fs:SetText(text) end
    return fs
end
function ns.Print(msg)
    print("|cffff4fa3Gram|r Marks: " .. tostring(msg))
end

-- the raid mark icon art
function ns.MarkIcon(tex, mark)
    tex:SetTexture("Interface\\TargetingFrame\\UI-RaidTargetingIcons")
    if SetRaidTargetIconTexture then SetRaidTargetIconTexture(tex, mark)
    else
        local i = mark - 1
        tex:SetTexCoord((i % 4) * 0.25, (i % 4) * 0.25 + 0.25, math.floor(i / 4) * 0.25, math.floor(i / 4) * 0.25 + 0.25)
    end
end

-- "Shift + Middle-click"
local BUTTON_NAMES = { BUTTON3 = "Middle-click", BUTTON4 = "Mouse 4", BUTTON5 = "Mouse 5" }
local MOD_NAMES = { SHIFT = "Shift", CTRL = "Ctrl", ALT = "Alt" }
function ns.KeyText(clear)
    local d = ns.db
    local parts = {}
    if clear then parts[#parts + 1] = (d.modifier == "CTRL") and "Alt" or "Ctrl" end
    if MOD_NAMES[d.modifier] then parts[#parts + 1] = MOD_NAMES[d.modifier] end
    parts[#parts + 1] = BUTTON_NAMES[d.button] or d.button
    return table.concat(parts, " + ")
end

-------------------------------------------------------------------------------
-- start-up + /gm
-------------------------------------------------------------------------------
local ev = CreateFrame("Frame")
ev:RegisterEvent("ADDON_LOADED")
ev:RegisterEvent("PLAYER_LOGIN")
ev:SetScript("OnEvent", function(self, event, name)
    if event == "ADDON_LOADED" then
        if name ~= ADDON then return end
        GramMarksDB = GramMarksDB or {}
        Fill(GramMarksDB, ns.defaults)
        ns.db = GramMarksDB
        return
    end
    self:UnregisterAllEvents()
    if ns.BuildMarker then ns.BuildMarker() end
    if ns.db.splash and ns.ShowSplash then ns.ShowSplash() end
end)

SLASH_GRAMMARKS1 = "/gm"
SLASH_GRAMMARKS2 = "/grammarks"
SlashCmdList.GRAMMARKS = function(msg)
    msg = (msg or ""):lower():gsub("^%s+", ""):gsub("%s+$", "")
    if msg == "reset" then
        ns.Reset(); ns.Print("settings reset.")
    elseif msg == "splash" then
        if ns.ShowSplash then ns.ShowSplash() end
    else
        if ns.OpenOptions then ns.OpenOptions() end
    end
end
