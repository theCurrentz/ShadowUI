--[[
  Purpose: HUD drag hosts for the Blizzard Stance Bar and the Missing box.
  Deps: ShadowUI:SnapFrameToGrid(), ShadowUI:PersistHostPosition(),
        ShadowUI:SelectEditOverlay(), ShadowUI:StartEditDragTick()
  Public: ShadowUI:RefreshUnitDragOverlays()
]]

local Addon = LibStub("AceAddon-3.0"):GetAddon("ShadowUI")
local HUD_BLUE = { 0.0, 0.447, 0.875 }
local HUD_FILL = 0.33
local SCALE_MIN = 0.5
local SCALE_MAX = 2.5
local GRIP_SIZE = 12
local STANCE_NAMES = { "StanceBar", "StanceBarFrame", "ShapeshiftBarFrame" }
local STANCE_BUTTONS = { "StanceButton", "ShapeshiftButton" }

local function frameScale(frame)
  local scale = frame and frame.GetScale and frame:GetScale() or 1
  if type(scale) ~= "number" or scale <= 0 then
    return 1
  end
  return scale
end

local function resolveStanceHost()
  local fallback
  for _, name in ipairs(STANCE_NAMES) do
    local frame = _G[name]
    if frame then
      fallback = fallback or frame
      if not frame.IsShown or frame:IsShown() then
        return frame
      end
    end
  end
  return fallback
end

local function includeRect(rect, left, bottom, width, height)
  if left == nil or bottom == nil then
    return rect
  end
  local right = left + (width or 0)
  local top = bottom + (height or 0)
  if not rect then
    return { left = left, bottom = bottom, right = right, top = top }
  end
  rect.left = math.min(rect.left, left)
  rect.bottom = math.min(rect.bottom, bottom)
  rect.right = math.max(rect.right, right)
  rect.top = math.max(rect.top, top)
  return rect
end

local function stanceOverlayRect(frame)
  local rect
  for _, prefix in ipairs(STANCE_BUTTONS) do
    for i = 1, 10 do
      local button = _G[prefix .. i]
      if button and (not button.IsShown or button:IsShown()) then
        rect = includeRect(
          rect,
          button.GetLeft and button:GetLeft(),
          button.GetBottom and button:GetBottom(),
          button.GetWidth and button:GetWidth(),
          button.GetHeight and button:GetHeight()
        )
      end
    end
  end
  if frame then
    local width = frame.GetWidth and frame:GetWidth() or 0
    local height = frame.GetHeight and frame:GetHeight() or 0
    if width > 0 and height > 0 then
      rect = includeRect(
        rect,
        frame.GetLeft and frame:GetLeft(),
        frame.GetBottom and frame:GetBottom(),
        width,
        height
      )
    end
  end
  if not rect then
    return nil
  end
  return rect.left, rect.bottom, rect.right - rect.left, rect.top - rect.bottom
end

local function placeVisualOverlay(overlay, frame, layoutId, scalable)
  if scalable then
    local scale = frameScale(frame)
    local left = frame.GetLeft and frame:GetLeft()
    local bottom = frame.GetBottom and frame:GetBottom()
    local width = (frame.GetWidth and frame:GetWidth() or 0) * scale
    local height = (frame.GetHeight and frame:GetHeight() or 0) * scale
    if left ~= nil and bottom ~= nil and width > 0 and height > 0 then
      overlay:ClearAllPoints()
      overlay:SetPoint("BOTTOMLEFT", UIParent, "BOTTOMLEFT", left * scale, bottom * scale)
      overlay:SetSize(width, height)
      return
    end
  end
  if Addon.HostVisualRect then
    local left, bottom, width, height = Addon:HostVisualRect(frame, layoutId)
    if left and width and width > 0 and height and height > 0 then
      overlay:ClearAllPoints()
      overlay:SetPoint("BOTTOMLEFT", UIParent, "BOTTOMLEFT", left, bottom)
      overlay:SetSize(width, height)
      return
    end
  end
  overlay:SetAllPoints(frame)
