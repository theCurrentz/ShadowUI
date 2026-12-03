-- Static class bars keep one slot range. Bars 9–12 add slots 97–144.
-- A drop places the cursor action. Empty slots stay hidden.
-- Run: lua tests/owned_bars_spec.lua
local root = (arg and arg[0] or ""):match("^(.*)tests[/\\]") or ""
local Addon = {}
local settings = {}
local registered = {}

_G.LibStub = function()
  return { GetAddon = function() return Addon end }
end
_G.InCombatLockdown = function() return false end

local function frame(kind, name, parent)
  local widget = {
    kind = kind,
    name = name,
    parent = parent,
    attrs = {},
    shown = true,
  }
  function widget:SetAttribute(key, value)
    self.attrs[key] = value
  end
  function widget:GetAttribute(key)
    return self.attrs[key]
  end
  function widget:SetParent(nextParent)
    self.parent = nextParent
  end
  function widget:CreateTexture()
    return { SetAllPoints = function() end }
  end
  function widget:SetAllPoints() end
  function widget:SetFrameStrata() end
  function widget:SetClampedToScreen() end
  function widget:SetClampRectInsets() end
  function widget:SetSize() end
  function widget:ClearAllPoints() end
  function widget:SetPoint() end
  function widget:SetScale() end
  function widget:SetMovable() end
  function widget:Show()
    self.shown = true
  end
  function widget:Hide()
    self.shown = false
  end
  function widget:RegisterForClicks() end
  function widget:RegisterForDrag()
    self.drag = true
  end
  function widget:SetScript(script, handler)
    self.scripts = self.scripts or {}
    self.scripts[script] = handler
  end
  if name then
    _G[name] = widget
  end
  return widget
end

