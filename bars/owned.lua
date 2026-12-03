--[[
  Purpose: Fixed-slot bars for stance pages and action bars 9–12.
           Each button keeps one action slot. A stance change does not
           move it. Do not Hide or SetAttribute a Blizzard action host.
           A drag onto the button places the cursor action in that slot.
           C_ActionBar.HasAction tells an empty slot from a filled one.
           The client paints the cooldown.
  Deps: ShadowUI:CreateBar(), ShadowUI:UpdateBarLayout(), ShadowUI:FirstActionSlot(),
        ShadowUI:SkinBarButton(), ShadowUI:LockBarButton()
  Public: ShadowUI:OwnedBarPlan(), ShadowUI:ApplyOwnedBars(),
          ShadowUI:CreateOwnedSlotButton(), ShadowUI:NormalizeOwnedBarLayout(),
          ShadowUI:OwnedSlotIsFilled(), ShadowUI:PlaceOwnedSlot(),
          ShadowUI:ShowOwnedBarSettings()
]]

local Addon = LibStub("AceAddon-3.0"):GetAddon("ShadowUI")

local STANCE_BARS = {
  WARRIOR = { "bar7", "bar8", "bar9" },
  DRUID = { "bar7", "bar8", "bar9" },
  ROGUE = { "bar7" },
}
local EXTRA_BARS = { "bar9", "bar10", "bar11", "bar12" }
local VISIBLE = { Always = true, InCombat = true, OutOfCombat = true, Hidden = true }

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
  return out
end

local function clamp(value, low, high)
  if value < low then
    return low
  end
  if value > high then
    return high
  end
  return value
end

local function secret(value)
  return type(issecretvalue) == "function" and issecretvalue(value)
end

function Addon:NormalizeOwnedBarLayout(cfg)
  cfg = cfg or {}
  local icons = math.floor(tonumber(cfg.buttons) or 12)
  icons = clamp(icons, 6, 12)
  local orientation = cfg.orientation == "VERTICAL" and "VERTICAL" or "HORIZONTAL"
  local columns = math.floor(tonumber(cfg.columns) or icons)
  columns = clamp(columns, 1, icons)
  local span
  if type(cfg.rows) == "number" then
    span = clamp(math.floor(cfg.rows), 1, 4)
    if orientation == "VERTICAL" then
      columns = span
    else
      columns = math.max(1, math.ceil(icons / span))
    end
  else
    span = math.max(1, math.ceil(icons / columns))
  end
  local out = copyCfg(cfg)
  out.enabled = true
  out.buttons = icons
  out.columns = columns
  out.rows = span
  out.orientation = orientation
  out.visible = VISIBLE[cfg.visible] and cfg.visible or "Always"
  out.alwaysShowButtons = cfg.alwaysShowButtons == true
  if type(cfg.iconSize) == "number" then
    local pct = math.floor(cfg.iconSize / 10 + 0.5) * 10
    pct = clamp(pct, 50, 200)
    out.iconSize = pct
    out.buttonSize = 36 * pct / 100
  end
  if type(cfg.iconPadding) == "number" then
    local pad = clamp(math.floor(cfg.iconPadding + 0.5), 2, 10)
    out.iconPadding = pad
    out.gap = pad
  end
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

function Addon:OwnedSlotIsFilled(button)
  local slot = button and button.ownedSlot
  if type(slot) ~= "number" then
    return false
  end
  local barApi = _G.C_ActionBar
  local filled = button.ownedFilled == true
  if barApi and type(barApi.HasAction) == "function" then
    local ok, has = pcall(barApi.HasAction, slot)
    if ok then
      if secret(has) then
        filled = true
      else
        filled = has and true or false
      end
    end
  end
  local icon = button.icon
  if filled and barApi and type(barApi.GetActionTexture) == "function" and icon and icon.SetTexture then
    local ok, texture = pcall(barApi.GetActionTexture, slot)
    if ok and not secret(texture) and texture then
      icon:SetTexture(texture)
      if icon.Show then
        icon:Show()
      end
    end
  elseif icon and icon.Hide then
    icon:Hide()
  end
  button.ownedFilled = filled
  return filled