end

local function placeStanceOverlay(overlay, frame)
  local left, bottom, width, height = stanceOverlayRect(frame)
  if left and width > 0 and height > 0 then
    overlay:ClearAllPoints()
    overlay:SetPoint("BOTTOMLEFT", UIParent, "BOTTOMLEFT", left, bottom)
    overlay:SetSize(width, height)
    return
  end
  overlay:SetAllPoints(frame)
end

local HOSTS = {
  { id = "stance", overlay = "ShadowUIStanceDrag", label = "Stance",
    resolve = resolveStanceHost },
  { id = "remind", overlay = "ShadowUIRemindDrag", label = "Missing",
    scalable = true,
    resolve = function()
      if Addon.RemindersEnabled and not Addon:RemindersEnabled() then
        return nil
      end
      if Addon.RemindFrame then
        return Addon:RemindFrame()
      end
    end,
    persist = function(frame)
      if Addon.PersistRemindAnchor then
        Addon:PersistRemindAnchor(frame)
      end
    end,
    persistScale = function(frame, scale)
      if Addon.PersistRemindScale then
        Addon:PersistRemindScale(frame, scale)
      end
    end },
  { id = "blessings", overlay = "ShadowUIBlessingsDrag", label = "Blessings",
    scalable = true,
    resolve = function()
      if Addon.RemindersEnabled and not Addon:RemindersEnabled() then
        return nil
      end
      if UnitClass then
        local _, classTag = UnitClass("player")
        if classTag ~= "PALADIN" then
          return nil
        end
      end
      if Addon.BlessingsFrame then
        return Addon:BlessingsFrame()
      end
    end,
    persist = function(frame)
      if Addon.PersistBlessingsAnchor then
        Addon:PersistBlessingsAnchor(frame)
      end
    end,
    persistScale = function(frame, scale)
      if Addon.PersistBlessingsScale then
        Addon:PersistBlessingsScale(frame, scale)
      end
    end },
}

local function paint(overlay)
  if overlay.fill then
    overlay.fill:SetColorTexture(HUD_BLUE[1], HUD_BLUE[2], HUD_BLUE[3], HUD_FILL)
  end
  if overlay.SetBackdropBorderColor then
    overlay:SetBackdropBorderColor(0.45, 0.81, 1, 0.95)
  end
end

