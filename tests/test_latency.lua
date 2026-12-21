-- Run from the AddOns directory using Lua 5.1.
local frames, shift, home, world, queries, fps, combat
local passed = 0
local activeAPI
local function CurrentSettings() return activeAPI.GetSettings() end

local function equal(actual, expected, message)
    assert(actual == expected, (message or "value") .. ": expected " ..
        tostring(expected) .. ", got " .. tostring(actual))
end
local function test(name, fn)
    fn()
    passed = passed + 1
    print("PASS " .. name)
end

local screenW, screenH = 1920, 1080
UIParent = {
    GetCenter = function() return screenW / 2, screenH / 2 end,
    GetWidth = function() return screenW end,
    GetHeight = function() return screenH end,
}
local minimap = {}
local function setup(db, hasMinimap, withOptions, player, realm, surname)
    screenW, screenH = 1920, 1080
    frames, shift, home, world, queries, fps, combat = {}, false, 32, 245, 0, 60.2, false
    Minimap = hasMinimap == false and nil or minimap
    if hasMinimap == false then Minimap = nil end
    ForeverLatencyDB = db
    SlashCmdList = {}
    local registered, opened
    Settings = {
        RegisterCanvasLayoutCategory = function(panel, name)
            return {panel = panel, name = name, subcategories = {}, GetID = function() return 7 end}
        end,
        RegisterCanvasLayoutSubcategory = function(parent,panel,name)
            local category={panel=panel,name=name}
            table.insert(parent.subcategories,category)
            return category
        end,
        RegisterAddOnCategory = function(category) registered = category end,
        OpenToCategory = function(id) opened = id end,
    }
    ColorPickerFrame = {
        SetupColorPickerAndShow = function(self, info) self.info = info end,
        GetColorRGB = function(self) return 0.1, 0.2, 0.3 end,
    }
    function GetNetStats()
        queries = queries + 1
        return 2.5, 1.2, home, world
    end
    function GetFramerate() return fps end
    function UnitName(unit) assert(unit=="player"); return player or "Tester", surname end
    function UnitFullName(unit) return UnitName(unit) end
    function GetRealmName() if realm==false then return "" else return realm or "TestRealm" end end
    function GetBuildInfo() return "", "", "", surname and 16001 or 11500 end
    function IsLoggedIn() return false end
    function InCombatLockdown() return combat end
    function IsShiftKeyDown() return shift end
    function CreateFrame(kind, name, parent, template)
        local f = { scripts = {}, strings = {}, parent = parent, template = template, kind = kind, name = name }
        function f:SetSize(w, h) self.width, self.height = w, h end
        function f:GetWidth() return self.width end
        function f:GetHeight() return self.height end
        function f:SetWidth(w) self.width=w end
        function f:SetupMenu(callback) self.menu=callback end
        function f:OverrideText(value) self.displayText=value end
        function f:Show() self.shown = true end
        function f:Hide() self.shown = false end
        function f:IsShown() return self.shown ~= false end
        function f:SetChecked(v) self.checked = v end
        function f:GetChecked() return self.checked end
        function f:SetMinMaxValues(a,b) self.min,self.max = a,b end
        function f:SetOrientation(v) self.orientation=v end
        function f:SetThumbTexture(v) self.thumb=v end
        function f:SetValueStep(v) self.step = v end
        function f:SetObeyStepOnDrag() end
        function f:SetValue(v)
            self.value=v
            if self.scripts.OnValueChanged then self.scripts.OnValueChanged(self,v) end
        end
        function f:SetText(text) self.text = text end
        function f:GetText() return self.text end
        function f:SetEnabled(v) self.enabled = v end
        function f:SetAutoFocus() end
        function f:SetNumeric() end
        function f:SetMaxLetters() end
        function f:ClearFocus() end
        function f:CreateTexture()
            local t = {}
            function t:SetSize() end
            function t:SetPoint() end
            function t:SetColorTexture(...) t.colour = {...} end
            return t
        end
        function f:SetBackdrop(value) self.backdrop = value end
        function f:SetBackdropColor(...) self.backdropColor = {...} end
        function f:SetBackdropBorderColor(...) self.borderColor = {...} end
        function f:SetMovable(v) self.movable = v end
        function f:EnableMouse(v) self.mouse = v end
        function f:SetClampedToScreen(v) self.clamped = v end
        function f:RegisterForDrag(button) self.dragButton = button end
        function f:RegisterEvent(event) self.event = event end
        function f:UnregisterEvent(event) if self.event == event then self.event = nil end end
        function f:SetScript(name, fn) self.scripts[name] = fn end
        function f:ClearAllPoints() self.point = nil end
        function f:SetPoint(...) self.point = {...} end
        function f:GetCenter() return self.centerX, self.centerY end
        function f:StartMoving() self.moving = true end
        function f:StopMovingOrSizing() self.moving = false end
        function f:SetUserPlaced(v) self.userPlaced = v end
        function f:CreateFontString()
            local s = {fontSize = 12}
            function s:GetFont() return "Fonts\\FRIZQT__.TTF", self.fontSize, "" end
            function s:SetFont(path,size,flags) self.fontSize=size end
            function s:GetStringWidth() return #(self.text or "") * self.fontSize * 0.5 end
            function s:ClearAllPoints() self.point = nil end
            function s:Show() self.shown = true end
            function s:Hide() self.shown = false end
            function s:IsShown() return self.shown ~= false end
            function s:SetPoint(...) self.point = {...} end
            function s:SetJustifyH(v) self.justify = v end
            function s:SetText(v) self.text = v end
            function s:SetTextColor(r,g,b) self.r,self.g,self.b = r,g,b end
            table.insert(self.strings, s)
            return s
        end
        table.insert(frames, f)
        return f
    end
    local chunk, err = loadfile("ForeverLatency/ForeverLatency.lua")
    assert(chunk, err)
    local ns = {}
    chunk("ForeverLatency", ns)
    if withOptions then
        local options, optionsError = loadfile("ForeverLatency/Options.lua")
        assert(options, optionsError)
        options("ForeverLatency", ns)
    end
    local f = assert(frames[1], "addon created no frame")
    f.scripts.OnEvent(f, "ADDON_LOADED", "AnotherAddon")
    equal(queries, 0, "unrelated addon does not initialize")
    f.scripts.OnEvent(f, "ADDON_LOADED", "ForeverLatency")
    equal(queries,0,"wait for character identity before loading a profile")
    f.scripts.OnEvent(f, "PLAYER_LOGIN")
    activeAPI=ns
    return f, ns, registered, function() return opened end
