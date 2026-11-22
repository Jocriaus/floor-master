-- Draws the extra dungeon props and the game's icon.
--
-- Run (from the project folder), with the path to your Aseprite.exe:
--   Aseprite.exe -b --script-param root=<project folder> --script tools/aseprite/make_props.lua
--
-- Writes art/props/<name>.aseprite (to edit by hand) and the .png the game
-- loads: assets/props/vase.png, rubble.png, bookshelf.png, brazier.png,
-- spikes.png (three frames side by side: down, tips showing, up),
-- assets/decor/bones.png, and icon.png in the project folder.
--
-- Small props are pixel maps: each letter is a colour from the palette listed
-- with the map, '#' is the outline and '.' is nothing. The bookshelf, the
-- spikes and the icon are drawn with a few rectangles and lines instead.

local root = app.params["root"]
if not root then
  print("pass the project folder: --script-param root=C:/path/to/project")
  return
end

local pc = app.pixelColor
local OUTLINE = pc.rgba(30, 24, 38, 255)

local function rgb(hex)
  return pc.rgba(tonumber(hex:sub(1, 2), 16), tonumber(hex:sub(3, 4), 16), tonumber(hex:sub(5, 6), 16), 255)
end

local function from_map(map, palette)
  local image = Image(#map[1], #map)
  for y, line in ipairs(map) do
    for x = 1, #line do
      local letter = line:sub(x, x)
      if letter == "#" then
        image:putPixel(x - 1, y - 1, OUTLINE)
      elseif palette[letter] then
        image:putPixel(x - 1, y - 1, rgb(palette[letter]))
      end
    end
  end
  return image
end

local function rect(image, x0, y0, x1, y1, colour)
  for y = y0, y1 do
    for x = x0, x1 do
      if x >= 0 and y >= 0 and x < image.width and y < image.height then image:putPixel(x, y, colour) end
    end
  end
end

local function save(image, art_name, png_path)
  local sprite = Sprite(image.width, image.height)
  sprite.layers[1].name = art_name
  sprite:newCel(sprite.layers[1], 1, image, Point(0, 0))
  sprite:saveAs(root .. "/art/props/" .. art_name .. ".aseprite")
  sprite:saveCopyAs(root .. "/" .. png_path)
  sprite:close()
  print("drew " .. png_path)
end

-- ---------------------------------------------------------------- vase
save(from_map({
  "................",
  "....########....",
  "...#LLCCCCCc#...",
  "....#CCCCCc#....",
  ".....#CCCc#.....",
  "....#LCCCCc#....",
  "...#LLCCCCCc#...",
  "..#LLCCCCCCCc#..",
  ".#LLCCCCCCCCCc#.",
  ".#LCCCCCCCCCCc#.",
  ".#BBBBBBBBBBBB#.",
  ".#LCCCCCCCCCCc#.",
  ".#BBBBBBBBBBBB#.",
  ".#LCCCCCCCCCcc#.",
  ".#CCCCCCCCCCcc#.",
  "..#CCCCCCCCcc#..",
  "..#CCCCCCCccc#..",
  "...#CCCCCccc#...",
  "....#cccccc#....",
  ".....######.....",
}, { C = "b5653a", c = "8a4526", L = "d98a55", B = "e8d8a8" }), "vase", "assets/props/vase.png")

-- ---------------------------------------------------------------- rubble
save(from_map({
  "............................",
  "..........####..............",
  ".........#WSSs#.....###.....",
  "....####.#SSSs#....#WSs#....",
  "...#WSSs##SSss####.#SSs#....",
  "..#WSSSSs#ssss#WSSs#sss#....",
  "..#SSSSSs####.#SSSSs###.....",
  ".##SSSSss#WSs##SSSSss#.###..",
  "#WS#ssss##SSSs#SSSsss##WSs#.",
  "#SSs####WSSSSss#sssss#SSSss#",
  "#sss#WSSSSSSSsss#####SSSSss#",
  ".####SSSSSSSsssss#WSs#sssss#",
  "....#sssssssssss##sss######.",
  ".....###########..###.......",
}, { S = "8a8f9c", s = "5e6270", W = "b4b9c6" }), "rubble", "assets/props/rubble.png")

-- ---------------------------------------------------------------- brazier (the flame is particles in the game)
save(from_map({
  "..############..",
  ".#ooOOYOOYOOoo#.",
  "#IIIIIIIIIIIIII#",
  "#iIIIIIIIIIIIIi#",
  ".#iIIIIIIIIIIi#.",
  "..#iiIIIIIIii#..",
  "...##iiiiii##...",
  ".....#iIIi#.....",
  "......#Ii#......",
  "......#Ii#......",
  "......#Ii#......",
  "......#Ii#......",
  ".....#iIIi#.....",
  "...##iIIIIi##...",
  "..#iiIIIIIIii#..",
  "..############..",
}, { I = "6e7488", i = "464a5a", O = "f08228", o = "b4461e", Y = "ffd25a" }), "brazier", "assets/props/brazier.png")

-- ---------------------------------------------------------------- bones (lie on the floor)
save(from_map({
  "..##........##..",
  ".#WW#......#WW#.",
  ".#WWW######WWW#.",
  "..#WWwwwwwwWW#..",
  ".#WWW######WWW#.",
  ".#WW#......#WW#.",
  "..##........##..",
  "................",
}, { W = "ece4d0", w = "c8bea4" }), "bones", "assets/decor/bones.png")

-- ---------------------------------------------------------------- bookshelf
do
  local image = Image(32, 40)
  rect(image, 0, 0, 31, 39, OUTLINE)
  rect(image, 1, 1, 30, 38, rgb("7a4a2a"))
  rect(image, 1, 1, 30, 2, rgb("9a6238"))                 -- the top board catches the light
  local books = { "b4283c", "2e62b4", "3e8254", "e0b030", "8246c8", "c8bea4", "c86428" }
  local pick = 1
  for shelf = 0, 2 do
    local top = 4 + shelf * 12
    rect(image, 3, top, 28, top + 8, rgb("3a2414"))        -- the dark inside of the shelf
    local x = 4
    while x <= 26 do
      local width = 2 + (pick * 7 + shelf) % 2             -- books 2 or 3 pixels wide
      local height = 6 + (pick * 5 + shelf) % 3            -- and 6 to 8 tall
      if x + width - 1 > 27 then break end
      rect(image, x, top + 9 - height, x + width - 1, top + 8, rgb(books[(pick - 1) % #books + 1]))
      rect(image, x, top + 11 - height, x + width - 1, top + 11 - height, rgb("e8d8a8"))   -- a label band
      x = x + width + ((pick % 4 == 0) and 2 or 1)         -- now and then a gap
      pick = pick + 1
    end
    rect(image, 1, top + 9, 30, top + 10, rgb("54301a"))   -- the board the books stand on
  end
  save(image, "bookshelf", "assets/props/bookshelf.png")
end

-- ---------------------------------------------------------------- spikes: down, tips, up
do
  local image = Image(60, 20)
  for frame = 0, 2 do
    local ox = frame * 20
    rect(image, ox + 1, 3, ox + 18, 18, OUTLINE)
    rect(image, ox + 2, 4, ox + 17, 17, rgb("3c3c48"))
    rect(image, ox + 2, 4, ox + 17, 4, rgb("565666"))
    for row = 0, 2 do
      for column = 0, 2 do
        local x = ox + 4 + column * 5
        local y = 7 + row * 4
        if frame == 0 then
          rect(image, x, y, x + 1, y + 1, rgb("1e1e28"))                  -- a hole
        elseif frame == 1 then
          rect(image, x, y, x + 1, y + 1, rgb("1e1e28"))
          rect(image, x, y - 1, x + 1, y, rgb("c8ccd8"))                  -- the tip shows
        else
          rect(image, x, y, x + 1, y + 1, rgb("1e1e28"))
          rect(image, x, y - 3, x + 1, y, rgb("c8ccd8"))                  -- the spike
          rect(image, x + 1, y - 3, x + 1, y, rgb("8a8f9c"))
          rect(image, x, y - 4, x, y - 4, rgb("ffffff"))
        end
      end
    end
  end
  save(image, "spikes", "assets/props/spikes.png")
end

-- ---------------------------------------------------------------- the game's icon: a sword on a dark shield
do
  local N = 32
  local image = Image(N, N)
  -- a rounded dark tile with a gold rim
  for y = 0, N - 1 do
    for x = 0, N - 1 do
      local corner = (x < 3 or x > N - 4) and (y < 3 or y > N - 4)
      local cx = (x < 3) and 3 or ((x > N - 4) and N - 4 or x)
      local cy = (y < 3) and 3 or ((y > N - 4) and N - 4 or y)
      local inside = (not corner) or ((x - cx) * (x - cx) + (y - cy) * (y - cy) <= 9)
      if inside then
        local edge = x == 0 or y == 0 or x == N - 1 or y == N - 1
          or (corner and (x - cx) * (x - cx) + (y - cy) * (y - cy) > 4)
        if edge then
          image:putPixel(x, y, rgb("e8b848"))
        else
          -- darker towards the bottom, like a room lit from above
          local shade = 46 - math.floor(y * 0.6)
          image:putPixel(x, y, pc.rgba(shade, shade - 6, shade + 22, 255))
        end
      end
    end
  end
  -- the blade runs from the lower left to the upper right
  for i = 0, 17 do
    local x, y = 9 + i, 22 - i
    rect(image, x - 1, y - 1, x + 1, y + 1, OUTLINE)
  end
  for i = 0, 17 do
    local x, y = 9 + i, 22 - i
    image:putPixel(x, y, rgb("e6ecf5"))
    image:putPixel(x + 1, y, rgb("9aa4b8"))
    image:putPixel(x, y - 1, rgb("ffffff"))
  end
  image:putPixel(27, 4, rgb("ffffff"))                    -- the point
  image:putPixel(26, 4, OUTLINE)
  image:putPixel(27, 5, rgb("e6ecf5"))
  -- the cross-guard, across the blade
  for i = -4, 4 do
    rect(image, 10 + i - 1, 21 + i - 1, 10 + i + 1, 21 + i + 1, OUTLINE)
  end
  for i = -4, 4 do
    image:putPixel(10 + i, 21 + i, rgb("e8b848"))
    image:putPixel(10 + i, 21 + i - 1, rgb("fff0a0"))
  end
  -- the grip and the pommel
  for i = 1, 4 do
    rect(image, 9 - i - 1, 22 + i - 1, 9 - i + 1, 22 + i + 1, OUTLINE)
  end
  for i = 1, 4 do
    image:putPixel(9 - i, 22 + i, rgb(i % 2 == 0 and "8c5a32" or "6e4228"))
  end
  rect(image, 3, 26, 6, 29, OUTLINE)
  rect(image, 4, 27, 5, 28, rgb("d63c46"))
  image:putPixel(4, 27, rgb("ff8c96"))
  -- a glint on the blade
  image:putPixel(20, 9, rgb("ffffff"))
  image:putPixel(21, 9, rgb("ffffff"))
  image:putPixel(20, 8, rgb("ffffff"))

  local sprite = Sprite(N, N)
  sprite.layers[1].name = "icon"
  sprite:newCel(sprite.layers[1], 1, image, Point(0, 0))
  sprite:saveAs(root .. "/art/props/icon.aseprite")
  sprite:resize(256, 256)                                 -- pixel art is enlarged without smoothing
  sprite:saveCopyAs(root .. "/icon.png")
  sprite:close()
  print("drew icon.png")
end
