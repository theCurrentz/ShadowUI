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
assert(lowRest.rest == "Cozy Sleeping Bag (7m left)", "Well-Rested under 10 minutes shows remaining time")

local lowFood = texts({ level = 42, food = { remaining = 100 } })
assert(lowFood.food == "Well Fed (2m left)", "food under 3 minutes shows remaining time")

local lowFoodSeconds = texts({ level = 42, food = { remaining = 45 } })
assert(lowFoodSeconds.food == "Well Fed (45s left)", "food under 1 minute shows seconds left")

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

local noShards = texts({ class = "WARLOCK", soulShards = 0 })
assert(noShards.soulShards == "No soul shards", "warlock with 0 soul shards is listed")
local lowShards = texts({ class = "WARLOCK", soulShards = 4 })
assert(lowShards.soulShards == "Soul shards 4", "warlock with fewer than 5 soul shards shows the count")
local fullShards = texts({ class = "WARLOCK", soulShards = 5 })
assert(fullShards.soulShards == nil, "5 soul shards is enough")
local unknownShards = texts({ class = "WARLOCK", soulShards = nil })
assert(unknownShards.soulShards == nil, "unfinished shard read stays quiet")
local mageShards = texts({ class = "MAGE", soulShards = 0 })
assert(mageShards.soulShards == nil, "non-warlock ignores soul shards")

local missingGem = texts({ class = "MAGE", manaGem = { name = "Mana Ruby", count = 0 } })
assert(missingGem.manaGem == "No Mana Ruby", "mage missing level-appropriate mana gem is listed")
local hasGem = texts({ class = "MAGE", manaGem = { name = "Mana Ruby", count = 1 } })
assert(hasGem.manaGem == nil, "mage with mana gem stays quiet")
local unknownGem = texts({ class = "MAGE", manaGem = { name = "Mana Agate", count = nil } })
assert(unknownGem.manaGem == nil, "unfinished mana gem read stays quiet")
local noGemKnown = texts({ class = "MAGE" })
assert(noGemKnown.manaGem == nil, "mage without a known mana gem spell stays quiet")
local lockGem = texts({ class = "WARLOCK", manaGem = { name = "Mana Ruby", count = 0 } })
assert(lockGem.manaGem == nil, "non-mage ignores mana gem")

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
local awareLow = texts({ hasAttractor = true, awareness = { remaining = 120 } })
assert(awareLow.awareness == "Magical Awareness (2m left)", "Magical Awareness under 3 minutes shows remaining time")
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

local protMissing = texts({
  class = "PALADIN",
  level = 60,
  righteousFuryKnown = true,
  talentTree = 2,
  righteousFury = false,
})
assert(protMissing.righteousFury == "No Righteous Fury", "Prot paladin missing RF is listed even at level 60")

local roleTankMissing = texts({
  class = "PALADIN",
  level = 45,
  righteousFuryKnown = true,
  talentTree = 3,
  groupRole = "TANK",
  righteousFury = false,
})
assert(roleTankMissing.righteousFury == "No Righteous Fury", "Tank-role non-Prot paladin missing RF is listed")

local rfLow = texts({
  class = "PALADIN",
  righteousFuryKnown = true,
  talentTree = 2,
  righteousFury = { remaining = 120 },
})
assert(rfLow.righteousFury == "Righteous Fury (2m left)", "RF under 3 minutes shows remaining time")

local rfSeconds = texts({
  class = "PALADIN",
  righteousFuryKnown = true,
  talentTree = 2,
  righteousFury = { remaining = 35 },
})
assert(rfSeconds.righteousFury == "Righteous Fury (35s left)", "RF under 1 minute shows seconds left")

local rfActive = texts({
  class = "PALADIN",
  righteousFuryKnown = true,
  talentTree = 2,
  righteousFury = { remaining = 900 },
})
assert(rfActive.righteousFury == nil, "long RF buff stays quiet")

local rfNoTimer = texts({
  class = "PALADIN",
  righteousFuryKnown = true,
  talentTree = 2,
  righteousFury = {},
})
assert(rfNoTimer.righteousFury == nil, "active RF without readable timer stays quiet")

local rfUnlearned = texts({
  class = "PALADIN",
  righteousFuryKnown = false,
  talentTree = 2,
  groupRole = "TANK",
  righteousFury = false,
})
assert(rfUnlearned.righteousFury == nil, "unlearned RF stays quiet")

