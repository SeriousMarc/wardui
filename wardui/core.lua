-- core.lua
-- WardUI engine: scans your current target for tracked critical buffs,
-- plays a sound on new application, and shows a row of icons on the
-- target's nameplate (falls back to TargetFrame when nameplate is off-screen).

local ADDON_NAME = ...
WardUI = WardUI or {}
local A = WardUI

local MAX_ICONS = 5
local ICON_GAP  = 3

A.groupColor = {
    reflect = { 1.0, 0.2, 0.2 },   -- red
    immune  = { 1.0, 0.55, 0.0 },  -- orange
    reduce  = { 0.7, 0.3, 1.0 },   -- purple
    purge   = { 0.3, 0.75, 1.0 },  -- blue
}
A.groupPriority = { reflect = 1, immune = 2, reduce = 3, purge = 4 }
A.groupOrder    = { "reflect", "immune", "reduce", "purge" }

----------------------------------------------------------------------
-- Saved settings
----------------------------------------------------------------------
local function ApplyDefaults()
    local db = WardUIDB
    if db.iconSize == nil then db.iconSize = 32 end
    if db.sounds   == nil then db.sounds = {} end
    if db.sounds.reflect == nil then db.sounds.reflect = "Sound\\interface\\AlarmClockWarning3.wav" end
    if db.sounds.immune  == nil then db.sounds.immune  = "Sound\\interface\\RaidWarning.wav" end
    if db.sounds.reduce  == nil then db.sounds.reduce  = "Sound\\Doodad\\BellTollHorde.wav" end
    if db.sounds.purge   == nil then db.sounds.purge   = "" end -- silent by default

    if db.spells == nil then
        db.spells = {}
        for _, e in ipairs(A.catalog) do
            db.spells[e.name] = { enabled = true, group = e.group }
        end
    else
        for _, e in ipairs(A.catalog) do
            if db.spells[e.name] == nil then
                db.spells[e.name] = { enabled = true, group = e.group }
            end
        end
    end
    A.db = db
end

function A:RebuildLookup()
    self.lookup = {}
    for name, st in pairs(self.db.spells) do
        if st.enabled then
            self.lookup[name] = st.group
        end
    end
end

----------------------------------------------------------------------
-- Nameplate finder
-- In WotLK 3.3.5a nameplates are unnamed WorldFrame children.
-- We identify the target's by matching the FontString region text.
----------------------------------------------------------------------
local function FindTargetNameplate()
    if not UnitExists("target") then return nil end
    local targetName = UnitName("target")
    if not targetName then return nil end

    for _, frame in pairs({WorldFrame:GetChildren()}) do
        if frame:IsShown() then
            for _, region in pairs({frame:GetRegions()}) do
                if type(region.GetText) == "function" then
                    if region:GetText() == targetName then
                        return frame
                    end
                end
            end
        end
    end
    return nil
end

----------------------------------------------------------------------
-- Icon row
----------------------------------------------------------------------
function A:CreateIconRow()
    if self.iconRow then return end
    local sz = self.db.iconSize

    local row = CreateFrame("Frame", "WardUIIconRow", UIParent)
    row:SetWidth(MAX_ICONS * (sz + ICON_GAP))
    row:SetHeight(sz)
    row:SetFrameStrata("HIGH")
    row:Hide()

    row.icons = {}
    for i = 1, MAX_ICONS do
        local ic = CreateFrame("Frame", nil, row)
        ic:SetWidth(sz)
        ic:SetHeight(sz)
        ic:SetPoint("LEFT", row, "LEFT", (i - 1) * (sz + ICON_GAP), 0)
        ic:SetBackdrop({
            edgeFile = "Interface\\Tooltips\\UI-Tooltip-Border",
            edgeSize = 8,
        })

        ic.tex = ic:CreateTexture(nil, "BACKGROUND")
        ic.tex:SetPoint("TOPLEFT",     ic, "TOPLEFT",     2, -2)
        ic.tex:SetPoint("BOTTOMRIGHT", ic, "BOTTOMRIGHT", -2, 2)
        ic.tex:SetTexCoord(0.07, 0.93, 0.07, 0.93)

        ic.cd = CreateFrame("Cooldown", nil, ic, "CooldownFrameTemplate")
        ic.cd:SetPoint("TOPLEFT",     ic, "TOPLEFT",     2, -2)
        ic.cd:SetPoint("BOTTOMRIGHT", ic, "BOTTOMRIGHT", -2, 2)

        ic:Hide()
        row.icons[i] = ic
    end

    self.iconRow = row
end

function A:ApplyIconSize()
    if not self.iconRow then return end
    local sz = self.db.iconSize
    for i, ic in ipairs(self.iconRow.icons) do
        ic:SetWidth(sz)
        ic:SetHeight(sz)
        ic:ClearAllPoints()
        ic:SetPoint("LEFT", self.iconRow, "LEFT", (i - 1) * (sz + ICON_GAP), 0)
    end
    self.iconRow:SetHeight(sz)
end

function A:HideIcons()
    if not self.iconRow then return end
    self.iconRow:Hide()
    for _, ic in ipairs(self.iconRow.icons) do ic:Hide() end
    wipe(self.active)
end