end

function Addon:PlaceOwnedSlot(button)
  if InCombatLockdown and InCombatLockdown() then
    return
  end
  local slot = button and button.ownedSlot
  if type(slot) ~= "number" then
    return
  end
  local placed = false
  if type(PlaceAction) == "function" then
    PlaceAction(slot)
    placed = true
  elseif C_ActionBar and type(C_ActionBar.PutActionInSlot) == "function" then
    C_ActionBar.PutActionInSlot(slot)
    placed = true
  end
  if not placed then
    return
  end
  button.ownedFilled = true
  if self.RefreshOwnedSlotShow then
    self:RefreshOwnedSlotShow(button)
  end
end

function Addon:PickupOwnedSlot(button)
  if InCombatLockdown and InCombatLockdown() then
    return
  end
  if type(Settings) == "table" and type(Settings.GetValue) == "function" then
    local locked = Settings.GetValue("lockActionBars")
    if secret(locked) or locked then
      if type(IsModifiedClick) ~= "function" or not IsModifiedClick("PICKUPACTION") then
        return
      end
    end
  end
  local slot = button and button.ownedSlot
  if type(slot) ~= "number" then
    return
  end
  if type(PickupAction) == "function" then
    PickupAction(slot)
  end
  button.ownedFilled = false
  if self.RefreshOwnedSlotShow then
    self:RefreshOwnedSlotShow(button)
  end
end

function Addon:RefreshOwnedSlotShow(button)
  if InCombatLockdown and InCombatLockdown() then
    return
  end
  if button and self.PaintEmptySlotVisibility then
    self:PaintEmptySlotVisibility(button)
  end
end

function Addon:RefreshOwnedSlotShows()
  if InCombatLockdown and InCombatLockdown() then
    return
  end
  for _, bar in pairs(self.bars or {}) do
    if bar.ownedSlotBar then
      for _, button in ipairs(bar.buttons or {}) do
        self:RefreshOwnedSlotShow(button)
      end
    end
  end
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
    if icon.Hide then
      icon:Hide()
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
  if button.RegisterForDrag then
    button:RegisterForDrag("LeftButton")
  end
  if button.SetScript then
    button:SetScript("OnReceiveDrag", function(self)
      Addon:PlaceOwnedSlot(self)
    end)
    button:SetScript("OnDragStart", function(self)
      Addon:PickupOwnedSlot(self)
    end)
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

function Addon:ApplyOwnedBarVisibility(bar)
  if not bar then
    return
  end
  local vis = bar.ownedVisible or "Always"
  local driver
  if vis == "InCombat" then
    driver = "[combat] show; hide"
  elseif vis == "OutOfCombat" then
    driver = "[combat] hide; show"
  end
  if self.editMode then
    if UnregisterStateDriver then
      UnregisterStateDriver(bar, "visibility")
    end
    if bar.Show then
      bar:Show()
    end
    return
  end
  if driver and RegisterStateDriver then
    RegisterStateDriver(bar, "visibility", driver)
  elseif UnregisterStateDriver then
    UnregisterStateDriver(bar, "visibility")
  end
  local show = true
  if vis == "Hidden" then
    show = false
  elseif vis == "InCombat" then
    show = InCombatLockdown and InCombatLockdown() or false
  elseif vis == "OutOfCombat" then
    show = not (InCombatLockdown and InCombatLockdown())
  end
  if show and bar.Show then
    bar:Show()
  elseif bar.Hide then
    bar:Hide()
  end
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
  barCfg = self:NormalizeOwnedBarLayout(barCfg)
  bar.ownedSlotBar = true
  bar.barId = id
  bar.configEnabled = true
  bar.ownedVisible = barCfg.visible
  bar.alwaysShowButtons = barCfg.alwaysShowButtons == true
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
  for i = count + 1, #bar.buttons do
    local extra = bar.buttons[i]
    if extra and extra.Hide then
      extra:Hide()
    end
    bar.buttons[i] = nil
  end
  if self.UpdateBarLayout then
    self:UpdateBarLayout(bar, barCfg)
  end
  self:ApplyOwnedBarVisibility(bar)
  return bar
