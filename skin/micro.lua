--[[
  Purpose: Leave the Blizzard micro menu in place and shadow its border.
           One Bag hides BagsBar and shows one bag icon on the backpack.
           A click opens every bag. Do not Hide, SetAlpha, or HookScript
           the protected bag buttons. Do not move MicroButtonAndBagsBar.
  Deps: ShadowUI:ApplyOuterChrome()
  Public: ShadowUI:UseOneBag(), ShadowUI:ApplyOneBag(),
          ShadowUI:MicroBarFrames(), ShadowUI:SkinMicroAndBags()
]]

local Addon = LibStub("AceAddon-3.0"):GetAddon("ShadowUI")
local BACKPACK_ICON = "Interface\\Buttons\\Button-Backpack-Up"

function Addon:UseOneBag()
  local get = self.GetCharDB
  if not get then
    return true
  end
  local char = get(self)
  return not char or char.useOneBag ~= false
end

local function canMoveBagBar()
  return not InCombatLockdown or not InCombatLockdown()
end

local function backpackTexture(backpack)
  local normal = backpack and backpack.GetNormalTexture and backpack:GetNormalTexture()
  if normal and normal.GetTexture then
    local tex = normal:GetTexture()
    if tex and tex ~= "" and not (issecretvalue and issecretvalue(tex)) then
      return tex
    end
  end
  return BACKPACK_ICON
end

local function toggleAllBags()
  if _G.ToggleAllBags then
    _G.ToggleAllBags()
    return
  end
  if _G.OpenAllBags then
    _G.OpenAllBags()
  end
end

local function ensureOneBag()
  if Addon.oneBagButton then
    return Addon.oneBagButton
  end
  local button = CreateFrame("Button", "ShadowUIOneBag", _G.UIParent)
  Addon.oneBagButton = button
  button:SetSize(37, 37)
  if button.RegisterForClicks then
    button:RegisterForClicks("AnyUp")
  end
  button:SetScript("OnClick", function()
    toggleAllBags()
  end)
  button:SetScript("OnEnter", function(self)
    local tip = _G.GameTooltip
    if not tip or not tip.SetOwner then
      return
    end
    tip:SetOwner(self, "ANCHOR_LEFT")
    if tip.SetText then
      tip:SetText("Bags")
    end
    if tip.Show then
      tip:Show()
    end
  end)
  button:SetScript("OnLeave", function()
    local tip = _G.GameTooltip
    if tip and tip.Hide then
      tip:Hide()
    end
  end)
  local icon = button:CreateTexture(nil, "ARTWORK")
  icon:SetAllPoints(button)
  button.icon = icon
  local highlight = button:CreateTexture(nil, "HIGHLIGHT")
  highlight:SetAllPoints(button)
  if highlight.SetTexture then
    highlight:SetTexture("Interface\\Buttons\\ButtonHilight-Square")
  end
  if highlight.SetBlendMode then
    highlight:SetBlendMode("ADD")
  end
  return button
end

local function placeOneBag(button)
  local backpack = _G.MainMenuBarBackpackButton
  button:ClearAllPoints()
  if backpack then
    button:SetPoint("TOPLEFT", backpack, "TOPLEFT", 0, 0)
    button:SetPoint("BOTTOMRIGHT", backpack, "BOTTOMRIGHT", 0, 0)
    if backpack.GetFrameLevel and button.SetFrameLevel then
      local level = backpack:GetFrameLevel()
      if level and level > 0 then
        button:SetFrameLevel(level + 2)
      end
    end
    return
  end
  local bar = _G.BagsBar
  if bar then
    button:SetPoint("BOTTOMRIGHT", bar, "BOTTOMRIGHT", 0, 0)
  end
end

local function paintOneBag(button)
  local icon = button.icon
  if icon and icon.SetTexture then
    icon:SetTexture(backpackTexture(_G.MainMenuBarBackpackButton))
  end
end

local function watchBagBar(bar)
  if bar._shadowUIOneBagWatch or not hooksecurefunc then
    return
  end
  bar._shadowUIOneBagWatch = true
  hooksecurefunc(bar, "Show", function(self)
    if Addon:UseOneBag() and canMoveBagBar() and self.Hide then
      self:Hide()
    end
  end)
end

function Addon:ApplyOneBag()
  local bar = _G.BagsBar
  if not bar or not CreateFrame then
    return
  end
  if not canMoveBagBar() then
    self.pendingApplyAll = true
    return
  end
  local button = ensureOneBag()
  placeOneBag(button)
  paintOneBag(button)
  if self:UseOneBag() then
    watchBagBar(bar)
    if bar.Hide then
      bar:Hide()
    end
    if button.Show then
      button:Show()
    end
    return
  end
  if button.Hide then
    button:Hide()
  end
  if bar.Show then
    bar:Show()
  end
end

function Addon:MicroBarFrames()
  local frames = {}
  local menu = _G.MicroMenuContainer or _G.MicroMenu
  if menu then
    frames[#frames + 1] = menu
  end
  if self:UseOneBag() and _G.BagsBar and self.oneBagButton then
    frames[#frames + 1] = self.oneBagButton
  elseif _G.BagsBar then
    frames[#frames + 1] = _G.BagsBar
  end
  if #frames == 0 and _G.MicroButtonAndBagsBar then
    frames[1] = _G.MicroButtonAndBagsBar
  end
  return frames
end

local function useShadow()
  local get = Addon.GetCharDB
  if not get then
    return true
  end
  local char = get(Addon)
  return not char or char.useShadowUIMenu ~= false
end

local function hideOuter(host)
  if host and host.shadowUIOuter and host.shadowUIOuter.Hide then
    host.shadowUIOuter:Hide()
  end
end

function Addon:SkinMicroAndBags()
  if self.ApplyOneBag then
    self:ApplyOneBag()
  end
  local frames = self:MicroBarFrames()
  if not useShadow() then
    for _, frame in ipairs(frames) do
      hideOuter(frame)
    end
  else
    for _, frame in ipairs(frames) do
      if self.ApplyOuterChrome then
        self:ApplyOuterChrome(frame, "square")
      end
    end
  end
  if self.ApplyMicroFade then
    self:ApplyMicroFade()
  end
end

if hooksecurefunc then
  hooksecurefunc("UpdateMicroButtons", function()
    Addon:SkinMicroAndBags()
  end)
end
