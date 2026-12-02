-- Disable action bar scrolling drops pages 2–6 from the page list.
-- It does not Hide, SetPoint, or SetAttribute a Blizzard action host.
-- Run: lua tests/paging_spec.lua
local root = (arg and arg[0] or ""):match("^(.*)tests[/\\]") or ""
local Addon = {}
local settings = {}

_G.LibStub = function()
  return { GetAddon = function() return Addon end }
end
_G.InCombatLockdown = function() return false end
_G.NUM_ACTIONBAR_PAGES = 6
_G.VIEWABLE_ACTION_BAR_PAGES = { 1, 1, 1, 1, 1, 1 }

local shown = {
  MultiBarRight = false,
  MultiBarLeft = false,
  MultiBarBottomRight = true,
  MultiBarBottomLeft = false,
}
for name, isShown in pairs(shown) do
  _G[name] = {
    IsShown = function() return shown[name] end,
    Hide = function() error("paging must not Hide " .. name) end,
    SetShown = function() error("paging must not SetShown " .. name) end,
    SetPoint = function() error("paging must not SetPoint " .. name) end,
    SetAlpha = function() error("paging must not SetAlpha " .. name) end,
    SetAttribute = function() error("paging must not SetAttribute " .. name) end,
  }
  shown[name] = isShown
end

_G.hooksecurefunc = function(name, fn)
  local orig = _G[name]
  _G[name] = function(...)
    orig(...)
    fn(...)
  end
end

_G.MultiActionBar_Update = function()
  _G.VIEWABLE_ACTION_BAR_PAGES[3] = 1
  _G.VIEWABLE_ACTION_BAR_PAGES[6] = 1
end

function Addon:GetSettings()
  return settings
end
function Addon:SkinBlizzardActionBars() end

assert(loadfile(root .. "bars/paging.lua"))()
assert(loadfile(root .. "bars/manager.lua"))()

local src = assert(io.open(root .. "bars/paging.lua", "r")):read("*a")
assert(not src:find("SetAttribute", 1, true), "paging does not SetAttribute")
assert(not src:find(":Hide", 1, true), "paging does not Hide")
assert(not src:find("SetShown", 1, true), "paging does not SetShown")
assert(not src:find("SetPoint", 1, true), "paging does not SetPoint")
assert(not src:find("HasAction", 1, true), "paging does not call HasAction")
assert(not src:find("GetActionInfo", 1, true), "paging does not call GetActionInfo")

Addon:ApplyBars({})
assert(_G.VIEWABLE_ACTION_BAR_PAGES[2] == 1, "scroll stays available while the setting is off")
assert(_G.VIEWABLE_ACTION_BAR_PAGES[3] == 1, "an off setting does not rewrite the page list")

settings.disableActionBarScroll = true
Addon:ApplyBars({})
for i = 2, 6 do
  assert(_G.VIEWABLE_ACTION_BAR_PAGES[i] == nil, "locked scroll drops page " .. i)
end
assert(_G.VIEWABLE_ACTION_BAR_PAGES[1] == 1, "page 1 stays the main bar")

_G.MultiActionBar_Update()
assert(_G.VIEWABLE_ACTION_BAR_PAGES[3] == nil, "a later multi-bar update cannot reopen page 3")
assert(_G.VIEWABLE_ACTION_BAR_PAGES[6] == nil, "a later multi-bar update cannot reopen page 6")

settings.disableActionBarScroll = false
Addon:ApplyBars({})
assert(_G.VIEWABLE_ACTION_BAR_PAGES[2] == 1, "page 2 returns to the scroll list")
assert(_G.VIEWABLE_ACTION_BAR_PAGES[5] == nil, "a shown multi bar stays off the scroll list")
assert(_G.VIEWABLE_ACTION_BAR_PAGES[3] == 1, "a hidden multi bar returns to the scroll list")

_G.MultiActionBar_Update()
assert(_G.VIEWABLE_ACTION_BAR_PAGES[3] == 1, "after unlock a multi-bar update keeps its own page list")

local db = assert(io.open(root .. "core/db.lua", "r")):read("*a")
assert(db:find("disableActionBarScroll%s*=%s*false"), "account default leaves action bar scroll on")

print("paging_spec OK")