end

function Addon:EnsureOwnedSlotEvents()
  if self.ownedSlotEvents or not CreateFrame then
    return
  end
  local frame = CreateFrame("Frame")
  if not frame then
    return
  end
  if frame.RegisterEvent then
    pcall(frame.RegisterEvent, frame, "ACTIONBAR_SLOT_CHANGED")
  end
  if frame.SetScript then
    frame:SetScript("OnEvent", function()
      Addon:RefreshOwnedSlotShows()
    end)
  end
  self.ownedSlotEvents = frame
end

function Addon:ApplyOwnedBars(cfg)
  if InCombatLockdown and InCombatLockdown() then
    self.pendingApplyAll = true
    return
  end
  self:EnsureOwnedSlotEvents()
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

local function hudText(key, fallback)
  local value = _G[key]
  if type(value) == "string" and value ~= "" then
    return value
  end
  return fallback
end

local function smallButton(parent, text)
  local ok, button = pcall(CreateFrame, "Button", nil, parent, "UIPanelButtonTemplate")
  if not ok or not button then
    button = CreateFrame("Button", nil, parent)
  end
  button:SetSize(22, 18)
  button:SetText(text)
  return button
end

local function nudge(current, delta, low, high)
  if type(current) ~= "number" or current < low or current > high then
    return low
  end
  return clamp(current + delta, low, high)
end

function Addon:WriteOwnedBarSetting(bar, patch)
  if not bar or not bar.barId or not self.WriteProfileDelta then
    return
  end
  local resolved = self.ResolveEffective and self:ResolveEffective() or {}
  local current = copyCfg((resolved.layout or {})[bar.barId])
  for key, value in pairs(patch or {}) do
    current[key] = value
  end
  local normal = self:NormalizeOwnedBarLayout(current)
  local stored = {
    orientation = normal.orientation,
    buttons = normal.buttons,
    columns = normal.columns,
    visible = normal.visible,
    alwaysShowButtons = normal.alwaysShowButtons == true,
  }
  if type(current.rows) == "number" then
    stored.rows = normal.rows
  end
  if normal.iconSize then
    stored.iconSize = normal.iconSize
    stored.buttonSize = normal.buttonSize
  end
  if normal.iconPadding then
    stored.iconPadding = normal.iconPadding
    stored.gap = normal.gap
  end
  self:WriteProfileDelta("layout", bar.barId, stored)
  if self.ApplyAll then
    self:ApplyAll()
  end
  if self.editMode and self.ShowOwnedBarSettings then
    local live = self.bars and self.bars[bar.barId] or bar
    self:ShowOwnedBarSettings(live)
  end
end

function Addon:HideOwnedBarSettings()
  if self.ownedSettings and self.ownedSettings.Hide then
    self.ownedSettings:Hide()
  end
end

