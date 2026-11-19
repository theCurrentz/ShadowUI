-- The Blizzard target spell bar can move. It stays that bar.
-- A saved place skips Blizzard AdjustPosition. Boss bars still adjust.
-- Run: lua tests/enemy_cast_spec.lua
local root = (arg and arg[0] or ""):match("^(.*)tests[/\\]") or ""
local Addon = {}
local settings = {}
local lines = {}

_G.LibStub = function()
  return { GetAddon = function() return Addon end }
end
_G.hooksecurefunc = function(object, method, fn)
  local orig = object[method]
  object[method] = function(self, ...)
    orig(self, ...)
    fn(self, ...)
  end
end
_G.CreateFrame = function(_, name, parent)
  local frame = { name = name, parent = parent, shown = false, scripts = {}, points = {} }
  function frame:SetParent(nextParent) self.parent = nextParent end
  function frame:SetFrameStrata(strata) self.strata = strata end
  function frame:EnableMouse(on) self.mouse = on end
  function frame:RegisterForDrag() end
  function frame:SetScript(handler, script) self.scripts[handler] = script end
  function frame:GetScript(handler) return self.scripts[handler] end
  function frame:ClearAllPoints() self.points = {} end
  function frame:SetPoint(point, relative, relativePoint, x, y)
    self.points[#self.points + 1] = { point, relative, relativePoint, x, y }
    self.anchorPoint, self.anchorTo, self.anchorRel = point, relative, relativePoint
    self.anchorX, self.anchorY = x, y
  end
  function frame:GetPoint()
    return self.anchorPoint, self.anchorTo, self.anchorRel, self.anchorX, self.anchorY
  end
  function frame:StopMovingOrSizing()
    if self.left == nil or self.bottom == nil then
      return
    end
    self.anchorPoint = "TOPLEFT"
    self.anchorTo = _G.UIParent
    self.anchorRel = "TOPLEFT"
    self.anchorX = self.left
    self.anchorY = self.bottom
  end
  function frame:SetAllPoints(host) self.host = host end
  function frame:SetSize(width, height) self.width, self.height = width, height end
  function frame:SetAlpha(alpha) self.alpha = alpha end
  function frame:SetMovable() end
  function frame:GetLeft() return self.left end
  function frame:GetBottom() return self.bottom end
  function frame:GetWidth() return self.width end
  function frame:GetHeight() return self.height end
  function frame:Show() self.shown = true end
  function frame:Hide() self.shown = false end
  _G[name] = frame
  return frame
end
_G.UIParent = { name = "UIParent" }
function _G.UIParent:GetWidth() return 1000 end
function _G.UIParent:GetHeight() return 800 end

local function bar(name)
  local frame = {
    name = name,
    parent = _G.TargetFrame,
    points = {},
    shown = false,
    adjusted = 0,
  }
  function frame:GetName() return self.name end
  function frame:GetParent() return self.parent end
  function frame:SetParent(parent) self.parent = parent end
  function frame:ClearAllPoints() self.points = {} end
  function frame:SetPoint(point, relative, relativePoint, x, y)
    self.points[#self.points + 1] = { point, relative, relativePoint, x, y }
  end
  function frame:Show() self.shown = true end
  function frame:Hide() self.shown = false end
  function frame:SetMinMaxValues() end
  function frame:SetValue(value) self.value = value end
  function frame:GetLeft() return self.left end
  function frame:GetBottom() return self.bottom end
  function frame:GetWidth() return self.width end
  function frame:GetHeight() return self.height end
  function frame:SetMovable() end
  function frame:StartMoving() self.moving = true end
  function frame:StopMovingOrSizing() self.moving = false end
  function frame:SetAlpha(alpha) self.alpha = alpha end
  function frame:SetStatusBarColor(r, g, b, a) self.color = { r, g, b, a } end
  function frame:GetFrameStrata() return self.strata or "MEDIUM" end
  function frame:SetFrameStrata(strata) self.strata = strata end
  function frame:SetSize(width, height) self.width, self.height = width, height end
  frame.scripts = {}
  frame.events = { PLAYER_TARGET_CHANGED = true }
  frame.updateEvent = "PLAYER_TARGET_CHANGED"
  function frame:RegisterEvent(event) self.events[event] = true end
  function frame:UnregisterEvent(event) self.events[event] = nil end
  function frame:GetScript(name) return self.scripts[name] end
  function frame:SetScript(name, fn) self.scripts[name] = fn end
  frame.scripts.OnShow = function(self)
    local parent = self:GetParent()
    if not parent or not parent.ShouldAnchorSpellBarToAuraContainer then
      error("attempt to call a nil value")
    end
    parent:ShouldAnchorSpellBarToAuraContainer()
  end
  function frame:Show()
    self.shown = true
    local onShow = self:GetScript("OnShow")
    if onShow then
      onShow(self)
    end
  end
  frame.Text = {}
  function frame.Text:SetText(text) frame.label = text end
  return frame
end

_G.TargetFrame = { name = "TargetFrame" }
_G.TargetFrameSpellBar = bar("TargetFrameSpellBar")
_G.TargetFrameSpellBar.parent = _G.TargetFrame

local adjusts = { target = 0, boss = 0 }
_G.TargetSpellBarMixin = {}
function _G.TargetSpellBarMixin:AdjustPosition()
  self.adjusted = (self.adjusted or 0) + 1
end
_G.TargetFrameSpellBar.AdjustPosition = _G.TargetSpellBarMixin.AdjustPosition

local boss = bar("Boss1TargetFrameSpellBar")
boss.boss = true
boss.AdjustPosition = _G.TargetSpellBarMixin.AdjustPosition

function Addon:GetSettings()
  return settings
end
function Addon:Print(text)
  lines[#lines + 1] = text
end

local blizzAdjust = _G.TargetSpellBarMixin.AdjustPosition
assert(loadfile(root .. "skin/castbar.lua"))()
assert(_G.TargetSpellBarMixin.AdjustPosition == blizzAdjust,
  "no saved place leaves Blizzard AdjustPosition in place")

_G.TargetSpellBarMixin.AdjustPosition(boss)
assert(boss.adjusted == 1, "a boss spell bar still uses Blizzard place")

_G.TargetFrame.spellbar = _G.TargetFrameSpellBar
local showScript = _G.TargetFrameSpellBar:GetScript("OnShow")
settings.enemyCastBar = { point = "CENTER", relativePoint = "CENTER", x = 12, y = 34 }
Addon:ApplyEnemyCastBar()
local parked = _G.TargetFrameSpellBar
assert(_G.TargetFrame.spellbar == nil, "a saved place skips the Blizzard reposition call")
assert(parked:GetScript("OnShow") == nil, "a saved place does not reposition when the bar shows")
assert(parked.events.PLAYER_TARGET_CHANGED == nil,
  "a saved place does not let a target change move the bar")
assert(parked.parent == _G.TargetFrame, "a saved place keeps the Target Frame as parent")
assert(parked.points[1][1] == "CENTER", "a saved place anchors the target spell bar")
assert(parked.points[1][2] == _G.UIParent, "the anchor is UIParent")
assert(parked.points[1][4] == 12 and parked.points[1][5] == 34, "the saved offsets apply")
parked.points = {}
parked:SetPoint("TOPLEFT", _G.TargetFrame, "BOTTOMLEFT", 43, 5)
assert(parked.points[#parked.points][1] == "CENTER", "a later SetPoint keeps the saved place")
assert(parked.points[#parked.points][2] == _G.UIParent, "a later SetPoint stays on UIParent")
assert(parked.points[#parked.points][4] == 12 and parked.points[#parked.points][5] == 34,
  "a later SetPoint does not keep the Target Frame offset")
assert(_G.TargetSpellBarMixin.AdjustPosition == blizzAdjust,
  "a saved place leaves Blizzard AdjustPosition in place")

parked.points = {}
_G.TargetSpellBarMixin.AdjustPosition(parked)
assert(parked.adjusted == 1, "Blizzard AdjustPosition still runs with a saved place")
Addon:KeepEnemyCastBar()
assert(parked.points[#parked.points][1] == "CENTER", "the next frame puts the saved place back")
assert(parked.points[#parked.points][4] == 12 and parked.points[#parked.points][5] == 34,
  "the saved offsets return after Blizzard adjust")
settings.enemyCastBar = { point = "CENTER", relativePoint = "CENTER", x = 12, y = 34 }
_G.TargetSpellBarMixin.AdjustPosition(boss)
assert(boss.adjusted == 2, "a boss spell bar still adjusts after the target is parked")

local combatParent = parked.parent
_G.InCombatLockdown = function() return true end
function parked:IsProtected() return true end
parked.points = {}
Addon:ApplyEnemyCastBar()
assert(#parked.points == 0, "a protected bar does not move in combat")
assert(Addon.pendingApplyAll == true, "combat defers the enemy cast bar place")
assert(parked.parent == combatParent, "combat does not reparent a protected bar")

_G.InCombatLockdown = function() return false end
parked.IsProtected = nil
Addon.pendingApplyAll = nil

Addon:ClearEnemyCastBar()
assert(settings.enemyCastBar == nil, "Use Blizzard place clears the account place")
assert(parked.parent == _G.TargetFrame, "Use Blizzard place parents the bar to the Target Frame")
assert(_G.TargetFrame.spellbar == parked, "Use Blizzard place restores the spell bar link")
assert(parked:GetScript("OnShow") == showScript, "Use Blizzard place restores OnShow")
assert(parked.events.PLAYER_TARGET_CHANGED == true,
  "Use Blizzard place listens for a target change again")
assert(parked.adjusted == 2, "Use Blizzard place runs Blizzard AdjustPosition")
assert(_G.TargetSpellBarMixin.AdjustPosition == blizzAdjust,
  "Use Blizzard place leaves AdjustPosition in place")
assert(_G.TargetFrameSpellBar.AdjustPosition == blizzAdjust,
  "Use Blizzard place leaves the spell bar method in place")

settings.enemyCastBar = { point = "BOTTOM", relativePoint = "BOTTOM", x = 214, y = 247 }
Addon:ToggleEnemyCastBar()
assert(Addon._enemyCastUnlocked == true, "Move enemy cast bar unlocks a drag")
assert(parked.parent == _G.TargetFrame, "unlock keeps the Target Frame as parent")
local preview = _G.ShadowUIEnemyCastBarPreview
assert(preview and preview.shown, "unlock shows a drag preview with no target")
assert(preview.parent == _G.UIParent, "the drag preview is on UIParent")
assert(preview.alpha == 1, "unlock keeps the preview visible")
assert(preview.strata == "FULLSCREEN_DIALOG", "unlock draws the preview above the UI")
assert(preview.width == 208 and preview.height == 22, "unlock gives the preview a visible size")
assert(preview.points[#preview.points][1] == "BOTTOM", "Move shows the preview at the saved place")
assert(preview.points[#preview.points][4] == 214 and preview.points[#preview.points][5] == 247,
  "Move keeps the saved offsets on the preview")
assert(preview.label == "Enemy cast", "unlock labels the drag preview")
assert(_G.ShadowUIEnemyCastBarMover and _G.ShadowUIEnemyCastBarMover.shown,
  "unlock shows a drag handle on the preview")
assert(parked.points[#parked.points][2] == preview, "unlock puts the Blizzard bar on the plate")
parked.casting = true
Addon:KeepEnemyCastBar()
assert(preview.shown == false, "the plate hides while the target is casting")
assert(parked.shown == true, "the Blizzard bar shows on the plate while casting")
parked.casting = nil
Addon:KeepEnemyCastBar()
assert(preview.shown == true, "the plate returns when the target is not casting")
function _G.TargetFrame:ShouldAnchorSpellBarToAuraContainer()
  return false
end
local parentFrame = parked:GetParent()
parentFrame:ShouldAnchorSpellBarToAuraContainer()

preview.left, preview.bottom = 40, 50
preview.width, preview.height = 150, 16
_G.ShadowUIEnemyCastBarMover.scripts.OnDragStop()
assert(Addon._enemyCastUnlocked == nil, "a drop locks the drag")
assert(settings.enemyCastBar.point == "CENTER", "a drop writes the plate center")
assert(settings.enemyCastBar.relativePoint == "TOPLEFT", "a drop keeps the move anchor")
assert(settings.enemyCastBar.x == 115 and settings.enemyCastBar.y == 42,
  "a drop writes the center of the plate")
assert(preview.shown == false, "a drop hides the drag plate")
assert(parked.parent == _G.TargetFrame, "a drop leaves the spell bar on the Target Frame")
assert(parked.points[#parked.points][1] == "CENTER", "a drop anchors the Blizzard bar")
assert(parked.points[#parked.points][3] == "TOPLEFT", "a drop keeps the move anchor on the bar")
assert(parked.points[#parked.points][4] == 115 and parked.points[#parked.points][5] == 42,
  "a drop uses the plate center")
assert(lines[#lines] == "Enemy cast bar saved.", "a drop tells the player the place is saved")

Addon:ToggleEnemyCastBar()
preview.left, preview.bottom = 80, 90
Addon:ToggleEnemyCastBar()
assert(Addon._enemyCastUnlocked == nil, "/shadowui cast locks the drag")
assert(settings.enemyCastBar.x == 184 and settings.enemyCastBar.y == 79,
  "lock saves the center of the plate")
assert(preview.shown == false, "lock hides the drag preview")
assert(parked.parent == _G.TargetFrame, "lock keeps the Target Frame as parent")
assert(parked.points[#parked.points][1] == "CENTER", "lock anchors the Blizzard bar")
assert(parked.points[#parked.points][4] == 184 and parked.points[#parked.points][5] == 79,
  "lock uses the plate center")
assert(parked.shown == false, "lock hides the bar when nothing is casting")

function _G.issecretvalue(value)
  return value == "secret"
end
function parked:GetPoint()
  return "TOPLEFT", _G.UIParent, "TOPLEFT", "secret", 10
end
local before = settings.enemyCastBar.x
Addon:SaveEnemyCastBar(parked)
assert(settings.enemyCastBar.x == before, "a secret offset is not saved")

_G.InCombatLockdown = function() return true end
Addon:ToggleEnemyCastBar()
assert(Addon._enemyCastUnlocked == nil, "combat does not unlock the enemy cast bar")
assert(lines[#lines] == "Cannot move the enemy cast bar in combat.", "combat tells the player to wait")

print("enemy_cast_spec OK")
