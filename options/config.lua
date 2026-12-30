--[[
  Purpose: AceConfig panel for account settings, edit sessions, and resets.
           The same table is a Blizzard Options > AddOns category.
  Deps: AceConfig-3.0, AceConfigDialog-3.0, options/nav.lua, options/scroll.lua
  Public: ShadowUI:RegisterOptions(), ShadowUI:OpenOptions()
]]
local Addon = LibStub("AceAddon-3.0"):GetAddon("ShadowUI")
local AceConfig = LibStub("AceConfig-3.0")
local AceConfigDialog = LibStub("AceConfigDialog-3.0")
local function fadeOn(key, defaultOn)
  if Addon.FadeEnabled then
    return Addon:FadeEnabled(key, defaultOn)
  end
  local store = Addon:GetSettings()
  local fades = store and store.fades
  if type(fades) == "table" and fades[key] ~= nil then
    return fades[key] and true or false
  end
  return defaultOn and true or false
end

local function settings()
  return Addon:GetSettings()
end

local function saveSetting(key, value)
  local store = settings()
  store[key] = value
  store.settingsMigrated = true
end

local function unitSlider(key, name, order, desc, default)
  return {
    type = "range", name = name, order = order, desc = desc,
    min = 0, max = 1, step = 0.05,
    get = function()
      local value = settings()[key]
      if type(value) ~= "number" then
        return default
      end
      return value
    end,
    set = function(_, value)
      saveSetting(key, value)
      Addon:ApplyAll()
    end,
  }
end

local function choiceSelect(key, name, order, desc, values, sorting, default)
  return {
    type = "select", name = name, order = order, desc = desc,
    values = values, sorting = sorting,
    get = function()
      local value = settings()[key]
      if type(value) ~= "string" or values[value] == nil then
        return default
      end
      return value
    end,
    set = function(_, value)
      saveSetting(key, value)
      Addon:ApplyAll()
    end,
  }
end

local function intSlider(key, name, order, desc, minValue, maxValue, step, default)
  return {
    type = "range", name = name, order = order, desc = desc,
    min = minValue, max = maxValue, step = step,
    get = function()
      local value = settings()[key]
      if type(value) ~= "number" then
        return default
      end
      return value
    end,
    set = function(_, value)
      saveSetting(key, value)
      Addon:ApplyAll()
    end,
  }
end

local function setFade(key, value)
  local store = settings()
  store.fades = store.fades or {}
  store.fades[key] = value and true or false
  store.settingsMigrated = true
  Addon:ApplyAll()
end

local function fadeToggle(key, name, order, desc, defaultOn)
  return {
    type = "toggle", name = name, order = order, desc = desc,
    get = function() return fadeOn(key, defaultOn) end,
    set = function(_, value) setFade(key, value) end,
  }
end

local function usesGlobal(key)
  if Addon.FadeUsesGlobal then
    return Addon:FadeUsesGlobal(key)
  end
  local store = settings()
  local row = store.fadeElements and store.fadeElements[key]
  if type(row) == "table" and row.useGlobal ~= nil then
    return row.useGlobal and true or false
  end
  return key ~= "details"
end

local function ensureFadeElement(key)
  local store = settings()
  store.fadeElements = store.fadeElements or {}
  local row = store.fadeElements[key]
  if type(row) ~= "table" then
    row = {}
    store.fadeElements[key] = row
  end
  store.settingsMigrated = true
  return row
end

local function ownIdle(key)
  if key == "details" then
    return 0.35
  end
  return nil
end

local function ownDelay(key)
  if key == "details" then
    return 20
  end
  return nil
end

