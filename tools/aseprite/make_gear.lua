-- Draws the picture of every piece of gear, 24 x 24 pixels each.
--
-- Run (from the project folder), with the path to your Aseprite.exe:
--   Aseprite.exe -b --script-param root=<project folder> --script tools/aseprite/make_gear.lua
--
-- The list of pieces is not repeated here: this script reads items/gear.gd and
-- takes each piece's name, "shape" and "colors" from its line. A shape is one
-- of the small pixel maps below; in a map
--     #  is the outline          M  the piece's main colour
--     m  a darker main colour    T  the trim colour
--     t  a darker trim colour    W  a highlight (main colour, lightened)
--     .  nothing
-- Head shapes end on row 20: that row sits on the hero's hair in the game.
--
-- Writes art/gear/<name>.aseprite (to edit by hand) and assets/gear/<name>.png
-- (what the game loads). To redraw one piece by hand, edit its .aseprite file
-- and export it to the .png of the same name; running this script again
-- overwrites both.

local root = app.params["root"]
if not root then
  print("pass the project folder: --script-param root=C:/path/to/project")
  return
end

local SIZE = 24
local pc = app.pixelColor

local SHAPES = {
  cap = { top = 8,
    "........######..........",
    "......##WWMMMM##........",
    ".....#WWMMMMMMMM#.......",
    "....#WMMMMMMMMMMm#......",
    "...#MMMMMMMMMMMMmm#.....",
    "...#MMMMMMMMMMMMmm#.....",
    "..#MMMMMMMMMMMMMMmm#....",
    "..#MMMMMMMMMMMMMMmm#....",
    "..#TTTTTTTTTTTTTTTT####.",
    "..#ttttttttttttttttTTT#.",
    "..#####################.",
    ".......................",
    ".......................",
  },
  helm = { top = 6,
    "........######..........",
    "......##WWTMMM##........",
    ".....#WWMMTMMMMM#.......",
    "....#WMMMMTMMMMMm#......",
    "....#MMMMMTMMMMMm#......",
    "...#MMMMMMTMMMMMMm#.....",
    "...#MMMMMMTMMMMMMm#.....",
    "...#MMMMMMTMMMMMMm#.....",
    "...#MMMMMMTMMMMMMm#.....",
    "...#MMMMMMTMMMMMMm#.....",
    "..#tttttttTtttttttt#....",
    "..#tWttttttttttttWt#....",
    "..#tttttt###ttttttt#....",
    "..########.#########....",
    ".......................",
  },
  hat = { top = 1,
    "............##..........",
    "...........#MM#.........",
    "...........#MW#.........",
    "..........#MMMM#........",
    "..........#MWMM#........",
    ".........#MMMMMm#.......",
    ".........#MMMMMm#.......",
    "........#MMMMWMMm#......",
    "........#MMMMMMMm#......",
    ".......#MMMMMMMMMm#.....",
    ".......#MWMMMMMMMm#.....",
    "......#MMMMMMMMMMMm#....",
    "......#MMMMMMMMMMMm#....",
    "......#TTTTTTTTTTTT#....",
    "..####tttttttttttttt####",
    ".#MMMMMMMMMMMMMMMMMMMMm#",
    "#MMMMMMMMMMMMMMMMMMMMmm#",
    ".#mmmmmmmmmmmmmmmmmmmm#.",
    "..####################..",
    ".......................",
  },
  crown = { top = 8,
    "...#........#........#..",
    "..#M#......#M#......#M#.",
    "..#M#......#M#......#M#.",
    "..#MM#....#MMM#....#MM#.",
    "..#MMM#..#MMMMM#..#MMM#.",
    "..#MMMM##MMMMMMM##MMMM#.",
    "..#MMMMMMMMMTMMMMMMMMM#.",
    "..#MMTMMMMMTTTMMMMMTMM#.",
    "..#MMMMMMMMMTMMMMMMMMM#.",
    "..#mmmmmmmmmmmmmmmmmmm#.",
    "..#WWWWWWWWWWWWWWWWWmm#.",
    "..#####################.",
    ".......................",
  },
  hood = { top = 5,
    ".........#####..........",
    ".......##WWMMM##........",
    "......#WWMMMMMMM#.......",
    ".....#WMMMMMMMMMM#......",
    "....#MMMMMMMMMMMMm#.....",
    "....#MMMMMMMMMMMMm#.....",
    "...#MMMMMMMMMMMMMMm#....",
    "...#MMMMMMMMMMMMMMm#....",
    "..#MMMMMMMMMMMMMMMMm#...",
    "..#MMMMMMMMMMMMMMMMm#...",
    "..#MMMmmmmmmmmmmmMMm##..",
    "..#MMm##########mMMmm#..",
    "..#TTm#........#mTTTt#..",
    "..#Tt#..........#tTt#...",
    "..###............###....",
    ".......................",
  },
  band = { top = 14,
    "..##################....",
    ".#WWMMMMMMMMMMMMMMMM#...",
    ".#MMMMMTMMMMTMMMMTMm####",
    ".#mmmmmmmmmmmmmmmmmm#MM#",
    "..##################mM#.",
    "...................#m#..",
    "....................#...",
    ".......................",
  },
  horned = { top = 3,
    "..##................##..",
    ".#TT#..............#TT#.",
    ".#TTT#............#TTT#.",
    ".#tTTT#..######..#TTTt#.",
    "..#tTTT##WWMMMM##TTTt#..",
    "...#tTT#WWMMMMMMM#Tt#...",
    "....#t#WMMMMMMMMMm##....",
    "....##MMMMMMMMMMMMm#....",
    "...#MMMMMMMMMMMMMMm#....",
    "...#MMMMMMMMMMMMMMm#....",
    "...#MMMMMMMMMMMMMMm#....",
    "...#MMMMMMMMMMMMMMm#....",
    "..#mmmmmmmmmmmmmmmmm#...",
    "..#mWmmmmmm##mmmmmWm#...",
    "..#mmmmmmm#..#mmmmmm#...",
    "..########....#######...",
    ".......................",
  },
  tophat = { top = 3,
    "......############......",
    ".....#WWMMMMMMMMMM#.....",
    ".....#WMMMMMMMMMMm#.....",
    ".....#MMMMMMMMMMMm#.....",
    ".....#MMMMMMMMMMMm#.....",
    ".....#MMMMMMMMMMMm#.....",
    ".....#MMMMMMMMMMMm#.....",
    ".....#MMMMMMMMMMMm#.....",
    ".....#MMMMMMMMMMMm#.....",
    ".....#MMMMMMMMMMMm#.....",
    ".....#TTTTTTTTTTTT#.....",
    ".....#tttttttttttt#.....",
    ".....#MMMMMMMMMMMm#.....",
    ".####MMMMMMMMMMMMmm####.",
    "#MMMMMMMMMMMMMMMMMMMMmm#",
    "#mmmmmmmmmmmmmmmmmmmmmm#",
    ".######################.",
    ".......................",
  },
  shirt = { top = 2,
    ".......###....###.......",
    "....###WMM####MMM###....",
    "..##WWMMMMTTTTMMMMMM##..",
    ".#WWMMMMMMMTTMMMMMMMMm#.",
    "#WMMMMMMMMMMMMMMMMMMMmm#",
    "#MMMMMMMMMMMMMMMMMMMMmm#",
    "#MMMm#MMMMMMMMMMMM#MMmm#",
    ".####MMMMMMMMMMMMMm####.",
    "....#MMMMMMTTMMMMMm#....",
    "....#MMMMMMTTMMMMMm#....",
    "....#MMMMMMMMMMMMMm#....",
    "....#MMMMMMTTMMMMMm#....",
    "....#MMMMMMTTMMMMMm#....",
    "....#MMMMMMMMMMMMMm#....",
    "....#MMMMMMTTMMMMMm#....",
    "....#MMMMMMMMMMMMMm#....",
    "....#mmmmmmmmmmmmmm#....",
    "....#TTTTTTTTTTTTTt#....",
    "....################....",
    ".......................",
  },
  cloak = { top = 1,
    "........########........",
    ".......#TTTTTTTT#.......",
    ".......#tTTWWTTt#.......",
    "......#MM######MM#......",
    "......#WMMMmmMMMm#......",
    ".....#WMMMMmmMMMMm#.....",
    ".....#WMMMMmmMMMMm#.....",
    "....#WMMMMMmmMMMMMm#....",
    "....#MMMMMMmmMMMMMm#....",
    "....#MMMMMMmmMMMMMm#....",
    "...#MMMMMMMmmMMMMMMm#...",
    "...#MMMMMMMmmMMMMMMm#...",
    "...#MMMMMMMmmMMMMMMm#...",
    "..#MMMMMMMMmmMMMMMMMm#..",
    "..#MMMMMMMMmmMMMMMMMm#..",
    "..#MMMMMMMMmmMMMMMMMm#..",
    ".#MMMMMMMMMmmMMMMMMMMm#.",
    ".#MMMMMMMMMmmMMMMMMMMm#.",
    ".#TTTTTTTTTmmTTTTTTTTt#.",
    ".#tttttttttmmtttttttt#..",
    ".######################.",
    ".......................",
  },
  armor = { top = 2,
    ".......###....###.......",
    "...####WMM####MMM####...",
    ".##TTTTMMMMmmMMMMTTTT##.",
    "#TTTTTtMMMMMMMMMMtTTTTt#",
    "#TTTTt#MMMMMMMMMMM#tTTt#",
    "#tttt##WMMMMMMMMMm##ttt#",
    ".####.#WMMMMMMMMMm#.###.",
    "......#WMMMMTTMMMm#.....",
    "......#MMMMTTTTMMm#.....",
    "......#MMMMTTTTMMm#.....",
    "......#MMMMMTTMMMm#.....",
    "......#MMMMMMMMMMm#.....",
    "......#mMmMmMmMmMm#.....",
    "......#MmMmMmMmMmm#.....",
    "......#mMmMmMmMmMm#.....",
    "......#TTTTTTTTTTt#.....",
    "......#tttttttttt#......",
    "......############......",
    ".......................",
  },
  boot = { top = 3,
    "......#########.........",
    "......#TTTTTTT#.........",
    "......#tTTTTTt#.........",
    "......#WMMMMMm#.........",
    "......#WMMMMMm#.........",
    "......#WMMMMMm#.........",
    "......#WMMMMMm#.........",
    "......#MMMMMMm#.........",
    "......#MMMMMMm#.........",
    "......#MMMMMMm####......",
    "......#MMMMMMMMWWM##....",
    "......#MMMMMMMMMMMMm#...",
    "......#MMMMMMMMMMMMmm#..",
    "......#mmmmmmmmmmmmmm#..",
    "......#ttttttttttttttt#.",
    "......#################.",
    ".......................",
  },
  greave = { top = 2,
    ".....###########........",
    ".....#TTTTTTTTT#........",
    ".....#WMMMMMMMm#........",
    ".....#WMMMTMMMm#........",
    ".....#WMMMTMMMm#........",
    ".....#TTTTTTTTt#........",
    ".....#WMMMTMMMm#........",
    ".....#WMMMTMMMm#........",
    ".....#MMMMTMMMm#........",
    ".....#TTTTTTTTt#........",
    ".....#MMMMMMMMm####.....",
    ".....#MMMMMMMMMMWWM##...",
    ".....#MMMMMMMMMMMMMMm#..",
    ".....#MMMMMMMMMMMMMMmm#.",
    ".....#mmmmmmmmmmmmmmmm#.",
    ".....#tttttttttttttttt#.",
    ".....##################.",
    ".......................",
  },
}

