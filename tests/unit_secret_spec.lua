-- UnitFrameHealthBar_Update compares UnitHealthMax.
-- A ShadowUI wrapper taints that compare. securecallfunction does not clear it.
-- The Blizzard function stays in place. Compact health updates stay in place.
-- Run: lua tests/unit_secret_spec.lua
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

local health = function(bar)
  bar.updated = true
end
local mana = function(bar)
  bar.mana = true
end
local heal = function(frame)
  frame.heal = true
end
local compactHeal = function(frame)
  frame.compactHeal = true
end
local compactHealth = function(frame)
  frame.compactHealth = true
end
local compactColor = function(frame)
  frame.compactColor = true
end
local totDead = function(self)
  self.dead = true
end
local totHealth = function(self)
  self.health = true
end
local targetDead = function(self)
  self.dead = true
end
local targetLevel = function(self)
  self.level = true
end

_G.UnitFrameHealthBar_Update = health
_G.UnitFrameManaBar_Update = mana
_G.UnitFrameHealPredictionBars_Update = heal
_G.CompactUnitFrame_UpdateHealPrediction = compactHeal
_G.CompactUnitFrame_UpdateHealth = compactHealth
_G.CompactUnitFrame_UpdateHealthColor = compactColor
_G.TargetOfTargetMixin = {
  Update = function() end,
  CheckDead = totDead,
  HealthCheck = totHealth,
}
_G.TargetFrameMixin = {
  CheckDead = targetDead,
  CheckLevel = targetLevel,
}

assert(loadfile(root .. "skin/frames.lua"))()

assert(_G.UnitFrameHealthBar_Update == health, "health update stays the Blizzard function")
assert(_G.UnitFrameManaBar_Update == mana, "mana update stays the Blizzard function")
assert(_G.TargetOfTargetMixin.CheckDead == totDead, "target of target dead check stays Blizzard")
assert(_G.TargetOfTargetMixin.HealthCheck == totHealth, "target of target health check stays Blizzard")
assert(_G.TargetFrameMixin.CheckDead == targetDead, "target dead check stays Blizzard")
assert(_G.TargetFrameMixin.CheckLevel == targetLevel, "target level check stays Blizzard")

local bar = {}
_G.UnitFrameHealthBar_Update(bar)
_G.UnitFrameManaBar_Update(bar)
assert(bar.updated, "health update still runs")
assert(bar.mana, "mana update still runs")
assert(calls == 0, "unit frame updates do not enter securecallfunction")

Addon:OnCompactFrameAddon("ADDON_LOADED", "Blizzard_UnitFrame")
assert(_G.UnitFrameHealPredictionBars_Update == heal, "heal prediction stays the Blizzard function")
assert(_G.CompactUnitFrame_UpdateHealPrediction == compactHeal, "compact heal prediction stays Blizzard")
assert(_G.CompactUnitFrame_UpdateHealth == compactHealth, "compact health update stays Blizzard")
assert(_G.CompactUnitFrame_UpdateHealthColor == compactColor, "compact health color stays Blizzard")

local frame = {}
_G.UnitFrameHealPredictionBars_Update(frame)
_G.CompactUnitFrame_UpdateHealPrediction(frame)
_G.CompactUnitFrame_UpdateHealth(frame)
_G.CompactUnitFrame_UpdateHealthColor(frame)
assert(frame.heal and frame.compactHeal and frame.compactHealth and frame.compactColor,
  "compact and heal updates still run")
assert(calls == 0, "compact health updates do not enter securecallfunction")

print("unit_secret_spec OK")
