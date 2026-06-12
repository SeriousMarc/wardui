-- options.lua
-- Settings window (/ward): icon size, sounds per group, spell toggle list.

local A = WardUI

local NUM_ROWS = 10
local ROW_H    = 20

local GROUP_LABEL = { reflect = "Reflect", immune = "Immune", reduce = "Reduce", purge = "Purge" }

local function NextGroup(g)
    local order = WardUI.groupOrder
    for i, v in ipairs(order) do
        if v == g then return order[(i % #order) + 1] end
    end
    return order[1]
end

local function SoundName(file)
    if not file or file == "" then return "None" end
    for _, s in ipairs(A.sounds) do
        if s.file == file then return s.name end
    end
    return "Custom"
end

local function BuildDisplayList()
    if A.displayList then return end
    local byClass = {}
    for _, e in ipairs(A.catalog) do
        byClass[e.class] = byClass[e.class] or {}
        table.insert(byClass[e.class], e.name)
    end
    local classes = {}
    for cls in pairs(byClass) do classes[#classes + 1] = cls end
    table.sort(classes)
    A.displayList = {}
    for _, cls in ipairs(classes) do
        local names = byClass[cls]
        table.sort(names)
        A.displayList[#A.displayList + 1] = { header = true, text = cls }
        for _, n in ipairs(names) do
            A.displayList[#A.displayList + 1] = { name = n }
        end
    end
end

----------------------------------------------------------------------
-- Spell list
----------------------------------------------------------------------
function A:UpdateSpellList()
    if not self.spellScroll then return end
    local list   = self.displayList
    local offset = FauxScrollFrame_GetOffset(self.spellScroll)
    FauxScrollFrame_Update(self.spellScroll, #list, NUM_ROWS, ROW_H)

    for i = 1, NUM_ROWS do
        local row  = self.spellRows[i]
        local item = list[offset + i]
        if not item then
            row:Hide()
        elseif item.header then
            row.spellName = nil
            row.check:Hide()
            row.groupBtn:Hide()
            row.label:SetFontObject(GameFontNormal)
            row.label:SetText("|cffffd100" .. item.text .. "|r")
            row:Show()
        else
            local name = item.name
            local st   = self.db.spells[name]
            row.spellName = name
            row.check:Show()
            row.groupBtn:Show()
            row.label:SetFontObject(GameFontHighlightSmall)
            row.label:SetText("   " .. name)
            row.check:SetChecked(st.enabled)
            row.groupBtn:SetText(GROUP_LABEL[st.group] or st.group)
            local c = A.groupColor[st.group]
            row.groupBtn:GetFontString():SetTextColor(c[1], c[2], c[3])
            row:Show()
        end
    end
end

local function CreateSpellList(parent)
    local sf = CreateFrame("ScrollFrame", "WardUISpellScroll", parent, "FauxScrollFrameTemplate")
    sf:SetWidth(460)
    sf:SetHeight(NUM_ROWS * ROW_H)
    sf:SetPoint("TOPLEFT", parent, "TOPLEFT", 20, -253)
    sf:SetScript("OnVerticalScroll", function(self, offset)
        FauxScrollFrame_OnVerticalScroll(self, offset, ROW_H, function() A:UpdateSpellList() end)
    end)
    A.spellScroll = sf
    A.spellRows   = {}

    for i = 1, NUM_ROWS do
        local row = CreateFrame("Frame", nil, parent)
        row:SetWidth(460)
        row:SetHeight(ROW_H)
        if i == 1 then
            row:SetPoint("TOPLEFT", sf, "TOPLEFT", 0, 0)
        else
            row:SetPoint("TOPLEFT", A.spellRows[i - 1], "BOTTOMLEFT", 0, 0)
        end

        row.check = CreateFrame("CheckButton", nil, row, "UICheckButtonTemplate")
        row.check:SetWidth(20)
        row.check:SetHeight(20)
        row.check:SetPoint("LEFT", row, "LEFT", 0, 0)
        row.check:SetScript("OnClick", function(self)
            if not row.spellName then return end
            A.db.spells[row.spellName].enabled = self:GetChecked() and true or false
            A:RebuildLookup()
        end)

        row.label = row:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
        row.label:SetPoint("LEFT", row.check, "RIGHT", 4, 0)
        row.label:SetWidth(240)
        row.label:SetJustifyH("LEFT")

        row.groupBtn = CreateFrame("Button", nil, row, "UIPanelButtonTemplate")
        row.groupBtn:SetWidth(80)
        row.groupBtn:SetHeight(18)
        row.groupBtn:SetPoint("RIGHT", row, "RIGHT", -22, 0)
        row.groupBtn:SetScript("OnClick", function()
            if not row.spellName then return end
            local st = A.db.spells[row.spellName]
            st.group = NextGroup(st.group)
            A:RebuildLookup()
            A:UpdateSpellList()
        end)

        A.spellRows[i] = row
    end
end

----------------------------------------------------------------------
-- Sound dropdown
----------------------------------------------------------------------
local function CreateSoundDropdown(parent, group, label, x, y)
    local fs = parent:CreateFontString(nil, "OVERLAY", "GameFontNormalSmall")
    fs:SetPoint("TOPLEFT", parent, "TOPLEFT", x, y)
    fs:SetText(label)

    local dd = CreateFrame("Frame", "WardUISound" .. group, parent, "UIDropDownMenuTemplate")
    dd:SetPoint("TOPLEFT", parent, "TOPLEFT", x - 16, y - 16)
    UIDropDownMenu_SetWidth(dd, 120)
    UIDropDownMenu_Initialize(dd, function(_, level)
        local none = UIDropDownMenu_CreateInfo()
        none.text = "None"
        none.func = function()
            A.db.sounds[group] = ""
            UIDropDownMenu_SetText(dd, "None")
        end
        UIDropDownMenu_AddButton(none, level)

        for _, s in ipairs(A.sounds) do
            local info = UIDropDownMenu_CreateInfo()
            info.text = s.name
            info.func = function()
                A.db.sounds[group] = s.file
                UIDropDownMenu_SetText(dd, s.name)
                PlaySoundFile(s.file)
            end
            UIDropDownMenu_AddButton(info, level)
        end
    end)
    UIDropDownMenu_SetText(dd, SoundName(A.db.sounds[group]))

    local test = CreateFrame("Button", nil, parent, "UIPanelButtonTemplate")
    test:SetWidth(50)
    test:SetHeight(20)
    test:SetPoint("LEFT", dd, "RIGHT", -10, 3)
    test:SetText("Test")
    test:SetScript("OnClick", function()
        local f = A.db.sounds[group]
        if f and f ~= "" then PlaySoundFile(f) end
    end)

    return dd
end

----------------------------------------------------------------------
-- RefreshOptions
----------------------------------------------------------------------
function A:RefreshOptions()
    if not self.optionsFrame then return end
    self.sizeSlider:SetValue(self.db.iconSize)
    UIDropDownMenu_SetText(self.reflectDD, SoundName(self.db.sounds.reflect))
    UIDropDownMenu_SetText(self.immuneDD,  SoundName(self.db.sounds.immune))
    UIDropDownMenu_SetText(self.reduceDD,  SoundName(self.db.sounds.reduce))
    UIDropDownMenu_SetText(self.purgeDD,   SoundName(self.db.sounds.purge))
    self:UpdateSpellList()
end

----------------------------------------------------------------------
-- Build the options frame (lazily on first /ward)
----------------------------------------------------------------------
local function BuildOptions()
    BuildDisplayList()

    local f = CreateFrame("Frame", "WardUIOptions", UIParent)
    f:SetWidth(520)
    f:SetHeight(490)
    f:SetPoint("CENTER", UIParent, "CENTER", 0, 0)
    f:SetBackdrop({
        bgFile   = "Interface\\DialogFrame\\UI-DialogBox-Background",
        edgeFile = "Interface\\DialogFrame\\UI-DialogBox-Border",
        tile = true, tileSize = 32, edgeSize = 32,
        insets = { left = 11, right = 12, top = 12, bottom = 11 },
    })
    f:SetMovable(true)
    f:EnableMouse(true)
    f:RegisterForDrag("LeftButton")
    f:SetScript("OnDragStart", f.StartMoving)
    f:SetScript("OnDragStop",  f.StopMovingOrSizing)
    f:SetFrameStrata("DIALOG")
    tinsert(UISpecialFrames, "WardUIOptions")

    -- Title
    local title = f:CreateFontString(nil, "OVERLAY", "GameFontNormalLarge")
    title:SetPoint("TOP", f, "TOP", 0, -16)
    title:SetText("WardUI  -  Enemy Buff Tracker")

    local closeBtn = CreateFrame("Button", nil, f, "UIPanelCloseButton")
    closeBtn:SetPoint("TOPRIGHT", f, "TOPRIGHT", -6, -6)

    -- Color legend (y = -44)
    local legend = f:CreateFontString(nil, "OVERLAY", "GameFontNormalSmall")
    legend:SetPoint("TOPLEFT", f, "TOPLEFT", 20, -44)
    legend:SetText(
        "|cffff3333Reflect|r  (stop casting)    " ..
        "|cffff8c00Immune|r  (save CDs)    " ..
        "|cffb34dffReduce|r  (wait out)    " ..
        "|cff4dbfffPurge|r  (dispel priority)"
    )

    -- Icon size slider (y = -70)
    local slider = CreateFrame("Slider", "WardUISizeSlider", f, "OptionsSliderTemplate")
    slider:SetWidth(200)
    slider:SetPoint("TOPLEFT", f, "TOPLEFT", 30, -70)
    slider:SetMinMaxValues(20, 60)
    slider:SetValueStep(2)
    slider:SetValue(A.db.iconSize)
    _G[slider:GetName() .. "Low"]:SetText("20")
    _G[slider:GetName() .. "High"]:SetText("60")
    _G[slider:GetName() .. "Text"]:SetText("Icon Size: " .. A.db.iconSize)
    slider:SetScript("OnValueChanged", function(self, val)
        val = math.floor(val + 0.5)
        A.db.iconSize = val
        A:ApplyIconSize()
        _G[self:GetName() .. "Text"]:SetText("Icon Size: " .. val)
    end)
    A.sizeSlider = slider

    -- Test button (right of slider)
    local testBtn = CreateFrame("Button", nil, f, "UIPanelButtonTemplate")
    testBtn:SetWidth(80)
    testBtn:SetHeight(22)
    testBtn:SetPoint("LEFT", slider, "RIGHT", 30, 3)
    testBtn:SetText("Test Icons")
    testBtn:SetScript("OnClick", function() A:RunTest() end)

    -- Sound dropdowns (y = -120 and -160)
    A.reflectDD = CreateSoundDropdown(f, "reflect", "|cffff3333Reflect|r sound:", 20,  -120)
    A.immuneDD  = CreateSoundDropdown(f, "immune",  "|cffff8c00Immune|r sound:",  270, -120)
    A.reduceDD  = CreateSoundDropdown(f, "reduce",  "|cffb34dffReduce|r sound:",  20,  -168)
    A.purgeDD   = CreateSoundDropdown(f, "purge",   "|cff4dbfffPurge|r sound:",   270, -168)

    -- Spell list header (y = -216 / -234)
    local listHdr = f:CreateFontString(nil, "OVERLAY", "GameFontNormal")
    listHdr:SetPoint("TOPLEFT", f, "TOPLEFT", 20, -216)
    listHdr:SetText("Tracked buffs  (checkbox = on/off,  button = group)")
    local hint = f:CreateFontString(nil, "OVERLAY", "GameFontDisableSmall")
    hint:SetPoint("TOPLEFT", f, "TOPLEFT", 20, -234)
    hint:SetText("Group button cycles: Reflect > Immune > Reduce > Purge")

    -- Spell scroll (y = -253, 10 rows x 20px = 200px, ends at -453)
    CreateSpellList(f)

    A.optionsFrame = f
    A:UpdateSpellList()
    A:RefreshOptions()
    f:Hide()
end

function A:OpenOptions()
    if not self.optionsFrame then BuildOptions() end
    if self.optionsFrame:IsShown() then
        self.optionsFrame:Hide()
    else
        self:RefreshOptions()
        self.optionsFrame:Show()
    end
end