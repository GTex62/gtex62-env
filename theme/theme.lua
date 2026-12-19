-- gtex62-env Conky Theme

----------------------------------------------------------------
-- Shared Theme Core
----------------------------------------------------------------
local theme = {}
local HOME = os.getenv("HOME") or ""
local CORE_DIR = os.getenv("GTEX62_CORE_DIR")
    or os.getenv("GTEX62_CONKY_ENGINE_DIR")
    or (HOME .. "/.config/conky/gtex62-core")
local SUITE_DIR = os.getenv("CONKY_SUITE_DIR") or (HOME .. "/.config/conky/gtex62-env")
local palette_catalog = dofile(SUITE_DIR .. "/theme/palettes.lua")

local function load_engine_runtime()
  local ok, runtime = pcall(dofile, CORE_DIR .. "/lua/runtime/window.lua")
  if ok and type(runtime) == "table" then
    return runtime
  end
  return nil
end

local engine_runtime = load_engine_runtime()

-- Monitor selection (0 = primary, 1 = secondary).
theme.monitor_head = 0

-- Palette (own catalog — env override mirrors OSA's CONKY_OSA_PALETTE pattern)
theme.default_palette = palette_catalog.default or "amber"
theme.active_palette = os.getenv("CONKY_ENV_PALETTE") or theme.default_palette
theme.palettes = palette_catalog.palettes or {}

theme.palette = theme.palettes[theme.active_palette] or theme.palettes[theme.default_palette]
theme.resolved_palette = theme.palette == theme.palettes[theme.active_palette]
    and theme.active_palette
    or theme.default_palette

theme.colors = {
  bg = theme.palette.bg,
  fg = theme.palette.fg,
  ink = theme.palette.ink,
}

theme.roles = {
  background = theme.colors.bg,
  foreground = theme.colors.fg,
  fill = theme.colors.fg,
  inverse_text = theme.colors.ink,
}

theme.strokes = {
  line = 1,
  frame = 8,
  frame_alpha = 0.99,
}

----------------------------------------------------------------
-- Theme FX
----------------------------------------------------------------
theme.frame_shadow = {
  enabled = true,
  color = { 0.0, 0.0, 0.0 },
  alpha_scale = 1.25,
  sides = { 1, 1, 1, 1 },                -- top, right, bottom, left
  side_alpha = { 1.0, 0.45, 0.45, 1.0 }, -- top, right, bottom, left
  bands = {
    { offset = 8.0,  width = 8.0, alpha = 0.40 },
    { offset = 10.0, width = 8.0, alpha = 0.30 },
    { offset = 12.0, width = 8.0, alpha = 0.20 },
    { offset = 16.0, width = 8.0, alpha = 0.10 },
  },
}

theme.frame_lights = {
  enabled = "auto",
  auto_bg_threshold = 0.70,
  color_mode = "auto",
  color_lift = 0.16,
  color_warmth = { 0.06, 0.03, 0.00 },
  radius_scale = 1.0,
  radius_y_scale = 1.0,
  alpha_scale = 1.0,
  top_frame_y_offset = 18,
  -- 3 fixtures at OSA's/SitRep's 290px gap, sized for the 1080px frame
  -- (SitRep: 2 across 752px; OSA: 6 across ~1730px). Each fixture reuses
  -- OSA's exact 6-layer glow stack below unchanged (same lit-panel
  -- look/identity across suites), only the count differs.
  light_count = 3,
  light_gap = 290,
  lights = {
    {
      x = "center",
      y = 10,
      radius = 11.451,
      radius_y = 6.972,
      color = { 1.0, 0.90, 0.90 },
      alpha = 0.7,
    },
    {
      x = "center",
      y = 22,
      radius = 22.37,
      radius_y = 7.465,
      color = { 1.0, 0.89, 0.86 },
      alpha = 0.12,
    },
    {
      x = "center",
      y = 24,
      radius = 20.248,
      radius_y = 9.704,
      color = { 1.0, 0.88, 0.82 },
      alpha = 0.22,
    },
    {
      x = "center",
      y = 26,
      radius = 28.087,
      radius_y = 12.69,
      color = { 1.0, 0.86, 0.78 },
      alpha = 0.20,
    },
    {
      x = "center",
      y = 28,
      radius = 39.192,
      radius_y = 16.423,
      color = { 1.0, 0.84, 0.74 },
      alpha = 0.16,
    },
    {
      x = "center",
      y = "top_frame",
      radius = 53.561,
      radius_y = 30.902,
      color = { 1.0, 0.82, 0.70 },
      alpha = 0.3,
    },
  },
}

