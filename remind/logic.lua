--[[
  Purpose: Decide which Missing rows to show. Callers pass plain facts.
           This file does not read units, auras, bags, or the zone.
  Deps: none
  Public: ShadowUI:CollectReminders(facts), ShadowUI:CollectPaladinBlessings(facts),
          ShadowUI:PaladinBadgeColor(index), ShadowUI:RemindLimits(),
          ShadowUI:RemindItemKind(name), ShadowUI:RemindIsDrink(spell, item),
          ShadowUI:RemindWeaponKind(classID, subclassID, subType)
]]

local addonName, ns = ...
ns = ns or {}
local Addon = LibStub("AceAddon-3.0"):GetAddon("ShadowUI")

local FOOD_LOW = 180
local RF_LOW = 180
local CLASS_BUFF_LOW = 180
local REST_LOW = 600
local AWARENESS_LOW = 180
local REST_STACKS = 3
local WATER_LOW = 10
local AMMO_LOW = 200
local SOUL_SHARD_LOW = 5
local DEFAULT_MAX_LEVEL = 60
local SLEEPING_BAG = "Cozy Sleeping Bag"

local ICONS = {
  food = "Interface\\Icons\\Spell_Misc_Food",
  rest = "Interface\\Icons\\INV_Misc_Bag_10",
  healthstone = "Interface\\Icons\\INV_Stone_04",
  soulstone = "Interface\\Icons\\Spell_Shadow_SoulGem",
  stone = "Interface\\Icons\\INV_Misc_Gem_Sapphire_01",
  soulShards = "Interface\\Icons\\INV_Misc_Gem_Amethyst_02",
  manaGem = "Interface\\Icons\\INV_Misc_Gem_Ruby_01",
  righteousFury = "Interface\\Icons\\Spell_Holy_SealOfFury",
  water = "Interface\\Icons\\INV_Drink_07",
  ammo = "Interface\\Icons\\INV_Ammo_Arrow_02",
  awareness = "Interface\\Icons\\INV_10_DungeonJewelry_Dragon_Trinket_2ArcaneMagical_Blue",
  dawn = "Interface\\Icons\\INV_Jewelry_Talisman_07",
  missing = "Interface\\Icons\\INV_Misc_QuestionMark",
}

-- Classic instance ids. A localized name still matches the words below.
local DAWN_INSTANCE = {
  [289] = true,
  [329] = true,
}

ns.Remind = true
if addonName == nil then
  addonName = "ShadowUI"
end

function Addon:RemindLimits()
  return {
    foodLow = FOOD_LOW,
    rfLow = RF_LOW,
    classBuffLow = CLASS_BUFF_LOW,
    restLow = REST_LOW,
    awarenessLow = AWARENESS_LOW,
    restStacks = REST_STACKS,
    waterLow = WATER_LOW,
    ammoLow = AMMO_LOW,
    soulShardLow = SOUL_SHARD_LOW,
    maxLevel = DEFAULT_MAX_LEVEL,
  }
end

function Addon:RemindItemKind(name)
  if type(name) ~= "string" then
    return nil
  end
  local lower = name:lower()
  if lower:find("healthstone", 1, true) then
    return "health"
  end
  if lower:find("soulstone", 1, true) then
    return "soul"
  end
  if lower:find("spellstone", 1, true) then
    return "spell"
  end
  if lower:find("firestone", 1, true) then
    return "fire"
  end
  if lower:find("sleeping bag", 1, true) then
    return "bag"
  end
end

function Addon:RemindIsDrink(spellName, itemName)
  if type(spellName) == "string" then
    local spell = spellName:lower()
    if spell == "drink" or spell:find("drink", 1, true) or spell:find("water", 1, true) then
      return true
    end
  end
  if type(itemName) == "string" then
    local item = itemName:lower()
    if item:find("water", 1, true) or item:find("milk", 1, true)
      or item:find("juice", 1, true) or item:find("nectar", 1, true)
      or item:find("morning glory dew", 1, true) then
      return true
    end
  end
  return false
end

function Addon:RemindWeaponKind(classID, subclassID, subType)
  local weaponClass = classID == nil or classID == 2
  if weaponClass and type(subclassID) == "number" then
    if subclassID == 2 or subclassID == 3 or subclassID == 18 then
      return "shot"
    end
    if subclassID == 16 then
      return "thrown"
    end
  end
  if type(subType) == "string" then
    local kind = subType:lower()
    if kind:find("bow", 1, true) or kind:find("gun", 1, true) or kind:find("crossbow", 1, true) then
      return "shot"
    end
    if kind:find("thrown", 1, true) then
      return "thrown"
    end
  end
