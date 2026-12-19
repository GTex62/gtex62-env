---@diagnostic disable: undefined-global
-- Chassis drawing (background, frame shadow/lights FX, panel box + title, footer) plus the ENV header, the AIR box and
-- CLEAN AIR meter (expanded mode) and the ATMOS, WATCH LOG and REMARKS content. Each box reads a ready-to-draw view model from lua/suite/env.lua; this file only lays out
-- what it is handed. The chassis part mirrors gtex62-doctor/lua/ui/frame.lua (itself a mirror of OSA's).

local M = {}
local HOME = os.getenv("HOME") or ""
local SUITE_DIR = os.getenv("CONKY_SUITE_DIR") or (HOME .. "/.config/conky/gtex62-env")
local RUNTIME_ROOT = os.getenv("GTEX62_CONFIG_DIR") or os.getenv("GTEX62_CONKY_CONFIG_DIR") or (HOME .. "/.config/gtex62-core")

local FOOTER_VERSION_CACHE = {
  tick = nil,
  label = nil,
}

local function read_file(path)
  local f = io.open(path, "r")
  if not f then return nil end
  local s = f:read("*a")
  f:close()
  return s
end

-- Reads a single top-level `key = value` out of a TOML file (no section
-- handling needed here — version = "..." lives above any [section] in
-- both core.toml and suite.toml). Mirrors gtex62-osa/lua/ui/frame.lua's
-- simple_toml_value().
local function simple_toml_value(path, key)
  local s = read_file(path)
  if not s then return nil end

  for line in s:gmatch("[^\r\n]+") do
    line = line:gsub("#.*$", ""):gsub("^%s+", ""):gsub("%s+$", "")
    local parsed_key, value = line:match("^([%w_%-]+)%s*=%s*(.+)$")
    if parsed_key == key then
      return value:gsub('^"', ""):gsub('"$', "")
    end
  end

  return nil
end

-- Builds the chassis footer's version-identity string from the real
-- CORE and ENV versions, cached per-tick (os.time()) since draw_chassis_footer
-- runs every conky refresh. CORE comes from the deployed runtime's
-- core.toml (RUNTIME_ROOT), not this repo — gtex62-core has no in-repo
-- version file, only the runtime copy written by
-- gtex62-core-bootstrap-runtime. ENV comes from this repo's own
-- suite.toml. Mirrors gtex62-osa/lua/ui/frame.lua's version_identity_label().
local function version_identity_label()
  local tick = os.time()
  if FOOTER_VERSION_CACHE.tick == tick and FOOTER_VERSION_CACHE.label then
    return FOOTER_VERSION_CACHE.label
  end

  local core_version = simple_toml_value(RUNTIME_ROOT .. "/core.toml", "version")
    or simple_toml_value(RUNTIME_ROOT .. "/engine.toml", "version")
    or "UNKNOWN"
  local suite_version = simple_toml_value(SUITE_DIR .. "/suite.toml", "version")
    or simple_toml_value(RUNTIME_ROOT .. "/suites/env.toml", "version")
    or "UNKNOWN"

  FOOTER_VERSION_CACHE.tick = tick
  FOOTER_VERSION_CACHE.label = string.format(
    "CORE %s // ENV %s",
    string.upper(core_version),
    string.upper(suite_version)
  )

  return FOOTER_VERSION_CACHE.label
end

local function set_rgb(cr, color)
  cairo_set_source_rgb(cr, color[1], color[2], color[3])
end

local function set_rgba(cr, color, alpha)
  cairo_set_source_rgba(cr, color[1], color[2], color[3], alpha)
end

local function draw_rect(cr, x, y, w, h, line_width, color)
  cairo_set_line_width(cr, line_width)
  set_rgb(cr, color)
  cairo_rectangle(cr, x + 0.5, y + 0.5, w - 1, h - 1)
  cairo_stroke(cr)
end

local function fill_rect(cr, x, y, w, h, color)
  set_rgb(cr, color)
  cairo_rectangle(cr, x, y, w, h)
  cairo_fill(cr)
end

-- Same "-TITLE-" text-metrics convention as draw_inline_title, but plain
-- (no bg cutout) and centered on (x, y) — used for table cell content.
local function draw_text_center_mid(cr, x, y, text, font_face, font_pt, color, weight)
  if not text or text == "" then return end
  set_rgb(cr, color)
  cairo_select_font_face(cr, font_face, CAIRO_FONT_SLANT_NORMAL, weight or CAIRO_FONT_WEIGHT_NORMAL)
  cairo_set_font_size(cr, font_pt)
  local ext = cairo_text_extents_t:create()
  cairo_text_extents(cr, text, ext)
  cairo_move_to(cr, x - (ext.width / 2 + ext.x_bearing), y + (ext.height / 2))
  cairo_show_text(cr, text)
end

local function draw_vline(cr, x, y0, y1, line_width, color)
  cairo_set_line_width(cr, line_width)
  set_rgb(cr, color)
  cairo_move_to(cr, x + 0.5, y0)
  cairo_line_to(cr, x + 0.5, y1)
  cairo_stroke(cr)
end

local function draw_hline(cr, x0, x1, y, line_width, color)
  cairo_set_line_width(cr, line_width)
  set_rgb(cr, color)
  cairo_move_to(cr, x0, y + 0.5)
  cairo_line_to(cr, x1, y + 0.5)
  cairo_stroke(cr)
end

-- Vertically-centered-on-y left-aligned text — same text-metrics
-- convention as draw_text_center_mid, anchored left instead of center.
local function draw_text_left_mid(cr, x, y, text, font_face, font_pt, color, weight)
  if not text or text == "" then return end
  set_rgb(cr, color)
  cairo_select_font_face(cr, font_face, CAIRO_FONT_SLANT_NORMAL, weight or CAIRO_FONT_WEIGHT_NORMAL)
  cairo_set_font_size(cr, font_pt)
  local ext = cairo_text_extents_t:create()
  cairo_text_extents(cr, text, ext)
  cairo_move_to(cr, x, y + (ext.height / 2))
  cairo_show_text(cr, text)
end

-- Vertically-centered-on-y right-aligned text.
local function draw_text_right_mid(cr, x, y, text, font_face, font_pt, color, weight)
  if not text or text == "" then return end
  set_rgb(cr, color)
  cairo_select_font_face(cr, font_face, CAIRO_FONT_SLANT_NORMAL, weight or CAIRO_FONT_WEIGHT_NORMAL)
  cairo_set_font_size(cr, font_pt)
  local ext = cairo_text_extents_t:create()
  cairo_text_extents(cr, text, ext)
  cairo_move_to(cr, x - (ext.width + ext.x_bearing), y + (ext.height / 2))
  cairo_show_text(cr, text)
end

-- Rendered width of `text`, for fitting text into a cell.
local function text_width(cr, text, font_face, font_pt)
  cairo_select_font_face(cr, font_face, CAIRO_FONT_SLANT_NORMAL, CAIRO_FONT_WEIGHT_NORMAL)
  cairo_set_font_size(cr, font_pt)
  local ext = cairo_text_extents_t:create()
  cairo_text_extents(cr, text, ext)
  return ext.x_advance
end

-- Trims `text` from the end (with "..") until it fits `max_w`.
local function fit_text(cr, text, font_face, font_pt, max_w)
  if not text or text == "" or text_width(cr, text, font_face, font_pt) <= max_w then return text end
  local s = text
  while #s > 1 do
    s = s:sub(1, -2)
    if text_width(cr, s .. "..", font_face, font_pt) <= max_w then return s .. ".." end
  end
  return s
end

-- Even-odd-fill hollow rectangle, exact stroke width regardless of line
-- position (unlike draw_rect's centered cairo_stroke). Used for the outer
-- chassis border, same technique as OSA's frame.lua.
local function draw_frame_rect(cr, x, y, w, h, line_width, color, alpha)
  local stroke = tonumber(line_width) or 1
  local inner_w = math.max(0, w - (stroke * 2))
  local inner_h = math.max(0, h - (stroke * 2))
  set_rgba(cr, color, tonumber(alpha) or 1.0)
  cairo_save(cr)
  cairo_new_path(cr)
  cairo_rectangle(cr, x, y, w, h)
  cairo_rectangle(cr, x + stroke, y + stroke, inner_w, inner_h)
  cairo_set_fill_rule(cr, CAIRO_FILL_RULE_EVEN_ODD)
  cairo_fill(cr)
  cairo_restore(cr)
end

local function resolve_scale(layout)
  local mode = layout and layout.scale_mode or "manual"
  if mode == "auto" then
    local w = tonumber(os.getenv("CONKY_SCREEN_W"))
    local h = tonumber(os.getenv("CONKY_SCREEN_H"))
    local bw = layout.frame and tonumber(layout.frame.width)
    local bh = layout.frame and tonumber(layout.frame.height)
    if w and h and bw and bh and bw > 0 and bh > 0 then
      return math.min(w / bw, h / bh)
    end
  end
  return tonumber(layout and layout.scale) or 1.0
end

local function panel_col_x(panel, layout)
  local cols = layout and layout.columns
  local col = panel and panel.column
  if col and cols and cols[col] then
    return tonumber(cols[col].x) or (tonumber(panel.x) or 0)
  end
  return tonumber(panel.x) or 0
end

local function resolve_panels(panels_tbl, layout)
  local resolved = {}
  for name, panel in pairs(panels_tbl) do
    if type(panel) == "table" then
      local rp = {}
      for k, v in pairs(panel) do rp[k] = v end
      rp.x = panel_col_x(panel, layout)
      resolved[name] = rp
    else
      resolved[name] = panel
    end
  end
  return resolved
end

local function clamp01(value)
  return math.max(0, math.min(1, tonumber(value) or 0))
end

local function color_luma(color)
  color = color or { 0, 0, 0 }
  return ((tonumber(color[1]) or 0) * 0.2126)
      + ((tonumber(color[2]) or 0) * 0.7152)
      + ((tonumber(color[3]) or 0) * 0.0722)
end

local function draw_soft_circle(cr, cx, cy, radius_x, radius_y, color, alpha)
  alpha = tonumber(alpha) or 1.0
  radius_y = tonumber(radius_y) or radius_x

  if cairo_pattern_create_radial and cairo_pattern_add_color_stop_rgba and cairo_set_source and cairo_pattern_destroy then
    local pattern = cairo_pattern_create_radial(cx, cy, 0, cx, cy, radius_x)
    cairo_pattern_add_color_stop_rgba(pattern, 0.00, color[1], color[2], color[3], alpha)
    cairo_pattern_add_color_stop_rgba(pattern, 0.68, color[1], color[2], color[3], alpha * 0.82)
    cairo_pattern_add_color_stop_rgba(pattern, 1.00, color[1], color[2], color[3], alpha * 0.20)
    cairo_save(cr)
    cairo_translate(cr, cx, cy)
    cairo_scale(cr, 1, radius_y / radius_x)
    cairo_translate(cr, -cx, -cy)
    cairo_set_source(cr, pattern)
    cairo_arc(cr, cx, cy, radius_x, 0, 2 * math.pi)
    cairo_fill(cr)
    cairo_restore(cr)
    cairo_pattern_destroy(pattern)
    return
  end

  cairo_save(cr)
  cairo_translate(cr, cx, cy)
  cairo_scale(cr, 1, radius_y / radius_x)
  cairo_translate(cr, -cx, -cy)
  set_rgba(cr, color, alpha)
  cairo_arc(cr, cx, cy, radius_x, 0, 2 * math.pi)
  cairo_fill(cr)
  cairo_restore(cr)
end

local function frame_lights_enabled(cfg, theme)
  local enabled = cfg.enabled
  if enabled == nil or enabled == true or enabled == "on" or enabled == "true" then
    return true
  end
  if enabled == false or enabled == "off" or enabled == "false" then
    return false
  end

  local threshold = tonumber(cfg.auto_bg_threshold) or 0.70
  return color_luma(theme.colors and theme.colors.bg) >= threshold
end

local function frame_light_color(cfg, theme, fallback)
  if cfg.color_mode ~= "auto" then
    return fallback
  end

  local bg = (theme.colors and theme.colors.bg) or { 0, 0, 0 }
  local lift = tonumber(cfg.color_lift) or 0
  local warmth = cfg.color_warmth or {}
  return {
    clamp01((bg[1] or 0) + lift + (tonumber(warmth[1]) or 0)),
    clamp01((bg[2] or 0) + lift + (tonumber(warmth[2]) or 0)),
    clamp01((bg[3] or 0) + lift + (tonumber(warmth[3]) or 0)),
  }
end

local function draw_frame_lights(cr, frame, theme, light_count_override)
  local cfg = theme.frame_lights or {}
  if not frame_lights_enabled(cfg, theme) then
    return
  end

  local lights = cfg.lights or {}
  if #lights == 0 then
    return
  end

  local stroke = tonumber(theme.strokes and (theme.strokes.frame or theme.strokes.line)) or 1
  local top_frame_y_offset = tonumber(cfg.top_frame_y_offset) or 0
  local light_count = math.max(1, math.floor(tonumber(light_count_override) or tonumber(cfg.light_count) or 1))
  local light_gap = tonumber(cfg.light_gap) or 0
  local radius_scale = tonumber(cfg.radius_scale) or 1
  local radius_y_scale = tonumber(cfg.radius_y_scale) or 1
  local alpha_scale = tonumber(cfg.alpha_scale) or 1
  local row_center_x = frame.x + (frame.width / 2)

  cairo_save(cr)
  cairo_rectangle(cr, frame.x + stroke, frame.y + stroke, math.max(0, frame.width - (stroke * 2)),
    math.max(0, frame.height - (stroke * 2)))
  cairo_clip(cr)

  for _, light in ipairs(lights) do
    local radius = (tonumber(light.radius) or 20) * radius_scale
    local radius_y = (tonumber(light.radius_y) or radius) * radius_y_scale
    local alpha = clamp01((tonumber(light.alpha) or 1) * alpha_scale)
    local color = frame_light_color(cfg, theme, light.color or { 1.0, 0.72, 0.28 })
    local cy = light.y == "top_frame" and (frame.y + stroke + top_frame_y_offset) or
    (frame.y + (tonumber(light.y) or stroke))
    if light.x == "center" then
      for light_index = 1, light_count do
        local cx = row_center_x + ((light_index - ((light_count + 1) / 2)) * light_gap)
        draw_soft_circle(cr, cx, cy, radius, radius_y, color, alpha)
      end
    else
      local cx = frame.x + (tonumber(light.x) or 0)
      draw_soft_circle(cr, cx, cy, radius, radius_y, color, alpha)
    end
  end

  cairo_restore(cr)
end

local function side_enabled(sides, index)
  if type(sides) ~= "table" or sides[index] == nil then
    return true
  end
  return sides[index] == true or sides[index] == 1 or sides[index] == "1" or sides[index] == "on" or
  sides[index] == "true"
end

local function side_alpha(side_alpha_values, index)
  if type(side_alpha_values) ~= "table" or side_alpha_values[index] == nil then
    return 1.0
  end
  return clamp01(side_alpha_values[index])
end

local function draw_frame_shadow(cr, frame, theme)
  local cfg = theme.frame_shadow or {}
  if cfg.enabled == false then
    return
  end

  local color = cfg.color or { 0.0, 0.0, 0.0 }
  local alpha_scale = tonumber(cfg.alpha_scale) or 1
  local sides = cfg.sides or {}
  local side_alpha_values = cfg.side_alpha or {}
  local bands = cfg.bands or {}
  if #bands == 0 then
    return
  end

  local x = frame.x
  local y = frame.y
  local w = frame.width
  local h = frame.height
  local draw_top = side_enabled(sides, 1)
  local draw_right = side_enabled(sides, 2)
  local draw_bottom = side_enabled(sides, 3)
  local draw_left = side_enabled(sides, 4)
  local top_alpha = side_alpha(side_alpha_values, 1)
  local right_alpha = side_alpha(side_alpha_values, 2)
  local bottom_alpha = side_alpha(side_alpha_values, 3)
  local left_alpha = side_alpha(side_alpha_values, 4)

  if not (draw_top or draw_right or draw_bottom or draw_left) then
    return
  end

  cairo_save(cr)
  cairo_rectangle(cr, x, y, w, h)
  cairo_clip(cr)

  for _, band in ipairs(bands) do
    local offset = tonumber(band.offset) or 0
    local width = tonumber(band.width) or 1
    local alpha = clamp01((tonumber(band.alpha) or 0) * alpha_scale)
    if width > 0 and alpha > 0 then
      local outer = math.max(0, offset - (width / 2))
      local inner = math.max(outer, offset + (width / 2))
      local outer_w = math.max(0, w - (outer * 2))
      local outer_h = math.max(0, h - (outer * 2))
      local thickness = math.max(0, inner - outer)
      local vertical_y = y + outer + (draw_top and thickness or 0)
      local vertical_h = math.max(0, outer_h - (draw_top and thickness or 0) - (draw_bottom and thickness or 0))

      if draw_top then
        set_rgba(cr, color, alpha * top_alpha)
        cairo_new_path(cr)
        cairo_rectangle(cr, x + outer, y + outer, outer_w, thickness)
        cairo_fill(cr)
      end
      if draw_bottom then
        set_rgba(cr, color, alpha * bottom_alpha)
        cairo_new_path(cr)
        cairo_rectangle(cr, x + outer, y + h - inner, outer_w, thickness)
        cairo_fill(cr)
      end
      if draw_left then
        set_rgba(cr, color, alpha * left_alpha)
        cairo_new_path(cr)
        cairo_rectangle(cr, x + outer, vertical_y, thickness, vertical_h)
        cairo_fill(cr)
      end
      if draw_right then
        set_rgba(cr, color, alpha * right_alpha)
        cairo_new_path(cr)
        cairo_rectangle(cr, x + w - inner, vertical_y, thickness, vertical_h)
        cairo_fill(cr)
      end
    end
  end

  cairo_restore(cr)
end

-- Masks the border stroke behind (x,y) with a bg-colored patch and draws
-- `title` inline on top of it, same "-TITLE-" cutout convention for both
-- panel titles and box titles — only the font size and x/y anchor differ.
local function draw_inline_title(cr, x, y, title, theme, font_pt)
  if not title or title == "" then return end

  local title_font = theme.fonts.title
  local clearance = theme.spacing.title_clearance

  cairo_select_font_face(cr, title_font, CAIRO_FONT_SLANT_NORMAL, CAIRO_FONT_WEIGHT_BOLD)
  cairo_set_font_size(cr, font_pt)

  local ext = cairo_text_extents_t:create()
  cairo_text_extents(cr, title, ext)

  set_rgb(cr, theme.colors.bg)
  cairo_rectangle(cr, x - clearance, y - (font_pt * 0.55), ext.width + clearance * 2, font_pt + clearance)
  cairo_fill(cr)

  set_rgb(cr, theme.colors.fg)
  cairo_move_to(cr, x, y + (font_pt * 0.35))
  cairo_show_text(cr, title)
end

local function draw_panel_title(cr, panel, theme)
  local pad_x = theme.spacing.title_pad_x
  draw_inline_title(cr, panel.x + pad_x, panel.y, panel.title, theme, theme.text.panel_title_pt)
end

-- Box border + inline title only — no data/table content. A box with
-- `border = false` (e.g. the header block, which has no border of its own
-- in the previz) skips the rectangle; a box with no `title` skips the label.
local function draw_panel_boxes(cr, panel, theme)
  local boxes = panel.boxes
  if type(boxes) ~= "table" then return end

  local pad_x = theme.spacing.box_title_x or theme.spacing.title_pad_x

  for _, box in pairs(boxes) do
    local box_x = panel.x + box.x
    local box_y = panel.y + box.y
    if box.border ~= false then
      draw_rect(cr, box_x, box_y, box.width, box.height, theme.strokes.line, theme.colors.fg)
    end
    draw_inline_title(cr, box_x + pad_x, box_y, box.title, theme, theme.text.body_sm_pt)
  end
end

-- Runs a suite-module view-model function; nil when it errors or returns
-- a non-table, so a data problem blanks one box instead of the widget.
local function panel_data(mod, fn_name, theme)
  if not mod or type(mod[fn_name]) ~= "function" then return nil end
  local ok, data = pcall(mod[fn_name], theme)
  if ok and type(data) == "table" then return data end
  return nil
end

-- ---------------------------------------------------------------------------
-- 1px building blocks. Dashes and hatching are drawn segment by segment, so no dash array has to cross Conky's Lua binding.
-- ---------------------------------------------------------------------------

local function segment(cr, x0, y0, x1, y1)
  cairo_move_to(cr, x0, y0)
  cairo_line_to(cr, x1, y1)
end

-- A polyline through points {{x, y}, ...}; dash = { on, off } or nil for solid. The pattern runs on across the points.
local function draw_polyline(cr, points, color, width, dash)
  if #points == 0 then return end
  if #points == 1 then
    fill_rect(cr, points[1][1], points[1][2] - 0.5, 1, 1, color)
    return
  end
  cairo_set_line_width(cr, width)
  set_rgb(cr, color)
  if not dash then
    cairo_move_to(cr, points[1][1], points[1][2])
    for i = 2, #points do cairo_line_to(cr, points[i][1], points[i][2]) end
    cairo_stroke(cr)
    return
  end
  local on, off = dash[1], dash[2]
  local period, phase = on + off, 0
  for i = 2, #points do
    local x0, y0, x1, y1 = points[i - 1][1], points[i - 1][2], points[i][1], points[i][2]
    local len = math.sqrt((x1 - x0) ^ 2 + (y1 - y0) ^ 2)
    local at = 0
    while len > 0 and at < len - 0.001 do
      local drawing = phase < on - 0.001
      local step = math.min(len - at, (drawing and on or period) - phase)
      if drawing then
        local a, b = at / len, (at + step) / len
        segment(cr, x0 + (x1 - x0) * a, y0 + (y1 - y0) * a, x0 + (x1 - x0) * b, y0 + (y1 - y0) * b)
      end
      at = at + step
      phase = (phase + step) % period
    end
  end
  cairo_stroke(cr)
end

local function draw_dotted_hline(cr, x0, x1, y, dot, color)
  local x = x0
  while x < x1 do
    fill_rect(cr, x, y, math.min(dot[1], x1 - x), 1, color)
    x = x + dot[1] + dot[2]
  end
end

-- Diagonal 1px lines in a rectangle: "no data".
local function draw_hatch(cr, x, y, w, h, spacing, color)
  if w <= 0 or h <= 0 then return end
  cairo_save(cr)
  cairo_rectangle(cr, x, y, w, h)
  cairo_clip(cr)
  cairo_set_line_width(cr, 1)
  set_rgb(cr, color)
  local at = x - h
  while at < x + w do
    segment(cr, at, y + h, at + h, y)
    at = at + spacing
  end
  cairo_stroke(cr)
  cairo_restore(cr)
end

-- Splits `text` into lines no wider than max_w: at " // " where it can, else between words.
local function wrap(cr, text, face, pt, max_w)
  local lines, current = {}, ""
  local function push(piece, glue)
    local candidate = current == "" and piece or (current .. glue .. piece)
    if current ~= "" and text_width(cr, candidate, face, pt) > max_w then
      lines[#lines + 1] = current
      current = piece
    else
      current = candidate
    end
  end
  for segment_text in (text .. " // "):gmatch("(.-) // ") do
    if text_width(cr, segment_text, face, pt) <= max_w then
      push(segment_text, " // ")
    else
      local glue = " // "
      for word in segment_text:gmatch("%S+") do
        push(word, glue)
        glue = " "
      end
    end
  end
  if current ~= "" then lines[#lines + 1] = current end
  return lines
end

-- Left-aligned text on the baseline a digit would have when centered on y. For readings: "--" and "/" would otherwise each
-- be centered on their own height and float.
local function draw_reading(cr, x, y, text, face, pt, color)
  set_rgb(cr, color)
  cairo_select_font_face(cr, face, CAIRO_FONT_SLANT_NORMAL, CAIRO_FONT_WEIGHT_NORMAL)
  cairo_set_font_size(cr, pt)
  local ext = cairo_text_extents_t:create()
  cairo_text_extents(cr, "0", ext)
  cairo_move_to(cr, x, y + (ext.height / 2))
  cairo_show_text(cr, text)
end

-- Text in parts, centered on (cx, y); a reversed part is background-colored on a foreground block.
local function draw_value_parts(cr, cx, y, parts, face, pt, theme)
  local widths, total = {}, 0
  for i, part in ipairs(parts) do
    widths[i] = text_width(cr, part.text, face, pt)
    total = total + widths[i]
  end
  local x = math.floor(cx - total / 2 + 0.5)
  for i, part in ipairs(parts) do
    if part.reversed then
      fill_rect(cr, x - 1, y - math.floor(pt / 2), widths[i] + 2, pt, theme.colors.fg)
    end
    draw_reading(cr, x, y, part.text, face, pt, part.reversed and theme.colors.ink or theme.colors.fg)
    x = x + widths[i]
  end
end

-- ---------------------------------------------------------------------------
-- Header: DATA / SRC / ADVISOR, date and time on the right
-- ---------------------------------------------------------------------------

-- How many characters of `text` to skip so a window of `chars` shows it scrolled left. A pure function of the clock, so
-- nothing is stored: rest at the start, scroll `speed` characters a second to the end, rest, jump back.
local function marquee_offset(text_len, chars, m)
  local overflow = text_len - chars
  if overflow <= 0 then return 0 end
  local speed = math.max(1, tonumber(m.speed) or 2)
  local pause = math.max(0, tonumber(m.pause_sec) or 3)
  local steps = math.ceil(overflow / speed)
  local t = os.time() % math.max(1, math.ceil(pause * 2 + steps))
  if t < pause then return 0 end
  return math.min(overflow, math.floor((t - pause) * speed))
end
-- Expanded mode: the CLEAN AIR meter is a horizontal line centered over the ATMOS box. Returns its left and right ends
-- (absolute x) and its center, or nil when the panel has no AIR box.
local function meter_span(panel, theme)
  local atmos = panel.boxes and panel.boxes.air and panel.boxes.atmos
  if not atmos then return nil end
  local m = theme.header.meter
  local center = panel.x + atmos.x + atmos.width / 2
  return center - m.width / 2, center + m.width / 2, center
end

local function draw_clean_air(cr, panel, theme, widgets)
  local x0, x1, cx = meter_span(panel, theme)
  local model = x0 and panel_data(widgets.env, "clean_air", theme)
  if not model then return end
  local m = theme.header.meter
  local fg, face, pt = theme.colors.fg, theme.fonts.data, m.pt
  local top = panel.y
  local line_y = math.floor(top + m.line_y)
  draw_text_center_mid(cr, cx, top + m.title_y, m.title, face, pt, fg)
  draw_text_left_mid(cr, x0, top + m.value_y, model.inside, face, pt, fg)
  draw_text_right_mid(cr, x1, top + m.value_y, model.outside, face, pt, fg)
  draw_text_left_mid(cr, x0, top + m.label_y, m.inside, face, pt, fg)
  draw_text_right_mid(cr, x1, top + m.label_y, m.outside, face, pt, fg)
  draw_hline(cr, x0, x1, line_y, theme.strokes.line, fg)
  draw_vline(cr, math.floor(cx), line_y + 0.5 - m.tick_h / 2, line_y + 0.5 + m.tick_h / 2, theme.strokes.line, fg)
  -- the marker moves toward the cleaner side; without data it is an outline at the center
  local mx = math.floor(cx + model.position * (x1 - x0) / 2 - m.marker / 2 + 0.5)
  local my = line_y + 0.5 - m.marker / 2
  if model.ok then
    fill_rect(cr, mx, my, m.marker, m.marker, fg)
  else
    fill_rect(cr, mx, my, m.marker, m.marker, theme.colors.bg)
    draw_rect(cr, mx, my, m.marker, m.marker, theme.strokes.line, fg)
  end
end

local function draw_header(cr, panel, theme, widgets)
  local data = panel_data(widgets.env, "header", theme)
  if not data then return end
  local cfg = theme.header
  local face, pt = theme.fonts.data, cfg.font_pt
  local x, y = panel.x + cfg.x, panel.y + cfg.y
  local right = panel.x + panel.width - cfg.right_pad
  local time_w = text_width(cr, data.time, face, pt)
  draw_text_right_mid(cr, right, y, data.time, face, pt, theme.colors.fg)
  -- with the CLEAN AIR meter the lines stop short of its left end, which is also well clear of the date
  local meter_x0 = meter_span(panel, theme)
  local text_right = meter_x0 and (meter_x0 - cfg.meter.gap) or right
  for i, line in ipairs(data.lines) do
    local room = text_right - x - ((i == 1 and not meter_x0) and time_w + 16 or 0)
    local ly = y + (i - 1) * cfg.line_h
    draw_text_left_mid(cr, x, ly, fit_text(cr, line, face, pt, room), face, pt, theme.colors.fg)
  end

  -- ADVISOR: the label stays, the text after it scrolls when it is longer than the window (the font is monospaced)
  local adv = data.advisor
  if adv then
    local ly = y + #data.lines * cfg.line_h
    local label_w = text_width(cr, adv.label, face, pt)
    local m = cfg.marquee or {}
    local char_w = text_width(cr, "0", face, pt)
    -- the meter ends above this line, so the line may run under it as far as the panel's right padding
    local adv_right = text_right
    if meter_x0 and ly - pt / 2 > panel.y + cfg.meter.label_y + cfg.meter.pt / 2 then adv_right = right end
    local chars = math.max(1, math.min(math.floor(tonumber(meter_x0 and m.chars_expanded or m.chars) or 44), math.floor((adv_right - x - label_w) / char_w)))
    local skip = marquee_offset(#adv.text, chars, m)
    -- a fixed baseline, so the line does not jitter as different glyphs scroll in
    draw_reading(cr, x, ly, adv.label, face, pt, theme.colors.fg)
    draw_reading(cr, x + label_w, ly, adv.text:sub(skip + 1, skip + chars), face, pt, theme.colors.fg)
  end
end

-- ---------------------------------------------------------------------------
-- AIR (expanded mode): AQI and SOLAR bar meters beside four tables, in OSA's ATMOS look
-- ---------------------------------------------------------------------------

-- Right-aligned on the baseline a digit has, so "--" and "%" do not float.
local function draw_text_right_digit_mid(cr, x, y, text, face, pt, color)
  if not text or text == "" then return end
  set_rgb(cr, color)
  cairo_select_font_face(cr, face, CAIRO_FONT_SLANT_NORMAL, CAIRO_FONT_WEIGHT_NORMAL)
  cairo_set_font_size(cr, pt)
  local ext, ref = cairo_text_extents_t:create(), cairo_text_extents_t:create()
  cairo_text_extents(cr, text, ext)
  cairo_text_extents(cr, "0", ref)
  cairo_move_to(cr, x - (ext.width + ext.x_bearing), y + (ref.height / 2))
  cairo_show_text(cr, text)
end

local function header_cell(cr, theme, x, y, w, h, label, pt)
  fill_rect(cr, x, y, w, h, theme.colors.fg)
  draw_text_center_mid(cr, x + w / 2, y + h / 2, label, theme.fonts.data, pt, theme.colors.ink)
end

-- A header, a center rule with ticks, two bars growing from the bottom with their values above, a footer naming the bars.
local function draw_air_meter(cr, theme, x, y, w, h, label, bars)
  local cfg, m = theme.air, theme.air.meter
  local fg, face, line = theme.colors.fg, theme.fonts.data, theme.strokes.line
  local footer_y = y + h - m.footer_h
  local body_top = y + cfg.header_h + 2
  local body_h = footer_y - body_top
  local cx = x + math.floor(w / 2)

  header_cell(cr, theme, x, y, w, cfg.header_h, label, cfg.header_pt)
  fill_rect(cr, x, y + cfg.header_h + 1, w, line, fg)
  fill_rect(cr, cx, body_top, line, body_h, fg)
  for i = 1, 11 do
    local len = (i == 6 and m.marks.long) or ((i == 3 or i == 9) and m.marks.medium) or m.marks.short
    fill_rect(cr, cx - math.floor(len / 2), body_top + math.floor(body_h * (i / 12) + 0.5), len, line, fg)
  end

  local total = #bars * m.bar_w + (#bars - 1) * m.bar_gap
  for i, bar in ipairs(bars) do
    local bx = cx - total / 2 + (i - 1) * (m.bar_w + m.bar_gap)
    local fill = math.floor(body_h * math.max(0, math.min(1, bar.ratio)) + 0.5)
    if fill > 0 then fill_rect(cr, bx, footer_y - fill, m.bar_w, fill, fg) end
    local vx = cx + (i == 1 and -m.value_spread or m.value_spread)
    draw_text_center_mid(cr, vx, y + m.value_y, bar.text, face, m.value_pt, fg)
  end

  local half = (w - m.footer_gap) / 2
  header_cell(cr, theme, x, footer_y, half, m.footer_h, bars[1].label, cfg.header_pt)
  header_cell(cr, theme, x + half + m.footer_gap, footer_y, half, m.footer_h, bars[2].label, cfg.header_pt)
end

-- METRIC | SRC | (V) | 1H 24H | HI LO. Vertical rules only between the column groups, as OSA's pollution table.
local function draw_air_table(cr, theme, x, y, w, rows, name)
  local cfg = theme.air
  local fg, face, line = theme.colors.fg, theme.fonts.data, theme.strokes.line
  local c, gap = cfg.col_widths, cfg.header_gap
  local metric_w = w - (c.src + c.v + c.t1 + c.t24 + c.hi + c.lo) - 6 * gap
  local xs = {}
  local at = x
  for i, width in ipairs({ metric_w, c.src, c.v, c.t1, c.t24, c.hi, c.lo }) do
    xs[i] = { at, width }
    at = at + width + gap
  end
  for i, label in ipairs(cfg.headers) do
    header_cell(cr, theme, xs[i][1], y, xs[i][2], cfg.header_h, (i == 1 and name) or label, cfg.header_pt)
  end
  fill_rect(cr, x, y + cfg.header_h + 1, w, line, fg)

  local first = y + cfg.header_h + 12
  local last = first + (#rows - 1) * cfg.row_h
  for _, col in ipairs({ 3, 4, 6 }) do fill_rect(cr, xs[col][1] - 1, y + cfg.header_h + 3, line, last + 7 - (y + cfg.header_h + 3), fg) end
  for i, row in ipairs(rows) do
    local my = first + (i - 1) * cfg.row_h
    draw_text_left_mid(cr, x, my, row.label, face, cfg.row_pt, fg)
    draw_text_center_mid(cr, xs[2][1] + xs[2][2] / 2, my, row.src, face, cfg.row_pt, fg)
    for i, key in ipairs({ "v", "t1", "t24", "hi", "lo" }) do
      local col = xs[i + 2]
      draw_text_right_digit_mid(cr, col[1] + col[2] - 2, my, row[key], face, cfg.row_pt, fg)
    end
  end
end

-- TREE, GRASS, WEED, MOLD: a label, a bar and the number.
local function draw_air_pollen(cr, theme, x, y, w, rows)
  local cfg, p = theme.air, theme.air.pollen
  local fg, face = theme.colors.fg, theme.fonts.data
  local gap, value_w = cfg.header_gap, cfg.col_widths.v
  local bar_x = x + p.label_w + gap
  local bar_w = w - p.label_w - gap * 2 - value_w
  header_cell(cr, theme, x, y, p.label_w + gap + bar_w, cfg.header_h, p.title, cfg.header_pt)
  header_cell(cr, theme, x + w - value_w, y, value_w, cfg.header_h, cfg.headers[3], cfg.header_pt)
  fill_rect(cr, x, y + cfg.header_h + 1, w, theme.strokes.line, fg)
  for i, row in ipairs(rows) do
    local my = y + cfg.header_h + 12 + (i - 1) * cfg.row_h
    draw_text_left_mid(cr, x, my, row.label, face, cfg.row_pt, fg)
    local fill = math.floor(bar_w * row.ratio + 0.5)
    if fill > 0 then fill_rect(cr, bar_x, my - p.bar_h / 2, fill, p.bar_h, fg) end
    draw_text_right_digit_mid(cr, x + w - 2, my, row.v, face, cfg.row_pt, fg)
  end
end

local function draw_air(cr, panel, theme, widgets)
  local box = panel.boxes and panel.boxes.air
  local model = box and panel_data(widgets.env, "air", theme)
  if not model then return end
  local cfg = theme.air
  local x, y = panel.x + box.x + cfg.pad_x, panel.y + box.y + cfg.top
  local table_x = x + cfg.meter_w + cfg.meter_gap
  local table_w = box.width - cfg.pad_x * 2 - cfg.meter_w - cfg.meter_gap
  local function height(rows) return cfg.header_h + #rows * cfg.row_h end

  local t1, t2, t3, t4 = model.tables[1], model.tables[2], model.tables[3], model.pollen
  local y2 = y + height(t1) + cfg.table_gap
  local y3 = y2 + height(t2) + cfg.table_gap
  local y4 = y3 + height(t3) + cfg.table_gap
  draw_air_table(cr, theme, table_x, y, table_w, t1, cfg.names[1])
  draw_air_table(cr, theme, table_x, y2, table_w, t2, cfg.names[2])
  draw_air_table(cr, theme, table_x, y3, table_w, model.tables[3], cfg.names[3])
  draw_air_pollen(cr, theme, table_x, y4, table_w, t4)
  draw_air_meter(cr, theme, x, y, cfg.meter_w, y2 + height(t2) - y, "AQI", model.aqi)
  draw_air_meter(cr, theme, x, y3, cfg.meter_w, y4 + height(t4) - y3, "SOLAR", model.solar)
end

-- ---------------------------------------------------------------------------
-- ATMOS: METRIC | DATA | VALUE table with sparklines, device strips and the time bar
-- ---------------------------------------------------------------------------
local function draw_sparkline(cr, theme, cfg, row, model, plot, y)
  local fg = theme.colors.fg
  local line = theme.strokes.line
  local top, bottom = y + cfg.plot_pad_y, y + cfg.row_h - cfg.plot_pad_y
  local step = plot.w / (model.n - 1)
  local function px(pos) return plot.x + pos * step end
  local function py(v)
    local f = (math.max(row.lo, math.min(row.hi, v)) - row.lo) / (row.hi - row.lo)
    return math.floor(bottom - f * (bottom - top)) + 0.5
  end

  if row.trigger then draw_dotted_hline(cr, plot.x, plot.x + plot.w, math.floor(py(row.trigger)), cfg.dot, fg) end

  local function trace(series, dash)
    local points = {}
    for pos = 0, model.n - 1 do
      local v = series[pos]
      if v then
        points[#points + 1] = { px(pos), py(v) }
      elseif #points > 0 then
        draw_polyline(cr, points, fg, line, dash)       -- a hole stays a hole
        points = {}
      end
    end
    draw_polyline(cr, points, fg, line, dash)
  end

  if row.outdoor then trace(row.outdoor, cfg.dash) end
  trace(row.indoor, nil)

  local function newest(series)
    for pos = model.n - 1, 0, -1 do
      if series and series[pos] then return pos end
    end
    return nil
  end
  local last = newest(row.indoor)
  local any = math.max(last or -1, newest(row.outdoor) or -1)
  if any < model.n - 1 - cfg.tail_bins then
    local from = any >= 0 and (px(any) + cfg.marker) or plot.x
    draw_hatch(cr, from, top, plot.x + plot.w - from, bottom - top, cfg.hatch, fg)
  end

  for _, pos in ipairs(row.ticks) do
    local v = nil
    for d = 0, 2 do
      v = row.indoor[pos - d] or row.indoor[pos + d]
      if v then break end
    end
    if v then draw_vline(cr, math.floor(px(pos)), py(v) - cfg.event_tick / 2, py(v) + cfg.event_tick / 2, line, fg) end
  end

  if last then
    fill_rect(cr, px(last) - cfg.marker / 2, py(row.indoor[last]) - cfg.marker / 2, cfg.marker, cfg.marker, fg)
  end
end

local function draw_strips(cr, theme, cfg, model, plot, y, label_right, state_x)
  local s = cfg.strips
  local fg, face = theme.colors.fg, theme.fonts.data
  local step = plot.w / (model.n - 1)
  for i, strip in ipairs(model.strips) do
    local top = y + s.top + (i - 1) * s.pitch
    local mid = top + s.pitch / 2
    local bar_y = mid - s.bar_h / 2
    draw_text_right_mid(cr, label_right, mid, strip.label, face, s.label_pt, fg)
    draw_reading(cr, state_x, mid, strip.state, face, s.label_pt, fg)
    local pos = 0
    while pos < model.n do
      local c, last = strip.bins[pos], pos
      while last + 1 < model.n and strip.bins[last + 1] == c do last = last + 1 end
      if c ~= "0" then
        local x0 = math.max(plot.x, plot.x + (pos - 0.5) * step)
        local x1 = math.min(plot.x + plot.w, plot.x + (last + 0.5) * step)
        if c == "1" then
          fill_rect(cr, x0, bar_y, x1 - x0, s.bar_h, fg)
        elseif last - pos >= cfg.tail_bins or last < model.n - 1 then
          draw_hatch(cr, x0, bar_y, x1 - x0, s.bar_h, cfg.hatch, fg)
        end
      end
      pos = last + 1
    end
  end
end

-- Labels sit at fixed clock hours, so they drift left with the data; one that would cross the column's edge is dropped.
local function draw_time_bar(cr, theme, cfg, model, plot, bar_x, bar_w, y, col_x, col_w)
  local t = cfg.time
  fill_rect(cr, bar_x, y, bar_w, t.h, theme.colors.fg)
  local span = (model.n - 1) * model.bin_s
  local first = model.t_first
  local hour = math.floor(first / 3600) * 3600
  while hour <= first + span + 3600 do
    local d = os.date("*t", hour)
    local x = plot.x + plot.w * (hour - first) / span
    if d.min == 0 and d.hour % t.tick_hours == 0 and x >= plot.x and x <= plot.x + plot.w then
      local labelled = d.hour % t.label_hours == 0
      draw_vline(cr, math.floor(x), y, y + (labelled and t.tick_h + 2 or t.tick_h), theme.strokes.line, theme.colors.ink)
      if labelled then
        local text = string.format("%02d", d.hour)
        local half = text_width(cr, text, theme.fonts.data, t.font_pt) / 2
        if x - half >= col_x + 2 and x + half <= col_x + col_w - 2 then
          draw_text_center_mid(cr, x, y + t.h - 8, text, theme.fonts.data, t.font_pt, theme.colors.ink)
        end
      end
    end
    hour = hour + 3600
  end
end

local function draw_atmos(cr, panel, theme, widgets)
  local box = panel.boxes and panel.boxes.atmos
  local model = box and panel_data(widgets.env, "atmos", theme)
  if not model then return end
  local cfg = theme.atmos
  local fg, ink, face, line = theme.colors.fg, theme.colors.ink, theme.fonts.data, theme.strokes.line
  local x, y = panel.x + box.x + cfg.pad_x, panel.y + box.y + cfg.top
  local table_w = box.width - cfg.pad_x * 2
  local w1, w2, w3 = cfg.col_widths[1], cfg.col_widths[2], cfg.col_widths[3]
  local data_x, value_x = x + w1, x + w1 + w2

  -- header bar, split by ink rules
  fill_rect(cr, x, y, table_w, cfg.header_h, fg)
  local mid = y + cfg.header_h / 2
  draw_text_center_mid(cr, x + w1 / 2, mid, "METRIC", face, cfg.header_pt, ink)
  draw_text_center_mid(cr, data_x + w2 / 2, mid, "DATA", face, cfg.header_pt, ink)
  draw_text_center_mid(cr, value_x + w3 / 2, mid, "VALUE", face, cfg.header_pt, ink)
  draw_vline(cr, data_x, y, y + cfg.header_h, line, ink)
  draw_vline(cr, value_x, y, y + cfg.header_h, line, ink)

  local plot = { x = data_x + cfg.plot_pad_x, w = w2 - cfg.plot_pad_x * 2 }
  local rows_y = y + cfg.header_h
  local strips_y = rows_y + #model.rows * cfg.row_h
  local time_y = panel.y + box.y + box.height - cfg.top - cfg.time.h

  draw_vline(cr, data_x, rows_y, time_y, line, fg)
  draw_vline(cr, value_x, rows_y, time_y, line, fg)

  for i, row in ipairs(model.rows) do
    local ry = rows_y + (i - 1) * cfg.row_h
    local cy = ry + cfg.row_h / 2
    if row.unit then
      draw_text_center_mid(cr, x + w1 / 2, cy - 8, row.label, face, cfg.label_pt, fg)
      draw_text_center_mid(cr, x + w1 / 2, cy + 10, row.unit, face, cfg.unit_pt, fg)
    else
      draw_text_center_mid(cr, x + w1 / 2, cy, row.label, face, cfg.label_pt, fg)
    end
    draw_value_parts(cr, value_x + w3 / 2, row.range and cy - 8 or cy, row.value, face, cfg.value_pt, theme)
    if row.range then
      draw_value_parts(cr, value_x + w3 / 2, cy + 10, { { text = row.range } }, face, cfg.range_pt, theme)
    end
    -- row boundaries: under the label and value cells only, ending at the DATA column's bars
    local by = ry + cfg.row_h
    draw_hline(cr, x, data_x, by, line, fg)
    draw_hline(cr, value_x, x + table_w, by, line, fg)
    draw_sparkline(cr, theme, cfg, row, model, plot, ry)
  end

  draw_strips(cr, theme, cfg, model, plot, strips_y, data_x - 8, value_x + 8)
  draw_time_bar(cr, theme, cfg, model, plot, x, table_w, time_y, data_x, w2)
end

-- ---------------------------------------------------------------------------
-- WATCH LOG: table of the ranked events, then the key
-- ---------------------------------------------------------------------------
local function draw_watch(cr, panel, theme, widgets)
  local box = panel.boxes and panel.boxes.watch
  local data = box and panel_data(widgets.env, "watch_log", theme)
  if not data then return end
  local cfg = theme.watch
  local fg, ink, face, line = theme.colors.fg, theme.colors.ink, theme.fonts.data, theme.strokes.line
  local x, y = panel.x + box.x + cfg.content_x, panel.y + box.y + cfg.content_y
  local widths = cfg.col_widths
  local total, col_x = 0, {}
  for i, w in ipairs(widths) do
    col_x[i] = total
    total = total + w
  end

  for i, w in ipairs(widths) do
    fill_rect(cr, x + col_x[i] + 1, y, w - 1, cfg.header_h, fg)
    draw_text_center_mid(cr, x + col_x[i] + w / 2, y + cfg.header_h / 2, cfg.headers[i], face, cfg.header_pt, ink)
  end

  local grid_y = y + cfg.header_h
  local grid_h = cfg.rows * cfg.row_h
  local mode = cfg.lines or "all"
  local border = mode ~= "none"
  local row_rules = mode == "all" or mode == "rows"
  local col_rules = mode == "all" or mode == "columns"
  if border then draw_rect(cr, x, grid_y, total + 1, grid_h + 1, line, fg) end
  if row_rules then
    for i = 1, cfg.rows - 1 do draw_hline(cr, x, x + total, grid_y + i * cfg.row_h, line, fg) end
  end

  -- a note or the "+N MORE" line spans the table, so those rows get no column rules
  local ruled = (data.note and 0) or (data.more and cfg.rows - 1) or cfg.rows
  local rules_from = data.note and 1 or 0
  local rules_to = data.note and cfg.rows or ruled
  for i = 2, #widths do
    if col_rules and rules_to > rules_from then
      draw_vline(cr, x + col_x[i], grid_y + rules_from * cfg.row_h, grid_y + rules_to * cfg.row_h, line, fg)
    end
  end

  local function cell_mid(i) return grid_y + (i - 1) * cfg.row_h + cfg.row_h / 2 + 1 end
  if data.note then
    draw_text_center_mid(cr, x + total / 2, cell_mid(1), data.note, face, cfg.row_pt, fg)
  end
  for i, row in ipairs(data.rows or {}) do
    for c, text in ipairs(row) do
      local pt = cfg.row_pt                              -- a long cell (538>1105) is set smaller rather than cut
      while pt > cfg.row_pt - 3 and text_width(cr, text, face, pt) > widths[c] - 2 do pt = pt - 1 end
      draw_text_center_mid(cr, x + col_x[c] + widths[c] / 2, cell_mid(i),
        fit_text(cr, text, face, pt, widths[c] - 2), face, pt, fg)
    end
  end
  if data.more then draw_text_center_mid(cr, x + total / 2, cell_mid(cfg.rows), data.more, face, cfg.row_pt, fg) end

  -- KEY
  local k = cfg.key
  local ky = grid_y + grid_h + cfg.key_gap
  fill_rect(cr, x, ky, total + 1, cfg.key_h, fg)
  draw_text_center_mid(cr, x + total / 2, ky + cfg.key_h / 2, k.title, face, cfg.header_pt, ink)
  local function line_y(i) return ky + cfg.key_h + (i - 1) * cfg.key_line_h + cfg.key_line_h / 2 + 4 end
  local sx, sw = x + cfg.sample_x, cfg.sample_w
  local tx = sx + sw + 8
  local function sample(i, dash)
    local sy = math.floor(line_y(i)) + 0.5
    draw_polyline(cr, { { sx, sy + 2 }, { sx + sw * 0.5, sy + 2 }, { sx + sw, sy - 3 } }, fg, line, dash)
  end
  sample(1, nil)
  sample(2, theme.atmos.dash)
  draw_dotted_hline(cr, sx, sx + sw, math.floor(line_y(3)), theme.atmos.dot, fg)
  draw_vline(cr, math.floor(sx + sw - 6), line_y(4) - 5, line_y(4) + 5, line, fg)
  for i, text in ipairs({ k.indoor, k.outdoor, k.trigger, k.event }) do
    draw_text_left_mid(cr, tx, line_y(i), text, face, cfg.key_pt, fg)
  end
  draw_text_center_mid(cr, x + total / 2, line_y(5), k.legend, face, cfg.key_pt, fg)
end

-- ---------------------------------------------------------------------------
-- REMARKS: one fact per line, wrapped
-- ---------------------------------------------------------------------------
local function draw_remarks(cr, panel, theme, widgets)
  local box = panel.boxes and panel.boxes.remarks
  local data = box and panel_data(widgets.env, "remarks", theme)
  if not data then return end
  local cfg = theme.remarks
  local face, pt = theme.fonts.data, cfg.font_pt
  local x = panel.x + box.x + cfg.content_x
  local y = panel.y + box.y + cfg.content_y
  local last = panel.y + box.y + box.height - 10
  local w = box.width - cfg.content_x * 2
  -- the bullet marks where a remark starts; the lines a wrap adds sit under its text, so they never read as a new remark
  local bullet = cfg.bullet or ""
  local bullet_w = text_width(cr, bullet, face, pt)
  w = w - bullet_w
  local capacity = math.max(1, math.floor((last - y) / cfg.line_h) + 1)
  local entries, total = {}, 0
  for _, remark in ipairs(data.lines) do
    local lines = wrap(cr, remark, face, pt, w)
    entries[#entries + 1] = lines
    total = total + #lines
  end
  -- More lines than fit: the list steps one whole remark every scroll_interval_sec, wrapping. A pure function of the
  -- clock, so nothing is stored (same idiom as Doctor's DCM panel).
  local start = 0
  if total > capacity and #entries > 1 then
    local interval = tonumber(cfg.scroll_interval_sec) or 5
    if interval <= 0 then interval = 5 end
    start = math.floor(os.time() / interval) % #entries
  end
  local used = 0
  for i = 0, #entries - 1 do
    local lines = entries[((start + i) % #entries) + 1]
    if i > 0 and used + #lines > capacity then break end
    for j, text in ipairs(lines) do
      if y > last then return end
      if j == 1 and bullet ~= "" then draw_reading(cr, x, y, bullet, face, pt, theme.colors.fg) end   -- the baseline of the text, not the dash's own height
      draw_text_left_mid(cr, x + bullet_w, y, fit_text(cr, text, face, pt, w), face, pt, theme.colors.fg)
      y = y + cfg.line_h
      used = used + 1
    end
  end
end

-- Chassis footer: a single centered version-identity line near the
-- bottom of the outer frame, not tied to any panel — matches the
-- previz. Text comes from version_identity_label() above (live
-- CORE/ENV versions from core.toml/suite.toml), not a static string.
local function draw_chassis_footer(cr, theme, frame)
  local cfg = theme.footer or {}
  local label = version_identity_label()
  if not label or label == "" then return end

  local font_pt = tonumber(cfg.font_pt) or 14
  local bottom_inset = tonumber(cfg.bottom_inset) or 24
  local center_x = frame.x + (frame.width / 2)
  local y = frame.y + frame.height - bottom_inset

  draw_text_center_mid(cr, center_x, y, label, theme.fonts.title, font_pt, theme.colors.fg, CAIRO_FONT_WEIGHT_BOLD)
end

-- Draw order mirrors OSA's frame.lua: bg -> shadow -> panels/boxes/titles/content -> footer -> lights -> outer border
-- (on top, so it isn't dimmed by the shadow bands or covered by light bleed).
function M.draw(cr, theme, layout, panels, widgets)
  if type(theme) ~= "table" or type(layout) ~= "table" then return end
  widgets = widgets or {}

  local frame = layout.frame or { x = 0, y = 0, width = 1080, height = 688 }
  local scale = resolve_scale(layout)

  cairo_save(cr)
  cairo_scale(cr, scale, scale)

  fill_rect(cr, frame.x, frame.y, frame.width, frame.height, theme.colors.bg)
  draw_frame_shadow(cr, frame, theme)

  if widgets.env and widgets.env.begin_frame then widgets.env.begin_frame() end   -- one data snapshot for every box

  local resolved_panels = resolve_panels(panels or {}, layout)
  for _, panel in pairs(resolved_panels) do
    draw_rect(cr, panel.x, panel.y, panel.width, panel.height, theme.strokes.line, theme.colors.fg)
    draw_panel_title(cr, panel, theme)
    draw_panel_boxes(cr, panel, theme)
    draw_header(cr, panel, theme, widgets)
    draw_clean_air(cr, panel, theme, widgets)
    draw_air(cr, panel, theme, widgets)
    draw_atmos(cr, panel, theme, widgets)
    draw_watch(cr, panel, theme, widgets)
    draw_remarks(cr, panel, theme, widgets)
  end

  draw_chassis_footer(cr, theme, frame)

  draw_frame_lights(cr, frame, theme, layout.light_count)

  draw_frame_rect(
    cr,
    frame.x,
    frame.y,
    frame.width,
    frame.height,
    theme.strokes.frame or theme.strokes.line,
    theme.colors.fg,
    theme.strokes.frame_alpha
  )

  cairo_restore(cr)
end

return M