function Addon:CreateOwnedSettings()
  if not CreateFrame then
    return nil
  end
  local panel = CreateFrame("Frame", "ShadowUIOwnedBarSettings", UIParent, "BackdropTemplate")
  if not panel or not panel.CreateFontString then
    if panel and panel.Hide then
      panel:Hide()
    end
    return nil
  end
  if panel.SetBackdrop then
    panel:SetBackdrop({
      bgFile = "Interface\\DialogFrame\\UI-DialogBox-Background",
      edgeFile = "Interface\\DialogFrame\\UI-DialogBox-Border",
      tile = true, tileSize = 32, edgeSize = 32,
      insets = { left = 11, right = 12, top = 12, bottom = 11 },
    })
  end
  panel:SetSize(340, 248)
  panel:SetPoint("TOPRIGHT", UIParent, "TOPRIGHT", -24, -80)
  panel:SetFrameStrata("FULLSCREEN_DIALOG")
  panel:EnableMouse(true)
  local title = panel:CreateFontString(nil, "OVERLAY", "GameFontNormal")
  title:SetPoint("TOP", 0, -16)
  panel.title = title

  local function row(y)
    local host = CreateFrame("Frame", nil, panel)
    host:SetSize(308, 22)
    host:SetPoint("TOPLEFT", 16, y)
    local label = host:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
    label:SetPoint("LEFT", 0, 0)
    label:SetJustifyH("LEFT")
    host.label = label
    return host
  end

  local function stepper(y, low, high, step, format, onChange)
    local host = row(y)
    host.low, host.high, host.step = low, high, step
    local value = host:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
    value:SetPoint("RIGHT", -4, 0)
    value:SetWidth(48)
    value:SetJustifyH("RIGHT")
    local plus = smallButton(host, "+")
    plus:SetPoint("RIGHT", value, "LEFT", -4, 0)
    local minus = smallButton(host, "-")
    minus:SetPoint("RIGHT", plus, "LEFT", -2, 0)
    function host:SetValue(number, silent)
      self.current = number
      value:SetText(format and format(number) or tostring(number))
      if not silent and not panel.quiet and onChange then
        onChange(number)
      end
    end
    minus:SetScript("OnClick", function()
      host:SetValue(nudge(host.current, -host.step, host.low, host.high))
    end)
    plus:SetScript("OnClick", function()
      host:SetValue(nudge(host.current, host.step, host.low, host.high))
    end)
    return host
  end

  local function cycle(y, choices, onChange)
    local host = row(y)
    host.choices = choices
    local button = smallButton(host, choices[1].label)
    button:SetSize(148, 18)
    button:SetPoint("RIGHT", 0, 0)
    function host:SetChoice(id, silent)
      self.current = id
      for _, choice in ipairs(self.choices) do
        if choice.id == id then
          button:SetText(choice.label)
        end
      end
      if not silent and not panel.quiet and onChange then
        onChange(id)
      end
    end
    button:SetScript("OnClick", function()
      local index = 1
      for i, choice in ipairs(host.choices) do
        if choice.id == host.current then
          index = i
        end
      end
      index = index + 1
      if index > #host.choices then
        index = 1
      end
      host:SetChoice(host.choices[index].id)
    end)
    return host
  end

  panel.orientation = cycle(-40, {
    { id = "HORIZONTAL", label = hudText("HUD_EDIT_MODE_SETTING_ACTION_BAR_ORIENTATION_HORIZONTAL", "Horizontal") },
    { id = "VERTICAL", label = hudText("HUD_EDIT_MODE_SETTING_ACTION_BAR_ORIENTATION_VERTICAL", "Vertical") },
  }, function(id)
    Addon:WriteOwnedBarSetting(panel.bar, { orientation = id, rows = panel.span.current or 1 })
  end)
  panel.orientation.label:SetText(hudText("HUD_EDIT_MODE_SETTING_ACTION_BAR_ORIENTATION", "Orientation"))

  panel.span = stepper(-66, 1, 4, 1, nil, function(value)
    Addon:WriteOwnedBarSetting(panel.bar, { rows = value })
  end)
  panel.icons = stepper(-92, 6, 12, 1, nil, function(value)
    Addon:WriteOwnedBarSetting(panel.bar, { buttons = value })
  end)
  panel.icons.label:SetText(hudText("HUD_EDIT_MODE_SETTING_ACTION_BAR_NUM_ICONS", "Icons"))
  panel.size = stepper(-118, 50, 200, 10, function(number)
    return tostring(number) .. "%"
  end, function(value)
    Addon:WriteOwnedBarSetting(panel.bar, { iconSize = value })
  end)
  panel.size.label:SetText(hudText("HUD_EDIT_MODE_SETTING_ACTION_BAR_ICON_SIZE", "Icon Size"))
  panel.pad = stepper(-144, 2, 10, 1, nil, function(value)
    Addon:WriteOwnedBarSetting(panel.bar, { iconPadding = value })
  end)
  panel.pad.label:SetText(hudText("HUD_EDIT_MODE_SETTING_ACTION_BAR_ICON_PADDING", "Icon Padding"))
  panel.visible = cycle(-170, {
    { id = "Always", label = hudText("HUD_EDIT_MODE_SETTING_ACTION_BAR_VISIBLE_SETTING_ALWAYS", "Always") },
    { id = "InCombat", label = hudText("HUD_EDIT_MODE_SETTING_ACTION_BAR_VISIBLE_SETTING_IN_COMBAT", "In Combat") },
    { id = "OutOfCombat", label = hudText("HUD_EDIT_MODE_SETTING_ACTION_BAR_VISIBLE_SETTING_OUT_OF_COMBAT", "Out of Combat") },
    { id = "Hidden", label = hudText("HUD_EDIT_MODE_SETTING_ACTION_BAR_VISIBLE_SETTING_HIDDEN", "Hidden") },
  }, function(id)
    Addon:WriteOwnedBarSetting(panel.bar, { visible = id })
  end)
  panel.visible.label:SetText(hudText("HUD_EDIT_MODE_SETTING_ACTION_BAR_VISIBLE_SETTING", "Visibility"))

  local always = row(-196)
  always.label:SetText(hudText("HUD_EDIT_MODE_SETTING_ACTION_BAR_ALWAYS_SHOW_BUTTONS", "Always Show Buttons"))
  local check = smallButton(always, "Off")
  check:SetSize(48, 18)
  check:SetPoint("RIGHT", 0, 0)
  function always:SetChecked(on, silent)
    self.current = on == true
    check:SetText(self.current and "On" or "Off")
    if not silent and not panel.quiet then
      Addon:WriteOwnedBarSetting(panel.bar, { alwaysShowButtons = self.current })
    end
  end
  check:SetScript("OnClick", function()
    always:SetChecked(not always.current)
  end)
  panel.always = always

  panel:Hide()
  self.ownedSettings = panel
  return panel
