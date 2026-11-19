-- FadeDriver fades a host to active alpha in 0.017s on hover, combat, and
-- Edit Mode. Leave is 0.4s, and an optional delay can linger before leave. The OnUpdate
-- driver is off when every host is at rest. Character fadeDelay holds full
-- alpha after the pointer leaves, then the 0.4s leave runs. A polled micro menu or bag bar
-- keeps the driver on, and a button under the pointer counts as hover. Per-Bar
-- fadeIdle and the micro menu and bag bar microFadeIdle register as hosts.
-- Fade settings do not replace those idles. Empty Action Slots stay at alpha 0.
-- Run: lua tests/fade_spec.lua
local root = (arg and arg[0] or ""):match("^(.*)tests[/\\]") or ""
local Addon = {}
_G.LibStub = function(name)
  if name == "LibActionButton-1.0" then
    return { RegisterCallback = function() end }
  end
  return { GetAddon = function() return Addon end }
end
_G.InCombatLockdown = function() return false end

local driver
_G.CreateFrame = function()
  driver = { scripts = {} }
  function driver:SetScript(event, fn) self.scripts[event] = fn end
  function driver:GetScript(event) return self.scripts[event] end
  function driver:RegisterEvent() end
  return driver
end

local function fakeFrame(name)
  local frame = { name = name, alpha = 1, shown = true, mouseOver = false }
  function frame:SetAlpha(a) self.alpha = a end
  function frame:GetAlpha() return self.alpha end
  function frame:IsShown() return self.shown end
  function frame:IsMouseOver() return self.mouseOver end
  function frame:EnableMouse() end
  function frame:SetScript() end
  function frame:HookScript() end
  function frame:Show() self.shown = true end
  function frame:Hide() self.shown = false end
  return frame
end

assert(loadfile(root .. "core/easing.lua"))()
assert(loadfile(root .. "skin/fade.lua"))()

local host = fakeFrame("bar1")
Addon:RegisterFadeHost({
  frame = host,
  idleAlpha = 0.4,
  activeAlpha = 1,
})
assert(math.abs(host.alpha - 0.4) < 0.001, "a new host snaps to idle alpha")
assert(not Addon:FadeDriverRunning(), "driver is off at rest")

Addon:SetFadeMouseOver(host, true)
assert(math.abs(host.alpha - 0.4) < 0.001, "mouseover waits for the fade in")
assert(Addon:FadeDriverRunning(), "mouseover starts the driver")
Addon:TickFade(0.017)
assert(math.abs(host.alpha - 1) < 0.001, "fade in reaches active alpha in 0.017s")
assert(not Addon:FadeDriverRunning(), "driver stops at active rest")

Addon:SetFadeMouseOver(host, false)
Addon:TickFade(0.05)
assert(host.alpha < 1 and host.alpha > 0.4, "leave is still in progress at 0.05s")
local mid = host.alpha
Addon:SetFadeMouseOver(host, true)
assert(math.abs(host.alpha - mid) < 0.001, "hover starts the fade in from the current alpha")
Addon:TickFade(0.017)
assert(math.abs(host.alpha - 1) < 0.001, "a hover during leave finishes in 0.017s")
assert(not Addon:FadeDriverRunning(), "driver stops when the fade in ends")

Addon:SetFadeMouseOver(host, false)
Addon:TickFade(0.4)
assert(math.abs(host.alpha - 0.4) < 0.001, "leave reaches idle alpha in 0.4s")
assert(not Addon:FadeDriverRunning(), "driver stops at idle rest")

