extends Node
## Misst die Bildzeit der Baum-Ansicht (PRD Berufungen und Passivbaum 5.9, Etappe 8: „Bildzeit mit
## rund 300 Knoten vorher und nachher messen“). Zeichnet den echten Baum aus der `GameContent`
## (alle Knoten im Bild, jeder zweite vergeben, zehn freie Punkte: vergebene leuchten, erreichbare
## pulsieren; seit Etappe 8 dazu Zeichen, Schimmer, Zähler und „Wahl offen“ an allen vergebenen
## großen Knoten) und misst nur das Zeichnen der Ansicht. Läuft OHNE `--headless` (ohne Fenster wird
## nichts gezeichnet) und als Szene, damit die Autoloads da sind:
##
##   godot --path . --resolution 1920x1080 res://tools/benchmark_passive_tree.tscn --
##       [Bilder] [Zoom]
##
##   Bilder  Wie viele Bilder gemessen werden (Standard 600, nach 60 Bildern Anlauf).
##   Zoom    Faktor auf den eingepassten Zoom (Standard 1 = ganzer Baum im Bild; 4 = hineingezoomt,
##           nur ein Teil liegt im Fenster).
##
## Ausgabe: mittlere Bildzeit in Millisekunden ohne Bildsynchronisierung, dazu das Zeichnen auf der
## CPU und der GPU (`RenderingServer.viewport_get_measured_render_time_*`).

const CONTENT_PATH: String = "res://src/config/game_content.tres"
const UI_CONFIG_PATH: String = "res://src/config/meta/passive_tree_ui_config.tres"
const DEFAULT_FRAMES: int = 600
const WARMUP_FRAMES: int = 60
const FREE_POINTS: int = 10
const MICROSECONDS_PER_MS: float = 1000.0


func _ready() -> void:
	var arguments := OS.get_cmdline_user_args()
	var frames := int(arguments[0]) if arguments.size() > 0 else DEFAULT_FRAMES
	var zoom_factor := float(arguments[1]) if arguments.size() > 1 else 1.0
	DisplayServer.window_set_vsync_mode(DisplayServer.VSYNC_DISABLED)
	Engine.max_fps = 0

	var content := load(CONTENT_PATH) as GameContent
	var tree := PassiveTree.build(content.passive_tree)
	var allocated := PackedStringArray()
	var nodes := tree.get_nodes()
	for index in nodes.size():
		if index % 2 == 0:
			allocated.append(nodes[index].id)
	var layer := CanvasLayer.new()
	add_child(layer)
	var view := PassiveTreeView.new()
	view.ui_config = load(UI_CONFIG_PATH) as PassiveTreeUiConfig
	view.set_anchors_preset(Control.PRESET_FULL_RECT)
	layer.add_child(view)
	await get_tree().process_frame
	view.show_layout(content.passive_tree)
	view.show_tree(tree, allocated, FREE_POINTS)
	# Seit Etappe 8: Alle vergebenen großen Knoten tragen das Zeichen „Wahl offen“ (schlimmster Fall).
	view.show_open_choices(
		PassiveSpecializations.get_pending_notable_ids(
			content.passive_tree, allocated, {} as Dictionary[String, String]
		)
	)
	view.reset_view()
	if not is_equal_approx(zoom_factor, 1.0):
		view.zoom_by(zoom_factor)

	var viewport_rid := get_viewport().get_viewport_rid()
	RenderingServer.viewport_set_measure_render_time(viewport_rid, true)
	var total_us := 0
	var render_cpu_ms := 0.0
	var render_gpu_ms := 0.0
	for frame in WARMUP_FRAMES + frames:
		var started := Time.get_ticks_usec()
		await get_tree().process_frame
		if frame < WARMUP_FRAMES:
			continue
		total_us += Time.get_ticks_usec() - started
		render_cpu_ms += RenderingServer.viewport_get_measured_render_time_cpu(viewport_rid)
		render_gpu_ms += RenderingServer.viewport_get_measured_render_time_gpu(viewport_rid)
	print(
		(
			(
				"Baum-Ansicht: %d Knoten, %d im Bild, Zoom %.3f, %d Bilder: Bildzeit %.3f ms,"
				+ " Zeichnen CPU %.3f ms, GPU %.3f ms"
			)
			% [
				nodes.size(),
				view.count_visible_nodes(),
				view.get_zoom(),
				frames,
				total_us / MICROSECONDS_PER_MS / frames,
				render_cpu_ms / frames,
				render_gpu_ms / frames,
			]
		)
	)
	get_tree().quit(0)
