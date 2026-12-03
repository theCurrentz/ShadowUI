--[[
  Purpose: Decide which Missing rows to show. Callers pass plain facts.
           This file does not read units, auras, or bags.
  Deps: none
  Public: ShadowUI:CollectReminders(facts), ShadowUI:RemindLimits(),
          ShadowUI:RemindItemKind(name), ShadowUI:RemindIsDrink(spell, item),
          ShadowUI:RemindWeaponKind(classID, subclassID, subType),
          ShadowUI:RemindNameOnBars(name, bodies)
]]

local addonName, ns = ...
ns = ns or {}
local Addon = LibStub("AceAddon-3.0"):GetAddon("ShadowUI")

local FOOD_LOW = 180
local REST_LOW = 600
local REST_STACKS = 3
local WATER_LOW = 10
local AMMO_LOW = 200
local SPELL_CAP = 6
local DEFAULT_MAX_LEVEL = 60

local ICONS = {
  food = "Interface\\Icons\\Spell_Misc_Food",
  rest = "Interface\\Icons\\INV_Misc_Bag_10",
  healthstone = "Interface\\Icons\\INV_Stone_04",
  soulstone = "Interface\\Icons\\Spell_Shadow_SoulGem",
  stone = "Interface\\Icons\\INV_Misc_Gem_Sapphire_01",
  water = "Interface\\Icons\\INV_Drink_07",
  ammo = "Interface\\Icons\\INV_Ammo_Arrow_02",
  missing = "Interface\\Icons\\INV_Misc_QuestionMark",
}

ns.Remind = true
if addonName == nil then
  addonName = "ShadowUI"
end

function Addon:RemindLimits()
  return {
    foodLow = FOOD_LOW,
    restLow = REST_LOW,
    restStacks = REST_STACKS,
    waterLow = WATER_LOW,
    ammoLow = AMMO_LOW,
    spellCap = SPELL_CAP,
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

function Addon:RemindNameOnBars(name, bodies)
  if type(name) ~= "string" or name == "" or type(bodies) ~= "table" then
    return false
  end
  local needle = name:lower()
  for i = 1, #bodies do
    local body = bodies[i]
    if type(body) == "string" then
      local hay = body:lower()
      local startAt = 1
      while true do
        local found, finish = hay:find(needle, startAt, true)
        if not found then
          break
        end
        local before = ""
        if found > 1 then
          before = hay:sub(found - 1, found - 1)
        end
        local after = hay:sub(finish + 1, finish + 1)
        local beforeOk = before == "" or before:match("[%a]") == nil
        local afterOk = after == "" or after:match("[%a]") == nil
        if beforeOk and afterOk then
          return true
        end
        startAt = found + 1
      end
    end
  end
  return false
end

local function rowIcon(facts, key)
  local icons = type(facts) == "table" and facts.icons or nil
  if type(icons) == "table" and icons[key] ~= nil then
    return icons[key]
  end
  return ICONS[key]
end

local function addRow(rows, id, text, icon, spells)
  rows[#rows + 1] = {
    id = id,
    text = text,
    icon = icon,
    spells = spells,
  }
end

local function minutes(seconds)
  local whole = math.floor(seconds / 60 + 0.5)
  if whole < 1 then
    whole = 1
  end
  return whole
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
    addRow(rows, "rest", "No rest", icon)
    return
  end
  if type(rest) ~= "table" then
    return
  end
  if type(rest.remaining) == "number" and rest.remaining <= REST_LOW then
    addRow(rows, "rest", "Rest " .. minutes(rest.remaining) .. "m", icon)
    return
  end
  if type(rest.stacks) == "number" and rest.stacks < REST_STACKS then
    addRow(rows, "rest", "Rest " .. rest.stacks .. "/" .. REST_STACKS, icon)
  end
end

local function addFood(rows, facts)
  local food = facts.food
  local icon = rowIcon(facts, "food")
  if food == false then
    addRow(rows, "food", "No food", icon)
    return
  end
  if type(food) == "table" and type(food.remaining) == "number" and food.remaining <= FOOD_LOW then
    addRow(rows, "food", "Food " .. minutes(food.remaining) .. "m", icon)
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

local function spellPlaced(spell, placedIds, placedNames, bodies)
  if type(spell.id) == "number" and placedIds[spell.id] then
    return true
  end
  if type(spell.name) == "string" and placedNames[spell.name:lower()] then
    return true
  end
  return Addon:RemindNameOnBars(spell.name, bodies)
end

local function addSpells(rows, facts)
  if type(facts.spells) ~= "table" then
    return
  end
  local placedIds = type(facts.placedSpellIDs) == "table" and facts.placedSpellIDs or {}
  local placedNames = {}
  if type(facts.placedNames) == "table" then
    for key, value in pairs(facts.placedNames) do
      if type(key) == "string" and value then
        placedNames[key:lower()] = true
      end
    end
  end
  local bodies = type(facts.macroBodies) == "table" and facts.macroBodies or {}
  local grouped = {}
  local order = {}
  for i = 1, #facts.spells do
    local spell = facts.spells[i]
    if type(spell) == "table" and type(spell.name) == "string" and spell.name ~= "" then
      local key = spell.name:lower()
      local group = grouped[key]
      if not group then
        group = { name = spell.name, icon = spell.icon, placed = false }
        grouped[key] = group
        order[#order + 1] = key
      end
      group.name = spell.name
      if spell.icon ~= nil then
        group.icon = spell.icon
      end
      if spellPlaced(spell, placedIds, placedNames, bodies) then
        group.placed = true
      end
    end
  end
  local missing = {}
  for i = 1, #order do
    local group = grouped[order[i]]
    if group and not group.placed then
      missing[#missing + 1] = { name = group.name, icon = group.icon }
    end
  end
  if #missing == 0 then
    return
  end
  table.sort(missing, function(a, b)
    return a.name < b.name
  end)
  local shown = {}
  for i = 1, #missing do
    if i > SPELL_CAP then
      break
    end
    shown[#shown + 1] = missing[i]
  end
  local text
  if #missing == 1 then
    text = missing[1].name
  elseif #missing > SPELL_CAP then
    text = "Off bars +" .. (#missing - SPELL_CAP)
  else
    text = "Off bars"
  end
  local icon = shown[1] and shown[1].icon or rowIcon(facts, "missing")
  addRow(rows, "spells", text, icon, shown)
end

function Addon:CollectReminders(facts)
  facts = type(facts) == "table" and facts or {}
  local rows = {}
  if leveling(facts) then
    addRest(rows, facts)
    addFood(rows, facts)
  end
  addWarlock(rows, facts)
  addWater(rows, facts)
  addSpells(rows, facts)
  addAmmo(rows, facts)
  return rows
end