local delayed = fakeFrame("chat")
Addon:RegisterFadeHost({
  frame = delayed,
  idleAlpha = 0.35,
  activeAlpha = 0.85,
  delay = 20,
  leaveDur = 2.5,
  useForced = false,
})
Addon:SetFadeMouseOver(delayed, true)
Addon:TickFade(0.6)
assert(math.abs(delayed.alpha - 0.85) < 0.001, "delayed host reaches active alpha")
Addon:SetFadeMouseOver(delayed, false)
Addon:TickFade(19)
assert(math.abs(delayed.alpha - 0.85) < 0.001, "linger delay keeps active alpha")
Addon:TickFade(1)
Addon:TickFade(2.5)
assert(math.abs(delayed.alpha - 0.35) < 0.001, "after delay, leave reaches idle in 2.5s")
_G.InCombatLockdown = function() return true end
Addon:WakeFadeDriver()
Addon:TickFade(0.6)
assert(math.abs(delayed.alpha - 0.35) < 0.001, "a host that ignores combat stays at idle")
_G.InCombatLockdown = function() return false end

local combat = fakeFrame("bar2")
Addon:RegisterFadeHost({
  frame = combat,
  idleAlpha = 0.2,
  activeAlpha = 1,
})
_G.InCombatLockdown = function() return true end
Addon:WakeFadeDriver()
Addon:TickFade(0.6)
assert(math.abs(combat.alpha - 1) < 0.001, "combat forces active alpha")
_G.InCombatLockdown = function() return false end
Addon:TickFade(0.4)
assert(math.abs(combat.alpha - 0.2) < 0.001, "leaving combat starts the leave")

assert(loadfile(root .. "bars/button.lua"))()

local bar1 = fakeFrame("ShadowUIBar1")
local bar2 = fakeFrame("ShadowUIBar2")
local empty = fakeFrame("slot")
empty.setAlphaCalls = 0
function empty:SetAlpha(a)
  self.alpha = a
  self.setAlphaCalls = self.setAlphaCalls + 1
end
function empty:HasAction() return false end
function empty:HookScript() end
bar1.buttons = { empty }
bar2.buttons = {}
Addon.bars = { bar1 = bar1, bar2 = bar2 }
Addon:ApplyBarFades({
  layout = {
    bar1 = { fadeIdle = 0.25 },
    bar2 = { fadeIdle = 1 },
  },
})
assert(math.abs(bar1.alpha - 0.25) < 0.001, "Bar 1 uses its Layout fadeIdle")
assert(math.abs(bar2.alpha - 1) < 0.001, "Bar 2 with fadeIdle 1 stays opaque")
Addon:PaintEmptySlotVisibility(empty)
assert(empty.alpha == 0, "an empty Action Slot stays at alpha 0")
local emptyCalls = empty.setAlphaCalls
Addon:SetFadeMouseOver(bar1, true)
Addon:TickFade(0.6)
assert(math.abs(bar1.alpha - 1) < 0.001, "mouseover raises Bar 1 to 1")
assert(math.abs(bar2.alpha - 1) < 0.001, "Bar 2 stays opaque while Bar 1 fades in")
assert(empty.alpha == 0, "fade does not show an empty Action Slot")
assert(empty.setAlphaCalls == emptyCalls, "fade does not SetAlpha on LAB buttons")

Addon.editMode = true
Addon:WakeFadeDriver()
Addon:TickFade(0.6)
assert(math.abs(bar1.alpha - 1) < 0.001, "Layout Edit Mode raises Bar fade")
Addon.editMode = false
Addon.keybindMode = true
Addon:WakeFadeDriver()
Addon:TickFade(0)
assert(math.abs(bar1.alpha - 1) < 0.001, "Keybind Edit Mode keeps Bar fade active")
Addon.keybindMode = false

_G.MicroMenuContainer = fakeFrame("MicroMenuContainer")
_G.BagsBar = fakeFrame("BagsBar")
local microButton = fakeFrame("CharacterMicroButton")
local bagButton = fakeFrame("MainMenuBarBackpackButton")
function _G.MicroMenuContainer:GetChildren()
  return microButton
end
function _G.BagsBar:GetChildren()
  return bagButton
end
function Addon:GetSettings()
  return { useShadowUIMenu = true, microFadeIdle = 0.5 }
