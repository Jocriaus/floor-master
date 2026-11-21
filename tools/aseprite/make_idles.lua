-- Makes the standing-still animations for facing left, right and up. The
-- original art only has one, facing the camera, so the character used to turn
-- to face down every time they stopped.
--
-- Run (from the project folder), with the path to your Aseprite.exe:
--   Aseprite.exe -b --script-param root=<project folder> --script tools/aseprite/make_idles.lua
-- then export each to the sheet the game loads (tools/aseprite/build_art.bat does both):
--   Aseprite.exe -b art/player/idle_left.aseprite --sheet assets/player/character_sprite_idle_left.png --sheet-type horizontal
--
-- How: the first frame of each walk sheet is a standing pose. The animation is
-- that pose breathing: for two of its four frames everything above the legs
-- sinks by one pixel. Open the files in Aseprite to draw something better.
--
-- Writes:  art/player/idle_left.aseprite, idle_right.aseprite, idle_up.aseprite

local root = app.params["root"]
if not root then
  print("pass the project folder: --script-param root=C:/path/to/project")
  return
end

local FRAME = 64
local LEGS_FROM = 50               -- rows from here down (the legs and feet) stay still
local SINK = { 0, 1, 1, 0 }        -- pixels the upper body sinks on each frame
local SECONDS = 0.22               -- per frame: slow, calm breathing
-- animation name, walk sheet to take the standing pose from
local IDLES = { { "idle_left", "left" }, { "idle_right", "right" }, { "idle_up", "back" } }
local pc = app.pixelColor

for _, idle in ipairs(IDLES) do
  local walk = Sprite { fromFile = root .. "/assets/player/character_sprite_" .. idle[2] .. ".png" }
  local sheet = walk.cels[1].image:clone()
  local at = walk.cels[1].position
  walk:close()

  -- the standing pose: the first 64 x 64 of the sheet
  local function pose_pixel(x, y)
    local sx, sy = x - at.x, y - at.y
    if sx < 0 or sy < 0 or sx >= sheet.width or sy >= sheet.height or x >= FRAME then
      return pc.rgba(0, 0, 0, 0)
    end
    return sheet:getPixel(sx, sy)
  end

  local anim = Sprite(FRAME, FRAME)
  anim.layers[1].name = "character"
  for f, sink in ipairs(SINK) do
    if f > 1 then anim:newEmptyFrame() end
    local frame = Image(FRAME, FRAME)
    for y = 0, FRAME - 1 do
      for x = 0, FRAME - 1 do
        -- legs are copied as they are; rows above come from `sink` pixels higher up
        local from_y = y
        if y < LEGS_FROM then from_y = y - sink end
        local px = pose_pixel(x, from_y)
        if pc.rgbaA(px) > 0 then frame:putPixel(x, y, px) end
      end
    end
    anim:newCel(anim.layers[1], f, frame, Point(0, 0))
    anim.frames[f].duration = SECONDS
  end
  local tag = anim:newTag(1, #SINK)
  tag.name = "idle"
  anim:saveAs(root .. "/art/player/" .. idle[1] .. ".aseprite")
  anim:close()
  print(idle[1] .. ": " .. #SINK .. " frames")
end
