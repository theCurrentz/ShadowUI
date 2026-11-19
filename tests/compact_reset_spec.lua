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
_G.hooksecurefunc = function() end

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
  AccountSettings = {
    ResetPartyFrames = partyReset,
    RefreshPartyFrames = partyRefresh,
  },
}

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

print("compact_reset_spec OK")
