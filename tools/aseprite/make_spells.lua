-- Draws the scroll picture of every spell, 16 x 16 pixels each.
--
-- Run (from the project folder), with the path to your Aseprite.exe:
--   Aseprite.exe -b --script-param root=<project folder> --script tools/aseprite/make_spells.lua
--
-- The list of spells is read from items/spells.gd: each spell's name and its
-- "color". Every scroll is the same drawing with the seal and the sign in the
-- spell's colour. In the map: # outline, P paper, p paper in shade, C the
-- spell's colour, c the same darker, . nothing.
--
-- Writes art/spells/<name>.aseprite and assets/spells/<name>.png.

local root = app.params["root"]
if not root then
  print("pass the project folder: --script-param root=C:/path/to/project")
  return
end

local pc = app.pixelColor
local MAP = {
  "................",
  "..############..",
  ".#PPPPPPPPPPPP#.",
  ".#pppppppppppp#.",
  "..#PPPPPPPPPP#..",
  "..#PPPCCCCPPP#..",
  "..#PPCCccCCPP#..",
  "..#PPCcPPcCPP#..",
  "..#PPCcPPcCPP#..",
  "..#PPCCccCCPP#..",
  "..#PPPCCCCPPP#..",
  "..#PPPPPPPPPP#..",
  ".#pppppppppppp#.",
  ".#PPPPPPPPPPPP#.",
  "..############..",
  "................",
}

local count = 0
for line in io.lines(root .. "/items/spells.gd") do
  local id = line:match('^%s*&"([%w_]+)": {"title"')
  local colour = line:match('"color": "(%x+)"')
  if id and colour then
    local r, g, b = tonumber(colour:sub(1, 2), 16), tonumber(colour:sub(3, 4), 16), tonumber(colour:sub(5, 6), 16)
    local colours = {
      ["#"] = pc.rgba(30, 24, 38, 255), P = pc.rgba(244, 232, 200, 255), p = pc.rgba(200, 184, 148, 255),
      C = pc.rgba(r, g, b, 255), c = pc.rgba(math.floor(r * 0.65), math.floor(g * 0.65), math.floor(b * 0.65), 255),
    }
    local image = Image(16, 16)
    for y, row in ipairs(MAP) do
      for x = 1, #row do
        local c = colours[row:sub(x, x)]
        if c then image:putPixel(x - 1, y - 1, c) end
      end
    end
    local sprite = Sprite(16, 16)
    sprite.layers[1].name = id
    sprite:newCel(sprite.layers[1], 1, image, Point(0, 0))
    sprite:saveAs(root .. "/art/spells/" .. id .. ".aseprite")
    sprite:saveCopyAs(root .. "/assets/spells/" .. id .. ".png")
    sprite:close()
    count = count + 1
  end
end
print("drew " .. count .. " spell scrolls")
