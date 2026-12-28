--[[
  Purpose: AceDB schema for the Account Profile and account settings.
  Deps: AceDB-3.0, ShadowUI addon table
  Public: ShadowUI:SetupDB(), ShadowUI:GetDB(), ShadowUI:GetSettings(),
          ShadowUI:GetCharDB()
]]

local Addon = LibStub("AceAddon-3.0"):GetAddon("ShadowUI")

local SETTING_KEYS = {
  "useShadowUIMenu",
  "useOneBag",
  "disableActionBarScroll",
  "staticClassBars",
  "showBars9to12",
  "useShadowUIMinimap",
  "darkness",
  "chatDarkness",
  "chatGradient",
  "chatEditAlpha",
  "chatEditEdge",
  "chatFont",
  "chatFontSize",
  "chatFontFlags",
  "microFadeIdle",
  "fadeIdle",
  "fadeDelay",
  "fadeElements",
  "fades",
  "minimapIcons",
  "useReminders",
  "remindPoint",
  "remindRelativePoint",
  "remindX",
  "remindY",
  "remindScale",
  "blessingsPoint",
  "blessingsRelativePoint",
  "blessingsX",
  "blessingsY",
  "blessingsScale",
}

local ACCOUNT_DEFAULTS = {
  global = {
    useShadowUIMenu = true,
    useOneBag = true,
    disableActionBarScroll = false,
    staticClassBars = true,
    showBars9to12 = true,
    useShadowUIMinimap = true,
    darkness = 1,
    chatDarkness = 1,
    chatGradient = 1,
    chatEditAlpha = 0.7,
    chatEditEdge = 0.55,
    chatFont = "blizzard",
    chatFontSize = 16,
    chatFontFlags = "blizzard",
    microFadeIdle = 1,
    fadeIdle = 0,
    fadeDelay = 0,
    fadeElements = {},
    fades = {
      details = true,
    },
    minimapIcons = {},
    useReminders = true,
    remindPoint = "TOP",
    remindRelativePoint = "TOP",
    remindX = 0,
    remindY = -80,
    remindScale = 1,
    blessingsPoint = "TOP",
    blessingsRelativePoint = "TOP",
    blessingsX = 240,
    blessingsY = -80,
    blessingsScale = 1,
  },
  profile = {
    layout = {},
    keybinds = {},
    actions = {},
    base = {
      layout = {},
      keybinds = {},
    },
    classes = {},
  },
}

-- Character SavedVariables stay so a one-time copy can read them.
-- New keys are not written here.
local CHAR_DEFAULTS = {
  profile = {},
}

local LEGACY_BAR_RELATIVES = {
  MainActionBar = true,
  MainMenuBar = true,
  MainMenuBarArtFrame = true,
  MultiBarBottomLeft = true,
  MultiBarBottomRight = true,
  MultiBarLeft = true,
  MultiBarRight = true,
  MultiBar5 = true,
  MultiBar6 = true,
  MultiBar7 = true,
  MultiBar8 = true,
  MultiBar9 = true,
  MultiBar10 = true,
}
local ANCHOR_FIELDS = { "point", "relativeTo", "relativePoint", "x", "y" }

local function clearLegacyBarAnchors(layout)
  if type(layout) ~= "table" then
    return
  end
  for barId, cfg in pairs(layout) do
    if type(barId) == "string" and barId:match("^bar%d+$")
      and type(cfg) == "table" and LEGACY_BAR_RELATIVES[cfg.relativeTo] then
      for _, field in ipairs(ANCHOR_FIELDS) do
        cfg[field] = nil
      end
    end
  end
end

local function clearLayerAnchors(layer)
  if type(layer) ~= "table" then
    return
  end
  clearLegacyBarAnchors(layer.layout)
  for _, variant in pairs(layer.variants or {}) do
    clearLegacyBarAnchors(variant and variant.layout)
  end
end

local function hasContent(section)
  return type(section) == "table" and next(section) ~= nil
