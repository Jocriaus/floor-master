-- Draws the Demon King, the boss of floor 50: horns, a crown, burning eyes,
-- a dark cape with a gold clasp, claws.
--
-- Run (from the project folder), with the path to your Aseprite.exe:
--   Aseprite.exe -b --script-param root=<project folder> --script tools/aseprite/make_demon_king.lua
--
-- Only the left half is drawn here; the right half is its mirror image. The
-- second frame is the first with the head and horns one pixel lower, which
-- reads as breathing. In the map:
--   #  outline         R r  red skin, light and dark     H h  horn, light and dark
--   G  gold            Y    the glow of eyes and gems    W    fangs and claws
--   K k  the cape, light and dark                        .    nothing
--
-- Writes art/enemies/demon_king.aseprite (two frames, to edit by hand) and
-- assets/enemies/demon_king.png (the two frames side by side).

local root = app.params["root"]
if not root then
  print("pass the project folder: --script-param root=C:/path/to/project")
  return
end

local HALF = 24
local HEAD_ROWS = 22               -- rows above this belong to the head and sink on the second frame
local pc = app.pixelColor
local COLOURS = {
  ["#"] = pc.rgba(24, 14, 30, 255),
  R = pc.rgba(190, 44, 60, 255), r = pc.rgba(126, 24, 40, 255),
  H = pc.rgba(236, 228, 208, 255), h = pc.rgba(176, 156, 120, 255),
  G = pc.rgba(232, 184, 72, 255), Y = pc.rgba(255, 226, 110, 255), W = pc.rgba(255, 255, 255, 255),
  K = pc.rgba(70, 36, 96, 255), k = pc.rgba(42, 22, 60, 255),
}

local LEFT = {
  "........................",
  "..##....................",
  ".#HH#...................",
  ".#HHh#..............#...",
  ".#HHHh#............#G#..",
  "..#HHHh#...........#GG##",
  "..#hHHHh##.......##GGGGG",
  "...#hHHHHh#######GGGYGGG",
  "....#hhHHHh#RRRR#GGGGGGG",
  ".....##hhhh#RRRRR#######",
  ".......####RRRRRRRRRRRRR",
  "........#RRRRRRRRRRRRRRR",
  "........#RRR#####RRRRRRR",
  "........#RR#YYYYY#RRRRRR",
  "........#RR#YYYYW#RRRRRR",
  "........#RRR#####RRRRRrr",
  "........#rRRRRRRRRRRRrrr",
  ".........#rRRRRRRR######",
  ".........#rrRRRRR#WW#WW#",
  "..........#rrRRRR#W##W##",
  "...........#rrrRRR######",
  "....########rrrrrrrrrrrr",
  "..##KKKKKKKK############",
  ".#KKKKKKKKKKKGGGGGGGGGGG",
  "#KKKKKKKKKKKKKGGGYGGGGGG",
  "#KKKKkKKKKKKKKKGGGGGGGGG",
  "#KKKkkKKKKKKKKKKRRRRRRRR",
  "#KKkk#KKKKKKKKKKRRRRRRRR",
  "#Kkk##KKKKKKKKKKrRRRRRRR",
  "#kk#.#KKKKKKKKKKrRRRRRRR",
  "#RR#.#KKKKKKKKKKrrRRRRRR",
  "#RRR##kKKKKKKKKKKrrrrrrr",
  "#WRW#.#kKKKKKKKKKKKKKKKK",
  ".#W#..#kKKKKKKKKKKKKKKKK",
  "..#...#kkKKKKKKKKKKKKKKK",
  "......#kkKKKKKKKKKKKKKKK",
  ".....#kkkKKKKKKKKKKKKKKK",
  ".....#kkkKKKKKKKKKGGGGGG",
  "....#kkkkKKKKKKKKKKKKKKK",
  "....#kkkkkKKKKKKKKKKKKKK",
  "...#kkkkkkkkKKKKKKKKKKKK",
  "...#####################",
  "........................",
  "........................",
}

local WIDTH, HEIGHT = HALF * 2, #LEFT

local function frame_image(sink)
  local image = Image(WIDTH, HEIGHT)
  -- the body first, then the head over it, so a sunken head hides its own old row
  for pass = 1, 2 do
    for row, line in ipairs(LEFT) do
      local is_head = row <= HEAD_ROWS
      if (pass == 1) ~= is_head then
        local y = row - 1 + (is_head and sink or 0)
        for x = 1, HALF do
          local colour = COLOURS[line:sub(x, x)]
          if colour and y < HEIGHT then
            image:putPixel(x - 1, y, colour)
            image:putPixel(WIDTH - x, y, colour)
          end
        end
      end
    end
  end
  return image
end

local sprite = Sprite(WIDTH, HEIGHT)
sprite.layers[1].name = "demon king"
sprite:newCel(sprite.layers[1], 1, frame_image(0), Point(0, 0))
sprite:newEmptyFrame()
sprite:newCel(sprite.layers[1], 2, frame_image(1), Point(0, 0))
sprite.frames[1].duration = 0.4
sprite.frames[2].duration = 0.4
sprite:saveAs(root .. "/art/enemies/demon_king.aseprite")
sprite:close()

-- the sheet the game loads: both frames side by side
local sheet = Image(WIDTH * 2, HEIGHT)
for f = 0, 1 do
  local image = frame_image(f)
  for y = 0, HEIGHT - 1 do
    for x = 0, WIDTH - 1 do
      local colour = image:getPixel(x, y)
      if pc.rgbaA(colour) > 0 then sheet:putPixel(f * WIDTH + x, y, colour) end
    end
  end
end
local out = Sprite(WIDTH * 2, HEIGHT)
out:newCel(out.layers[1], 1, sheet, Point(0, 0))
out:saveCopyAs(root .. "/assets/enemies/demon_king.png")
out:close()
print("drew the Demon King, " .. WIDTH .. " x " .. HEIGHT .. " per frame")
