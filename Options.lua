local _, ns = ...
local category

local function Panel(title)
    local panel=CreateFrame("Frame")
    panel:SetSize(520,485)
    local heading=panel:CreateFontString(nil,"ARTWORK","GameFontNormalLarge")
    heading:SetPoint("TOPLEFT",panel,"TOPLEFT",16,-16)
    heading:SetText(title)
    return panel
end

local function Label(panel,text,x,y,font)
    local label=panel:CreateFontString(nil,"ARTWORK",font or "GameFontHighlight")
    label:SetPoint("TOPLEFT",panel,"TOPLEFT",x,-y)
    label:SetJustifyH("LEFT")
    label:SetText(text)
    return label
end

local function Button(panel,text,x,y,width,callback)
    local button=CreateFrame("Button",nil,panel,"UIPanelButtonTemplate")
    button:SetSize(width,24)
    button:SetPoint("TOPLEFT",panel,"TOPLEFT",x,-y)
    button:SetText(text)
    button:SetScript("OnClick",callback)
    return button
end

local function NumberBox(panel,x,y,width)
    local edit=CreateFrame("EditBox",nil,panel,"InputBoxTemplate")
    edit:SetSize(width or 85,24)
    edit:SetPoint("TOPLEFT",panel,"TOPLEFT",x,-y)
    edit:SetAutoFocus(false)
    edit:SetNumeric(true)
    edit:SetMaxLetters(8)
    edit:SetScript("OnEscapePressed",function(self) self:ClearFocus() end)
    return edit
end

local function Checkbox(panel,id,text,key,x,y)
    local check=CreateFrame("CheckButton","ForeverLatency"..id.."Check",panel,"UICheckButtonTemplate")
    check:SetSize(26,26)
    check:SetPoint("TOPLEFT",panel,"TOPLEFT",x,-y)
    Label(panel,text,x+31,y+6)
    check:SetScript("OnClick",function(self)
        ns.SetOption(key,not not self:GetChecked())
    end)
    return function() check:SetChecked(ns.GetSettings()[key]) end
end

local function Choices(panel,title,key,y,choices)
    Label(panel,title,16,y,"GameFontNormal")
    local buttons={}
    local function Refresh()
        local value=ns.GetSettings()[key]
        for i,choice in ipairs(choices) do buttons[i]:SetEnabled(choice[1]~=value) end
    end
    local x=16
    for i,choice in ipairs(choices) do
        local value,text,width=choice[1],choice[2],choice[3]
        buttons[i]=Button(panel,text,x,y+23,width,function()
            ns.SetOption(key,value)
            Refresh()
        end)
        x=x+width+8
    end
    return Refresh
end

local function Slider(panel,id,title,key,y,low,high,step,suffix)
    Label(panel,title,16,y,"GameFontNormal")
    local slider=CreateFrame("Slider","ForeverLatency"..id.."Slider",panel,"BackdropTemplate")
    slider:SetOrientation("HORIZONTAL")
    slider:EnableMouse(true)
    slider:SetBackdrop({
        bgFile="Interface\\Buttons\\UI-SliderBar-Background",
        edgeFile="Interface\\Buttons\\UI-SliderBar-Border",
        tile=true,tileSize=8,edgeSize=8,
        insets={left=3,right=3,top=6,bottom=6},
    })
    slider:SetThumbTexture("Interface\\Buttons\\UI-SliderBar-Button-Horizontal")
    slider:SetSize(260,17)
    slider:SetPoint("TOPLEFT",panel,"TOPLEFT",20,-(y+28))
    slider:SetMinMaxValues(low,high)
    slider:SetValueStep(step)
    if slider.SetObeyStepOnDrag then slider:SetObeyStepOnDrag(true) end
    local valueLabel=Label(panel,"",300,y+26)
    local updating=false
    local function Refresh()
        updating=true
        local value=ns.GetSettings()[key]
        slider:SetValue(value)
        valueLabel:SetText(tostring(value)..suffix)
        updating=false
    end
    slider:SetScript("OnValueChanged",function(_,value)
        if updating then return end
        value=math.floor(value+0.5)
        ns.SetOption(key,value)
        valueLabel:SetText(tostring(ns.GetSettings()[key])..suffix)
    end)
    return Refresh
