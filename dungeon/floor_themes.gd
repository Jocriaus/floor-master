class_name FloorThemes
## What each floor of the dungeon looks like. The room art is one set of grey
## stone pictures; a theme repaints it with dungeon/room_theme.gdshader: a dark
## and a light colour for the stone, and small marks in a third colour.
## The dungeon is cut into sections of five floors; each row here is the look
## of one section. The first has no colours and shows the art as drawn.
##
## "props" names two props of objects/props/ that fight rooms of the section
## add to their furniture (Room._add_extras).
##
## To add or change a look, edit a row. Below the last section the rows
## start again from the top.

const SHADER := preload("res://dungeon/room_theme.gdshader")

const ALL: Array[Dictionary] = [
	{"name": "The Stone Halls"},
	{"name": "The Mossy Cellars", "props": ["mushrooms", "mossy_log"], "dark": Color(0.07, 0.12, 0.09), "light": Color(0.62, 0.72, 0.58),
		"fleck": Color(0.25, 0.55, 0.22), "flecks": 0.07, "glow": 0.0},
	{"name": "The Frozen Crypt", "props": ["ice_crystal", "coffin"], "dark": Color(0.06, 0.09, 0.18), "light": Color(0.62, 0.74, 0.9),
		"fleck": Color(0.85, 0.95, 1.0), "flecks": 0.03, "glow": 0.0},
	{"name": "The Sunken Vaults", "props": ["puddle", "barnacle_urn"], "dark": Color(0.03, 0.1, 0.13), "light": Color(0.45, 0.7, 0.7),
		"fleck": Color(0.2, 0.45, 0.6), "flecks": 0.06, "glow": 0.25},
	{"name": "The Ember Depths", "props": ["lava_crack", "anvil"], "dark": Color(0.1, 0.03, 0.03), "light": Color(0.6, 0.4, 0.34),
		"fleck": Color(1.0, 0.45, 0.1), "flecks": 0.035, "glow": 1.0},
	{"name": "The Bone Catacombs", "props": ["skull_pile", "sarcophagus"], "dark": Color(0.12, 0.09, 0.06), "light": Color(0.86, 0.8, 0.66),
		"fleck": Color(0.45, 0.36, 0.26), "flecks": 0.05, "glow": 0.0},
	{"name": "The Poison Sewers", "props": ["sludge", "toxic_barrel"], "dark": Color(0.07, 0.08, 0.03), "light": Color(0.58, 0.62, 0.36),
		"fleck": Color(0.7, 0.9, 0.15), "flecks": 0.04, "glow": 0.6},
	{"name": "The Blood Keep", "props": ["cage", "candle_stand"], "dark": Color(0.1, 0.02, 0.04), "light": Color(0.66, 0.56, 0.58),
		"fleck": Color(0.6, 0.05, 0.1), "flecks": 0.06, "glow": 0.0},
	{"name": "The Obsidian Throne", "props": ["obsidian_spire", "gold_statue"], "dark": Color(0.05, 0.03, 0.1), "light": Color(0.5, 0.42, 0.66),
		"fleck": Color(0.95, 0.78, 0.3), "flecks": 0.02, "glow": 0.4},
	{"name": "The Demon's Gate", "props": ["demon_statue", "brimstone"], "dark": Color(0.04, 0.0, 0.01), "light": Color(0.42, 0.2, 0.2),
		"fleck": Color(1.0, 0.25, 0.05), "flecks": 0.05, "glow": 1.0},
]

static var _materials := {}            # row -> its material, made once and shared by every room


## The row for a floor: one per section of the dungeon (Run.FLOORS_PER_SECTION
## floors), starting again from the top below the last.
static func row_of(floor_num: int) -> int:
	return Run.section_of(floor_num) % ALL.size()


static func of(floor_num: int) -> Dictionary:
	return ALL[row_of(floor_num)]


static func name_of(floor_num: int) -> String:
	return of(floor_num)["name"]


## The material that repaints a room for this floor, or null for the art as drawn.
static func material_of(floor_num: int) -> ShaderMaterial:
	var row := row_of(floor_num)
	var theme := ALL[row]
	if not theme.has("dark"):
		return null
	if not _materials.has(row):
		var made := ShaderMaterial.new()
		made.shader = SHADER
		for parameter: String in ["dark", "light", "fleck", "flecks", "glow"]:
			made.set_shader_parameter(parameter, theme[parameter])
		_materials[row] = made
	return _materials[row]
