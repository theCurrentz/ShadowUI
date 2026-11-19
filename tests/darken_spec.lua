-- Lorti chrome is SetVertexColor on existing art. Darkest unit frames stay
-- dark after Blizzard resets them. Window frames use the grey value.
-- Run: lua tests/darken_spec.lua
local root = (arg and arg[0] or ""):match("^(.*)tests[/\\]") or ""
local unpack = unpack or table.unpack
local Addon = {}
_G.LibStub = function()
  return { GetAddon = function() return Addon end }
end
_G.hooksecurefunc = function(object, method, fn)
  if type(object) == "string" then
    fn = method
    local name = object
    local orig = _G[name]
    if type(orig) ~= "function" then
      return
    end
    _G[name] = function(...)
      orig(...)
      fn(...)
    end
    return
  end
  local orig = object[method]
  object[method] = function(self, ...)
    orig(self, ...)
    fn(self, ...)
  end
end
_G.TargetFrame_CheckClassification = function() end
_G.TargetFrameMixin = {
  CheckClassification = function(self)
    if self.borderTexture and self.borderTexture.SetTexture then
      self.borderTexture:SetTexture("Interface\\TargetingFrame\\UI-TargetingFrame")
    end
  end,
}
_G.NUM_RAID_GROUPS = 1

local function fakeTex(name)
  local tex = { name = name, r = 1, g = 1, b = 1 }
  function tex:SetVertexColor(r, g, b)
    self.r, self.g, self.b = r, g, b
  end
  function tex:SetTexture(path)
    self.path = path
    self.r, self.g, self.b = 1, 1, 1
  end
  function tex:SetAtlas(atlas)
    self.atlas = atlas
    self.r, self.g, self.b = 1, 1, 1
  end
  function tex:GetName()
    return self.name
  end
  function tex:IsObjectType(kind)
    return kind == "Texture"
  end
  return tex
end

local function fakeFrame(name, regions)
  local frame = { name = name }
  function frame:GetRegions()
    return unpack(regions)
  end
  return frame
end

_G.PlayerFrameTexture = fakeTex("PlayerFrameTexture")
_G.PetFrameTexture = fakeTex("PetFrameTexture")
_G.TargetFrameTextureFrameTexture = fakeTex("TargetFrameTextureFrameTexture")
_G.PartyMemberFrame1Texture = fakeTex("PartyMemberFrame1Texture")
_G.LootFrameTitleBg = fakeTex("LootFrameTitleBg")
_G.MainMenuBarLeftEndCap = fakeTex("MainMenuBarLeftEndCap")
_G.MerchantFramePortrait = fakeTex("MerchantFramePortrait")
_G.PaperDollFrame = fakeFrame("PaperDollFrame", {
  fakeTex("PaperDollFramePortrait"),
  fakeTex("PaperDollFrameBorder"),
})
_G.TargetFrame = {
  borderTexture = fakeTex("TargetFrameBorder"),
}
function _G.TargetFrame:GetName() return "TargetFrame" end
_G.ReputationWatchBar = {
  StatusBar = {
    WatchBarTexture0 = fakeTex("WatchBarTexture0"),
  },
}

assert(loadfile(root .. "skin/chrome.lua"))()
assert(loadfile(root .. "skin/darken.lua"))()
assert(loadfile(root .. "skin/frames.lua"))()
assert(loadfile(root .. "skin/windows.lua"))()
Addon:SkinDarken()

local function eq(tex, r, g, b, msg)
  assert(tex.r == r and tex.g == g and tex.b == b, msg)
end

eq(_G.PlayerFrameTexture, 0.05, 0.05, 0.05, "player frame chrome is Lorti darkest")
eq(_G.PetFrameTexture, 0.05, 0.05, 0.05, "pet frame chrome is Lorti darkest")
eq(_G.PartyMemberFrame1Texture, 0.05, 0.05, 0.05, "party frame chrome is Lorti darkest")
eq(_G.TargetFrame.borderTexture, 0.14, 0.14, 0.14, "target frame chrome is soft Darken, not 0.05 black")
eq(_G.TargetFrameTextureFrameTexture, 0.14, 0.14, 0.14, "target Frame Art uses soft Darken")
eq(_G.LootFrameTitleBg, 0.05, 0.05, 0.05, "loot title is Lorti darkest")
eq(_G.MainMenuBarLeftEndCap, 0.35, 0.35, 0.35, "gryphon art is Lorti window grey")
eq(_G.ReputationWatchBar.StatusBar.WatchBarTexture0, 0.2, 0.2, 0.2, "reputation art is Lorti bar grey")
eq(_G.PaperDollFrame:GetRegions(), 1, 1, 1, "character portrait stays native")
local _, border = _G.PaperDollFrame:GetRegions()
eq(border, 0.35, 0.35, 0.35, "character window chrome is Lorti grey")
eq(_G.MerchantFramePortrait, 1, 1, 1, "merchant portrait stays native")