end

local function OnShow(panel,refreshers)
    local function Refresh()
        for _,refresh in ipairs(refreshers) do refresh() end
    end
    panel:SetScript("OnShow",Refresh)
    Refresh()
end

local function PositioningPanel()
    local panel=Panel("ForeverLatency - Positioning")
    Label(panel,"Positioning mode",16,51,"GameFontNormal")
    local selected=Label(panel,"",16,76)
    local description=Label(panel,"",16,99,"GameFontHighlightSmall")
    local modes={
        {key="corner",text="Corner Anchoring",width=150,
            description="Keeps the same distance from the nearest screen corner."},
        {key="absolute",text="Absolute",width=110,
            description="Fixed offset from the centre of the screen."},
        {key="proportional",text="Proportional",width=125,
            description="Keeps the same relative screen position at different resolutions."},
    }
    local function RefreshPositioning()
        local current=ns.GetSettings().positioning
        for _,mode in ipairs(modes) do
            local active=mode.key==current
            mode.button:SetEnabled(not active)
            if active then
                selected:SetText("Current: "..mode.text)
                description:SetText(mode.description)
            end
        end
    end
    local x=16
    for _,mode in ipairs(modes) do
        local key=mode.key
        mode.button=Button(panel,mode.text,x,120,mode.width,function()
            ns.SetPositioning(key)
            RefreshPositioning()
        end)
        x=x+mode.width+8
    end
    local lock=Checkbox(panel,"Locked","Lock position (prevent dragging)","locked",16,165)
    Button(panel,"Reset position",16,207,125,function()
        ns.ResetPosition()
        RefreshPositioning()
    end)
    OnShow(panel,{RefreshPositioning,lock})
    return panel
end

local function AppearancePanel()
    local panel=Panel("ForeverLatency - Appearance")
    local refreshers={
        Slider(panel,"FontSize","Font size","fontSize",53,8,28,1,""),
        Slider(panel,"Scale","Panel scale","scale",120,50,200,5,"%"),
        Slider(panel,"Opacity","Background opacity","opacity",187,0,100,1,"%"),
        Choices(panel,"Background style","background",252,{
            {"native","Native",105},{"borderless","Borderless",115},{"transparent","Transparent",125},
        }),
        Choices(panel,"Display layout","layout",315,{
            {"vertical","Vertical",110},{"horizontal","Horizontal",115},
        }),
        Choices(panel,"Colour application","colourApplication",378,{
            {"line","Entire line",120},{"value","Value only",120},
        }),
    }
    OnShow(panel,refreshers)
    return panel
end

local function DisplayPanel()
    local panel=Panel("ForeverLatency - Display")
    Label(panel,"Visible readings",16,53,"GameFontNormal")
    local refreshers={
        Checkbox(panel,"ShowFPS","FPS","showFPS",16,78),
        Checkbox(panel,"ShowHome","Home latency","showHome",16,109),
        Checkbox(panel,"ShowWorld","World latency","showWorld",16,140),
        Choices(panel,"Refresh interval","interval",184,{
            {0.5,"0.5 s",85},{1,"1 s",85},{2,"2 s",85},{5,"5 s",85},
        }),
        Choices(panel,"Visibility conditions","visibility",251,{
            {"always","Always",105},{"combat","In combat",115},{"outofcombat","Out of combat",135},
        }),
    }
    OnShow(panel,refreshers)
    return panel
end