end

function Addon:ShowOwnedBarSettings(bar)
  if not self.editMode or not bar or not bar.ownedSlotBar then
    self:HideOwnedBarSettings()
    return
  end
  local panel = self.ownedSettings or self:CreateOwnedSettings()
  if not panel then
    return
  end
  local resolved = self.ResolveEffective and self:ResolveEffective() or {}
  local raw = (resolved.layout or {})[bar.barId] or {}
  local cfg = self:NormalizeOwnedBarLayout(raw)
  local size = cfg.iconSize
  if type(size) ~= "number" then
    size = math.floor((tonumber(raw.buttonSize) or 36) / 36 * 100 + 0.5)
  end
  local pad = raw.iconPadding
  if type(pad) ~= "number" then
    pad = tonumber(raw.gap) or 0
  end
  panel.bar = bar
  panel.quiet = true
  if panel.title then
    panel.title:SetText((tostring(bar.barId or "bar"):gsub("^bar", "Bar ")))
  end
  local spanLabel = hudText("HUD_EDIT_MODE_SETTING_ACTION_BAR_NUM_ROWS", "Rows")
  if cfg.orientation == "VERTICAL" then
    spanLabel = hudText("HUD_EDIT_MODE_SETTING_ACTION_BAR_NUM_COLUMNS", "Columns")
  end
  panel.orientation:SetChoice(cfg.orientation, true)
  panel.span.label:SetText(spanLabel)
  panel.span:SetValue(clamp(cfg.rows, 1, 4), true)
  panel.icons:SetValue(cfg.buttons, true)
  panel.size:SetValue(clamp(size, 50, 200), true)
  panel.pad:SetValue(pad, true)
  panel.visible:SetChoice(cfg.visible, true)
  panel.always:SetChecked(cfg.alwaysShowButtons == true, true)
  panel.quiet = false
  panel:Show()
end

if Addon.SelectEditOverlay then
  local previousSelect = Addon.SelectEditOverlay
  function Addon:SelectEditOverlay(overlay)
    previousSelect(self, overlay)
    local bar = overlay and overlay.bar
    if bar and bar.ownedSlotBar then
      self:ShowOwnedBarSettings(bar)
    else
      self:HideOwnedBarSettings()
    end
  end
end