_G.PlayerFrameTexture:SetVertexColor(1, 1, 1)
eq(_G.PlayerFrameTexture, 0.05, 0.05, 0.05, "Blizzard cannot reset the player frame color")

_G.TargetFrame.borderTexture:SetVertexColor(1, 1, 1)
_G.TargetFrame_CheckClassification(_G.TargetFrame)
eq(_G.TargetFrame.borderTexture, 0.14, 0.14, 0.14, "target classification keeps the soft Darken")

_G.PlayerFrameTexture:SetTexture("Interface\\TargetingFrame\\UI-TargetingFrame")
eq(_G.PlayerFrameTexture, 0.05, 0.05, 0.05, "SetTexture cannot reset the player frame color")
assert(_G.PlayerFrameTexture.path:find("media\\frameart\\UI-TargetingFrame", 1, true),
  "player frame keeps the border shadow and drops the inner shadow")
_G.TargetFrame.borderTexture:SetAtlas("UI-HUD-UnitFrame-Target-PortraitOn")
eq(_G.TargetFrame.borderTexture, 0.14, 0.14, 0.14, "SetAtlas cannot reset the target frame color")

_G.TargetFrameMixin.CheckClassification(_G.TargetFrame)
eq(_G.TargetFrame.borderTexture, 0.14, 0.14, 0.14, "1.15 mixin classification keeps the soft Darken")

_G.TargetFrame.borderTexture:SetTexture("Interface/TargetingFrame/UI-TargetingFrame-Rare-Elite.blp")
assert(_G.TargetFrame.borderTexture.path:find("frameart\\UI-TargetingFrame-Rare-Elite", 1, true),
  "rare-elite frame art keeps the border shadow and drops the inner shadow")
eq(_G.TargetFrame.borderTexture, 0.14, 0.14, 0.14, "border-shadow swap keeps soft Darken")

_G.PlayerFrameTexture:SetTexture("Interface\\Vehicles\\UI-Vehicle-Frame")
assert(_G.PlayerFrameTexture.path:find("UI-Vehicle-Frame", 1, true),
  "vehicle art stays the Blizzard file")

local modern = fakeTex("ModernPlayerTexture")
_G.PlayerFrame = { PlayerFrameContainer = { FrameTexture = modern } }
Addon:SkinUnitFrames()
eq(modern, 0.05, 0.05, 0.05, "modern player container chrome is Lorti darkest")

Addon:LockVertex(nil, Addon.DARKEN_BLACK)
Addon:DarkenNamed({ "MissingFrameTexture" }, Addon.DARKEN_BLACK)
Addon:DarkenFrameRegions(nil, Addon.DARKEN_BLACK)

local char = { darkness = 1 }
function Addon:GetSettings()
  return char
end
Addon:RefreshDarkenPalette()
assert(Addon.DARKEN_BLACK[1] == 0.05 and Addon.DARKEN_GREY[1] == 0.35
  and Addon.DARKEN_BAR[1] == 0.2 and Addon.DARKEN_SOFT[1] == 0.14,
  "darkness 1 keeps the shipped Lorti palette")
local blackRef = Addon.DARKEN_BLACK
char.darkness = 0
Addon:RefreshDarkenPalette()
assert(Addon.DARKEN_BLACK == blackRef, "RefreshDarkenPalette mutates the live table")
assert(Addon.DARKEN_BLACK[1] == 1 and Addon.DARKEN_GREY[1] == 1
  and Addon.DARKEN_BAR[1] == 1 and Addon.DARKEN_SOFT[1] == 1,
  "darkness 0 restores native white chrome")
char.darkness = 0.5
Addon:RefreshDarkenPalette()
assert(math.abs(Addon.DARKEN_BLACK[1] - 0.525) < 0.0001, "darkness 0.5 scales black")
assert(math.abs(Addon.DARKEN_SOFT[1] - 0.57) < 0.0001, "darkness 0.5 scales soft")
char.darkness = 1
Addon:RefreshDarkenPalette()

print("darken_spec OK")
