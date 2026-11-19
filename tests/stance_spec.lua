-- Blizzard Stance Bar buttons get the same chrome as Blizzard ActionButtons:
-- native icon size, a 2px shared corner, buried black IconFrame, action_border
-- cover, and a matching Lorti Outer Edge.
-- Unused shapeshift slots stay empty. ShadowUI does not draw a second Stance Bar.
-- Run: lua tests/stance_spec.lua
local root = (arg and arg[0] or ""):match("^(.*)tests[/\\]") or ""
local Addon = {}
_G.LibStub = function()
  return { GetAddon = function() return Addon end }
end
_G.hooksecurefunc = function(object, method, fn)
  if type(object) == "string" then
    local name, hook = object, method
    local orig = _G[name]
    _G[name] = function(...)
      orig(...)
      hook(...)
    end
    return
  end
  local orig = object[method]
  object[method] = function(...)
    orig(...)
    fn(...)
  end
end
_G.CreateFrame = function(_, _, parent, template)
  local frame = { points = {}, parent = parent, template = template, shown = true }
  function frame:ClearAllPoints() self.points = {} end
  function frame:SetPoint(...) self.points[#self.points + 1] = { ... } end
  function frame:SetFrameLevel(level) self.level = level end
  function frame:SetBackdrop(spec) self.backdrop = spec end
  function frame:SetBackdropColor(r, g, b, a)
    self.fill = { r, g, b, a }
  end
  function frame:SetBackdropBorderColor(r, g, b, a)
    self.border = { r, g, b, a }
  end
  function frame:SetParent(parent) self.parent = parent end
  function frame:Show() self.shown = true end
  function frame:Hide() self.shown = false end
  function frame:CreateTexture()
    local tex = { r = 1, g = 1, b = 1, a = 1, shown = true }
    function tex:SetTexture(path)
      self.texture = path
      self.file = path
    end
    function tex:SetAllPoints(owner) self.all = owner end
    function tex:SetVertexColor(r, g, b, a)
      self.r, self.g, self.b = r, g, b
      if a ~= nil then
        self.a = a
      end
    end
    function tex:Show() self.shown = true end
    function tex:Hide() self.shown = false end
    return tex
  end
  return frame
end

local function fakeTex()
  local tex = { points = {}, r = 1, g = 1, b = 1, a = 1 }
  function tex:ClearAllPoints() self.points = {} end
  function tex:SetAllPoints(frame) self.all = frame end
  function tex:SetPoint(...)
    self.points[#self.points + 1] = { ... }
  end
  function tex:SetTexCoord(l, r, t, b) self.crop = { l, r, t, b } end
  function tex:SetColorTexture(r, g, b, a)
    self.r, self.g, self.b, self.a = r, g, b, a
  end
  function tex:SetTexture(path)
    self.texture = path
    if path == nil or path == "" then
      self.atlas = nil
    end
  end
  function tex:SetAtlas(atlas)
    self.atlas = atlas
    if atlas == nil or atlas == "" then
      self.texture = ""
    end
  end
  function tex:GetTexture()
    return self.texture
  end
  function tex:SetAlpha(a) self.a = a end
  function tex:SetDrawLayer(layer, sub)
    self.layer = layer
    self.subLevel = sub
  end
  function tex:SetVertexColor(r, g, b, a)
    self.r, self.g, self.b = r, g, b
    if a ~= nil then
      self.a = a
    end
  end
  function tex:SetBlendMode() end
  function tex:Hide() self.hidden = true end
  function tex:Show() self.hidden = false end
  function tex:SetShown(shown)
    if shown then
      self:Show()
    else
      self:Hide()
    end
  end
  function tex:ClearAllPoints() self.points = {} end
  function tex:SetPoint(point, a, b, c, d)
    self.points = self.points or {}
    self.points[#self.points + 1] = { point, a, b, c, d }
  end
  function tex:SetAllPoints(frame) self.all = frame end
  function tex:SetSize(w, h)
    self.w, self.h = w, h
  end
  function tex:GetWidth()
    return self.w or 40
  end
  function tex:GetHeight()
    return self.h or self.w or 40
  end
  function tex:RemoveMaskTexture(mask)
    self.removedMasks = self.removedMasks or {}
    self.removedMasks[#self.removedMasks + 1] = mask
    self.removedMask = mask
  end
  function tex:AddMaskTexture(mask)
    self.masks = self.masks or {}
    self.masks[#self.masks + 1] = mask
  end
  return tex
end

local barHost = { name = "StanceBarFrame", clips = true }
function barHost:SetClipsChildren()
  error("SetClipsChildren is protected")
end
_G.StanceBarFrame = barHost
_G.ShapeshiftBarFrame = barHost

local function fakeButton(name, shown, texture)
  local button = {
    name = name,
    shown = shown ~= false,
    NormalTexture = fakeTex(),
    HighlightTexture = fakeTex(),
    PushedTexture = fakeTex(),
    IconMask = fakeTex(),
  }
  button.NormalTexture.atlas = "UI-HUD-ActionBar-IconFrame"
  button.PushedTexture.atlas = "UI-HUD-ActionBar-IconFrame-Down"
  local icon = fakeTex()
  icon.texture = texture or "Interface\\Icons\\Ability_Warrior_OffensiveStance"
  function button:GetName() return name end
  function button:IsShown() return self.shown end
  function button:CreateTexture()
    return fakeTex()
  end
  function button:CreateMaskTexture()
    return fakeTex()
  end
  function button:GetWidth()
    return 40
  end
  function button:GetHeight()
    return 40
  end
  function button:GetNormalTexture()
    return self.NormalTexture
  end
  function button:GetPushedTexture()
    return self.PushedTexture
  end
  function button:ClearNormalTexture()
    if self.NormalTexture then
      self.NormalTexture:SetTexture("")
      self.NormalTexture:SetAtlas("")
      self.NormalTexture:SetAlpha(0)
      self.NormalTexture:Hide()
    end
  end
  function button:ClearPushedTexture()
    if self.PushedTexture then
      self.PushedTexture:SetTexture("")
      self.PushedTexture:SetAtlas("")
      self.PushedTexture:SetAlpha(0)
      self.PushedTexture:Hide()
    end
  end
  function button:SetNormalTexture(path)
    if self.NormalTexture and self.NormalTexture.SetTexture then
      self.NormalTexture:SetTexture(path)
    end
  end
  function button:SetPushedTexture(path)
    if self.PushedTexture and self.PushedTexture.SetTexture then
      self.PushedTexture:SetTexture(path)
    end
  end
  function button:GetFrameLevel() return 4 end
  function button:SetFrameLevel() end
  function button:SetClipsChildren()
    error("SetClipsChildren is protected")
  end
  function button:GetParent() return barHost end
  function button:SetNormalTexture(path)
    if self.NormalTexture and self.NormalTexture.SetTexture then
      self.NormalTexture:SetTexture(path)
    end
  end
  function button:SetPushedTexture(path)
    if self.PushedTexture and self.PushedTexture.SetTexture then
      self.PushedTexture:SetTexture(path)
    end
  end
  _G[name] = button
  _G[name .. "Icon"] = icon
  return button, icon
end

_G.ShapeshiftBar_Update = function() end
_G.StanceBarLeft = fakeTex()
_G.ShapeshiftBarLeft = fakeTex()

assert(loadfile(root .. "skin/shape.lua"))()
assert(loadfile(root .. "skin/chrome.lua"))()
assert(loadfile(root .. "skin/darken.lua"))()
assert(loadfile(root .. "bars/button.lua"))()

local battle, battleIcon = fakeButton("StanceButton1")
function battle:SetNormalAtlas()
  -- SetNormalAtlas restores a white IconFrame without SetVertexColor.
  self.NormalTexture.a = 1
  self.NormalTexture.r = 1
  self.NormalTexture.g = 1
  self.NormalTexture.b = 1
  if self.NormalTexture.SetAtlas then
    self.NormalTexture:SetAtlas("UI-HUD-ActionBar-IconFrame")
  end
end
local unused = fakeButton("StanceButton2", false, "")
unused.shown = false
_G.StanceButton2Icon.texture = nil
local shapeshift, shapeshiftIcon = fakeButton("ShapeshiftButton1")

assert(loadfile(root .. "skin/stance.lua"))()
Addon:SkinStanceBar()

assert(#battleIcon.points == 0 and battleIcon.all == nil,
  "a stance icon keeps its native size (no inset zoom)")
assert(battleIcon.crop == nil, "a stance icon keeps its native TexCoord (no crop zoom)")
local dropped = false
for _, mask in ipairs(battleIcon.removedMasks or {}) do
  if mask == battle.IconMask then
    dropped = true
  end
end
assert(dropped, "a stance icon drops the rounded IconMask")
assert(battle.shadowUISlotMask and battle.shadowUISlotMask.texture:find("mask_slot", 1, true),
  "a stance icon uses the 2px slot mask")
assert(battle.NormalTexture.r == 0 and battle.NormalTexture.layer == "BACKGROUND",
  "stance IconFrame is buried black under the icon")
local slotBorder = battle.shadowUISlotBorder
assert(slotBorder and slotBorder.texture and slotBorder.texture:find("action_border", 1, true),
  "stance black border is the DarkMode action_border OVERLAY")
assert(slotBorder.r == 0 and slotBorder.g == 0 and slotBorder.b == 0,
  "stance rim is solid black")
assert(slotBorder.points[1] and slotBorder.points[1][4] == -3,
  "stance rim pads 3px to cover IconFrame")
battle:SetNormalAtlas("UI-HUD-ActionBar-IconFrame")
assert(battle.NormalTexture.r == 0 and battle.NormalTexture.layer == "BACKGROUND",
  "SetNormalAtlas cannot restore the silver IconFrame")
assert(battle.shadowUISlotBorder.texture:find("action_border", 1, true),
  "stance action_border stays after SetNormalAtlas")
assert(battle.shadowUIChrome == nil, "the shared Outer Edge replaces the Darken fill")
local outer = battle.shadowUIOuter
assert(outer, "Stance Button keeps an Outer Edge")
assert(outer.backdrop and outer.backdrop.edgeFile:find("outer_shadow", 1, true)
  and not outer.backdrop.edgeFile:find("outer_slot", 1, true),
  "Outer Edge is the Lorti drop shadow")
assert(outer.points[1][4] == -4, "the Lorti drop shadow extends 4px")
assert(outer.parent == barHost, "Outer Edge is a sibling of the Stance Button")
assert(shapeshift.shadowUIOuter, "ShapeshiftButton hosts keep Outer Edge")
assert(#shapeshiftIcon.points == 0, "a ShapeshiftButton icon keeps its native size")
assert(not unused.shadowUIOuter or unused.shadowUIOuter.shown == false,
  "unused stance slots do not keep an Outer Edge")
assert(_G.StanceBarLeft.texture == "",
  "Blizzard Stance Bar art is stripped")
assert(_G.ShapeshiftBarLeft.texture == "",
  "Blizzard Shapeshift Bar art is stripped")

local late, lateIcon = fakeButton("StanceButton3")
_G.ShapeshiftBar_Update()
assert(late.shadowUIOuter, "a later ShapeshiftBar_Update skins new Stance Buttons")
assert(#lateIcon.points == 0, "a later update keeps the native icon")

-- Past the StanceButton1..10 scan, so only StanceBar.actionButtons reaches it.
local listed = fakeButton("StanceButton11")
_G.StanceBar = {
  actionButtons = { listed },
  clips = true,
}
function _G.StanceBar:SetClipsChildren()
  error("SetClipsChildren is protected")
end
Addon:SkinStanceBar()
assert(listed.shadowUIOuter, "1.15 StanceBar.actionButtons get Outer Edge")
assert(listed.NormalTexture.r == 0 and listed.NormalTexture.layer == "BACKGROUND",
  "1.15 StanceBar.actionButtons bury the silver rim")
assert(listed.shadowUISlotBorder and listed.shadowUISlotBorder.texture:find("action_border", 1, true),
  "1.15 StanceBar.actionButtons get the action_border cover")

print("stance_spec OK")
