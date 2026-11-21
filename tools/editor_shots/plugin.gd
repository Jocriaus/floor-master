@tool
extends EditorPlugin
## Takes the pictures of the Godot editor used in the learning guide: it opens
## scenes, panels and dialogs one after another, saves a picture of each along
## with the positions of the parts worth pointing at, and quits.
##
## It is not enabled in this project. To retake the pictures, copy the project
## somewhere, enable the plugin in the copy's project.godot
##   [editor_plugins]
##   enabled=PackedStringArray("res://tools/editor_shots/plugin.cfg")
## and start the editor on the copy with EDITOR_SHOTS_OUT set to a folder.
## tools/editor_shots/annotate.py then draws the numbered boxes.
##
## It reaches into the editor's own controls by class name, which no public API
## promises: expect to adjust it for other Godot versions.

var out := ""
var base: Control
var marks := {}                    # picture name -> { label: [x, y, w, h] }


func _enter_tree() -> void:
	out = OS.get_environment("EDITOR_SHOTS_OUT")
	if out != "":
		_run.call_deferred()


func _log(text: String) -> void:
	var path := out + "/log.txt"
	var f := FileAccess.open(path, FileAccess.READ_WRITE if FileAccess.file_exists(path) else FileAccess.WRITE)
	f.seek_end()
	f.store_line(text)
	f.close()


func _wait(seconds: float) -> void:
	await get_tree().create_timer(seconds).timeout


func _find(type: String, under: Node = null) -> Node:
	var from: Node = under if under else base.get_tree().root
	var found := from.find_children("*", type, true, false)
	return found[0] if not found.is_empty() else null


func _main_image() -> Image:
	return base.get_viewport().get_texture().get_image()


func _save(image: Image, name: String) -> void:
	image.save_png(out + "/" + name + ".png")
	_log("saved %s %dx%d" % [name, image.get_width(), image.get_height()])


## Remembers where a control is in a picture, so a box can be drawn round it later.
func _mark(picture: String, label: String, control: Control, offset := Vector2.ZERO) -> void:
	if control == null or not control.is_visible_in_tree():
		_log("  no mark %s/%s" % [picture, label])
		return
	var r := control.get_global_rect()
	if not marks.has(picture):
		marks[picture] = {}
	marks[picture][label] = [r.position.x - offset.x, r.position.y - offset.y, r.size.x, r.size.y]


func _shot(name: String) -> void:
	await _wait(0.7)
	_save(_main_image(), name)


## A picture of one control (a dock, a panel) cut out of the main window.
func _crop(control: Control, name: String, margin := 4) -> Rect2i:
	await _wait(0.7)
	if control == null or not control.is_visible_in_tree():
		_log("cannot crop " + name)
		return Rect2i()
	var image := _main_image()
	var rect := Rect2i(control.get_global_rect().grow(margin)).intersection(Rect2i(Vector2i.ZERO, image.get_size()))
	_save(image.get_region(rect), name)
	return rect


## A picture of a dialog. Dialogs are their own windows unless the editor embeds them.
func _window_shot(window: Window, name: String) -> void:
	await _wait(1.0)
	if window == null or not window.visible:
		_log("no window for " + name)
		return
	_save(window.get_texture().get_image() if not window.is_embedded() else _main_image(), name)


func _select(node: Node) -> void:
	var selection := EditorInterface.get_selection()
	selection.clear()
	selection.add_node(node)
	EditorInterface.edit_node(node)


## Makes the dock of the given class the visible tab of whatever holds it.
func _show_dock(type: String) -> Control:
	var dock := _find(type) as Control
	var at: Node = dock
	while at and not at.get_parent() is TabContainer:
		at = at.get_parent()
	if at:
		(at.get_parent() as TabContainer).current_tab = at.get_index()
	return dock


## Selects the item reached by following `names` down a Tree, e.g. ["Display", "Window"].
func _pick_in_tree(tree: Tree, names: Array) -> bool:
	var item := tree.get_root()
	for wanted: String in names:
		var child := item.get_first_child() if item else null
		while child and child.get_text(0) != wanted:
			child = child.get_next()
		if child == null:
			return false
		child.collapsed = false
		item = child
	item.select(0)
	tree.scroll_to_item(item)
	tree.item_selected.emit()
	return true