local FADE_ELEMENTS = {
  { key = "stance", name = "Stance bar", order = 7,
    desc = "On: fade the Stance Bar." },
  { key = "experience", name = "Experience bar", order = 7.5,
    desc = "On: fade the Experience bar. Place, fill, Status Text, rested XP, and gain flashes stay with Blizzard. This does not call SetAlpha on StatusTrackingBarManager." },
  { key = "minimap", name = "Minimap", order = 8,
    desc = "On: fade the minimap cluster. Header widgets fade with the cluster." },
  { key = "buffs", name = "Buffs and debuffs", order = 10,
    desc = "On: fade player buffs and debuffs. Place stays with Blizzard." },
  { key = "player", name = "Player frame", order = 13,
    desc = "On: fade the Player Frame." },
  { key = "pet", name = "Pet frame", order = 16,
    desc = "On: fade the Pet Frame." },
  { key = "details", name = "Details windows", order = 21, defaultOn = true,
    desc = "On: fade Details windows. Off: keep those windows visible." },
}

local function resetProfile()
  local profile = Addon:GetProfile()
  if profile then
    profile.layout, profile.keybinds, profile.actions = {}, {}, {}
  end
  Addon:ApplyAll()
end
local options = {
  type = "group", name = "ShadowUI",
  childGroups = "tree",
  args = {
    search = {
      type = "input", name = "Search", order = 0, width = "full",
      desc = "Filter the outline by name or description.",
      get = function()
        return Addon:GetOptionsSearch()
      end,
      set = function(_, value)
        Addon:SetOptionsSearch(value)
      end,
    },
    general = {
      type = "group", name = "General", order = 1,
      args = {
        version = {
          type = "description", name = function()
            return "Version: Forever"
          end, order = 1,
        },
        useShadowUIMenu = {
      type = "toggle", name = "Shadow menu and bag borders", order = 16,
      desc = "On: shadow the borders of the Blizzard micro menu and bag bar. Off: leave those bars as Blizzard draws them.",
      get = function() return settings().useShadowUIMenu ~= false end,
      set = function(_, value)
        saveSetting("useShadowUIMenu", value and true or false)
        Addon:ApplyAll()
      end,
    },
    useOneBag = {
      type = "toggle", name = "One bag button", order = 16.02,
      desc = "On: hide the bag bar and show one bag icon in the backpack's place. A click opens every bag. Off: show the Blizzard bag bar.",
      get = function() return settings().useOneBag ~= false end,
      set = function(_, value)
        saveSetting("useOneBag", value and true or false)
        Addon:ApplyAll()
      end,
    },
    darkness = {
      type = "range", name = "Darkness", order = 16.05,
      desc = "How dark Blizzard chrome is. Higher is darker. 1 is the shipped Lorti look. 0 leaves chrome native white.",
      min = 0, max = 1, step = 0.05,
      get = function()
        local darkness = settings().darkness
        if darkness == nil then
          return 1
        end
        return darkness
      end,
      set = function(_, value)
        saveSetting("darkness", value)
        if Addon.RefreshDarkenPalette then
          Addon:RefreshDarkenPalette()
        end
        Addon:ApplyAll()
      end,
    },
    microFadeIdle = {
      type = "range", name = "Micro and bag fade idle", order = 16.1,
      desc = "Idle alpha for the Blizzard micro menu and bag bar. 1 keeps them fully visible.",
      min = 0, max = 1, step = 0.05,
      get = function()
        local idle = settings().microFadeIdle
        if idle == nil then
          return 1
        end
        return idle
      end,
      set = function(_, value)
        saveSetting("microFadeIdle", value)
        Addon:ApplyAll()
      end,
    },
    staticClassBars = {
      type = "toggle", name = "Static class bars", order = 16.22,
      desc = "On: Warrior Battle, Defensive, and Berserker stay on their own bars. Rogue Stealth and Druid Cat, Prowl, and Bear do the same. Those bars keep one slot range. Select one in Layout Edit Mode for orientation, rows, icons, icon size, padding, and visibility. An empty slot stays hidden until you place an ability on it. Off: those extra bars hide. The Blizzard main bar still follows the current stance.",
      get = function() return settings().staticClassBars ~= false end,
      set = function(_, value)
        saveSetting("staticClassBars", value and true or false)
        Addon:ApplyAll()
      end,
    },
    showBars9to12 = {
      type = "toggle", name = "Action bars 9 to 12", order = 16.23,
      desc = "On: show four more 12-slot bars. Bar 9 is slots 97–108, bar 10 is 109–120, bar 11 is 121–132, and bar 12 is 133–144. Select one in Layout Edit Mode for orientation, rows, icons, icon size, padding, and visibility. An empty slot stays hidden until you place an ability on it. Off: hide those bars.",
      get = function() return settings().showBars9to12 ~= false end,
      set = function(_, value)
        saveSetting("showBars9to12", value and true or false)
        Addon:ApplyAll()
      end,
    },
    disableActionBarScroll = {
      type = "toggle", name = "Disable action bar scrolling", order = 16.25,
      desc = "On: the main bar stays on page 1. The page arrows and the next and previous page keys do not open another page. Off: Blizzard page scroll stays. A stance, form, or stealth swap still changes the main bar. Place, rows, and columns stay in Forever Edit Mode.",
      get = function() return settings().disableActionBarScroll == true end,
      set = function(_, value)
        saveSetting("disableActionBarScroll", value and true or false)
        Addon:ApplyAll()
      end,
    },
    useShadowUIMinimap = {
      type = "toggle", name = "Use ShadowUI minimap", order = 16.2,
      desc = "On: square the Forever minimap and add the Lorti drop. Off: use the default Blizzard map.",
      get = function() return settings().useShadowUIMinimap ~= false end,
      set = function(_, value)
        saveSetting("useShadowUIMinimap", value and true or false)
        Addon:ApplyAll()
      end,
    },
        editLayout = {
          type = "execute", name = "Edit layout", order = 21,
          desc = "Move Bars on the snap grid. Hold Shift to skip snap. Writes go to the Profile.",
          func = function()
            AceConfigDialog:Close("ShadowUI")
            Addon:ToggleEditMode()
          end,
        },
        editKeybinds = {
          type = "execute", name = "Edit keybinds", order = 22,
          desc = "Hover a button and press a key. Writes go to the Profile. Does not write SavedBindings.",
          func = function()
            AceConfigDialog:Close("ShadowUI")
            Addon:ToggleKeybindMode()
          end,
        },
        resetLayer = {
          type = "execute", name = "Reset Profile", order = 30,
          desc = "Clear Layout, Keybinds, and Action Deck overlays. Shipped defaults remain.",
          confirm = true, func = resetProfile,
        },
        resetAccount = {
          type = "execute", name = "Reset saved data", order = 40,
          desc = "Clear the Account Profile. Shipped defaults remain.",
          confirm = true,
          func = function() Addon.db:ResetProfile(); Addon:ApplyAll() end,
        },
      },
    },
    fade = {
      type = "group", name = "Fade", order = 2,
      args = {
        fadeIdle = {
          type = "range", name = "Fade idle", order = 1,
          desc = "Idle alpha for an element that uses global fade settings. 0 hides the frame until hover, combat, or Edit Mode. 1 keeps it visible.",
          min = 0, max = 1, step = 0.05,
          get = function()
            local idle = settings().fadeIdle
            if idle == nil then
              return 0
            end
            return idle
          end,
          set = function(_, value)
            saveSetting("fadeIdle", value)
            Addon:ApplyAll()
          end,
        },
        fadeDelay = {
          type = "range", name = "Fade delay", order = 1.5,
          desc = "Seconds a frame stays fully opaque after the pointer leaves, combat ends, or Edit Mode ends, when that element uses global fade settings. Then it fades to Fade idle. 0 starts that fade at once.",
          min = 0, max = 30, step = 0.5,
          get = function()
            local delay = settings().fadeDelay
            if delay == nil then
              return 0
            end
            return delay
          end,
          set = function(_, value)
            saveSetting("fadeDelay", value)
            Addon:ApplyAll()
          end,
        },
        about = {
          type = "description", order = 1.6,
          name = "Each element shows an idle slider and a delay slider. Use global locks those sliders to Fade idle and Fade delay.",
        },
      },
    },
    chat = {
      type = "group", name = "Chat", order = 3,
      args = {
        about = {
          type = "description", order = 0,
          name = "Fill, gradient, font, and input chrome for chat text. Place and window size stay with Blizzard Chat. Links and tabs stay. The fill stays visible.",
        },
        chatDarkness = unitSlider(
          "chatDarkness", "Fill darkness", 1,
          "How dark the chat fill is. 1 is the shipped black fill. 0 leaves the fill clear.",
          1
        ),
        chatGradient = unitSlider(
          "chatGradient", "Gradient", 2,
          "How strong the bottom-left corner fade is. 1 is the shipped corner gradient. 0 is a flat fill at Fill darkness.",
          1
        ),
        chatEditAlpha = unitSlider(
          "chatEditAlpha", "Input fill", 3,
          "How dark the chat input fill is. 0.7 is the shipped input. 0 leaves the input clear.",
          0.7
        ),
        chatEditEdge = unitSlider(
          "chatEditEdge", "Input edge", 4,
          "How dark the chat input Outer Edge is. 0.55 is the shipped edge. 0 hides that edge.",
          0.55
        ),
        chatFont = choiceSelect(
          "chatFont", "Font", 5,
          "Face for chat text and the input line. Atkinson Hyperlegible keeps similar letters distinct, so I, l, and 1 stay separate, and O and 0 stay separate. Blizzard keeps the client face.",
          {
            hyperlegible = "Atkinson Hyperlegible",
            blizzard = "Blizzard",
          },
          { "hyperlegible", "blizzard" },
          "blizzard"
        ),
        chatFontSize = intSlider(
          "chatFontSize", "Font size", 6,
          "Size of chat text and the input line. 16 is the shipped size. This does not change the chat window size.",
          8, 32, 1, 16
        ),
        chatFontFlags = choiceSelect(
          "chatFontFlags", "Outline", 7,
          "A dark edge on each letter. Outline keeps letters readable on the chat fill. Blizzard keeps the client's outline.",
          {
            blizzard = "Blizzard",
            none = "None",
            outline = "Outline",
            thick = "Thick outline",
          },
          { "blizzard", "none", "outline", "thick" },
          "blizzard"
        ),
      },
    },
  },
}

