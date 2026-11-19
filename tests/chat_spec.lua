-- General chat fill sits on the left screen edge. Fill is a bottom-left
-- background fades after 20s with no mouse or edit-box use. Messages
-- more than 1 minute stale fade to invisible until the frame is used.
-- Size stays with Blizzard Chat.
-- Run: lua tests/chat_spec.lua
local root = (arg and arg[0] or ""):match("^(.*)tests[/\\]") or ""
local Addon = {}
_G.LibStub = function()
  return { GetAddon = function() return Addon end }
end
_G.hooksecurefunc = function(object, method, fn)
  if type(object) == "string" then
    fn = method
    method = object
    object = _G
  end
  local orig = object[method]
  if not orig then
    return
  end
  object[method] = function(...)
    local a, b, c, d, e = orig(...)
    fn(...)
    return a, b, c, d, e
  end
end
_G.InCombatLockdown = function() return false end
_G.UIParent = { name = "UIParent", scripts = {} }
function _G.UIParent:HookScript(event, fn)
  self.scripts[event] = self.scripts[event] or {}
  self.scripts[event][#self.scripts[event] + 1] = fn
end
_G.NUM_CHAT_WINDOWS = 2
_G.CreateFrame = function(_, name, parent, template)
  local frame = {
    name = name,
    parent = parent,
    template = template,
    scripts = {},
    points = {},
    shown = true,
  }
  function frame:SetScript(event, fn) self.scripts[event] = fn end
  function frame:GetScript(event) return self.scripts[event] end
  function frame:RegisterEvent() end
  function frame:SetPoint(point, relative, relativePoint, x, y)
    self.points[#self.points + 1] = { point, relative, relativePoint, x, y }
  end
  function frame:ClearAllPoints() self.points = {} end
  function frame:SetFrameLevel(level) self.level = level end
  function frame:GetFrameLevel() return self.level or 1 end
  function frame:SetFrameStrata(strata) self.strata = strata end
  function frame:SetBackdrop(backdrop) self.backdrop = backdrop end
  function frame:SetBackdropColor() end
  function frame:SetBackdropBorderColor(r, g, b, a)
    self.border = { r, g, b, a }
  end
  function frame:Show() self.shown = true end
  function frame:Hide() self.shown = false end
  function frame:SetParent(parent) self.parent = parent end
  function frame:CreateTexture()
    local tex = { points = {}, a = 1 }
    function tex:SetAllPoints(target) self.all = target end
    function tex:ClearAllPoints() self.points = {} end
    function tex:SetPoint(point, relative, relativePoint, x, y)
      self.points[#self.points + 1] = { point, relative, relativePoint, x, y }
    end
    function tex:SetTexture(file) self.file = file end
    function tex:SetVertexColor(r, g, b, a)
      self.r, self.g, self.b, self.a = r, g, b, a or self.a
      self.vertexA = a or self.vertexA
    end
    function tex:SetColorTexture(r, g, b, a)
      self.r, self.g, self.b, self.a = r, g, b, a
      self.vertexA = a
    end
    function tex:SetAlpha(a) self.a = a end
    function tex:Show() self.shown = true end
    return tex
  end
  return frame
end

local function fakeChat(name)
  local chat = { name = name, points = {}, fontSize = 14, scripts = {}, alpha = 1, mouseOver = false }
  function chat:GetName() return self.name end
  function chat:ClearAllPoints() self.points = {} end
  function chat:SetPoint(point, relative, relativePoint, x, y)
    self.points[#self.points + 1] = { point, relative, relativePoint, x, y }
  end
  function chat:GetPoint(index)
    local point = self.points[index or 1]
    if not point then
      return nil
    end
    return point[1], point[2], point[3], point[4], point[5]
  end
  function chat:SetWidth(width) self.width = width end
  function chat:SetHeight(height) self.height = height end
  function chat:GetWidth() return self.width end
  function chat:GetHeight() return self.height end
  function chat:SetSize(width, height)
    self.width, self.height = width, height
  end
  function chat:SetUserPlaced(placed) self.userPlaced = placed end
  function chat:IsUserPlaced() return self.userPlaced == true end
  function chat:GetFrameStrata() return "LOW" end
  function chat:GetFrameLevel() return 2 end
  function chat:GetParent() return _G.UIParent end
  function chat:GetFont() return "Fonts\\FRIZQT__.TTF", self.fontSize, "" end
  function chat:SetFont(file, size, flags)
    self.fontFile, self.fontSize, self.fontFlags = file, size, flags
  end
  function chat:SetAlpha(a) self.alpha = a end
  function chat:GetAlpha() return self.alpha end
  function chat:IsMouseOver() return self.mouseOver end
  function chat:EnableMouse(on) self.mouse = on end
  function chat:SetClampedToScreen(on) self.clamped = on and true or false end
  function chat:SetClampRectInsets(l, r, t, b)
    self.clampInsets = { l, r, t, b }
  end
  function chat:SetHitRectInsets(l, r, t, b)
    self.hitInsets = { l, r, t, b }
  end
  function chat:SetTextInsets(l, r, t, b)
    self.textInsets = { l, r, t, b }
  end
  function chat:SetFading(on) self.fading = on and true or false end
  function chat:GetFading() return self.fading end
  function chat:SetTimeVisible(seconds) self.timeVisible = seconds end
  function chat:GetTimeVisible() return self.timeVisible end
  function chat:SetFadeDuration(seconds) self.fadeDuration = seconds end
  function chat:GetFadeDuration() return self.fadeDuration end
  function chat:AtBottom() return self.atBottom ~= false end
  function chat:ScrollToBottom()
    self.scrollToBottom = (self.scrollToBottom or 0) + 1
  end
  function chat:ResetAllFadeTimes()
    self.resetFades = (self.resetFades or 0) + 1
  end
  function chat:HookScript(event, fn)
    self.scripts[event] = self.scripts[event] or {}
    self.scripts[event][#self.scripts[event] + 1] = fn
  end
  function chat:CreateTexture()
    local tex = { points = {}, a = 1 }
    function tex:SetAllPoints(target) self.all = target end
    function tex:ClearAllPoints() self.points = {} end
    function tex:SetPoint(point, relative, relativePoint, x, y)
      self.points[#self.points + 1] = { point, relative, relativePoint, x, y }
    end
    function tex:SetTexture(file) self.file = file end
    function tex:SetVertexColor(r, g, b, a)
      self.r, self.g, self.b, self.a = r, g, b, a or self.a
    end
    function tex:SetAlpha(a) self.a = a end
    function tex:Show() self.shown = true end
    chat.shadowUIFade = tex
    return tex
  end
  return chat
end

local function fakeBackground()
  local fill = { shown = true, a = 1, points = {} }
  function fill:SetColorTexture(r, g, b, a)
    self.r, self.g, self.b, self.a = r, g, b, a
  end
  function fill:SetAlpha(a) self.a = a end
  function fill:Show() self.shown = true end
  function fill:Hide() self.shown = false end
  function fill:ClearAllPoints() self.points = {} end
  function fill:SetPoint(point, relative, relativePoint, x, y)
    self.points[#self.points + 1] = { point, relative, relativePoint, x, y }
  end
  return fill
end

local function fakeChrome()
  local region = { shown = true, a = 1, mouse = true }
  function region:SetAlpha(a) self.a = a end
  function region:EnableMouse(on) self.mouse = on and true or false end
  function region:Hide() self.shown = false end
  function region:Show() self.shown = true end
  return region
end

_G.ChatFrame1 = fakeChat("ChatFrame1")
_G.ChatFrame1.Selection = {
  points = {},
}
function _G.ChatFrame1.Selection:ClearAllPoints()
  self.points = {}
end
function _G.ChatFrame1.Selection:SetPoint(point, relative, relativePoint, x, y)
  self.points[#self.points + 1] = { point, relative, relativePoint, x, y }
end
function _G.ChatFrame1:AnchorSelectionFrame()
  self:SetClampRectInsets(-32, 25, 60, -32)
end
_G.ChatFrame1.ScrollBar = fakeChrome()
_G.ChatFrame1.ScrollToBottomButton = fakeChrome()
_G.ChatFrame1.resizeButton = fakeChrome()
_G.ChatFrame1.buttonFrame = fakeChrome()
_G.ChatFrame2 = fakeChat("ChatFrame2")
_G.ChatFrame1Background = fakeBackground()
_G.ChatFrame2Background = fakeBackground()
_G.GENERAL_CHAT_DOCK = {
  primary = _G.ChatFrame1,
  points = {},
}
function _G.GENERAL_CHAT_DOCK:ClearAllPoints()
  self.points = {}
end
function _G.GENERAL_CHAT_DOCK:SetPoint(point, relative, relativePoint, x, y)
  self.points[#self.points + 1] = { point, relative, relativePoint, x, y }
end
_G.ChatFrame1Tab = { name = "ChatFrame1Tab" }
_G.QuickJoinToastButton = {
  name = "QuickJoinToastButton",
  shown = true,
  width = 32,
  points = {},
  scripts = {},
}
function _G.QuickJoinToastButton:GetWidth()
  return self.width
end
function _G.QuickJoinToastButton:IsShown()
  return self.shown
end
function _G.QuickJoinToastButton:ClearAllPoints()
  self.points = {}
end
function _G.QuickJoinToastButton:SetPoint(point, relative, relativePoint, x, y)
  self.points[#self.points + 1] = { point, relative, relativePoint, x, y }
end
function _G.QuickJoinToastButton:HookScript(event, fn)
  self.scripts[event] = self.scripts[event] or {}
  self.scripts[event][#self.scripts[event] + 1] = fn
end
function _G.QuickJoinToastButton:Show()
  self.shown = true
  for _, fn in ipairs(self.scripts.OnShow or {}) do
    fn(self)
  end
end
function _G.QuickJoinToastButton:Hide()
  self.shown = false
  for _, fn in ipairs(self.scripts.OnHide or {}) do
    fn(self)
  end
end
function _G.FCFDock_SetPrimary(dock, chat)
  dock.primary = chat
  dock:ClearAllPoints()
  local bg = _G[chat:GetName() .. "Background"]
  dock:SetPoint("BOTTOMLEFT", bg, "TOPLEFT", 0, 0)
  dock:SetPoint("BOTTOMRIGHT", bg, "TOPRIGHT", 0, 0)
end
_G.FloatingChatFrame_UpdateBackgroundAnchors = function(frame)
  local bg = _G[frame:GetName() .. "Background"]
  if not bg then
    return
  end
  bg:ClearAllPoints()
  bg:SetPoint("TOPLEFT", frame, "TOPLEFT", -2, 3)
  bg:SetPoint("BOTTOMRIGHT", frame, "BOTTOMRIGHT", 2, -6)
  frame:SetClampRectInsets(-35, 35, 38, -50)
end
_G.ChatFrame1EditBoxLeft = fakeChrome()
_G.ChatFrame1EditBoxMid = fakeChrome()
_G.ChatFrame1EditBoxRight = fakeChrome()
_G.ChatFrame1EditBox = {
  name = "ChatFrame1EditBox",
  shown = false,
  scripts = {},
  points = {},
  fontSize = 14,
}
function _G.ChatFrame1EditBox:GetName() return self.name end
function _G.ChatFrame1EditBox:IsShown() return self.shown end
function _G.ChatFrame1EditBox:Show()
  self.shown = true
  for _, fn in ipairs(self.scripts.OnShow or {}) do
    fn(self)
  end
end
function _G.ChatFrame1EditBox:Hide()
  self.shown = false
  for _, fn in ipairs(self.scripts.OnHide or {}) do
    fn(self)
  end
end
function _G.ChatFrame1EditBox:HookScript(event, fn)
  self.scripts[event] = self.scripts[event] or {}
  self.scripts[event][#self.scripts[event] + 1] = fn
end
function _G.ChatFrame1EditBox:ClearAllPoints() self.points = {} end
function _G.ChatFrame1EditBox:SetPoint(point, relative, relativePoint, x, y)
  self.points[#self.points + 1] = { point, relative, relativePoint, x, y }
end
function _G.ChatFrame1EditBox:GetFrameLevel() return 3 end
function _G.ChatFrame1EditBox:SetFrameLevel(level) self.level = level end
function _G.ChatFrame1EditBox:GetFont() return "Fonts\\FRIZQT__.TTF", self.fontSize, "" end
function _G.ChatFrame1EditBox:SetFont(file, size, flags)
  self.fontFile, self.fontSize, self.fontFlags = file, size, flags
end
function _G.ChatFrame1EditBox:SetTextInsets(l, r, t, b)
  self.textInsets = { l, r, t, b }
end
function _G.ChatFrame1EditBox:CreateTexture()
  local tex = { points = {}, a = 1 }
  function tex:SetAllPoints(target) self.all = target end
  function tex:SetColorTexture(r, g, b, a)
    self.r, self.g, self.b, self.a = r, g, b, a
  end
  function tex:Show() self.shown = true end
  _G.ChatFrame1EditBox.shadowUIFill = tex
  return tex
end

function _G.FCF_SetWindowColor(frame, r, g, b)
  frame.windowColor = { r, g, b }
end
function _G.FCF_SetWindowAlpha(frame, alpha)
  frame.windowAlpha = alpha
end
function _G.FCF_SetLocked(frame, locked)
  frame.locked = locked
end
_G.EditModeSystemMixin = {}
function _G.EditModeSystemMixin:ApplySystemAnchor()
  self:SetPoint("BOTTOMLEFT", _G.UIParent, "BOTTOMLEFT", 35, 10)
end
function _G.FCF_OpenTemporaryWindow()
  _G.ChatFrame3 = fakeChat("ChatFrame3")
  _G.CHAT_FRAMES = { "ChatFrame1", "ChatFrame2", "ChatFrame3" }
  return _G.ChatFrame3
end

local chatSettings = {}
function Addon:GetSettings()
  return chatSettings
end

assert(loadfile(root .. "core/easing.lua"))()
assert(loadfile(root .. "skin/chrome.lua"))()
assert(loadfile(root .. "skin/fade.lua"))()
assert(loadfile(root .. "skin/chat.lua"))()
Addon:SkinChat()

local chat = _G.ChatFrame1
local fade = chat.shadowUIFade
local host = chat.shadowUIFadeHost
local edit = _G.ChatFrame1EditBox
local fill = _G.ChatFrame1Background
assert(fill.shown == false, "Blizzard chat background stays hidden")
assert(fill.a == 0, "Blizzard chat background alpha is zero")
assert(chat.windowAlpha == 0, "Blizzard chat window alpha is zero")
assert(fade.file:find("chat_fade", 1, true), "chat fill is the corner fade texture")
assert(math.abs(fade.vertexA - 1) < 0.001, "shipped fill darkness keeps the full corner gradient")
assert(chat.shadowUIFlat and math.abs(chat.shadowUIFlat.vertexA - 0) < 0.001,
  "shipped gradient adds no flat wash")
assert(fade.all == host, "fade covers the host that includes the edit box")
assert(host.points[1][1] == "TOPLEFT" and host.points[1][4] == -12 and host.points[1][5] == 0,
  "fade host keeps the side pad and stops at the window top")
local dock = _G.GENERAL_CHAT_DOCK
assert(dock.points[1][1] == "BOTTOMLEFT" and dock.points[1][2] == fill
  and dock.points[1][4] == 22 and dock.points[1][5] == 0,
  "chat tabs start to the right of the Social button")
assert(dock.points[2][1] == "BOTTOMRIGHT" and dock.points[2][4] == -4
  and dock.points[2][5] == 0,
  "chat tabs sit 4px in from the right of the window")
local social = _G.QuickJoinToastButton
assert(social.points[#social.points][1] == "BOTTOMLEFT"
  and social.points[#social.points][2] == fill
  and social.points[#social.points][4] == -12
  and social.points[#social.points][5] == 0,
  "Social button left edge matches the chat fill")
social:SetPoint("BOTTOMLEFT", chat.buttonFrame, "TOPLEFT", 0, 27)
assert(social.points[#social.points][1] == "BOTTOMLEFT"
  and social.points[#social.points][2] == fill
  and social.points[#social.points][4] == -12,
  "a later Social anchor stays on the chat fill edge")
_G.FCFDock_SetPrimary(dock, chat)
assert(dock.points[1][4] == 22 and dock.points[2][4] == -4,
  "a later dock anchor keeps the Social button on the fill edge")
social:Hide()
assert(dock.points[1][4] == -12, "hiding the Social button puts the tabs on the fill edge")
social:Show()
assert(dock.points[1][4] == 22
  and social.points[#social.points][2] == fill
  and social.points[#social.points][4] == -12,
  "showing the Social button parks it on the chat fill edge")
assert(host.points[2][1] == "BOTTOMRIGHT" and host.points[2][2] == edit
  and host.points[2][4] == 12 and host.points[2][5] == -12,
  "fade host extends 12px past the chat input")
assert(chat.textInsets[1] == 12 and chat.textInsets[4] == 12,
  "chat text has 12px insets")
assert(edit.textInsets[1] == 12 and edit.textInsets[2] == 12,
  "chat input text has 12px side insets")
assert(edit.points[1][1] == "TOPLEFT" and edit.points[1][2] == chat
  and edit.points[1][3] == "BOTTOMLEFT",
  "chat input sits under the message frame")
assert(edit.shadowUIFill.r == 0 and edit.shadowUIFill.a == 0.7,
  "chat input fill is 70% transparent black")
assert(edit.shadowUILortiShadow and edit.shadowUILortiShadow.shadowUIPieces[1].file:find("outer_shadow", 1, true),
  "chat input uses the sliced drop")
assert(math.abs(edit.shadowUILortiShadow.shadowUIPieces[1].a - 0.55) < 0.001,
  "chat input drop is a faded edge")
assert(_G.ChatFrame1EditBoxLeft.shown == false, "Blizzard chat input left art stays hidden")
assert(_G.ChatFrame1EditBoxMid.shown == false, "Blizzard chat input mid art stays hidden")
assert(_G.ChatFrame1EditBoxRight.shown == false, "Blizzard chat input right art stays hidden")
assert(edit.fontSize == 16, "chat input font size matches chat")
assert(math.abs(fade.a - 0.92) < 0.001, "chat fill starts at idle alpha")
assert(chat.alpha == 1, "chat text does not fade with the background")
assert(chat.clamped == true, "chat stays clamped to the screen")
assert(chat.clampInsets[1] == 35 and chat.clampInsets[2] == -35
  and chat.clampInsets[3] == -38 and chat.clampInsets[4] == 50,
  "chat clamp lets the Edit Mode box hang off the left edge")
assert(chat.Selection.points[1][1] == "TOPLEFT" and chat.Selection.points[1][4] == 0
  and chat.Selection.points[1][5] == 60,
  "Edit Mode selection matches the window on the left")
assert(chat.Selection.points[2][1] == "BOTTOMRIGHT" and chat.Selection.points[2][4] == 0
  and chat.Selection.points[2][5] == -32,
  "Edit Mode selection matches the window on the right")
chat:SetClampRectInsets(-32, 25, 60, -32)
assert(chat.clampInsets[1] == 35 and chat.clampInsets[4] == 50,
  "Edit Mode selection clamp must not push the window off the left edge")
chat:AnchorSelectionFrame()
assert(chat.Selection.points[#chat.Selection.points - 1][4] == 0,
  "Edit Mode re-anchor keeps the selection on the window edge")
assert(chat.clampInsets[1] == 35 and chat.clampInsets[4] == 50,
  "Edit Mode re-anchor must not restore the button-column clamp")
assert(chat.hitInsets[1] == 0 and chat.hitInsets[2] == 0
  and chat.hitInsets[3] == 0 and chat.hitInsets[4] == 0,
  "chat hit insets match the visible fill")
assert(_G.ChatFrame1Background.points[1][4] == 0 and _G.ChatFrame1Background.points[1][5] == 0,
  "Blizzard chat background sits flush on the top-left")
assert(_G.ChatFrame1Background.points[2][4] == 0 and _G.ChatFrame1Background.points[2][5] == 0,
  "Blizzard chat background sits flush on the bottom-right")
assert(chat.ScrollBar.shown == false and chat.ScrollBar.mouse == false,
  "chat scrollbar does not keep an invisible right margin")
assert(chat.buttonFrame.shown == false and chat.buttonFrame.mouse == false,
  "chat button frame does not keep an invisible left margin")
assert(chat.resizeButton.shown == false and chat.resizeButton.mouse == false,
  "chat resize grip does not keep an invisible corner margin")
assert(chat.fading == true, "stale chat messages fade when the frame is idle")
assert(chat.timeVisible == 60, "chat messages fade after 1 minute")
assert(math.abs(chat.fadeDuration - 2.5) < 0.001, "chat messages fade out over the leave duration")
assert(chat.scrollToBottom == 1, "existing chat lines pick up the 1 minute fade")
assert(_G.ChatFrame2.fading == true, "Combat Log messages fade after 1 minute")
assert(_G.ChatFrame2.timeVisible == 60, "Combat Log uses the same stale time")
assert(_G.ChatFrame2.scrollToBottom == 1, "existing Combat Log lines pick up the 1 minute fade")
assert(chat.points[#chat.points][1] == "BOTTOMLEFT"
  and chat.points[#chat.points][2] == _G.UIParent
  and chat.points[#chat.points][3] == "BOTTOMLEFT"
  and chat.points[#chat.points][4] == 12
  and chat.points[#chat.points][5] == 0,
  "chat fill starts on the left screen edge")
assert(chat.width == nil and chat.height == nil, "SkinChat must not set chat size")
assert(chat.fontSize == 16, "chat font size matches Currentz")
assert(_G.ChatFrame2.fontSize == 16, "every chat window uses the chat font size")
assert(chat.locked == true, "chat stays locked")
assert(#_G.ChatFrame2.points == 0, "only ChatFrame1 is skinned for place chrome")
assert(_G.ChatFrame2Background.shown == false, "other chat backgrounds stay hidden")

chat:SetWidth(400)
chat:SetHeight(200)
chat:SetPoint("BOTTOMLEFT", _G.UIParent, "BOTTOMLEFT", 35, 80)
assert(chat.points[#chat.points][4] == 12 and chat.points[#chat.points][5] == 80,
  "the Edit Mode 35px anchor seats the fill on the left edge")
assert(chat.width == 400 and chat.height == 200, "seating the corner does not change chat size")

chat:SetPoint("BOTTOMLEFT", 35, 64)
assert(chat.points[#chat.points][4] == 12 and chat.points[#chat.points][5] == 64,
  "a short chat anchor seats the fill on the left edge")

_G.EditModeSystemMixin.ApplySystemAnchor(chat)
assert(chat.points[#chat.points][4] == 12 and chat.points[#chat.points][5] == 10,
  "Edit Mode re-anchor seats the fill on the left edge")

chat.points = { { "BOTTOMLEFT", _G.UIParent, "BOTTOMLEFT", 35, 80 } }
for _, fn in ipairs(_G.UIParent.scripts.OnSizeChanged) do
  fn(_G.UIParent)
end
assert(chat.points[#chat.points][4] == 12 and chat.points[#chat.points][5] == 80,
  "a window resize seats the fill on the left edge")
chat.points = { { "BOTTOMLEFT", _G.UIParent, "BOTTOMLEFT", 35, 80 } }
Addon._chatScreenListener:GetScript("OnEvent")()
assert(chat.points[#chat.points][4] == 12 and chat.points[#chat.points][5] == 80,
  "a display size change keeps the fill on the left edge")

Addon:SkinChat()
assert(chat.points[#chat.points][4] == 12 and chat.points[#chat.points][5] == 80,
  "later SkinChat keeps the corner and the vertical place")
assert(chat.width == 400 and chat.height == 200, "later SkinChat must keep the Edit Mode size")
assert(chat.scrollToBottom == 1, "later SkinChat must not re-scroll chat")
assert(chat.fading == true, "later SkinChat keeps message fade on")

chat.userPlaced = false
Addon:SkinChat()
assert(chat.width == 400 and chat.height == 200, "reload SkinChat must keep Blizzard Chat size")

chat.mouseOver = true
Addon:SkinChat()
assert(chat.fading == true, "SkinChat does not disable fade while the mouse is over chat")
chat.mouseOver = false

for _, fn in ipairs(chat.scripts.OnEnter) do
  fn(chat)
end
Addon:TickFade(0.6)
assert(math.abs(fade.a - 1) < 0.001, "mouse enter darkens the chat fill")
assert(chat.alpha == 1, "mouse enter does not fade chat text")
assert(chat.fading == true, "mouse enter does not disable chat message fade")
assert(chat.resetFades == 1, "mouse enter shows faded chat messages")

for _, fn in ipairs(chat.scripts.OnLeave) do
  fn(chat)
end
Addon:TickFade(20)
Addon:TickFade(2.5)
assert(math.abs(fade.a - 0.92) < 0.001, "after 20s with no use, chat fill slow-fades to idle")
assert(chat.fading == true, "chat messages fade again when the frame is not in use")

for _, fn in ipairs(chat.scripts.OnMouseDown) do
  fn(chat)
end
Addon:TickFade(0.6)
assert(math.abs(fade.a - 1) < 0.001, "mouse down darkens the chat fill")
assert(chat.fading == true, "mouse down does not disable chat message fade")
assert(chat.resetFades == 2, "mouse down shows faded chat messages")

_G.ChatFrame1EditBox:Show()
Addon:TickFade(0)
assert(math.abs(fade.a - 1) < 0.001, "edit box keeps the chat fill active")
assert(chat.fading == true, "edit box does not disable chat message fade")
assert(chat.resetFades == 3, "edit box shows faded chat messages")
assert(_G.ChatFrame2.resetFades == 1, "edit box shows faded messages in every chat window")
for _, fn in ipairs(chat.scripts.OnLeave) do
  fn(chat)
end
Addon:TickFade(20)
assert(math.abs(fade.a - 1) < 0.001, "edit box blocks the linger fade")
_G.ChatFrame1EditBox:Hide()
Addon:TickFade(20)
Addon:TickFade(2.5)
assert(math.abs(fade.a - 0.92) < 0.001, "hiding the edit box starts the linger fade")
assert(chat.fading == true, "hiding the edit box lets stale chat messages fade")

for _, fn in ipairs(_G.ChatFrame2.scripts.OnEnter) do
  fn(_G.ChatFrame2)
end
assert(_G.ChatFrame2.resetFades == 2, "Combat Log mouse enter shows faded messages")
assert(_G.ChatFrame2.fading == true, "Combat Log mouse enter does not disable fade")
assert(math.abs(fade.a - 0.92) < 0.001, "Combat Log enter does not darken General fill")

local whisper = _G.FCF_OpenTemporaryWindow()
assert(whisper.fading == true, "whisper window messages fade after 1 minute")
assert(whisper.timeVisible == 60, "whisper window uses the same stale time")

_G.FloatingChatFrame_UpdateBackgroundAnchors(chat)
assert(chat.clampInsets[1] == 35 and chat.clampInsets[4] == 50,
  "Blizzard background anchors must not restore the left-edge clamp")
assert(_G.ChatFrame1Background.points[1][4] == 0,
  "Blizzard background anchors must stay flush")

local src = assert(io.open(root .. "skin/chat.lua", "r")):read("*a")
assert(not src:find("CHAT_MSG", 1, true), "incoming messages do not drive Chat fade")

chatSettings.chatDarkness = 0.5
chatSettings.chatGradient = 0.5
chatSettings.chatEditAlpha = 0.3
chatSettings.chatEditEdge = 0.2
Addon:SkinChat()
assert(math.abs(fade.vertexA - (0.25 / 0.75)) < 0.001,
  "fill darkness and gradient mix the corner texture")
assert(math.abs(chat.shadowUIFlat.vertexA - 0.25) < 0.001,
  "a lower gradient adds a flat wash")
assert(math.abs(edit.shadowUIFill.a - 0.3) < 0.001, "input fill follows the Chat setting")
assert(math.abs(edit.shadowUILortiShadow.shadowUIPieces[1].a - 0.2) < 0.001, "input edge follows the Chat setting")
chatSettings.chatGradient = 0
chatSettings.chatDarkness = 1
Addon:SkinChat()
assert(math.abs(fade.vertexA - 0) < 0.001, "gradient 0 hides the corner texture")
assert(math.abs(chat.shadowUIFlat.vertexA - 1) < 0.001, "gradient 0 is a flat black fill")
chatSettings.chatDarkness = nil
chatSettings.chatGradient = nil
chatSettings.chatEditAlpha = nil
chatSettings.chatEditEdge = nil
Addon:SkinChat()
assert(math.abs(fade.vertexA - 1) < 0.001, "clearing Chat style restores the corner gradient")
assert(math.abs(edit.shadowUIFill.a - 0.7) < 0.001, "clearing Chat style restores the input fill")
chatSettings.chatFont = "hyperlegible"
chatSettings.chatFontSize = 18
chatSettings.chatFontFlags = "outline"
Addon:SkinChat()
local hyperlegible = "Interface\\AddOns\\ShadowUI\\media\\AtkinsonHyperlegibleNext-Regular.ttf"
assert(chat.fontFile == hyperlegible, "chat can use Atkinson Hyperlegible")
assert(chat.fontSize == 18, "chat size follows the Chat setting")
assert(chat.fontFlags == "OUTLINE", "chat outline follows the Chat setting")
assert(edit.fontFile == hyperlegible and edit.fontSize == 18,
  "input uses the same face and size")
assert(_G.ChatFrame2.fontFile == hyperlegible and _G.ChatFrame2.fontSize == 18,
  "other chat windows use the same face and size")
assert(chat.fading == true, "a font change keeps message fade")
chatSettings.chatFont = "missing"
chatSettings.chatFontFlags = "missing"
chatSettings.chatFontSize = nil
Addon:SkinChat()
assert(chat.fontFile == "Fonts\\FRIZQT__.TTF", "an unknown face keeps the client font")
assert(chat.fontSize == 16, "clearing size restores 16")
assert(chat.fontFlags == "", "an unknown outline keeps the client outline")
local fontPath = root .. "media/AtkinsonHyperlegibleNext-Regular.ttf"
local fontBytes = assert(io.open(fontPath, "rb")):read("*a")
assert(fontBytes:sub(1, 4) == "\0\1\0\0", "Atkinson Hyperlegible Next is a TrueType font")
local function be16(buf, offset)
  local hi, lo = buf:byte(offset + 1, offset + 2)
  local n = hi * 256 + lo
  if n >= 32768 then
    n = n - 65536
  end
  return n
end
local function beu16(buf, offset)
  local hi, lo = buf:byte(offset + 1, offset + 2)
  return hi * 256 + lo
end
local function beu32(buf, offset)
  local a, b, c, d = buf:byte(offset + 1, offset + 4)
  return ((a * 256 + b) * 256 + c) * 256 + d
end
local tables = {}
local count = beu16(fontBytes, 4)
for i = 0, count - 1 do
  local at = 12 + i * 16
  tables[fontBytes:sub(at + 1, at + 4)] = beu32(fontBytes, at + 8)
end
local upem = beu16(fontBytes, tables["head"] + 18)
local asc = be16(fontBytes, tables["hhea"] + 4)
local desc = be16(fontBytes, tables["hhea"] + 6)
local gap = be16(fontBytes, tables["hhea"] + 8)
local winA = beu16(fontBytes, tables["OS/2"] + 74)
local winD = beu16(fontBytes, tables["OS/2"] + 76)
assert(asc - desc + gap == upem, "chat font line box matches the em")
assert(winA + winD == upem, "chat font Win line box matches the em")
assert(beu16(fontBytes, tables["hhea"] + 10) == 1060, "chat font is condensed so letters are not wide")
local license = assert(io.open(root .. "media/AtkinsonHyperlegible-OFL.txt", "r")):read("*a")
assert(license:find("SIL OPEN FONT LICENSE", 1, true), "Atkinson Hyperlegible keeps its OFL license")
local fadePath = root .. "media/chat_fade.tga"
local fadeTex = assert(io.open(fadePath, "rb"))
local tga = fadeTex:read("*a")
fadeTex:close()
local function u16(offset)
  return tga:byte(offset) + tga:byte(offset + 1) * 256
end
local function pixel(x, y)
  local width = u16(13)
  local i = 19 + (y * width + x) * 4
  local b, g, r, a = tga:byte(i, i + 3)
  return r, g, b, a
end
assert(u16(13) == 256 and u16(15) == 256, "chat_fade.tga is a 2D gradient")
local _, _, _, bl = pixel(0, 0)
local _, _, _, br = pixel(255, 0)
local _, _, _, tl = pixel(0, 255)
local _, _, _, tr = pixel(255, 255)
assert(bl == 255, "bottom-left of the fade is solid black alpha")
assert(br >= 32 and br <= 38 and tl >= 32 and tl <= 38 and tr >= 32 and tr <= 38,
  "top and right of the fade stay slightly black")
assert(bl > br and bl > tl, "the fade is darkest at the bottom-left")

print("chat_spec OK")