end
Addon:ApplyMicroFade()
assert(math.abs(_G.MicroMenuContainer.alpha - 0.5) < 0.001, "micro bar uses Character fade idle")
assert(math.abs(_G.BagsBar.alpha - 0.5) < 0.001, "bag bar uses Character fade idle")
assert(Addon:FadeDriverRunning(), "micro fade keeps polling while idle")
Addon:TickFade(0)
assert(Addon:FadeDriverRunning(), "an idle poll does not stop the driver")
_G.MicroMenuContainer.mouseOver = true
Addon:TickFade(0.017)
assert(math.abs(_G.MicroMenuContainer.alpha - 1) < 0.001, "micro bar mouseover raises to 1")
assert(math.abs(_G.BagsBar.alpha - 0.5) < 0.001, "bag bar stays at idle when the mouse is on the micro bar")
_G.MicroMenuContainer.mouseOver = false
Addon:TickFade(0.4)
assert(math.abs(_G.MicroMenuContainer.alpha - 0.5) < 0.001, "micro bar returns to idle after the pointer leaves")
microButton.mouseOver = true
Addon:TickFade(0.017)
assert(math.abs(_G.MicroMenuContainer.alpha - 1) < 0.001, "a micro button hover shows the bar")
assert(math.abs(_G.BagsBar.alpha - 0.5) < 0.001, "a micro button does not show the bag bar")
microButton.mouseOver = false
bagButton.mouseOver = true
Addon:TickFade(0.017)
assert(math.abs(_G.BagsBar.alpha - 1) < 0.001, "a bag button hover shows the bag bar")
assert(Addon:FadeDriverRunning(), "bag button hover leaves the poll running")

local artCalls = 0
_G.MainMenuBarArtFrame = fakeFrame("MainMenuBarArtFrame")
function _G.MainMenuBarArtFrame:SetAlpha()
  artCalls = artCalls + 1
end
local buttonCalls = 0
_G.ActionButton1 = fakeFrame("ActionButton1")
function _G.ActionButton1:SetAlpha()
  buttonCalls = buttonCalls + 1
end
_G.MainMenuBar = fakeFrame("MainMenuBar")
_G.MultiBarBottomLeft = fakeFrame("MultiBarBottomLeft")
_G.BuffFrame = fakeFrame("BuffFrame")
_G.DebuffFrame = fakeFrame("DebuffFrame")
_G.MinimapCluster = fakeFrame("MinimapCluster")
_G.PartyMemberFrame1 = fakeFrame("PartyMemberFrame1")
_G.EssentialCooldownViewer = fakeFrame("EssentialCooldownViewer")
_G.TargetFrame = fakeFrame("TargetFrame")
_G.FocusFrame = fakeFrame("FocusFrame")
_G.PlayerCastingBarFrame = fakeFrame("PlayerCastingBarFrame")
_G.ExtraActionBarFrame = fakeFrame("ExtraActionBarFrame")
_G.ObjectiveTrackerFrame = fakeFrame("ObjectiveTrackerFrame")
_G.StanceBar = fakeFrame("StanceBar")
_G.MainStatusTrackingBarContainer = fakeFrame("MainStatusTrackingBarContainer")
_G.MainMenuExpBar = fakeFrame("MainMenuExpBar")
_G.StatusTrackingBarManager = fakeFrame("StatusTrackingBarManager")
local trackingCalls = 0
function _G.StatusTrackingBarManager:SetAlpha()
  trackingCalls = trackingCalls + 1
end
function _G.StanceBar:GetParent()
  return _G.MainMenuBar
end
local fadeChar = {
  useShadowUIMenu = true,
  microFadeIdle = 0.5,
  fadeIdle = 0.2,
  fades = {
    bars = true,
    bar1 = true,
    buffs = true,
    minimap = true,
    party = true,
    cooldowns = true,
    target = true,
    focus = true,
    cast = true,
    extra = true,
    tracker = true,
    stance = true,
    micro = true,
    experience = true,
  },
  fadeElements = {
    bar1 = { useGlobal = false, idle = 0.15, delay = 0 },
    micro = { useGlobal = false, idle = 0.1, delay = 4 },
  },
}
function Addon:GetSettings()
  return fadeChar