end

local function rowIcon(facts, key)
  local icons = type(facts) == "table" and facts.icons or nil
  if type(icons) == "table" and icons[key] ~= nil then
    return icons[key]
  end
  return ICONS[key]
end

local function addRow(rows, id, text, icon)
  rows[#rows + 1] = {
    id = id,
    text = text,
    icon = icon,
  }
end

local function formatRemaining(seconds)
  if seconds < 60 then
    local whole = math.floor(seconds + 0.5)
    if whole < 1 then
      whole = 1
    end
    return whole .. "s left"
  end
  local whole = math.floor(seconds / 60 + 0.5)
  if whole < 1 then
    whole = 1
  end
  return whole .. "m left"
end

local function leveling(facts)
  local level = facts.level
  local maxLevel = facts.maxLevel
  if type(maxLevel) ~= "number" or maxLevel <= 0 then
    maxLevel = DEFAULT_MAX_LEVEL
  end
  return type(level) == "number" and level > 0 and level < maxLevel
end

local function addRest(rows, facts)
  if not facts.hasSleepingBag then
    return
  end
  local rest = facts.rest
  local icon = rowIcon(facts, "rest")
  if rest == false then
    addRow(rows, "rest", "Use " .. SLEEPING_BAG, icon)
    return
  end
  if type(rest) ~= "table" then
    return
  end
  if type(rest.remaining) == "number" and rest.remaining <= REST_LOW then
    addRow(rows, "rest", SLEEPING_BAG .. " (" .. formatRemaining(rest.remaining) .. ")", icon)
    return
  end
  if type(rest.stacks) == "number" and rest.stacks < REST_STACKS then
    addRow(rows, "rest", SLEEPING_BAG .. " " .. rest.stacks .. "/" .. REST_STACKS, icon)
  end
end

local function addFood(rows, facts)
  local food = facts.food
  local icon = rowIcon(facts, "food")
  if food == false then
    addRow(rows, "food", "Missing Well Fed", icon)
    return
  end
  if type(food) == "table" and type(food.remaining) == "number" and food.remaining <= FOOD_LOW then
    addRow(rows, "food", "Well Fed (" .. formatRemaining(food.remaining) .. ")", icon)
  end
end

local function addWarlock(rows, facts)
  if facts.class ~= "WARLOCK" then
    return
  end
  if facts.healthstone == 0 then
    addRow(rows, "healthstone", "No healthstone", rowIcon(facts, "healthstone"))
  end
  if facts.soulstoneBuff == false and facts.soulstoneItem == 0 then
    addRow(rows, "soulstone", "No soulstone", rowIcon(facts, "soulstone"))
  elseif facts.soulstoneBuff == false and type(facts.soulstoneItem) == "number" and facts.soulstoneItem > 0 then
    addRow(rows, "soulstone", "Use soulstone", rowIcon(facts, "soulstone"))
  end
  if type(facts.soulShards) == "number" and facts.soulShards < SOUL_SHARD_LOW then
    local icon = rowIcon(facts, "soulShards")
    if facts.soulShards <= 0 then
      addRow(rows, "soulShards", "No soul shards", icon)
    else
      addRow(rows, "soulShards", "Soul shards " .. facts.soulShards, icon)
    end
  end
  if facts.stoneEquipped ~= false then
    return
  end
  if type(facts.spellstone) ~= "number" or type(facts.firestone) ~= "number" then
    return
  end
  local carried = facts.spellstone + facts.firestone
  if carried > 0 then
    addRow(rows, "stone", "Equip stone", rowIcon(facts, "stone"))
  else
    addRow(rows, "stone", "No stone", rowIcon(facts, "stone"))
  end
end

local function addMage(rows, facts)
  if facts.class ~= "MAGE" then
    return
  end
  local gem = facts.manaGem
  if type(gem) ~= "table" or type(gem.name) ~= "string" then
    return
  end
  if type(gem.count) ~= "number" or gem.count > 0 then
    return
  end
  addRow(rows, "manaGem", "No " .. gem.name, gem.icon or rowIcon(facts, "manaGem"))
end

local function addRighteousFury(rows, facts)
  if facts.class ~= "PALADIN" then
    return
  end
  if facts.righteousFuryKnown ~= true then
    return
  end
  local isProt = facts.talentTree == 2
  local isTankRole = facts.groupRole == "TANK"
  if not isProt and not isTankRole then
    return
  end
  local rf = facts.righteousFury
  local icon = rowIcon(facts, "righteousFury")
  if rf == false then
    addRow(rows, "righteousFury", "No Righteous Fury", icon)
    return
  end
  if type(rf) == "table" and type(rf.remaining) == "number" and rf.remaining <= RF_LOW then
    addRow(rows, "righteousFury", "Righteous Fury (" .. formatRemaining(rf.remaining) .. ")", icon)
  end