local rfUnknownKnown = texts({
  class = "PALADIN",
  talentTree = 2,
  groupRole = "TANK",
  righteousFury = false,
})
assert(rfUnknownKnown.righteousFury == nil, "unknown RF spell status stays quiet")

local rfRet = texts({
  class = "PALADIN",
  righteousFuryKnown = true,
  talentTree = 3,
  righteousFury = false,
})
assert(rfRet.righteousFury == nil, "Ret paladin without tank role stays quiet")

local rfTied = texts({
  class = "PALADIN",
  righteousFuryKnown = true,
  talentTree = 0,
  righteousFury = false,
})
assert(rfTied.righteousFury == nil, "tied talent tree without tank role stays quiet")

local rfNoTree = texts({
  class = "PALADIN",
  righteousFuryKnown = true,
  righteousFury = false,
})
assert(rfNoTree.righteousFury == nil, "nil talent tree without tank role stays quiet")

local rfWarrior = texts({
  class = "WARRIOR",
  righteousFuryKnown = true,
  talentTree = 2,
  groupRole = "TANK",
  righteousFury = false,
})
assert(rfWarrior.righteousFury == nil, "non-paladin ignores RF")

local rfRestricted = texts({
  class = "PALADIN",
  righteousFuryKnown = true,
  talentTree = 2,
  righteousFury = nil,
})
assert(rfRestricted.righteousFury == nil, "restricted RF read stays quiet")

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
assert(not panel:find("GetSpellBookItemInfo", 1, true)
  and not panel:find("GetNumSpellBookSkillLines", 1, true),
  "the Missing box does not walk the spell book")
assert(panel:find("25780", 1, true), "Righteous Fury is read by spell id")
assert(panel:find("UnitGroupRolesAssigned", 1, true), "tank role is read via UnitGroupRolesAssigned")
assert(panel:find("C_Traits", 1, true), "talent tree is read via C_Traits")
assert(not panel:find("GetTalentTabInfo", 1, true), "the Missing box does not call Classic GetTalentTabInfo")
assert(panel:find("TEXT_SIZE = 12", 1, true), "the Missing box uses a 12px face")
assert(not panel:find("edgeFile", 1, true), "the Missing box has no border")

local toc = assert(io.open(root .. "ShadowUI.toc", "r")):read("*a")
assert(toc:find("remind\\logic.lua", 1, true), "TOC loads reminder rules")
assert(toc:find("remind\\panel.lua", 1, true), "TOC loads the Missing box")

-- Runtime tests for remind/panel.lua fact reads.
_G.CreateFrame = nil
_G.UnitClass = function() return "Paladin", "PALADIN" end
_G.UnitLevel = function() return 60 end
_G.GetTime = function() return 1000 end
_G.UnitGroupRolesAssigned = function() return "TANK" end
_G.C_SpellBook = {
  IsSpellKnown = function(id) return id == 25780 end,
}
_G.Enum = { SpellBookSpellBank = { Player = 0 } }
_G.C_Secrets = {
  ShouldAurasBeSecret = function() return false end,
}
_G.C_UnitAuras = {
  GetPlayerAuraBySpellID = function() return nil end,
  GetAuraDataBySpellName = function() return nil end,
}
_G.C_ClassTalents = {
  GetActiveConfigID = function() return 1 end,
}
_G.C_Traits = {
  ConfigHasStagedChanges = function() return false end,
  GetConfigInfo = function() return { treeIDs = { 1100 } } end,
  GetGroupDisplayInfoByTreeID = function()
    return {
      { groupID = 10, orderIndex = 0 },
      { groupID = 20, orderIndex = 1 },
      { groupID = 30, orderIndex = 2 },
    }
  end,
  GetGroupCurrencyInfo = function()
    return {
      { traitNodeGroupID = 10, currencyInfos = { { spent = 5 } } },
      { traitNodeGroupID = 20, currencyInfos = { { spent = 21 } } },
      { traitNodeGroupID = 30, currencyInfos = { { spent = 10 } } },
    }
  end,
}

assert(loadfile(root .. "remind/panel.lua"))()

local facts = Addon:ReadRemindFacts()
assert(facts.class == "PALADIN", "reads paladin class")
assert(facts.righteousFuryKnown == true, "reads RF known via C_SpellBook.IsSpellKnown")
assert(facts.groupRole == "TANK", "reads tank group role")
assert(facts.talentTree == 2 and facts.talentTreeRestricted == false, "group currency path detects Protection (tree 2)")
assert(facts.righteousFury == false and facts.righteousFuryRestricted == false, "absent RF aura returns false")

