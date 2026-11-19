-- Options panel keeps account settings and edit sessions.
-- Action bars and named Profiles live off this pane.
-- Action Slot and Micro Cluster icons stay square. Loadouts are gone.
-- Run: lua tests/options_bars_spec.lua
local root = (arg and arg[0] or ""):match("^(.*)tests[/\\]") or ""
local Addon = {}
local registered
local blizApp, blizName
_G.Settings = { RegisterAddOnCategory = function() end }
_G.LibStub = function(name)
  if name == "AceAddon-3.0" then
    return { GetAddon = function() return Addon end }
  end
  if name == "AceConfig-3.0" then
    return {
      RegisterOptionsTable = function(_, _, opts)
        registered = opts
      end,
    }
  end
  if name == "AceConfigDialog-3.0" then
    return {
      Open = function() end,
      Close = function() end,
      SetDefaultSize = function() end,
      AddToBlizOptions = function(_, app, name)
        blizApp, blizName = app, name
      end,
    }
  end
  if name == "AceConfigRegistry-3.0" then
    return { NotifyChange = function() end }
  end
end

local char = {}
local applied = 0

function Addon:GetSettings()
  return char
end
function Addon:ApplyAll()
  applied = applied + 1
end
function Addon:GetDB()
  return { layout = {}, keybinds = {}, actions = {} }
end
function Addon:GetPlayerClass()
  return "MAGE"
end
function Addon:ToggleEditMode() end
function Addon:ToggleKeybindMode() end

assert(loadfile(root .. "core/resolve.lua"))()
assert(loadfile(root .. "options/nav.lua"))()
assert(loadfile(root .. "options/config.lua"))()
assert(blizApp == "ShadowUI" and blizName == "ShadowUI", "options register under Blizzard AddOns before /shadowui")
Addon:OpenOptions()
assert(blizApp == "ShadowUI" and blizName == "ShadowUI", "opening options does not register a second AddOns category")

assert(registered.args.bars == nil, "options have no Action bars group")
assert(registered.args.general.args.hardLockActionSlots == nil, "options have no hard lock")
assert(registered.args.profiles == nil, "options have no Profiles group")
assert(registered.args.cooldown == nil, "options have no Cooldown manager")
assert(registered.args.placeDeck == nil, "Place Action Deck is gone")
assert(registered.args.deck == nil, "options have no Action Deck group")
assert(registered.args.loadouts == nil, "options have no Loadouts")
assert(not registered.args.general.args.shiftAndPrune, "Shift and Prune is not a General action")
assert(registered.args.general.args.microFadeIdle, "options expose Micro Cluster fade idle")
assert(registered.args.general.args.darkness, "options expose Darkness")
assert(not registered.args.general.args.xpFadeIdle, "options have no Experience bar opacity")
assert(registered.args.general.args.microIconShape == nil, "options have no Micro Cluster shape")
assert(registered.args.general.args.useShadowUIMinimap, "options expose ShadowUI minimap toggle")
assert(registered.args.general.args.microFadeIdle.get() == 1, "Micro Cluster fade idle defaults to 1")
assert(registered.args.general.args.darkness.get() == 1, "Darkness defaults to 1")
assert(registered.args.general.args.useShadowUIMinimap.get() == true, "ShadowUI minimap defaults on")
assert(registered.args.general.args.moveEnemyCastBar.name == "Move enemy cast bar",
  "options can move the Blizzard enemy cast bar")
assert(registered.args.general.args.resetEnemyCastBar.name == "Use Blizzard place",
  "options can put the enemy cast bar back")
local moved = 0
function Addon:ToggleEnemyCastBar()
  moved = moved + 1
end
registered.args.general.args.moveEnemyCastBar.func()
assert(moved == 1, "Move enemy cast bar starts a drag")
assert(registered.args.general.args.useOneBag, "options expose One bag button")
assert(registered.args.general.args.useOneBag.get() == true, "One bag button defaults on")
assert(not registered.args.general.args.showExperienceBar, "options have no Experience bar toggle")
assert(registered.args.general.args.resetLayer.name == "Reset Profile", "reset clears the Profile")

