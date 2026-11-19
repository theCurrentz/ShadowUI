--[[
  Purpose: Anchor the Blizzard target spell bar when the account has a place.
           The drag preview is parented to UIParent so it shows with no target.
           OnShow is wrapped first: AdjustPosition calls
           ShouldAnchorSpellBarToAuraContainer on the parent, and UIParent
           does not have that method. After the drag, the bar is a child of
           the Target Frame again. Focus and the player cast bar stay put.
  Deps: ShadowUI:GetSettings(); optional ShadowUI:RelativeScreenAnchor()
  Public: ShadowUI:ApplyEnemyCastBar(), ShadowUI:ToggleEnemyCastBar(),
          ShadowUI:LockEnemyCastBar(), ShadowUI:ClearEnemyCastBar(),
          ShadowUI:SaveEnemyCastBar()
  Notes: TargetSpellBarMixin:AdjustPosition and Target_Spellbar_AdjustPosition
         run again on aura and target changes. A saved place skips that
         anchor. The replace is installed only while the account owns the
         bar. Target of Target calls AdjustPosition before it compares a
         secret health max, so an idle replace taints that compare.
         SetParent waits until combat ends. Fetched pitfall page
         https://wowforeverguides.com/addons/pitfalls (build 69913 notes;
         no cast-bar API there). Fetched UnitFrame.lua and TargetFrame.lua
         (forever): UnitFrameHealthBar_Update line 814, TargetOfTargetMixin
         :Update line 913.
]]

local Addon = LibStub("AceAddon-3.0"):GetAddon("ShadowUI")

local originals = {}
local hookedFor = {}
local replaced = {}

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

