-- Missing box rows from plain facts. The panel is not loaded.
-- Run: lua tests/remind_spec.lua
local root = (arg and arg[0] or ""):match("^(.*)tests[/\\]") or ""
local Addon = {}
_G.LibStub = function()
  return { GetAddon = function() return Addon end }
end

assert(loadfile(root .. "remind/logic.lua"))()

local function texts(facts)
  local rows = Addon:CollectReminders(facts)
  local out = {}
  for i = 1, #rows do
    out[rows[i].id] = rows[i].text
  end
  return out, rows
end

local level = texts({ level = 20, hasSleepingBag = false, food = false })
assert(level.food == "Missing Well Fed", "missing Well Fed buff is listed while leveling")
assert(level.rest == nil, "no sleeping bag means no rest line")

local rest = texts({
  level = 20,
  hasSleepingBag = true,
  food = { remaining = 900 },
  rest = false,
})
assert(rest.rest == "Use Cozy Sleeping Bag", "a carried Cozy Sleeping Bag with no buff names the bag")
assert(rest.food == nil, "a long food buff stays quiet")

local partial = texts({
  level = 20,
  hasSleepingBag = true,
  rest = { stacks = 2, remaining = 5000 },
})
assert(partial.rest == "Cozy Sleeping Bag 2/3", "Well-Rested below 3 stacks names the bag")

local lowRest = texts({
  level = 20,
  hasSleepingBag = true,
  rest = { stacks = 3, remaining = 400 },
})
assert(lowRest.rest == "Cozy Sleeping Bag 7m", "Well-Rested under 10 minutes names the bag")

local lowFood = texts({ level = 42, food = { remaining = 100 } })
assert(lowFood.food == "Food 2m", "food under 3 minutes shows the timer")

local capped = texts({
  level = 60,
  hasSleepingBag = true,
  food = false,
  rest = false,
})
assert(capped.food == nil and capped.rest == nil, "level 60 skips food and rest")

local unknown = texts({ hasSleepingBag = true, food = false, rest = false })
assert(unknown.food == nil and unknown.rest == nil, "an unknown level does not guess at food or rest")

local locked = texts({
  class = "WARLOCK",
  healthstone = 0,
  soulstoneItem = 0,
  soulstoneBuff = false,
  spellstone = 0,
  firestone = 0,
  stoneEquipped = false,
})
assert(locked.healthstone == "No healthstone", "a warlock with no healthstone is listed")
assert(locked.soulstone == "No soulstone", "a warlock with no soulstone is listed")
assert(locked.stone == "No stone", "a warlock with no spellstone or firestone is listed")

local ready = texts({
  class = "WARLOCK",
  healthstone = 1,
  soulstoneItem = 1,
  soulstoneBuff = false,
  spellstone = 1,
  firestone = 0,
  stoneEquipped = false,
})
assert(ready.healthstone == nil, "a healthstone in the bags is enough")
assert(ready.soulstone == "Use soulstone", "a soulstone item still needs the buff")
assert(ready.stone == "Equip stone", "a stone in the bags still needs to be equipped")

local worn = texts({
  class = "WARLOCK",
  healthstone = 1,
  soulstoneBuff = true,
  soulstoneItem = 0,
  spellstone = 0,
  firestone = 0,
  stoneEquipped = true,
})
assert(worn.soulstone == nil and worn.stone == nil, "a soulstone buff and an equipped stone stay quiet")

local mage = texts({ class = "MAGE", usesMana = true, water = 0 })
assert(mage.water == "No water", "a mana class with no water is listed")
local lowWater = texts({ class = "MAGE", usesMana = true, water = 4 })
assert(lowWater.water == "Water 4", "water below 10 shows the count")
local stocked = texts({ class = "PRIEST", usesMana = true, water = 10 })
assert(stocked.water == nil, "10 water is enough")
local pending = texts({ class = "MAGE", usesMana = true, water = 0, waterPending = true })
assert(pending.water == nil, "an unfinished bag scan does not claim there is no water")
local warrior = texts({ class = "WARRIOR", usesMana = false, water = 0 })
assert(warrior.water == nil, "a warrior is not asked for water")

local bow = texts({ ammoKind = "shot", ammo = 0 })
assert(bow.ammo == "No ammo", "an empty ammo slot is listed")
local lowAmmo = texts({ ammoKind = "thrown", ammo = 80 })
assert(lowAmmo.ammo == "Ammo 80", "thrown weapons below 200 are listed")
local fullAmmo = texts({ ammoKind = "shot", ammo = 200 })
assert(fullAmmo.ammo == nil, "200 ammo is enough")
local wand = texts({ ammoKind = nil, ammo = 0 })
assert(wand.ammo == nil, "a weapon that is not a bow, gun, crossbow, or thrown skips ammo")