registered.args.general.args.microFadeIdle.set(nil, 0.3)
assert(char.microFadeIdle == 0.3, "Micro Cluster fade idle writes the account")
assert(applied == 1, "Micro Cluster fade idle applies")
registered.args.general.args.darkness.set(nil, 0.5)
assert(char.darkness == 0.5, "Darkness writes the account")
assert(applied == 2, "Darkness applies")
registered.args.general.args.useShadowUIMinimap.set(nil, false)
assert(char.useShadowUIMinimap == false, "ShadowUI minimap toggle writes the account")
assert(applied == 3, "ShadowUI minimap toggle applies")
registered.args.general.args.useOneBag.set(nil, false)
assert(char.useOneBag == false, "One bag button writes the account")
assert(applied == 4, "One bag button applies")

assert(registered.args.fade, "options expose a Fade group")
assert(registered.args.fade.args.cooldowns.name == "Cooldown manager",
  "Fade holds a Cooldown manager group")
assert(registered.args.fade.args.cooldowns.inline == true, "Cooldown manager stays on the Fade page")
assert(registered.args.cooldown == nil, "Fade is not a Cooldown manager group")
assert(registered.args.fade.args.fadeIdle.get() == 0, "Fade idle defaults to 0")
assert(registered.args.fade.args.fadeDelay.get() == 0, "Fade delay defaults to 0")
assert(registered.args.fade.args.bars == nil, "Fade lists each Bar by number")
local bar1 = registered.args.fade.args.bar1
local chat = registered.args.fade.args.chat
local details = registered.args.fade.args.details
assert(bar1.name == "Bar 1", "Bar 1 is named by number")
assert(registered.args.fade.args.bar10.name == "Bar 10", "Bar 10 is named by number")
assert(bar1.args.enabled.get() == false, "Bar 1 fade defaults off")
assert(bar1.args.idle and bar1.args.delay, "Bar 1 shows idle and delay sliders")
assert(bar1.args.useGlobal, "Bar 1 shows a global toggle")
assert(chat.args.enabled.get() == true, "Chat fade defaults on")
assert(details.args.enabled.get() == true, "Details fade defaults on")
assert(registered.args.fade.args.minimap, "Fade can target the minimap")
assert(registered.args.fade.args.buffs, "Fade can target buffs")
assert(registered.args.fade.args.party, "Fade can target party frames")
assert(registered.args.fade.args.player, "Fade can target the Player Frame")
assert(registered.args.fade.args.cast, "Fade can target the cast bar")
assert(registered.args.fade.args.tracker, "Fade can target the objective tracker")
assert(registered.args.fade.args.experience.name == "Experience bar",
  "Fade can target the Experience bar")
