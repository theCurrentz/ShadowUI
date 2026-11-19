--[[
  Purpose: Fill General chat with a bottom-left corner alpha gradient. Fade the
           background only. After 20s with no mouse or edit-box use, slow-fade
           to idle. Messages in every chat window more than 1 minute stale fade
           to invisible until mouse or edit-box use. Size stays with
           Blizzard Chat / Edit Mode. /shadowui Chat sets fill darkness,
           gradient, font, size, outline, input fill, and input edge.
           The fill stops at the window top so the tab row stays above it.
           The fill's left edge stays on the screen edge. The window sits
           12px in so that edge is flush. Login and a window resize keep it.
           The Social button and the tabs share one row. That row starts
           on the left edge of the chat fill.
  Deps: Blizzard chat frames; ShadowUI:RegisterFadeHost()
  Public: ShadowUI:SkinChat()
]]

local Addon = LibStub("AceAddon-3.0"):GetAddon("ShadowUI")
local FONT_SIZE = 16
-- Line box equals the em, and the outlines are a fifth narrower than
-- the upstream face. WoW otherwise draws this face wide and loose.
local FONT_FILES = {
  hyperlegible = "Interface\\AddOns\\ShadowUI\\media\\AtkinsonHyperlegibleNext-Regular.ttf",
}
local FONT_FLAGS = {
  none = "",
  outline = "OUTLINE",
  thick = "THICKOUTLINE",
}
local IDLE = 0.92
local ACTIVE = 1
local LINGER = 20
local LEAVE = 2.5
local MESSAGE_STALE = 60
local INNER_PAD = 12
local EDIT_ALPHA = 0.7
local EDIT_SHADOW = 0.55

local function clamp01(value, default)
  if type(value) ~= "number" then
    return default
  end
  if value < 0 then
    return 0
  end
  if value > 1 then
    return 1
  end
  return value
end

local function chatStyle(key, default)
  local store = Addon.GetSettings and Addon:GetSettings()
  if type(store) ~= "table" then
    return default
  end
  return clamp01(store[key], default)
end

-- Flat sits on the gradient. Standard blend then matches
-- darkness * ((1 - gradient) + gradient * textureAlpha).
local function chatFillAlphas(darkness, gradient)
  local flat = darkness * (1 - gradient)
  if flat >= 1 then
    return 0, 1
  end
  local vertex = 0
  if gradient > 0 then
    vertex = (darkness * gradient) / (1 - flat)
  end
  if vertex < 0 then
    vertex = 0
  elseif vertex > 1 then
    vertex = 1
  end
  return vertex, flat
end

local function chatChoice(key, allowed, default)
  local store = Addon.GetSettings and Addon:GetSettings()
  local value = type(store) == "table" and store[key] or nil
  if type(value) ~= "string" or allowed[value] == nil then
    return default
  end
  return value
end

local function chatFontSize()
  local store = Addon.GetSettings and Addon:GetSettings()
  local value = type(store) == "table" and store.chatFontSize or nil
  if type(value) ~= "number" then
    return FONT_SIZE
  end
  value = math.floor(value + 0.5)
  if value < 8 then
    return 8
  end
  if value > 32 then
    return 32
  end
  return value
end

local function applyChatFont(frame)
  if not frame or not frame.GetFont or not frame.SetFont then
    return
  end
  local current, _, currentFlags = frame:GetFont()
  if not current and not frame._shadowUIFontFile then
    return
  end
  local face = chatChoice("chatFont", FONT_FILES, "blizzard")
  local flagKey = chatChoice("chatFontFlags", FONT_FLAGS, "blizzard")
  local chosenFile = FONT_FILES[face]
  local chosenFlags = FONT_FLAGS[flagKey]
  if (chosenFile or chosenFlags ~= nil) and not frame._shadowUIFontFile and current then
    frame._shadowUIFontFile = current
    frame._shadowUIFontFlags = currentFlags
  end
  local file = chosenFile or frame._shadowUIFontFile or current
  local flags = chosenFlags
  if flags == nil then
    if frame._shadowUIFontFlags ~= nil then
      flags = frame._shadowUIFontFlags
    else
      flags = currentFlags
    end
  end
  if not file then
    return
  end
  local size = chatFontSize()
  local ok = frame:SetFont(file, size, flags)
  if ok == false and chosenFile and frame._shadowUIFontFile then
    frame:SetFont(frame._shadowUIFontFile, size, flags)
  end