local function createOverlay(host, spec)
  if not CreateFrame then
    return nil
  end
  local visual = spec.visual and spec.visual() or host
  local ok, overlay = pcall(CreateFrame, "Button", spec.overlay, UIParent, "BackdropTemplate")
  if not ok or not overlay then
    overlay = CreateFrame("Button", spec.overlay, UIParent)
  end
  overlay:SetFrameStrata("DIALOG")
  overlay:SetFrameLevel(200)
  overlay:SetAllPoints(visual or host)
  overlay:EnableMouse(false)
  if overlay.SetBackdrop then
    overlay:SetBackdrop({
      bgFile = "Interface\\Buttons\\WHITE8X8",
      edgeFile = "Interface\\Buttons\\WHITE8X8",
      edgeSize = 1,
    })
    overlay:SetBackdropColor(0, 0, 0, 0)
    overlay:SetBackdropBorderColor(0.45, 0.81, 1, 0.95)
  end
  local fill = overlay:CreateTexture(nil, "ARTWORK")
  fill:SetAllPoints(overlay)
  fill:SetColorTexture(HUD_BLUE[1], HUD_BLUE[2], HUD_BLUE[3], HUD_FILL)
  overlay.fill = fill
  local label = overlay:CreateFontString(nil, "OVERLAY", "GameFontNormal")
  label:SetPoint("CENTER")
  label:SetTextColor(1, 1, 1, 1)
  label:SetText(spec.label)
  overlay.fontString = label
  overlay.host = host
  overlay.hostId = spec.id
  local drag
  local sizing
  local endPointer
  local tick
  local function currentHost()
    return overlay.host or host
  end
  local function readoutLabel(target)
    if spec.scalable then
      local pct = math.floor(frameScale(target) * 100 + 0.5)
      return string.format("%s (%d%%)", spec.label, pct)
    end
    return spec.label
  end
  local function cursor()
    if Addon.EditCursor then
      return Addon:EditCursor()
    end
    local scale = 1
    if UIParent and UIParent.GetEffectiveScale then
      scale = UIParent:GetEffectiveScale() or 1
    end
    local cx, cy = 0, 0
    if GetCursorPosition then
      cx, cy = GetCursorPosition()
    end
    return cx / scale, cy / scale
  end
  local function startTick()
    if Addon.StartEditDragTick then
      Addon:StartEditDragTick(tick)
    else
      overlay:SetScript("OnUpdate", tick)
    end
  end
  local function stopTick()
    if Addon.StopEditDragTick then
      Addon:StopEditDragTick()
    else
      overlay:SetScript("OnUpdate", nil)
    end
  end
  local function placeHost(target, x, y)
    local scale = spec.scalable and frameScale(target) or 1
    local clear = target.ClearAllPointsBase or target.ClearAllPoints
    local setPoint = target.SetPointBase or target.SetPoint
    if clear then
      clear(target)
    end
    if setPoint then
      setPoint(target, "BOTTOMLEFT", UIParent, "BOTTOMLEFT", x / scale, y / scale)
    end
  end
  local function cursorOnResizeGrip(target)
    if not spec.scalable or not target then
      return false
    end
    local cx, cy = cursor()
    local scale = frameScale(target)
    local left = ((target.GetLeft and target:GetLeft()) or 0) * scale
    local bottom = ((target.GetBottom and target:GetBottom()) or 0) * scale
    local width = ((target.GetWidth and target:GetWidth()) or 0) * scale
    return cx >= left + width - GRIP_SIZE
      and cx <= left + width
      and cy >= bottom
      and cy <= bottom + GRIP_SIZE
  end
  local function dragToCursor()
    local target = currentHost()
    if not drag or not target then
      return
    end
    local cx, cy = cursor()
    local x, y = cx + drag.dx, cy + drag.dy
    if not (IsShiftKeyDown and IsShiftKeyDown()) then
      if spec.scalable then
        local scale = frameScale(target)
        local visWidth = ((target.GetWidth and target:GetWidth()) or 0) * scale
        local visHeight = ((target.GetHeight and target:GetHeight()) or 0) * scale
        if Addon.SnapVisualToGrid then
          x, y = Addon:SnapVisualToGrid(x, y, visWidth, visHeight)
        elseif Addon.SnapValue then
          x, y = Addon:SnapValue(x), Addon:SnapValue(y)
        end
      else
        local visLeft, visBottom, visWidth, visHeight
        if Addon.HostVisualRect then
          visLeft, visBottom, visWidth, visHeight = Addon:HostVisualRect(target, spec.id)
        end
        visLeft = visLeft or (target.GetLeft and target:GetLeft()) or x
        visBottom = visBottom or (target.GetBottom and target:GetBottom()) or y
        visWidth = visWidth or (target.GetWidth and target:GetWidth()) or 0
        visHeight = visHeight or (target.GetHeight and target:GetHeight()) or 0
        local insetX = visLeft - ((target.GetLeft and target:GetLeft()) or visLeft)
        local insetY = visBottom - ((target.GetBottom and target:GetBottom()) or visBottom)
        local snapX, snapY = x + insetX, y + insetY
        if Addon.SnapVisualToGrid then
          snapX, snapY = Addon:SnapVisualToGrid(snapX, snapY, visWidth, visHeight)
        elseif Addon.SnapValue then
          snapX, snapY = Addon:SnapValue(snapX), Addon:SnapValue(snapY)
        end
        x, y = snapX - insetX, snapY - insetY
      end
    end
    placeHost(target, x, y)
    if spec.id == "stance" then
      placeStanceOverlay(overlay, target)
    else
      placeVisualOverlay(overlay, target, spec.id, spec.scalable)
    end
    if Addon.PaintEditReadout then
      Addon:PaintEditReadout(target, readoutLabel(target))
    end
  end
  local function sizeToCursor()
    local target = currentHost()
    if not sizing or not target then
      return
    end
    local cx, cy = cursor()
    local dx = (cx + sizing.offsetX) - sizing.left
    local dy = sizing.top - (cy + sizing.offsetY)
    local denom = sizing.baseWidth * sizing.baseWidth + sizing.baseHeight * sizing.baseHeight
    local rawScale = denom > 0 and ((dx * sizing.baseWidth + dy * sizing.baseHeight) / denom) or 1
    if rawScale < SCALE_MIN then
      rawScale = SCALE_MIN
    elseif rawScale > SCALE_MAX then
      rawScale = SCALE_MAX
    end
    local step = (IsShiftKeyDown and IsShiftKeyDown()) and 100 or 20
    local newScale = math.floor(rawScale * step + 0.5) / step
    if newScale < SCALE_MIN then
      newScale = SCALE_MIN
    elseif newScale > SCALE_MAX then
      newScale = SCALE_MAX
    end
    if target.SetScale then
      target:SetScale(newScale)
    end
    local newBottom = sizing.top - sizing.baseHeight * newScale
    placeHost(target, sizing.left, newBottom)
    placeVisualOverlay(overlay, target, spec.id, true)
    if Addon.PaintEditReadout then
      Addon:PaintEditReadout(target, readoutLabel(target))
    end
  end
  tick = function()
    if sizing then
      sizeToCursor()
    elseif drag then
      dragToCursor()
    end
    if (sizing or drag) and IsMouseButtonDown and not IsMouseButtonDown("LeftButton") then
      endPointer()
    end
  end
  local function beginSize(_, button)
    if button and button ~= "LeftButton" then
      return
    end
    if not Addon.editMode or drag or sizing then
      return
    end
    local target = currentHost()
    if not target then
      return
    end
    local baseWidth = target.GetWidth and target:GetWidth() or 0
    local baseHeight = target.GetHeight and target:GetHeight() or 0
    if baseWidth <= 0 or baseHeight <= 0 then
      return
    end
    target._shadowUIDragging = true
    if Addon.SelectEditOverlay then
      Addon:SelectEditOverlay(overlay)
    end
    local scale = frameScale(target)
    local left = ((target.GetLeft and target:GetLeft()) or 0) * scale
    local bottom = ((target.GetBottom and target:GetBottom()) or 0) * scale
    local top = bottom + baseHeight * scale
    local cx, cy = cursor()
    sizing = {
      left = left,
      top = top,
      baseWidth = baseWidth,
      baseHeight = baseHeight,
      offsetX = (left + baseWidth * scale) - cx,
      offsetY = bottom - cy,
    }
    startTick()
    sizeToCursor()
  end
  local function beginMove()
    if not Addon.editMode or drag or sizing then
      return
    end
    local target = currentHost()
    if not target then
      return
    end
    if cursorOnResizeGrip(target) then
      beginSize(nil, "LeftButton")
      return
    end
    target._shadowUIDragging = true
    if target.SetMovable then
      target:SetMovable(true)
    end
    if Addon.SelectEditOverlay then
      Addon:SelectEditOverlay(overlay)
    end
    local cx, cy = cursor()
    local scale = spec.scalable and frameScale(target) or 1
    local left = target.GetLeft and target:GetLeft()
    local bottom = target.GetBottom and target:GetBottom()
    if left == nil or bottom == nil then
      left, bottom = stanceOverlayRect(target)
    else
      left = left * scale
      bottom = bottom * scale
    end
    drag = {
      dx = (left or 0) - cx,
      dy = (bottom or 0) - cy,
    }
    startTick()
    dragToCursor()
  end
  local function endMove()
    local target = currentHost()
    if not drag then
      return
    end
    stopTick()
    dragToCursor()
    drag = nil
    if spec.persist then
      spec.persist(target)
    elseif Addon.PersistHostPosition then
      Addon:PersistHostPosition(target, spec.id)
    end
    if Addon.HideEditReadout then
      Addon:HideEditReadout()
    end
    if target then
      target._shadowUIDragging = false
    end
  end
  local function endSize()
    local target = currentHost()
    if not sizing then
      return
    end
    stopTick()
    sizeToCursor()
    sizing = nil
    if spec.persistScale then
      spec.persistScale(target, frameScale(target))
    elseif spec.persist then
      spec.persist(target)
    end
    if Addon.HideEditReadout then
      Addon:HideEditReadout()
    end
    if target then
      target._shadowUIDragging = false
    end
  end
  endPointer = function()
    if sizing then
      endSize()
    elseif drag then
      endMove()
    end
  end
  overlay:SetScript("OnMouseDown", function(_, button)
    if button == "LeftButton" then
      beginMove()
    end
  end)
  overlay:SetScript("OnMouseUp", endPointer)
  if spec.scalable then
    local grip = CreateFrame("Frame", spec.overlay .. "Size", overlay)
    grip:SetSize(GRIP_SIZE, GRIP_SIZE)
    grip:SetPoint("BOTTOMRIGHT", overlay, "BOTTOMRIGHT", 0, 0)
    grip:SetFrameLevel((overlay.GetFrameLevel and overlay:GetFrameLevel() or 200) + 5)
    grip:EnableMouse(false)
    local gripFill = grip:CreateTexture(nil, "ARTWORK")
    gripFill:SetAllPoints(grip)
    gripFill:SetColorTexture(1, 1, 1, 0.85)
    grip:SetScript("OnMouseDown", beginSize)
    grip:SetScript("OnMouseUp", endPointer)
    grip:Hide()
    overlay.resizeGrip = grip
  end
  overlay:Hide()
  paint(overlay)
  return overlay