local function PickColour(old,apply)
    local r,g,b=old[1],old[2],old[3]
    local function Preview() apply(ColorPickerFrame:GetColorRGB()) end
    local function Cancel() apply(r,g,b) end
    if ColorPickerFrame.SetupColorPickerAndShow then
        ColorPickerFrame:SetupColorPickerAndShow({
            r=r,g=g,b=b,hasOpacity=false,swatchFunc=Preview,cancelFunc=Cancel,
        })
    else
        ColorPickerFrame.func=Preview
        ColorPickerFrame.hasOpacity=false
        ColorPickerFrame.cancelFunc=Cancel
        ColorPickerFrame:SetColorRGB(r,g,b)
        ColorPickerFrame:Show()
    end
end

local function Ranges(panel,x,isFPS)
    local thresholdKey=isFPS and "fpsThresholds" or "thresholds"
    local colourKey=isFPS and "fpsColours" or "colours"
    local unit=isFPS and " FPS" or " ms"
    local setThresholds=isFPS and ns.SetFPSRanges or ns.SetThresholds
    local setColour=isFPS and ns.SetFPSColour or ns.SetColour
    local reset=isFPS and ns.ResetFPS or ns.ResetLatency
    Label(panel,isFPS and "FPS ranges" or "Latency ranges",x,93,"GameFontNormal")
    Label(panel,"Start of each range ("..(isFPS and "FPS" or "ms")..")",x,115,"GameFontHighlightSmall")
    local edits,ranges,swatches={},{},{}
    for i=1,3 do
        local left=x+5+(i-1)*77
        Label(panel,"Range "..(i+1),left,137,"GameFontHighlightSmall")
        edits[i]=NumberBox(panel,left,153,67)
    end
    local status=Label(panel,"",x,213,"GameFontHighlightSmall")
    local function Refresh(refreshEdits)
        local d=ns.GetSettings()
        local t=d[thresholdKey]
        if refreshEdits then
            for i=1,3 do edits[i]:SetText(tostring(t[i])) end
        end
        local labels={
            "0 - "..(t[1]-1)..unit,
            t[1].." - "..(t[2]-1)..unit,
            t[2].." - "..(t[3]-1)..unit,
            t[3].."+"..unit,
        }
        for i=1,4 do
            local c=d[colourKey][i]
            ranges[i]:SetText(labels[i])
            ranges[i]:SetTextColor(c[1],c[2],c[3])
            swatches[i]:SetColorTexture(c[1],c[2],c[3],1)
        end
    end
    local function ApplyRanges()
        local a,b,c=tonumber(edits[1]:GetText()),tonumber(edits[2]:GetText()),tonumber(edits[3]:GetText())
        if setThresholds(a,b,c) then
            for _,edit in ipairs(edits) do edit:ClearFocus() end
            status:SetTextColor(0.3,1,0.3)
            status:SetText("Ranges saved.")
            Refresh(true)
        else
            status:SetTextColor(1,0.25,0.25)
            status:SetText("Use ascending positive integers.")
        end
    end
    Button(panel,isFPS and "Apply FPS ranges" or "Apply ranges",x,183,140,ApplyRanges)
    for _,edit in ipairs(edits) do edit:SetScript("OnEnterPressed",ApplyRanges) end
    for i=1,4 do
        local band=i
        local y=240+(i-1)*32
        ranges[i]=Label(panel,"",x,y+5)
        local button=Button(panel,"Choose colour",x+104,y,110,function()
            PickColour(ns.GetSettings()[colourKey][band],function(r,g,b)
                setColour(band,r,g,b)
                Refresh(false)
            end)
        end)
        local swatch=button:CreateTexture(nil,"ARTWORK")
        swatch:SetSize(18,18)
        swatch:SetPoint("LEFT",button,"RIGHT",6,0)
        swatches[i]=swatch
    end
    Button(panel,isFPS and "Reset FPS defaults" or "Reset latency defaults",x,378,175,function()
        reset()
        status:SetText("")
        Refresh(true)
    end)
    return function()
        Refresh(true)
        status:SetText("")
    end
end