end

local function addWater(rows, facts)
  if not facts.usesMana or type(facts.water) ~= "number" then
    return
  end
  if facts.water >= WATER_LOW then
    return
  end
  if facts.waterPending then
    return
  end
  local icon = rowIcon(facts, "water")
  if facts.water <= 0 then
    addRow(rows, "water", "No water", icon)
  else
    addRow(rows, "water", "Water " .. facts.water, icon)
  end
end

local function addAmmo(rows, facts)
  if facts.ammoKind ~= "shot" and facts.ammoKind ~= "thrown" then
    return
  end
  if type(facts.ammo) ~= "number" then
    return
  end
  local icon = rowIcon(facts, "ammo")
  if facts.ammo <= 0 then
    addRow(rows, "ammo", "No ammo", icon)
  elseif facts.ammo < AMMO_LOW then
    addRow(rows, "ammo", "Ammo " .. facts.ammo, icon)
  end
end

local function addAwareness(rows, facts)
  if facts.hasAttractor ~= true then
    return
  end
  local awareness = facts.awareness
  local icon = rowIcon(facts, "awareness")
  if awareness == false then
    addRow(rows, "awareness", "No Magical Awareness", icon)
    return
  end
  if type(awareness) == "table" and type(awareness.remaining) == "number" and awareness.remaining <= AWARENESS_LOW then
    addRow(rows, "awareness", "Magical Awareness (" .. formatRemaining(awareness.remaining) .. ")", icon)
  end
end

local function inDawnDungeon(facts)
  if type(facts.instanceID) == "number" and DAWN_INSTANCE[facts.instanceID] then
    return true
  end
  if type(facts.zone) ~= "string" then
    return false
  end
  local zone = facts.zone:lower()
  if zone:find("stratholme", 1, true) then
    return true
  end
  if zone:find("scholomance", 1, true) then
    return true
  end
  return false
end

local function addDawn(rows, facts)
  if not inDawnDungeon(facts) then
    return
  end
  if facts.dawnEquipped ~= false then
    return
  end
  if type(facts.dawnCount) ~= "number" then
    return
  end
  local icon = rowIcon(facts, "dawn")
  if facts.dawnCount > 0 then
    addRow(rows, "dawn", "Equip Argent Dawn", icon)
  else
    addRow(rows, "dawn", "No Argent Dawn", icon)
  end
end

local function addClassBuffs(rows, facts)
  local list = facts.classBuffs
  if type(list) ~= "table" then
    return
  end
  for i = 1, #list do
    local entry = list[i]
    if type(entry) == "table" and type(entry.id) == "string" then
      local icon = entry.icon or ICONS.missing
      local state = entry.state
      if state == false and type(entry.missingName) == "string" then
        addRow(rows, entry.id, "No " .. entry.missingName, icon)
      elseif type(state) == "table" then
        if type(state.expected) == "number" and state.expected > 1
          and type(state.count) == "number" and state.count < state.expected then
          if state.count == 0 then
            addRow(rows, entry.id, "No " .. (entry.missingName or entry.id) .. " (0/" .. state.expected .. ")", icon)
          else
            local label = entry.pluralName or entry.missingName or entry.id
            addRow(rows, entry.id, label .. " (" .. state.count .. "/" .. state.expected .. ")", icon)
          end
        elseif type(state.remaining) == "number" and state.remaining <= CLASS_BUFF_LOW then
          local label = state.name or entry.missingName or entry.id
          addRow(rows, entry.id, label .. " (" .. formatRemaining(state.remaining) .. ")", icon)
        end
      end
    end
  end
end

local function addLowRanks(rows, facts)
  local list = facts.lowRanks
  if type(list) ~= "table" then
    return
  end
  for i = 1, #list do
    local entry = list[i]
    if type(entry) == "table" and type(entry.name) == "string"
      and type(entry.rank) == "number" and type(entry.maxRank) == "number"
      and entry.rank < entry.maxRank then
      local icon = entry.icon or ICONS.missing
      addRow(rows, "lowRank:" .. entry.name,
        entry.name .. " (Rank " .. entry.rank .. "/" .. entry.maxRank .. ")", icon)
    end
  end
end