end

local EDIT_ART = {
  "Left", "Mid", "Middle", "Right",
  "FocusLeft", "FocusMid", "FocusMiddle", "FocusRight",
}
-- Blizzard Edit Mode anchors Chat at BOTTOMLEFT with offsetX 35. That is the
-- hidden button column. The fill hangs INNER_PAD left of the window, so the
-- window must sit at INNER_PAD or the fill leaves a gap. Login and a window
-- resize apply that 35px anchor again. Seat the window after each one.
-- Positive left / bottom lets the empty Edit Mode box hang off-screen.
-- A later SetClampRectInsets from Edit Mode must not apply. That call uses the
-- selection box, and the engine slides the window inward before a hook can
-- restore these insets.
local CLAMP_LEFT = 35
local CLAMP_RIGHT = -35
local CLAMP_TOP = -38
local CLAMP_BOTTOM = 50
-- Edit Mode's selection box is (-32, 60) / (25, -32): button column, tabs,
-- scrollbar, edit box. The button column and scrollbar stay hidden, so those
-- side insets would hold the window off the screen edge. Keep the tab and
-- edit-box room.
local SELECTION_TOP = 60
local SELECTION_BOTTOM = -32
-- The right tab cap hangs 2px past the dock. Keep that cap on screen.
-- The fill hangs INNER_PAD past the window. The row starts on that edge.
local TAB_SIDE = 4
-- QuickJoinToastButton is the Social button (friends icon and online count).
-- Blizzard anchors it to the left button column, above the window. That column
-- insets the frame. Park the button on the fill's left edge, then the tabs.
local SOCIAL_SIZE = 32
local SOCIAL_GAP = 2
local FADE_FILE = "Interface\\AddOns\\ShadowUI\\media\\chat_fade"

local function hideBackground(background)
  if not background then
    return
  end
  if background.SetColorTexture then
    background:SetColorTexture(0, 0, 0, 0)
  end
  if background.SetAlpha then
    background:SetAlpha(0)
  end
  if background.Hide then
    background:Hide()
  end
end

local function backgroundOf(chat)
  if chat.Background then
    return chat.Background
  end
  local name = chat.GetName and chat:GetName()
  if name then
    return _G[name .. "Background"]
  end
end

local function hideChrome(region)
  if not region then
    return
  end
  if region.SetAlpha then
    region:SetAlpha(0)
  end
  if region.EnableMouse then
    region:EnableMouse(false)
  end
  if region.Hide then
    region:Hide()
  end
end

local function applyClamp(chat)
  if not chat.SetClampRectInsets then
    return
  end
  chat._shadowUIClamp = true
  chat:SetClampRectInsets(CLAMP_LEFT, CLAMP_RIGHT, CLAMP_TOP, CLAMP_BOTTOM)
  chat._shadowUIClamp = nil
end

local function watchClamp(chat)
  if chat._shadowUIClampHook or not chat.SetClampRectInsets then
    return
  end
  chat._shadowUIClampHook = true
  local original = chat.SetClampRectInsets
  function chat:SetClampRectInsets()
    if self._shadowUIClamp then
      return original(self, CLAMP_LEFT, CLAMP_RIGHT, CLAMP_TOP, CLAMP_BOTTOM)
    end
    applyClamp(self)
  end
end

