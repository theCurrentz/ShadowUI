--[[
  Purpose: Keep the BetterBlizzFrames "Hide Prestige & PvP Icon" option off.
           That option is hidePrestigeBadge. It parents the player, target, and
           focus PvP icons onto a hidden frame. Writes to the key are dropped,
           and the checkbox cannot stay checked.
           Reskin action buttons after BBF DarkmodeFrames and ActionBarSlotArt.
           BBF darkModeActionBars tints NormalTexture. The gloss tint hook
           puts 0.37, 0.30, 0.30 back, and SetAtlas restores the gloss.
  Deps: optional BetterBlizzFrames (BBF.HideFrames, BBF.LoadGUI, BBF.DarkmodeFrames)
  Public: ShadowUI:KeepBlizzardPvpIcons(), ShadowUI:KeepActionBarChrome()
]]

local Addon = LibStub("AceAddon-3.0"):GetAddon("ShadowUI")

local KEY = "hidePrestigeBadge"
local needRestore = false
local hideWrapped = false
local loadWrapped = false
local darkModeWrapped = false
local slotArtWrapped = false

local lockMeta = {
  __index = function(_, key)
    if key == KEY then
      return false
    end
  end,
  __newindex = function(table, key, value)
    if key == KEY then
      return
    end
    rawset(table, key, value)
  end,
}

local function lockTable(db)
  if type(db) ~= "table" then
    return
  end
  if getmetatable(db) == lockMeta then
    rawset(db, KEY, nil)
    return
  end
  if getmetatable(db) ~= nil then
    rawset(db, KEY, false)
    return
  end
  rawset(db, KEY, nil)
  setmetatable(db, lockMeta)
end

local function noteHidden(db)
  if type(db) == "table" and rawget(db, KEY) then
    needRestore = true
  end
end

local function lockBox(box)
  if type(box) ~= "table" or box.shadowUIPvpLock or box.dbKey ~= KEY then
    return
  end
  box.shadowUIPvpLock = true
  local setChecked = box.SetChecked
  if type(setChecked) == "function" then
    function box:SetChecked()
      setChecked(self, false)
      if self.Disable then
        self:Disable()
      end
    end
    box:SetChecked(false)
  elseif box.Disable then
    box:Disable()
  end
end

local function lockBoxes(frame, seen)
  if type(frame) ~= "table" or seen[frame] or type(frame.GetChildren) ~= "function" then
    return
  end
  seen[frame] = true
  lockBox(frame)
  local children = { frame:GetChildren() }
  for i = 1, #children do
    lockBoxes(children[i], seen)
  end
end

local function wrapHide(BBF)
  if hideWrapped or type(BBF) ~= "table" or type(BBF.HideFrames) ~= "function" then
    return
  end
  hideWrapped = true
  local original = BBF.HideFrames
  function BBF.HideFrames(...)
    local db = _G.BetterBlizzFramesDB
    noteHidden(db)
    lockTable(db)
    return original(...)
  end
end

local function wrapLoad(BBF)
  if loadWrapped or type(BBF) ~= "table" or type(BBF.LoadGUI) ~= "function" then
    return
  end
  loadWrapped = true
  local original = BBF.LoadGUI
  function BBF.LoadGUI(...)
    local result = original(...)
    Addon:KeepBlizzardPvpIcons()
    return result
  end
end

local function reskinActionButtons()
  if Addon.SkinBlizzardActionBars then
    Addon:SkinBlizzardActionBars()
  end
end

local function wrapActionBarChrome(BBF)
  if type(BBF) ~= "table" or not hooksecurefunc then
    return
  end
  if not darkModeWrapped and type(BBF.DarkmodeFrames) == "function" then
    darkModeWrapped = true
    hooksecurefunc(BBF, "DarkmodeFrames", reskinActionButtons)
  end
  if not slotArtWrapped and type(BBF.ActionBarSlotArt) == "function" then
    slotArtWrapped = true
    hooksecurefunc(BBF, "ActionBarSlotArt", reskinActionButtons)
  end
end

function Addon:KeepActionBarChrome(event, name)
  if event == "ADDON_LOADED" and name ~= "BetterBlizzFrames" then
    return
  end
  local BBF = _G.BBF
  wrapActionBarChrome(BBF)
  reskinActionButtons()
end

function Addon:KeepBlizzardPvpIcons(event, name)
  if event == "ADDON_LOADED" and name ~= "BetterBlizzFrames" then
    return
  end
  local db = _G.BetterBlizzFramesDB
  noteHidden(db)
  lockTable(db)
  local BBF = _G.BBF
  wrapHide(BBF)
  wrapLoad(BBF)
  wrapActionBarChrome(BBF)
  local root = _G.BetterBlizzFrames
  if type(root) == "table" and root.guiLoaded then
    lockBoxes(root, {})
  end
  if not needRestore then
    return
  end
  if InCombatLockdown and InCombatLockdown() then
    return
  end
  if not _G.PlayerFrame or type(BBF) ~= "table" or type(BBF.HideFrames) ~= "function" then
    return
  end
  local ok, err = pcall(BBF.HideFrames)
  if ok then
    needRestore = false
    return
  end
  if Addon.Print then
    Addon:Print("PvP icon lock failed: " .. tostring(err))
  end
end

pcall(Addon.RegisterEvent, Addon, "ADDON_LOADED", "KeepBlizzardPvpIcons")
pcall(Addon.RegisterEvent, Addon, "PLAYER_LOGIN", "KeepBlizzardPvpIcons")
pcall(Addon.RegisterEvent, Addon, "ADDON_LOADED", "KeepActionBarChrome")
pcall(Addon.RegisterEvent, Addon, "PLAYER_LOGIN", "KeepActionBarChrome")
