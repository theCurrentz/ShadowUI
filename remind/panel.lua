--[[
  Purpose: Missing box. Icons and short lines for food, the Cozy Sleeping Bag,
           warlock stones, Paladin Righteous Fury, water, ammo, Magical
           Awareness, and an Argent Dawn trinket in Stratholme or Scholomance.
           Layout Edit Mode moves the box. Text uses the chat face at 12px.
  Deps: ShadowUI:CollectReminders(), ShadowUI:ApplyChatFont(),
        ShadowUI:ApplyLortiShadow(), C_UnitAuras.GetAuraDataBySpellName,
        C_UnitAuras.GetPlayerAuraBySpellID, C_Secrets.ShouldAurasBeSecret,
        C_ClassTalents, C_Traits, C_SpellBook.IsSpellKnown,
        UnitGroupRolesAssigned, C_Item, C_Container, GetInstanceInfo,
        GetInventoryItemID
  Public: ShadowUI:RemindFrame(), ShadowUI:BlessingsFrame(),
          ShadowUI:RefreshReminders(), ShadowUI:RemindersEnabled(),
          ShadowUI:RemindScale(), ShadowUI:BlessingsScale(),
          ShadowUI:PersistRemindAnchor(frame), ShadowUI:PersistRemindScale(frame, scale),
          ShadowUI:PersistBlessingsAnchor(frame), ShadowUI:PersistBlessingsScale(frame, scale)
]]

local addonName, ns = ...
ns = ns or {}
local Addon = LibStub("AceAddon-3.0"):GetAddon("ShadowUI")

local FOOD_AURA = 1243969
local WELL_FED_NAME = "Well Fed"
local RIGHTEOUS_FURY_AURA = 25780
local RIGHTEOUS_FURY_NAME = "Righteous Fury"
local REST_AURA = 429959
local AWARENESS_AURA = 1297774
local ATTRACTOR = 281371
local DAWN_ITEMS = { 12846, 13209, 19812 }
local SLEEPING_BAG = 211527
local HEALTHSTONES = { 5512, 5511, 5509, 5510, 9421 }
local SOULSTONE_ITEMS = { 5232, 16892, 16893, 16895, 16896 }
local SOULSTONE_BUFFS = { 20707, 20762, 20763, 20765, 20764, 27239 }
local SPELLSTONES = { 5522, 13602, 13603 }
local FIRESTONES = { 1254, 13699, 13700, 13701 }
local SOUL_SHARD = 6265
-- Ordered best-first. First known spell selects the level-appropriate mana gem.
local MANA_GEMS = {
  { spellID = 10054, itemID = 8008, name = "Mana Ruby", icon = "Interface\\Icons\\INV_Misc_Gem_Ruby_01" },
  { spellID = 10053, itemID = 8007, name = "Mana Citrine", icon = "Interface\\Icons\\INV_Misc_Gem_Opal_01" },
  { spellID = 3552, itemID = 5513, name = "Mana Jade", icon = "Interface\\Icons\\INV_Misc_Gem_Emerald_02" },
  { spellID = 759, itemID = 5514, name = "Mana Agate", icon = "Interface\\Icons\\INV_Misc_Gem_Emerald_01" },
}
local CONJURED_WATER = { 5350, 2288, 2136, 3772, 8077, 8078, 8079 }
local PAD = 6
local ICON = 16
local GAP = 4
local TEXT_SIZE = 12
local EXTRA_WIDTH = 4
local SCALE_MIN = 0.5
local SCALE_MAX = 2.5
local MANA = {
  HUNTER = true,
  PALADIN = true,
  PRIEST = true,
  SHAMAN = true,
  MAGE = true,
  WARLOCK = true,
  DRUID = true,
}

-- Ordered best-first per group. First known spell supplies the missing label and icon.
local CLASS_BUFF_GROUPS = {
  WARLOCK = {
    {
      id = "warlockArmor",
      spells = {
        { id = 706, name = "Demon Armor", icon = "Interface\\Icons\\Spell_Shadow_RagingScream" },
        { id = 687, name = "Demon Skin", icon = "Interface\\Icons\\Spell_Shadow_RagingScream" },
      },
    },
  },
  MAGE = {
    {
      id = "mageIntellect",
      spells = {
        { id = 23028, name = "Arcane Brilliance", icon = "Interface\\Icons\\Spell_Holy_ArcaneIntellect" },
        { id = 1459, name = "Arcane Intellect", icon = "Interface\\Icons\\Spell_Holy_MagicalSentry" },
      },
    },
    {
      id = "mageArmor",
      spells = {
        { id = 6117, name = "Mage Armor", icon = "Interface\\Icons\\Spell_MageArmor" },
        { id = 7302, name = "Ice Armor", icon = "Interface\\Icons\\Spell_Frost_FrostArmor02" },
        { id = 168, name = "Frost Armor", icon = "Interface\\Icons\\Spell_Frost_FrostArmor02" },
      },
    },
  },
  PRIEST = {
    {
      id = "priestFortitude",
      spells = {
        { id = 21562, name = "Prayer of Fortitude", icon = "Interface\\Icons\\Spell_Holy_PrayerOfFortitude" },
        { id = 1243, name = "Power Word: Fortitude", icon = "Interface\\Icons\\Spell_Holy_WordFortitude" },
      },
    },
    {
      id = "priestInnerFire",
      spells = {
        { id = 588, name = "Inner Fire", icon = "Interface\\Icons\\Spell_Holy_InnerFire" },
      },
    },
    {
      id = "priestShadowform",
      timed = false,
      spells = {
        { id = 15473, name = "Shadowform", icon = "Interface\\Icons\\Spell_Shadow_Shadowform" },
      },
    },
  },
  DRUID = {
    {
      id = "druidMark",
      spells = {
        { id = 21849, name = "Gift of the Wild", icon = "Interface\\Icons\\Spell_Nature_Regeneration" },
        { id = 1126, name = "Mark of the Wild", icon = "Interface\\Icons\\Spell_Nature_Regeneration" },
      },
    },
    {
      id = "druidThorns",
      spells = {
        { id = 467, name = "Thorns", icon = "Interface\\Icons\\Spell_Nature_Thorns" },
      },
    },
    {
      id = "druidOmen",
      spells = {
        { id = 16864, name = "Omen of Clarity", icon = "Interface\\Icons\\Spell_Nature_CrystalBall" },
      },
    },
  },
  HUNTER = {
    {
      id = "hunterAspect",
      missingLabel = "Aspect",
      timed = false,
      spells = {
        { id = 13165, name = "Aspect of the Hawk", icon = "Interface\\Icons\\Spell_Nature_RavenForm" },
        { id = 13163, name = "Aspect of the Monkey", icon = "Interface\\Icons\\Ability_Hunter_AspectOfTheMonkey" },
        { id = 5118, name = "Aspect of the Cheetah", icon = "Interface\\Icons\\Ability_Mount_JungleTiger" },
        { id = 13159, name = "Aspect of the Pack", icon = "Interface\\Icons\\Ability_Mount_WhiteTiger" },
        { id = 20043, name = "Aspect of the Wild", icon = "Interface\\Icons\\Spell_Nature_ProtectionformNature" },
        { id = 13161, name = "Aspect of the Beast", icon = "Interface\\Icons\\Ability_Mount_PinkTiger" },
      },
    },
    {
      id = "hunterTrueshot",
      spells = {
        { id = 19506, name = "Trueshot Aura", icon = "Interface\\Icons\\Ability_TrueShot" },
      },
    },
  },
  SHAMAN = {
    {
      id = "shamanShield",
      spells = {
        { id = 324, name = "Lightning Shield", icon = "Interface\\Icons\\Spell_Nature_LightningShield" },
      },
    },
  },
  PALADIN = {
    {
      id = "paladinBlessing",
      missingLabel = "Blessing",
      pluralLabel = "Blessings",
      scaleWithClass = "PALADIN",
      maxKinds = 6,
      spells = {
        { id = 25898, kind = "kings", name = "Greater Blessing of Kings", icon = "Interface\\Icons\\Spell_Magic_GreaterBlessingofKings" },
        { id = 20217, kind = "kings", name = "Blessing of Kings", icon = "Interface\\Icons\\Spell_Magic_MageArmor" },
        { id = 25782, kind = "might", name = "Greater Blessing of Might", icon = "Interface\\Icons\\Spell_Holy_GreaterBlessingofKings" },
        { id = 19740, kind = "might", name = "Blessing of Might", icon = "Interface\\Icons\\Spell_Holy_FistOfJustice" },
        { id = 25894, kind = "wisdom", name = "Greater Blessing of Wisdom", icon = "Interface\\Icons\\Spell_Holy_GreaterBlessingofWisdom" },
        { id = 19742, kind = "wisdom", name = "Blessing of Wisdom", icon = "Interface\\Icons\\Spell_Holy_SealOfWisdom" },
        { id = 25899, kind = "sanctuary", name = "Greater Blessing of Sanctuary", icon = "Interface\\Icons\\Spell_Holy_GreaterBlessingofSanctuary" },
        { id = 20911, kind = "sanctuary", name = "Blessing of Sanctuary", icon = "Interface\\Icons\\Spell_Nature_LightningShield" },
        { id = 25895, kind = "salvation", name = "Greater Blessing of Salvation", icon = "Interface\\Icons\\Spell_Holy_GreaterBlessingofSalvation" },
        { id = 1038, kind = "salvation", name = "Blessing of Salvation", icon = "Interface\\Icons\\Spell_Holy_SealOfSalvation" },
        { id = 25890, kind = "light", name = "Greater Blessing of Light", icon = "Interface\\Icons\\Spell_Holy_GreaterBlessingofLight" },
        { id = 19977, kind = "light", name = "Blessing of Light", icon = "Interface\\Icons\\Spell_Holy_PrayerOfHealing02" },
      },
    },
  },
}