end

local function color(s, r, g, b)
    equal(s.r, r, "red"); equal(s.g, g, "green"); equal(s.b, b, "blue")
end

test("uses a padded native tooltip backdrop", function()
    local f = setup(nil)
    equal(f.template, "BackdropTemplate")
    equal(f.backdrop.bgFile, "Interface\\Tooltips\\UI-Tooltip-Background")
    equal(f.backdrop.edgeFile, "Interface\\Tooltips\\UI-Tooltip-Border")
    assert(f.backdropColor[4] > 0, "background must be visible")
    assert(f.borderColor[4] > 0, "border must be visible")
    for _, reading in ipairs(f.strings) do
        equal(reading.point[1], "LEFT", "reading uses vertical center anchor")
        equal(reading.point[3], "LEFT", "reading relative to panel center")
        equal(reading.point[4], 9, "consistent left padding")
    end
    equal(f.strings[1].point[5], 0, "Home is centered")
    equal(f.strings[3].point[5], 17, "FPS is above center")
    equal(f.strings[2].point[5], -17, "World is below center")
    equal(f.height / 2 - f.strings[3].point[5],
          f.height / 2 + f.strings[2].point[5], "equal vertical clearance")
end)

test("independent Home and World readings on login", function()
    local f = setup(nil)
    equal(f.strings[1].text, "Home: 32 ms")
    equal(f.strings[2].text, "World: 245 ms")
    color(f.strings[1], 0,1,0)
    color(f.strings[2], 1,0.5,0)
    equal(f.clamped, true, "clamped to screen")
    equal(f.dragButton, "LeftButton")
end)