assert(Addon:RemindWeaponKind(2, 2, "Bows") == "shot", "bows use ammo")
assert(Addon:RemindWeaponKind(2, 3, "Guns") == "shot", "guns use ammo")
assert(Addon:RemindWeaponKind(2, 18, "Crossbows") == "shot", "crossbows use ammo")
assert(Addon:RemindWeaponKind(2, 16, "Thrown") == "thrown", "thrown weapons are their own ammo")
assert(Addon:RemindWeaponKind(2, 19, "Wands") == nil, "wands do not use ammo")
assert(Addon:RemindItemKind("Greater Healthstone") == "health", "healthstone names classify")
assert(Addon:RemindItemKind("Cozy Sleeping Bag") == "bag", "sleeping bag names classify")
assert(Addon:RemindIsDrink("Drink", "Morning Glory Dew") == true, "a drink spell is water")
assert(Addon:RemindIsDrink(nil, "Conjured Crystal Water") == true, "conjured water is water")
assert(Addon:RemindIsDrink("Healing Potion", "Major Mana Potion") == false, "a mana potion is not water")

local ignored = texts({
  level = 10,
  spells = { { id = 116, name = "Frostbolt" } },
})
assert(ignored.spells == nil, "spells left off bars are not listed")

local aware = texts({ hasAttractor = true, awareness = false })
assert(aware.awareness == "No Magical Awareness", "an Elemental Attractor with no buff is listed")
local awareOn = texts({ hasAttractor = true, awareness = { remaining = 7000 } })
assert(awareOn.awareness == nil, "Magical Awareness stays quiet while the buff holds")
local noAttractor = texts({ hasAttractor = false, awareness = false })
assert(noAttractor.awareness == nil, "no Elemental Attractor means no Magical Awareness line")
local attractorUnknown = texts({ awareness = false })
assert(attractorUnknown.awareness == nil, "an unfinished attractor read does not claim the buff is missing")

local noDawn = texts({ zone = "Stratholme", dawnEquipped = false, dawnCount = 0 })
assert(noDawn.dawn == "No Argent Dawn", "Stratholme with no dawn trinket is listed")
local bagDawn = texts({ zone = "Scholomance", dawnEquipped = false, dawnCount = 1 })
assert(bagDawn.dawn == "Equip Argent Dawn", "a dawn trinket in the bags still needs to be equipped")
local wornDawn = texts({ instanceID = 329, dawnEquipped = true, dawnCount = 1 })
assert(wornDawn.dawn == nil, "an equipped dawn trinket stays quiet")
local scholoId = texts({ instanceID = 289, dawnEquipped = false, dawnCount = 0 })
assert(scholoId.dawn == "No Argent Dawn", "Scholomance is recognized by instance id")
local outdoors = texts({
  zone = "Eastern Plaguelands",
  instanceID = 0,
  dawnEquipped = false,
  dawnCount = 0,
})
assert(outdoors.dawn == nil, "the dawn line stays off outside Stratholme and Scholomance")
local dawnUnknown = texts({ zone = "Stratholme", dawnEquipped = false })
assert(dawnUnknown.dawn == nil, "an unfinished bag read does not claim the dawn trinket is missing")

local panel = assert(io.open(root .. "remind/panel.lua", "r")):read("*a")
assert(panel:find("issecretvalue", 1, true), "buff reads guard secret values")
assert(panel:find("ShouldAurasBeSecret", 1, true), "buff reads stop when auras are secret")
assert(panel:find("GetPlayerAuraBySpellID", 1, true), "buffs are read by spell id")
assert(panel:find("GetAuraDataBySpellName", 1, true), "Well Fed is read by aura name")
assert(panel:find('"Well Fed"', 1, true), "Well Fed aura name is checked")
assert(not panel:find("GetAuraDataByIndex", 1, true), "the Missing box does not walk aura indices")
assert(panel:find("1297774", 1, true), "Magical Awareness is read by spell id")
assert(panel:find("281371", 1, true), "the Elemental Attractor is read by item id")
assert(panel:find("12846", 1, true), "Argent Dawn Commission is part of the dawn check")
assert(panel:find("13209", 1, true), "Seal of the Dawn is part of the dawn check")
assert(panel:find("19812", 1, true), "Rune of the Dawn is part of the dawn check")
assert(panel:find("GetInstanceInfo", 1, true), "the dawn check reads the current instance")
assert(not panel:find("GetUnitAuras", 1, true), "the Missing box does not walk the aura list")
assert(not panel:find("COMBAT_LOG", 1, true), "the Missing box does not register the combat log")
assert(not panel:find("GetActionInfo", 1, true), "the Missing box does not read action bars")
assert(not panel:find("C_SpellBook", 1, true), "the Missing box does not read the spell book")
assert(panel:find("TEXT_SIZE = 12", 1, true), "the Missing box uses a 12px face")
assert(not panel:find("edgeFile", 1, true), "the Missing box has no border")

local toc = assert(io.open(root .. "ShadowUI.toc", "r")):read("*a")
assert(toc:find("remind\\logic.lua", 1, true), "TOC loads reminder rules")
assert(toc:find("remind\\panel.lua", 1, true), "TOC loads the Missing box")

print("remind_spec OK")
