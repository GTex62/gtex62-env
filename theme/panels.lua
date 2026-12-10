-- One panel, three boxes, all on the 8px grid. The ATMOS box holds a table flush with its border; WATCH LOG and REMARKS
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
        height = 296,
        title = "WATCH LOG",
      },
      remarks = {
        x = 720,
        y = 424,
        width = 288,
        height = 160,
        title = "REMARKS",
      },
    },
  },
}

return panels