local function hex(text)
  return tonumber(text:sub(1, 2), 16), tonumber(text:sub(3, 4), 16), tonumber(text:sub(5, 6), 16)
end

local function shade(r, g, b, factor)
  local function one(v)
    if factor > 1 then return math.floor(math.min(255, v + (255 - v) * (factor - 1))) end
    return math.floor(v * factor)
  end
  return pc.rgba(one(r), one(g), one(b), 255)
end

local function draw(shape, main, trim)
  local map = SHAPES[shape]
  local mr, mg, mb = hex(main)
  local tr, tg, tb = hex(trim)
  local colours = {
    ["#"] = pc.rgba(30, 24, 38, 255),
    M = pc.rgba(mr, mg, mb, 255), m = shade(mr, mg, mb, 0.72), W = shade(mr, mg, mb, 1.45),
    T = pc.rgba(tr, tg, tb, 255), t = shade(tr, tg, tb, 0.72),
  }
  local image = Image(SIZE, SIZE)
  for row, line in ipairs(map) do
    for x = 1, math.min(#line, SIZE) do
      local colour = colours[line:sub(x, x)]
      local y = map.top + row - 1
      if colour and y < SIZE then image:putPixel(x - 1, y, colour) end
    end
  end
  return image
end

local count = 0
for line in io.lines(root .. "/items/gear.gd") do
  local id = line:match('^%s*&"([%w_]+)": {"slot"')
  local shape = line:match('"shape": "(%w+)"')
  local main, trim = line:match('"colors": %["(%x+)", "(%x+)"%]')
  if id and shape and main then
    if not SHAPES[shape] then
      print("unknown shape " .. shape .. " for " .. id)
    else
      local sprite = Sprite(SIZE, SIZE)
      sprite.layers[1].name = id
      sprite:newCel(sprite.layers[1], 1, draw(shape, main, trim), Point(0, 0))
      sprite:saveAs(root .. "/art/gear/" .. id .. ".aseprite")
      sprite:saveCopyAs(root .. "/assets/gear/" .. id .. ".png")
      sprite:close()
      count = count + 1
    end
  end
end
print("drew " .. count .. " pieces of gear")
