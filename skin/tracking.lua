--[[
  Purpose: Dock the Blizzard reputation bar at the top of the screen.
           Leave the Experience bar with Blizzard and give it a Lorti Outer Edge.
           Desaturate the frame, empty well, notches, and rested pip, then lock
           them to bar Darken. Do not shade Main Menu Bar textures or action
           button art. Do not tint the fill, hide notches, hide Status
           Text, or hide rested XP. Fade owns idle alpha when the Experience
           bar toggle is on.
  Deps: SecondaryStatusTrackingBarContainer; ReputationWatchBar fallback;
        MainStatusTrackingBarContainer; MainMenuExpBar fallback;
        ShadowUI:ApplyOuterChrome(); ShadowUI:LockVertex(); ShadowUI.DARKEN_BAR
  Public: ShadowUI:SkinTrackingBars()
]]

local Addon = LibStub("AceAddon-3.0"):GetAddon("ShadowUI")
local snapping

local function watch(button)
  if button._shadowUIWatch or not hooksecurefunc then
    return
  end
  button._shadowUIWatch = true
  hooksecurefunc(button, "SetPoint", function()
    if not snapping then
      Addon:SkinTrackingBars()
    end
  end)
  hooksecurefunc(button, "SetParent", function()
    if not snapping then
      Addon:SkinTrackingBars()
    end
  end)
end

local function watchMethod(frame, method)
  if not frame or not frame[method] or not hooksecurefunc then
    return
  end
  local flag = "_shadowUIWatch_" .. method
  if frame[flag] then
    return
  end
  frame[flag] = true
  hooksecurefunc(frame, method, function()
    if not snapping then
      Addon:SkinTrackingBars()
    end
  end)
end

local function isShown(frame)
  return not frame.IsShown or frame:IsShown()
end

local function place(bar, relative, relativePoint)
  watch(bar)
  bar:SetParent(UIParent)
  if bar.SetAlpha then
    bar:SetAlpha(1)
  end
  bar:ClearAllPoints()
  bar:SetPoint("TOP", relative, relativePoint, 0, 0)
  local width = UIParent.GetWidth and UIParent:GetWidth()
  if width and bar.SetWidth then
    bar:SetWidth(width)
  elseif width and bar.SetSize then
    bar:SetSize(width, (bar.GetHeight and bar:GetHeight()) or 13)
  end
end

local function buryOverlay(tex)
  if not tex or tex._shadowUIArtBury then
    return
  end
  tex._shadowUIArtBury = true
  if tex.Hide then
    tex:Hide()
  end
  if tex.SetAlpha then
    tex:SetAlpha(0)
  end
  if hooksecurefunc and tex.Show then
    hooksecurefunc(tex, "Show", function(self)
      if self.Hide then
        self:Hide()
      end
    end)
  end
  if hooksecurefunc and tex.SetShown then
    hooksecurefunc(tex, "SetShown", function(self, shown)
      if shown and self.Hide then
        self:Hide()
      end
    end)
  end
end

local function buryContainerArt(container)
  if not container then
    return
  end
  local lists = { container.MainMenuBarTextures, container.StandaloneTextures }
  for i = 1, #lists do
    local list = lists[i]
    if list then
      for j = 1, #list do
        buryOverlay(list[j])
      end
    end
  end
end

local function edgeXP(frame)
  if frame and Addon.ApplyOuterChrome then
    Addon:ApplyOuterChrome(frame, "square")
  end
end

-- Action-button rims are not XP art. A lock here blocks the 0.05 rim.
local function isActionBarArt(tex)
  local name = tex.GetName and tex:GetName() or ""
  if name:find("ActionButton", 1, true) or name:find("MultiBar", 1, true)
      or name:find("StanceButton", 1, true) or name:find("PetActionButton", 1, true) then
    return true
  end
  local parent = tex.GetParent and tex:GetParent()
  local parentName = parent and parent.GetName and parent:GetName() or ""
  return parentName:find("ActionButton", 1, true)
    or parentName:find("MultiBar", 1, true)
    or parentName:find("StanceButton", 1, true)
    or parentName:find("PetActionButton", 1, true)
end