local function alignSelection(chat)
  local selection = chat.Selection
  if not selection or not selection.SetPoint then
    return
  end
  if selection.ClearAllPoints then
    selection:ClearAllPoints()
  end
  selection:SetPoint("TOPLEFT", chat, "TOPLEFT", 0, SELECTION_TOP)
  selection:SetPoint("BOTTOMRIGHT", chat, "BOTTOMRIGHT", 0, SELECTION_BOTTOM)
end

local function watchSelection(chat)
  alignSelection(chat)
  -- The method is copied onto the frame. Hook that copy. A mixin-table
  -- hook does not see the call.
  if chat._shadowUISelection or not hooksecurefunc or not chat.AnchorSelectionFrame then
    return
  end
  chat._shadowUISelection = true
  hooksecurefunc(chat, "AnchorSelectionFrame", function(self)
    alignSelection(self)
    applyClamp(self)
  end)
end

local function socialButton()
  return _G.QuickJoinToastButton
end

local function socialShown(button)
  return button and (not button.IsShown or button:IsShown())
end

local function socialWidth(button)
  local width = button.GetWidth and button:GetWidth()
  if type(width) ~= "number" or width <= 0 then
    return SOCIAL_SIZE
  end
  return width
end

local function rowLeft()
  return -INNER_PAD
end

local function tabLeftInset()
  local button = socialButton()
  if not socialShown(button) then
    return rowLeft()
  end
  return rowLeft() + socialWidth(button) + SOCIAL_GAP
end

local function placeTabs(chat)
  local dock = _G.GENERAL_CHAT_DOCK
  if not dock or not dock.SetPoint then
    return
  end
  if dock.primary and dock.primary ~= chat then
    return
  end
  local bg = backgroundOf(chat)
  if not bg then
    return
  end
  if dock.ClearAllPoints then
    dock:ClearAllPoints()
  end
  dock:SetPoint("BOTTOMLEFT", bg, "TOPLEFT", tabLeftInset(), 0)
  dock:SetPoint("BOTTOMRIGHT", bg, "TOPRIGHT", -TAB_SIDE, 0)
end

local function placeSocial(chat)
  local button = socialButton()
  local dock = _G.GENERAL_CHAT_DOCK
  local edge = backgroundOf(chat) or chat
  if not button or not edge or not button.SetPoint or not socialShown(button) then
    return
  end
  if dock and dock.primary and dock.primary ~= chat then
    return
  end
  if InCombatLockdown and InCombatLockdown() and button.IsProtected and button:IsProtected() then
    return
  end
  button._shadowUIPlacing = true
  if button.ClearAllPoints then
    button:ClearAllPoints()
  end
  button:SetPoint("BOTTOMLEFT", edge, "TOPLEFT", rowLeft(), 0)
  button._shadowUIPlacing = nil
end

local function watchSocial(chat)
  placeSocial(chat)
  local button = socialButton()
  if not button or button._shadowUISocial or not hooksecurefunc then
    return
  end
  button._shadowUISocial = true
  if button.SetPoint then
    hooksecurefunc(button, "SetPoint", function(self)
      if self._shadowUIPlacing then
        return
      end
      placeSocial(chat)
      placeTabs(chat)
    end)
  end
  if button.HookScript then
    button:HookScript("OnShow", function()
      placeTabs(chat)
      placeSocial(chat)
    end)
    button:HookScript("OnHide", function()
      placeTabs(chat)
    end)
  end
end

local function watchDock(chat)
  placeTabs(chat)
  if Addon._chatDockHook or not hooksecurefunc or not _G.FCFDock_SetPrimary then
    return
  end
  Addon._chatDockHook = true
  hooksecurefunc("FCFDock_SetPrimary", function(_, primary)
    if primary then
      placeTabs(primary)
    end
  end)
end

local function plainNumber(value)
  if type(value) ~= "number" then
    return nil
  end
  if issecretvalue and issecretvalue(value) then
    return nil
  end
  return value
end

local function anchorOffsets(relative, relativePoint, x, y)
  if type(relative) == "number" then
    return relative, relativePoint
  end
  if type(relativePoint) == "number" then
    return relativePoint, x
  end
  return x, y
