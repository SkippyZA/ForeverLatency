local ADDON_NAME, ns = ...

local frame = CreateFrame("Frame", nil, UIParent, "BackdropTemplate")
frame:SetSize(135, 66)
frame:SetMovable(true)
frame:SetClampedToScreen(true)
frame:EnableMouse(true)
frame:RegisterForDrag("LeftButton")

local function MakeReading()
    local text = frame:CreateFontString(nil, "OVERLAY", "GameFontHighlight")
    text:SetJustifyH("LEFT")
    return text
end

-- Keep the existing creation order for stable references.
local homeText, worldText, fpsText = MakeReading(), MakeReading(), MakeReading()
local fontFile, baseFontSize, fontFlags = homeText:GetFont()
baseFontSize = baseFontSize or 12
local readings = {
    {text=fpsText, key="showFPS"},
    {text=homeText, key="showHome"},
    {text=worldText, key="showWorld"},
}

local DEFAULT_THRESHOLDS = {50, 100, 300}
local DEFAULT_COLOURS = {{0, 1, 0}, {1, 1, 0}, {1, 0.5, 0}, {1, 0, 0}}
local DEFAULT_FPS_THRESHOLDS = {30, 60, 90}
local DEFAULT_FPS_COLOURS = {{1, 0, 0}, {1, 0.5, 0}, {1, 1, 0}, {0, 1, 0}}
local MODES = {absolute=true, proportional=true, corner=true}
local CORNERS = {TOPLEFT=true, TOPRIGHT=true, BOTTOMLEFT=true, BOTTOMRIGHT=true}
local DEFAULTS = {
    locked=false, showFPS=true, showHome=true, showWorld=true,
    fontSize=math.floor(baseFontSize+0.5), scale=100, opacity=85,
    fpsColourEnabled=false, colourApplication="line", layout="vertical",
    background="native", visibility="always", interval=1,
}
local db, profileStore, profileKey
local dragging, inCombat = false, false
local elapsed = 0

local function IsFinite(value)
    return type(value) == "number" and value == value and
        value ~= math.huge and value ~= -math.huge
end

local function IntegerBetween(value, low, high)
    return IsFinite(value) and value >= low and value <= high and value == math.floor(value)
end

local function ValidOption(key, value)
    if type(DEFAULTS[key]) == "boolean" then return type(value) == "boolean" end
    if key == "fontSize" then return IntegerBetween(value,8,28) end
    if key == "scale" then return IntegerBetween(value,50,200) end
    if key == "opacity" then return IntegerBetween(value,0,100) end
    if key == "colourApplication" then return value == "line" or value == "value" end
    if key == "layout" then return value == "vertical" or value == "horizontal" end
    if key == "background" then return value == "native" or value == "borderless" or value == "transparent" end
    if key == "visibility" then return value == "always" or value == "combat" or value == "outofcombat" end
    if key == "interval" then return value == 0.5 or value == 1 or value == 2 or value == 5 end
    return false
end

local function ValidThresholds(a, b, c)
    return IsFinite(a) and IsFinite(b) and IsFinite(c) and a >= 1 and a < b and b < c and
        a == math.floor(a) and b == math.floor(b) and c == math.floor(c)
end

local function ValidColour(r, g, b)
    return IsFinite(r) and IsFinite(g) and IsFinite(b) and
        r >= 0 and r <= 1 and g >= 0 and g <= 1 and b >= 0 and b <= 1
end

local function SaveCornerOffset(x, y, width, height)
    if not (IsFinite(width) and IsFinite(height)) or width <= 0 or height <= 0 then return false end
    local horizontal = x >= 0 and 1 or -1
    local vertical = y >= 0 and 1 or -1
    db.anchor = (vertical == 1 and "TOP" or "BOTTOM") ..
        (horizontal == 1 and "RIGHT" or "LEFT")
    db.x = x - horizontal * (width - frame:GetWidth()) / 2
    db.y = y - vertical * (height - frame:GetHeight()) / 2
    return true
