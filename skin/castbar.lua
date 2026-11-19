--[[
  Purpose: Anchor the Blizzard target spell bar when the account has a place.
           The drag plate is its own frame on UIParent, in the middle, above
           the other UI, so it shows with no target.            A drop saves that place
           and hides the plate. The spell bar stays a child of the Target Frame.
           While a place is saved, OnShow is cleared and TargetFrame.spellbar
           is unset, so a cast and Target of Target do not move it back.
           AdjustPosition itself stays in place. It calls
           ShouldAnchorSpellBarToAuraContainer on the parent
           (forever TargetFrame.lua:831). UIParent has no such method.
  Deps: ShadowUI:GetSettings(); optional ShadowUI:RelativeScreenAnchor()
  Public: ShadowUI:ApplyEnemyCastBar(), ShadowUI:KeepEnemyCastBar(),
          ShadowUI:ToggleEnemyCastBar(), ShadowUI:LockEnemyCastBar(),
          ShadowUI:ClearEnemyCastBar(), ShadowUI:SaveEnemyCastBar()
  Notes: Target of Target calls AdjustPosition, then compares a secret
         health max (forever UnitFrame.lua:814, TargetFrame.lua:918).
         A replaced AdjustPosition taints that compare. Blizzard
         AdjustPosition stays in place. A later frame puts the saved
         anchor back. SetParent waits until combat ends. Fetched
         https://wowforeverguides.com/addons/pitfalls (no cast-bar API
         there), https://warcraft.wiki.gg/wiki/Secret_Values, and
         https://github.com/Gethe/wow-ui-source/blob/forever/Interface/AddOns/Blizzard_UnitFrame/Mainline/TargetFrame.lua.
         GetEffectiveScale is SecretReturnsForAspect Scale
         (SimpleRegionAPIDocumentation.lua). A secret scale is not used.
]]

local Addon = LibStub("AceAddon-3.0"):GetAddon("ShadowUI")

local keeper

local function enemyBar()
  local bar = _G.TargetFrameSpellBar
  if bar then
    return bar
  end
  local target = _G.TargetFrame
  if target and target.spellbar and not target.spellbar.boss then
    return target.spellbar
  end
end

local function inCombat()
  return InCombatLockdown and InCombatLockdown()
end

local function secret(value)
  return issecretvalue and issecretvalue(value)
end

function Addon:EnemyCastBarSpec()
  local store = self.GetSettings and self:GetSettings()
  local row = store and store.enemyCastBar
  if type(row) ~= "table" or type(row.point) ~= "string" then
    return nil
  end
  if type(row.x) ~= "number" or type(row.y) ~= "number" then
    return nil
  end
  return row
end

function Addon:EnemyCastBarOwns(frame)
  if not frame or frame ~= enemyBar() then
    return false
  end
  if self._enemyCastUnlocked then
    return true
  end
  return self:EnemyCastBarSpec() ~= nil
end

local function blizzardAdjust(frame)
  if frame and frame.AdjustPosition then
    frame:AdjustPosition()
  end
end

local PREVIEW = { point = "CENTER", relativePoint = "CENTER", x = 0, y = 0 }

local function restoreParent(frame)
  local target = _G.TargetFrame
  if not target or not frame.SetParent or not frame.GetParent then
    return
  end
  if frame:GetParent() ~= target and not inCombat() then
    frame:SetParent(target)
  end
end

-- SetPoint offsets are in the frame's effective scale. The plate is measured
-- in UIParent's scale. A Target Frame scale other than that scale would
-- draw the same numbers in the wrong place.
local function plainScale(frame)
  if not frame or not frame.GetEffectiveScale then
    return nil
  end
  local scale = frame:GetEffectiveScale()
  if secret(scale) or type(scale) ~= "number" or scale == 0 then
    return nil
  end
  return scale
end

local function anchor(frame, spec, markParked)
  local x, y = spec.x, spec.y
  local ui = plainScale(_G.UIParent)
  local mine = plainScale(frame)
  if ui and mine then
    x = x * ui / mine
    y = y * ui / mine
  end
  if frame.ClearAllPoints then
    frame:ClearAllPoints()
  end
  if frame.SetPoint then
    frame:SetPoint(spec.point, _G.UIParent, spec.relativePoint or spec.point, x, y)
  end
  if markParked ~= false then
    frame._shadowUIEnemyParked = true
  end
end