end
Addon:SetFadeMouseOver(bar1, false)
Addon:ApplyChromeFades({
  layout = {
    bar1 = { fadeIdle = 0.25 },
    bar2 = { fadeIdle = 1 },
  },
})
Addon:TickFade(0.6)
assert(math.abs(bar1.alpha - 0.25) < 0.001, "Bar 1 keeps its Layout fadeIdle")
assert(math.abs(bar2.alpha - 1) < 0.001, "Bar 2 keeps its Layout fadeIdle")
assert(_G.MainMenuBar.alpha == 1, "Fade settings do not fade the main bar")
assert(_G.MultiBarBottomLeft.alpha == 1, "Fade settings do not fade the bottom-left bar")
assert(artCalls == 0, "fade does not SetAlpha MainMenuBar art")
assert(buttonCalls == 0, "fade does not SetAlpha an ActionButton")
assert(math.abs(_G.BuffFrame.alpha - 0.2) < 0.001, "buffs fade")
assert(math.abs(_G.DebuffFrame.alpha - 0.2) < 0.001, "debuffs fade")
assert(math.abs(_G.MinimapCluster.alpha - 0.2) < 0.001, "minimap fades")
assert(_G.PartyMemberFrame1.alpha == 1, "party frames stay visible")
assert(_G.EssentialCooldownViewer.alpha == 1, "cooldown viewers stay visible")
assert(_G.TargetFrame.alpha == 1, "the Target Frame stays visible")
assert(_G.FocusFrame.alpha == 1, "the Focus Frame stays visible")
assert(_G.PlayerCastingBarFrame.alpha == 1, "the cast bar stays visible")
assert(_G.ExtraActionBarFrame.alpha == 1, "the Extra Action Button stays visible")
assert(_G.ObjectiveTrackerFrame.alpha == 1, "the objective tracker stays visible")
assert(math.abs(_G.StanceBar.alpha - 0.2) < 0.001, "the stance bar fades on its own")
assert(math.abs(_G.MainStatusTrackingBarContainer.alpha - 0.2) < 0.001, "experience bar fades")
assert(math.abs(_G.MainMenuExpBar.alpha - 0.2) < 0.001, "classic experience bar fades")
assert(trackingCalls == 0, "fade does not SetAlpha StatusTrackingBarManager")
assert(math.abs(_G.MicroMenuContainer.alpha - 0.5) < 0.001, "micro bar keeps Micro and bag fade idle")

fadeChar.fades.bars = false
fadeChar.fades.minimap = false
fadeChar.fades.experience = false
Addon:ApplyElementFades()
assert(math.abs(_G.MainMenuBar.alpha - 1) < 0.001, "action bar toggle off restores the bar")
assert(math.abs(_G.MinimapCluster.alpha - 1) < 0.001, "minimap toggle off restores the cluster")
assert(math.abs(_G.MainStatusTrackingBarContainer.alpha - 1) < 0.001, "experience toggle off restores the bar")
assert(trackingCalls == 0, "restoring the experience bar does not SetAlpha the manager")
assert(math.abs(_G.StanceBar.alpha - 0.2) < 0.001, "stance toggle keeps the stance bar faded")
assert(not Addon:FadeEnabled("player"), "a missing Fade toggle stays off")
assert(not Addon:FadeEnabled("chat"), "Chat has no Fade toggle")