_G.CreateFrame = frame
_G.C_ActionBar = {
  RegisterActionUIButton = function(button, slot)
    registered[#registered + 1] = { button = button, slot = slot }
  end,
}

function Addon:GetSettings()
  return settings
end
function Addon:GetPlayerClass()
  return "WARRIOR"
end
function Addon:CreateBarButton()
  return nil
end
function Addon:ApplyBarChrome() end
function Addon:SkinBlizzardActionBars() end

assert(loadfile(root .. "defaults/base.lua"))()
assert(loadfile(root .. "bars/bar.lua"))()
assert(loadfile(root .. "bars/owned.lua"))()
assert(loadfile(root .. "bars/manager.lua"))()

local src = assert(io.open(root .. "bars/owned.lua", "r")):read("*a")
assert(src:find("HasAction", 1, true), "owned slots ask the client if the slot is filled")
assert(not src:find("GetActionInfo", 1, true), "owned bars do not call GetActionInfo")
assert(src:find("PlaceAction", 1, true), "a drop places the cursor action")
assert(src:find("OnReceiveDrag", 1, true), "the slot receives a drag")
assert(src:find("RegisterActionUIButton", 1, true), "the client paints the owned button")

local layout = Addon.Defaults.base.layout
local mage = Addon:OwnedBarPlan({ layout = layout }, "MAGE")
assert(mage.bar7 == nil, "a mage has no stance bar")
assert(mage.bar12, "bars 9 to 12 stay on for every class")
local rogue = Addon:OwnedBarPlan({ layout = layout }, "ROGUE")
assert(rogue.bar7 and not rogue.bar8, "rogue stealth is one static bar")
local warrior = Addon:OwnedBarPlan({ layout = layout }, "WARRIOR")
assert(warrior.bar7 and warrior.bar8 and warrior.bar9, "warrior keeps three static bars")

Addon:ApplyBars({ layout = layout })
local battle = _G.ShadowUIActionButton73
assert(battle and battle.attrs.action == 73, "battle stays on slots 73–84")
assert(battle.attrs.type == "action", "the button uses the action type")
assert(_G.ShadowUIActionButton85.attrs.action == 85, "defensive stays on slots 85–96")
assert(_G.ShadowUIActionButton97.attrs.action == 97, "berserker stays on slots 97–108")
assert(_G.ShadowUIActionButton133.attrs.action == 133, "bar 12 starts at slot 133")
local sawBattle = false
for _, entry in ipairs(registered) do
  if entry.slot == 73 then
    sawBattle = true
  end
end
assert(sawBattle, "the client registers the fixed slot")
assert(_G.ShadowUIBar7.shown == true, "the battle bar is shown")

settings.staticClassBars = false
settings.showBars9to12 = false
function Addon:GetPlayerClass()
  return "MAGE"
end
Addon:ApplyBars({ layout = layout })
assert(_G.ShadowUIBar7.shown == false, "stance bars hide when static class bars are off")
assert(_G.ShadowUIBar12.shown == false, "bars 9 to 12 hide when that setting is off")

local db = assert(io.open(root .. "core/db.lua", "r")):read("*a")
assert(db:find("staticClassBars%s*=%s*true"), "static class bars default on")
assert(db:find("showBars9to12%s*=%s*true"), "bars 9 to 12 default on")

local placed = {}
_G.PlaceAction = function(slot)
  placed[#placed + 1] = slot
end
local picked = {}
_G.PickupAction = function(slot)
  picked[#picked + 1] = slot
end
battle.scripts.OnReceiveDrag(battle)
assert(placed[1] == 73, "a drop registers slot 73")
assert(battle.drag == true, "the slot accepts a drag")
battle.scripts.OnDragStart(battle)
assert(picked[1] == 73, "a drag picks the action back up")

local grid = Addon:NormalizeOwnedBarLayout({ buttons = 12, columns = 3, buttonSize = 32.4 })
assert(grid.orientation == "HORIZONTAL", "a bar is horizontal until the player changes it")
assert(grid.rows == 4 and grid.columns == 3, "three columns stay four rows")
assert(grid.alwaysShowButtons == false, "empty slots stay hidden")
assert(grid.visible == "Always", "the bar stays visible")
assert(grid.buttonSize == 32.4, "icon size stays until the player sets a percent")

local vertical = Addon:NormalizeOwnedBarLayout({ buttons = 12, columns = 12, orientation = "VERTICAL", rows = 1 })
assert(vertical.columns == 1, "vertical uses the row setting as columns")
local sized = Addon:NormalizeOwnedBarLayout({ buttons = 12, columns = 12, iconSize = 80 })
assert(sized.iconSize == 80 and sized.buttonSize == 36 * 80 / 100, "icon size is a percent of 36")
local padded = Addon:NormalizeOwnedBarLayout({ buttons = 12, columns = 12, iconPadding = 4 })
assert(padded.gap == 4, "icon padding is the gap")
local few = Addon:NormalizeOwnedBarLayout({ buttons = 2, columns = 2 })
assert(few.buttons == 6, "icon count stays inside 6 to 12")

local layoutHidden = {}
for key, value in pairs(layout) do
  layoutHidden[key] = value
end
local hidden12 = {}
for key, value in pairs(layout.bar12) do
  hidden12[key] = value
end
hidden12.visible = "Hidden"
layoutHidden.bar12 = hidden12
settings.staticClassBars = true
settings.showBars9to12 = true
function Addon:GetPlayerClass()
  return "MAGE"
end
Addon:ApplyBars({ layout = layoutHidden })
assert(_G.ShadowUIBar12.shown == false, "Hidden visibility hides the bar")

local written
function Addon:ResolveEffective()
  return { layout = { bar12 = { buttons = 12, columns = 12, buttonSize = 32.4 } } }
end
function Addon:WriteProfileDelta(_, _, patch)
  written = patch
end
function Addon:ApplyAll() end
Addon.editMode = true
Addon:WriteOwnedBarSetting({ barId = "bar12", ownedSlotBar = true }, { rows = 2, orientation = "HORIZONTAL" })
assert(written.columns == 6, "two rows make six columns")
assert(written.rows == 2, "the row setting is stored")
assert(written.alwaysShowButtons == false, "always show stays off")
assert(written.buttonSize == nil, "a row change does not rewrite icon size")

print("owned_bars_spec OK")
