--[[
  Purpose: One OnUpdate FadeDriver for Chat, Bars, the Micro Bar,
           the Bag Bar, the Experience bar, Details Windows, and the Fade
           toggles in /shadowui.
           Enter is a 0.017s bezier. Leave is 0.4s bezier. Account fadeDelay
           holds full alpha after hover, combat, or Edit Mode, then leave runs.
           Each Fade target can use those global values or its own idle and
           delay. Chat and Details start with their own values. The driver is
           off when every host is at rest,
           except a polled host: that poll stays on so a hover is seen while
           the frame is idle. The poll includes children. Fade the host frame,
           not a Blizzard ActionButton: SetAlpha on those hosts, their cooldown
           frames, and MainMenuBar art raises ADDON_ACTION_FORBIDDEN.
  Deps: ShadowUI:Ease()
  Public: ShadowUI:RegisterFadeHost(), ShadowUI:UnregisterFadeHost(),
          ShadowUI:SetFadeMouseOver(), ShadowUI:TickFade(), ShadowUI:WakeFadeDriver(),
          ShadowUI:FadeDriverRunning(), ShadowUI:FadeEnabled(),
          ShadowUI:FadeUsesGlobal(), ShadowUI:FadeIdleAlpha(),
          ShadowUI:FadeDelay(),
          ShadowUI:ApplyBarFades(),
          ShadowUI:ApplyMicroFade(), ShadowUI:ApplyElementFades(),
          ShadowUI:ApplyChromeFades()
]]

local Addon = LibStub("AceAddon-3.0"):GetAddon("ShadowUI")
local ENTER_DUR = 0.017
local LEAVE_DUR = 0.4

local hosts = {}
local driver = CreateFrame("Frame")
if driver.RegisterEvent then
  pcall(driver.RegisterEvent, driver, "PLAYER_REGEN_DISABLED")
  pcall(driver.RegisterEvent, driver, "PLAYER_REGEN_ENABLED")
  pcall(driver.RegisterEvent, driver, "ADDON_LOADED")
end
if driver.SetScript then
  driver:SetScript("OnEvent", function(_, event)
    if event == "ADDON_LOADED" and Addon.ApplyElementFades then
      Addon:ApplyElementFades()
    end
    Addon:WakeFadeDriver()
  end)
end

local function applyAlpha(host, alpha)
  host.alpha = alpha
  if host.setAlpha then
    host.setAlpha(alpha)
  elseif host.frame.SetAlpha then
    host.frame:SetAlpha(alpha)
  end
end

local function forcedActive()
  if InCombatLockdown and InCombatLockdown() then
    return true
  end
  if Addon.editMode or Addon.keybindMode then
    return true
  end
  if Addon.ShouldShowEmptyActionSlots and Addon:ShouldShowEmptyActionSlots() then
    return true
  end
  return false
end

local function wantedActive(host)
  if host.mouseOver then
    return true
  end
  if host.useForced ~= false and forcedActive() then
    return true
  end
  return false
end

local function atRest(host)
  if host.delayLeft and host.delayLeft > 0 then
    return false
  end
  if host.anim then
    return false
  end
  return true
end

local function allRest()
  for _, host in pairs(hosts) do
    if not atRest(host) then
      return false
    end
  end
  return true
end

local function anyPoll()
  for _, host in pairs(hosts) do
    if host.pollMouse then
      return true
    end
  end
  return false
end

local function driverNeeded()
  return anyPoll() or not allRest()
end

local function mouseOverTree(frame, depth)
  if not frame or depth > 8 then
    return false
  end
  if frame.IsShown and not frame:IsShown() then
    return false
  end
  if frame.IsMouseOver and frame:IsMouseOver() then
    return true
  end
  if not frame.GetChildren then
    return false
  end
  for _, child in ipairs({ frame:GetChildren() }) do
    if mouseOverTree(child, depth + 1) then
      return true
    end
  end
  return false
end

local function stopDriver()
  driver:SetScript("OnUpdate", nil)
end

