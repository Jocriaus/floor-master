-- Draws each weapon's attack as its own animation: the actual weapon, posed
-- frame by frame. A sword slashes in an arc, a dagger stabs, a spear thrusts
-- straight out, a greataxe is raised and brought down.
--
-- Run (from the project folder), with the path to your Aseprite.exe:
--   Aseprite.exe -b --script-param root=<project folder> --script tools/aseprite/make_attacks.lua
-- then export each file to the sheet the game loads (tools/aseprite/build_art.bat does both):
--   Aseprite.exe -b art/weapons/sword_attack.aseprite --sheet assets/fx/attack_sword.png --sheet-type horizontal
--
-- Every frame is 112 x 112 with the hand's pivot in the middle, drawn for an
-- attack towards the right; the game turns it to face the way of the attack.
-- The files are a starting point: open them in Aseprite and redraw any frame.
-- If you change the number of frames, change "frames" in items/weapons.gd too.
--
-- Writes:  art/weapons/<weapon>.aseprite          (the 16 x 16 icon)
--          art/weapons/<weapon>_attack.aseprite   (the animation, tagged "attack")

local root = app.params["root"]
if not root then
  print("pass the project folder: --script-param root=C:/path/to/project")
  return
end

local SIZE = 112
local PIVOT = SIZE / 2
-- the icons are drawn pointing up and to the right, held at the bottom left
local ICON_POINTS = -math.pi / 4
local GRIP_X, GRIP_Y = 1.5, 14.5
local pc = app.pixelColor
local SPARK = { pc.rgba(255, 244, 170, 255), pc.rgba(255, 255, 255, 255), pc.rgba(255, 200, 90, 255) }

-- For each weapon: how large the icon is drawn, the milliseconds per frame,
-- and the poses. A pose is { degrees, out }: which way the weapon points
-- (0 = straight ahead, negative = raised) and how far the hand is from the pivot.
local WEAPONS = {
  sword = { scale = 1.6, ms = 30, poses = {       -- slash: one smooth arc from high to low
    { -80, 5 }, { -45, 5 }, { 0, 6 }, { 40, 5 }, { 70, 5 }, { 80, 4 } } },
  dagger = { scale = 1.0, ms = 30, poses = {      -- stab: out and back, hardly turning
    { -8, 2 }, { 0, 13 }, { 0, 9 }, { 4, 3 } } },
  spear = { scale = 1.5, ms = 36, poses = {       -- thrust: drawn back, shot forward, recovered
    { 0, -8 }, { 0, 8 }, { 0, 22 }, { 0, 16 }, { 0, 2 } } },
  greataxe = { scale = 2.0, ms = 45, sparks = 2, poses = {   -- chop: raised behind, then down hard
    { -125, 5 }, { -132, 5 }, { -90, 5 }, { -20, 5 }, { 40, 5 }, { 62, 5 }, { 62, 5 } } },
}

-- Copies the icon into `dst`, turned to point along `angle`, with the grip
-- `out` pixels from the pivot. Each destination pixel looks up which icon
-- pixel lands on it (nearest neighbour), so no pixel is left as a gap.
local function draw_weapon(dst, icon, icon_at, angle, out, scale)
  local turn = angle - ICON_POINTS
  local gx = PIVOT + math.cos(angle) * out
  local gy = PIVOT + math.sin(angle) * out
  local c, s = math.cos(-turn), math.sin(-turn)
  for y = 0, SIZE - 1 do
    for x = 0, SIZE - 1 do
      local dx, dy = x + 0.5 - gx, y + 0.5 - gy
      local ix = math.floor((dx * c - dy * s) / scale + GRIP_X) - icon_at.x
      local iy = math.floor((dx * s + dy * c) / scale + GRIP_Y) - icon_at.y
      if ix >= 0 and iy >= 0 and ix < icon.width and iy < icon.height then
        local px = icon:getPixel(ix, iy)
        if pc.rgbaA(px) > 0 then dst:putPixel(x, y, px) end
      end
    end
  end
end

-- A few bright pixels where a heavy weapon lands.
local function draw_sparks(dst, angle, reach, seed)
  local cx = PIVOT + math.cos(angle) * reach
  local cy = PIVOT + math.sin(angle) * reach
  for i = 1, 9 do
    local a = (i * 2.399 + seed) % (2 * math.pi)        -- spread evenly, no randomness: same art every run
    local d = 3 + (i * 5 + seed * 3) % 9
    local x, y = math.floor(cx + math.cos(a) * d), math.floor(cy + math.sin(a) * d)
    if x >= 0 and y >= 0 and x < SIZE and y < SIZE then
      dst:putPixel(x, y, SPARK[(i % #SPARK) + 1])
    end
  end
end

for name, weapon in pairs(WEAPONS) do
  local icon_sprite = Sprite { fromFile = root .. "/assets/weapons/" .. name .. ".png" }
  local icon = icon_sprite.cels[1].image:clone()
  local icon_at = icon_sprite.cels[1].position
  icon_sprite:saveAs(root .. "/art/weapons/" .. name .. ".aseprite")
  icon_sprite:close()

  local anim = Sprite(SIZE, SIZE)
  anim.layers[1].name = "weapon"
  local count = #weapon.poses
  for f, pose in ipairs(weapon.poses) do
    if f > 1 then anim:newEmptyFrame() end
    local frame = Image(SIZE, SIZE)
    local angle = math.rad(pose[1])
    draw_weapon(frame, icon, icon_at, angle, pose[2], weapon.scale)
    if weapon.sparks and f > count - weapon.sparks then
      draw_sparks(frame, angle, pose[2] + 19 * weapon.scale, f)
    end
    anim:newCel(anim.layers[1], f, frame, Point(0, 0))
    anim.frames[f].duration = weapon.ms / 1000.0
  end
  local tag = anim:newTag(1, count)
  tag.name = "attack"
  anim:saveAs(root .. "/art/weapons/" .. name .. "_attack.aseprite")
  anim:close()
  print(name .. ": " .. count .. " frames, " .. (count * weapon.ms) .. " ms")
end
