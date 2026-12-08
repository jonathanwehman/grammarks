-- texlua tools/test.lua (from the repo root)
dofile("tools/mockwow.lua")
local ns = {}
for _, f in ipairs({ "Core", "Marks", "Splash", "Credit", "Options" }) do assert(loadfile("GramMarks/" .. f .. ".lua"))("GramMarks", ns) end
local fails = 0
local function check(c, w) if c then print("PASS " .. w) else fails = fails + 1; print("FAIL " .. w) end end

Fire("ADDON_LOADED", "GramMarks")
-- the game's secure snippets can't use "...": catch that here
local function NoVarargs()
    for f, code in pairs(WRAPS) do if code and code:find("%.%.%.") then return false end end
    for f, code in pairs(POSTS) do if code and code:find("%.%.%.") then return false end end
    return true
end
Fire("PLAYER_LOGIN")
check(BINDINGS["SHIFT-BUTTON3"] and BINDINGS["SHIFT-BUTTON3"].button == "GramMarksButton", "Shift + Middle marks")
check(BINDINGS["CTRL-SHIFT-BUTTON3"] and BINDINGS["CTRL-SHIFT-BUTTON3"].button == "GramMarksClear", "Ctrl + Shift + Middle clears")
local b = _G.GramMarksButton
check(b._attrs.type == "macro" and b._attrs.macrotext == "/target [@mouseover,exists]", "wheel mode: press targets the mob")
-- press: the wheel pops up at the mouse
do
    local env = setmetatable({ self = b, down = true, UnitExists = function() return true end }, { __index = _G })
    local r = assert(load(WRAPS[b], "snippet", "t", env))()
    local w = _G.GramMarksWheel
    check(r ~= false and w:IsShown() and w._point[2] == "$cursor", "wheel opens at the mouse")
    local skull = _G.GramMarksWheel8
    check(skull._attrs.macrotext == "/tm [@target] 8", "Skull button marks your target")
    check(skull._clicks and skull._clicks.AnyDown and skull._clicks.AnyUp, "wheel buttons listen to press and release")
    local function Post(down)
        local env2 = setmetatable({ self = skull, message = nil, button = "LeftButton", down = down }, { __index = _G })
        assert(load(POSTS[skull], "post", "t", env2))()
    end
    Post(true)
    check(w:IsShown(), "wheel stays open on the press (mark goes on)")
    Post(false)
    check(not w:IsShown(), "wheel closes on the release")
    check(_G.GramMarksWheelClear._attrs.macrotext == "/tm [@target] 0", "Clear button")
end
ns.Set("mode", "cycle")
check(b._attrs.macrotext:find("/tm %[@mouseover,exists%] 8"), "cycle mode: marks your mouseover with /tm")
check(_G.GramMarksSplash and _G.GramMarksSplash:IsShown(), "splash shows on login")
check(NoVarargs(), "secure snippets don't use ... (the game rejects it)")
print("  splash: " .. tostring(_G.GramMarksSplash.mark._text) .. " / " .. tostring(_G.GramMarksSplash.clear._text))

-- run the secure snippet the way the game would (plain Lua here)
local function Press()
    -- a press sends a down click then an up click; only the down one moves the cycle
    local function run(down)
        local env = setmetatable({ self = b, down = down, UnitExists = function() return UnitExistsMouseover end }, { __index = _G })
        return assert(load(WRAPS[b], "snippet", "t", env))()
    end
    local r = run(true)
    run(false)
    if r ~= false then return tonumber(b._attrs.macrotext:match("(%d+)$")) end
end
local got = {}
for i = 1, 9 do got[i] = Press() end
check(got[1] == 8 and got[2] == 7 and got[8] == 1 and got[9] == 8, "cycles Skull, Cross ... Star, then Skull again: " .. table.concat(got, ","))
UnitExistsMouseover = false
check(Press() == nil, "nothing happens with no mob under the mouse")
UnitExistsMouseover = true

-- skip Moon and Star
ns.db.use[5] = false; ns.db.use[1] = false
ns.Set("use", ns.db.use)
got = {}
for i = 1, 7 do got[i] = Press() end
check(got[1] == 8 and got[4] == 4 and got[6] == 2 and got[7] == 8, "skipped marks are left out: " .. table.concat(got, ","))

-- change key in combat: waits until combat ends
combat = true
local ok, err = pcall(ns.Set, "button", "BUTTON4")
check(ok, "changing the key in combat doesn't error " .. tostring(err))
combat = false
Fire("PLAYER_REGEN_ENABLED")
check(BINDINGS["SHIFT-BUTTON4"] and not BINDINGS["SHIFT-BUTTON3"], "new key applied after combat")
ns.Set("modifier", "CTRL")
check(BINDINGS["CTRL-BUTTON4"] and BINDINGS["ALT-CTRL-BUTTON4"], "Ctrl as the key: clear becomes Alt + Ctrl")

-- after combat the cycle starts over
Press(); Press()
Fire("PLAYER_REGEN_ENABLED")
check(Press() == 8, "starts over at Skull after combat")

SlashCmdList.GRAMMARKS("")
check(_G.GramMarksPanel and _G.GramMarksPanel:IsShown(), "/gm opens settings")
local cowBtn
for _, f in ipairs(FRAMES) do if type(rawget(f, "label")) == "table" and f.label._text and f.label._text:find("CowClassic") then cowBtn = f end end
check(cowBtn ~= nil, "settings show the CowClassic credit")
Click(cowBtn)
check(_G.GramCowLink and _G.GramCowLink:IsShown(), "clicking it opens his Twitch link to copy")
print(fails == 0 and "ALL PASSED" or (fails .. " FAILED"))