local function startDriver()
  if driver:GetScript("OnUpdate") then
    return
  end
  driver:SetScript("OnUpdate", function(_, elapsed)
    Addon:TickFade(elapsed)
  end)
end

function Addon:FadeDriverRunning()
  return driver:GetScript("OnUpdate") ~= nil
end

function Addon:WakeFadeDriver()
  if next(hosts) then
    startDriver()
  end
end

local function beginEnter(host)
  host.delayLeft = nil
  local from = host.alpha
  local to = host.activeAlpha
  if math.abs(from - to) < 1e-4 then
    host.anim = nil
    applyAlpha(host, to)
    return
  end
  host.anim = {
    from = from,
    to = to,
    t = 0,
    dur = host.enterDur,
  }
  startDriver()
end

local function beginLeave(host)
  local from = host.alpha
  local to = host.idleAlpha
  if math.abs(from - to) < 1e-4 then
    host.anim = nil
    host.delayLeft = nil
    applyAlpha(host, to)
    return
  end
  host.anim = {
    from = from,
    to = to,
    t = 0,
    dur = host.leaveDur,
  }
  startDriver()
end

function Addon:RegisterFadeHost(spec)
  if not spec or not spec.frame then
    return
  end
  local frame = spec.frame
  local host = hosts[frame] or {}
  host.frame = frame
  host.idleAlpha = spec.idleAlpha
  if host.idleAlpha == nil then
    host.idleAlpha = 1
  end
  host.activeAlpha = spec.activeAlpha
  if host.activeAlpha == nil then
    host.activeAlpha = 1
  end
  host.delay = spec.delay or 0
  host.enterDur = spec.enterDur or ENTER_DUR
  host.leaveDur = spec.leaveDur or LEAVE_DUR
  host.setAlpha = spec.setAlpha
  host.pollMouse = spec.pollMouse and true or false
  if spec.useForced == nil then
    host.useForced = true
  else
    host.useForced = spec.useForced and true or false
  end
  host.mouseOver = host.mouseOver or false
  local first = hosts[frame] == nil
  hosts[frame] = host
  local fresh = first or host.alpha == nil
  if fresh then
    if host.pollMouse and host.frame then
      host.mouseOver = mouseOverTree(host.frame, 0)
    end
    local alpha = wantedActive(host) and host.activeAlpha or host.idleAlpha
    applyAlpha(host, alpha)
  end
  if host.pollMouse or not fresh then
    startDriver()
  end
end

function Addon:UnregisterFadeHost(frame)
  if frame then
    hosts[frame] = nil
  end
  if not driverNeeded() then
    stopDriver()
  end
end

function Addon:SetFadeMouseOver(frame, over)
  local host = hosts[frame]
  if not host then
    return
  end
  local nextOver = over and true or false
  if host.mouseOver == nextOver then
    return
  end
  host.mouseOver = nextOver
  startDriver()
end

function Addon:TickFade(elapsed)
  elapsed = elapsed or 0
  for _, host in pairs(hosts) do
    if host.pollMouse and host.frame then
      host.mouseOver = mouseOverTree(host.frame, 0)
    end
    local wanted = wantedActive(host)
    if wanted then
      host.delayLeft = nil
      if host.anim and host.anim.to == host.activeAlpha then
        -- keep entering
      elseif math.abs(host.alpha - host.activeAlpha) > 1e-4 then
        beginEnter(host)
      else
        host.anim = nil
      end
    else
      if host.anim and host.anim.to == host.idleAlpha then
        -- keep leaving
      elseif math.abs(host.alpha - host.idleAlpha) > 1e-4 then
        local entering = host.anim and host.anim.to == host.activeAlpha
        if host.delay > 0 and entering then
          -- Finish the fade in, then hold full alpha for the delay.
        elseif host.delay > 0 and not host.anim then
          if not host.delayLeft then
            host.delayLeft = host.delay
          end
        else
          beginLeave(host)
        end
      else
        host.anim = nil
        host.delayLeft = nil
      end
    end

    if host.delayLeft and not wanted then
      host.delayLeft = host.delayLeft - elapsed
      if host.delayLeft <= 0 then
        host.delayLeft = nil
        beginLeave(host)
      end
    end

    local anim = host.anim
    if anim then
      anim.t = anim.t + elapsed
      local p = anim.t / anim.dur
      if p >= 1 then
        applyAlpha(host, anim.to)
        host.anim = nil
      else
        local from, to = anim.from, anim.to
        applyAlpha(host, from + (to - from) * Addon:Ease(p))
      end
    end
  end
  if not driverNeeded() then
    stopDriver()
  end
