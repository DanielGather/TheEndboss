extends SceneTree
## Macht ein Bild einer Szene, damit sich Layout und Lesbarkeit prüfen lassen, ohne das Spiel von
## Hand zu starten. Läuft OHNE `--headless` (ein Fenster öffnet sich kurz, ohne Fenster gibt es kein
## Bild):
##
##   godot --path . -s res://tools/screenshot.gd -- <szene.tscn> <ziel.png> [BreitexHöhe]
##       [zustand] [start]
##
##   <szene.tscn>   Szene, z. B. res://src/features/main/main.tscn (auch ein Pfad außerhalb des
##                  Projekts).
##   <ziel.png>     Zieldatei. Nur im Temp-Ordner (Regel: nie ins Repository, nie nach user://);
##                  ein Pfad ohne Ordner landet in <Temp>/theendboss_screenshots/.
##   BreitexHöhe    Bildgröße, Standard 1920x1080 (z. B. 1280x720). Gerendert wird in einen
##                  SubViewport, nicht in das Fenster (das sich unter die Bildschirmgröße
##                  zwingen ließe); der Inhalt ist wie in der Produktion mit Stretch
##                  `canvas_items` und Seitenverhältnis `expand` skaliert, dazu die UI-Größe
##                  (Maßstab der `InterfaceConfig` beim Standard, wie im Spiel): Bei 16:9 bleibt
##                  das Layout bei jeder Bildgröße gleich (1280x720: nur die Schrift wird
##                  kleiner), bei einem breiteren oder höheren Format (3840x1080, 1280x1024) wächst
##                  die Fläche in dieser Richtung.
##   zustand        `new` (Standard: neuer Charakter), `rich` (Erze, Barren, XP), `items`
##                  (Ausrüstung mit Qualitäten in beiden Rastern, für den Inventar-Look) oder
##                  `damaged` (beschädigte Spielstand-Datei, zeigt den Ladefehler-Dialog).
##   start          Das Wort `start`: Das Skript ruft `GameState.start()` vor der Szene auf. Für
##                  einzelne Panels nötig (die Hauptszene startet das Spiel selbst).
##
## Die Umgebungsvariable `SHOT_EXTRA_FRAMES=<n>` lässt es n Bilder länger warten (siehe unten),
## `SHOT_UI_PERCENT=<n>` zeigt eine andere UI-Größe als den Standard (z. B. 75 oder 130, wie der
## Regler in den Einstellungen).
##
## Die Autoloads (`SaveService`, `GameState`) sind in diesem Modus vorhanden. Das Skript verdrahtet
## ihnen eine eigene Spielstand-Datei im Temp-Ordner, damit der echte Spielstand unter `user://`
## nie berührt wird, und räumt sie danach auf. Die Szene startet damit in dem Zustand, den sie in
## der Produktion hätte (die Hauptszene lädt den Spielstand selbst).

const FRAMES_TO_WAIT: int = 3
## Umgebungsvariable: so viele Bilder wartet das Werkzeug zusätzlich, bevor es das Bild macht. Für
## Hilfsszenen, die einen Zustand über mehrere Bilder herstellen (ein Ziehen mit Mausereignissen,
## ein Tooltip, der erst nach seiner Verzögerung erscheint).
const EXTRA_FRAMES_VARIABLE: String = "SHOT_EXTRA_FRAMES"
## Umgebungsvariable: die UI-Größe in Prozent; fehlt sie, gilt der Standard der `InterfaceConfig`.
const UI_PERCENT_VARIABLE: String = "SHOT_UI_PERCENT"
const INTERFACE_CONFIG_PATH: String = "res://src/config/interface_config.tres"
## Die Größe, für die das Spiel gebaut ist (viewport_width und viewport_height in project.godot).
const BASE_SIZE: Vector2i = Vector2i(1920, 1080)
const SCREENSHOT_DIRECTORY_NAME: String = "theendboss_screenshots"
const SAVE_DIRECTORY_NAME: String = "theendboss_screenshot_save"
const GAME_CONTENT_PATH: String = "res://src/config/game_content.tres"

var _save_directory: String = ""