## Zooms the 2D view and centres it on a point of the scene (in the scene's own pixels).
func _view_2d(zoom: float, centre: Vector2) -> void:
	var editor := _find("CanvasItemEditor") as Control
	var widget := _find("EditorZoomWidget", editor)
	if widget and widget.has_method("set_zoom"):
		widget.call("set_zoom", zoom)
		widget.emit_signal("zoom_changed", zoom)
	await _wait(0.3)
	# after zooming, move the view with its scroll bars until the wanted point is in the middle
	var view := _find("CanvasItemEditorViewport", editor) as Control
	var viewport := EditorInterface.get_editor_viewport_2d()
	var shown := viewport.global_canvas_transform
	var want := view.size / 2.0 - centre * shown.get_scale()
	for bar: ScrollBar in editor.find_children("*", "ScrollBar", true, false):
		if bar is HScrollBar:
			bar.value += (shown.origin.x - want.x) / shown.get_scale().x
		elif bar is VScrollBar:
			bar.value += (shown.origin.y - want.y) / shown.get_scale().y
	await _wait(0.4)
	_log("  2D view: widget %s, zoom %.2f, origin %s (wanted %s)" % [widget, viewport.global_canvas_transform.get_scale().x,
		viewport.global_canvas_transform.origin, want])


## Presses the tab of the bottom panel with this name ("Audio", "Output", ...).
func _bottom_tab(title: String) -> void:
	var panel := _find("EditorBottomPanel")
	for bar: TabBar in panel.find_children("*", "TabBar", true, false):
		for i in bar.tab_count:
			if bar.get_tab_title(i) == title:
				bar.current_tab = i
				bar.tab_clicked.emit(i)
				return
	var button := _button_with_text(title, panel)
	if button:
		button.button_pressed = true
		button.pressed.emit()
	else:
		_log("  no bottom tab " + title)


## Chooses an item of the editor's top menu, as a click would: ("Project", "Export").
func _menu(menu_title: String, item_text: String) -> bool:
	var bar := _find("MenuBar") as MenuBar
	for i in bar.get_menu_count():
		if bar.get_menu_title(i) != menu_title:
			continue
		var popup := bar.get_menu_popup(i)
		for item in popup.item_count:
			if popup.get_item_text(item).begins_with(item_text):
				popup.id_pressed.emit(popup.get_item_id(item))
				return true
	return false


## Makes the tab with this title current, in whichever visible tab container has one.
func _show_tab(title: String) -> Control:
	for container: TabContainer in base.get_tree().root.find_children("*", "TabContainer", true, false):
		if not container.is_visible_in_tree():
			continue
		for i in container.get_tab_count():
			if container.get_tab_title(i) == title:
				container.current_tab = i
				return container.get_tab_control(i)
	return null


func _button_with_text(text: String, under: Node = null) -> Button:
	var from: Node = under if under else base.get_tree().root
	for b: Button in from.find_children("*", "Button", true, false):
		if b.text == text and b.is_visible_in_tree():
			return b
	return null


