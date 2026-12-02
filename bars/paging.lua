--[[
  Purpose: Stop main-bar page scroll when the account asks for it.
           Drop pages 2–6 from VIEWABLE_ACTION_BAR_PAGES so the page
           arrows and the next and previous page keys stay on page 1.
           Do not show, hide, move, fade, or retarget a Blizzard action host.
           Do not read an action slot.
  Deps: ShadowUI addon table
  Public: ShadowUI:ActionBarScrollLocked(), ShadowUI:ApplyActionBarScrollLock()
]]

local Addon = LibStub("AceAddon-3.0"):GetAddon("ShadowUI")

local PAGE_FRAMES = {
  [3] = "MultiBarRight",
  [4] = "MultiBarLeft",
  [5] = "MultiBarBottomRight",
  [6] = "MultiBarBottomLeft",
}

local function pageCount()
  local count = _G.NUM_ACTIONBAR_PAGES
  if type(count) ~= "number" or count < 1 then
    return 6
  end
  return count
end

local function pageList()
  local pages = _G.VIEWABLE_ACTION_BAR_PAGES
  if type(pages) ~= "table" then
    return nil
  end
  return pages
end

local function frameShown(name)
  local frame = _G[name]
  if not frame or type(frame.IsShown) ~= "function" then
    return false
  end
  local ok, shown = pcall(frame.IsShown, frame)
  return ok and shown and true or false
end

function Addon:ActionBarScrollLocked()
  local settings = self.GetSettings and self:GetSettings()
  return type(settings) == "table" and settings.disableActionBarScroll == true
end

local function restoreScrollPages(pages)
  pages[1] = 1
  local count = pageCount()
  for i = 2, count do
    pages[i] = 1
  end
  for page, name in pairs(PAGE_FRAMES) do
    if page <= count then
      if frameShown(name) then
        pages[page] = nil
      else
        pages[page] = 1
      end
    end
  end
end

local function lockScrollPages(pages)
  pages[1] = 1
  for i = 2, pageCount() do
    pages[i] = nil
  end
end

function Addon:ApplyActionBarScrollLock()
  local pages = pageList()
  if pages then
    if self:ActionBarScrollLocked() then
      lockScrollPages(pages)
      self._actionBarScrollWasLocked = true
    elseif self._actionBarScrollWasLocked then
      restoreScrollPages(pages)
      self._actionBarScrollWasLocked = nil
    end
  end
  if self._actionBarScrollHook or type(_G.hooksecurefunc) ~= "function" then
    return
  end
  if type(_G.MultiActionBar_Update) ~= "function" then
    return
  end
  self._actionBarScrollHook = true
  hooksecurefunc("MultiActionBar_Update", function()
    local list = pageList()
    if not list then
      return
    end
    if Addon:ActionBarScrollLocked() then
      lockScrollPages(list)
    end
  end)
end