-- Tied trait groups return 0 (not restricted).
_G.C_Traits.GetGroupCurrencyInfo = function()
  return {
    { traitNodeGroupID = 10, currencyInfos = { { spent = 10 } } },
    { traitNodeGroupID = 20, currencyInfos = { { spent = 10 } } },
    { traitNodeGroupID = 30, currencyInfos = { { spent = 5 } } },
  }
end
facts = Addon:ReadRemindFacts()
assert(facts.talentTree == 0 and facts.talentTreeRestricted == false, "tied trait groups return 0")

-- Fallback posX-thirds path when group display info is unavailable.
_G.C_Traits.GetGroupDisplayInfoByTreeID = nil
_G.C_Traits.GetTreeNodes = function() return { 1, 2, 3 } end
_G.C_Traits.GetNodeInfo = function(_, id)
  if id == 1 then return { posX = 0, currentRank = 3 } end
  if id == 2 then return { posX = 150, currentRank = 20 } end
  return { posX = 300, currentRank = 5 }
end
facts = Addon:ReadRemindFacts()
assert(facts.talentTree == 2 and facts.talentTreeRestricted == false, "posX fallback detects Protection (tree 2)")

-- Active RF aura returns remaining seconds.
_G.C_UnitAuras.GetPlayerAuraBySpellID = function(id)
  if id == 25780 then
    return { duration = 1800, expirationTime = 1120 }
  end
  return nil
end
facts = Addon:ReadRemindFacts()
assert(type(facts.righteousFury) == "table" and facts.righteousFury.remaining == 120,
  "active RF aura returns remaining duration")

-- Secret auras block RF reads.
_G.C_Secrets.ShouldAurasBeSecret = function() return true end
facts = Addon:ReadRemindFacts()
assert(facts.righteousFury == nil and facts.righteousFuryRestricted == true,
  "secret auras mark RF read restricted")

-- Class buff reminders (logic + panel reads).
local classMissing = texts({
  classBuffs = {
    { id = "warlockArmor", missingName = "Demon Armor", state = false },
    { id = "mageIntellect", missingName = "Arcane Intellect", state = { name = "Arcane Intellect", remaining = 90 } },
    { id = "mageArmor", missingName = "Mage Armor", state = { name = "Ice Armor", remaining = 1200 } },
  },
})
assert(classMissing.warlockArmor == "No Demon Armor", "missing class buff lists best known spell")
assert(classMissing.mageIntellect == "Arcane Intellect (2m left)", "low class buff shows remaining time")
assert(classMissing.mageArmor == nil, "long class buff stays quiet")

-- Low spell rank detection (logic + RecordRemindCast).
local lowRankRows = texts({
  lowRanks = {
    { name = "Fireball", rank = 3, maxRank = 5 },
    { name = "Frostbolt", rank = 4, maxRank = 4 },
  },
})
assert(lowRankRows["lowRank:Fireball"] == "Fireball (Rank 3/5)", "low rank cast is listed")
assert(lowRankRows["lowRank:Frostbolt"] == nil, "max rank cast is not listed")