end

local function InitialiseRanges(thresholdKey, colourKey, defaultThresholds, defaultColours)
    if type(db[thresholdKey]) ~= "table" or not ValidThresholds(unpack(db[thresholdKey],1,3)) then
        db[thresholdKey] = {unpack(defaultThresholds)}
    end
    if type(db[colourKey]) ~= "table" then db[colourKey] = {} end
    for i = 1, 4 do
        local c = db[colourKey][i]
        if type(c) ~= "table" or not ValidColour(c[1],c[2],c[3]) then
            db[colourKey][i] = {unpack(defaultColours[i])}
        end
    end
end

local function CopyTable(value, seen)
    if type(value) ~= "table" then return value end
    seen = seen or {}
    if seen[value] then return seen[value] end
    local copy = {}
    seen[value] = copy
    for key, child in pairs(value) do copy[key] = CopyTable(child, seen) end
    return copy
end

local function UsableName(value)
    return (not issecretvalue or not issecretvalue(value)) and
        type(value) == "string" and value ~= "" and value ~= "Unknown" and value ~= UNKNOWNOBJECT
end

local function CharacterKey()
    local name, second = UnitName("player")
    local interface = select(4, GetBuildInfo()) or 0
    if interface >= 16000 and interface < 20000 then
        -- Forever hides realm names; the second unit name is the character's surname.
        if (not UsableName(name) or not UsableName(second)) and UnitFullName then
            local fullName, surname = UnitFullName("player")
            if UsableName(fullName) and UsableName(surname) then
                name, second = fullName, surname
            end
        end
        if not (UsableName(name) and UsableName(second)) then return nil end
        return name .. " " .. second
    end
    local realm = GetRealmName()
    if not (UsableName(name) and UsableName(realm)) then return nil end
    return name .. " - " .. realm
end

local function SelectCharacterProfile()
    profileKey = CharacterKey()
    if not profileKey then return false end
    local old = type(ForeverLatencyDB) == "table" and ForeverLatencyDB or {}
    if type(old.profiles) ~= "table" then
        -- Retain the former shared settings as a snapshot for characters not yet logged in.
        ForeverLatencyDB = {schemaVersion = 2, profiles = {}, seed = CopyTable(old)}
    else
        ForeverLatencyDB = old
    end
    profileStore = ForeverLatencyDB
    if type(profileStore.seed) ~= "table" then profileStore.seed = {} end
    if type(profileStore.profiles[profileKey]) ~= "table" then
        profileStore.profiles[profileKey] = CopyTable(profileStore.seed)
    end
    db = profileStore.profiles[profileKey]
    return true
end

local function InitialiseSettings()
    if not MODES[db.positioning] then
        local legacy = db.positioning == nil and IsFinite(db.x) and IsFinite(db.y)
        db.positioning = "corner"
        if not legacy or not SaveCornerOffset(db.x,db.y,UIParent:GetWidth(),UIParent:GetHeight()) then
            db.x,db.y,db.anchor=nil,nil,nil
        end
    end
    for key, default in pairs(DEFAULTS) do
        if not ValidOption(key,db[key]) then db[key]=default end
    end
    InitialiseRanges("thresholds","colours",DEFAULT_THRESHOLDS,DEFAULT_COLOURS)
    InitialiseRanges("fpsThresholds","fpsColours",DEFAULT_FPS_THRESHOLDS,DEFAULT_FPS_COLOURS)
end

local function ColourFor(value, thresholds, colours)
    local band = value < thresholds[1] and 1 or value < thresholds[2] and 2 or
        value < thresholds[3] and 3 or 4
    return colours[band]
end

local function SetReading(text,label,value,suffix,colour)
    local r,g,b = colour[1],colour[2],colour[3]
    if db.colourApplication == "value" then
        local rgb = string.format("%02x%02x%02x",math.floor(r*255+0.5),
            math.floor(g*255+0.5),math.floor(b*255+0.5))
        text:SetText(label .. ": |cff" .. rgb .. value .. "|r" .. suffix)
        text:SetTextColor(1,1,1)
    else
        text:SetText(label .. ": " .. value .. suffix)
        text:SetTextColor(r,g,b)
    end
