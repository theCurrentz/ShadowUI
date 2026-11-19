-- Edit Mode party and raid refresh must stay the Blizzard function.
-- CompactUnitFrame_UpdateHealthColor compares GetStatusBarColor.
-- That color is a secret number. A ShadowUI wrapper taints the compare.
-- securecallfunction does not clear that taint.
-- Run: lua tests/compact_reset_spec.lua
local root = (arg and arg[0] or ""):match("^(.*)tests[/\\]") or ""
local Addon = {}
_G.LibStub = function()
  return { GetAddon = function() return Addon end }
end
local hooked = {}
_G.hooksecurefunc = function(object, method)
  if type(object) == "table" and type(method) == "string" then
    hooked[method] = true
  elseif type(object) == "string" then
    hooked[object] = true
  end
end

local calls = 0
_G.securecallfunction = function(fn, self, ...)
  calls = calls + 1
  return fn(self, ...)
end

local partyReset = function(self)
  self.hit = true
end
local partyRefresh = function(self)
  self.refreshed = true
end
local raidReset = function() end
local raidRefresh = function() end
_G.EditModeAccountSettingsMixin = {
  ResetPartyFrames = partyReset,
  ResetRaidFrames = raidReset,
  RefreshPartyFrames = partyRefresh,
  RefreshRaidFrames = raidRefresh,
}
_G.EditModeManagerFrame = {
  EnterEditMode = function() end,
  ExitEditMode = function() end,
  SaveLayouts = function() end,
  AccountSettings = {
    ResetPartyFrames = partyReset,
    RefreshPartyFrames = partyRefresh,
  },
}
Addon.events = {}
function Addon:RegisterEvent(event)
  self.events[event] = true
end

assert(loadfile(root .. "skin/frames.lua"))()

local mixin = _G.EditModeAccountSettingsMixin
assert(mixin.ResetPartyFrames == partyReset, "party reset stays the Blizzard function")
assert(mixin.RefreshPartyFrames == partyRefresh, "party refresh stays the Blizzard function")

local settings = {}
mixin.ResetPartyFrames(settings)
mixin.RefreshPartyFrames(settings)
assert(settings.hit, "party reset still runs")
assert(settings.refreshed, "party refresh still runs")
assert(calls == 0, "party refresh does not enter securecallfunction")

local account = _G.EditModeManagerFrame.AccountSettings
assert(account.ResetPartyFrames == partyReset, "copied party reset stays the Blizzard function")
assert(account.RefreshPartyFrames == partyRefresh, "copied party refresh stays the Blizzard function")
account:ResetPartyFrames()
account:RefreshPartyFrames()
assert(account.hit, "copied party reset still runs")
assert(account.refreshed, "copied party refresh still runs")
assert(calls == 0, "copied refresh does not enter securecallfunction")

assert(mixin.ResetRaidFrames == raidReset, "raid reset stays the Blizzard function")
assert(mixin.RefreshRaidFrames == raidRefresh, "raid refresh stays the Blizzard function")
mixin.ResetRaidFrames({})
mixin.RefreshRaidFrames({})
assert(calls == 0, "raid refresh does not enter securecallfunction")

Addon:WatchBlizzardUnitEdit()
assert(hooked.EnterEditMode, "enter Edit Mode reskins after the refresh returns")
assert(hooked.ExitEditMode, "exit Edit Mode reskins after the refresh returns")
assert(hooked.SaveLayouts, "save layout reskins after the refresh returns")
assert(not Addon.events.EDIT_MODE_LAYOUTS_UPDATED,
  "do not handle synchronous EDIT_MODE_LAYOUTS_UPDATED")

print("compact_reset_spec OK")
