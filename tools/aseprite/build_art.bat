@echo off
rem Rebuilds the weapon attack animations and the character's standing
rem animations with Aseprite, and exports them to the sprite sheets the game
rem loads. Run it from the project folder:
rem     tools\aseprite\build_art.bat "C:\path\to\Aseprite.exe"
rem
rem To change an animation by hand instead: open the .aseprite file under art\
rem in Aseprite, edit the frames, then export without redrawing:
rem     tools\aseprite\build_art.bat "C:\path\to\Aseprite.exe" export-only
rem (Without export-only the scripts redraw every file from scratch and your
rem hand-made changes are lost.)
rem
rem remove_swoosh.lua is not run here: it was a one-time clean-up of the
rem original attack sheets.

if "%~1"=="" (
  echo Pass the path to Aseprite.exe, in quotes.
  exit /b 1
)
set ASE=%~1
set ROOT=%cd:\=/%

if not "%~2"=="export-only" (
  "%ASE%" -b --script-param root=%ROOT% --script tools\aseprite\make_attacks.lua
  "%ASE%" -b --script-param root=%ROOT% --script tools\aseprite\make_idles.lua
  rem the gear pictures, the extra props and the icon are written straight to their .png
  "%ASE%" -b --script-param root=%ROOT% --script tools\aseprite\make_gear.lua
  "%ASE%" -b --script-param root=%ROOT% --script tools\aseprite\make_props.lua
  "%ASE%" -b --script-param root=%ROOT% --script tools\aseprite\make_demon_king.lua
  "%ASE%" -b --script-param root=%ROOT% --script tools\aseprite\make_spells.lua
)

for %%W in (sword dagger spear greataxe) do (
  "%ASE%" -b art\weapons\%%W_attack.aseprite --sheet assets\fx\attack_%%W.png --sheet-type horizontal > nul
  echo exported assets\fx\attack_%%W.png
)
for %%D in (left right up) do (
  "%ASE%" -b art\player\idle_%%D.aseprite --sheet assets\player\character_sprite_idle_%%D.png --sheet-type horizontal > nul
  echo exported assets\player\character_sprite_idle_%%D.png
)
echo.
echo If you changed how many frames an animation has, also update "frames" in
echo items\weapons.gd (weapons) or tools\build_player_frames.gd (standing), and
echo run that tool in Godot.