-- Gold HUD art stays readable after desaturate. The fill atlas does not.
-- MainMenuBarTextures and StandaloneTextures stay with the action bar.
local function shade(tex)
  if not tex or isActionBarArt(tex) or tex._shadowUILocked then
    return
  end
  if not tex.SetVertexColor or not Addon.LockVertex or not Addon.DARKEN_BAR then
    return
  end
  if tex.SetDesaturated and not tex._shadowUIXpShade and hooksecurefunc then
    tex._shadowUIXpShade = true
    local function keepGrey(self)
      if self._shadowUIXpShading or not self.SetDesaturated then
        return
      end
      self._shadowUIXpShading = true
      self:SetDesaturated(true)
      self._shadowUIXpShading = nil
    end
    hooksecurefunc(tex, "SetDesaturated", function(self, on)
      if on then
        return
      end
      keepGrey(self)
    end)
    if tex.SetAtlas then
      hooksecurefunc(tex, "SetAtlas", keepGrey)
    end
    if tex.SetTexture then
      hooksecurefunc(tex, "SetTexture", keepGrey)
    end
  end
  if tex.SetDesaturated then
    tex._shadowUIXpShading = true
    tex:SetDesaturated(true)
    tex._shadowUIXpShading = nil
  end
  Addon:LockVertex(tex, Addon.DARKEN_BAR)
end

local function isExperience(bar)
  if type(bar) ~= "table" then
    return false
  end
  if bar.isExpBar or bar.ExhaustionLevelFillBar then
    return true
  end
  local name = bar.GetName and bar:GetName()
  return name == "MainMenuExpBar"
end

local function shadeExperience(bar)
  local status = bar.StatusBar
  if status then
    shade(status.Background)
  end
  local tick = bar.ExhaustionTick
  if not tick then
    return
  end
  shade(tick.Normal)
  if tick.GetNormalTexture then
    shade(tick:GetNormalTexture())
  end
end

local function shadeDividers(container)
  local pool = container.HorizontalDividersPool
  if not pool or not pool.EnumerateActive then
    return
  end
  for divider in pool:EnumerateActive() do
    if type(divider) == "table" then
      shade(divider.BarDividerTexture)
    end
  end
end

local function shadeClassicArt()
  for i = 0, 3 do
    shade(_G["MainMenuXPBarTexture" .. i])
  end
  for i = 1, 19 do
    shade(_G["MainMenuXPBarDiv" .. i])
  end
  shade(_G.ExhaustionTickNormal)
  local bar = _G.MainMenuExpBar
  if not bar or not bar.GetRegions then
    return
  end
  local fill = bar.GetStatusBarTexture and bar:GetStatusBarTexture()
  for _, region in ipairs({ bar:GetRegions() }) do
    if region ~= fill and region.SetVertexColor then
      local skip = region.IsObjectType and not region:IsObjectType("Texture")
      local name = region.GetName and region:GetName() or ""
      if not skip and not name:find("ExhaustionLevelFillBar", 1, true)
          and not name:find("Text", 1, true) then
        shade(region)
      end
    end
  end
end

local function shadeXP(container)
  if not container then
    return
  end
  shade(container.BarFrameTexture)
  shadeDividers(container)
  watchMethod(container, "UpdateDividers")
  local shown = container.GetShownBar and container:GetShownBar()
  if isExperience(shown) then
    shadeExperience(shown)
  end
  if type(container.bars) ~= "table" then
    return
  end
  for _, bar in pairs(container.bars) do
    if isExperience(bar) then
      shadeExperience(bar)
    end
  end
end

function Addon:SkinTrackingBars()
  if self._skinTrackingThen then
    return
  end
  self._skinTrackingThen = true
  snapping = true

  local main = _G.MainStatusTrackingBarContainer
  local secondary = _G.SecondaryStatusTrackingBarContainer
  local exp = _G.MainMenuExpBar
  local rep = _G.ReputationWatchBar

  local mgr = _G.StatusTrackingBarManager
  if mgr then
    watch(mgr)
    watchMethod(mgr, "UpdateBarVisuals")
    watchMethod(mgr, "UpdateBarsShown")
    -- SetAlpha on StatusTrackingBarManager raises ADDON_ACTION_FORBIDDEN.
  end

  if main then
    edgeXP(main)
    shadeXP(main)
  elseif exp then
    edgeXP(exp)
    if isExperience(exp) then
      shadeExperience(exp)
    end
  end
  shadeClassicArt()

  if secondary and isShown(secondary) then
    place(secondary, UIParent, "TOP")
    buryContainerArt(secondary)
  elseif rep and isShown(rep) then
    place(rep, UIParent, "TOP")
  end

  snapping = nil
  self._skinTrackingThen = nil
end

local function restyle()
  Addon:SkinTrackingBars()
end

if hooksecurefunc then
  if MainMenuBar_UpdateExperienceBars then
    hooksecurefunc("MainMenuBar_UpdateExperienceBars", restyle)
  end
  if MainMenuTrackingBar_Configure then
    hooksecurefunc("MainMenuTrackingBar_Configure", restyle)
  end
  if UpdateMainMenuBarArt then
    hooksecurefunc("UpdateMainMenuBarArt", restyle)
  end
  if MainMenuExpBar_SetWidth then
    hooksecurefunc("MainMenuExpBar_SetWidth", restyle)
  end
end