end

local function pointY(chat)
  if not chat.GetPoint then
    return nil
  end
  local _, _, _, _, y = chat:GetPoint(1)
  return plainNumber(y)
end

-- The fill starts INNER_PAD left of the window. This x puts that edge on
-- the screen. Vertical place stays with the anchor Blizzard just applied.
local function seatCorner(chat, y)
  if not chat or chat._shadowUISeating then
    return
  end
  if InCombatLockdown and InCombatLockdown() and chat.IsProtected and chat:IsProtected() then
    return
  end
  local kept = plainNumber(y)
  if kept == nil then
    kept = pointY(chat)
  end
  if kept == nil then
    kept = 0
  end
  local clear = chat.ClearAllPointsBase or chat.ClearAllPoints
  local setPoint = chat.SetPointBase or chat.SetPoint
  if not setPoint then
    return
  end
  chat._shadowUISeating = true
  if clear then
    clear(chat)
  end
  setPoint(chat, "BOTTOMLEFT", UIParent, "BOTTOMLEFT", INNER_PAD, kept)
  chat._shadowUISeating = nil
end

local function seatSoon(chat)
  if C_Timer and C_Timer.After then
    C_Timer.After(0, function()
      seatCorner(chat)
    end)
    return
  end
  seatCorner(chat)
end

local function watchSeat(chat)
  if not chat._shadowUISeat and hooksecurefunc and chat.SetPoint then
    chat._shadowUISeat = true
    hooksecurefunc(chat, "SetPoint", function(self, point, relative, relativePoint, x, y)
      if self._shadowUISeating then
        return
      end
      local offsetX, offsetY = anchorOffsets(relative, relativePoint, x, y)
      if point == "BOTTOMLEFT" and plainNumber(offsetX) == INNER_PAD then
        return
      end
      seatCorner(self, offsetY)
    end)
  end
  local mixin = _G.EditModeSystemMixin
  if Addon._chatEditSeat or not hooksecurefunc or not mixin or not mixin.ApplySystemAnchor then
    return
  end
  Addon._chatEditSeat = true
  hooksecurefunc(mixin, "ApplySystemAnchor", function(frame)
    if frame == _G.ChatFrame1 then
      seatCorner(frame)
    end
  end)
end

local function watchScreen(chat)
  if Addon._chatScreenSeat then
    return
  end
  Addon._chatScreenSeat = true
  if UIParent and UIParent.HookScript then
    UIParent:HookScript("OnSizeChanged", function()
      seatSoon(chat)
    end)
  end
  if not CreateFrame then
    return
  end
  local listener = CreateFrame("Frame")
  if listener.RegisterEvent then
    listener:RegisterEvent("DISPLAY_SIZE_CHANGED")
    listener:RegisterEvent("UI_SCALE_CHANGED")
  end
  if listener.SetScript then
    listener:SetScript("OnEvent", function()
      seatSoon(_G.ChatFrame1)
    end)
  end
  Addon._chatScreenListener = listener
end

local function flushOuter(chat)
  watchSeat(chat)
  watchScreen(chat)
  if chat.SetClampedToScreen then
    chat:SetClampedToScreen(true)
  end
  applyClamp(chat)
  watchClamp(chat)
  watchSelection(chat)
  if chat.SetHitRectInsets then
    chat:SetHitRectInsets(0, 0, 0, 0)
  end
  local bg = backgroundOf(chat)
  if bg and bg.ClearAllPoints and bg.SetPoint then
    bg:ClearAllPoints()
    bg:SetPoint("TOPLEFT", chat, "TOPLEFT", 0, 0)
    bg:SetPoint("BOTTOMRIGHT", chat, "BOTTOMRIGHT", 0, 0)
  end
  hideChrome(chat.ScrollBar)
  hideChrome(chat.ScrollToBottomButton)
  hideChrome(chat.resizeButton)
  hideChrome(chat.buttonFrame)
  local name = chat.GetName and chat:GetName()
  if name then
    hideChrome(_G[name .. "ResizeButton"])
    hideChrome(_G[name .. "ButtonFrame"])
  end
  watchDock(chat)
  watchSocial(chat)
  seatCorner(chat)
