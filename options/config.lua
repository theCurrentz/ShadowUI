--[[
  Purpose: AceConfig panel for Character chrome, edit sessions, and resets.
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
  local char = Addon:GetCharDB()
  local fades = char and char.fades
  if type(fades) == "table" and fades[key] ~= nil then
    return fades[key] and true or false
  end
  return defaultOn and true or false
end

local function setFade(key, value)
  local char = Addon:GetCharDB()
  char.fades = char.fades or {}
  char.fades[key] = value and true or false
  Addon:ApplyAll()
end

local function fadeToggle(key, name, order, desc, defaultOn)
  return {
    type = "toggle", name = name, order = order, desc = desc,
    get = function() return fadeOn(key, defaultOn) end,
    set = function(_, value) setFade(key, value) end,
  }
end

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
        hardLockActionSlots = {
      type = "toggle", name = "Hard lock action slots", order = 15,
      desc = "Block Shift-drag and Shift+Alt insert between Action Slots. A click still uses the action. Without this, bars stay locked: a click uses the action, Shift-drag moves a spell or item, and Shift+Alt drag inserts.",
      get = function() return Addon:GetCharDB().hardLockActionSlots == true end,
      set = function(_, value) Addon:SetActionSlotHardLock(value) end,
    },
    useShadowUIMenu = {
      type = "toggle", name = "Shadow menu and bag borders", order = 16,
      desc = "On: shadow the borders of the Blizzard micro menu and bag bar. Off: leave those bars as Blizzard draws them.",
      get = function() return Addon:GetCharDB().useShadowUIMenu ~= false end,
      set = function(_, value)
        Addon:GetCharDB().useShadowUIMenu = value and true or false
        Addon:ApplyAll()
      end,
    },
    useOneBag = {
      type = "toggle", name = "One bag button", order = 16.02,
      desc = "On: hide the bag bar and show one bag icon in the backpack's place. A click opens every bag. Off: show the Blizzard bag bar.",
      get = function() return Addon:GetCharDB().useOneBag ~= false end,
      set = function(_, value)
        Addon:GetCharDB().useOneBag = value and true or false
        Addon:ApplyAll()
      end,
    },
    darkness = {
      type = "range", name = "Darkness", order = 16.05,
      desc = "How dark Blizzard chrome is. Higher is darker. 1 is the shipped Lorti look. 0 leaves chrome native white.",
      min = 0, max = 1, step = 0.05,
      get = function()
        local darkness = Addon:GetCharDB().darkness
        if darkness == nil then
          return 1
        end
        return darkness
      end,
      set = function(_, value)
        Addon:GetCharDB().darkness = value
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
        local idle = Addon:GetCharDB().microFadeIdle
        if idle == nil then
          return 1
        end
        return idle
      end,
      set = function(_, value)
        Addon:GetCharDB().microFadeIdle = value
        Addon:ApplyAll()
      end,
    },
    useShadowUIMinimap = {
      type = "toggle", name = "Use ShadowUI minimap", order = 16.2,
      desc = "On: square the Forever minimap and replace the compass with a Darken fade. Off: use the default Blizzard map.",
      get = function() return Addon:GetCharDB().useShadowUIMinimap ~= false end,
      set = function(_, value)
        Addon:GetCharDB().useShadowUIMinimap = value and true or false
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
          desc = "Idle alpha for a Fade toggle that is on. 0 hides the frame until hover, combat, or Edit Mode. 1 keeps it visible. Chat and Details keep their own idle.",
          min = 0, max = 1, step = 0.05,
          get = function()
            local idle = Addon:GetCharDB().fadeIdle
            if idle == nil then
              return 0
            end
            return idle
          end,
          set = function(_, value)
            Addon:GetCharDB().fadeIdle = value
            Addon:ApplyAll()
          end,
        },
        fadeDelay = {
          type = "range", name = "Fade delay", order = 1.5,
          desc = "Seconds a frame stays fully opaque after the pointer leaves, combat ends, or Edit Mode ends. Then it fades to Fade idle. 0 starts that fade at once. Chat and Details keep their own delay.",
          min = 0, max = 30, step = 0.5,
          get = function()
            local delay = Addon:GetCharDB().fadeDelay
            if delay == nil then
              return 0
            end
            return delay
          end,
          set = function(_, value)
            Addon:GetCharDB().fadeDelay = value
            Addon:ApplyAll()
          end,
        },
        bars = fadeToggle("bars", "Action bars", 2,
          "On: fade action bar frames to Fade idle. This does not call SetAlpha on a Blizzard ActionButton or on Main Menu Bar art."),
        stance = fadeToggle("stance", "Stance bar", 3,
          "On: fade the Stance Bar to Fade idle. A child of a faded action bar already follows that bar."),
        minimap = fadeToggle("minimap", "Minimap", 4,
          "On: fade the minimap cluster to Fade idle. Header widgets fade with the cluster."),
        chat = fadeToggle("chat", "Chat", 5,
          "On: fade the chat background after 20 seconds with no use, and fade messages after 1 minute. Off: keep the fill and the text visible. Combat does not raise chat.",
          true),
        buffs = fadeToggle("buffs", "Buffs and debuffs", 6,
          "On: fade player buffs and debuffs to Fade idle. Place stays with Blizzard."),
        cooldowns = fadeToggle("cooldowns", "Cooldown manager", 7,
          "On: fade the Blizzard cooldown viewers to Fade idle when those frames exist."),
        party = fadeToggle("party", "Party frames", 8,
          "On: fade party frames to Fade idle. A frame inside another faded frame is not faded twice."),
        player = fadeToggle("player", "Player frame", 9,
          "On: fade the Player Frame to Fade idle."),
        target = fadeToggle("target", "Target frame", 10,
          "On: fade the Target Frame and Target of Target to Fade idle."),
        focus = fadeToggle("focus", "Focus frame", 11,
          "On: fade the Focus Frame and Focus Target to Fade idle."),
        pet = fadeToggle("pet", "Pet frame", 12,
          "On: fade the Pet Frame to Fade idle."),
        cast = fadeToggle("cast", "Cast bar", 13,
          "On: fade the Blizzard cast bar to Fade idle."),
        extra = fadeToggle("extra", "Extra action button", 14,
          "On: fade the Extra Action Button bar to Fade idle."),
        tracker = fadeToggle("tracker", "Objective tracker", 15,
          "On: fade the objective tracker to Fade idle."),
        micro = fadeToggle("micro", "Micro menu and bags", 16,
          "On: fade the micro menu and bag bar to Fade idle. Off: use Micro and bag fade idle in General."),
        details = fadeToggle("details", "Details windows", 17,
          "On: fade Details windows after 20 seconds with no use. Off: keep those windows visible.",
          true),
      },
    },
  },
}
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

function Addon:OpenOptions()
  self:RegisterOptions()
  AceConfigDialog:Open("ShadowUI")
end

Addon:RegisterOptions()
