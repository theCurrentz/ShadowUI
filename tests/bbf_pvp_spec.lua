-- Hide Prestige & PvP Icon stays off. Writes cannot turn it on.
-- Run: lua tests/bbf_pvp_spec.lua
local root = (arg and arg[0] or ""):match("^(.*)tests[/\\]") or ""
local Addon = {}
_G.LibStub = function()
  return { GetAddon = function() return Addon end }
end

local seen
_G.PlayerFrame = {}
_G.BBF = {
  HideFrames = function()
    seen = _G.BetterBlizzFramesDB.hidePrestigeBadge
  end,
}
_G.BetterBlizzFramesDB = { hidePrestigeBadge = true, hidePvpTimerText = true }

assert(loadfile(root .. "skin/bbf.lua"))()
Addon:KeepBlizzardPvpIcons()

assert(seen == false, "HideFrames must see the option off")
assert(_G.BetterBlizzFramesDB.hidePrestigeBadge == false, "read stays off")
_G.BetterBlizzFramesDB.hidePrestigeBadge = true
assert(_G.BetterBlizzFramesDB.hidePrestigeBadge == false, "write stays off")
assert(rawget(_G.BetterBlizzFramesDB, "hidePrestigeBadge") == nil, "saved key stays absent")
assert(_G.BetterBlizzFramesDB.hidePvpTimerText == true, "other settings stay")

local checked = true
local box = {
  dbKey = "hidePrestigeBadge",
  SetChecked = function(_, value) checked = value end,
  Disable = function() end,
  GetChildren = function() return {} end,
}
_G.BetterBlizzFrames = {
  guiLoaded = true,
  GetChildren = function() return box end,
}
Addon:KeepBlizzardPvpIcons()
box:SetChecked(true)
assert(checked == false, "checkbox cannot stay checked")

print("bbf_pvp_spec OK")