-- Show runs AdjustPosition, and Target of Target calls it through
-- TargetFrame.spellbar. Both can SetPoint during combat, when this
-- addon cannot put the saved place back. Skip those calls. The method
-- stays on the frame so a direct call is unchanged.
local function holdPlace(frame)
  local target = _G.TargetFrame
  if target and target.spellbar == frame then
    target._shadowUISpellbar = frame
    target.spellbar = nil
  end
  if not frame or frame._shadowUIShowQuiet or not frame.SetScript then
    return
  end
  if frame.GetScript then
    frame._shadowUIShowOrig = frame:GetScript("OnShow")
  end
  frame._shadowUIShowQuiet = true
  frame:SetScript("OnShow", nil)
end

local function releasePlace(frame)
  local target = _G.TargetFrame
  if target and target._shadowUISpellbar and target.spellbar == nil then
    target.spellbar = target._shadowUISpellbar
  end
  if target then
    target._shadowUISpellbar = nil
  end
  if not frame or not frame._shadowUIShowQuiet or not frame.SetScript then
    return
  end
  frame:SetScript("OnShow", frame._shadowUIShowOrig)
  frame._shadowUIShowQuiet = nil
  frame._shadowUIShowOrig = nil
end

local function park(frame, spec)
  if inCombat() and frame.IsProtected and frame:IsProtected() then
    Addon.pendingApplyAll = true
    return
  end
  restoreParent(frame)
  anchor(frame, spec, true)
  holdPlace(frame)
end

-- Blizzard AdjustPosition runs during Target of Target update, before
-- the secret health compare. Do not replace it. Put the saved place
-- back on a later frame.
function Addon:KeepEnemyCastBar()
  if self._enemyCastUnlocked then
    return
  end
  local spec = self:EnemyCastBarSpec()
  local frame = enemyBar()
  if not spec or not frame then
    if keeper and keeper.SetScript then
      keeper:SetScript("OnUpdate", nil)
    end
    return
  end
  park(frame, spec)
end

local function startKeeper()
  if not CreateFrame then
    Addon:KeepEnemyCastBar()
    return
  end
  if not keeper then
    keeper = CreateFrame("Frame", "ShadowUIEnemyCastKeeper")
  end
  if not keeper.SetScript then
    Addon:KeepEnemyCastBar()
    return
  end
  if keeper.GetScript and keeper:GetScript("OnUpdate") then
    return
  end
  keeper:SetScript("OnUpdate", function()
    Addon:KeepEnemyCastBar()
  end)
end

local function stopKeeper()
  if keeper and keeper.SetScript then
    keeper:SetScript("OnUpdate", nil)
  end
end

local PLATE_BACKDROP = {
  bgFile = "Interface\\Buttons\\WHITE8X8",
  edgeFile = "Interface\\Buttons\\WHITE8X8",
  edgeSize = 1,
}

-- The Blizzard target spell bar has no fill until a cast starts, and a saved
-- place can sit under the action bars. The drag plate is its own frame.
local function paintPlate(frame)
  if frame.SetSize then
    frame:SetSize(208, 22)
  end
  if frame.SetFrameStrata then
    frame:SetFrameStrata("FULLSCREEN_DIALOG")
  end
  if frame.SetFrameLevel then
    frame:SetFrameLevel(600)
  end
  if frame.SetBackdrop then
    frame:SetBackdrop(PLATE_BACKDROP)
    frame:SetBackdropColor(1, 0.7, 0, 0.95)
    frame:SetBackdropBorderColor(1, 0.92, 0.45, 1)
  end
  if frame.SetMovable then
    frame:SetMovable(true)
  end
  if frame.EnableMouse then
    frame:EnableMouse(true)
  end
  if frame.RegisterForDrag then
    frame:RegisterForDrag("LeftButton")
  end
  if frame.SetClampedToScreen then
    frame:SetClampedToScreen(true)
  end
  local bg = frame._shadowUIFill
  if not bg and frame.CreateTexture then
    bg = frame:CreateTexture(nil, "BACKGROUND")
    frame._shadowUIFill = bg
  end
  if bg then
    if bg.SetAllPoints then
      bg:SetAllPoints()
    end
    if bg.SetColorTexture then
      bg:SetColorTexture(1, 0.7, 0, 0.95)
    end
  end
  local text = frame._shadowUILabel
  if not text and frame.CreateFontString then
    local ok, made = pcall(frame.CreateFontString, frame, nil, "OVERLAY", "GameFontHighlightSmall")
    if ok then
      text = made
    end
    frame._shadowUILabel = text
  end
  if text and text.SetText then
    if text.SetPoint then
      text:ClearAllPoints()
      text:SetPoint("CENTER")
    end
    if text.SetTextColor then
      text:SetTextColor(1, 1, 1, 1)
    end
    text:SetText("Enemy cast")
    if text.Show then
      text:Show()
    end
  end
  frame.label = "Enemy cast"
  if frame._shadowUIDrag or not frame.SetScript then
    return
  end
  frame._shadowUIDrag = true
  frame:SetScript("OnDragStart", function(self)
    if inCombat() or not self.StartMoving then
      return
    end
    if self.SetMovable then
      self:SetMovable(true)
    end
    self:StartMoving()
  end)
  frame:SetScript("OnDragStop", function()
    Addon:LockEnemyCastBar()
  end)