assert(registered.args.fade.args.experience.args.enabled.get() == false, "Experience bar fade defaults off")
bar1.args.enabled.set(nil, true)
assert(char.fades.bar1 == true, "Bar 1 fade writes the account")
assert(applied == 5, "Action bar fade applies")
registered.args.fade.args.fadeIdle.set(nil, 0.25)
assert(char.fadeIdle == 0.25, "Fade idle writes the account")
assert(applied == 6, "Fade idle applies")
registered.args.fade.args.fadeDelay.set(nil, 1.5)
assert(char.fadeDelay == 1.5, "Fade delay writes the account")
assert(applied == 7, "Fade delay applies")
chat.args.enabled.set(nil, false)
assert(char.fades.chat == false, "Chat fade toggle writes the account")
assert(bar1.args.useGlobal.get() == true, "Bar 1 uses global fade settings")
assert(bar1.args.idle.disabled(), "Bar 1 idle stays locked while global is on")
assert(bar1.args.delay.disabled(), "Bar 1 delay stays locked while global is on")
assert(bar1.args.idle.get() == 0.25, "Bar 1 idle shows Fade idle while global is on")
bar1.args.useGlobal.set(nil, false)
assert(char.fadeElements.bar1.useGlobal == false, "Bar 1 can leave global fade settings")
assert(char.fadeElements.bar1.idle == 0.25, "leaving global copies Fade idle")
assert(char.fadeElements.bar1.delay == 1.5, "leaving global copies Fade delay")
assert(applied == 9, "Bar 1 fade settings apply")
assert(not bar1.args.idle.disabled(), "Bar 1 idle unlocks when global is off")
bar1.args.idle.set(nil, 0.4)
assert(char.fadeElements.bar1.idle == 0.4, "Bar 1 idle writes the account")
bar1.args.delay.set(nil, 3)
assert(char.fadeElements.bar1.delay == 3, "Bar 1 delay writes the account")
assert(chat.args.useGlobal.get() == false, "Chat starts with its own fade settings")
assert(chat.args.idle.get() == 0.92, "Chat idle defaults to 0.92")
assert(chat.args.delay.get() == 20, "Chat delay defaults to 20")
assert(details.args.idle.get() == 0.35, "Details idle defaults to 0.35")
assert(not chat.args.idle.disabled(), "Chat idle stays unlocked with its own settings")

assert(registered.args.chat, "options expose a Chat group")
assert(registered.args.chat.name == "Chat", "Chat is the frame style group")
assert(registered.args.chat.args.chatDarkness.get() == 1, "Chat fill darkness defaults to 1")
assert(registered.args.chat.args.chatGradient.get() == 1, "Chat gradient defaults to 1")
assert(math.abs(registered.args.chat.args.chatEditAlpha.get() - 0.7) < 0.001,
  "Chat input fill defaults to 0.7")
assert(math.abs(registered.args.chat.args.chatEditEdge.get() - 0.55) < 0.001,
  "Chat input edge defaults to 0.55")
local chatApplied = applied
registered.args.chat.args.chatDarkness.set(nil, 0.4)
assert(char.chatDarkness == 0.4, "Chat fill darkness writes the account")
assert(applied == chatApplied + 1, "Chat fill darkness applies")
registered.args.chat.args.chatGradient.set(nil, 0.25)
assert(char.chatGradient == 0.25, "Chat gradient writes the account")
registered.args.chat.args.chatEditAlpha.set(nil, 0.3)
assert(math.abs(char.chatEditAlpha - 0.3) < 0.001, "Chat input fill writes the account")
registered.args.chat.args.chatEditEdge.set(nil, 0.1)
assert(math.abs(char.chatEditEdge - 0.1) < 0.001, "Chat input edge writes the account")
assert(registered.args.chat.args.chatFont.get() == "blizzard", "Chat font defaults to the client face")
assert(registered.args.chat.args.chatFontSize.get() == 16, "Chat font size defaults to 16")
assert(registered.args.chat.args.chatFontFlags.get() == "blizzard", "Chat outline defaults to the client outline")
assert(registered.args.chat.args.chatFont.values.hyperlegible == "Atkinson Hyperlegible",
  "Chat font offers Atkinson Hyperlegible")
assert(registered.args.chat.args.chatFont.values.arial == nil, "Chat font has no Arial Narrow")
assert(registered.args.chat.args.chatFont.values.friz == nil, "Chat font has no Friz Quadrata")
registered.args.chat.args.chatFont.set(nil, "hyperlegible")
assert(char.chatFont == "hyperlegible", "Chat font writes the account")
registered.args.chat.args.chatFontSize.set(nil, 18)
assert(char.chatFontSize == 18, "Chat font size writes the account")
registered.args.chat.args.chatFontFlags.set(nil, "outline")
assert(char.chatFontFlags == "outline", "Chat outline writes the account")

print("options_bars_spec OK")