local fadeArgs = options.args.fade.args
local function addFadeSpec(spec)
  local key = spec.key
  local element = {
    type = "group", inline = true, name = spec.name, order = spec.order,
    args = {},
  }
  fadeArgs[key] = element
  local args = element.args
  args.enabled = fadeToggle(key, "Fade", 1, spec.desc, spec.defaultOn)
  args.useGlobal = {
    type = "toggle", name = "Use global", order = 2,
    desc = "On: this element uses Fade idle and Fade delay. The sliders show those values and stay locked. Off: this element uses its own idle and delay.",
    get = function() return usesGlobal(key) end,
    set = function(_, value)
      local row = ensureFadeElement(key)
      local on = value and true or false
      row.useGlobal = on
      if not on then
        if type(row.idle) ~= "number" then
          if Addon.FadeIdleAlpha then
            row.idle = Addon:FadeIdleAlpha()
          else
            local idle = settings().fadeIdle
            row.idle = type(idle) == "number" and idle or 0
          end
        end
        if type(row.delay) ~= "number" then
          if Addon.FadeDelay then
            row.delay = Addon:FadeDelay()
          else
            local delay = settings().fadeDelay
            row.delay = type(delay) == "number" and delay or 0
          end
        end
      end
      settings().settingsMigrated = true
      Addon:ApplyAll()
    end,
  }
  args.idle = {
    type = "range", name = "Idle", order = 3,
    desc = "Idle alpha for " .. spec.name .. ". 0 hides it until hover, combat, or Edit Mode. 1 keeps it visible. Use global locks this slider.",
    min = 0, max = 1, step = 0.05,
    disabled = function() return usesGlobal(key) end,
    get = function()
      if Addon.FadeIdleAlpha then
        return Addon:FadeIdleAlpha(key)
      end
      if not usesGlobal(key) then
        local store = settings()
        local row = store.fadeElements and store.fadeElements[key]
        if type(row) == "table" and type(row.idle) == "number" then
          return row.idle
        end
        local own = ownIdle(key)
        if own then
          return own
        end
      end
      local idle = settings().fadeIdle
      if type(idle) ~= "number" then
        return 0
      end
      return idle
    end,
    set = function(_, value)
      local row = ensureFadeElement(key)
      row.useGlobal = false
      row.idle = value
      Addon:ApplyAll()
    end,
  }
  args.delay = {
    type = "range", name = "Delay", order = 4,
    desc = "Seconds " .. spec.name .. " stays fully opaque after the pointer leaves, combat ends, or Edit Mode ends. Then it fades to its idle alpha. 0 starts that fade at once. Use global locks this slider.",
    min = 0, max = 30, step = 0.5,
    disabled = function() return usesGlobal(key) end,
    get = function()
      if Addon.FadeDelay then
        return Addon:FadeDelay(key)
      end
      if not usesGlobal(key) then
        local store = settings()
        local row = store.fadeElements and store.fadeElements[key]
        if type(row) == "table" and type(row.delay) == "number" then
          return row.delay
        end
        local own = ownDelay(key)
        if own then
          return own
        end
      end
      local delay = settings().fadeDelay
      if type(delay) ~= "number" or delay < 0 then
        return 0
      end
      return delay
    end,
    set = function(_, value)
      local row = ensureFadeElement(key)
      row.useGlobal = false
      row.delay = value
      Addon:ApplyAll()
    end,
  }
