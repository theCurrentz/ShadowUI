-- Blizzard Stance Bar buttons get the same chrome as Blizzard ActionButtons:
-- Lorti gloss, pushed, flash, a 1px gloss outline, and a 4px sliced drop.
-- The native icon and mask stay. Unused shapeshift slots stay empty.
-- ShadowUI does not draw a second Stance Bar.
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
  function frame:EnableMouse(on) self.mouse = on and true or false end
  function frame:SetParent(parent) self.parent = parent end
  function frame:Show() self.shown = true end
  function frame:Hide() self.shown = false end
  function frame:CreateTexture()
    local tex = { points = {}, r = 1, g = 1, b = 1, a = 1, shown = true }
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
    function tex:SetPoint(...)
      self.points[#self.points + 1] = { ... }
    end
    function tex:SetSize(w, h)
      self.w, self.h = w, h
    end
    function tex:SetWidth(w) self.w = w end
    function tex:SetHeight(h) self.h = h end
    function tex:SetAlpha(a) self.a = a end
    function tex:SetTexCoord(...)
      self.crop = { ... }
    end
    function tex:Show() self.shown = true end
    function tex:Hide() self.shown = false end
    self.textures = self.textures or {}
    self.textures[#self.textures + 1] = tex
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
  function tex:IsObjectType(kind)
    return kind == "Texture"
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
  self.NormalTexture:SetVertexColor(1, 1, 1, 1)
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
assert(battleIcon.removedMasks == nil, "a stance icon keeps the native IconMask")
assert(battle.shadowUISlotMask == nil, "a stance icon does not add a second mask")
assert(battle.NormalTexture.texture and battle.NormalTexture.texture:find("gloss", 1, true),
  "stance normal texture is gloss")
assert(battle.NormalTexture.r == 0.37 and battle.NormalTexture.g == 0.3
  and battle.NormalTexture.b == 0.3, "stance gloss is tinted 0.37, 0.30, 0.30")
local shadow = battle.shadowUILortiShadow
assert(shadow and shadow.points[1][4] == -4, "stance drop extends 4px")
assert(shadow.parent == battle, "the drop is a child of the Stance Button")
assert(shadow.textures and shadow.textures[1].crop[1] == 0.5078125,
  "stance drop uses the Lorti outer_shadow corner")
assert(battle.shadowUILortiEdge and battle.shadowUILortiEdge.a == 0.35,
  "stance gloss outline is 0.35 alpha")
battle:SetNormalAtlas("UI-HUD-ActionBar-IconFrame")
assert(battle.NormalTexture.texture:find("gloss", 1, true),
  "SetNormalAtlas restores gloss")
assert(battle.NormalTexture.r == 0.37 and battle.NormalTexture.g == 0.3
  and battle.NormalTexture.b == 0.3, "SetNormalAtlas cannot wash the gloss tint")
assert(battle.shadowUIChrome == nil, "stance chrome does not add a Darken fill")
assert(battle.shadowUIOuter == nil, "stance chrome does not use a backdrop Outer Edge")
assert(shapeshift.shadowUILortiEdge, "ShapeshiftButton hosts keep the gloss outline")
assert(#shapeshiftIcon.points == 0, "a ShapeshiftButton icon keeps its native size")
assert(not unused.shadowUILortiShadow or unused.shadowUILortiShadow.shown == false,
  "unused stance slots do not keep the drop")
assert(_G.StanceBarLeft.texture == "",
  "Blizzard Stance Bar art is stripped")
assert(_G.ShapeshiftBarLeft.texture == "",
  "Blizzard Shapeshift Bar art is stripped")

local late, lateIcon = fakeButton("StanceButton3")
_G.ShapeshiftBar_Update()
assert(late.shadowUILortiEdge, "a later ShapeshiftBar_Update skins new Stance Buttons")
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
assert(listed.shadowUILortiEdge, "1.15 StanceBar.actionButtons get the gloss outline")
assert(listed.NormalTexture.texture and listed.NormalTexture.texture:find("gloss", 1, true),
  "1.15 StanceBar.actionButtons use gloss")
assert(listed.shadowUILortiShadow and listed.shadowUILortiShadow.points[1][4] == -4,
  "1.15 StanceBar.actionButtons get the 4px drop")

print("stance_spec OK")
