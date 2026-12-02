--[[
  Purpose: Fixed-slot bars for stance pages and action bars 9–12.
           Each button keeps one action slot. A stance change does not
           move it. Do not Hide or SetAttribute a Blizzard action host.
           Do not read the slot from the client. Register the button
           so the client paints the icon and the cooldown.
  Deps: ShadowUI:CreateBar(), ShadowUI:UpdateBarLayout(), ShadowUI:FirstActionSlot(),
        ShadowUI:SkinBarButton(), ShadowUI:LockBarButton()
  Public: ShadowUI:OwnedBarPlan(), ShadowUI:ApplyOwnedBars(),
          ShadowUI:CreateOwnedSlotButton()
]]

local Addon = LibStub("AceAddon-3.0"):GetAddon("ShadowUI")

local STANCE_BARS = {
  WARRIOR = { "bar7", "bar8", "bar9" },
  DRUID = { "bar7", "bar8", "bar9" },
  ROGUE = { "bar7" },
}
local EXTRA_BARS = { "bar9", "bar10", "bar11", "bar12" }

local function settingOn(self, key)
  local settings = self.GetSettings and self:GetSettings()
  if type(settings) ~= "table" or settings[key] == nil then
    return true
  end
  return settings[key] and true or false
end

local function copyCfg(cfg)
  local out = {}
  if type(cfg) == "table" then
    for key, value in pairs(cfg) do
      out[key] = value
    end
  end
  out.enabled = true
  out.buttons = out.buttons or 12
  out.columns = out.columns or out.buttons
  return out
end

function Addon:OwnedBarPlan(cfg, classFile)
  local layout = cfg and cfg.layout or {}
  local plan = {}
  if settingOn(self, "showBars9to12") then
    for _, id in ipairs(EXTRA_BARS) do
      plan[id] = copyCfg(layout[id])
    end
  end
  if settingOn(self, "staticClassBars") then
    classFile = classFile or (self.GetPlayerClass and self:GetPlayerClass())
    for _, id in ipairs(STANCE_BARS[classFile] or {}) do
      plan[id] = copyCfg(layout[id])
    end
  end
  return plan
end

function Addon:CreateOwnedSlotButton(parent, slot)
  if type(slot) ~= "number" or not CreateFrame then
    return nil
  end
  local name = "ShadowUIActionButton" .. slot
  local button = _G[name]
  if not button then
    button = CreateFrame("CheckButton", name, parent, "SecureActionButtonTemplate")
  elseif button.SetParent and parent then
    button:SetParent(parent)
  end
  if not button then
    return nil
  end
  button.ownedSlot = slot
  if button.SetAttribute then
    button:SetAttribute("type", "action")
    button:SetAttribute("action", slot)
    button:SetAttribute("typerelease", "actionrelease")
    button:SetAttribute("useOnKeyDown", true)
  end
  if button.RegisterForClicks then
    pcall(button.RegisterForClicks, button, "AnyDown", "AnyUp")
  end
  if not button.icon and button.CreateTexture then
    local icon = button:CreateTexture(nil, "BACKGROUND")
    if icon.SetAllPoints then
      icon:SetAllPoints(button)
    end
    button.icon = icon
  end
  if not button.cooldown and CreateFrame then
    local ok, cooldown = pcall(CreateFrame, "Cooldown", name .. "Cooldown", button, "CooldownFrameTemplate")
    if ok then
      button.cooldown = cooldown
      if cooldown.SetAllPoints then
        cooldown:SetAllPoints(button)
      end
    end
  end
  local register = _G.C_ActionBar and _G.C_ActionBar.RegisterActionUIButton
  if register and button.cooldown then
    register(button, slot, button.cooldown)
  end
  if self.LockBarButton then
    self:LockBarButton(button)
  end
  if self.HookButtonForKeybinds then
    self:HookButtonForKeybinds(button)
  end
  if self.HookButtonForSlotShift then
    self:HookButtonForSlotShift(button)
  end
  if self.SkinBarButton then
    pcall(self.SkinBarButton, self, button)
  end
  return button
end

local function ensureBar(self, id, barCfg)
  self.bars = self.bars or {}
  local bar = self.bars[id]
  if not bar and self.CreateBar then
    bar = self:CreateBar(id, barCfg)
    self.bars[id] = bar
  end
  if not bar then
    return nil
  end
  bar.ownedSlotBar = true
  bar.barId = id
  bar.configEnabled = true
  local first = self.FirstActionSlot and self:FirstActionSlot(id, barCfg) or nil
  local count = barCfg.buttons or 12
  bar.buttons = bar.buttons or {}
  for i = 1, count do
    local slot = first and (first + i - 1) or i
    local button = bar.buttons[i]
    if not button or button.ownedSlot ~= slot then
      bar.buttons[i] = self:CreateOwnedSlotButton(bar, slot)
    end
  end
  if self.UpdateBarLayout then
    self:UpdateBarLayout(bar, barCfg)
  end
  if bar.Show then
    bar:Show()
  end
  return bar
end

function Addon:ApplyOwnedBars(cfg)
  if InCombatLockdown and InCombatLockdown() then
    self.pendingApplyAll = true
    return
  end
  local plan = self:OwnedBarPlan(cfg)
  self.bars = self.bars or {}
  local keep = {}
  for id, barCfg in pairs(plan) do
    keep[id] = true
    ensureBar(self, id, barCfg)
  end
  for id, bar in pairs(self.bars) do
    if bar.ownedSlotBar and not keep[id] and bar.Hide then
      bar:Hide()
    end
  end
end
