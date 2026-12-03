--[[
  Purpose: Missing box. Icons and short lines for food, the sleeping bag,
           warlock stones, water, spells left off bars, and ammo.
           Layout Edit Mode moves the box. Text uses the chat font.
  Deps: ShadowUI:CollectReminders(), ShadowUI:ApplyChatFont(),
        ShadowUI:ApplyLortiShadow(), C_UnitAuras.GetPlayerAuraBySpellID,
        C_Secrets.ShouldAurasBeSecret, C_Item, C_Container, C_SpellBook
  Public: ShadowUI:RemindFrame(), ShadowUI:RefreshReminders(),
          ShadowUI:RemindersEnabled(), ShadowUI:PersistRemindAnchor(frame)
]]

local addonName, ns = ...
ns = ns or {}
local Addon = LibStub("AceAddon-3.0"):GetAddon("ShadowUI")

local FOOD_AURA = 1243969
local REST_AURA = 429959
local SLEEPING_BAG = 211527
local HEALTHSTONES = { 5512, 5511, 5509, 5510, 9421 }
local SOULSTONE_ITEMS = { 5232, 16892, 16893, 16895, 16896 }
local SOULSTONE_BUFFS = { 20707, 20762, 20763, 20765, 20764, 27239 }
local SPELLSTONES = { 5522, 13602, 13603 }
local FIRESTONES = { 1254, 13699, 13700, 13701 }
local CONJURED_WATER = { 5350, 2288, 2136, 3772, 8077, 8078, 8079 }
local ACTION_SLOTS = 180
local PAD = 8
local ICON = 18
local GAP = 4
local MANA = {
  HUNTER = true,
  PALADIN = true,
  PRIEST = true,
  SHAMAN = true,
  MAGE = true,
  WARLOCK = true,
  DRUID = true,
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
  if hiddenTable(aura) then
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

local function spellTypeSpell()
  if Enum and Enum.SpellBookItemType and Enum.SpellBookItemType.Spell then
    return Enum.SpellBookItemType.Spell
  end
  return 1
end

local function playerBank()
  if Enum and Enum.SpellBookSpellBank and Enum.SpellBookSpellBank.Player then
    return Enum.SpellBookSpellBank.Player
  end
  return 0
end

local function collectSpells()
  local book = C_SpellBook
  if not book or not book.GetNumSpellBookSkillLines or not book.GetSpellBookSkillLineInfo
    or not book.GetSpellBookItemInfo or not GetActionInfo then
    return nil, false
  end
  local spellType = spellTypeSpell()
  local bank = playerBank()
  local spells = {}
  local lines = plainNumber(book.GetNumSpellBookSkillLines()) or 0
  for line = 1, lines do
    local info = book.GetSpellBookSkillLineInfo(line)
    if not hiddenTable(info) and type(info) == "table" then
      local hide = plainBoolean(info.shouldHide)
      local guild = plainBoolean(info.isGuild)
      local offSpec = plainNumber(info.offSpecID)
      if hide ~= true and guild ~= true and not offSpec then
        local offset = plainNumber(info.itemIndexOffset) or 0
        local count = plainNumber(info.numSpellBookItems) or 0
        for index = offset + 1, offset + count do
          local item = book.GetSpellBookItemInfo(index, bank)
          if not hiddenTable(item) and type(item) == "table" then
            local passive = plainBoolean(item.isPassive)
            local itemOff = plainBoolean(item.isOffSpec)
            local kind = item.itemType
            if secret(kind) then
              kind = nil
            end
            local name = plainString(item.name)
            local spellID = plainNumber(item.spellID) or plainNumber(item.actionID)
            local blocked = secret(item.isPassive) or secret(item.isOffSpec) or secret(item.name)
            if not blocked and passive ~= true and itemOff ~= true and kind == spellType and name and spellID then
              local icon = item.iconID
              if secret(icon) then
                icon = nil
              end
              spells[#spells + 1] = { id = spellID, name = name, icon = icon }
            end
          end
        end
      end
    end
  end
  local placed = {}
  local placedNames = {}
  local bodies = {}
  local restricted = false
  for slot = 1, ACTION_SLOTS do
    local actionType, id = GetActionInfo(slot)
    if secret(actionType) or secret(id) then
      restricted = true
    elseif actionType == "spell" then
      local spellID = plainNumber(id)
      if spellID then
        placed[spellID] = true
        if C_Spell and C_Spell.GetSpellInfo then
          local info = C_Spell.GetSpellInfo(spellID)
          if not hiddenTable(info) and type(info) == "table" then
            local name = plainString(info.name)
            if name then
              placedNames[name:lower()] = true
            end
          end
        end
      end
    elseif actionType == "macro" then
      local macroID = plainNumber(id)
      if macroID and GetMacroBody then
        local body = plainString(GetMacroBody(macroID))
        if body then
          bodies[#bodies + 1] = body
        end
      end
    end
  end
  if GetNumShapeshiftForms and GetShapeshiftFormInfo then
    local forms = plainNumber(GetNumShapeshiftForms()) or 0
    for index = 1, forms do
      local _, _, _, spellID = GetShapeshiftFormInfo(index)
      spellID = plainNumber(spellID)
      if spellID then
        placed[spellID] = true
      end
    end
  end
  return {
    spells = spells,
    placedSpellIDs = placed,
    placedNames = placedNames,
    macroBodies = bodies,
  }, restricted
end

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

  local food, foodBlocked = buffFact(FOOD_AURA)
  facts.food = food
  facts.foodRestricted = foodBlocked
  local rest, restBlocked = buffFact(REST_AURA)
  facts.rest = rest
  facts.restRestricted = restBlocked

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
  local bags = countIds({ SLEEPING_BAG })
  if bags == nil then
    facts.hasSleepingBag = nil
  else
    facts.hasSleepingBag = bags + (extra.bag or 0) > 0
  end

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

  local spellFacts, spellRestricted = collectSpells()
  if spellFacts then
    facts.spells = spellFacts.spells
    facts.placedSpellIDs = spellFacts.placedSpellIDs
    facts.placedNames = spellFacts.placedNames
    facts.macroBodies = spellFacts.macroBodies
    facts.spellsRestricted = spellRestricted
  end
  return facts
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

function Addon:PersistRemindAnchor(frame)
  if not self.editMode or not frame or not self.SnapFrameToGrid or not self.RelativeScreenAnchor then
    return
  end
  local x, y = self:SnapFrameToGrid(frame, "remind")
  if not x then
    return
  end
  local width = frame.GetWidth and frame:GetWidth() or 0
  local height = frame.GetHeight and frame:GetHeight() or 0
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
  frame:SetPoint(point, UIParent, point, ox, oy)
  if self.RefreshUnitDragOverlays then
    self:RefreshUnitDragOverlays()
  end
end

local function placeFrame(frame)
  if frame._shadowUIDragging then
    return
  end
  local point, x, y = Addon:RemindAnchor()
  frame:ClearAllPoints()
  frame:SetPoint(point, UIParent, point, x, y)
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
    local icons = entry.spells
    if type(icons) ~= "table" or #icons == 0 then
      icons = { { icon = entry.icon } }
    end
    local x = 0
    for n = 1, #icons do
      local texture = ensureIcon(row, n)
      texture:ClearAllPoints()
      texture:SetSize(ICON, ICON)
      texture:SetPoint("LEFT", row, "LEFT", x, 0)
      texture:SetTexture(icons[n].icon or entry.icon)
      texture:Show()
      x = x + ICON + GAP
    end
    for n = #icons + 1, #row.icons do
      row.icons[n]:Hide()
    end
    if Addon.ApplyChatFont then
      Addon:ApplyChatFont(row.text)
    end
    row.text:ClearAllPoints()
    row.text:SetPoint("LEFT", row, "LEFT", x, 0)
    row.text:SetText(entry.text or "")
    local textWidth = measured(row.text.GetStringWidth and row.text:GetStringWidth(), 72)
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
  local boxWidth = width + PAD * 2
  local boxHeight = -y + PAD - GAP
  if boxWidth < 96 then
    boxWidth = 96
  end
  if boxHeight < ICON + PAD * 2 then
    boxHeight = ICON + PAD * 2
  end
  frame:SetSize(boxWidth, boxHeight)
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
  frame:SetSize(160, 32)
  frame:EnableMouse(false)
  if frame.SetClampedToScreen then
    frame:SetClampedToScreen(true)
  end
  if frame.SetBackdrop then
    frame:SetBackdrop({
      bgFile = "Interface\\Buttons\\WHITE8X8",
      edgeFile = "Interface\\Buttons\\WHITE8X8",
      edgeSize = 1,
      insets = { left = 1, right = 1, top = 1, bottom = 1 },
    })
    frame:SetBackdropColor(0, 0, 0, 0.72)
    frame:SetBackdropBorderColor(0.37, 0.30, 0.30, 0.9)
  end
  frame:Hide()
  self.remindFrame = frame
  placeFrame(frame)
  return frame
end

function Addon:RefreshReminders()
  local frame = self:RemindFrame()
  if not frame then
    return
  end
  if not self:RemindersEnabled() then
    frame:Hide()
    return
  end
  local facts = self.ReadRemindFacts and self:ReadRemindFacts() or {}
  local held = self._remindHold or {}
  facts.food = holdFact(held, "food", facts.food, facts.foodRestricted)
  facts.rest = holdFact(held, "rest", facts.rest, facts.restRestricted)
  facts.soulstoneBuff = holdFact(held, "soulstoneBuff", facts.soulstoneBuff, facts.soulstoneRestricted)
  if facts.spellsRestricted then
    facts.spells = held.spells
    facts.placedSpellIDs = held.placedSpellIDs
    facts.placedNames = held.placedNames
    facts.macroBodies = held.macroBodies
  else
    held.spells = facts.spells
    held.placedSpellIDs = facts.placedSpellIDs
    held.placedNames = facts.placedNames
    held.macroBodies = facts.macroBodies
  end
  self._remindHold = held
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
    return
  end
  paintRows(frame, rows)
  placeFrame(frame)
  frame:Show()
  if self.ApplyLortiShadow then
    self:ApplyLortiShadow(frame, 4, 4, frame, 0.85)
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

if CreateFrame then
  local events = CreateFrame("Frame")
  local names = {
    "PLAYER_ENTERING_WORLD",
    "PLAYER_REGEN_ENABLED",
    "PLAYER_LEVEL_UP",
    "BAG_UPDATE",
    "BAG_UPDATE_DELAYED",
    "PLAYER_EQUIPMENT_CHANGED",
    "SPELLS_CHANGED",
    "ACTIONBAR_SLOT_CHANGED",
    "UPDATE_SHAPESHIFT_FORMS",
    "ITEM_DATA_LOAD_RESULT",
  }
  for i = 1, #names do
    pcall(events.RegisterEvent, events, names[i])
  end
  if events.RegisterUnitEvent then
    pcall(events.RegisterUnitEvent, events, "UNIT_AURA", "player")
  end
  events:SetScript("OnEvent", function(_, event, unit)
    if event == "UNIT_AURA" and unit and unit ~= "player" then
      return
    end
    schedule()
  end)
end