-- Party/raid class buffs checked across group members (ordered best-first).
local GROUP_BUFF_SPECS = {
  MAGE = {
    {
      id = "mageIntellect",
      manaOnly = true,
      spells = {
        { id = 23028, name = "Arcane Brilliance", icon = "Interface\\Icons\\Spell_Holy_ArcaneIntellect" },
        { id = 1459, name = "Arcane Intellect", icon = "Interface\\Icons\\Spell_Holy_MagicalSentry" },
      },
    },
  },
  PRIEST = {
    {
      id = "priestFortitude",
      spells = {
        { id = 21562, name = "Prayer of Fortitude", icon = "Interface\\Icons\\Spell_Holy_PrayerOfFortitude" },
        { id = 1243, name = "Power Word: Fortitude", icon = "Interface\\Icons\\Spell_Holy_WordFortitude" },
      },
    },
    {
      id = "priestSpirit",
      manaOnly = true,
      spells = {
        { id = 27681, name = "Prayer of Spirit", icon = "Interface\\Icons\\Spell_Holy_PrayerofSpirit" },
        { id = 14752, name = "Divine Spirit", icon = "Interface\\Icons\\Spell_Holy_DivineSpirit" },
      },
    },
    {
      id = "priestShadowProt",
      spells = {
        { id = 27683, name = "Prayer of Shadow Protection", icon = "Interface\\Icons\\Spell_Holy_PrayerofShadowProtection" },
        { id = 976, name = "Shadow Protection", icon = "Interface\\Icons\\Spell_Shadow_AntiShadow" },
      },
    },
  },
  DRUID = {
    {
      id = "druidMark",
      spells = {
        { id = 21849, name = "Gift of the Wild", icon = "Interface\\Icons\\Spell_Nature_Regeneration" },
        { id = 1126, name = "Mark of the Wild", icon = "Interface\\Icons\\Spell_Nature_Regeneration" },
      },
    },
  },
}

local function idSet(list)
  local set = {}
  for i = 1, #list do
    set[list[i]] = true
  end
  return set
end

local HEALTH_SET = idSet(HEALTHSTONES)
local SOUL_SET = idSet(SOULSTONE_ITEMS)
local SPELL_SET = idSet(SPELLSTONES)
local FIRE_SET = idSet(FIRESTONES)
local WATER_SET = idSet(CONJURED_WATER)
local DAWN_SET = idSet(DAWN_ITEMS)

ns.RemindPanel = addonName or "ShadowUI"

local function secret(value)
  return type(issecretvalue) == "function" and issecretvalue(value)
end

local function plainNumber(value)
  if secret(value) or type(value) ~= "number" then
    return nil
  end
  return value
end

local function plainString(value)
  if secret(value) or type(value) ~= "string" then
    return nil
  end
  return value
end

local function plainBoolean(value)
  if secret(value) then
    return nil
  end
  if value == true then
    return true
  end
  if value == false then
    return false
  end
  return nil
end

local function hiddenTable(value)
  return type(value) == "table" and type(issecrettable) == "function" and issecrettable(value)
end

local function aurasRestricted()
  if InCombatLockdown and InCombatLockdown() then
    return true
  end
  if not C_Secrets or not C_Secrets.ShouldAurasBeSecret then
    return false
  end
  local restricted = plainBoolean(C_Secrets.ShouldAurasBeSecret())
  if restricted == nil then
    return true
  end
  return restricted
end

local function spellAuraBlocked(spellID)
  if aurasRestricted() then
    return true
  end
  if not C_Secrets or not C_Secrets.ShouldSpellAuraBeSecret then
    return false
  end
  local blocked = plainBoolean(C_Secrets.ShouldSpellAuraBeSecret(spellID))
  if blocked == nil then
    return true
  end
  return blocked
end

local function readSpellAura(spellID)
  if spellAuraBlocked(spellID) then
    return nil, true
  end
  if not C_UnitAuras or not C_UnitAuras.GetPlayerAuraBySpellID then
    return nil, true
  end
  local aura = C_UnitAuras.GetPlayerAuraBySpellID(spellID)
  if hiddenTable(aura) or secret(aura) then
    return nil, true
  end
  if aura == nil then
    return nil, false
  end
  return aura, false
end

local function auraNumber(aura, key)
  if hiddenTable(aura) or type(aura) ~= "table" then
    return nil
  end
  return plainNumber(aura[key])
end

local function auraRemaining(aura)
  local duration = auraNumber(aura, "duration")
  if duration == 0 then
    return nil
  end
  local expires = auraNumber(aura, "expirationTime")
  local now = GetTime and plainNumber(GetTime()) or nil
  if not expires or not now then
    return nil
  end
  return expires - now
end

local function auraStacks(aura)
  local stacks = auraNumber(aura, "applications")
  if stacks and stacks >= 1 then
    return stacks
  end
  local charges = auraNumber(aura, "charges")
  if charges and charges >= 1 then
    return charges
  end
  if stacks == 0 or charges == 0 then
    return 1
  end
end

local function buffFact(spellID)
  local aura, blocked = readSpellAura(spellID)
  if blocked then
    return nil, true
  end
  if not aura then
    return false, false
  end
  return {
    remaining = auraRemaining(aura),
    stacks = auraStacks(aura),
  }, false
end

local function readNamedBuff(name)
  if aurasRestricted() then
    return nil, true
  end
  if not C_UnitAuras or not C_UnitAuras.GetAuraDataBySpellName then
    return nil, true
  end
  local aura = C_UnitAuras.GetAuraDataBySpellName("player", name, "HELPFUL")
  if hiddenTable(aura) or secret(aura) then
    return nil, true
  end
  if aura == nil then
    return nil, false
  end
  return aura, false
end

local function foodFact()
  if aurasRestricted() then
    return nil, true
  end
  local hasNamedLookup = C_UnitAuras and C_UnitAuras.GetAuraDataBySpellName ~= nil
  if hasNamedLookup then
    local aura, blocked = readNamedBuff(WELL_FED_NAME)
    if blocked then
      return nil, true
    end
    if aura then
      return {
        remaining = auraRemaining(aura),
        stacks = auraStacks(aura),
      }, false
    end
  end
  local xpAura, xpBlocked = buffFact(FOOD_AURA)
  if xpAura then
    return xpAura, false
  end
  if hasNamedLookup then
    return false, false
  end
  return xpAura, xpBlocked
end

local function righteousFuryFact()
  if aurasRestricted() then
    return nil, true
  end
  local rf, blocked = buffFact(RIGHTEOUS_FURY_AURA)
  if rf then
    return rf, false
  end
  if blocked then
    return nil, true
  end
  if C_UnitAuras and C_UnitAuras.GetAuraDataBySpellName then
    local aura, nameBlocked = readNamedBuff(RIGHTEOUS_FURY_NAME)
    if nameBlocked then
      return nil, true
    end
    if aura then
      return {
        remaining = auraRemaining(aura),
        stacks = auraStacks(aura),
      }, false
    end
  end
  return false, false
end

local function spellKnown(spellID)
  local book = C_SpellBook
  if book and book.IsSpellKnown then
    local bank = Enum and Enum.SpellBookSpellBank and Enum.SpellBookSpellBank.Player
    local ok, known
    if bank ~= nil then
      ok, known = pcall(book.IsSpellKnown, spellID, bank)
    else
      ok, known = pcall(book.IsSpellKnown, spellID)
    end
    if ok then
      local value = plainBoolean(known)
      if value == true then
        return true
      end
      if value == false then
        if book.IsSpellInSpellBook then
          local okBook, inBook
          if bank ~= nil then
            okBook, inBook = pcall(book.IsSpellInSpellBook, spellID, bank)
          else
            okBook, inBook = pcall(book.IsSpellInSpellBook, spellID)
          end
          if okBook then
            return plainBoolean(inBook)
          end
          return nil
        end
        return false
      end
    end
  end
  if IsPlayerSpell then
    local ok, known = pcall(IsPlayerSpell, spellID)
    if ok then
      local value = plainBoolean(known)
      if value ~= nil then
        return value
      end
    end
  end
  if IsSpellKnown then
    local ok, known = pcall(IsSpellKnown, spellID)
    if ok then
      local value = plainBoolean(known)
      if value ~= nil then
        return value
      end
    end
  end
  return nil
end