end

local function padInner(chat)
  if chat.SetTextInsets then
    pcall(chat.SetTextInsets, chat, INNER_PAD, INNER_PAD, INNER_PAD, INNER_PAD)
  end
end

local function editBoxOf(chat)
  return _G.ChatFrame1EditBox or chat.editBox
end

local function hideEditArt(edit)
  local name = edit.GetName and edit:GetName()
  if not name then
    return
  end
  for _, suffix in ipairs(EDIT_ART) do
    hideChrome(_G[name .. suffix])
  end
end

local function placeEdit(edit, chat)
  if not edit.SetPoint then
    return
  end
  edit._shadowUIPlacing = true
  if edit.ClearAllPoints then
    edit:ClearAllPoints()
  end
  edit:SetPoint("TOPLEFT", chat, "BOTTOMLEFT", 0, 0)
  edit:SetPoint("TOPRIGHT", chat, "BOTTOMRIGHT", 0, 0)
  edit._shadowUIPlacing = nil
end

local function watchEditPlace(edit, chat)
  if edit._shadowUIPlaceHook or not hooksecurefunc or not edit.SetPoint then
    return
  end
  edit._shadowUIPlaceHook = true
  hooksecurefunc(edit, "SetPoint", function(self)
    if self._shadowUIPlacing then
      return
    end
    placeEdit(self, chat)
  end)
end

local function skinEditBox(chat)
  local edit = editBoxOf(chat)
  if not edit then
    return nil
  end
  hideEditArt(edit)
  placeEdit(edit, chat)
  watchEditPlace(edit, chat)
  if edit.SetTextInsets then
    pcall(edit.SetTextInsets, edit, INNER_PAD, INNER_PAD, 0, 0)
  end
  applyChatFont(edit)
  local fill = edit.shadowUIFill
  if not fill and edit.CreateTexture then
    fill = edit:CreateTexture(nil, "BACKGROUND")
    edit.shadowUIFill = fill
  end
  if fill then
    if fill.SetColorTexture then
      fill:SetColorTexture(0, 0, 0, chatStyle("chatEditAlpha", EDIT_ALPHA))
    end
    if fill.SetAllPoints then
      fill:SetAllPoints(edit)
    end
    if fill.Show then
      fill:Show()
    end
  end
  if Addon.ApplyOuterChrome then
    local outer = Addon:ApplyOuterChrome(edit, "square")
    if outer and outer.SetBackdropBorderColor then
      outer:SetBackdropBorderColor(0, 0, 0, chatStyle("chatEditEdge", EDIT_SHADOW))
    end
  end
  return edit
end