----------------------------------------------------------------
-- Fonts
----------------------------------------------------------------
theme.fonts = {
  title = "Eurostile LT Std",
  data = "GTex62 OSA",
}

theme.text = {
  panel_title_pt = 21,
  body_pt = 18,
  body_sm_pt = 16,
  body_xs_pt = 14,
  micro_pt = 12,
}

theme.spacing = {
  grid = 8,
  title_pad_x = 32,
  title_clearance = 8,
  box_title_x = 20,
}

----------------------------------------------------------------
-- Header
----------------------------------------------------------------
-- Three lines under the ENV title (DATA, SRC, ADVISOR) with the date and time right-aligned on the first. Offsets are
-- from the panel's own x/y; y is the first line's vertical center.
theme.header = {
  x = 46,       -- as OSA's status lines
  y = 30,
  line_h = 22,  -- as OSA's status lines
  right_pad = 32,
  font_pt = 18, -- as OSA's status lines (theme.text.body_pt)
  -- The text after "ADVISOR //" scrolls left when it is longer than `chars` characters; the label stays put. The
  -- scroll rests at the start and at the end for pause_sec, then jumps back. Conky redraws once a second, so it moves
  -- `speed` whole characters per second. `chars_expanded` replaces `chars` in expanded mode, where the CLEAN AIR meter
  -- leaves less room.
  marquee = {
    chars = 50,
    chars_expanded = 32,
    speed = 2,
    pause_sec = 3,
  },
  -- Expanded mode only: the CLEAN AIR meter, a horizontal line centered over the ATMOS box. The header lines on the left
  -- stop `gap` short of its left end. y values are from the panel's top.
  meter = {
    title = "CLEAN AIR",
    inside = "INSIDE",
    outside = "OUTSIDE",
    value = "PM %d", -- each side's PM sub-index, at its own end (a comparison of PM readings, not an official AQI)
    none = "---",
    width = 480,
    gap = 16,
    title_y = 20,
    value_y = 30,
    line_y = 41,
    tick_h = 20,
    label_y = 52,
    pt = 14,
    marker = 8,
  },
}

