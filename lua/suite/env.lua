-- Data layer for the ENV boxes. Reads files the engine writes and turns them into ready-to-draw view models; the drawing
-- code only lays out what it is handed. Nothing here fetches, judges or sets a threshold: the numbers that reverse and the
-- trigger lines come from the advisor, the rows from history.json, the words from the theme.
--
--   shared/airgradient/<profile>/status.json    current readings and the advisor's result
--   shared/airgradient/<profile>/history.json   the last 24 hours ([history] enabled in the airgradient profile)
--   shared/air/<profile>/{status,current}.json  only for the DATA line, same rules as OSA
local M = {}

local HOME = os.getenv("HOME") or ""
local SUITE_DIR = os.getenv("CONKY_SUITE_DIR") or (HOME .. "/.config/conky/gtex62-env")
local RUNTIME_ROOT = os.getenv("GTEX62_CONFIG_DIR") or os.getenv("GTEX62_CONKY_CONFIG_DIR")
    or (HOME .. "/.config/gtex62-core")
local CACHE_ROOT = os.getenv("GTEX62_CACHE_DIR") or os.getenv("GTEX62_CONKY_CACHE_DIR")
    or (HOME .. "/.cache/gtex62-core")

local json = dofile(SUITE_DIR .. "/lua/lib/json.lua")

local BIN_S = 300

local function read_file(path)
  local f = io.open(path, "r")
  if not f then return nil end
  local s = f:read("*a")
  f:close()
  return s
end

-- suites/env.toml [profiles] <domain> = "..."
local PROFILES = {}
local function profile(domain, default)
  if PROFILES[domain] then return PROFILES[domain] end
  local s = read_file(RUNTIME_ROOT .. "/suites/env.toml")
  if s then
    local in_profiles = false
    for line in s:gmatch("[^\r\n]+") do
      line = line:gsub("#.*$", ""):gsub("^%s+", ""):gsub("%s+$", "")
      if line:match("^%[") then in_profiles = (line == "[profiles]") end
      if in_profiles then
        local k, v = line:match('^([%w_]+)%s*=%s*"([^"]*)"')
        if k == domain and v ~= "" then
          PROFILES[domain] = v
          return v
        end
      end
    end
  end
  return default
end

-- A JSON file, read every few seconds and decoded only when its content changed. nil when missing or unreadable.
local JSON = {}
local function load_json(path, every)
  local c = JSON[path]
  local now = os.time()
  if c and now - c.at < (every or 5) then return c.doc end
  local text = read_file(path)
  if not c then
    c = {}
    JSON[path] = c
  end
  c.at = now
  if text ~= c.text then
    c.text = text
    local doc = text and json.decode(text) or nil
    c.doc = type(doc) == "table" and doc or nil
  end
  return c.doc
end

local function shared(domain, name, file)
  return string.format("%s/shared/%s/%s/%s", CACHE_ROOT, domain, name, file)
end

local function status()
  return load_json(shared("airgradient", profile("airgradient", "indoor"), "status.json"))
end

local function history()
  local h = load_json(shared("airgradient", profile("airgradient", "indoor"), "history.json"))
  if h and h.v == 1 and h.t0 and h.n then return h end
  return nil
end

-- "2026-12-10T21:41:24Z" or with a +hh:mm offset -> epoch, without starting a process.
local function iso_epoch(text)
  local y, mo, d, h, mi, s, zone = tostring(text or ""):match(
    "^(%d%d%d%d)%-(%d%d)%-(%d%d)T(%d%d):(%d%d):(%d%d)%.?%d*(.*)$")
  if not y then return nil end
  local as_local = os.time({ year = y, month = mo, day = d, hour = h, min = mi, sec = s, isdst = false })
  local utc = as_local + os.difftime(as_local, os.time(os.date("!*t", as_local)))
  local sign, zh, zm = zone:match("^([+-])(%d%d):?(%d%d)$")
  if sign then
    local off = tonumber(zh) * 3600 + tonumber(zm) * 60
    utc = utc - (sign == "+" and off or -off)
  end
  return math.floor(utc)
end

-- os.date takes whole seconds only
local function date_at(format, t)
  return os.date(format, math.floor(t))
