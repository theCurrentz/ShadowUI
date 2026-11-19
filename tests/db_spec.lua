-- Obsolete Blizzard action-bar anchors must not move ShadowUI Bars off-screen.
-- Run: lua tests/db_spec.lua
local root = (arg and arg[0] or ""):match("^(.*)tests[/\\]") or ""
local Addon = {}
local account = {
  base = {
    layout = {
      bar1 = {
        point = "TOP", relativeTo = "UIParent", relativePoint = "TOP",
        x = 0, y = -800,
      },
      bar2 = {
        point = "TOPLEFT", relativeTo = "MainActionBar", relativePoint = "BOTTOMLEFT",
        x = 4, y = -4, scale = 0.9,
      },
    },
  },
  classes = {
    ROGUE = {
      layout = {
        bar1 = {
          point = "BOTTOMLEFT", relativeTo = "MainMenuBarArtFrame",
          relativePoint = "BOTTOMLEFT", x = 8, y = 4, enabled = true,
        },
      },
      variants = {
        Combat = {
          layout = {
            bar3 = {
              point = "TOPLEFT", relativeTo = "MultiBarBottomLeft",
              relativePoint = "BOTTOMLEFT", x = 0, y = -4, fadeIdle = 0.2,
            },
          },
        },
      },
    },
  },
}
local character = {
  layout = {
    bar4 = {
      point = "TOPLEFT", relativeTo = "MultiBarBottomRight",
      relativePoint = "BOTTOMLEFT", x = 0, y = -4, iconShape = "circle",
    },
  },
}

local accountDb = { profile = account, global = { hardLockActionSlots = true } }
_G.LibStub = function(name)
  if name == "AceAddon-3.0" then
    return { GetAddon = function() return Addon end }
  end
  if name == "AceDB-3.0" then
    return {
      New = function(_, dbName)
        if dbName == "ShadowUIDB" then
          return accountDb
        end
        return { profile = character }
      end,
    }
  end
end

_G.ShadowUICharDB = {
  profileKeys = { ["Taz Westfall"] = "Default" },
  profiles = {
    Default = { microFadeIdle = 0.7, darkness = 0.5, hardLockActionSlots = true },
  },
}

assert(loadfile(root .. "core/db.lua"))()
assert(loadfile(root .. "core/resolve.lua"))()
assert(loadfile(root .. "defaults/base.lua"))()
assert(loadfile(root .. "defaults/classes/ROGUE.lua"))()
Addon:SetupDB()

local safe = account.base.layout.bar1
assert(safe.relativeTo == "UIParent" and safe.point == "TOP" and safe.y == -800,
  "valid UIParent anchor stays unchanged")

local baseLegacy = account.base.layout.bar2
assert(baseLegacy.point == nil and baseLegacy.relativeTo == nil
  and baseLegacy.relativePoint == nil and baseLegacy.x == nil and baseLegacy.y == nil,
  "Base legacy Blizzard anchor fields are removed")
assert(baseLegacy.scale == 0.9, "Base non-anchor fields stay")

local rogueLegacy = account.classes.ROGUE.layout.bar1
assert(rogueLegacy.point == nil and rogueLegacy.relativeTo == nil
  and rogueLegacy.relativePoint == nil and rogueLegacy.x == nil and rogueLegacy.y == nil,
  "Rogue bar1 no longer follows MainMenuBarArtFrame")
assert(rogueLegacy.enabled == true, "Rogue enabled state stays")
local rogueEffective = Addon:ResolveEffective("ROGUE")
assert(rogueEffective.layout.bar1.enabled == true
  and rogueEffective.layout.bar1.relativeTo == "UIParent",
  "Rogue effective bar1 stays enabled on a visible parent")
assert(account.layout.bar1.y == -800,
  "legacy Account Base copies into the Profile")

local variantLegacy = account.classes.ROGUE.variants.Combat.layout.bar3
assert(variantLegacy.relativeTo == nil and variantLegacy.fadeIdle == 0.2,
  "Variant legacy anchor is removed without changing fade")

local charLegacy = character.layout.bar4
assert(charLegacy.relativeTo == nil and charLegacy.iconShape == "circle",
  "Character legacy anchor is removed without changing shape")

assert(accountDb.global.microFadeIdle == 0.7, "character micro fade copies to the account")
assert(accountDb.global.darkness == 0.5, "character darkness copies to the account")
assert(accountDb.global.hardLockActionSlots == nil, "hard lock is not an account setting")
assert(accountDb.global.settingsMigrated == true, "copied settings stay on the account")

accountDb.global.settingsMigrated = nil
accountDb.global.microFadeIdle = 1
_G.ShadowUICharDB = { profiles = { Default = {} } }
Addon._charSettingsSnap = nil
Addon:MigrateCharSettings()
assert(accountDb.global.settingsMigrated == nil, "an empty character does not finish migration")
assert(accountDb.global.microFadeIdle == 1, "an empty character does not replace account settings")

accountDb.global.settingsMigrated = true
accountDb.global.darkness = 0.2
_G.ShadowUICharDB = { profiles = { Default = { darkness = 0.9 } } }
Addon._charSettingsSnap = { darkness = 0.9 }
Addon:MigrateCharSettings()
assert(accountDb.global.darkness == 0.2, "a later character does not replace account settings")

print("db_spec OK")