test("FPS is visible and refreshes once per second", function()
    local f = setup(nil)
    equal(f.strings[3].text, "FPS: 60")
    assert(f.strings[3].point[5] > f.strings[1].point[5] and f.strings[1].point[5] > f.strings[2].point[5], "visual order must be FPS, Home, World")
    color(f.strings[3], 1,1,1)
    fps = 119.8
    f.scripts.OnUpdate(f, 0.5)
    equal(f.strings[3].text, "FPS: 60")
    assert(f.strings[3].point[5] > f.strings[1].point[5] and f.strings[1].point[5] > f.strings[2].point[5], "visual order must be FPS, Home, World")
    f.scripts.OnUpdate(f, 0.5)
    equal(f.strings[3].text, "FPS: 120")
    fps = nil
    f.scripts.OnUpdate(f, 1)
    equal(f.strings[3].text, "FPS: --")
    color(f.strings[3], 0.7,0.7,0.7)
end)

test("exact threshold boundaries for both readings", function()
    local f = setup(nil)
    local cases = {
        {0,0,1,0}, {49,0,1,0}, {50,1,1,0}, {99,1,1,0},
        {100,1,0.5,0}, {299,1,0.5,0}, {300,1,0,0}, {1000,1,0,0}
    }
    for i, c in ipairs(cases) do
        home, world = c[1], cases[#cases+1-i][1]
        f.scripts.OnUpdate(f, 1)
        equal(f.strings[1].text, "Home: "..home.." ms")
        equal(f.strings[2].text, "World: "..world.." ms")
        color(f.strings[1], c[2],c[3],c[4])
        local w = cases[#cases+1-i]
        color(f.strings[2], w[2],w[3],w[4])
    end
end)

test("one update per second", function()
    local f = setup(nil)
    equal(queries, 1)
    home, world = 60, 310
    f.scripts.OnUpdate(f, 0.5)
    equal(queries, 1)
    equal(f.strings[1].text, "Home: 32 ms")
    f.scripts.OnUpdate(f, 0.5)
    equal(queries, 2)
    equal(f.strings[1].text, "Home: 60 ms")
    equal(f.strings[2].text, "World: 310 ms")
end)

test("fresh and invalid positions fall back beneath minimap", function()
    for _, db in ipairs({{}, {x="bad",y=10}, {x=10}, {x=math.huge,y=0}, "bad"}) do
        local f = setup(db)
        equal(f.point[1], "TOPRIGHT")
        equal(f.point[2], minimap)
        equal(f.point[3], "BOTTOMRIGHT")
        equal(type(ForeverLatencyDB), "table")
    end
end)

test("missing minimap falls back to UIParent", function()
    local f = setup(nil, false)
    equal(f.point[2], UIParent)
    equal(f.point[3], "TOPRIGHT")
end)

test("valid saved coordinates restore", function()
    local f = setup({positioning="absolute",x=50,y=-80})
    equal(f.point[1], "CENTER")
    equal(f.point[2], UIParent)
    equal(f.point[3], "CENTER")
    equal(f.point[4], 50)
    equal(f.point[5], -80)
end)

test("left-click drag without Shift moves and saves", function()
    local f = setup({positioning="absolute"})
    f.scripts.OnDragStart(f)
    equal(f.moving, true)
    f.centerX, f.centerY = 1000, 520
    f.scripts.OnDragStop(f)
    equal(f.moving, false)
    equal(CurrentSettings().x, 40)
    equal(CurrentSettings().y, -20)
end)

test("Shift drag saves position even when Shift released first", function()
    local f = setup({positioning="absolute"})
    shift = true
    f.scripts.OnDragStart(f)
    equal(f.moving, true)
    f.centerX, f.centerY = 1080, 500
    shift = false
    f.scripts.OnDragStop(f)
    equal(f.moving, false)
    equal(CurrentSettings().x, 120)
    equal(CurrentSettings().y, -40)
    local reloaded = setup(ForeverLatencyDB)
    equal(reloaded.point[4], 120)
    equal(reloaded.point[5], -40)
end)

test("reset clears saved location and restores default on reload", function()
    local f = setup({positioning="absolute",x=50,y=-80})
    equal(SLASH_FOREVERLATENCY1, "/foreverlatency")
    SlashCmdList.FOREVERLATENCY("reset")
    equal(CurrentSettings().x, nil)
    equal(CurrentSettings().y, nil)
    equal(f.point[2], minimap)
    local reloaded = setup(ForeverLatencyDB)
    equal(reloaded.point[2], minimap)
end)

test("fresh settings default to corner and explicit modes remain unchanged", function()
    setup(nil)
    equal(CurrentSettings().positioning, "corner")
    for _, mode in ipairs({"absolute","proportional","corner"}) do
        setup({positioning=mode})
        equal(CurrentSettings().positioning,mode)
    end
end)

test("legacy position and latency defaults migrate", function()
    local f, ns = setup({x=50,y=-80})
    equal(CurrentSettings().positioning, "corner")
    equal(CurrentSettings().thresholds[1], 50)
    equal(CurrentSettings().thresholds[2], 100)
    equal(CurrentSettings().thresholds[3], 300)
    equal(f.point[1], "BOTTOMRIGHT")
    equal(f.point[4], -842.5)
    equal(f.point[5], 427)
end)

test("proportional mode preserves relative location on resize and drag", function()
    local f, ns = setup({x=480,y=-270})
    f.centerX, f.centerY = 1440, 270
    ns.SetPositioning("proportional")
    equal(CurrentSettings().x, 0.25)
    equal(CurrentSettings().y, -0.25)
    equal(f.point[4], 480)
    screenW, screenH = 2560, 1440
    f.scripts.OnEvent(f, "DISPLAY_SIZE_CHANGED")
    equal(f.point[4], 640)
    equal(f.point[5], -360)
    f.scripts.OnDragStart(f)
    f.centerX, f.centerY = 640, 1080
    f.scripts.OnDragStop(f)
    equal(CurrentSettings().x, -0.25)
    equal(CurrentSettings().y, 0.25)
    local reloaded = setup(ForeverLatencyDB)
    equal(reloaded.point[4], -480)
    equal(reloaded.point[5], 270)
end)

test("corner anchoring preserves nearest corner offsets", function()
    local f, ns = setup({x=740,y=340})
    f.centerX, f.centerY = 1700, 880
    ns.SetPositioning("corner")
    equal(CurrentSettings().anchor, "TOPRIGHT")
    equal(f.point[1], "TOPRIGHT")
    equal(f.point[3], "TOPRIGHT")
    equal(f.point[4], -152.5)
    equal(f.point[5], -167)
    screenW, screenH = 2560, 1440
    f.scripts.OnEvent(f, "UI_SCALE_CHANGED")
    equal(f.point[4], -152.5)
    equal(f.point[5], -167)
    f.scripts.OnDragStart(f)
    f.centerX, f.centerY = 100, 100
    f.scripts.OnDragStop(f)
    equal(CurrentSettings().anchor, "BOTTOMLEFT")
    equal(f.point[4], 32.5)
    equal(f.point[5], 67)
    ns.SetPositioning("absolute")
    equal(f.point[1], "CENTER")
    equal(f.point[4], -1180)
    equal(f.point[5], -620)
end)

test("custom latency thresholds and RGB colours apply and persist", function()
    local f, ns = setup(nil)
    assert(ns.SetThresholds(20,40,80))
    assert(ns.SetColour(3,0.2,0.4,0.6))
    home, world = 39, 40
    f.scripts.OnUpdate(f, 1)
    color(f.strings[1], 1,1,0)
    color(f.strings[2], 0.2,0.4,0.6)
    assert(not ns.SetThresholds(20,20,80))
    assert(not ns.SetThresholds(-1,20,80))
    assert(not ns.SetColour(3,2,0,0))
    equal(CurrentSettings().thresholds[2],40)
    local reloaded, api = setup(ForeverLatencyDB)
    color(reloaded.strings[1],1,1,0)
    equal(CurrentSettings().colours[3][2],0.4)
    api.ResetLatency()
    equal(CurrentSettings().thresholds[2],100)
    equal(CurrentSettings().colours[3][2],0.5)
end)

test("malformed settings revert to valid defaults", function()
    setup({positioning="broken",thresholds={100,50,300},colours={"bad",{1,1,0},false,{2,0,0}}})
    equal(CurrentSettings().positioning,"corner")
    equal(CurrentSettings().thresholds[1],50)
    equal(CurrentSettings().colours[1][2],1)
    equal(CurrentSettings().colours[4][1],1)
end)

test("native AddOns panel opens and controls modify real settings", function()
    local f, ns, category, opened = setup(nil, true, true)
    equal(category.name, "ForeverLatency")
    category.panel.scripts.OnShow(category.panel)
    SlashCmdList.FOREVERLATENCY("")
    equal(opened(), 7)
    local function buttons(text)
        for _, widget in ipairs(frames) do
            if widget.kind == "Button" and widget.text == text then return widget end
        end
        error("Missing button: " .. text)
    end
    equal(CurrentSettings().positioning, "corner")
    equal(buttons("Corner Anchoring").point[4], 16)
    equal(buttons("Corner Anchoring").enabled, false)
    f.centerX, f.centerY = 1440, 270
    buttons("Proportional").scripts.OnClick()
    equal(CurrentSettings().positioning,"proportional")
    local edits = {}
    for _, widget in ipairs(frames) do
        if widget.kind == "EditBox" then table.insert(edits,widget) end
    end
    equal(#edits,6)
    edits[1]:SetText("20")
    edits[2]:SetText("40")
    edits[3]:SetText("80")
    buttons("Apply ranges").scripts.OnClick()
    equal(CurrentSettings().thresholds[2],40)
    buttons("Choose colour").scripts.OnClick()
    ColorPickerFrame.info.swatchFunc()
    equal(CurrentSettings().colours[1][1],0.1)
    ColorPickerFrame.info.cancelFunc()
    equal(CurrentSettings().colours[1][1],0)
    buttons("Reset latency defaults").scripts.OnClick()
    equal(CurrentSettings().thresholds[2],100)
end)

test("appearance defaults preserve the original panel", function()
    local f, ns = setup(nil)
    local d = ns.GetSettings()
    equal(d.locked,false)
    equal(d.showFPS,true)
    equal(d.showHome,true)
    equal(d.showWorld,true)
    equal(d.fontSize,12)
    equal(d.scale,100)
    equal(d.opacity,85)
    equal(d.background,"native")
    equal(d.layout,"vertical")
    equal(d.visibility,"always")
    equal(d.interval,1)
    equal(d.colourApplication,"line")
    equal(d.fpsColourEnabled,false)
    equal(f.width,135)
    equal(f.height,66)
end)

test("locking prevents drag and unlocking restores it", function()
    local f, ns = setup(nil)
    assert(ns.SetOption("locked",true))
    equal(f.mouse,false)
    f.scripts.OnDragStart(f)
    assert(not f.moving)
    assert(ns.SetOption("locked",false))
    equal(f.mouse,true)
    f.scripts.OnDragStart(f)
    equal(f.moving,true)
    f.centerX,f.centerY=100,100
    assert(ns.SetOption("locked",true))
    equal(f.moving,false)
    equal(CurrentSettings().anchor,"BOTTOMLEFT")
end)

test("visibility toggles compact rows and hide an empty panel", function()
    local f, ns = setup(nil)
    ns.SetOption("showFPS",false)
    equal(f.strings[3]:IsShown(),false)
    equal(f.strings[1].point[5],8.5)
    equal(f.strings[2].point[5],-8.5)
    equal(f.height,49)
    ns.SetOption("showHome",false)
    ns.SetOption("showWorld",false)
    equal(f:IsShown(),false)
    ns.SetOption("showFPS",true)
    equal(f:IsShown(),true)
    equal(f.strings[3].point[5],0)
end)

test("font, scale, background opacity and horizontal layout", function()
    local f, ns = setup(nil)
    assert(ns.SetOption("fontSize",18))
    equal(f.strings[1].fontSize,18)
    assert(ns.SetOption("scale",150))
    equal(f.strings[1].fontSize,27)
    assert(f.height>66)
    assert(ns.SetOption("opacity",25))
    equal(f.backdropColor[4],0.25)
    assert(ns.SetOption("background","borderless"))
    equal(f.backdrop.edgeFile,nil)
    assert(ns.SetOption("background","transparent"))
    equal(f.backdrop,nil)
    assert(ns.SetOption("background","native"))
    assert(f.backdrop.edgeFile)
    assert(ns.SetOption("layout","horizontal"))
    equal(f.strings[1].point[5],0)
    equal(f.strings[2].point[5],0)
    equal(f.strings[3].point[5],0)
    assert(f.strings[3].point[4]<f.strings[1].point[4])
    assert(f.strings[1].point[4]<f.strings[2].point[4])
    local reloaded = setup(ForeverLatencyDB)
    equal(reloaded.strings[1].fontSize,27)
    equal(reloaded.backdropColor[4],0.25)
end)

test("horizontal layout does not shift as ordinary readings gain digits", function()
    local f, ns=setup(nil)
    ns.SetOption("layout","horizontal")
    local width=f:GetWidth()
    home,world,fps=300,1000,144
    f.scripts.OnUpdate(f,1)
    equal(f:GetWidth(),width)
end)

test("combat visibility responds to combat events", function()
    local f, ns = setup(nil)
    ns.SetOption("visibility","combat")
    equal(f:IsShown(),false)
    combat=true
    f.scripts.OnEvent(f,"PLAYER_REGEN_DISABLED")
    equal(f:IsShown(),true)
    combat=false
    f.scripts.OnEvent(f,"PLAYER_REGEN_ENABLED")
    equal(f:IsShown(),false)
    ns.SetOption("visibility","outofcombat")
    equal(f:IsShown(),true)
    combat=true
    f.scripts.OnEvent(f,"PLAYER_REGEN_DISABLED")
    equal(f:IsShown(),false)
    ns.SetOption("visibility","always")
    equal(f:IsShown(),true)
end)

test("configurable refresh interval", function()
    local f, ns = setup(nil)
    assert(ns.SetOption("interval",0.5))
    local baseline=queries
    f.scripts.OnUpdate(f,0.25)
    equal(queries,baseline)
    f.scripts.OnUpdate(f,0.25)
    equal(queries,baseline+1)
    ns.SetOption("interval",5)
    baseline=queries
    f.scripts.OnUpdate(f,4.9)
    equal(queries,baseline)
    f.scripts.OnUpdate(f,0.1)
    equal(queries,baseline+1)
    assert(not ns.SetOption("interval",0))
end)

test("FPS ranges and numeric-only colour application", function()
    local f, ns = setup(nil)
    assert(ns.SetOption("fpsColourEnabled",true))
    assert(ns.SetFPSRanges(20,40,80))
    assert(ns.SetFPSColour(3,0.2,0.4,0.6))
    fps=60
    f.scripts.OnUpdate(f,1)
    color(f.strings[3],0.2,0.4,0.6)
    assert(ns.SetOption("colourApplication","value"))
    equal(f.strings[3].text,"FPS: |cff33669960|r")
    equal(f.strings[1].text,"Home: |cff00ff0032|r ms")
    color(f.strings[1],1,1,1)
    assert(not ns.SetFPSRanges(40,20,80))
    ns.ResetFPS()
    equal(CurrentSettings().fpsThresholds[1],30)
    equal(CurrentSettings().fpsColours[1][1],1)
end)

test("invalid saved appearance preferences and invalid edits fall back safely", function()
    local f, ns = setup({fontSize=-1,scale=0,opacity=999,layout="bad",
        showFPS="bad",interval=3,visibility="bad",fpsThresholds={50,25,90}})
    equal(CurrentSettings().fontSize,12)
    equal(CurrentSettings().scale,100)
    equal(CurrentSettings().opacity,85)
    equal(CurrentSettings().layout,"vertical")
    equal(CurrentSettings().showFPS,true)
    equal(CurrentSettings().interval,1)
    equal(CurrentSettings().visibility,"always")
    equal(CurrentSettings().fpsThresholds[1],30)
    assert(not ns.SetOption("fontSize",99))
    assert(not ns.SetOption("background","invalid"))
end)

test("native settings pages expose the new controls and save their values", function()
    local f, ns, category = setup(nil,true,true)
    equal(#category.subcategories,4)
    equal(category.subcategories[1].name,"Appearance")
    equal(category.subcategories[2].name,"Display")
    equal(category.subcategories[3].name,"Colours")
    equal(category.subcategories[4].name,"Profiles")
    local function named(name)
        for _,w in ipairs(frames) do if w.name==name then return w end end
        error("Missing named control: "..name)
    end
    local function button(text)
        for _,w in ipairs(frames) do
            if w.kind=="Button" and w.text==text then return w end
        end
        error("Missing button: "..text)
    end
    local lock=named("ForeverLatencyLockedCheck")
    lock:SetChecked(true)
    lock.scripts.OnClick(lock)
    equal(CurrentSettings().locked,true)
    local font=named("ForeverLatencyFontSizeSlider")
    equal(font.template,"BackdropTemplate")
    equal(font.orientation,"HORIZONTAL")
    assert(font.thumb)
    font:SetValue(20)
    equal(CurrentSettings().fontSize,20)
    local scale=named("ForeverLatencyScaleSlider")
    scale:SetValue(150)
    equal(CurrentSettings().scale,150)
    local opacity=named("ForeverLatencyOpacitySlider")
    opacity:SetValue(45)
    equal(CurrentSettings().opacity,45)
    button("Borderless").scripts.OnClick()
    equal(CurrentSettings().background,"borderless")
    button("Horizontal").scripts.OnClick()
    equal(CurrentSettings().layout,"horizontal")
    button("Value only").scripts.OnClick()
    equal(CurrentSettings().colourApplication,"value")
    local showHome=named("ForeverLatencyShowHomeCheck")
    showHome:SetChecked(false)
    showHome.scripts.OnClick(showHome)
    equal(CurrentSettings().showHome,false)
    button("0.5 s").scripts.OnClick()
    equal(CurrentSettings().interval,0.5)
    button("In combat").scripts.OnClick()
    equal(CurrentSettings().visibility,"combat")
    local fpsCheck=named("ForeverLatencyFPSColourCheck")
    fpsCheck:SetChecked(true)
    fpsCheck.scripts.OnClick(fpsCheck)
    equal(CurrentSettings().fpsColourEnabled,true)
    local edits={}
    for _,w in ipairs(frames) do if w.kind=="EditBox" then edits[#edits+1]=w end end
    edits[4]:SetText("25"); edits[5]:SetText("50"); edits[6]:SetText("100")
    button("Apply FPS ranges").scripts.OnClick()
    equal(CurrentSettings().fpsThresholds[1],25)
    button("Reset FPS defaults").scripts.OnClick()
    equal(CurrentSettings().fpsThresholds[1],30)
end)

test("shared legacy configuration migrates and characters become independent",function()
    local _,api=setup({positioning="absolute",x=75,y=-30,fontSize=15,thresholds={40,90,200}},nil,nil,"Alice","Realm One")
    equal(api.GetProfileKey(),"Alice - Realm One")
    equal(CurrentSettings().fontSize,15)
    equal(CurrentSettings().x,75)
    api.SetOption("fontSize",20)
    api.SetThresholds(30,60,90)
    local root=ForeverLatencyDB
    local _,bob=setup(root,nil,nil,"Bob","Realm One")
    equal(CurrentSettings().fontSize,15)
    equal(CurrentSettings().thresholds[1],40)
    equal(#bob.ListProfiles(),1)
    equal(bob.ListProfiles()[1],"Alice - Realm One")
    bob.SetOption("fontSize",18)
    local _,alice=setup(root,nil,nil,"Alice","Realm One")
    equal(CurrentSettings().fontSize,20)
    equal(CurrentSettings().thresholds[1],30)
    local _,other=setup(root,nil,nil,"Alice","Realm Two")
    equal(CurrentSettings().fontSize,15)
    equal(#other.ListProfiles(),2)
end)

test("copying a profile applies every setting and keeps nested data independent",function()
    local sourceFrame,alice=setup(nil,nil,nil,"Alice","Realm One")
    sourceFrame.scripts.OnDragStart(sourceFrame)
    sourceFrame.centerX,sourceFrame.centerY=1700,880
    sourceFrame.scripts.OnDragStop(sourceFrame)
    local sourceX,sourceY=CurrentSettings().x,CurrentSettings().y
    alice.SetOption("fontSize",22)
    alice.SetOption("layout","horizontal")
    alice.SetColour(1,0.2,0.3,0.4)
    alice.SetFPSRanges(20,40,80)
    alice.SetFPSColour(2,0.4,0.5,0.6)
    alice.SetOption("visibility","outofcombat")
    local root=ForeverLatencyDB
    local f,bob=setup(root,nil,nil,"Bob","Realm One")
    assert(not bob.CopyProfile("Bob - Realm One"))
    assert(not bob.CopyProfile("Missing - Realm One"))
    assert(bob.CopyProfile("Alice - Realm One"))
    equal(CurrentSettings().fontSize,22)
    equal(CurrentSettings().layout,"horizontal")
    equal(CurrentSettings().colours[1][2],0.3)
    equal(CurrentSettings().fpsThresholds[1],20)
    equal(CurrentSettings().fpsColours[2][3],0.6)
    equal(CurrentSettings().visibility,"outofcombat")
    equal(CurrentSettings().x,sourceX)
    equal(CurrentSettings().y,sourceY)
    equal(f.point[1],"TOPRIGHT")
    equal(f.point[4],sourceX)
    equal(f.strings[1].fontSize,22)
    bob.SetColour(1,0,1,0)
    bob.SetOption("fontSize",10)
    local _,reloaded=setup(root,nil,nil,"Alice","Realm One")
    equal(CurrentSettings().fontSize,22)
    equal(CurrentSettings().colours[1][2],0.3)
    local _,reloadedBob=setup(root,nil,nil,"Bob","Realm One")
    equal(CurrentSettings().fontSize,10)
    equal(CurrentSettings().colours[1][2],1)
end)

test("profiles page requires confirmation and copies the selected character",function()
    local _,alice=setup(nil,nil,nil,"Alice","Realm One")
    alice.SetOption("fontSize",23)
    local root=ForeverLatencyDB
    local _,bob,category=setup(root,true,true,"Bob","Realm One")
    local panel=category.subcategories[4].panel
    panel.scripts.OnShow(panel)
    local function button(text)
        for _,w in ipairs(frames) do
            if w.parent==panel and w.kind=="Button" and w.text==text then return w end
        end
        error("Missing profile button: "..text)
    end
    button("Copy profile").scripts.OnClick()
    equal(CurrentSettings().fontSize,12)
    button("Confirm copy").scripts.OnClick()
    equal(CurrentSettings().fontSize,23)
end)

test("profile dropdown selects a specific character and cancel prevents overwriting",function()
    local _,first=setup(nil,nil,nil,"Alice","Realm One")
    first.SetOption("fontSize",21)
    local root=ForeverLatencyDB
    local _,second=setup(root,nil,nil,"Charlie","Realm Two")
    second.SetOption("fontSize",25)
    local _,current,category=setup(root,true,true,"Bob","Realm One")
    local panel=category.subcategories[4].panel
    panel.scripts.OnShow(panel)
    local dropdown,copy,cancel
    for _,widget in ipairs(frames) do
        if widget.parent==panel then
            if widget.kind=="DropdownButton" then dropdown=widget end
            if widget.text=="Copy profile" then copy=widget end
            if widget.text=="Cancel" then cancel=widget end
        end
    end
    local choices={}
    dropdown.menu(dropdown,{CreateRadio=function(_,name,_,action) choices[name]=action end})
    assert(choices["Alice - Realm One"])
    assert(choices["Charlie - Realm Two"])
    choices["Charlie - Realm Two"]()
    equal(dropdown.displayText,"Charlie - Realm Two")
    copy.scripts.OnClick()
    cancel.scripts.OnClick()
    equal(CurrentSettings().fontSize,12)
    equal(copy.text,"Copy profile")
    copy.scripts.OnClick()
    copy.scripts.OnClick()
    equal(CurrentSettings().fontSize,25)
end)

test("Forever uses first name and surname even when realm is hidden",function()
    local f,api,category=setup({fontSize=15},true,true,"Example",false,"First")
    equal(api.GetProfileKey(),"Example First")
    equal(CurrentSettings().fontSize,15)
    assert(f:IsShown())
    assert(category and category.name=="ForeverLatency")
    api.SetOption("fontSize",24)
    local root=ForeverLatencyDB
    local second,api2=setup(root,true,true,"Example",false,"Second")
    equal(api2.GetProfileKey(),"Example Second")
    equal(CurrentSettings().fontSize,15)
    equal(api2.ListProfiles()[1],"Example First")
    assert(api2.CopyProfile("Example First"))
    equal(CurrentSettings().fontSize,24)
    equal(second.strings[1].fontSize,24)
end)

print(string.format("%d tests passed", passed))
