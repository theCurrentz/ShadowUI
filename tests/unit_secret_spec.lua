-- A tainted target update must still compare secret health.
-- UnitFrameHealthBar_Update compares UnitHealthMax.
-- That compare errors when the caller is tainted by ShadowUI.
-- securecallfunction runs the Blizzard function on an untainted path.
-- Run: lua tests/unit_secret_spec.lua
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

_G.UnitFrameHealthBar_Update = function(bar)
  bar.ranSecure = sawSecure
  bar.updated = true
end
_G.UnitFrameManaBar_Update = function(bar)
  bar.manaSecure = sawSecure
end
_G.TargetOfTargetMixin = {
  CheckDead = function(self)
    self.deadSecure = sawSecure
  end,
  HealthCheck = function(self)
    self.healthSecure = sawSecure
  end,
}
_G.TargetFrameMixin = {
  CheckDead = function(self)
    self.deadSecure = sawSecure
  end,
  CheckLevel = function(self)
    self.levelSecure = sawSecure
  end,
}

assert(loadfile(root .. "skin/frames.lua"))()

local bar = {}
_G.UnitFrameHealthBar_Update(bar)
assert(bar.updated, "health update still runs")
assert(bar.ranSecure, "health update runs inside the secure call")
assert(calls == 1, "one secure call for one health update")

local tot = {}
_G.TargetOfTargetMixin.CheckDead(tot)
_G.TargetOfTargetMixin.HealthCheck(tot)
assert(tot.deadSecure, "target of target dead check runs inside the secure call")
assert(tot.healthSecure, "target of target health check runs inside the secure call")

local target = {}
_G.TargetFrameMixin.CheckDead(target)
_G.TargetFrameMixin.CheckLevel(target)
assert(target.deadSecure, "target dead check runs inside the secure call")
assert(target.levelSecure, "target level check runs inside the secure call")

local before = calls
Addon:GuardUnitFrameSecrets()
_G.UnitFrameHealthBar_Update(bar)
assert(calls == before + 1, "a second guard does not wrap twice")

local fresh = 0
_G.securecallfunction = function(fn, self, ...)
  fresh = fresh + 1
  return fn(self, ...)
end
_G.UnitFrameHealPredictionBars_Update = function(frame)
  frame.heal = true
end
Addon:OnCompactFrameAddon("ADDON_LOADED", "Blizzard_UnitFrame")
local frame = {}
_G.UnitFrameHealPredictionBars_Update(frame)
assert(frame.heal, "heal prediction still runs after the unit frame addon loads")
assert(fresh == 1, "heal prediction runs inside the secure call")

print("unit_secret_spec OK")