----------------------------------------------------------------
-- ATMOS box: sparklines, strips, time bar
----------------------------------------------------------------
-- A table inset from the box by a gutter (pad_x at the sides, top at the top and bottom): METRIC | DATA | VALUE.
-- Coordinates relative to the atmos box. col_widths must add up to the box width minus 2 * pad_x.
theme.atmos = {
  top = 16,        -- gutter above the header bar and below the time bar
  pad_x = 16,      -- gutter left and right
  header_h = 16,   -- as OSA's table headers
  col_widths = { 88, 480, 88 },
  row_h = 56,      -- one sparkline row
  plot_pad_x = 16, -- inside the DATA column
  plot_pad_y = 6,  -- inside a row
  marker = 8,      -- square on the newest indoor reading
  event_tick = 20,
  dash = { 4, 2 }, -- outdoor
  dot = { 1, 3 },  -- advisor trigger
  hatch = 6,       -- spacing of the no-data hatching
  tail_bins = 2,   -- hatch only when this many newest 5-minute bins are missing
  header_pt = 16,
  label_pt = 18,
  unit_pt = 14,
  value_pt = 18,
  range_pt = 14,
  -- Fixed vertical scales; readings outside them sit on the edge. `trigger` names a key of history.json "triggers" (the
  -- advisor's own levels); `outdoor` draws the outdoor line and shows indoor/outdoor; `range` shows the 24 h low-high.
  -- The TEMP and DEW scales are always Fahrenheit; their unit label and numbers follow the weather profile's units.
  rows = {
    { key = "co2_ppm",     label = "CO2",   unit = "PPM",   lo = 300, hi = 1200,    trigger = "co2_ppm",   range = true },
    { key = "voc_index",   label = "VOC",   unit = "INDEX", lo = 0,   hi = 400,     trigger = "voc_index", range = true },
    { key = "nox_index",   label = "NOX",   lo = 0,         hi = 20 },
    { key = "pm25_ugm3",   label = "PM2.5", unit = "UG/M3", lo = 0,   hi = 20,      trigger = "pm25_ugm3", range = true, outdoor = true },
    { key = "temp_f",      label = "TEMP",  lo = 20,        hi = 100, range = true, outdoor = true },
    { key = "dew_point_f", label = "DEW",   lo = 10,        hi = 80,  range = true, outdoor = true },
  },
  strips = {
    top = 4,
    pitch = 16,
    bar_h = 6, -- as OSA's pollen bars
    label_pt = 14,
    items = { { key = "win", label = "WIN" }, { key = "hum", label = "HUM" }, { key = "htr", label = "HTR" },
      { key = "hvac", label = "HVAC" } },
  },
  time = {
    h = 24,
    tick_h = 5,
    tick_hours = 3,
    label_hours = 6,
    font_pt = 14,
  },
}

----------------------------------------------------------------
-- AIR box (expanded mode): AQI and SOLAR bars beside four tables
----------------------------------------------------------------
-- The look of OSA's ATMOS meters, in a box as wide as OSA's. Coordinates are relative to the AIR box, inset by a gutter
-- (top and pad_x). The tables stack with a gap between them and the two bar meters sit beside them: AQI spans the first
-- two tables, SOLAR the last two. 6 + 3 + 5 + 4 rows of 20 px, four 16 px headers and three 8 px gaps fill the box.
theme.air = {
  top = 16,
  pad_x = 16,
  header_h = 16,  -- as OSA's table headers
  header_gap = 2, -- between header cells
  header_pt = 16,
  row_h = 20,
  row_pt = 14,
  table_gap = 8,
  meter_w = 68,
  meter_gap = 8,
  -- widths of the table's columns; the first takes what is left
  col_widths = { src = 36, v = 64, t1 = 52, t24 = 52, hi = 56, lo = 56 },
  trend_stale_sec = 5400, -- the outdoor 1H, 24H, HI and LO columns blank out when the air provider's trend is older (as OSA)
  headers = { "METRIC", "SRC", "(V)", "1H", "24H", "HI", "LO" },
  -- what the first column of each table is called, so its rows need only the short name: particles, indoor air quality
  -- (CO2, VOC, NOX) and the outdoor gases
  names = { "PM", "IAQ", "GAS" },
  meter = {
    value_y = 34, -- the two values, from the meter's top
    value_pt = 14,
    value_spread = 22,
    bar_w = 8,
    bar_gap = 16,
    footer_h = 16,
    footer_gap = 2,
    marks = { short = 5, medium = 8, long = 11 },
  },
  pollen = { title = "POLLEN // SEASONAL", label_w = 56, bar_h = 6, bar_max = 100 },
}

----------------------------------------------------------------
-- WATCH LOG box (table and key)
----------------------------------------------------------------
theme.watch = {
  rows = 8,                                          -- table rows; with more events the last one becomes "+N MORE"
  skip = { windows = true, hum = true, htr = true }, -- no rows for these: their strips already show them
  content_x = 16,
  content_y = 16,
  header_h = 16, -- as OSA's table headers
  row_h = 20,
  col_widths = { 52, 68, 68, 68 },
  -- the table's lines (the header and the KEY are unaffected):
  --   "all"      border, a rule between rows and a rule between columns
  --   "rows"     border and the rules between rows
  --   "columns"  border and the rules between columns
  --   "border"   the outer border only
  --   "none"     no lines
  lines = "none",
  header_pt = 16,
  row_pt = 14,
  key_gap = 16,
  key_h = 16,
  key_line_h = 16,
  key_pt = 14,
  sample_x = 8,
  sample_w = 32,
  headers = { "TIME", "METRIC", "EVENT", "VALUE" },
  more = "+%d MORE",
  calm = "NO SIGNIFICANT CHANGES",
  no_data = "NO HISTORY",
  metrics = {
    co2_ppm = "CO2",
    voc_index = "VOC",
    nox_index = "NOX",
    pm25_ugm3 = "PM 2.5",
    temp_f = "TEMP",
    dew_point_f = "DEW",
    windows = "WINDOWS",
    hum = "HUMID",
    htr = "HEATER",
    indoor = "INDOOR",
    outdoor = "OUTDOOR",
  },
  events = {
    spike = "SPIKE",
    step_up = "STEP UP",
    step_dn = "STEP DN",
    flat = "FLAT",
    gap = "GAP",
    filled = "FILLED",
    opened = "OPENED",
    closed = "CLOSED",
    on = "ON",
    off = "OFF",
    tagged = "TAGGED",
  },
  key = {
    title = "KEY",
    indoor = "- INDOOR",
    outdoor = "- OUTDOOR",
    trigger = "- ADVISOR TRIGGER",
    event = "- EVENT (SEE LOG)",
    legend = "NOW = IN/OUT  24H = IN LO-HI",
  },
}

----------------------------------------------------------------
-- REMARKS box
----------------------------------------------------------------
theme.remarks = {
  content_x = 16,
  content_y = 24, -- first line's vertical center
  line_h = 18,
  font_pt = 14,
  bullet = "- ",           -- starts each remark; the lines a wrap adds are indented under its text
  scroll_interval_sec = 5, -- more lines than fit: step to the next remark this often, wrapping (as Doctor's DCM)
  words = {
    rh_low = "RH UNDER %d%% FOR %d H",
    dp_low = "DP UNDER %d%s FOR %d H",   -- the unit follows the temperature unit
    pm_mean = "PM2.5 24H AVG %.1f OVER %d",
    aq_forecast = "AIRNOW %s: %s %s",
    action_day = "ACTION DAY",
    today = "TODAY",
    tomorrow = "TMRW",
    nws = "NWS %s",
    rain = "RAIN WITHIN %d MIN",
    wind = "WIND %s/%02d",
    high7d = "7D HIGH // %s %s // %s",
    hvac_circ = "HVAC IN CIRCULATION MODE",
    pm25_ugm3 = "PM2.5",
    voc_index = "VOC",
    co2_ppm = "CO2",
  },
}

----------------------------------------------------------------
-- Data
----------------------------------------------------------------
theme.data = {
  stale_sec = 180,      -- AirGradient reading older than this: AG STALE, no current values
  air_stale_sec = 7200, -- as OSA's DATA line
}

----------------------------------------------------------------
-- Footer
----------------------------------------------------------------
-- Chassis-level version line, built live from core.toml and suite.toml.
theme.footer = {
  bottom_inset = 30,
  font_pt = 10,
}

function theme.session_text_scale()
  if engine_runtime and engine_runtime.session_text_scale then
    return engine_runtime.session_text_scale()
  end
  return 1.0
end

function theme.window_size(frame)
  if engine_runtime and engine_runtime.window_size then
    return engine_runtime.window_size(frame)
  end
  frame = frame or {}
  local scale = theme.session_text_scale()
  return {
    width = math.floor(((frame.width or 900) / scale) + 0.5),
    height = math.floor(((frame.height or 1200) / scale) + 0.5),
  }
end

function theme.core_dir()
  return CORE_DIR
end

function theme.engine_dir()
  return CORE_DIR
end

function theme.using_engine_runtime()
  return engine_runtime ~= nil
end

return theme