local function ColoursPanel()
    local panel=Panel("ForeverLatency - Colours")
    Label(panel,"Home and World share the latency ranges.",16,51,"GameFontHighlightSmall")
    local fpsEnabled=Checkbox(panel,"FPSColour","Enable FPS colouring","fpsColourEnabled",268,45)
    local latency=Ranges(panel,16,false)
    local fps=Ranges(panel,268,true)
    OnShow(panel,{fpsEnabled,latency,fps})
    return panel
end

local function ProfilesPanel()
    local panel = Panel("ForeverLatency - Profiles")
    Label(panel, "Current character", 16, 54, "GameFontNormal")
    local current = Label(panel, "", 16, 78)
    Label(panel, "Copy settings from another character", 16, 119, "GameFontNormal")
    Label(panel, "Includes appearance, colours, visibility and panel position.", 16, 142, "GameFontHighlightSmall")

    local dropdown = CreateFrame("DropdownButton", nil, panel, "WowStyle1DropdownTemplate")
    dropdown:SetPoint("TOPLEFT", panel, "TOPLEFT", 16, -165)
    dropdown:SetWidth(330)
    local status = Label(panel, "", 16, 234, "GameFontHighlightSmall")
    local selected, pending, copyButton, cancelButton

    local function ResetConfirmation()
        pending = false
        copyButton:SetText("Copy profile")
        copyButton:SetEnabled(selected ~= nil)
        cancelButton:SetEnabled(false)
    end

    local function Refresh()
        current:SetText(ns.GetProfileKey() or "")
        local names = ns.ListProfiles()
        local found = false
        for _, name in ipairs(names) do if name == selected then found = true; break end end
        if not found then selected = names[1] end
        dropdown:SetEnabled(selected ~= nil)
        dropdown:OverrideText(selected or "No other character profiles")
        ResetConfirmation()
        if selected then
            status:SetText("")
        else
            status:SetText("Log in on another character to create a profile to copy.")
        end
    end

    copyButton = Button(panel, "Copy profile", 16, 198, 140, function()
        if not selected then return end
        if not pending then
            pending = true
            copyButton:SetText("Confirm copy")
            cancelButton:SetEnabled(true)
            status:SetTextColor(1, 0.8, 0.2)
            status:SetText("This will replace the current character's configuration.")
        else
            local copied = ns.CopyProfile(selected)
            ResetConfirmation()
            if copied then
                status:SetTextColor(0.3, 1, 0.3)
                status:SetText("Profile copied. Changes apply immediately.")
            else
                status:SetTextColor(1, 0.25, 0.25)
                status:SetText("The selected profile is unavailable.")
            end
        end
    end)
    cancelButton = Button(panel, "Cancel", 164, 198, 100, function()
        ResetConfirmation()
        status:SetText("")
    end)

    dropdown:SetupMenu(function(_, root)
        local names = ns.ListProfiles()
        if #names > 12 and root.SetScrollMode then root:SetScrollMode(300) end
        for _, name in ipairs(names) do
            local key = name
            root:CreateRadio(key, function() return selected == key end, function()
                selected = key
                dropdown:OverrideText(key)
                ResetConfirmation()
                status:SetText("")
            end)
        end
    end)
    OnShow(panel, {Refresh})
    return panel
end

function ns.RegisterOptions()
    local position=PositioningPanel()
    category=Settings.RegisterCanvasLayoutCategory(position,"ForeverLatency")
    Settings.RegisterAddOnCategory(category)
    Settings.RegisterCanvasLayoutSubcategory(category,AppearancePanel(),"Appearance")
    Settings.RegisterCanvasLayoutSubcategory(category,DisplayPanel(),"Display")
    Settings.RegisterCanvasLayoutSubcategory(category,ColoursPanel(),"Colours")
    Settings.RegisterCanvasLayoutSubcategory(category,ProfilesPanel(),"Profiles")
end

function ns.OpenOptions()
    if category then Settings.OpenToCategory(category:GetID()) end
end
