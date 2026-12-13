local layout = {}

-- Two modes, set here and applied on restart (like scale):
--   "standard"  today's widget: ATMOS, WATCH LOG and REMARKS in a 1080 frame.
--   "expanded"  an AIR box is added left of ATMOS and the other boxes shift right by its width plus a gap; the frame
--               grows to 1584 and the CLEAN AIR meter appears in the header.
layout.mode = "standard"

local AIR_WIDTH, AIR_GAP = 488, 16
local expanded = layout.mode == "expanded"

-- How far the existing boxes move right in expanded mode: the AIR box plus the gap (504).
layout.air = { width = AIR_WIDTH, gap = AIR_GAP, shift = AIR_WIDTH + AIR_GAP }
layout.expanded = expanded

-- Conky window placement, one entry per mode, so switching `layout.mode` needs no other edit. The expanded widget is
-- wider and, centered, may reach a neighbouring widget on some monitors: set its alignment and gap_x for your screen.
layout.placement = {
  standard = { alignment = "middle_middle", gap_x = 10, gap_y = 0 },
  expanded = { alignment = "middle_middle", gap_x = 10, gap_y = 0 },
}

-- ENV is authored in one coordinate space on the 8px grid, like the other suites. The standard frame is 1080 wide like
-- Doctor (28px gutters around a 1024 panel); height = 40 + panel 600 + 40 + 8 for the footer. Expanded adds the shift.
layout.frame = {
  x = 0,
  y = 0,
  width = 1080 + (expanded and layout.air.shift or 0),
  height = 688,
}

-- Frame light fixtures: the theme's count is sized for 1080; the wider frame gets more, at the same spacing.
layout.light_count = expanded and 5 or nil

-- scale_mode: "manual" uses layout.scale directly.
-- scale_mode: "auto" computes scale from CONKY_SCREEN_W/H vs frame dimensions.
-- Frame dimensions are the base (scale=1.0) coordinate space.
layout.scale_mode = "manual"
layout.scale = 1.00 -- scale change requires restart

-- Single panel, one column.
layout.columns = {
  main = { x = 28, width = 1024 + (expanded and layout.air.shift or 0) },
}

layout.rows = {
  top = 40,
  gap = 24,
}

-- scaled_frame: pre-computed for Conky window sizing at conf load time.
-- In auto mode this reads CONKY_SCREEN_W/H; export them before launching Conky.
local function _compute_scale()
  if layout.scale_mode == "auto" then
    local w = tonumber(os.getenv("CONKY_SCREEN_W"))
    local h = tonumber(os.getenv("CONKY_SCREEN_H"))
    local bw = layout.frame.width
    local bh = layout.frame.height
    if w and h and bw > 0 and bh > 0 then
      return math.min(w / bw, h / bh)
    end
  end
  return tonumber(layout.scale) or 1.0
end

local _s = _compute_scale()
layout.scaled_frame = {
  x      = math.floor(layout.frame.x * _s + 0.5),
  y      = math.floor(layout.frame.y * _s + 0.5),
  width  = math.floor(layout.frame.width * _s + 0.5),
  height = math.floor(layout.frame.height * _s + 0.5),
}

return layout