func _run() -> void:
	base = EditorInterface.get_base_control()
	var screen := DisplayServer.screen_get_size()
	var scale := EditorInterface.get_editor_scale()
	# the largest window that fits, up to 2560 x 1440: the editor's own scale decides how much shows
	var want := Vector2i(mini(screen.x - 80, 2560), mini(screen.y - 140, 1440))
	get_window().mode = Window.MODE_WINDOWED
	get_window().size = want
	get_window().position = Vector2i(40, 40)
	_log("screen %s, editor scale %.2f, window %s" % [screen, scale, want])
	await _wait(2.5)
	var fs := EditorInterface.get_resource_filesystem()
	for i in 160:
		if not fs.is_scanning():
			break
		await _wait(0.25)
	await _wait(1.5)
	for type: String in ["SceneTreeDock", "InspectorDock", "FileSystemDock", "NodeDock", "ImportDock", "CanvasItemEditor",
			"CanvasItemEditorViewport", "EditorRunBar", "EditorBottomPanel", "EditorSceneTabs", "EditorTitleBar",
			"ProjectSettingsEditor", "ProjectExportDialog", "EditorAudioBuses", "ScriptCreateDialog", "CreateDialog",
			"MenuBar", "SpriteFramesEditor", "ConnectDialog", "EditorAutoloadSettings"]:
		_log("  %-26s %s" % [type, _find(type)])

	hide_bottom_panel()

	# ------------------------------------------------------------ 1. the tour: the player scene, root selected
	EditorInterface.open_scene_from_path("res://actors/player/player.tscn")
	await _wait(1.2)
	EditorInterface.set_main_screen_editor("2D")
	var root := EditorInterface.get_edited_scene_root()
	_select(root)
	_show_dock("InspectorDock")
	await _wait(0.6)
	await _view_2d(6.0, Vector2(0, -16))
	await _shot("tour")
	_mark("tour", "1 Scene dock", _find("SceneTreeDock") as Control)
	_mark("tour", "2 FileSystem dock", _find("FileSystemDock") as Control)
	_mark("tour", "3 Viewport", _find("CanvasItemEditor") as Control)
	_mark("tour", "4 Inspector", _find("InspectorDock") as Control)
	_mark("tour", "5 Workspaces", _button_with_text("2D").get_parent() as Control if _button_with_text("2D") else null)
	_mark("tour", "6 Run buttons", _find("EditorRunBar") as Control)
	_mark("tour", "7 Scene tabs", _find("EditorSceneTabs") as Control)
	_mark("tour", "8 Bottom panel", _find("EditorBottomPanel") as Control)

	var scene_dock := _find("SceneTreeDock") as Control
	var crop := await _crop(scene_dock, "scene_dock")
	var inspector_dock := _find("InspectorDock") as Control
	await _crop(inspector_dock, "inspector_player")
	await _crop(_find("FileSystemDock") as Control, "filesystem_dock")

	# ------------------------------------------------------------ 2. the Inspector, scrolled to the collision layers
	var inspector := EditorInterface.get_inspector()
	_select(root.get_node("Hurtbox"))
	await _wait(0.6)
	await _crop(inspector_dock, "inspector_hurtbox")
	inspector.scroll_vertical = int(inspector.get_v_scroll_bar().max_value)
	await _wait(0.4)
	await _crop(inspector_dock, "inspector_layers")

	# ------------------------------------------------------------ 3. the Node dock: signals of the hurtbox
	var signals := _show_tab("Signals")
	await _wait(0.6)
	await _crop(signals, "signals_dock")
	_show_tab("Inspector")

	# ------------------------------------------------------------ 4. an inherited scene
	EditorInterface.open_scene_from_path("res://actors/enemies/bat.tscn")
	await _wait(1.2)
	root = EditorInterface.get_edited_scene_root()
	_select(root)
	await _wait(0.5)
	await _shot("inherited_scene")
	_mark("inherited_scene", "1 Inherited nodes", _find("SceneTreeDock") as Control)
	_mark("inherited_scene", "2 Only Stats is set here", _find("InspectorDock") as Control)

	# ------------------------------------------------------------ 5. a resource in the Inspector
	EditorInterface.edit_resource(load("res://actors/enemies/skull_fire.tres"))
	await _wait(0.6)
	await _crop(inspector_dock, "inspector_stats")
	await _wait(0.5)
	inspector.scroll_vertical = int(inspector.get_v_scroll_bar().max_value * 0.45)
	await _crop(inspector_dock, "inspector_stats_2")

	# ------------------------------------------------------------ 6. sprite frames
	EditorInterface.open_scene_from_path("res://actors/player/player.tscn")
	await _wait(1.0)
	root = EditorInterface.get_edited_scene_root()
	_select(root.get_node("AnimatedSprite2D"))
	await _wait(0.8)
	await _shot("spriteframes")
	_mark("spriteframes", "1 The sprite node", _find("SceneTreeDock") as Control)
	_mark("spriteframes", "2 SpriteFrames panel", _find("EditorBottomPanel") as Control)
	_mark("spriteframes", "3 Sprite Frames property", _find("InspectorDock") as Control)
	hide_bottom_panel()

	# ------------------------------------------------------------ 7. a room template and the play scene
	EditorInterface.open_scene_from_path("res://dungeon/templates/room_template_1.tscn")
	await _wait(1.2)
	root = EditorInterface.get_edited_scene_root()
	_select(root.get_child(1))
	await _view_2d(2.0, Vector2(320, 180))
	await _shot("template")
	_mark("template", "1 Spawn points", _find("SceneTreeDock") as Control)
	_mark("template", "2 Their positions", _find("CanvasItemEditor") as Control)
	_mark("template", "3 Kind and Options", _find("InspectorDock") as Control)

	EditorInterface.open_scene_from_path("res://game.tscn")
	await _wait(1.2)
	root = EditorInterface.get_edited_scene_root()
	_select(root.get_node("Dungeon"))
	await _crop(scene_dock, "scene_dock_game")
	await _crop(inspector_dock, "inspector_dungeon")

	# the room scene: background, walls, doors, trigger
	EditorInterface.open_scene_from_path("res://dungeon/room.tscn")
	await _wait(1.2)
	root = EditorInterface.get_edited_scene_root()
	_select(root.get_node("Walls"))
	await _view_2d(2.0, Vector2(320, 180))
	await _shot("room_scene")
	_mark("room_scene", "1 The nodes of a room", _find("SceneTreeDock") as Control)
	_mark("room_scene", "2 Wall shapes over the room image", _find("CanvasItemEditor") as Control)

	# the HUD: a Control scene, one bar selected
	EditorInterface.open_scene_from_path("res://ui/hud.tscn")
	await _wait(1.2)
	root = EditorInterface.get_edited_scene_root()
	_select(root.get_node("%HealthBar"))
	await _view_2d(2.0, Vector2(320, 180))
	await _shot("hud_scene")
	_mark("hud_scene", "1 Control nodes", _find("SceneTreeDock") as Control)
	_mark("hud_scene", "2 The 640 x 360 screen", _find("CanvasItemEditor") as Control)
	_mark("hud_scene", "3 Layout and textures", _find("InspectorDock") as Control)

	# ------------------------------------------------------------ 8. importing an image
	EditorInterface.get_file_system_dock().navigate_to_path("res://assets/enemies/bat_front.png")
	await _wait(0.8)
	var import_dock := _show_dock("ImportDock")
	await _wait(0.8)
	await _crop(import_dock, "import_dock")
	await _crop(_find("FileSystemDock") as Control, "filesystem_dock_file")
	_show_dock("SceneTreeDock")

	# ------------------------------------------------------------ 9. scripts
	EditorInterface.edit_script(load("res://actors/player/player.gd"), 93)
	EditorInterface.set_main_screen_editor("Script")
	await _shot("script_editor")
	_mark("script_editor", "1 Open scripts", _find("ItemList", _find("ScriptEditor")) as Control)
	_mark("script_editor", "2 Code", _find("CodeEdit", _find("ScriptEditor")) as Control)
	_mark("script_editor", "3 Script workspace", _button_with_text("Script"))

	var script_dialog := _find("ScriptCreateDialog") as ScriptCreateDialog
	if script_dialog:
		script_dialog.config("CharacterBody2D", "res://actors/player/my_player.gd")
		script_dialog.popup_centered()
		await _window_shot(script_dialog, "dialog_attach_script")
		script_dialog.hide()

	# ------------------------------------------------------------ 10. adding a node
	EditorInterface.set_main_screen_editor("2D")
	EditorInterface.open_scene_from_path("res://actors/player/player.tscn")
	await _wait(1.0)
	_select(EditorInterface.get_edited_scene_root())
	var tips := []
	for b: Button in scene_dock.find_children("*", "Button", true, false):
		if b.is_visible_in_tree() and b.tooltip_text != "":
			tips.append(b.tooltip_text.left(30))
		if b.is_visible_in_tree() and b.tooltip_text.to_lower().contains("new node"):
			b.pressed.emit()
			break
	_log("  scene dock buttons: %s" % [tips])
	await _wait(1.0)
	var create: Window = null
	for dialog: Window in base.get_tree().root.find_children("*", "CreateDialog", true, false):
		if dialog.visible:
			create = dialog
	if create:
		var search := _find("LineEdit", create) as LineEdit
		if search:
			search.text = "Area2D"
			search.text_changed.emit("Area2D")
		await _window_shot(create, "dialog_add_node")
		create.hide()
	else:
		_log("  the add node dialog did not open")

	# ------------------------------------------------------------ 11. shaders and audio in the bottom panel
	EditorInterface.edit_resource(load("res://ui/dungeon_light.gdshader"))
	await _shot("shader_editor")
	_mark("shader_editor", "1 Shader Editor panel", _find("EditorBottomPanel") as Control)
	_bottom_tab("Audio")
	await _shot("audio_buses")
	_mark("audio_buses", "1 Audio panel: one strip per bus", _find("EditorBottomPanel") as Control)
	# the theme editor
	EditorInterface.edit_resource(load("res://ui/theme.tres"))
	await _shot("theme_editor")
	_mark("theme_editor", "1 Theme panel with a live preview", _find("EditorBottomPanel") as Control)
	hide_bottom_panel()

	# ------------------------------------------------------------ 12. the Debug menu
	var menu_bar := _find("MenuBar") as MenuBar
	if menu_bar:
		for i in menu_bar.get_menu_count():
			if menu_bar.get_menu_title(i) == "Debug":
				var popup := menu_bar.get_menu_popup(i)
				var at := Vector2i(menu_bar.get_screen_position()) + Vector2i(int(90 * scale), int(menu_bar.size.y))
				popup.popup(Rect2i(at, Vector2i.ZERO))
				await _wait(0.8)
				_save(popup.get_texture().get_image(), "menu_debug")
				popup.hide()

	# ------------------------------------------------------------ 13. project settings
	var settings := _find("ProjectSettingsEditor") as Window
	if settings:
		settings.popup_centered(Vector2i(int(1150 * scale / 2.0) + 200, int(720 * scale / 2.0) + 120))
		await _wait(1.2)
		var tabs := settings.find_children("*", "TabContainer", true, false)
		var main: TabContainer = tabs[0]
		for i in main.get_tab_count():
			var title := main.get_tab_title(i)
			if title == "General":
				main.current_tab = i
				await _wait(0.6)
				var tree := _find("Tree", main.get_tab_control(i)) as Tree
				for pick: Array in [["Display", "Window"], ["Layer Names", "2D Physics"], ["Rendering", "Textures"]]:
					if tree and _pick_in_tree(tree, pick):
						await _window_shot(settings, "settings_" + String(pick[1]).to_lower().replace(" ", "_"))
					else:
						_log("  could not pick %s" % [pick])
			elif title == "Input Map":
				main.current_tab = i
				await _window_shot(settings, "settings_input_map")
			elif title == "Globals":
				main.current_tab = i
				await _wait(1.5)
				var autoload := _find("EditorAutoloadSettings", settings)
				if autoload and autoload.has_method("update_autoload"):
					autoload.call("update_autoload")
				await _window_shot(settings, "settings_autoload")
		settings.hide()

	# ------------------------------------------------------------ 14. export
	var export := _find("ProjectExportDialog") as Window
	if export and _menu("Project", "Export"):
		await _window_shot(export, "dialog_export")
		export.hide()
	else:
		_log("  the export dialog did not open")

	var f := FileAccess.open(out + "/marks.json", FileAccess.WRITE)
	f.store_string(JSON.stringify(marks, "  "))
	f.close()
	_log("done")
	await _wait(0.3)
	get_tree().quit()
