-- One panel, all boxes on the 8px grid. The ATMOS box holds a table inset from its border by a 16px gutter; WATCH LOG and REMARKS
-- stack beside it and end level with it. Expanded mode (theme/layout.lua) adds an AIR box on the left and moves the other
-- boxes right by its width plus a gap.
local SUITE_DIR = os.getenv("CONKY_SUITE_DIR") or ((os.getenv("HOME") or "") .. "/.config/conky/gtex62-env")
local layout = dofile(SUITE_DIR .. "/theme/layout.lua")
local shift = layout.expanded and layout.air.shift or 0

local panels = {
  main = {
    title = "ENV",
    column = "main",
    x = 28,
    y = 40,
    width = 1024 + shift,
    height = 600,
    boxes = {
      atmos = {
        x = 16 + shift,
        y = 104,
        width = 688,
        height = 480,
        title = "ATMOS",
      },
      watch = {
        x = 720 + shift,
        y = 104,
        width = 288,
        height = 320,
        title = "WATCH LOG",
      },
      remarks = {
        x = 720 + shift,
        y = 448,
        width = 288,
        height = 136,
        title = "REMARKS",
      },
    },
  },
}

if layout.expanded then
  panels.main.boxes.air = {
    x = 16,
    y = 104,
    width = layout.air.width,
    height = 480,
    title = "AIR",
  }
end

return panels