_G.C_Secrets.ShouldAurasBeSecret = function() return false end
_G.UnitClass = function() return "Warlock", "WARLOCK" end
_G.C_SpellBook = {
  IsSpellKnown = function(id) return id == 706 or id == 687 end,
}
_G.C_UnitAuras.GetAuraDataBySpellName = function() return nil end
facts = Addon:ReadRemindFacts()
assert(type(facts.classBuffs) == "table" and #facts.classBuffs == 1, "warlock gets armor group")
assert(facts.classBuffs[1].missingName == "Demon Armor", "warlock picks Demon Armor over Demon Skin when both known")
assert(facts.classBuffs[1].state == false, "missing Demon Armor returns false")

_G.C_Spell = {
  GetSpellInfo = function(arg)
    if arg == 143 then return { name = "Fireball", spellID = 143, iconID = 135812 } end
    if arg == "Fireball" or arg == 10151 then return { name = "Fireball", spellID = 10151, iconID = 135812 } end
  end,
  GetSpellSubtext = function(id)
    if id == 143 then return "Rank 3" end
    if id == 10151 then return "Rank 10" end
  end,
}
Addon:RecordRemindCast(143)
facts = Addon:ReadRemindFacts()
assert(#facts.lowRanks == 1 and facts.lowRanks[1].name == "Fireball" and facts.lowRanks[1].rank == 3 and facts.lowRanks[1].maxRank == 10,
  "RecordRemindCast flags lower rank cast")
Addon:RecordRemindCast(10151)
facts = Addon:ReadRemindFacts()
assert(#facts.lowRanks == 0, "casting max rank clears low rank reminder")

-- Downranked blessing applied to a lower-level friendly player does not trigger low rank reminder.
_G.C_Spell = {
  GetSpellInfo = function(arg)
    if arg == 19834 then return { name = "Blessing of Might", spellID = 19834, iconID = 135906 } end
    if arg == "Blessing of Might" or arg == 19838 then return { name = "Blessing of Might", spellID = 19838, iconID = 135906 } end
  end,
  GetSpellSubtext = function(id)
    if id == 19834 then return "Rank 2" end
    if id == 19838 then return "Rank 6" end
  end,
}
_G.UnitExists = function(unit) return unit == "target" or unit == "party1" end
_G.UnitIsUnit = function(a, b) return a == b end
_G.UnitIsPlayer = function() return true end
_G.UnitIsFriend = function() return true end
_G.UnitName = function(unit)
  if unit == "target" then return "Lowbie" end
  if unit == "party1" then return "MouseoverLowbie" end
  return "Self"
end
_G.UnitLevel = function(unit)
  if unit == "player" then return 60 end
  if unit == "target" then return 20 end
  if unit == "party1" then return 15 end
  return 60
end
Addon:RecordRemindCast(19834)
facts = Addon:ReadRemindFacts()
assert(#facts.lowRanks == 0, "blessing on lower-level target does not trigger low rank reminder")

-- Mouseover/party cast on lower-level player while targeting same-level player also stays quiet.
_G.UnitLevel = function(unit)
  if unit == "player" or unit == "target" then return 60 end
  if unit == "party1" then return 15 end
  return 60
end
Addon:RecordRemindCast(19834, "MouseoverLowbie-Realm")
facts = Addon:ReadRemindFacts()
assert(#facts.lowRanks == 0, "blessing on lower-level party member via target name does not trigger low rank reminder")

-- Casting a lower-rank blessing on a same-level friendly player still triggers the reminder.
Addon:RecordRemindCast(19834, "Lowbie")
facts = Addon:ReadRemindFacts()
assert(#facts.lowRanks == 1 and facts.lowRanks[1].name == "Blessing of Might",
  "lower-rank blessing on same-level player still triggers low rank reminder")
Addon:RecordRemindCast(19838)
facts = Addon:ReadRemindFacts()
assert(#facts.lowRanks == 0, "max-rank blessing clears low rank reminder")
_G.UnitExists = nil
_G.UnitIsUnit = nil
_G.UnitIsPlayer = nil
_G.UnitIsFriend = nil
_G.UnitName = nil
_G.UnitLevel = function() return 60 end

-- Paladin blessings scale with paladins in party/raid.
local multiBless = texts({
  classBuffs = {
    { id = "paladinBlessing", missingName = "Blessing", pluralName = "Blessings", state = { count = 1, expected = 2, name = "Blessing of Kings", remaining = 600 } },
  },
})
assert(multiBless.paladinBlessing == "Blessings (1/2)", "2 paladins in group with 1 blessing shows 1/2")

local multiBlessZero = texts({
  classBuffs = {
    { id = "paladinBlessing", missingName = "Blessing", pluralName = "Blessings", state = { count = 0, expected = 2 } },
  },
})
assert(multiBlessZero.paladinBlessing == "No Blessing (0/2)", "2 paladins in group with 0 blessings shows 0/2")

local multiBlessFull = texts({
  classBuffs = {
    { id = "paladinBlessing", missingName = "Blessing", pluralName = "Blessings", state = { count = 2, expected = 2, name = "Blessing of Might", remaining = 900 } },
  },
})
assert(multiBlessFull.paladinBlessing == nil, "2 paladins in group with 2 long blessings stays quiet")

_G.UnitClass = function(unit)
  if unit == "player" or unit == "party1" then return "Paladin", "PALADIN" end
  return "Mage", "MAGE"
end
_G.IsInGroup = function() return true end
_G.IsInRaid = function() return false end
_G.GetNumGroupMembers = function() return 3 end
_G.C_SpellBook = {
  IsSpellKnown = function(id) return id == 20217 or id == 19740 end,
}
_G.C_UnitAuras.GetAuraDataBySpellName = function(_, name)
  if name == "Blessing of Kings" then
    return { duration = 300, expirationTime = 1250 }
  end
  return nil
end
facts = Addon:ReadRemindFacts()
assert(facts.classBuffs[1].state.count == 1 and facts.classBuffs[1].state.expected == 2,
  "party with 2 paladins expects 2 blessings")

-- Warlock soul shard count read.
_G.UnitClass = function() return "Warlock", "WARLOCK" end
_G.C_Container = {
  GetContainerNumSlots = function() return 0 end,
  GetContainerItemInfo = function() return nil end,
}
_G.C_Item = {
  GetItemCount = function(id) return id == 6265 and 3 or 0 end,
}
facts = Addon:ReadRemindFacts()
assert(facts.soulShards == 3, "reads warlock soul shard count via item 6265")

-- Mage picks highest known mana gem and reads its count.
_G.UnitClass = function() return "Mage", "MAGE" end
_G.C_SpellBook = {
  IsSpellKnown = function(id) return id == 3552 or id == 759 end,
}
_G.C_Item = {
  GetItemCount = function(id) return id == 5514 and 1 or 0 end,
}
facts = Addon:ReadRemindFacts()
assert(type(facts.manaGem) == "table" and facts.manaGem.name == "Mana Jade" and facts.manaGem.count == 0,
  "mage picks Mana Jade over Mana Agate when both known and reads count of Mana Jade")

-- Party/raid class buff reminders: whole group first, then individuals.
local raidBuffRows = Addon:CollectReminders({
  level = 60,
  class = "PRIEST",
  groupBuffs = {
    {
      id = "priestFortitude",
      name = "Power Word: Fortitude",
      icon = "Interface\\Icons\\Spell_Holy_WordFortitude",
      inRaid = true,
      groups = {
        { subgroup = 1, eligible = 5, missing = { "Alice", "Bob" } },
        { subgroup = 2, eligible = 5, missing = { "C1", "C2", "C3", "C4", "C5" } },
      },
    },
  },
})
assert(#raidBuffRows == 3, "expected 1 whole-group row + 2 individual rows, got " .. #raidBuffRows)
assert(raidBuffRows[1].text == "Group 2: Power Word: Fortitude", "whole raid group appears first")
assert(raidBuffRows[2].text == "Alice: Power Word: Fortitude", "first individual after whole groups")
assert(raidBuffRows[3].text == "Bob: Power Word: Fortitude", "second individual after whole groups")

local partyBuffRows = Addon:CollectReminders({
  level = 60,
  class = "DRUID",
  groupBuffs = {
    {
      id = "druidMark",
      name = "Mark of the Wild",
      icon = "Interface\\Icons\\Spell_Nature_Regeneration",
      inRaid = false,
      groups = {
        { subgroup = 1, eligible = 3, missing = { "Tank", "Healer", "Dps" } },
      },
    },
  },
})
assert(#partyBuffRows == 1 and partyBuffRows[1].text == "Party: Mark of the Wild",
  "whole 5-man party missing shows Party: <Buff>")

-- Paladin Blessings collector: non-paladin returns nil, paladin returns legend + member badges.
assert(Addon:CollectPaladinBlessings({ class = "MAGE", paladinBlessings = { members = { { name = "A" } } } }) == nil,
  "non-paladin gets nil blessings data")

local blessData = Addon:CollectPaladinBlessings({
  class = "PALADIN",
  paladinBlessings = {
    paladins = { { index = 1, name = "Uther" }, { index = 2, name = "Arthas" } },
    members = {
      {
        name = "Jaina",
        class = "MAGE",
        subgroup = 1,
        blessings = {
          { kind = "kings", name = "Blessing of Kings", icon = "icon1", casterIndex = 1 },
          { kind = "wisdom", name = "Blessing of Wisdom", icon = "icon2", casterIndex = 2 },
        },
      },
      {
        name = "Thrall",
        class = "SHAMAN",
        subgroup = 1,
        blessings = {
          { kind = "might", name = "Blessing of Might", icon = "icon3", casterIndex = nil },
        },
      },
    },
  },
})
assert(blessData and #blessData.paladins == 2 and #blessData.rows == 2, "paladin blessings collects legend and members")
assert(blessData.paladins[1].hex ~= blessData.paladins[2].hex, "distinct badge colors for paladins 1 and 2")
assert(blessData.rows[1].blessings[1].badge == "1" and blessData.rows[1].blessings[2].badge == "2",
  "member blessings carry caster badge numbers")
assert(blessData.rows[2].blessings[1].badge == "?", "unknown caster falls back to ? badge")

-- ReadRemindFacts integration: Paladin in party reads sourceUnit -> casterIndex.
_G.UnitExists = function(u) return u == "player" or u == "party1" or u == "party2" end
_G.UnitIsConnected = function() return true end
_G.UnitIsDeadOrGhost = function() return false end
_G.UnitName = function(u)
  if u == "player" then return "Uther" end
  if u == "party1" then return "Arthas-Realm" end
  if u == "party2" then return "Jaina" end
end
_G.UnitClass = function(u)
  if u == "player" or u == "party1" then return "Paladin", "PALADIN" end
  return "Mage", "MAGE"
end
_G.IsInGroup = function() return true end
_G.IsInRaid = function() return false end
_G.GetNumGroupMembers = function() return 3 end
_G.C_SpellBook = {
  IsSpellKnown = function(id) return id == 20217 or id == 19742 end,
}
_G.C_UnitAuras.GetAuraDataBySpellName = function(unit, name)
  if unit == "party2" and name == "Blessing of Kings" then
    return { duration = 300, expirationTime = 1250, sourceUnit = "player" }
  end
  if unit == "party2" and name == "Blessing of Wisdom" then
    return { duration = 300, expirationTime = 1250, sourceUnit = "party1" }
  end
  return nil
end
facts = Addon:ReadRemindFacts()
assert(facts.paladinBlessings and #facts.paladinBlessings.paladins == 2, "reads both paladins in party")
assert(facts.paladinBlessings.paladins[1].name == "Uther" and facts.paladinBlessings.paladins[2].name == "Arthas",
  "player paladin is badge 1, party paladin is badge 2")
local jaina = facts.paladinBlessings.members[3]
assert(jaina.name == "Jaina" and #jaina.blessings == 2, "reads both blessings on Jaina")
assert(jaina.blessings[1].casterIndex == 1 and jaina.blessings[2].casterIndex == 2,
  "maps sourceUnit to paladin badge index")

-- Compact padding/width and Edit Mode scale persistence.
assert(panel:find("PAD = 6", 1, true), "Missing box uses tight 6px padding")
assert(panel:find("EXTRA_WIDTH = 4", 1, true), "Missing box keeps minimal extra width")
assert(not panel:find("boxWidth < 200", 1, true), "Missing box does not force a 200px minimum width")

local remindSettings = { useReminders = true }
function Addon:GetSettings() return remindSettings end
function Addon:RelativeScreenAnchor(left, bottom) return "BOTTOMLEFT", left, bottom end
Addon.editMode = true

local fakeBox = {
  left = 100,
  bottom = 200,
  width = 96,
  height = 28,
  scale = 1,
}
function fakeBox:GetLeft() return self.left end
function fakeBox:GetBottom() return self.bottom end
function fakeBox:GetWidth() return self.width end
function fakeBox:GetHeight() return self.height end
function fakeBox:GetScale() return self.scale end
function fakeBox:SetScale(s) self.scale = s end
function fakeBox:ClearAllPoints() self.points = {} end
function fakeBox:SetPoint(...) self.point = { ... } end

assert(Addon:RemindScale() == 1, "default remind scale is 1")
Addon:PersistRemindScale(fakeBox, 1.35)
assert(remindSettings.remindScale == 1.35, "persists remind scale to account settings")
assert(Addon:RemindScale() == 1.35, "reads persisted remind scale")
assert(fakeBox.scale == 1.35, "applies persisted scale to frame")
Addon:PersistRemindScale(fakeBox, 5)
assert(remindSettings.remindScale == 2.5, "clamps remind scale at max 2.5")
Addon:PersistRemindScale(fakeBox, 0.1)
assert(remindSettings.remindScale == 0.5, "clamps remind scale at min 0.5")

assert(Addon:BlessingsScale() == 1, "default blessings scale is 1")
Addon:PersistBlessingsScale(fakeBox, 0.85)
assert(remindSettings.blessingsScale == 0.85, "persists blessings scale to account settings")
assert(Addon:BlessingsScale() == 0.85, "reads persisted blessings scale")

print("remind_spec OK")