func _initialize() -> void:
	var arguments := OS.get_cmdline_user_args()
	if arguments.size() < 2:
		_fail("Aufruf: -- <szene.tscn> <ziel.png> [BreitexHöhe] [new|rich|damaged]")
		return

	var scene_path := arguments[0]
	var target_path := _resolve_target_path(arguments[1])
	var image_size := _parse_size(arguments[2]) if arguments.size() > 2 else BASE_SIZE
	var state_name := arguments[3] if arguments.size() > 3 else "new"
	var should_start_game := arguments.size() > 4 and arguments[4] == "start"
	if target_path.is_empty() or image_size == Vector2i.ZERO:
		return

	var scene := load(scene_path) as PackedScene
	if scene == null:
		_fail("Szene nicht ladbar: %s" % scene_path)
		return
	if not _prepare_save_file(state_name):
		return

	# Die Autoloads sind schon im Baum, ihr `_ready()` läuft aber erst mit dem ersten Bild.
	await process_frame
	if should_start_game:
		root.get_node("GameState").start()

	var viewport := SubViewport.new()
	viewport.size = image_size
	viewport.size_2d_override = _expanded_size(image_size, _content_scale())
	viewport.size_2d_override_stretch = true
	viewport.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	root.add_child(viewport)
	# Die Szene füllt den Bildschirm wie im Spiel: Ein Container als Wurzel (Panel, Spalte) bekäme
	# sonst nur seine Mindestgröße.
	var holder := MarginContainer.new()
	holder.set_anchors_preset(Control.PRESET_FULL_RECT)
	viewport.add_child(holder)
	holder.add_child(scene.instantiate())
	var frames_to_wait := (
		FRAMES_TO_WAIT + maxi(0, OS.get_environment(EXTRA_FRAMES_VARIABLE).to_int())
	)
	for frame in frames_to_wait:
		await process_frame

	var image := viewport.get_texture().get_image()
	var save_error := image.save_png(target_path)
	_clean_up_save_directory()
	if save_error != OK:
		_fail("Bild nicht gespeichert (%s): %s" % [error_string(save_error), target_path])
		return
	print(
		(
			"Bild: %s (%dx%d, Zustand %s)"
			% [target_path, image.get_width(), image.get_height(), state_name]
		)
	)
	quit(0)


## Die Größe des Inhalts bei Stretch `expand` und dieser UI-Größe (`content_scale`, wie
## `Window.content_scale_factor` im Spiel): Der Maßstab ist der kleinere der beiden Faktoren mal die
## UI-Größe, die Fläche wächst in die andere Richtung.
func _expanded_size(window_size: Vector2i, content_scale: float) -> Vector2i:
	var scale_factor := (
		minf(float(window_size.x) / BASE_SIZE.x, float(window_size.y) / BASE_SIZE.y) * content_scale
	)
	return Vector2i(roundi(window_size.x / scale_factor), roundi(window_size.y / scale_factor))


## Der Maßstab der UI-Größe: `SHOT_UI_PERCENT` oder der Standard der `InterfaceConfig`.
func _content_scale() -> float:
	var interface_config := load(INTERFACE_CONFIG_PATH) as InterfaceConfig
	var percent_text := OS.get_environment(UI_PERCENT_VARIABLE)
	var percent := (
		percent_text.to_int() if percent_text.is_valid_int() else interface_config.default_percent
	)
	return interface_config.compute_content_scale(percent)


func _fail(reason: String) -> void:
	printerr("FEHLER: %s" % reason)
	_clean_up_save_directory()
	quit(1)


## Nur der Temp-Ordner ist erlaubt: nie ins Repository (`res://` und der Projektordner), nie nach
## `user://`. Ein Name ohne Ordner kommt nach `<Temp>/theendboss_screenshots/`.
func _resolve_target_path(requested_path: String) -> String:
	var temp_directory := OS.get_temp_dir().replace("\\", "/").trim_suffix("/")
	var target_path := requested_path.replace("\\", "/")
	if not target_path.contains("/"):
		target_path = "%s/%s/%s" % [temp_directory, SCREENSHOT_DIRECTORY_NAME, target_path]

	var forbidden_prefixes: Array[String] = [
		"res://",
		"user://",
		ProjectSettings.globalize_path("res://").replace("\\", "/"),
		ProjectSettings.globalize_path("user://").replace("\\", "/"),
	]
	for forbidden_prefix in forbidden_prefixes:
		if target_path.begins_with(forbidden_prefix):
			_fail("Das Ziel liegt im Projekt oder in user://: %s" % target_path)
			return ""
	if not target_path.begins_with(temp_directory):
		_fail("Das Ziel muss im Temp-Ordner (%s) liegen: %s" % [temp_directory, target_path])
		return ""
	if target_path.get_extension().to_lower() != "png":
		_fail("Das Ziel muss eine .png-Datei sein: %s" % target_path)
		return ""

	DirAccess.make_dir_recursive_absolute(target_path.get_base_dir())
	return target_path


func _parse_size(size_text: String) -> Vector2i:
	var parts := size_text.to_lower().split("x")
	if parts.size() != 2 or not parts[0].is_valid_int() or not parts[1].is_valid_int():
		_fail('Ungültige Größe "%s" (erwartet: BreitexHöhe, z. B. 1280x720)' % size_text)
		return Vector2i.ZERO
	return Vector2i(int(parts[0]), int(parts[1]))