fadeChar.fadeDelay = 2
fadeChar.fades.buffs = true
Addon:ApplyElementFades()
_G.BuffFrame.mouseOver = true
Addon:TickFade(0.017)
assert(math.abs(_G.BuffFrame.alpha - 1) < 0.001, "hover raises buffs to full alpha")
_G.BuffFrame.mouseOver = false
Addon:TickFade(1.5)
assert(math.abs(_G.BuffFrame.alpha - 1) < 0.001, "fade delay keeps buffs fully opaque")
Addon:TickFade(0.4)
assert(math.abs(_G.BuffFrame.alpha - 1) < 0.001, "fade delay is still running at 1.9s")
Addon:TickFade(0.1)
assert(_G.BuffFrame.alpha < 1 and _G.BuffFrame.alpha > 0.2, "buffs start to fade after the delay")
Addon:TickFade(0.3)
assert(math.abs(_G.BuffFrame.alpha - 0.2) < 0.001, "buffs reach Fade idle after the fade out")
_G.BuffFrame.mouseOver = true
Addon:TickFade(0.005)
assert(_G.BuffFrame.alpha < 1, "fade in is still running")
_G.BuffFrame.mouseOver = false
Addon:TickFade(0.02)
assert(math.abs(_G.BuffFrame.alpha - 1) < 0.001, "leave during fade in still reaches full alpha")
Addon:TickFade(0.05)
assert(math.abs(_G.BuffFrame.alpha - 1) < 0.001, "that hover still gets the full delay")

fadeChar.fades.minimap = true
fadeChar.fadeIdle = 0.2
fadeChar.fadeDelay = 2
fadeChar.fadeElements = {
  buffs = { useGlobal = false, idle = 0.55, delay = 1 },
}
assert(not Addon:FadeUsesGlobal("buffs"), "buffs can leave global fade settings")
assert(Addon:FadeUsesGlobal("minimap"), "minimap keeps global fade settings")
assert(math.abs(Addon:FadeIdleAlpha("buffs") - 0.55) < 0.001, "buffs use their own idle")
assert(Addon:FadeDelay("buffs") == 1, "buffs use their own delay")
assert(math.abs(Addon:FadeIdleAlpha("minimap") - 0.2) < 0.001, "minimap uses Fade idle")
assert(Addon:FadeDelay("minimap") == 2, "minimap uses Fade delay")
Addon:ApplyElementFades()
_G.BuffFrame.mouseOver = true
_G.MinimapCluster.mouseOver = true
Addon:TickFade(0.017)
assert(math.abs(_G.BuffFrame.alpha - 1) < 0.001, "own-settings buffs rise to full alpha")
assert(math.abs(_G.MinimapCluster.alpha - 1) < 0.001, "global minimap rises to full alpha")
_G.BuffFrame.mouseOver = false
_G.MinimapCluster.mouseOver = false
Addon:TickFade(0.9)
assert(math.abs(_G.BuffFrame.alpha - 1) < 0.001, "buff delay keeps buffs opaque")
assert(math.abs(_G.MinimapCluster.alpha - 1) < 0.001, "global delay keeps the minimap opaque")
Addon:TickFade(0.1)
assert(_G.BuffFrame.alpha < 1, "buffs fade after their own delay")
assert(math.abs(_G.MinimapCluster.alpha - 1) < 0.001, "minimap is still in the global delay")
Addon:TickFade(0.3)
assert(math.abs(_G.BuffFrame.alpha - 0.55) < 0.001, "buffs reach their own idle")

fadeChar.fades.bars = nil
fadeChar.fades.bar1 = true
fadeChar.fades.bar2 = true
fadeChar.fadeDelay = 0
fadeChar.fadeElements.bar1 = { useGlobal = false, idle = 0.15, delay = 0 }
Addon:ApplyBarFades({
  layout = {
    bar1 = { fadeIdle = 1 },
    bar2 = { fadeIdle = 0.4 },
  },
})
Addon:ApplyElementFades()
Addon:SetFadeMouseOver(bar1, false)
Addon:SetFadeMouseOver(bar2, false)
_G.MainMenuBar.mouseOver = false
_G.MultiBarBottomLeft.mouseOver = false
Addon:TickFade(0.4)
assert(math.abs(bar1.alpha - 1) < 0.001, "Bar 1 ignores Fade idle")
assert(_G.MainMenuBar.alpha == 1, "the main bar ignores Fade idle")
assert(math.abs(bar2.alpha - 0.4) < 0.001, "Bar 2 keeps Layout fade idle")
assert(_G.MultiBarBottomLeft.alpha == 1, "the bottom-left bar ignores Fade idle")

print("fade_spec OK")