local function ensureFade(chat, edit)
  local host = chat.shadowUIFadeHost
  if not host and CreateFrame then
    host = CreateFrame("Frame", nil, UIParent)
    chat.shadowUIFadeHost = host
  end
  if host then
    if host.SetFrameStrata then
      local strata = chat.GetFrameStrata and chat:GetFrameStrata()
      host:SetFrameStrata(strata or "LOW")
    end
    if chat.GetFrameLevel and host.SetFrameLevel then
      local level = chat:GetFrameLevel() or 1
      if level > 0 then
        host:SetFrameLevel(level - 1)
      end
    end
    if host.ClearAllPoints then
      host:ClearAllPoints()
    end
    if host.SetPoint then
      -- Top stays on the window. A pad here covers the docked tab row.
      host:SetPoint("TOPLEFT", chat, "TOPLEFT", -INNER_PAD, 0)
      local bottom = edit or chat
      host:SetPoint("BOTTOMRIGHT", bottom, "BOTTOMRIGHT", INNER_PAD, -INNER_PAD)
    end
    if host.Show then
      host:Show()
    end
  end
  local parent = host or chat
  local tex = chat.shadowUIFade
  if not tex and parent.CreateTexture then
    tex = parent:CreateTexture(nil, "BACKGROUND", nil, -8)
    chat.shadowUIFade = tex
  end
  if not tex then
    return nil, nil
  end
  local flat = chat.shadowUIFlat
  if not flat and parent.CreateTexture then
    flat = parent:CreateTexture(nil, "BACKGROUND", nil, -7)
    chat.shadowUIFlat = flat
  end
  local vertex, flatAlpha = chatFillAlphas(
    chatStyle("chatDarkness", 1),
    chatStyle("chatGradient", 1)
  )
  if tex.SetTexture then
    tex:SetTexture(FADE_FILE)
  end
  if tex.SetVertexColor then
    tex:SetVertexColor(0, 0, 0, vertex)
  end
  if tex.SetAllPoints then
    tex:SetAllPoints(parent)
  elseif tex.ClearAllPoints and tex.SetPoint then
    tex:ClearAllPoints()
    tex:SetPoint("TOPLEFT", parent, "TOPLEFT", 0, 0)
    tex:SetPoint("BOTTOMRIGHT", parent, "BOTTOMRIGHT", 0, 0)
  end
  if tex.Show then
    tex:Show()
  end
  if flat then
    if flat.SetColorTexture then
      flat:SetColorTexture(0, 0, 0, flatAlpha)
    end
    if flat.SetAllPoints then
      flat:SetAllPoints(parent)
    elseif flat.ClearAllPoints and flat.SetPoint then
      flat:ClearAllPoints()
      flat:SetPoint("TOPLEFT", parent, "TOPLEFT", 0, 0)
      flat:SetPoint("BOTTOMRIGHT", parent, "BOTTOMRIGHT", 0, 0)
    end
    if flat.Show then
      flat:Show()
    end
  end
  return tex, flat
end

local function setWashAlpha(fade, flat, alpha)
  if fade and fade.SetAlpha then
    fade:SetAlpha(alpha)
  end
  if flat and flat.SetAlpha then
    flat:SetAlpha(alpha)
  end
end

local function watchBackgroundAnchors()
  if Addon._chatBgAnchorHook or not hooksecurefunc then
    return
  end
  if not _G.FloatingChatFrame_UpdateBackgroundAnchors then
    return
  end
  Addon._chatBgAnchorHook = true
  hooksecurefunc("FloatingChatFrame_UpdateBackgroundAnchors", function(frame)
    if frame == _G.ChatFrame1 then
      flushOuter(frame)
    end
  end)
end

local function forEachChatFrame(fn)
  local seen = {}
  local function visit(chat)
    if chat and not seen[chat] then
      seen[chat] = true
      fn(chat)
    end
  end
  for i = 1, NUM_CHAT_WINDOWS or 10 do
    visit(_G["ChatFrame" .. i])
  end
  if CHAT_FRAMES then
    for _, name in pairs(CHAT_FRAMES) do
      visit(_G[name])
    end
  end
end

local function applyMessageFade(chat)
  if not chat then
    return
  end
  if chat.SetTimeVisible then
    chat:SetTimeVisible(MESSAGE_STALE)
  end
  if chat.SetFadeDuration then
    chat:SetFadeDuration(LEAVE)
  end
  if chat.SetFading then
    chat:SetFading(true)
  end
  if not chat._shadowUIMessageFade then
    chat._shadowUIMessageFade = true
    if chat.AtBottom and chat.ScrollToBottom and chat:AtBottom() then
      chat:ScrollToBottom()
    elseif chat.GetScrollOffset and chat.SetScrollOffset then
      chat:SetScrollOffset(chat:GetScrollOffset())
    end
  end
end

local function revealMessages(chat)
  applyMessageFade(chat)
  if chat and chat.ResetAllFadeTimes then
    chat:ResetAllFadeTimes()
  end
end

local function revealAllMessages()
  forEachChatFrame(revealMessages)