end

function Addon:ApplyBarFades(cfg)
  local layout = cfg and cfg.layout or {}
  for barId, bar in pairs(self.bars or {}) do
    local shown = not bar.IsShown or bar:IsShown()
    if shown then
      local barCfg = layout[barId] or {}
      local idle = barCfg.fadeIdle
      local delay = self:FadeDelay()
      if self.FadeEnabled and self:FadeEnabled(barId) then
        idle = self:FadeIdleAlpha(barId)
        delay = self:FadeDelay(barId)
      elseif Addon.ResolveBarVisual then
        idle = Addon:ResolveBarVisual(layout, barId, barCfg).fadeIdle
      elseif idle == nil then
        idle = 1
      end
      self:RegisterFadeHost({
        frame = bar,
        idleAlpha = idle,
        activeAlpha = 1,
        delay = delay,
      })
      for _, button in ipairs(bar.buttons or {}) do
        if not button._shadowUIFadeMouse then
          button._shadowUIFadeMouse = true
          local host = bar
          local function enter()
            Addon:SetFadeMouseOver(host, true)
          end
          local function leave()
            Addon:SetFadeMouseOver(host, false)
          end
          if button.HookScript then
            button:HookScript("OnEnter", enter)
            button:HookScript("OnLeave", leave)
          end
        end
      end
    else
      self:UnregisterFadeHost(bar)
    end
  end
  self:WakeFadeDriver()
end