end

local function copySection(self, src)
  if not self.DeepCopy then
    return src or {}
  end
  return self:DeepCopy(src or {})
end

function Addon:MigrateLegacyLayers()
  if self.EnsureProfile then
    self:EnsureProfile()
  end
  local account = self:GetDB()
  local dest = self.GetProfile and self:GetProfile() or account
  dest.layout = dest.layout or {}
  dest.keybinds = dest.keybinds or {}
  dest.actions = dest.actions or {}
  if not hasContent(dest.layout) and not hasContent(dest.keybinds) and not hasContent(dest.actions) then
    local base = account.base
    if type(base) == "table" then
      dest.layout = copySection(self, base.layout)
      dest.keybinds = copySection(self, base.keybinds)
      dest.actions = copySection(self, base.actions)
    end
  end
end

local function clearAccountAnchors(account)
  if type(account) ~= "table" then
    return
  end
  clearLayerAnchors(account.base)
  for _, class in pairs(account.classes or {}) do
    clearLayerAnchors(class)
  end
  for _, profile in pairs(account.profiles or {}) do
    clearLegacyBarAnchors(profile and profile.layout)
  end
  clearLegacyBarAnchors(account.layout)
end

local function copySetting(self, value)
  if type(value) ~= "table" then
    return value
  end
  if self.DeepCopy then
    return self:DeepCopy(value)
  end
  local out = {}
  for key, child in pairs(value) do
    out[key] = copySetting(self, child)
  end
  return out
end

-- Read the character file before AceDB fills defaults into it.
local function snapshotCharSettings(self)
  local saved = _G.ShadowUICharDB
  if type(saved) ~= "table" or type(saved.profiles) ~= "table" then
    return nil
  end
  local profileName
  if type(saved.profileKeys) == "table" then
    local _, picked = next(saved.profileKeys)
    if type(picked) == "string" then
      profileName = picked
    end
  end
  local profile = profileName and saved.profiles[profileName] or nil
  if type(profile) ~= "table" then
    profile = saved.profiles.Default
  end
  if type(profile) ~= "table" then
    return nil
  end
  local snap = {}
  local any = false
  for _, key in ipairs(SETTING_KEYS) do
    if profile[key] ~= nil then
      snap[key] = copySetting(self, profile[key])
      any = true
    end
  end
  if not any then
    return nil
  end
  return snap
end

function Addon:MigrateCharSettings()
  local settings = self:GetSettings()
  if type(settings) ~= "table" or settings.settingsMigrated then
    return
  end
  local snap = self._charSettingsSnap
  if type(snap) ~= "table" then
    return
  end
  for _, key in ipairs(SETTING_KEYS) do
    if snap[key] ~= nil then
      settings[key] = snap[key]
    end
  end
  settings.settingsMigrated = true
end

function Addon:SetupDB()
  -- Snapshot first. AceDB:New writes defaults into the character table.
  self._charSettingsSnap = snapshotCharSettings(self)
  self.db = LibStub("AceDB-3.0"):New("ShadowUIDB", ACCOUNT_DEFAULTS, true)
  if type(self.db.global) ~= "table" then
    self.db.global = {}
  end
  self.chardb = LibStub("AceDB-3.0"):New("ShadowUICharDB", CHAR_DEFAULTS, true)
  -- Blizzard-host Layout was reversed by ADR 0006. Keep non-anchor settings,
  -- but let the next valid park place each ShadowUI Bar.
  clearAccountAnchors(self.db.profile)
  clearLegacyBarAnchors(self.chardb.profile.layout)
  self:MigrateLegacyLayers()
  self:MigrateCharSettings()
  -- Hard lock is gone. Drop a saved flag so it cannot block Shift-drag.
  self.db.global.hardLockActionSlots = nil
end

function Addon:GetDB()
  return self.db.profile
end

function Addon:GetSettings()
  return self.db and self.db.global
end

function Addon:GetCharDB()
  return self.chardb.profile
end
