-- One panel, three boxes, all on the 8px grid. The ATMOS box holds a table inset from its border by a 16px gutter; WATCH LOG and REMARKS
-- stack beside it and end level with it.
local panels = {
  main = {
    title = "ENV",
    column = "main",
    x = 28,
    y = 40,
    width = 1024,
    height = 600,
    boxes = {
      atmos = {
        x = 16,
        y = 104,
        width = 688,
        height = 480,
        title = "ATMOS",
      },
      watch = {
        x = 720,
        y = 104,
        width = 288,
        height = 320,
        title = "WATCH LOG",
      },
      remarks = {
        x = 720,
        y = 448,
        width = 288,
        height = 136,
        title = "REMARKS",
      },
    },
  },
}

return panels
