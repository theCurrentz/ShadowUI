-- Edit Mode party and raid reset must run in a secure call.
-- CompactUnitFrame_UpdateHealthColor compares a secret health color.
-- That compare errors when the exit path is tainted by ShadowUI.
-- Run: lua tests/compact_reset_spec.lua
local root = (arg and arg[0] or ""):match("^(.*)tests[/\\]") or ""
local Addon = {}
_G.LibStub = function()
  return { GetAddon = function() return Addon end }
end
_G.hooksecurefunc = function() end

local calls = 0
local sawSecure = false
_G.securecallfunction = function(fn, self, ...)
  calls = calls + 1
  sawSecure = true
  local result = fn(self, ...)
  sawSecure = false
  return result
end

local ran = false
_G.EditModeAccountSettingsMixin = {
  ResetPartyFrames = function(self)
    ran = sawSecure
    self.hit = true
  end,
  ResetRaidFrames = function() end,
  RefreshPartyFrames = function() end,
  RefreshRaidFrames = function() end,
}

-- XML Mixin copies the method onto the frame before the guard runs.
local accountSecure = false
_G.EditModeManagerFrame = {
  AccountSettings = {
    ResetPartyFrames = function(self)
      accountSecure = sawSecure
      self.hit = true
    end,
  },
}

assert(loadfile(root .. "skin/frames.lua"))()

local mixin = _G.EditModeAccountSettingsMixin
local settings = {}
mixin.ResetPartyFrames(settings)
assert(settings.hit, "party reset still runs")
assert(ran, "party reset runs inside the secure call")
assert(calls == 1, "one secure call for one reset")

local account = _G.EditModeManagerFrame.AccountSettings
account:ResetPartyFrames()
assert(account.hit, "copied party reset still runs")
assert(accountSecure, "copied party reset runs inside the secure call")
assert(calls == 2, "copied method gets its own secure call")

Addon:GuardCompactFrameSecrets()
mixin.ResetPartyFrames(settings)
account:ResetPartyFrames()
assert(calls == 4, "a second guard does not wrap twice")

local direct = 0
_G.securecallfunction = function(fn, self, ...)
  direct = direct + 1
  return fn(self, ...)
end
_G.EditModeAccountSettingsMixin = {
  ResetRaidFrames = function(self)
    self.raid = true
  end,
}
_G.EditModeManagerFrame = {
  AccountSettings = {
    ResetRaidFrames = function(self)
      self.copied = true
    end,
  },
}
Addon:OnCompactFrameAddon("ADDON_LOADED", "Blizzard_EditMode")
local raid = {}
_G.EditModeAccountSettingsMixin.ResetRaidFrames(raid)
assert(raid.raid, "raid reset still runs after Edit Mode loads")
assert(direct == 1, "raid reset runs inside the secure call")
local copied = {}
_G.EditModeManagerFrame.AccountSettings.ResetRaidFrames(copied)
assert(copied.copied, "copied raid reset still runs after Edit Mode loads")
assert(direct == 2, "copied raid reset runs inside the secure call")

print("compact_reset_spec OK")