local function countGroupClass(targetClass)
  local count = 0
  if UnitClass then
    local _, own = UnitClass("player")
    if plainString(own) == targetClass then
      count = 1
    end
  end
  if not IsInGroup or not IsInGroup() then
    return count
  end
  local total = GetNumGroupMembers and plainNumber(GetNumGroupMembers()) or 0
  if total <= 1 then
    return count
  end
  if IsInRaid and IsInRaid() then
    local seen = 0
    for i = 1, total do
      local _, classFile = UnitClass("raid" .. i)
      if plainString(classFile) == targetClass then
        seen = seen + 1
      end
    end
    return seen > 0 and seen or count
  end
  for i = 1, total - 1 do
    local _, classFile = UnitClass("party" .. i)
    if plainString(classFile) == targetClass then
      count = count + 1
    end
  end
  return count
end

local function readGroupRole()
  if not UnitGroupRolesAssigned then
    return nil
  end
  local ok, role = pcall(UnitGroupRolesAssigned, "player")
  if not ok then
    return nil
  end
  role = plainString(role)
  if role == "TANK" or role == "HEALER" or role == "DAMAGER" then
    return role
  end
  return nil
end

local function pickDominantTree(points)
  local winner = 0
  local best = 0
  for i = 1, 3 do
    local pts = points[i] or 0
    if pts > best then
      winner = i
      best = pts
    elseif pts == best and pts > 0 then
      winner = 0
    end
  end
  return winner
end

local function readTraitGroupTree(configID, treeID)
  local traits = C_Traits
  if not traits or not traits.GetGroupDisplayInfoByTreeID or not traits.GetGroupCurrencyInfo then
    return nil, false
  end
  local okDisplay, display = pcall(traits.GetGroupDisplayInfoByTreeID, treeID)
  if not okDisplay or hiddenTable(display) or type(display) ~= "table" or #display ~= 3 then
    return nil, false
  end
  local groups = {}
  local byID = {}
  local ids = {}
  for i = 1, 3 do
    local info = display[i]
    if hiddenTable(info) or type(info) ~= "table" then
      return nil, false
    end
    local id = plainNumber(info.groupID)
    local order = plainNumber(info.orderIndex)
    if not id or not order or byID[id] then
      return nil, false
    end
    local group = { id = id, order = order, points = 0 }
    groups[i] = group
    ids[i] = id
    byID[id] = group
  end
  table.sort(groups, function(a, b) return a.order < b.order end)
  if groups[1].order == groups[2].order or groups[2].order == groups[3].order then
    return nil, false
  end
  local okCurr, currencies = pcall(traits.GetGroupCurrencyInfo, configID, ids)
  if not okCurr or hiddenTable(currencies) or type(currencies) ~= "table" then
    return nil, false
  end
  for i = 1, #currencies do
    local info = currencies[i]
    if hiddenTable(info) or type(info) ~= "table" then
      return nil, false
    end
    local id = plainNumber(info.traitNodeGroupID)
    local list = info.currencyInfos
    if hiddenTable(list) or type(list) ~= "table" then
      return nil, false
    end
    local currency = list[1]
    if hiddenTable(currency) or type(currency) ~= "table" then
      return nil, false
    end
    local spent = plainNumber(currency.spent)
    if not id or not byID[id] or not spent or spent < 0 then
      return nil, false
    end
    byID[id].points = spent
  end
  return pickDominantTree({ groups[1].points, groups[2].points, groups[3].points }), true
end