end

local function previewBar()
  local frame = _G.ShadowUIEnemyCastBarPreview
  if not frame and CreateFrame then
    local ok, made = pcall(CreateFrame, "Frame", "ShadowUIEnemyCastBarPreview", _G.UIParent, "BackdropTemplate")
    if ok then
      frame = made
    end
    if not frame then
      frame = CreateFrame("Frame", "ShadowUIEnemyCastBarPreview", _G.UIParent)
    end
  end
  if frame then
    paintPlate(frame)
  end
  return frame
end

local function dragHost()
  if Addon._enemyCastUnlocked then
    return previewBar()
  end
  return enemyBar()
end

local function mover()
  local frame = _G.ShadowUIEnemyCastBarMover
  if frame or not CreateFrame then
    return frame
  end
  frame = CreateFrame("Frame", "ShadowUIEnemyCastBarMover", _G.UIParent)
  frame:SetFrameStrata("HIGH")
  frame:EnableMouse(true)
  frame:RegisterForDrag("LeftButton")
  frame:SetScript("OnDragStart", function()
    local host = dragHost()
    if not host or inCombat() or not host.StartMoving then
      return
    end
    if host.SetMovable then
      host:SetMovable(true)
    end
    host:StartMoving()
  end)
  frame:SetScript("OnDragStop", function()
    Addon:LockEnemyCastBar()
  end)
  return frame
end

local function showMover(frame)
  local handle = mover()
  if not handle then
    return
  end
  handle:SetParent(frame)
  if handle.ClearAllPoints then
    handle:ClearAllPoints()
  end
  if handle.SetAllPoints then
    handle:SetAllPoints(frame)
  end
  handle:Show()
end

local function hideMover()
  local handle = _G.ShadowUIEnemyCastBarMover
  if not handle then
    return
  end
  handle:Hide()
  if handle.SetParent and _G.UIParent then
    handle:SetParent(_G.UIParent)
  end
end

local function present(frame)
  -- AdjustPosition calls a parent method TargetFrame has and UIParent does not.
  -- The spell bar stays on the Target Frame. The plate is the drag target.
  if frame then
    restoreParent(frame)
  end
  local preview = previewBar()
  if not preview then
    return
  end
  local spec = Addon:EnemyCastBarSpec()
  if Addon._enemyCastCenter then
    spec = nil
  end
  anchor(preview, spec or PREVIEW, false)
  if preview.SetAlpha then
    preview:SetAlpha(1)
  end
  if preview.Show then
    preview:Show()
  end
  if preview.Raise then
    preview:Raise()
  end
  showMover(preview)
end

local function hidePreview()
  local preview = _G.ShadowUIEnemyCastBarPreview
  if preview then
    if preview.StopMovingOrSizing then
      pcall(preview.StopMovingOrSizing, preview)
    end
    if preview.Hide then
      preview:Hide()
    end
  end
  hideMover()
end

local function clearPreview(frame)
  hidePreview()
  if not frame then
    return
  end
  if frame.StopMovingOrSizing then
    pcall(frame.StopMovingOrSizing, frame)
  end
  restoreParent(frame)
  if not Addon:EnemyCastBarSpec() then
    releasePlace(frame)
    blizzardAdjust(frame)
    frame._shadowUIEnemyParked = nil
  end
  if not frame.casting and not frame.channeling and frame.Hide then
    frame:Hide()
  end
end

local function release(frame)
  if inCombat() then
    Addon.pendingApplyAll = true
    return
  end
  local target = _G.TargetFrame
  if target and frame.SetParent and frame.GetParent and frame:GetParent() ~= target then
    frame:SetParent(target)
  end
  releasePlace(frame)
  blizzardAdjust(frame)
  frame._shadowUIEnemyParked = nil
end