end

local function hookChat(chat, zen)
  if chat._shadowUIFadeHook or not chat.HookScript then
    return
  end
  chat._shadowUIFadeHook = true
  if chat.EnableMouse then
    chat:EnableMouse(true)
  end
  chat:HookScript("OnEnter", function()
    revealMessages(chat)
    if zen then
      Addon:SetFadeMouseOver(chat, true)
    end
  end)
  chat:HookScript("OnLeave", function()
    if not zen then
      return
    end
    local edit = _G.ChatFrame1EditBox or chat.editBox
    if edit and edit.IsShown and edit:IsShown() then
      return
    end
    Addon:SetFadeMouseOver(chat, false)
  end)
  chat:HookScript("OnMouseDown", function()
    revealMessages(chat)
    if zen then
      Addon:SetFadeMouseOver(chat, true)
    end
  end)
  if not zen then
    return
  end
  local edit = _G.ChatFrame1EditBox or chat.editBox
  if edit and edit.HookScript then
    edit:HookScript("OnShow", function()
      revealAllMessages()
      Addon:SetFadeMouseOver(chat, true)
    end)
    edit:HookScript("OnHide", function()
      if chat.IsMouseOver and chat:IsMouseOver() then
        return
      end
      Addon:SetFadeMouseOver(chat, false)
    end)
  end
end

local function watchNewChatWindows()
  if Addon._chatMessageFadeHook or not hooksecurefunc then
    return
  end
  Addon._chatMessageFadeHook = true
  if FCF_OpenTemporaryWindow then
    hooksecurefunc("FCF_OpenTemporaryWindow", function()
      Addon:SkinChat()
    end)
  end
  if FCF_OpenNewWindow then
    hooksecurefunc("FCF_OpenNewWindow", function()
      Addon:SkinChat()
    end)
  end
end

function Addon:SkinChat()
  for i = 1, NUM_CHAT_WINDOWS or 10 do
    hideBackground(_G["ChatFrame" .. i .. "Background"])
  end

  local chat = _G.ChatFrame1
  if not chat then
    return
  end
  -- Size stays with Blizzard Chat / Edit Mode. The left edge is seated
  -- so the fill touches the screen. Do not set size.
  if FCF_SetWindowColor then
    FCF_SetWindowColor(chat, 0, 0, 0)
  end
  if FCF_SetWindowAlpha then
    FCF_SetWindowAlpha(chat, 0)
  end
  if FCF_SetLocked then
    FCF_SetLocked(chat, true)
  end

  flushOuter(chat)
  padInner(chat)
  local edit = skinEditBox(chat)
  watchBackgroundAnchors()
  local fade, flat = ensureFade(chat, edit)
  local fadeOn = true
  if self.FadeEnabled then
    fadeOn = self:FadeEnabled("chat", true)
  end
  forEachChatFrame(function(frame)
    applyChatFont(frame)
    if fadeOn then
      applyMessageFade(frame)
    elseif frame.SetFading then
      frame:SetFading(false)
    end
    hookChat(frame, frame == chat)
  end)
  watchNewChatWindows()
  if not fadeOn then
    if self.UnregisterFadeHost then
      self:UnregisterFadeHost(chat)
    end
    setWashAlpha(fade, flat, ACTIVE)
    return
  end
  if fade and self.RegisterFadeHost then
    local idle = IDLE
    local delay = LINGER
    local leave = LEAVE
    if self.FadeIdleAlpha then
      idle = self:FadeIdleAlpha("chat")
      delay = self:FadeDelay("chat")
      if self.FadeUsesGlobal and self:FadeUsesGlobal("chat") then
        leave = nil
      end
    end
    self:RegisterFadeHost({
      frame = chat,
      idleAlpha = idle,
      activeAlpha = ACTIVE,
      delay = delay,
      leaveDur = leave,
      useForced = false,
      setAlpha = function(alpha)
        setWashAlpha(fade, flat, alpha)
      end,
    })
  end
end