end

local function hostFrame(spec)
  if spec.resolve then
    return spec.resolve()
  end
  if spec.global then
    return _G[spec.global]
  end
end

function Addon:RefreshUnitDragOverlays()
  self.unitHosts = self.unitHosts or {}
  local editable = self.editMode == true
  for _, spec in ipairs(HOSTS) do
    local frame = hostFrame(spec)
    if frame then
      local host = self.unitHosts[spec.id]
      if not host then
        host = { id = spec.id, overlay = createOverlay(frame, spec) }
        self.unitHosts[spec.id] = host
      end
      host.frame = frame
      local overlay = host.overlay
      if overlay then
        overlay.host = frame
        if spec.id == "stance" then
          placeStanceOverlay(overlay, frame)
        elseif spec.visual then
          overlay:SetAllPoints(spec.visual() or frame)
        else
          placeVisualOverlay(overlay, frame, spec.id, spec.scalable)
        end
        local show = editable
        if (spec.id == "stance" or spec.id == "remind" or spec.id == "blessings")
          and frame.IsShown and not frame:IsShown() then
          show = false
        end
        overlay:EnableMouse(show)
        overlay:SetShown(show)
        if overlay.resizeGrip then
          overlay.resizeGrip:EnableMouse(show)
          overlay.resizeGrip:SetShown(show)
          if overlay.resizeGrip.SetFrameLevel then
            overlay.resizeGrip:SetFrameLevel((overlay.GetFrameLevel and overlay:GetFrameLevel() or 200) + 5)
          end
        end
      end
      if frame.SetMovable then
        frame:SetMovable(editable)
      end
    end
  end
end