## Verdrahtet den Autoloads eine Spielstand-Datei im Temp-Ordner und legt den gewünschten Zustand
## hinein. Gibt `false` zurück (und beendet), wenn der Zustand unbekannt ist.
func _prepare_save_file(state_name: String) -> bool:
	if not state_name in ["new", "rich", "items", "damaged"]:
		_fail('Unbekannter Zustand "%s" (new, rich, items oder damaged)' % state_name)
		return false

	var temp_directory := OS.get_temp_dir().replace("\\", "/").trim_suffix("/")
	_save_directory = "%s/%s" % [temp_directory, SAVE_DIRECTORY_NAME]
	_clean_up_save_directory()
	DirAccess.make_dir_recursive_absolute(_save_directory)
	var save_path := "%s/savegame.json" % _save_directory
	var repository := LocalFileSaveRepository.new(save_path)

	var game_content := load(GAME_CONTENT_PATH) as GameContent
	if state_name == "rich":
		var outcome := repository.save_game(_build_rich_save(game_content))
		if not outcome.is_ok:
			_fail("Spielstand nicht geschrieben: %s" % outcome.message)
			return false
	elif state_name == "items":
		var items_outcome := repository.save_game(_build_items_save(game_content))
		if not items_outcome.is_ok:
			_fail("Spielstand nicht geschrieben: %s" % items_outcome.message)
			return false
	elif state_name == "damaged":
		var damaged_file := FileAccess.open(save_path, FileAccess.WRITE)
		damaged_file.store_string("{ das ist kein gültiges JSON")
		damaged_file.close()

	var save_service := root.get_node("SaveService")
	save_service.setup(repository)
	return true


## Ein Spielstand, in dem sich alles zeigt: Erze und Barren im Inventar, Schmelz-Level 2.
func _build_rich_save(game_content: GameContent) -> SaveData:
	var inventory: Dictionary[String, int] = {
		"raw_ore_copper": 34,
		"raw_ore_iron": 3,
		"ingot_copper": 5,
		"ingot_iron": 1,
		"raw_ore_mithril": 1,
		"ingot_mithril": 12,
	}
	var skills := SkillSet.create(SkillProgress.create(2, 120), SkillProgress.create(1, 0))
	return _with_materials(SaveData.create_new(game_content), inventory, game_content).with_skills(
		skills
	)


## Der Spielstand mit diesen Materialien als Stapel (erst in passende Taschen, dann im Lager).
func _with_materials(
	save_data: SaveData, materials: Dictionary[String, int], game_content: GameContent
) -> SaveData:
	var holdings := save_data.holdings
	for item_id in materials:
		holdings = holdings.with_material_added(item_id, materials[item_id], game_content).holdings
	return save_data.with_holdings(holdings)


## Ein Spielstand mit Ausrüstung in beiden Rastern, darunter Qualitäten, damit sich Farben, Rand und
## Beschriftung der Items zeigen.
func _build_items_save(game_content: GameContent) -> SaveData:
	var active_grid: Array[GridItemEntry] = [
		GridItemEntry.create("shot-shoulders", "iron_shoulders", 0, 0, 0),
		GridItemEntry.create("shot-ring", "copper_ring", 3, 0, 0),
		GridItemEntry.create("shot-warlock-helm", "warlock_helm", 5, 0, 0),
	]
	var storage_grid: Array[GridItemEntry] = []
	storage_grid.append_array(SaveData.create_new(game_content).storage_grid)
	(
		storage_grid
		. append_array(
			(
				[
					GridItemEntry.create("shot-hat", "iron_hat", 0, 4, 0),
					GridItemEntry.create("shot-gloves", "copper_gloves", 2, 4, 0),
					GridItemEntry.create("shot-boots", "copper_boots", 4, 4, 0),
					GridItemEntry.create("shot-legs", "copper_legs", 6, 4, 0),
					GridItemEntry.create("shot-necklace", "copper_necklace", 8, 4, 0),
					GridItemEntry.create("shot-frame", "copper_bar_frame", 0, 7, 0),
					GridItemEntry.create("shot-chest", "warlock_chestplate", 9, 4, 0),
				]
				as Array[GridItemEntry]
			)
		)
	)
	var qualities: Dictionary[String, int] = {
		"shot-ring": ItemQuality.Tier.FINE,
		"shot-gloves": ItemQuality.Tier.GOOD,
		"shot-hat": ItemQuality.Tier.MASTERWORK,
	}
	var materials: Dictionary[String, int] = {
		"raw_ore_copper": 120, "ingot_copper": 30, "glow_coal": 3, "bone_dust": 4
	}
	var base_save := (
		SaveData
		. create_new(game_content)
		. with_active_grid(active_grid)
		. with_storage_grid(storage_grid)
		. with_quality_data(
			qualities, {} as Dictionary[String, String], {} as Dictionary[Skills.SkillType, int]
		)
	)
	return _with_materials(base_save, materials, game_content)


func _clean_up_save_directory() -> void:
	if _save_directory.is_empty() or not DirAccess.dir_exists_absolute(_save_directory):
		return
	for file_name in DirAccess.get_files_at(_save_directory):
		DirAccess.remove_absolute("%s/%s" % [_save_directory, file_name])
	DirAccess.remove_absolute(_save_directory)