local PALADIN_BADGE_COLORS = {
  { 1.00, 0.82, 0.00, "ffd100" },
  { 0.35, 0.78, 1.00, "59c7ff" },
  { 0.30, 0.90, 0.45, "4de673" },
  { 1.00, 0.50, 0.25, "ff8040" },
  { 0.78, 0.50, 1.00, "c780ff" },
  { 0.96, 0.55, 0.73, "f58cba" },
  { 0.25, 0.90, 0.85, "40e6d9" },
  { 1.00, 0.35, 0.35, "ff5959" },
}

function Addon:PaladinBadgeColor(index)
  if type(index) ~= "number" or index < 1 then
    return 0.75, 0.75, 0.75, "bfbfbf"
  end
  local slot = ((math.floor(index) - 1) % #PALADIN_BADGE_COLORS) + 1
  local c = PALADIN_BADGE_COLORS[slot]
  return c[1], c[2], c[3], c[4]
end

local function addGroupBuffs(rows, facts)
  local list = facts.groupBuffs
  if type(list) ~= "table" then
    return
  end
  for i = 1, #list do
    local entry = list[i]
    if type(entry) == "table" and type(entry.id) == "string"
      and type(entry.name) == "string" and type(entry.groups) == "table" then
      local icon = entry.icon or ICONS.missing
      local inRaid = entry.inRaid == true
      local individuals = {}
      for g = 1, #entry.groups do
        local grp = entry.groups[g]
        if type(grp) == "table" and type(grp.eligible) == "number" and grp.eligible > 0
          and type(grp.missing) == "table" and #grp.missing > 0 then
          if #grp.missing >= grp.eligible then
            local prefix = inRaid and ("Group " .. tostring(grp.subgroup or g)) or "Party"
            addRow(rows, "groupBuff:" .. entry.id .. ":g" .. tostring(grp.subgroup or g),
              prefix .. ": " .. entry.name, icon)
          else
            for m = 1, #grp.missing do
              local memberName = grp.missing[m]
              if type(memberName) == "string" and memberName ~= "" then
                individuals[#individuals + 1] = memberName
              end
            end
          end
        end
      end
      for m = 1, #individuals do
        addRow(rows, "groupBuff:" .. entry.id .. ":u:" .. individuals[m],
          individuals[m] .. ": " .. entry.name, icon)
      end
    end
  end
end

function Addon:CollectPaladinBlessings(facts)
  facts = type(facts) == "table" and facts or {}
  if facts.class ~= "PALADIN" then
    return nil
  end
  local data = facts.paladinBlessings
  if type(data) ~= "table" then
    return nil
  end
  local members = data.members
  if type(members) ~= "table" or #members == 0 then
    return nil
  end
  local paladins = {}
  if type(data.paladins) == "table" then
    for i = 1, #data.paladins do
      local p = data.paladins[i]
      if type(p) == "table" and type(p.name) == "string" and p.name ~= "" then
        local idx = type(p.index) == "number" and p.index or i
        local r, g, b, hex = self:PaladinBadgeColor(idx)
        paladins[#paladins + 1] = {
          index = idx,
          name = p.name,
          r = r,
          g = g,
          b = b,
          hex = hex,
        }
      end
    end
  end
  local rows = {}
  for i = 1, #members do
    local m = members[i]
    if type(m) == "table" and type(m.name) == "string" and m.name ~= "" then
      local blessings = {}
      if type(m.blessings) == "table" then
        for b = 1, #m.blessings do
          local bl = m.blessings[b]
          if type(bl) == "table" then
            local idx = type(bl.casterIndex) == "number" and bl.casterIndex or nil
            local r, g, bc, hex = self:PaladinBadgeColor(idx)
            blessings[#blessings + 1] = {
              kind = bl.kind,
              name = bl.name,
              icon = bl.icon or ICONS.missing,
              casterIndex = idx,
              badge = idx and tostring(idx) or "?",
              r = r,
              g = g,
              b = bc,
              hex = hex,
            }
          end
        end
      end
      rows[#rows + 1] = {
        name = m.name,
        class = m.class,
        subgroup = m.subgroup,
        blessings = blessings,
      }
    end
  end
  if #rows == 0 then
    return nil
  end
  return {
    paladins = paladins,
    rows = rows,
  }
end

function Addon:CollectReminders(facts)
  facts = type(facts) == "table" and facts or {}
  local rows = {}
  if leveling(facts) then
    addRest(rows, facts)
    addFood(rows, facts)
  end
  addWarlock(rows, facts)
  addMage(rows, facts)
  addRighteousFury(rows, facts)
  addClassBuffs(rows, facts)
  addGroupBuffs(rows, facts)
  addLowRanks(rows, facts)
  addWater(rows, facts)
  addAmmo(rows, facts)
  addAwareness(rows, facts)
  addDawn(rows, facts)
  return rows
end