end

local NEUTRAL, UNAVAILABLE = {1,1,1}, {0.7,0.7,0.7}
local function SetLatency(text,label,value)
    if not IsFinite(value) or value < 0 then
        SetReading(text,label,"--"," ms",UNAVAILABLE)
    else
        SetReading(text,label,tostring(value)," ms",ColourFor(value,db.thresholds,db.colours))
    end
end

local function LayoutReadings()
    local scale = db.scale/100
    local ratio = db.fontSize/baseFontSize*scale
    local row = 17*ratio
    local padding = 9*scale

    local active={}
    for _, reading in ipairs(readings) do
        if db[reading.key] then
            reading.text:Show()
            active[#active+1]=reading.text
        else
            reading.text:Hide()
        end
    end
    local count=#active
    if count==0 then return end
    local width,height
    -- Stable minimum widths prevent ordinary value changes moving the panel.
    if db.layout=="horizontal" then
        local x=padding
        for i,text in ipairs(active) do
            text:ClearAllPoints()
            text:SetPoint("LEFT",frame,"LEFT",x,0)
            local cell=math.max((text==fpsText and 75 or 117)*ratio,text:GetStringWidth())
            x=x+cell+(i<count and 12*scale or 0)
        end
        width,height=x+padding,row+15*scale
    else
        width=135*ratio
        for i,text in ipairs(active) do
            text:ClearAllPoints()
            text:SetPoint("LEFT",frame,"LEFT",padding,((count+1)/2-i)*row)
            width=math.max(width,text:GetStringWidth()+2*padding)
        end
        height=count*row+15*scale
    end
    if frame:GetWidth()~=width or frame:GetHeight()~=height then frame:SetSize(width,height) end
end

local function ApplyAppearance()
    local scale=db.scale/100
    for _,reading in ipairs(readings) do
        reading.text:SetFont(fontFile,db.fontSize*scale,fontFlags)
    end
    if db.background=="transparent" then
        frame:SetBackdrop(nil)
    elseif db.background=="borderless" then
        frame:SetBackdrop({
            bgFile="Interface\\Tooltips\\UI-Tooltip-Background",
            tile=true,tileSize=16*scale,
        })
        frame:SetBackdropColor(0,0,0,db.opacity/100)
    else
        frame:SetBackdrop({
            bgFile="Interface\\Tooltips\\UI-Tooltip-Background",
            edgeFile="Interface\\Tooltips\\UI-Tooltip-Border",
            tile=true,tileSize=16*scale,edgeSize=12*scale,
            insets={left=3*scale,right=3*scale,top=3*scale,bottom=3*scale},
        })
        frame:SetBackdropColor(0,0,0,db.opacity/100)
        frame:SetBackdropBorderColor(0.85,0.78,0.5,1)
    end
    frame:EnableMouse(not db.locked)
end

local function UpdateLatency()
    local _,_,home,world=GetNetStats()
    SetLatency(homeText,"Home",home)
    SetLatency(worldText,"World",world)
    local fps=GetFramerate()
    if IsFinite(fps) and fps>=0 then
        fps=math.floor(fps+0.5)
        local colour=db.fpsColourEnabled and ColourFor(fps,db.fpsThresholds,db.fpsColours) or NEUTRAL
        SetReading(fpsText,"FPS",tostring(fps),"",colour)
    else
        SetReading(fpsText,"FPS","--","",UNAVAILABLE)
    end
    if not dragging then LayoutReadings() end
end

local lastWidth,lastHeight
local function RestorePosition()
    lastWidth,lastHeight=UIParent:GetWidth(),UIParent:GetHeight()
    frame:ClearAllPoints()
    if IsFinite(db.x) and IsFinite(db.y) then
        if db.positioning=="absolute" then
            frame:SetPoint("CENTER",UIParent,"CENTER",db.x,db.y)
            return
        elseif db.positioning=="proportional" and lastWidth>0 and lastHeight>0 then
            frame:SetPoint("CENTER",UIParent,"CENTER",db.x*lastWidth,db.y*lastHeight)
            return
        elseif db.positioning=="corner" and CORNERS[db.anchor] then
            frame:SetPoint(db.anchor,UIParent,db.anchor,db.x,db.y)
            return
        end
    end
    if Minimap then
        frame:SetPoint("TOPRIGHT",Minimap,"BOTTOMRIGHT",0,-10)
    else
        frame:SetPoint("TOPRIGHT",UIParent,"TOPRIGHT",-24,-210)
    end
end

local function SavePosition()
    local x,y=frame:GetCenter()
    local parentX,parentY=UIParent:GetCenter()
    if not (IsFinite(x) and IsFinite(y) and IsFinite(parentX) and IsFinite(parentY)) then return false end
    x,y=x-parentX,y-parentY
    local width,height=UIParent:GetWidth(),UIParent:GetHeight()
    if db.positioning=="proportional" then
        if width<=0 or height<=0 then return false end
        db.x,db.y,db.anchor=x/width,y/height,nil
    elseif db.positioning=="corner" then
        return SaveCornerOffset(x,y,width,height)
    else
        db.x,db.y,db.anchor=x,y,nil
    end
    return true
end

local function StopDragging(save)
    if dragging then
        dragging=false
        frame:StopMovingOrSizing()
        frame:SetUserPlaced(false)
        if save and SavePosition() then RestorePosition() end
    end
end

local function ApplyVisibility()
    local hasReading=db.showFPS or db.showHome or db.showWorld
    local visible=hasReading and (db.visibility=="always" or
        db.visibility=="combat" and inCombat or db.visibility=="outofcombat" and not inCombat)
    if visible then
        frame:Show()
    else
        StopDragging(true)
        frame:Hide()
    end
end

frame:SetScript("OnDragStart",function(self)
    if not db or db.locked then return end
    dragging=true
    self:StartMoving()
end)
frame:SetScript("OnDragStop",function() StopDragging(true) end)

function ns.GetSettings() return db end

function ns.GetProfileKey() return profileKey end

function ns.ListProfiles()
    local list = {}
    if profileStore then
        for key, profile in pairs(profileStore.profiles) do
            if type(key) == "string" and key ~= profileKey and type(profile) == "table" then
                list[#list+1] = key
            end
        end
    end
    table.sort(list)
    return list
end

function ns.CopyProfile(source)
    if not profileStore or source == profileKey or type(profileStore.profiles[source]) ~= "table" then
        return false
    end
    StopDragging(false)
    db = CopyTable(profileStore.profiles[source])
    profileStore.profiles[profileKey] = db
    InitialiseSettings()
    elapsed = 0
    ApplyAppearance()
    UpdateLatency()
    RestorePosition()
    ApplyVisibility()
    return true
end

function ns.SetPositioning(mode)
    if not MODES[mode] then return false end
    if db.positioning==mode then return true end
    StopDragging(false)
    db.positioning=mode
    if not SavePosition() then db.x,db.y,db.anchor=nil,nil,nil end
    RestorePosition()
    return true
end

function ns.ResetPosition()
    StopDragging(false)
    db.x,db.y,db.anchor=nil,nil,nil
    RestorePosition()
end

function ns.SetOption(key,value)
    if not ValidOption(key,value) then return false end
    if db[key]==value then return true end
    StopDragging(true)
    db[key]=value
    if key=="interval" then elapsed=0 end
    ApplyAppearance()
    UpdateLatency()
    ApplyVisibility()
    return true
end

local function SetThresholds(key,a,b,c)
    if not ValidThresholds(a,b,c) then return false end
    db[key]={a,b,c}
    UpdateLatency()
    return true
end
local function SetColour(key,index,r,g,b)
    if not IntegerBetween(index,1,4) or not ValidColour(r,g,b) then return false end
    db[key][index]={r,g,b}
    UpdateLatency()
    return true
end
local function ResetRanges(thresholdKey,colourKey,thresholds,colours)
    db[thresholdKey]={unpack(thresholds)}
    db[colourKey]={}
    for i=1,4 do db[colourKey][i]={unpack(colours[i])} end
    UpdateLatency()
end
function ns.SetThresholds(a,b,c) return SetThresholds("thresholds",a,b,c) end
function ns.SetColour(i,r,g,b) return SetColour("colours",i,r,g,b) end
function ns.ResetLatency() ResetRanges("thresholds","colours",DEFAULT_THRESHOLDS,DEFAULT_COLOURS) end
function ns.SetFPSRanges(a,b,c) return SetThresholds("fpsThresholds",a,b,c) end
function ns.SetFPSColour(i,r,g,b) return SetColour("fpsColours",i,r,g,b) end
function ns.ResetFPS() ResetRanges("fpsThresholds","fpsColours",DEFAULT_FPS_THRESHOLDS,DEFAULT_FPS_COLOURS) end

local function InitialiseCharacter(self)
    if db or not SelectCharacterProfile() then return end
    self:UnregisterEvent("PLAYER_LOGIN")
    InitialiseSettings()
    inCombat=not not InCombatLockdown()
    ApplyAppearance()
    UpdateLatency()
    RestorePosition()
    ApplyVisibility()
    self:RegisterEvent("DISPLAY_SIZE_CHANGED")
    self:RegisterEvent("UI_SCALE_CHANGED")
    self:RegisterEvent("PLAYER_REGEN_DISABLED")
    self:RegisterEvent("PLAYER_REGEN_ENABLED")
    self:RegisterEvent("PLAYER_ENTERING_WORLD")
    if ns.RegisterOptions then ns.RegisterOptions() end
    self:SetScript("OnUpdate",function(_,delta)
        elapsed=elapsed+delta
        if elapsed>=db.interval then
            elapsed=elapsed%db.interval
            if not dragging and db.positioning=="proportional" and
                (lastWidth~=UIParent:GetWidth() or lastHeight~=UIParent:GetHeight()) then
                RestorePosition()
            end
            UpdateLatency()
        end
    end)
end

frame:RegisterEvent("ADDON_LOADED")
frame:SetScript("OnEvent",function(self,event,addon)
    if event=="ADDON_LOADED" then
        if addon~=ADDON_NAME then return end
        self:UnregisterEvent("ADDON_LOADED")
        -- Wait until character identity is available, rather than saving a shared or unknown profile.
        self:RegisterEvent("PLAYER_LOGIN")
        self:RegisterEvent("PLAYER_ENTERING_WORLD")
        if IsLoggedIn and IsLoggedIn() then InitialiseCharacter(self) end
    elseif not db then
        if event=="PLAYER_LOGIN" or event=="PLAYER_ENTERING_WORLD" then InitialiseCharacter(self) end
    elseif event=="PLAYER_REGEN_DISABLED" or event=="PLAYER_REGEN_ENABLED" or event=="PLAYER_ENTERING_WORLD" then
        if event=="PLAYER_REGEN_DISABLED" then inCombat=true
        elseif event=="PLAYER_REGEN_ENABLED" then inCombat=false
        else inCombat=not not InCombatLockdown() end
        ApplyVisibility()
        if frame:IsShown() then
            elapsed=0
            UpdateLatency()
            if not dragging then RestorePosition() end
        end
    elseif not dragging and (event=="DISPLAY_SIZE_CHANGED" or event=="UI_SCALE_CHANGED") then
        RestorePosition()
    end
end)

SLASH_FOREVERLATENCY1="/foreverlatency"
SlashCmdList.FOREVERLATENCY=function(message)
    if not db then return end
    if message:lower():match("^%s*reset%s*$") then ns.ResetPosition()
    elseif ns.OpenOptions then ns.OpenOptions() end
end