function Addon:ApplyEnemyCastBar(frame)
  if self._enemyCastApplying then
    return
  end
  self._enemyCastApplying = true
  local ok, err = pcall(function()
    frame = frame or enemyBar()
    local spec = Addon:EnemyCastBarSpec()
    local owns = Addon._enemyCastUnlocked or spec
    if not frame then
      if Addon._enemyCastUnlocked then
        present(nil)
      elseif not owns then
        stopKeeper()
      end
      return
    end
    if owns then
      if spec and not Addon._enemyCastUnlocked then
        park(frame, spec)
        startKeeper()
      else
        stopKeeper()
      end
      if Addon._enemyCastUnlocked then
        present(frame)
      end
      return
    end
    stopKeeper()
    if frame._shadowUIEnemyParked then
      release(frame)
    end
  end)
  self._enemyCastApplying = nil
  if not ok then
    error(err, 0)
  end
end

function Addon:SaveEnemyCastBar(frame)
  if not frame then
    return false
  end
  -- StopMoving writes this anchor immediately. GetLeft can still be the
  -- previous rect until the next layout, which saved the wrong place.
  -- Fetched https://warcraft.wiki.gg/wiki/API_ScriptRegion_GetPoint
  -- (ConstSecretAccessor, SecretWhenAnchoringSecret, AllowedWhenUntainted).
  if frame.GetPoint then
    local ok, point, relative, relativePoint, x, y = pcall(frame.GetPoint, frame, 1)
    if ok and type(point) == "string" and (not relative or relative == _G.UIParent)
        and type(x) == "number" and type(y) == "number"
        and not secret(x) and not secret(y) then
      local store = self:GetSettings()
      store.enemyCastBar = {
        point = point,
        relativePoint = type(relativePoint) == "string" and relativePoint or point,
        x = x,
        y = y,
      }
      store.settingsMigrated = true
      return true
    end
  end
  if not frame.GetLeft or not frame.GetBottom then
    return false
  end
  local left, bottom = frame:GetLeft(), frame:GetBottom()
  if left == nil or bottom == nil or secret(left) or secret(bottom) then
    return false
  end
  local width = frame.GetWidth and frame:GetWidth() or 0
  local height = frame.GetHeight and frame:GetHeight() or 0
  if secret(width) or secret(height) then
    return false
  end
  local screenW = _G.UIParent and _G.UIParent.GetWidth and _G.UIParent:GetWidth()
  local screenH = _G.UIParent and _G.UIParent.GetHeight and _G.UIParent:GetHeight()
  local point, x, y = "BOTTOMLEFT", left, bottom
  if self.RelativeScreenAnchor then
    point, x, y = self:RelativeScreenAnchor(left, bottom, width, height, screenW, screenH)
  end
  local store = self:GetSettings()
  store.enemyCastBar = {
    point = point,
    relativePoint = point,
    x = x,
    y = y,
  }
  store.settingsMigrated = true
  return true
end

function Addon:LockEnemyCastBar()
  if not self._enemyCastUnlocked then
    return
  end
  local preview = _G.ShadowUIEnemyCastBarPreview
  if preview and preview.StopMovingOrSizing then
    pcall(preview.StopMovingOrSizing, preview)
  end
  local saved = false
  if preview then
    saved = self:SaveEnemyCastBar(preview) and true or false
  end
  self._enemyCastUnlocked = nil
  clearPreview(enemyBar())
  self:ApplyEnemyCastBar()
  if saved then
    self:Print("Enemy cast bar saved.")
  end
end

function Addon:ToggleEnemyCastBar()
  if self._enemyCastUnlocked then
    self:LockEnemyCastBar()
    return
  end
  if inCombat() then
    self:Print("Cannot move the enemy cast bar in combat.")
    return
  end
  if not enemyBar() and not CreateFrame then
    self:Print("The enemy cast bar is not available.")
    return
  end
  self._enemyCastUnlocked = true
  self._enemyCastCenter = true
  self:ApplyEnemyCastBar()
  self._enemyCastCenter = nil
  self:Print("Drag the enemy cast bar. It saves where you drop it.")
end

function Addon:ClearEnemyCastBar()
  local store = self.GetSettings and self:GetSettings()
  if store then
    store.enemyCastBar = nil
    store.settingsMigrated = true
  end
  self._enemyCastUnlocked = nil
  local frame = enemyBar()
  clearPreview(frame)
  stopKeeper()
  if frame and frame._shadowUIEnemyParked then
    release(frame)
  end
end