local function remember(owner, key)
  local orig = owner and owner[key]
  if type(orig) ~= "function" then
    return
  end
  if hookedFor[orig] then
    owner[key] = hookedFor[orig]
    replaced[#replaced + 1] = { owner, key }
    return
  end
  if originals[orig] and originals[orig] ~= orig then
    return
  end
  local function hooked(self, ...)
    if Addon:EnemyCastBarOwns(self) then
      Addon:ApplyEnemyCastBar(self)
      return
    end
    return orig(self, ...)
  end
  originals[hooked] = orig
  hookedFor[orig] = hooked
  owner[key] = hooked
  replaced[#replaced + 1] = { owner, key }
end

local function restoreAdjust()
  for i = #replaced, 1, -1 do
    local row = replaced[i]
    local owner, key = row[1], row[2]
    local current = owner[key]
    local orig = current and originals[current]
    if type(orig) == "function" then
      owner[key] = orig
    end
  end
  replaced = {}
end

function Addon:WatchEnemyCastBar()
  if _G.TargetSpellBarMixin then
    remember(_G.TargetSpellBarMixin, "AdjustPosition")
  end
  if type(_G.Target_Spellbar_AdjustPosition) == "function" then
    remember(_G, "Target_Spellbar_AdjustPosition")
  end
  local bar = enemyBar()
  if bar and type(bar.AdjustPosition) == "function" then
    remember(bar, "AdjustPosition")
  end
end

local function blizzardAdjust(frame)
  local current = frame.AdjustPosition
  local orig = current and originals[current]
  if type(orig) == "function" and orig ~= current then
    orig(frame)
    return
  end
  local globalHook = _G.Target_Spellbar_AdjustPosition
  orig = globalHook and originals[globalHook]
  if type(orig) == "function" and orig ~= globalHook then
    orig(frame)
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

local function detach(frame)
  if inCombat() or not frame.SetParent or not frame.GetParent or not _G.UIParent then
    return
  end
  if frame:GetParent() ~= _G.UIParent then
    frame:SetParent(_G.UIParent)
  end
end

local function anchor(frame, spec, markParked)
  if frame.ClearAllPoints then
    frame:ClearAllPoints()
  end
  if frame.SetPoint then
    frame:SetPoint(spec.point, _G.UIParent, spec.relativePoint or spec.point, spec.x, spec.y)
  end
  if markParked ~= false then
    frame._shadowUIEnemyParked = true
  end
end

local function park(frame, spec)
  if inCombat() and frame.IsProtected and frame:IsProtected() then
    Addon.pendingApplyAll = true
    return
  end
  restoreParent(frame)
  anchor(frame, spec, true)
end

local function parentCanAdjust(frame)
  local parent = frame.GetParent and frame:GetParent()
  return parent and type(parent.ShouldAnchorSpellBarToAuraContainer) == "function"
end

local function guardShow(frame)
  if frame._shadowUIShowGuard or not frame.GetScript or not frame.SetScript then
    return
  end
  frame._shadowUIShowGuard = true
  local orig = frame:GetScript("OnShow")
  frame:SetScript("OnShow", function(self)
    if Addon._enemyCastUnlocked or not parentCanAdjust(self) then
      return
    end
    if orig then
      orig(self)
    end
    local spec = Addon:EnemyCastBarSpec()
    if spec and Addon:EnemyCastBarOwns(self) then
      anchor(self, spec, true)
    end
  end)
end

local function watchShow(frame)
  if frame._shadowUIShowHook or not hooksecurefunc or not frame.Show then
    return
  end
  frame._shadowUIShowHook = true
  hooksecurefunc(frame, "Show", function(self)
    if Addon._enemyCastUnlocked then
      return
    end
    local spec = Addon:EnemyCastBarSpec()
    if spec and Addon:EnemyCastBarOwns(self) then
      park(self, spec)
    end
  end)
end

local function paintPreview(frame)
  if frame.StopAnimating then
    frame:StopAnimating()
  end
  if frame.FadeOutAnim and frame.FadeOutAnim.Stop then
    frame.FadeOutAnim:Stop()
  end
  if frame.HoldFadeOutAnim and frame.HoldFadeOutAnim.Stop then
    frame.HoldFadeOutAnim:Stop()
  end
  if frame.SetAlpha then
    frame:SetAlpha(1)
  end
  if frame.SetStatusBarColor then
    frame:SetStatusBarColor(1, 0.7, 0, 1)
  end
  local width = frame.GetWidth and frame:GetWidth()
  if frame.SetSize and (type(width) ~= "number" or width < 20) and not secret(width) then
    frame:SetSize(150, 14)
  end
  if frame.GetFrameStrata and frame.SetFrameStrata and not frame._shadowUIOldStrata then
    frame._shadowUIOldStrata = frame:GetFrameStrata()
  end
  if frame.SetFrameStrata then
    frame:SetFrameStrata("HIGH")
  end
end

local function restorePreview(frame)
  if frame._shadowUIOldStrata and frame.SetFrameStrata then
    frame:SetFrameStrata(frame._shadowUIOldStrata)
  end
  frame._shadowUIOldStrata = nil
end

local function barText(frame)
  if frame.Text then
    return frame.Text
  end
  local name = frame.GetName and frame:GetName()
  if name then
    return _G[name .. "Text"]
  end
end

local function holdShow(frame)
  if frame._shadowUIHoldHook or not hooksecurefunc or not frame.Hide then
    return
  end
  frame._shadowUIHoldHook = true
  hooksecurefunc(frame, "Hide", function(self)
    if not Addon._enemyCastUnlocked or self ~= enemyBar() or self._shadowUIReshow then
      return
    end
    self._shadowUIReshow = true
    self:Show()
    self._shadowUIReshow = nil
  end)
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
    local host = enemyBar()
    if not host or inCombat() or not host.StartMoving then
      return
    end
    if host.SetMovable then
      host:SetMovable(true)
    end
    host:StartMoving()
  end)
  frame:SetScript("OnDragStop", function()
    local host = enemyBar()
    if not host then
      return
    end
    if host.StopMovingOrSizing then
      host:StopMovingOrSizing()
    end
    Addon:SaveEnemyCastBar(host)
    Addon:ApplyEnemyCastBar(host)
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
  holdShow(frame)
  guardShow(frame)
  watchShow(frame)
  detach(frame)
  local spec = Addon:EnemyCastBarSpec()
  anchor(frame, spec or PREVIEW, spec ~= nil)
  paintPreview(frame)
  if frame.Show then
    frame:Show()
  end
  if frame.SetMinMaxValues then
    frame:SetMinMaxValues(0, 1)
  end
  if frame.SetValue then
    frame:SetValue(1)
  end
  local text = barText(frame)
  if text and text.SetText and not frame._shadowUICastLabel then
    frame._shadowUICastLabel = true
    text:SetText("Enemy cast")
  end
  showMover(frame)
end

local function clearPreview(frame)
  if not frame then
    return
  end
  hideMover()
  if frame._shadowUICastLabel then
    local text = barText(frame)
    if text and text.SetText then
      text:SetText("")
    end
    frame._shadowUICastLabel = nil
  end
  if frame.StopMovingOrSizing then
    pcall(frame.StopMovingOrSizing, frame)
  end
  restorePreview(frame)
  restoreParent(frame)
  if not Addon:EnemyCastBarSpec() then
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
    if owns then
      Addon:WatchEnemyCastBar()
    end
    if not frame then
      if not owns then
        restoreAdjust()
      end
      return
    end
    if owns then
      watchShow(frame)
      if spec then
        park(frame, spec)
      end
      if Addon._enemyCastUnlocked then
        present(frame)
      end
      return
    end
    if frame._shadowUIEnemyParked then
      release(frame)
    end
    restoreAdjust()
  end)
  self._enemyCastApplying = nil
  if not ok then
    error(err, 0)
  end
end

function Addon:SaveEnemyCastBar(frame)
  if not frame or not frame.GetLeft or not frame.GetBottom then
    return
  end
  local left, bottom = frame:GetLeft(), frame:GetBottom()
  if left == nil or bottom == nil or secret(left) or secret(bottom) then
    return
  end
  local width = frame.GetWidth and frame:GetWidth() or 0
  local height = frame.GetHeight and frame:GetHeight() or 0
  if secret(width) or secret(height) then
    return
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
end

function Addon:LockEnemyCastBar()
  if not self._enemyCastUnlocked then
    return
  end
  self._enemyCastUnlocked = nil
  clearPreview(enemyBar())
  self:ApplyEnemyCastBar()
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
  if not enemyBar() then
    self:Print("The enemy cast bar is not available.")
    return
  end
  self._enemyCastUnlocked = true
  self:ApplyEnemyCastBar()
  self:Print("Drag the enemy cast bar. /shadowui cast locks it.")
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
  if frame and frame._shadowUIEnemyParked then
    release(frame)
  end
  restoreAdjust()
end