end

for _, spec in ipairs(FADE_ELEMENTS) do
  addFadeSpec(spec)
end
function Addon:NotifyOptionsChange()
  local AceConfigRegistry = LibStub("AceConfigRegistry-3.0", true)
  if AceConfigRegistry and AceConfigRegistry.NotifyChange then
    AceConfigRegistry:NotifyChange("ShadowUI")
  end
end

function Addon:RegisterOptionsGroup(key, group)
  if type(key) ~= "string" or key == "" or type(group) ~= "table" then
    return
  end
  options.args[key] = group
  if self._optionsRegistered then
    if self.InstallOptionsSearchHide then
      self:InstallOptionsSearchHide(group)
    end
    if self.MarkOptionsSearch then
      self:MarkOptionsSearch(options)
    end
    self:NotifyOptionsChange()
  end
end

function Addon:RegisterOptions()
  if self._optionsRegistered then
    return
  end
  self._optionsTable = options
  self:KeepOptionsSearch(options.args.search)
  self:InstallOptionsSearchHide(options)
  self:MarkOptionsSearch(options)
  AceConfig:RegisterOptionsTable("ShadowUI", options)
  if AceConfigDialog.SetDefaultSize then
    AceConfigDialog:SetDefaultSize("ShadowUI", 960, 640)
  end
  -- Settings.RegisterAddOnCategory is the Mainline AddOns list Forever shares.
  -- AceConfigDialog:AddToBlizOptions registers this canvas under that list.
  if AceConfigDialog.AddToBlizOptions
    and type(Settings) == "table"
    and type(Settings.RegisterAddOnCategory) == "function" then
    AceConfigDialog:AddToBlizOptions("ShadowUI", "ShadowUI")
  end
  self._optionsRegistered = true
end

function Addon:OpenOptions(groupKey)
  self:RegisterOptions()
  AceConfigDialog:Open("ShadowUI")
  if type(groupKey) == "string" and groupKey ~= "" and AceConfigDialog.SelectGroup then
    AceConfigDialog:SelectGroup("ShadowUI", groupKey)
  end
end

Addon:RegisterOptions()