local function readTraitPosXTree(configID, treeID)
  local traits = C_Traits
  if not traits or not traits.GetTreeNodes or not traits.GetNodeInfo then
    return nil, false
  end
  local okNodes, nodeIDs = pcall(traits.GetTreeNodes, treeID)
  if not okNodes or hiddenTable(nodeIDs) or type(nodeIDs) ~= "table" or #nodeIDs == 0 then
    return nil, false
  end
  local nodes = {}
  local left = math.huge
  local right = -math.huge
  for i = 1, #nodeIDs do
    local nodeID = plainNumber(nodeIDs[i])
    if not nodeID then
      return nil, false
    end
    local okInfo, info = pcall(traits.GetNodeInfo, configID, nodeID)
    if not okInfo or hiddenTable(info) or type(info) ~= "table" then
      return nil, false
    end
    local posX = plainNumber(info.posX)
    if posX ~= nil then
      local rank = plainNumber(info.currentRank)
      if rank == nil then
        rank = plainNumber(info.activeRank)
      end
      if rank == nil then
        rank = 0
      end
      nodes[#nodes + 1] = { posX = posX, rank = rank }
      if posX < left then
        left = posX
      end
      if posX > right then
        right = posX
      end
    end
  end
  if #nodes == 0 then
    return nil, false
  end
  local width = (right - left) / 3
  local points = { 0, 0, 0 }
  for i = 1, #nodes do
    local node = nodes[i]
    local bucket = 0
    if width > 0 then
      bucket = math.floor((node.posX - left) / width)
      if bucket > 2 then
        bucket = 2
      elseif bucket < 0 then
        bucket = 0
      end
    end
    points[bucket + 1] = points[bucket + 1] + node.rank
  end
  return pickDominantTree(points), true
end

local function readMainTalentTree()
  if not C_ClassTalents or not C_ClassTalents.GetActiveConfigID or not C_Traits or not C_Traits.GetConfigInfo then
    return nil, true
  end
  local okCfgID, configID = pcall(C_ClassTalents.GetActiveConfigID)
  if not okCfgID then
    return nil, true
  end
  configID = plainNumber(configID)
  if not configID then
    return nil, true
  end
  if C_Traits.ConfigHasStagedChanges then
    local okStaged, staged = pcall(C_Traits.ConfigHasStagedChanges, configID)
    if okStaged and plainBoolean(staged) == true then
      return nil, true
    end
  end
  local okCfg, config = pcall(C_Traits.GetConfigInfo, configID)
  if not okCfg or hiddenTable(config) or type(config) ~= "table" then
    return nil, true
  end
  local treeIDs = config.treeIDs
  if hiddenTable(treeIDs) or type(treeIDs) ~= "table" then
    return nil, true
  end
  local treeID = plainNumber(treeIDs[1])
  if not treeID then
    return nil, true
  end
  local tree, ok = readTraitGroupTree(configID, treeID)
  if ok then
    return tree, false
  end
  tree, ok = readTraitPosXTree(configID, treeID)
  if ok then
    return tree, false
  end
  return nil, true
end

local function countIds(ids)
  if not C_Item or not C_Item.GetItemCount then
    return nil
  end
  local total = 0
  local unknown = false
  for i = 1, #ids do
    local count = plainNumber(C_Item.GetItemCount(ids[i]))
    if not count then
      unknown = true
    else
      total = total + count
    end
  end
  if unknown and total == 0 then
    return nil
  end
  return total
end

local function requestItem(itemID)
  if itemID and C_Item and C_Item.RequestLoadItemDataByID then
    C_Item.RequestLoadItemDataByID(itemID)
  end
end

local function itemName(itemID)
  if not itemID or not C_Item or not C_Item.GetItemInfo then
    return nil
  end
  local name = C_Item.GetItemInfo(itemID)
  name = plainString(name)
  if not name then
    requestItem(itemID)
  end
  return name
end

local function invSlot(token, fallback)
  if GetInventorySlotInfo then
    local slot = plainNumber(GetInventorySlotInfo(token))
    if slot then
      return slot
    end
  end
  return fallback
end

local function slotCount(slot)
  if not slot or not GetInventoryItemCount then
    return nil
  end
  local texture
  if GetInventoryItemTexture then
    texture = GetInventoryItemTexture("player", slot)
    if secret(texture) then
      return nil
    end
  end
  local count = plainNumber(GetInventoryItemCount("player", slot))
  if not count then
    return nil
  end
  if not texture then
    return 0
  end
  return count
end

local function bagList()
  local bags = { 0, 1, 2, 3, 4 }
  if C_Container and C_Container.GetContainerNumSlots then
    local reagent = plainNumber(C_Container.GetContainerNumSlots(5))
    if reagent and reagent > 0 then
      bags[#bags + 1] = 5
    end
  end
  return bags
end

local function scanBags()
  local extra = { health = 0, soul = 0, spell = 0, fire = 0, bag = 0 }
  local water = 0
  local seen = {}
  local pending = false
  if not C_Container or not C_Container.GetContainerNumSlots or not C_Container.GetContainerItemInfo then
    return extra, water, seen, true
  end
  local bags = bagList()
  for b = 1, #bags do
    local bag = bags[b]
    local slots = plainNumber(C_Container.GetContainerNumSlots(bag)) or 0
    for slot = 1, slots do
      local info = C_Container.GetContainerItemInfo(bag, slot)
      if hiddenTable(info) then
        pending = true
      elseif type(info) == "table" then
        if secret(info.itemID) or secret(info.itemName) or secret(info.stackCount) then
          pending = true
        end
        local itemID = plainNumber(info.itemID)
        local name = plainString(info.itemName)
        local stack = plainNumber(info.stackCount)
        if not stack then
          if secret(info.stackCount) then
            stack = 0
          else
            stack = 1
          end
        end
        if itemID then
          seen[itemID] = true
        end
        if not name and itemID then
          name = itemName(itemID)
        end
        if not name and itemID and not HEALTH_SET[itemID] and not SOUL_SET[itemID]
          and not SPELL_SET[itemID] and not FIRE_SET[itemID] and itemID ~= SLEEPING_BAG
          and not WATER_SET[itemID] then
          pending = true
        end
        if name and Addon.RemindItemKind then
          local kind = Addon:RemindItemKind(name)
          local knownStone = itemID and (HEALTH_SET[itemID] or SOUL_SET[itemID]
            or SPELL_SET[itemID] or FIRE_SET[itemID])
          if kind and itemID ~= SLEEPING_BAG and not knownStone then
            extra[kind] = (extra[kind] or 0) + stack
          end
        end
        local spellName
        if itemID and C_Item and C_Item.GetItemSpell then
          spellName = plainString(C_Item.GetItemSpell(itemID))
        end
        if Addon.RemindIsDrink and Addon:RemindIsDrink(spellName, name) then
          water = water + stack
        end
      end
    end
  end
  return extra, water, seen, pending
end

local function addUnseen(total, ids, seen)
  local count = countIds(ids)
  if not count then
    return total, true
  end
  for i = 1, #ids do
    if not seen[ids[i]] then
      local one = plainNumber(C_Item.GetItemCount(ids[i]))
      if one and one > 0 then
        total = total + one
      end
    end
  end
  return total, false
end

local function stoneEquipped(slot)
  if not slot or not GetInventoryItemID then
    return nil
  end
  local itemID = GetInventoryItemID("player", slot)
  if secret(itemID) then
    return nil
  end
  if not itemID then
    return false
  end
  if SPELL_SET[itemID] or FIRE_SET[itemID] then
    return true
  end
  local name = itemName(itemID)
  if not name then
    return nil
  end
  local kind = Addon.RemindItemKind and Addon:RemindItemKind(name)
  return kind == "spell" or kind == "fire"
end

local function dawnEquipped()
  if not GetInventoryItemID then
    return nil
  end
  local slots = {
    invSlot("TRINKET0SLOT", 13),
    invSlot("TRINKET1SLOT", 14),
  }
  local unknown = false
  for i = 1, #slots do
    local itemID = GetInventoryItemID("player", slots[i])
    if secret(itemID) then
      unknown = true
    elseif type(itemID) == "number" and DAWN_SET[itemID] then
      return true
    end
  end
  if unknown then
    return nil
  end
  return false
end

local function readInstance()
  if not GetInstanceInfo then
    return nil, nil
  end
  local name, _, _, _, _, _, _, instanceID = GetInstanceInfo()
  return plainString(name), plainNumber(instanceID)
end

local function rangedFacts(slot, ammoSlot)
  local facts = {}
  if not slot or not GetInventoryItemID then
    return facts
  end
  local itemID = GetInventoryItemID("player", slot)
  if secret(itemID) then
    return facts
  end
  if not itemID or not C_Item or not C_Item.GetItemInfo then
    return facts
  end
  local name, _, _, _, _, _, subType, _, _, _, _, classID, subclassID = C_Item.GetItemInfo(itemID)
  if secret(name) or secret(subType) or secret(classID) or secret(subclassID) then
    return facts
  end
  if not name then
    requestItem(itemID)
    return facts
  end
  local kind
  if Addon.RemindWeaponKind then
    kind = Addon:RemindWeaponKind(classID, subclassID, subType)
  end
  facts.ammoKind = kind
  if kind == "thrown" then
    facts.ammo = slotCount(slot)
  elseif kind == "shot" then
    facts.ammo = slotCount(ammoSlot)
  end
  return facts
end

local collectGroupRoster, readGroupBuffs, readPaladinBlessings

function Addon:ReadRemindFacts()
  local facts = {}
  if UnitClass then
    local _, classFile = UnitClass("player")
    facts.class = plainString(classFile)
  end
  facts.usesMana = facts.class and MANA[facts.class] or false
  facts.level = UnitLevel and plainNumber(UnitLevel("player")) or nil
  facts.maxLevel = 60
  if GetMaxPlayerLevel then
    local maxLevel = plainNumber(GetMaxPlayerLevel())
    if maxLevel and maxLevel >= 60 then
      facts.maxLevel = maxLevel
    end
  end

  local food, foodBlocked = foodFact()
  facts.food = food
  facts.foodRestricted = foodBlocked
  local rest, restBlocked = buffFact(REST_AURA)
  facts.rest = rest
  facts.restRestricted = restBlocked
  local awareness, awarenessBlocked = buffFact(AWARENESS_AURA)
  facts.awareness = awareness
  facts.awarenessRestricted = awarenessBlocked

  local soulBuff = false
  local soulBlocked = false
  for i = 1, #SOULSTONE_BUFFS do
    local aura, blocked = readSpellAura(SOULSTONE_BUFFS[i])
    if aura then
      soulBuff = true
      soulBlocked = false
      break
    end
    if blocked then
      soulBlocked = true
    end
  end
  if soulBuff then
    facts.soulstoneBuff = true
  elseif soulBlocked then
    facts.soulstoneBuff = nil
    facts.soulstoneRestricted = true
  else
    facts.soulstoneBuff = false
  end

  if facts.class == "PALADIN" then
    facts.righteousFuryKnown = spellKnown(RIGHTEOUS_FURY_AURA)
    facts.groupRole = readGroupRole()
    local tree, treeRestricted = readMainTalentTree()
    facts.talentTree = tree
    facts.talentTreeRestricted = treeRestricted
    local rf, rfBlocked = righteousFuryFact()
    facts.righteousFury = rf
    facts.righteousFuryRestricted = rfBlocked
  end

  local groups = facts.class and CLASS_BUFF_GROUPS[facts.class]
  if groups then
    local classBuffs = {}
    for g = 1, #groups do
      local group = groups[g]
      local best
      for s = 1, #group.spells do
        if spellKnown(group.spells[s].id) == true then
          best = group.spells[s]
          break
        end
      end
      if best then
        local state = false
        local restricted = false
        if aurasRestricted() then
          state = nil
          restricted = true
        elseif group.scaleWithClass then
          local expected = countGroupClass(group.scaleWithClass)
          if expected < 1 then
            expected = 1
          end
          if group.maxKinds and expected > group.maxKinds then
            expected = group.maxKinds
          end
          local seenKinds = {}
          local activeCount = 0
          local soonestName, soonestRem
          for s = 1, #group.spells do
            local sp = group.spells[s]
            local kind = sp.kind or sp.name
            if not seenKinds[kind] then
              local aura, blocked = readNamedBuff(sp.aura or sp.name)
              if blocked then
                state = nil
                restricted = true
                break
              end
              if aura then
                seenKinds[kind] = true
                activeCount = activeCount + 1
                local rem = group.timed ~= false and auraRemaining(aura) or nil
                if rem and (not soonestRem or rem < soonestRem) then
                  soonestRem = rem
                  soonestName = sp.name
                elseif not soonestName then
                  soonestName = sp.name
                end
              end
            end
          end
          if not restricted then
            if activeCount == 0 and expected == 1 then
              state = false
            else
              state = {
                count = activeCount,
                expected = expected,
                name = soonestName,
                remaining = soonestRem,
              }
            end
          end
        else
          for s = 1, #group.spells do
            local sp = group.spells[s]
            local aura, blocked = readNamedBuff(sp.aura or sp.name)
            if blocked then
              state = nil
              restricted = true
              break
            end
            if aura then
              state = {
                name = sp.name,
                remaining = group.timed ~= false and auraRemaining(aura) or nil,
              }
              break
            end
          end
        end
        classBuffs[#classBuffs + 1] = {
          id = group.id,
          missingName = group.missingLabel or best.name,
          pluralName = group.pluralLabel,
          icon = best.icon,
          state = state,
          restricted = restricted,
        }
      end
    end
    facts.classBuffs = classBuffs
  end

  if type(self._remindLowRanks) == "table" then
    local lowRanks = {}
    for _, entry in pairs(self._remindLowRanks) do
      lowRanks[#lowRanks + 1] = entry
    end
    table.sort(lowRanks, function(a, b) return a.name < b.name end)
    facts.lowRanks = lowRanks
  end

  local members, inRaid = collectGroupRoster()
  facts.groupBuffs, facts.groupBuffsRestricted = readGroupBuffs(facts.class, members, inRaid)
  facts.paladinBlessings, facts.paladinBlessingsRestricted = readPaladinBlessings(facts.class, members)

  local extra, water, seen, pending = scanBags()
  local function total(ids, kind)
    local count = countIds(ids)
    if count == nil then
      return nil
    end
    return count + (extra[kind] or 0)
  end
  local function knownOrPending(count)
    if pending and count == 0 then
      return nil
    end
    return count
  end
  facts.healthstone = knownOrPending(total(HEALTHSTONES, "health"))
  facts.soulstoneItem = knownOrPending(total(SOULSTONE_ITEMS, "soul"))
  facts.spellstone = knownOrPending(total(SPELLSTONES, "spell"))
  facts.firestone = knownOrPending(total(FIRESTONES, "fire"))
  facts.soulShards = knownOrPending(countIds({ SOUL_SHARD }))
  if facts.class == "MAGE" then
    for i = 1, #MANA_GEMS do
      local gem = MANA_GEMS[i]
      if spellKnown(gem.spellID) == true then
        facts.manaGem = {
          name = gem.name,
          icon = gem.icon,
          count = knownOrPending(countIds({ gem.itemID })),
        }
        break
      end
    end
  end
  local bags = countIds({ SLEEPING_BAG })
  if bags == nil then
    facts.hasSleepingBag = nil
  else
    facts.hasSleepingBag = bags + (extra.bag or 0) > 0
  end
  local attractor = countIds({ ATTRACTOR })
  if attractor == nil or (pending and attractor == 0) then
    facts.hasAttractor = nil
  else
    facts.hasAttractor = attractor > 0
  end
  facts.dawnCount = countIds(DAWN_ITEMS)
  if pending and facts.dawnCount == 0 then
    facts.dawnCount = nil
  end
  facts.dawnEquipped = dawnEquipped()
  facts.zone, facts.instanceID = readInstance()

  local waterUnknown
  water, waterUnknown = addUnseen(water, CONJURED_WATER, seen)
  if pending or waterUnknown then
    facts.waterPending = true
  end
  facts.water = water

  local offhand = invSlot("SecondaryHandSlot", 17)
  facts.stoneEquipped = stoneEquipped(offhand)
  local ranged = rangedFacts(invSlot("RangedSlot", 18), invSlot("AmmoSlot", 0))
  facts.ammoKind = ranged.ammoKind
  facts.ammo = ranged.ammo
  return facts
end

local function shortName(name)
  if type(name) ~= "string" then
    return nil
  end
  return name:match("^([^%-]+)") or name
end

local function readUnitNamedBuff(unit, name)
  if aurasRestricted() then
    return nil, true
  end
  if not C_UnitAuras or not C_UnitAuras.GetAuraDataBySpellName then
    return nil, true
  end
  local ok, aura = pcall(C_UnitAuras.GetAuraDataBySpellName, unit, name, "HELPFUL")
  if not ok then
    return nil, true
  end
  if hiddenTable(aura) or secret(aura) then
    return nil, true
  end
  if aura == nil then
    return nil, false
  end
  return aura, false
end

collectGroupRoster = function()
  local inRaid = IsInRaid and plainBoolean(IsInRaid()) == true
  local inGroup = inRaid or (IsInGroup and plainBoolean(IsInGroup()) == true)
  if not inGroup then
    return nil, false
  end
  local members = {}
  if inRaid then
    local count = GetNumGroupMembers and plainNumber(GetNumGroupMembers()) or 0
    for i = 1, count do
      if GetRaidRosterInfo then
        local ok, rName, _, subgroup, _, _, fileName, _, online, isDead = pcall(GetRaidRosterInfo, i)
        if ok then
          local name = shortName(plainString(rName))
          local classTag = plainString(fileName)
          local sub = plainNumber(subgroup) or 1
          local isOnline = plainBoolean(online)
          local dead = plainBoolean(isDead)
          if name and isOnline ~= false and dead ~= true then
            members[#members + 1] = {
              unit = "raid" .. i,
              name = name,
              class = classTag,
              subgroup = sub,
              isPlayer = UnitIsUnit and plainBoolean(UnitIsUnit("raid" .. i, "player")) == true,
            }
          end
        end
      end
    end
  else
    local units = { "player", "party1", "party2", "party3", "party4" }
    for i = 1, #units do
      local u = units[i]
      if UnitExists and plainBoolean(UnitExists(u)) == true then
        local connected = (u == "player") or not UnitIsConnected or plainBoolean(UnitIsConnected(u)) ~= false
        local dead = UnitIsDeadOrGhost and plainBoolean(UnitIsDeadOrGhost(u)) == true
        if connected and not dead then
          local okN, rawName = pcall(UnitName, u)
          local name = okN and shortName(plainString(rawName)) or nil
          local okC, _, classTag = pcall(UnitClass, u)
          classTag = okC and plainString(classTag) or nil
          if name then
            members[#members + 1] = {
              unit = u,
              name = name,
              class = classTag,
              subgroup = 1,
              isPlayer = (u == "player"),
            }
          end
        end
      end
    end
  end
  if #members == 0 then
    return nil, inRaid
  end
  return members, inRaid
end

readGroupBuffs = function(classTag, members, inRaid)
  local specs = GROUP_BUFF_SPECS[classTag]
  if not specs or not members then
    return nil, false
  end
  if aurasRestricted() then
    return nil, true
  end
  local out = {}
  for i = 1, #specs do
    local spec = specs[i]
    local best
    for s = 1, #spec.spells do
      if spellKnown(spec.spells[s].id) == true then
        best = spec.spells[s]
        break
      end
    end
    if best then
      local bySub = {}
      local subOrder = {}
      for m = 1, #members do
        local member = members[m]
        if not spec.manaOnly or (member.class and MANA[member.class]) then
          local sub = member.subgroup or 1
          if not bySub[sub] then
            bySub[sub] = { subgroup = sub, eligible = 0, missing = {} }
            subOrder[#subOrder + 1] = sub
          end
          local grp = bySub[sub]
          grp.eligible = grp.eligible + 1
          local hasBuff = false
          for s = 1, #spec.spells do
            local aura, blocked = readUnitNamedBuff(member.unit, spec.spells[s].name)
            if blocked then
              return nil, true
            end
            if aura then
              hasBuff = true
              break
            end
          end
          if not hasBuff then
            grp.missing[#grp.missing + 1] = member.name
          end
        end
      end
      table.sort(subOrder)
      local groups = {}
      for g = 1, #subOrder do
        groups[#groups + 1] = bySub[subOrder[g]]
      end
      out[#out + 1] = {
        id = spec.id,
        name = best.name,
        icon = best.icon,
        inRaid = inRaid,
        groups = groups,
      }
    end
  end
  return out, false
end

readPaladinBlessings = function(classTag, members)
  if classTag ~= "PALADIN" or not members then
    return nil, false
  end
  if aurasRestricted() then
    return nil, true
  end
  local paladinSpells = CLASS_BUFF_GROUPS.PALADIN and CLASS_BUFF_GROUPS.PALADIN[1]
    and CLASS_BUFF_GROUPS.PALADIN[1].spells
  if not paladinSpells then
    return nil, false
  end
  local paladins = {}
  for i = 1, #members do
    if members[i].class == "PALADIN" then
      paladins[#paladins + 1] = {
        unit = members[i].unit,
        name = members[i].name,
        isPlayer = members[i].isPlayer,
      }
    end
  end
  table.sort(paladins, function(a, b)
    if a.isPlayer ~= b.isPlayer then
      return a.isPlayer == true
    end
    return a.name < b.name
  end)
  local paladinByUnit = {}
  local paladinByName = {}
  local paladinList = {}
  for i = 1, #paladins do
    paladins[i].index = i
    paladinByUnit[paladins[i].unit] = i
    paladinByName[paladins[i].name] = i
    paladinList[#paladinList + 1] = {
      index = i,
      name = paladins[i].name,
    }
  end

  local outMembers = {}
  for m = 1, #members do
    local member = members[m]
    local foundKinds = {}
    local blessings = {}
    for s = 1, #paladinSpells do
      local sp = paladinSpells[s]
      if not foundKinds[sp.kind] then
        local aura, blocked = readUnitNamedBuff(member.unit, sp.name)
        if blocked then
          return nil, true
        end
        if aura then
          foundKinds[sp.kind] = true
          local sourceUnit = plainString(aura.sourceUnit)
          local casterIndex
          if sourceUnit then
            casterIndex = paladinByUnit[sourceUnit]
            if not casterIndex and UnitName then
              local okS, sName = pcall(UnitName, sourceUnit)
              local shortS = okS and shortName(plainString(sName)) or nil
              if shortS then
                casterIndex = paladinByName[shortS]
              end
            end
          end
          blessings[#blessings + 1] = {
            kind = sp.kind,
            name = sp.name,
            icon = sp.icon,
            casterIndex = casterIndex,
          }
        end
      end
    end
    outMembers[#outMembers + 1] = {
      name = member.name,
      class = member.class,
      subgroup = member.subgroup,
      blessings = blessings,
    }
  end
  return {
    paladins = paladinList,
    members = outMembers,
  }, false
end

local function holdFact(store, key, value, restricted)
  if restricted then
    return store[key]
  end
  store[key] = value
  return value
end

function Addon:RemindersEnabled()
  local store = self.GetSettings and self:GetSettings()
  if type(store) ~= "table" then
    return true
  end
  return store.useReminders ~= false
end

local function frameScale(frame)
  local scale = frame and frame.GetScale and frame:GetScale() or 1
  if type(scale) ~= "number" or scale <= 0 then
    return 1
  end
  return scale
end

local function clampScale(scale)
  scale = tonumber(scale) or 1
  if scale < SCALE_MIN then
    scale = SCALE_MIN
  elseif scale > SCALE_MAX then
    scale = SCALE_MAX
  end
  return math.floor(scale * 100 + 0.5) / 100
end

function Addon:RemindScale()
  local store = self.GetSettings and self:GetSettings()
  if type(store) ~= "table" or type(store.remindScale) ~= "number" then
    return 1
  end
  return clampScale(store.remindScale)
end

function Addon:RemindAnchor()
  local point, x, y = "TOP", 0, -80
  local store = self.GetSettings and self:GetSettings()
  if type(store) ~= "table" then
    return point, x, y
  end
  if type(store.remindPoint) == "string" then
    point = store.remindPoint
  end
  if type(store.remindX) == "number" then
    x = store.remindX
  end
  if type(store.remindY) == "number" then
    y = store.remindY
  end
  return point, x, y
end

function Addon:PersistRemindAnchor(frame, skipSnap)
  if not self.editMode or not frame or not self.RelativeScreenAnchor then
    return
  end
  local scale = frameScale(frame)
  local rawLeft = frame.GetLeft and frame:GetLeft()
  local rawBottom = frame.GetBottom and frame:GetBottom()
  if not rawLeft or not rawBottom then
    return
  end
  local width = (frame.GetWidth and frame:GetWidth() or 0) * scale
  local height = (frame.GetHeight and frame:GetHeight() or 0) * scale
  local x = rawLeft * scale
  local y = rawBottom * scale
  if not skipSnap and self.SnapVisualToGrid then
    x, y = self:SnapVisualToGrid(x, y, width, height)
  end
  local screenW = UIParent and UIParent.GetWidth and UIParent:GetWidth()
  local screenH = UIParent and UIParent.GetHeight and UIParent:GetHeight()
  local point, ox, oy = self:RelativeScreenAnchor(x, y, width, height, screenW, screenH)
  local store = self.GetSettings and self:GetSettings()
  if type(store) ~= "table" then
    return
  end
  store.remindPoint = point
  store.remindRelativePoint = point
  store.remindX = ox
  store.remindY = oy
  store.settingsMigrated = true
  frame:ClearAllPoints()
  frame:SetPoint(point, UIParent, point, ox / scale, oy / scale)
  if self.RefreshUnitDragOverlays then
    self:RefreshUnitDragOverlays()
  end
end

function Addon:PersistRemindScale(frame, scale)
  if not self.editMode or not frame then
    return
  end
  local clamped = clampScale(scale)
  local store = self.GetSettings and self:GetSettings()
  if type(store) == "table" then
    store.remindScale = clamped
    store.settingsMigrated = true
  end
  if frame.SetScale then
    frame:SetScale(clamped)
  end
  self:PersistRemindAnchor(frame, true)
end

local function placeFrame(frame)
  if frame._shadowUIDragging then
    return
  end
  local scale = Addon:RemindScale()
  if frame.SetScale then
    frame:SetScale(scale)
  end
  local point, x, y = Addon:RemindAnchor()
  frame:ClearAllPoints()
  frame:SetPoint(point, UIParent, point, x / scale, y / scale)
end

local function ensureRow(frame, index)
  frame.rows = frame.rows or {}
  local row = frame.rows[index]
  if row then
    return row
  end
  row = CreateFrame("Frame", nil, frame)
  row.icons = {}
  row.text = row:CreateFontString(nil, "OVERLAY", "GameFontHighlight")
  row.text:SetJustifyH("LEFT")
  row.text:SetJustifyV("MIDDLE")
  row.text:SetTextColor(0.93, 0.86, 0.62, 1)
  frame.rows[index] = row
  return row
end

local function ensureIcon(row, index)
  local icon = row.icons[index]
  if icon then
    return icon
  end
  icon = row:CreateTexture(nil, "ARTWORK")
  icon:SetSize(ICON, ICON)
  icon:SetTexCoord(0.08, 0.92, 0.08, 0.92)
  row.icons[index] = icon
  return icon
end

local function measured(value, fallback)
  if secret(value) or type(value) ~= "number" or value <= 0 then
    return fallback
  end
  return value
end

local function paintRows(frame, entries)
  local width = 0
  local y = -PAD
  for i = 1, #entries do
    local entry = entries[i]
    local row = ensureRow(frame, i)
    row:Show()
    row:ClearAllPoints()
    row:SetPoint("TOPLEFT", frame, "TOPLEFT", PAD, y)
    local texture = ensureIcon(row, 1)
    texture:ClearAllPoints()
    texture:SetSize(ICON, ICON)
    texture:SetPoint("LEFT", row, "LEFT", 0, 0)
    texture:SetTexture(entry.icon)
    texture:Show()
    for n = 2, #row.icons do
      row.icons[n]:Hide()
    end
    local x = ICON + GAP
    if Addon.ApplyChatFont then
      Addon:ApplyChatFont(row.text, TEXT_SIZE)
    end
    row.text:ClearAllPoints()
    row.text:SetPoint("LEFT", row, "LEFT", x, 0)
    row.text:SetText(entry.text or "")
    local textWidth = measured(row.text.GetStringWidth and row.text:GetStringWidth(), 148)
    local rowWidth = x + textWidth
    row:SetWidth(rowWidth)
    local rowHeight = ICON
    local textHeight = measured(row.text.GetStringHeight and row.text:GetStringHeight(), ICON)
    if textHeight > rowHeight then
      rowHeight = textHeight
    end
    row:SetHeight(rowHeight)
    if rowWidth > width then
      width = rowWidth
    end
    y = y - rowHeight - GAP
  end
  for i = #entries + 1, #(frame.rows or {}) do
    frame.rows[i]:Hide()
  end
  local boxWidth = width + PAD * 2 + EXTRA_WIDTH
  local boxHeight = -y + PAD - GAP
  if boxWidth < ICON + PAD * 2 then
    boxWidth = ICON + PAD * 2
  end
  if boxHeight < ICON + PAD * 2 then
    boxHeight = ICON + PAD * 2
  end
  frame:SetSize(boxWidth, boxHeight)
end

function Addon:BlessingsScale()
  local store = self.GetSettings and self:GetSettings()
  if type(store) ~= "table" or type(store.blessingsScale) ~= "number" then
    return 1
  end
  return clampScale(store.blessingsScale)
end

function Addon:BlessingsAnchor()
  local point, x, y = "TOP", 240, -80
  local store = self.GetSettings and self:GetSettings()
  if type(store) ~= "table" then
    return point, x, y
  end
  if type(store.blessingsPoint) == "string" then
    point = store.blessingsPoint
  end
  if type(store.blessingsX) == "number" then
    x = store.blessingsX
  end
  if type(store.blessingsY) == "number" then
    y = store.blessingsY
  end
  return point, x, y
end

function Addon:PersistBlessingsAnchor(frame, skipSnap)
  if not self.editMode or not frame or not self.RelativeScreenAnchor then
    return
  end
  local scale = frameScale(frame)
  local rawLeft = frame.GetLeft and frame:GetLeft()
  local rawBottom = frame.GetBottom and frame:GetBottom()
  if not rawLeft or not rawBottom then
    return
  end
  local width = (frame.GetWidth and frame:GetWidth() or 0) * scale
  local height = (frame.GetHeight and frame:GetHeight() or 0) * scale
  local x = rawLeft * scale
  local y = rawBottom * scale
  if not skipSnap and self.SnapVisualToGrid then
    x, y = self:SnapVisualToGrid(x, y, width, height)
  end
  local screenW = UIParent and UIParent.GetWidth and UIParent:GetWidth()
  local screenH = UIParent and UIParent.GetHeight and UIParent:GetHeight()
  local point, ox, oy = self:RelativeScreenAnchor(x, y, width, height, screenW, screenH)
  local store = self.GetSettings and self:GetSettings()
  if type(store) ~= "table" then
    return
  end
  store.blessingsPoint = point
  store.blessingsRelativePoint = point
  store.blessingsX = ox
  store.blessingsY = oy
  store.settingsMigrated = true
  frame:ClearAllPoints()
  frame:SetPoint(point, UIParent, point, ox / scale, oy / scale)
  if self.RefreshUnitDragOverlays then
    self:RefreshUnitDragOverlays()
  end
end

function Addon:PersistBlessingsScale(frame, scale)
  if not self.editMode or not frame then
    return
  end
  local clamped = clampScale(scale)
  local store = self.GetSettings and self:GetSettings()
  if type(store) == "table" then
    store.blessingsScale = clamped
    store.settingsMigrated = true
  end
  if frame.SetScale then
    frame:SetScale(clamped)
  end
  self:PersistBlessingsAnchor(frame, true)
end

local function placeBlessingsFrame(frame)
  if frame._shadowUIDragging then
    return
  end
  local scale = Addon:BlessingsScale()
  if frame.SetScale then
    frame:SetScale(scale)
  end
  local point, x, y = Addon:BlessingsAnchor()
  frame:ClearAllPoints()
  frame:SetPoint(point, UIParent, point, x / scale, y / scale)
end

local function ensureBlessingRow(frame, index)
  frame.rows = frame.rows or {}
  local row = frame.rows[index]
  if row then
    return row
  end
  row = CreateFrame("Frame", nil, frame)
  row.icons = {}
  row.badges = {}
  row.text = row:CreateFontString(nil, "OVERLAY", "GameFontHighlight")
  row.text:SetJustifyH("LEFT")
  row.text:SetJustifyV("MIDDLE")
  row.text:SetTextColor(0.93, 0.86, 0.62, 1)
  frame.rows[index] = row
  return row
end

local function ensureBadge(row, index)
  local badge = row.badges[index]
  if badge then
    return badge
  end
  badge = row:CreateFontString(nil, "OVERLAY", "GameFontHighlight")
  badge:SetJustifyH("LEFT")
  badge:SetJustifyV("MIDDLE")
  row.badges[index] = badge
  return badge
end

local function paintBlessings(frame, data)
  local width = 0
  local y = -PAD
  local rowIdx = 0

  -- Legend row showing each Paladin's numbered/colored badge.
  if type(data.paladins) == "table" and #data.paladins > 0 then
    rowIdx = rowIdx + 1
    local row = ensureBlessingRow(frame, rowIdx)
    row:Show()
    row:ClearAllPoints()
    row:SetPoint("TOPLEFT", frame, "TOPLEFT", PAD, y)
    for n = 1, #row.icons do row.icons[n]:Hide() end
    for n = 1, #row.badges do row.badges[n]:Hide() end
    local parts = {}
    for i = 1, #data.paladins do
      local p = data.paladins[i]
      parts[#parts + 1] = "|cff" .. p.hex .. "[" .. tostring(p.index) .. "]|r " .. p.name
    end
    if Addon.ApplyChatFont then
      Addon:ApplyChatFont(row.text, TEXT_SIZE)
    end
    row.text:ClearAllPoints()
    row.text:SetPoint("LEFT", row, "LEFT", 0, 0)
    row.text:SetText(table.concat(parts, "  "))
    local textWidth = measured(row.text.GetStringWidth and row.text:GetStringWidth(), 160)
    local textHeight = measured(row.text.GetStringHeight and row.text:GetStringHeight(), ICON)
    local rowHeight = textHeight > ICON and textHeight or ICON
    row:SetSize(textWidth, rowHeight)
    if textWidth > width then width = textWidth end
    y = y - rowHeight - GAP - 2
  end

  local rows = data.rows or {}
  for i = 1, #rows do
    local entry = rows[i]
    rowIdx = rowIdx + 1
    local row = ensureBlessingRow(frame, rowIdx)
    row:Show()
    row:ClearAllPoints()
    row:SetPoint("TOPLEFT", frame, "TOPLEFT", PAD, y)
    if Addon.ApplyChatFont then
      Addon:ApplyChatFont(row.text, TEXT_SIZE)
    end
    row.text:ClearAllPoints()
    row.text:SetPoint("LEFT", row, "LEFT", 0, 0)
    local blessings = entry.blessings or {}
    if #blessings == 0 then
      row.text:SetText(entry.name .. "  |cff999999None|r")
      for n = 1, #row.icons do row.icons[n]:Hide() end
      for n = 1, #row.badges do row.badges[n]:Hide() end
      local textWidth = measured(row.text.GetStringWidth and row.text:GetStringWidth(), 120)
      local textHeight = measured(row.text.GetStringHeight and row.text:GetStringHeight(), ICON)
      local rowHeight = textHeight > ICON and textHeight or ICON
      row:SetSize(textWidth, rowHeight)
      if textWidth > width then width = textWidth end
      y = y - rowHeight - GAP
    else
      row.text:SetText(entry.name)
      local x = measured(row.text.GetStringWidth and row.text:GetStringWidth(), 80) + GAP * 2
      for b = 1, #blessings do
        local bl = blessings[b]
        local icon = ensureIcon(row, b)
        icon:ClearAllPoints()
        icon:SetSize(ICON, ICON)
        icon:SetPoint("LEFT", row, "LEFT", x, 0)
        icon:SetTexture(bl.icon)
        icon:Show()
        x = x + ICON + 2
        local badge = ensureBadge(row, b)
        if Addon.ApplyChatFont then
          Addon:ApplyChatFont(badge, TEXT_SIZE)
        end
        badge:ClearAllPoints()
        badge:SetPoint("LEFT", row, "LEFT", x, 0)
        badge:SetText("|cff" .. bl.hex .. bl.badge .. "|r")
        badge:Show()
        local bWidth = measured(badge.GetStringWidth and badge:GetStringWidth(), 10)
        x = x + bWidth + GAP + 2
      end
      for n = #blessings + 1, #row.icons do row.icons[n]:Hide() end
      for n = #blessings + 1, #row.badges do row.badges[n]:Hide() end
      local textHeight = measured(row.text.GetStringHeight and row.text:GetStringHeight(), ICON)
      local rowHeight = textHeight > ICON and textHeight or ICON
      row:SetSize(x, rowHeight)
      if x > width then width = x end
      y = y - rowHeight - GAP
    end
  end

  for i = rowIdx + 1, #(frame.rows or {}) do
    frame.rows[i]:Hide()
  end
  local boxWidth = width + PAD * 2 + EXTRA_WIDTH
  local boxHeight = -y + PAD - GAP
  if boxWidth < ICON + PAD * 2 then
    boxWidth = ICON + PAD * 2
  end
  if boxHeight < ICON + PAD * 2 then
    boxHeight = ICON + PAD * 2
  end
  frame:SetSize(boxWidth, boxHeight)
end

function Addon:BlessingsFrame()
  if self.blessingsFrame then
    return self.blessingsFrame
  end
  if not CreateFrame then
    return nil
  end
  local frame = CreateFrame("Frame", "ShadowUIBlessings", UIParent, "BackdropTemplate")
  frame:SetFrameStrata("MEDIUM")
  frame:SetFrameLevel(40)
  frame:SetSize(120, ICON + PAD * 2)
  frame:EnableMouse(false)
  if frame.SetClampedToScreen then
    frame:SetClampedToScreen(true)
  end
  if frame.SetBackdrop then
    frame:SetBackdrop({
      bgFile = "Interface\\Buttons\\WHITE8X8",
    })
    frame:SetBackdropColor(0, 0, 0, 0.45)
  end
  frame:Hide()
  self.blessingsFrame = frame
  placeBlessingsFrame(frame)
  return frame
end

function Addon:RemindFrame()
  if self.remindFrame then
    return self.remindFrame
  end
  if not CreateFrame then
    return nil
  end
  local frame = CreateFrame("Frame", "ShadowUIRemind", UIParent, "BackdropTemplate")
  frame:SetFrameStrata("MEDIUM")
  frame:SetFrameLevel(40)
  frame:SetSize(120, ICON + PAD * 2)
  frame:EnableMouse(false)
  if frame.SetClampedToScreen then
    frame:SetClampedToScreen(true)
  end
  if frame.SetBackdrop then
    frame:SetBackdrop({
      bgFile = "Interface\\Buttons\\WHITE8X8",
    })
    frame:SetBackdropColor(0, 0, 0, 0.45)
  end
  frame:Hide()
  self.remindFrame = frame
  placeFrame(frame)
  return frame
end

local function cancelTimer(self)
  if self._remindTicker and self._remindTicker.Cancel then
    self._remindTicker:Cancel()
  end
  self._remindTicker = nil
end

local function nextBuffDelay(buff, threshold)
  if type(buff) ~= "table" or type(buff.remaining) ~= "number" or buff.remaining <= 0 then
    return nil
  end
  if buff.remaining <= threshold then
    if buff.remaining <= 60 then
      return 1
    end
    local toMinute = buff.remaining - 60
    if toMinute < 15 then
      return math.max(1, toMinute)
    end
    return 15
  end
  return (buff.remaining - threshold) + 0.5
end

local function scheduleNextTick(self, facts)
  cancelTimer(self)
  if not C_Timer or not C_Timer.NewTimer then
    return
  end
  local limits = self.RemindLimits and self:RemindLimits() or {}
  local checks = {
    { facts.food, limits.foodLow or 180 },
    { facts.rest, limits.restLow or 600 },
    { facts.righteousFury, limits.rfLow or 180 },
    { facts.awareness, limits.awarenessLow or 180 },
  }
  if type(facts.classBuffs) == "table" then
    local classLow = limits.classBuffLow or 180
    for i = 1, #facts.classBuffs do
      checks[#checks + 1] = { facts.classBuffs[i].state, classLow }
    end
  end
  local soonest
  for i = 1, #checks do
    local delay = nextBuffDelay(checks[i][1], checks[i][2])
    if delay and (not soonest or delay < soonest) then
      soonest = delay
    end
  end
  if not soonest then
    return
  end
  self._remindTicker = C_Timer.NewTimer(soonest, function()
    self._remindTicker = nil
    if self.RefreshReminders then
      self:RefreshReminders()
    end
  end)
end

function Addon:RefreshReminders()
  local frame = self:RemindFrame()
  local blessingsFrame = self.BlessingsFrame and self:BlessingsFrame() or nil
  if not frame then
    return
  end
  if not self:RemindersEnabled() then
    cancelTimer(self)
    frame:Hide()
    if blessingsFrame then
      blessingsFrame:Hide()
    end
    return
  end
  local facts = self.ReadRemindFacts and self:ReadRemindFacts() or {}
  local held = self._remindHold or {}
  facts.food = holdFact(held, "food", facts.food, facts.foodRestricted)
  facts.rest = holdFact(held, "rest", facts.rest, facts.restRestricted)
  facts.soulstoneBuff = holdFact(held, "soulstoneBuff", facts.soulstoneBuff, facts.soulstoneRestricted)
  facts.awareness = holdFact(held, "awareness", facts.awareness, facts.awarenessRestricted)
  facts.righteousFury = holdFact(held, "righteousFury", facts.righteousFury, facts.righteousFuryRestricted)
  facts.talentTree = holdFact(held, "talentTree", facts.talentTree, facts.talentTreeRestricted)
  facts.groupBuffs = holdFact(held, "groupBuffs", facts.groupBuffs, facts.groupBuffsRestricted)
  facts.paladinBlessings = holdFact(held, "paladinBlessings", facts.paladinBlessings, facts.paladinBlessingsRestricted)
  if type(facts.classBuffs) == "table" then
    for i = 1, #facts.classBuffs do
      local entry = facts.classBuffs[i]
      entry.state = holdFact(held, "classBuff:" .. entry.id, entry.state, entry.restricted)
    end
  end
  self._remindHold = held
  scheduleNextTick(self, facts)
  local rows = {}
  if self.CollectReminders then
    rows = self:CollectReminders(facts) or {}
  end
  if #rows == 0 and self.editMode then
    rows = {
      { id = "placeholder", text = "Missing", icon = "Interface\\Icons\\INV_Misc_QuestionMark" },
    }
  end
  if #rows == 0 then
    frame:Hide()
  else
    paintRows(frame, rows)
    placeFrame(frame)
    frame:Show()
    if self.ApplyLortiShadow then
      self:ApplyLortiShadow(frame, 4, 4, frame, 0.55)
    end
  end

  if blessingsFrame then
    local blessingData = self.CollectPaladinBlessings and self:CollectPaladinBlessings(facts) or nil
    if not blessingData and self.editMode and facts.class == "PALADIN" then
      blessingData = {
        paladins = { { index = 1, name = "Paladin", hex = "ffd100" } },
        rows = { { name = "Blessings", blessings = {} } },
      }
    end
    if not blessingData then
      blessingsFrame:Hide()
    else
      paintBlessings(blessingsFrame, blessingData)
      placeBlessingsFrame(blessingsFrame)
      blessingsFrame:Show()
      if self.ApplyLortiShadow then
        self:ApplyLortiShadow(blessingsFrame, 4, 4, blessingsFrame, 0.55)
      end
    end
  end
end

local function schedule()
  if Addon._remindScheduled then
    return
  end
  Addon._remindScheduled = true
  local function run()
    Addon._remindScheduled = false
    if Addon.RefreshReminders then
      Addon:RefreshReminders()
    end
  end
  if C_Timer and C_Timer.After then
    C_Timer.After(0.2, run)
  else
    run()
  end
end

local function parseRank(subtext)
  if type(subtext) ~= "string" then
    return nil
  end
  local num = subtext:match("(%d+)")
  return num and tonumber(num) or nil
end

local function isBlessing(name)
  return type(name) == "string" and name:find("Blessing of ", 1, true) ~= nil
end

local function unitMatchesName(unit, targetName)
  if not targetName or targetName == "" then
    return true
  end
  if not UnitName then
    return false
  end
  local ok, unitName = pcall(UnitName, unit)
  unitName = ok and plainString(unitName) or nil
  if not unitName then
    return false
  end
  if unitName == targetName then
    return true
  end
  local shortTarget = targetName:match("^([^%-]+)")
  return shortTarget ~= nil and unitName == shortTarget
end

local function isLowerLevelUnit(unit, playerLevel, targetName)
  if not UnitExists or not UnitExists(unit) then
    return false
  end
  if UnitIsUnit and UnitIsUnit(unit, "player") then
    return false
  end
  if UnitIsPlayer and not UnitIsPlayer(unit) then
    return false
  end
  if UnitIsFriend and not UnitIsFriend("player", unit) then
    return false
  end
  if not unitMatchesName(unit, targetName) then
    return false
  end
  local ok, level = pcall(UnitLevel, unit)
  level = ok and plainNumber(level) or nil
  return level ~= nil and level > 0 and level < playerLevel
end

local function isLowerLevelFriendlyTarget(targetName)
  if not UnitLevel then
    return false
  end
  local okPlayer, playerLevel = pcall(UnitLevel, "player")
  playerLevel = okPlayer and plainNumber(playerLevel) or nil
  if not playerLevel or playerLevel <= 1 then
    return false
  end
  if isLowerLevelUnit("target", playerLevel, targetName) then
    return true
  end
  if targetName and targetName ~= "" then
    if isLowerLevelUnit("mouseover", playerLevel, targetName)
      or isLowerLevelUnit("focus", playerLevel, targetName) then
      return true
    end
    for i = 1, 4 do
      if isLowerLevelUnit("party" .. i, playerLevel, targetName) then
        return true
      end
    end
    for i = 1, 40 do
      if isLowerLevelUnit("raid" .. i, playerLevel, targetName) then
        return true
      end
    end
  end
  return false
end

function Addon:RecordRemindCast(spellID, targetName)
  spellID = plainNumber(spellID)
  if not spellID then
    return
  end
  if InCombatLockdown and InCombatLockdown() then
    return
  end
  if not C_Spell or not C_Spell.GetSpellInfo or not C_Spell.GetSpellSubtext then
    return
  end
  local okInfo, info = pcall(C_Spell.GetSpellInfo, spellID)
  if not okInfo or hiddenTable(info) or type(info) ~= "table" then
    return
  end
  local name = plainString(info.name)
  if not name then
    return
  end
  local okSub, castSub = pcall(C_Spell.GetSpellSubtext, spellID)
  local castRank = okSub and parseRank(plainString(castSub)) or nil
  if not castRank then
    return
  end
  local okMax, maxInfo = pcall(C_Spell.GetSpellInfo, name)
  if not okMax or hiddenTable(maxInfo) or type(maxInfo) ~= "table" then
    return
  end
  local maxID = plainNumber(maxInfo.spellID)
  if not maxID then
    return
  end
  local okMaxSub, maxSub = pcall(C_Spell.GetSpellSubtext, maxID)
  local maxRank = okMaxSub and parseRank(plainString(maxSub)) or nil
  if not maxRank then
    return
  end
  self._remindLowRanks = self._remindLowRanks or {}
  if castRank < maxRank then
    local castTarget = plainString(targetName) or self._remindCastTarget
    if isBlessing(name) and isLowerLevelFriendlyTarget(castTarget) then
      return
    end
    self._remindLowRanks[name] = {
      name = name,
      rank = castRank,
      maxRank = maxRank,
      icon = plainNumber(info.iconID),
    }
  else
    self._remindLowRanks[name] = nil
  end
end

if CreateFrame then
  local events = CreateFrame("Frame")
  local names = {
    "PLAYER_ENTERING_WORLD",
    "PLAYER_REGEN_ENABLED",
    "PLAYER_LEVEL_UP",
    "ZONE_CHANGED_NEW_AREA",
    "BAG_UPDATE",
    "BAG_UPDATE_DELAYED",
    "PLAYER_EQUIPMENT_CHANGED",
    "ITEM_DATA_LOAD_RESULT",
    "TRAIT_CONFIG_UPDATED",
    "PLAYER_TALENT_UPDATE",
    "ACTIVE_TALENT_GROUP_CHANGED",
    "CHARACTER_POINTS_CHANGED",
    "SPELLS_CHANGED",
    "PLAYER_ROLES_ASSIGNED",
    "GROUP_ROSTER_UPDATE",
  }
  for i = 1, #names do
    pcall(events.RegisterEvent, events, names[i])
  end
  if events.RegisterUnitEvent then
    pcall(events.RegisterUnitEvent, events, "UNIT_SPELLCAST_SENT", "player")
    pcall(events.RegisterUnitEvent, events, "UNIT_SPELLCAST_SUCCEEDED", "player")
  end
  pcall(events.RegisterEvent, events, "UNIT_AURA")
  events:SetScript("OnEvent", function(_, event, unit, arg2, arg3)
    if event == "UNIT_AURA" then
      local u = plainString(unit)
      if not u then
        return
      end
      if u ~= "player" and u:sub(1, 5) ~= "party" and u:sub(1, 4) ~= "raid" then
        return
      end
    end
    if event == "UNIT_SPELLCAST_SENT" then
      if unit and unit ~= "player" then
        return
      end
      local target = plainString(arg2)
      Addon._remindCastTarget = (target and target ~= "") and target or nil
      return
    end
    if event == "UNIT_SPELLCAST_SUCCEEDED" then
      if unit and unit ~= "player" then
        return
      end
      Addon:RecordRemindCast(arg3, Addon._remindCastTarget)
      Addon._remindCastTarget = nil
    end
    schedule()
  end)
end