end

local function clock(t)
  return t and date_at("%H:%M", t) or "--"
end

local function round(v)
  return v and math.floor(v + 0.5) or nil
end

local function whole(v)
  local n = round(tonumber(v))
  return n and string.format("%d", n) or "--"
end

-- Up to one decimal, none for a whole number: 12, 9.9
local function short(v)
  local n = tonumber(v)
  if not n then return "--" end
  if n >= 100 or math.abs(n - round(n)) < 0.05 then return string.format("%d", round(n)) end
  return string.format("%.1f", n)
end

local function has(list, value)
  for _, v in ipairs(type(list) == "table" and list or {}) do
    if v == value then return true end
  end
  return false
end

-- Text for the data font: capitals only (it has no lowercase), and it draws nothing for ! " # & ' ; ? @ \ `
local function upper(s)
  return (tostring(s or ""):upper():gsub(";", ","):gsub("&", "+"):gsub("[!\"#'?@\\`]", ""))
end

-- Temperatures arrive in Fahrenheit. The engine says which unit to show (it follows the weather profile's units).
local TEMPERATURE = { temp_f = true, dew_point_f = true }

local function temp_unit(a, h)
  return (a and a.doc and a.doc.temp_unit) or (h and h.temp_unit) or "F"
end

local function shown(key, v, unit)
  local n = tonumber(v)
  if n and unit == "C" and TEMPERATURE[key] then return (n - 32) * 5 / 9 end
  return v
end

-- ---------------------------------------------------------------------------
-- AirGradient state
-- ---------------------------------------------------------------------------

local function ag(theme)
  local s = status()
  if not s then return { state = "missing" } end
  local seen = iso_epoch(s.generated_at)
  local running = s.state == "ok" or s.state == "partial" or s.state == "degraded"
  local limit = (theme.data or {}).stale_sec or 180
  return { doc = s, state = s.state, running = running, fresh = running and seen ~= nil and os.time() - seen <= limit }
end

-- ---------------------------------------------------------------------------
-- Header
-- ---------------------------------------------------------------------------

-- Same order as OSA's DATA line: trouble with the outdoor data first, then the indoor sensor, then its advice.
local function data_line(theme, a)
  local air_name = profile("air", "home")
  local air_status = load_json(shared("air", air_name, "status.json"))
  local air = load_json(shared("air", air_name, "current.json"))
  if air_status and air_status.state == "error" then return "FAULT - AIR CACHE ERROR" end
  if not air then return "PARTIAL - AIR CACHE MISSING" end
  local updated = iso_epoch(air.provider_updated_at or air.generated_at)
  if updated and os.time() - updated > ((theme.data or {}).air_stale_sec or 7200) then return "STALE - AIR CACHE" end

  if a.state == "missing" then return "PARTIAL - AG CACHE MISSING" end
  if not a.running then return "FAULT - AG " .. upper(a.state) end
  if not a.fresh then return "AG STALE" end
  local v = a.doc.ventilation
  if v and v.alert_visible and v.alert_text and v.alert_text ~= "" then return upper(v.alert_text) end
  local notices = {}
  for _, n in ipairs(a.doc.notices or {}) do
    if n.text then notices[#notices + 1] = n.text end
  end
  if #notices > 0 then return upper(notices[(math.floor(os.time() / 10) % #notices) + 1]) end
  return "NOMINAL"
end

local function source_line(a, h)
  local label = a.doc and a.doc.label or ""
  local as_of = h and h.ha_as_of
  local stamp = "--"
  if as_of then
    stamp = os.time() - as_of < 20 * 3600 and clock(as_of) or date_at("%m.%d %H:%M", as_of)
  end
  return "SRC // AG" .. (label ~= "" and (" " .. upper(label)) or "") .. " | HA " .. stamp
end

-- The label stays put; the text after it may be longer than the line has room for, and the drawing code scrolls it.
local function advisor_line(a)
  local v = a.fresh and a.doc.ventilation or nil
  if not v then return "--" end
  if v.shadow then return "SHADOW MODE" end
  local reason = tostring(v.reason or "--"):match("^[^|]*"):gsub("%s+$", "")
  local text = upper(reason)
  local since = iso_epoch(v.since)
  if since then text = text .. " // SINCE " .. clock(since) end
  return text
end

function M.header(theme)
  local a, h = ag(theme), history()
  return {
    time = os.date("%Y.%m.%d // %H:%M"),
    lines = { "DATA // " .. data_line(theme, a), source_line(a, h) },
    advisor = { label = "ADVISOR // ", text = advisor_line(a) },
  }
end

-- ---------------------------------------------------------------------------
-- ATMOS
-- ---------------------------------------------------------------------------

-- The VALUE cell: current indoor (and outdoor) number, which of them the advisor says matters, and the 24 h range.
local function value_cell(row, a, h)
  local s = a.fresh and a.doc or nil
  local v = s and s.ventilation
  if v and v.shadow then v = nil end
  local current = nil
  if s then
    if row.key == "pm25_ugm3" then current = s.pm and s.pm.pm25_ugm3 else current = s[row.key] end
  end
  local parts = {}
  local unit = temp_unit(a, h)
  local need = (row.key == "co2_ppm" and "co2") or (row.key == "voc_index" and "voc")
      or (row.key == "pm25_ugm3" and "pm")
  local reversed = v ~= nil and ((need and has(v.needs, need)) or (row.key == "dew_point_f" and has(v.latched, "humid")))
  parts[1] = { text = whole(shown(row.key, current, unit)), reversed = reversed and true or false }
  if row.outdoor then
    local block = (row.key == "temp_f" and "temp") or (row.key == "pm25_ugm3" and "pm_out") or "humid_out"
    local out = h and h.outdoor_now and h.outdoor_now[row.key]
    parts[2] = { text = "/" }
    parts[3] = { text = whole(shown(row.key, out, unit)), reversed = v ~= nil and has(v.blocks, block) }
  end
  local range = nil
  if row.range then
    local r = h and h.range24 and h.range24[row.key]
    range = "--"
    if r then
      local lo, hi = whole(shown(row.key, r[1], unit)), whole(shown(row.key, r[2], unit))
      -- a minus sign beside the dash would not read
      range = (lo:sub(1, 1) == "-" or hi:sub(1, 1) == "-") and (lo .. " TO " .. hi) or (lo .. "-" .. hi)
    end
  end
  return parts, range
end

-- Sparklines, strips and time axis. Series are keyed by position 0..n-1 where n-1 is the current 5-minute bin: when
-- history.json is old, everything has moved left and the newest positions are empty.
function M.atmos(theme)
  local a, h = ag(theme), history()
  local cfg = theme.atmos
  local n = h and h.n or 288
  local bin = h and h.bin_s or BIN_S
  local now_bin = math.floor(os.time() / bin)
  local first_bin = now_bin - (n - 1)
  local shift = h and math.max(0, first_bin - math.floor(h.t0 / bin)) or 0

  local function shifted(list)
    local out = {}
    if list then
      for i = shift + 1, n do out[i - 1 - shift] = list[i] end
    end
    return out
  end

  local model = { n = n, rows = {}, strips = {}, t_first = (first_bin + 0.5) * bin, bin_s = bin }
  for _, row in ipairs(cfg.rows) do
    local value, range = value_cell(row, a, h)
    local r = {
      label = row.label, unit = TEMPERATURE[row.key] and temp_unit(a, h) or row.unit, lo = row.lo, hi = row.hi,
      value = value, range = range,
      indoor = shifted(h and h.indoor and h.indoor[row.key]),
      outdoor = row.outdoor and shifted(h and h.outdoor and h.outdoor[row.key] and h.outdoor[row.key].v) or nil,
      trigger = row.trigger and h and h.triggers and h.triggers[row.trigger] or nil,
      ticks = {},
    }
    for _, e in ipairs(h and h.events or {}) do
      if e.metric == row.key and e.kind ~= "gap" then
        local pos = math.floor(e.t / bin) - first_bin
        if pos >= 0 and pos < n then r.ticks[#r.ticks + 1] = pos end
      end
    end
    model.rows[#model.rows + 1] = r
  end

  for _, item in ipairs(cfg.strips.items) do
    local s = h and h.strips and h.strips[item.key] or {}
    local bins = {}
    local text = s.bins or ""
    for pos = 0, n - 1 do
      local i = pos + shift + 1
      local c = i <= #text and text:sub(i, i) or "-"
      bins[pos] = c
    end
    local state = "--"
    -- the state is only as new as the Home Assistant data behind it
    if s.state and h.ha_as_of and os.time() - h.ha_as_of <= 20 * 60 then
      state = s.watts and (string.format("%d", s.watts) .. "W") or s.state
    end
    model.strips[#model.strips + 1] = { label = item.label, bins = bins, state = state }
  end
  return model
end

-- ---------------------------------------------------------------------------
-- WATCH LOG
-- ---------------------------------------------------------------------------

local function event_value(e, unit)
  if e.kind == "step_up" or e.kind == "step_dn" then
    local f = e.metric == "pm25_ugm3" and short or whole
    return f(shown(e.metric, e.from, unit)) .. ">" .. f(shown(e.metric, e.to, unit))
  end
  if e.kind == "spike" or e.kind == "flat" then
    if e.metric == "pm25_ugm3" then return short(e.to) end
    return whole(e.to)
  end
  if e.kind == "gap" and e.minutes then
    if e.minutes < 60 then return whole(e.minutes) .. "M" end
    return whole(e.minutes / 60) .. "H"
  end
  return ""
end

-- The engine's candidates come ranked; take the top ones and show them oldest first.
function M.watch_log(theme)
  local h = history()
  local cfg = theme.watch
  local max = cfg.rows or 7
  if not h then return { rows = {}, note = cfg.no_data } end
  local found = {}
  for _, e in ipairs(h.events or {}) do
    if e.t and os.time() - e.t <= 86400 and not (cfg.skip or {})[e.metric] then found[#found + 1] = e end
  end
  if #found == 0 then return { rows = {}, note = cfg.calm } end
  local take = #found > max and (max - 1) or #found
  local top = {}
  for i = 1, take do top[i] = found[i] end
  table.sort(top, function(x, y)
    if x.t == y.t then return tostring(x.metric) < tostring(y.metric) end
    return x.t < y.t
  end)
  local rows = {}
  local unit = temp_unit(ag(theme), h)
  for _, e in ipairs(top) do
    rows[#rows + 1] = {
      clock(e.t),
      cfg.metrics[e.metric] or upper(e.metric),
      cfg.events[e.kind] or upper(e.kind),
      event_value(e, unit),
    }
  end
  local more = #found > take and string.format(cfg.more, #found - take) or nil
  return { rows = rows, more = more }
end

-- ---------------------------------------------------------------------------
-- REMARKS
-- ---------------------------------------------------------------------------

local function remark_text(r, w)
  if r.kind == "rh_low" then return string.format(w.rh_low, round(r.below), round(r.hours)) end
  if r.kind == "aq_forecast" then
    local day = r.day == "tomorrow" and w.tomorrow or w.today
    local text = string.format(w.aq_forecast, day, upper(r.pollutant or "AQI"), r.aqi and whole(r.aqi) or "")
    if r.action_day then text = text:gsub("%s+$", "") .. " // " .. w.action_day end
    return text
  end
  if r.kind == "nws" then return string.format(w.nws, upper(r.event)) end
  if r.kind == "hvac_circ" then return w.hvac_circ end
  if r.kind == "rain" then return string.format(w.rain, round(r.minutes)) end
  if r.kind == "wind" then
    local dir = tonumber(r.dir)
    return string.format(w.wind, dir and string.format("%03d", round(dir)) or "VRB", round(r.kt) or 0)
  end
  if r.kind == "high7d" then
    return string.format(w.high7d, w[r.metric] or upper(r.metric), whole(r.value), upper(date_at("%a %H:%M", r.t)))
  end
  return nil
end

function M.remarks(theme)
  local h = history()
  local lines = {}
  for _, r in ipairs(h and h.remarks or {}) do
    local text = remark_text(r, theme.remarks.words)
    if text then lines[#lines + 1] = text end
  end
  return { lines = lines }
end

return M
