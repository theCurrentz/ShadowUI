--[[
  Purpose: Leave the Blizzard micro menu in place and shadow its border.
           One Bag hides BagsBar and shows one bag icon on the backpack.
           A click opens every bag. Do not Hide, SetAlpha, or HookScript
           the protected bag buttons. Do not move MicroButtonAndBagsBar.
  Deps: ShadowUI:ApplyLortiShadow()
  Public: ShadowUI:UseOneBag(), ShadowUI:ApplyOneBag(),
          ShadowUI:MicroBarFrames(), ShadowUI:SkinMicroAndBags()
]]

local Addon = LibStub("AceAddon-3.0"):GetAddon("ShadowUI")
local BAG_ICON = "Interface\\Icons\\INV_Misc_Bag_08"
local BAG_CROP = 0.08

function Addon:UseOneBag()
  local get = self.GetSettings
  if not get then
    return true
  end
  local char = get(self)
  return not char or char.useOneBag ~= false
end

local function canMoveBagBar()
  return not InCombatLockdown or not InCombatLockdown()
end

local function isSecret(value)
  return issecretvalue and issecretvalue(value)
end

-- The backpack normal texture is the bag-bar slot frame. On Forever that
-- frame shows more than one pouch, so the button uses the bag picture.
local function artFrom(region)
  if not region then
    return nil
  end
  if region.GetAtlas then
    local atlas = region:GetAtlas()
    if type(atlas) == "string" and atlas ~= "" and not isSecret(atlas) then
      return { atlas = atlas }
    end
  end
  if not region.GetTexture then
    return nil
  end
  local tex = region:GetTexture()
  if not tex or tex == "" or isSecret(tex) then
    return nil
  end
  local coords
  if region.GetTexCoord then
    coords = { region:GetTexCoord() }
    if #coords < 4 then
      coords = nil
    end
  end
  return { texture = tex, coords = coords }
end

local function isBagPicture(art)
  if not art then
    return false
  end
  if art.atlas then
    local name = art.atlas:lower()
    return name:find("bag", 1, true) and not name:find("border", 1, true)
  end
  if type(art.texture) == "number" then
    return true
  end
  if type(art.texture) ~= "string" then
    return false
  end
  local path = art.texture:lower()
  return path:find("inv_", 1, true) ~= nil
    or path:find("\\icons\\", 1, true) ~= nil
    or path:find("/icons/", 1, true) ~= nil
end

local function bagPicture(backpack)
  if not backpack then
    return nil
  end
  local icon = backpack.icon or backpack.Icon or _G.MainMenuBarBackpackButtonIconTexture
  local art = artFrom(icon)
  if isBagPicture(art) then
    return art
  end
  return nil
end

local function setCoords(icon, coords)
  if not icon.SetTexCoord or not coords then
    return
  end
  if #coords >= 8 then
    icon:SetTexCoord(coords[1], coords[2], coords[3], coords[4], coords[5], coords[6], coords[7], coords[8])
    return
  end
  icon:SetTexCoord(coords[1], coords[2], coords[3], coords[4])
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
  if not icon then
    return
  end
  local art = bagPicture(_G.MainMenuBarBackpackButton)
  if art and art.atlas and icon.SetAtlas then
    icon:SetAtlas(art.atlas)
    return
  end
  if art and art.texture and icon.SetTexture then
    icon:SetTexture(art.texture)
    setCoords(icon, art.coords)
    return
  end
  if icon.SetAtlas then
    local ok = pcall(icon.SetAtlas, icon, "bag-main")
    if ok and icon.GetAtlas and icon:GetAtlas() == "bag-main" then
      return
    end
  end
  if icon.SetTexture then
    icon:SetTexture(BAG_ICON)
  end
  if icon.SetTexCoord then
    icon:SetTexCoord(BAG_CROP, 1 - BAG_CROP, BAG_CROP, 1 - BAG_CROP)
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
  local get = Addon.GetSettings
  if not get then
    return true
  end
  local char = get(Addon)
  return not char or char.useShadowUIMenu ~= false
end

local function hideOuter(host)
  if not host then
    return
  end
  if host.shadowUIOuter and host.shadowUIOuter.Hide then
    host.shadowUIOuter:Hide()
  end
  if host.shadowUILortiShadow and host.shadowUILortiShadow.Hide then
    host.shadowUILortiShadow:Hide()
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
      if self.ApplyLortiShadow then
        self:ApplyLortiShadow(frame, 4, 5)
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
