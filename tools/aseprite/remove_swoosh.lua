-- Removes the white swoosh that was painted into the character's attack frames,
-- and saves each attack animation as an editable .aseprite file.
--
-- Run (from the project folder), with the path to your Aseprite.exe:
--   Aseprite.exe -b --script-param root=<project folder> --script tools/aseprite/remove_swoosh.lua
--
-- How it finds the swoosh: it is drawn in two shades of white that appear
-- nowhere on the character itself. For every attack sheet the script collects
-- the colours of the matching walk (or idle) sheet, then clears every
-- near-white pixel of the attack sheet whose colour is not among them.
--
-- Writes:  assets/player/character_sprite_slash_*.png   (cleaned, in place)
--          art/player/slash_*.aseprite                  (one frame per pose, tagged "attack")

local root = app.params["root"]
if not root then
  print("pass the project folder: --script-param root=C:/path/to/project")
  return
end

local FRAME = 64
-- attack sheet, the sheet to compare colours with
local SHEETS = {
  { "slash_right", "right" },
  { "slash_left", "left" },
  { "slash_front", "front" },
  { "slash_back", "back" },
  { "slash_idle", "idle" },
}
local pc = app.pixelColor

local function sheet_path(name)
  return root .. "/assets/player/character_sprite_" .. name .. ".png"
end

-- Clears specks: groups of touching pixels smaller than `smallest`. The swoosh
-- had a dark edge in places; with the white gone, a few dots of it are left.
local function remove_specks(image, smallest)
  local seen = {}
  local removed = 0
  local function key(x, y) return y * image.width + x end
  for y0 = 0, image.height - 1 do
    for x0 = 0, image.width - 1 do
      if not seen[key(x0, y0)] and pc.rgbaA(image:getPixel(x0, y0)) > 0 then
        local group, queue = {}, { { x0, y0 } }
        seen[key(x0, y0)] = true
        while #queue > 0 do
          local p = table.remove(queue)
          group[#group + 1] = p
          for dy = -1, 1 do
            for dx = -1, 1 do
              local x, y = p[1] + dx, p[2] + dy
              if x >= 0 and y >= 0 and x < image.width and y < image.height and not seen[key(x, y)]
                  and pc.rgbaA(image:getPixel(x, y)) > 0 then
                seen[key(x, y)] = true
                queue[#queue + 1] = { x, y }
              end
            end
          end
        end
        if #group < smallest then
          for _, p in ipairs(group) do image:putPixel(p[1], p[2], pc.rgba(0, 0, 0, 0)) end
          removed = removed + #group
        end
      end
    end
  end
  return removed
end

-- A flat image has one cel; it may be trimmed, so remember where it sits.
local function open_flat(path)
  local sprite = Sprite { fromFile = path }
  local cel = sprite.cels[1]
  return sprite, cel.image, cel.position
end

for _, pair in ipairs(SHEETS) do
  local reference, ref_image = open_flat(sheet_path(pair[2]))
  local known = {}
  for y = 0, ref_image.height - 1 do
    for x = 0, ref_image.width - 1 do
      local px = ref_image:getPixel(x, y)
      if pc.rgbaA(px) > 0 then known[px] = true end
    end
  end
  reference:close()

  local sprite, image, at = open_flat(sheet_path(pair[1]))
  local cleaned = image:clone()
  local removed = 0
  for y = 0, image.height - 1 do
    for x = 0, image.width - 1 do
      local px = image:getPixel(x, y)
      local near_white = pc.rgbaR(px) >= 230 and pc.rgbaG(px) >= 230 and pc.rgbaB(px) >= 230
      if pc.rgbaA(px) > 0 and near_white and not known[px] then
        cleaned:putPixel(x, y, pc.rgba(0, 0, 0, 0))
        removed = removed + 1
      end
    end
  end
  removed = removed + remove_specks(cleaned, 20)
  sprite:newCel(sprite.layers[1], 1, cleaned, at)
  sprite:saveAs(sheet_path(pair[1]))

  -- the same frames as an animation file, to open and polish in Aseprite
  local frames = math.floor(sprite.width / FRAME)
  local anim = Sprite(FRAME, FRAME)
  anim.layers[1].name = "character"
  for f = 1, frames do
    if f > 1 then anim:newEmptyFrame() end
    local pose = Image(FRAME, FRAME)
    for y = 0, FRAME - 1 do
      for x = 0, FRAME - 1 do
        local sx, sy = (f - 1) * FRAME + x - at.x, y - at.y
        if sx >= 0 and sy >= 0 and sx < cleaned.width and sy < cleaned.height then
          pose:putPixel(x, y, cleaned:getPixel(sx, sy))
        end
      end
    end
    anim:newCel(anim.layers[1], f, pose, Point(0, 0))
    anim.frames[f].duration = 1.0 / 12.0          -- the game plays attacks at 12 frames a second
  end
  local tag = anim:newTag(1, frames)
  tag.name = "attack"
  anim:saveAs(root .. "/art/player/" .. pair[1] .. ".aseprite")
  anim:close()
  sprite:close()
  print(pair[1] .. ": removed " .. removed .. " swoosh pixels, " .. frames .. " frames")
end