local function microFadeFrames()
  if Addon.MicroBarFrames then
    return Addon:MicroBarFrames()
  end
  local frames = {}
  local menu = _G.MicroMenuContainer or _G.MicroMenu
  if menu then
    frames[#frames + 1] = menu
  end
  if _G.BagsBar then
    frames[#frames + 1] = _G.BagsBar
  end
  if #frames == 0 and _G.MicroButtonAndBagsBar then
    frames[1] = _G.MicroButtonAndBagsBar
  end
  return frames
end

function Addon:ApplyMicroFade()
  local char = self.GetSettings and self:GetSettings()
  local useMenu = not char or char.useShadowUIMenu ~= false
  local active = {}
  if useMenu then
    for _, frame in ipairs(microFadeFrames()) do
      if not frame.IsShown or frame:IsShown() then
        active[frame] = true
      end
    end
  end
  for _, frame in ipairs({
    _G.MicroMenuContainer,
    _G.MicroMenu,
    _G.BagsBar,
    _G.MicroButtonAndBagsBar,
    _G.ShadowUIMicroCluster,
  }) do
    if frame and not active[frame] then
      self:UnregisterFadeHost(frame)
    end
  end
  local oneBag = _G.ShadowUIOneBag or self.oneBagButton
  if oneBag and not active[oneBag] then
    self:UnregisterFadeHost(oneBag)
  end
  if not useMenu or not next(active) then
    return
  end
  local idle = char and char.microFadeIdle
  if idle == nil then
    idle = 1
  end
  local delay = self:FadeDelay()
  if self.FadeEnabled and self:FadeEnabled("micro") then
    idle = self:FadeIdleAlpha("micro")
    delay = self:FadeDelay("micro")
  end
  for frame in pairs(active) do
    self:RegisterFadeHost({
      frame = frame,
      idleAlpha = idle,
      activeAlpha = 1,
      pollMouse = true,
      delay = delay,
    })
  end
  self:WakeFadeDriver()
end

-- SetAlpha on these frames, or on a Blizzard ActionButton, pops the
-- ADDON_ACTION_FORBIDDEN dialog. Fade their parent bar instead.
local FORBIDDEN_ALPHA = {
  MainMenuBarArtFrame = true,
  MainMenuBarLeftEndCap = true,
  MainMenuBarRightEndCap = true,
  MainMenuBarOverlayFrame = true,
  StatusTrackingBarManager = true,
  MainMenuBarBackpackButton = true,
  KeyRingButton = true,
}

-- Bar 1 is the main bar. Bar 2–Bar 10 follow the Blizzard multi-bar order.
local NUMBERED_BARS = {
  bar1 = { "MainMenuBar", "MainActionBar" },
  bar2 = { "MultiBarBottomLeft" },
  bar3 = { "MultiBarBottomRight" },
  bar4 = { "MultiBarRight" },
  bar5 = { "MultiBarLeft" },
  bar6 = { "MultiBar5" },
  bar7 = { "MultiBar6" },
  bar8 = { "MultiBar7" },
  bar9 = { "MultiBar8" },
  bar10 = { "MultiBar9" },
}

local PET_POSSESS_FRAMES = {
  "PetActionBar",
  "PetActionBarFrame",
  "PossessBarFrame",
  "PossessActionBar",
}

local ELEMENT_FRAMES = {
  stance = { "StanceBar", "StanceBarFrame", "ShapeshiftBarFrame" },
  minimap = { "MinimapCluster" },
  buffs = { "BuffFrame", "DebuffFrame" },
  cooldowns = {
    "EssentialCooldownViewer",
    "UtilityCooldownViewer",
    "BuffIconCooldownViewer",
    "BuffBarCooldownViewer",
  },
  party = {
    "PartyFrame",
    "CompactPartyFrame",
    "PartyMemberFrame1",
    "PartyMemberFrame2",
    "PartyMemberFrame3",
    "PartyMemberFrame4",
    "PartyMemberFrame5",
  },
  player = { "PlayerFrame" },
  target = { "TargetFrame", "TargetFrameToT" },
  focus = { "FocusFrame", "FocusFrameToT" },
  pet = { "PetFrame" },
  cast = { "PlayerCastingBarFrame", "CastingBarFrame" },
  extra = { "ExtraAbilityContainer", "ExtraActionBarFrame" },
  tracker = { "ObjectiveTrackerFrame", "QuestWatchFrame", "WatchFrame" },
  -- StatusTrackingBarManager SetAlpha raises ADDON_ACTION_FORBIDDEN.
  -- Fade the Experience bar container, or the classic bar, instead.
  experience = { "MainStatusTrackingBarContainer", "MainMenuExpBar" },
}

local chromeHosts = {}

local function frameName(frame)
  if not frame then
    return nil
  end
  if frame.GetName then
    return frame:GetName()
  end
  return frame.name
end

function Addon:FadeEnabled(key, defaultOn)
  local char = self.GetSettings and self:GetSettings()
  local fades = char and char.fades
  if type(fades) == "table" and fades[key] ~= nil then
    return fades[key] and true or false
  end
  if type(key) == "string" and key:match("^bar%d+$")
      and type(fades) == "table" and fades.bars ~= nil then
    return fades.bars and true or false
  end
  return defaultOn and true or false
end

local OWN_IDLE = { chat = 0.92, details = 0.35 }
local OWN_DELAY = { chat = 20, details = 20 }

local function fadeElement(key)
  local store = Addon.GetSettings and Addon:GetSettings()
  local all = store and store.fadeElements
  if type(all) ~= "table" or type(key) ~= "string" then
    return nil
  end
  local row = all[key]
  if type(row) ~= "table" then
    return nil
  end
  return row
end

function Addon:FadeUsesGlobal(key)
  local row = fadeElement(key)
  if row and row.useGlobal ~= nil then
    return row.useGlobal and true or false
  end
  if type(key) == "string" and key:match("^bar%d+$") then
    local group = fadeElement("bars")
    if group and group.useGlobal ~= nil then
      return group.useGlobal and true or false
    end
  end
  if key == "chat" or key == "details" then
    return false
  end
  return true
end

local function globalIdle()
  local store = Addon.GetSettings and Addon:GetSettings()
  local idle = store and store.fadeIdle
  if type(idle) ~= "number" then
    return 0
  end
  return idle
end

local function globalDelay()
  local store = Addon.GetSettings and Addon:GetSettings()
  local delay = store and store.fadeDelay
  if type(delay) ~= "number" or delay < 0 then
    return 0
  end
  return delay
end

function Addon:FadeIdleAlpha(key)
  if type(key) == "string" and not self:FadeUsesGlobal(key) then
    local row = fadeElement(key)
    local idle = row and row.idle
    if type(idle) == "number" then
      return idle
    end
    if key:match("^bar%d+$") then
      local group = fadeElement("bars")
      local groupIdle = group and group.idle
      if group and group.useGlobal == false and type(groupIdle) == "number" then
        return groupIdle
      end
    end
    if OWN_IDLE[key] then
      return OWN_IDLE[key]
    end
  end
  return globalIdle()
end

function Addon:FadeDelay(key)
  if type(key) == "string" and not self:FadeUsesGlobal(key) then
    local row = fadeElement(key)
    local delay = row and row.delay
    if type(delay) == "number" and delay >= 0 then
      return delay
    end
    if key:match("^bar%d+$") then
      local group = fadeElement("bars")
      local groupDelay = group and group.delay
      if group and group.useGlobal == false and type(groupDelay) == "number" and groupDelay >= 0 then
        return groupDelay
      end
    end
    if OWN_DELAY[key] then
      return OWN_DELAY[key]
    end
  end
  return globalDelay()
end

local function alphaForbidden(frame)
  local name = frameName(frame)
  if not name or name == "" then
    return false
  end
  if FORBIDDEN_ALPHA[name] then
    return true
  end
  if name:find("ActionButton", 1, true)
      or name:find("MicroButton", 1, true)
      or name:find("BagSlot", 1, true) then
    return true
  end
  return false
end

local function parentInSet(frame, set)
  local parent = frame.GetParent and frame:GetParent()
  while parent do
    if set[parent] then
      return true
    end
    parent = parent.GetParent and parent:GetParent()
  end
  return false
end

local function showOpaque(frame)
  Addon:UnregisterFadeHost(frame)
  if frame and frame.SetAlpha and not alphaForbidden(frame) then
    frame:SetAlpha(1)
  end
end

function Addon:ApplyElementFades()
  local want = {}
  local function addFrames(key, names)
    if not self:FadeEnabled(key) then
      return
    end
    for _, name in ipairs(names) do
      local frame = _G[name]
      if frame and not alphaForbidden(frame) then
        want[frame] = key
      end
    end
  end
  for key, names in pairs(NUMBERED_BARS) do
    addFrames(key, names)
  end
  addFrames("bars", PET_POSSESS_FRAMES)
  for key, names in pairs(ELEMENT_FRAMES) do
    addFrames(key, names)
  end
  local fade = {}
  for frame, key in pairs(want) do
    if not parentInSet(frame, want) then
      fade[frame] = key
    end
  end
  for frame in pairs(chromeHosts) do
    if not fade[frame] then
      showOpaque(frame)
      chromeHosts[frame] = nil
    end
  end
  for frame, key in pairs(fade) do
    chromeHosts[frame] = true
    self:RegisterFadeHost({
      frame = frame,
      idleAlpha = self:FadeIdleAlpha(key),
      activeAlpha = 1,
      pollMouse = true,
      delay = self:FadeDelay(key),
    })
  end
  if next(fade) then
    self:WakeFadeDriver()
  end
end

function Addon:ApplyChromeFades(cfg)
  if self.ApplyBarFades then
    self:ApplyBarFades(cfg)
  end
  if self.ApplyMicroFade then
    self:ApplyMicroFade()
  end
  self:ApplyElementFades()
end