function A:RenderIcons(found)
    if not self.iconRow then return end
    local sz = self.db.iconSize
    local shown = 0

    for i, ic in ipairs(self.iconRow.icons) do
        local data = found[i]
        if data then
            ic.tex:SetTexture(data.icon)
            local c = A.groupColor[data.group] or { 1, 1, 1 }
            ic:SetBackdropBorderColor(c[1], c[2], c[3], 1)
            if data.duration > 0 and data.expiration > 0 then
                ic.cd:Show()
                ic.cd:SetCooldown(data.expiration - data.duration, data.duration)
            else
                ic.cd:Hide()
            end
            ic:Show()
            shown = shown + 1
        else
            ic:Hide()
        end
    end

    if shown > 0 then
        -- Resize row to exactly fit shown icons so SetPoint("BOTTOM") centers them
        self.iconRow:SetWidth(shown * (sz + ICON_GAP) - ICON_GAP)
        self.iconRow:Show()
    else
        self.iconRow:Hide()
    end
end

----------------------------------------------------------------------
-- Scanning
----------------------------------------------------------------------
A.active = {}

function A:Scan()
    if not self.iconRow then return end
    if self.testMode then return end

    if not UnitExists("target") or UnitIsFriend("player", "target") then
        self:HideIcons()
        return
    end

    local found    = {}
    local newActive = {}

    for i = 1, 40 do
        local name, _, icon, count, _, duration, expiration =
            UnitAura("target", i, "HELPFUL")
        if not name then break end

        local group = self.lookup[name]
        if group then
            local exp = expiration or 0
            -- New application or refreshed: alert
            if self.active[name] == nil or self.active[name] ~= exp then
                self:Alert(group)
            end
            newActive[name] = exp
            found[#found + 1] = {
                name = name, icon = icon, count = count,
                duration = duration or 0, expiration = exp,
                group = group,
            }
        end
    end

    self.active = newActive

    if #found == 0 then
        self:HideIcons()
        return
    end

    -- Sort: reflect first, immune second, reduce third, purge last
    table.sort(found, function(a, b)
        return (A.groupPriority[a.group] or 99) < (A.groupPriority[b.group] or 99)
    end)

    -- Position icon row above the target's nameplate; fall back to TargetFrame
    local np = FindTargetNameplate()
    self.iconRow:ClearAllPoints()
    if np then
        self.iconRow:SetPoint("BOTTOM", np, "TOP", 0, 6)
    else
        self.iconRow:SetPoint("TOP", TargetFrame, "BOTTOM", 0, -4)
    end

    self:RenderIcons(found)
end

A.lastAlert = {}
function A:Alert(group)
    local now = GetTime()
    if self.lastAlert[group] and (now - self.lastAlert[group]) < 0.4 then return end
    self.lastAlert[group] = now
    local file = self.db.sounds[group]
    if file and file ~= "" then PlaySoundFile(file) end
end

----------------------------------------------------------------------
-- Test mode
----------------------------------------------------------------------
local testFrame = CreateFrame("Frame")
function A:RunTest()
    if not self.iconRow then return end
    self.testMode = true

    local fakeData = {
        { icon = "Interface\\Icons\\Spell_Nature_Polymorph", group = "reflect", duration = 0, expiration = 0 },
        { icon = "Interface\\Icons\\Spell_Holy_DivineShield", group = "immune",  duration = 0, expiration = 0 },
        { icon = "Interface\\Icons\\Spell_Frost_FrostNova",   group = "purge",   duration = 0, expiration = 0 },
    }

    self.iconRow:ClearAllPoints()
    self.iconRow:SetPoint("CENTER", UIParent, "CENTER", 0, 100)
    self:RenderIcons(fakeData)

    local t = 0
    testFrame:SetScript("OnUpdate", function(self, e)
        t = t + e
        if t >= 4 then
            self:SetScript("OnUpdate", nil)
            A.testMode = false
            A:HideIcons()
            DEFAULT_CHAT_FRAME:AddMessage("|cffff9900[WardUI]|r test complete.")
        end
    end)
    DEFAULT_CHAT_FRAME:AddMessage("|cffff9900[WardUI]|r TEST: red/orange/blue icons for 4s.")
end

----------------------------------------------------------------------
-- Events
----------------------------------------------------------------------
local ev = CreateFrame("Frame")
ev:RegisterEvent("ADDON_LOADED")
ev:RegisterEvent("PLAYER_LOGIN")
ev:RegisterEvent("PLAYER_TARGET_CHANGED")
ev:RegisterEvent("UNIT_AURA")
ev:RegisterEvent("PLAYER_ENTERING_WORLD")

ev:SetScript("OnEvent", function(self, event, arg1)
    if event == "ADDON_LOADED" then
        if arg1 == ADDON_NAME then
            WardUIDB = WardUIDB or {}
            ApplyDefaults()
            A:RebuildLookup()
        end
    elseif event == "PLAYER_LOGIN" then
        A:CreateIconRow()
        A:ApplyIconSize()
        DEFAULT_CHAT_FRAME:AddMessage("|cffff9900[WardUI]|r loaded. Type |cffffff00/wui|r for options.")
    elseif event == "UNIT_AURA" then
        if arg1 == "target" then A:Scan() end
    elseif event == "PLAYER_TARGET_CHANGED" then
        wipe(A.active)
        A:Scan()
    else
        A:Scan()
    end
end)

-- Periodic safety net + live nameplate repositioning (cheap: single unit, 40 slots)
local elapsed = 0
ev:SetScript("OnUpdate", function(self, e)
    elapsed = elapsed + e
    if elapsed >= 0.2 then
        elapsed = 0
        if A.db then A:Scan() end
    end
end)

----------------------------------------------------------------------
-- Slash commands
----------------------------------------------------------------------
SLASH_WARDUI1 = "/wui"
SLASH_WARDUI2 = "/wardui"
SlashCmdList["WARDUI"] = function(msg)
    msg = (msg or ""):lower():gsub("^%s+", ""):gsub("%s+$", "")
    if msg == "test" then
        A:RunTest()
    else
        A:OpenOptions()
    end
end