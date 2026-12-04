extends Node
## Misst die Bildzeit einer großen Horde mit Zuständen im Fenster (PRD Elemente und Zustände 6.5,
## Leistung): Ansichten der Gegner (`DungeonEnemies`) mit Brand, Kälte, Einfrieren und Schock, dazu
## Schadenszahlen (ohne Ton). Anders als `benchmark_horde.gd` misst es das Zeichnen, nicht die
## Rechnung. Läuft OHNE `--headless` (ohne Fenster wird nichts gezeichnet) und als Szene, damit die
## Autoloads da sind (seit Etappe 7a brauchen Höhepunkte und Feuerbälle `AudioService`, `GameState`
## und `InterfaceService`):
##
##   godot --path . --resolution 1920x1080 res://tools/benchmark_condition_render.tscn --
##       [Anzahl] [Bilder] [tint] [Geschosse] [Element]
##
##   Anzahl  Gegner im Bild (Standard 150, die größte Horde des Friedhofs).
##   Bilder  Wie viele Bilder gemessen werden (Standard 600, nach 60 Bildern Anlauf).
##   tint    Das Wort: ohne Shader der Zustände, nur Farbton (der Stand vor Etappe 7, zum
##           Vergleich); ein anderes Wort (z. B. `shader`) lässt den Shader an.
##   Geschosse  So viele Feuerbälle fliegen ständig quer durchs Bild (Standard 0; Etappe 7a: 20).
##   Element    fire, frost oder lightning: Element der Geschosse und ihrer Einschläge; dazu alle
##              `HIGHLIGHT_EVERY_FRAMES` Bilder ein Höhepunkt dieses Elements (Standard fire).
##   nohl       Das Wort: ohne Höhepunkte (ein anderes Wort, z. B. `hl`, lässt sie an).
##   Bild       Pfad einer PNG-Datei: nach dem Anlauf ein Bildschirmfoto dorthin.
##
## Ausgabe: mittlere Bildzeit in Millisekunden ohne Bildsynchronisierung. Maßstab: höchstens 10 %
## schlechter als vor der Optik der Zustände. Dazu die Aufteilung je Bild (Nachbesserung 7b):
## Abgleich der Gegner-Ansichten (`DungeonEnemies.sync`, reines GDScript), Zeichnen auf der CPU
## und auf der GPU (`RenderingServer.viewport_get_measured_render_time_*`). Achtung: Die Horde
## läuft nicht, die Zustände bleiben also gleich; im Spiel ändert sich z. B. die Kälte jedes Bild.

const CONTENT_PATH: String = "res://src/config/dungeon/dungeon_content.tres"
const ENEMIES_SCENE_PATH: String = "res://src/features/dungeon/enemies/dungeon_enemies.tscn"
const NUMBER_SCENE_PATH: String = "res://src/features/boss_arena/damage_number.tscn"
const DEFAULT_COUNT: int = 150
const DEFAULT_FRAMES: int = 600
const WARMUP_FRAMES: int = 60
const NUMBERS_PER_FRAME: int = 6
const AREA: Vector2 = Vector2(1800.0, 1000.0)
const SEED: int = 4711
const STATE_COUNT: int = 4
const MICROSECONDS_PER_MS: float = 1000.0
const FIREBALL_SCENE_PATH: String = "res://src/features/dungeon/abilities/dungeon_fireball.tscn"
const FLIGHT_SPEED: float = 700.0
const FRAME_MS: float = 16.0
const HIGHLIGHT_EVERY_FRAMES: int = 6
const ELEMENT_NAMES: Dictionary[String, Element.Kind] = {
	"fire": Element.Kind.FIRE, "frost": Element.Kind.FROST, "lightning": Element.Kind.LIGHTNING
}


func _ready() -> void:
	var arguments := OS.get_cmdline_user_args()
	var count := int(arguments[0]) if arguments.size() > 0 else DEFAULT_COUNT
	var frames := int(arguments[1]) if arguments.size() > 1 else DEFAULT_FRAMES
	DisplayServer.window_set_vsync_mode(DisplayServer.VSYNC_DISABLED)
	Engine.max_fps = 0

	var content := load(CONTENT_PATH) as DungeonContent
	var rng := RandomNumberGenerator.new()
	rng.seed = SEED
	var horde := _build_horde(content, count, rng)
	var views := (load(ENEMIES_SCENE_PATH) as PackedScene).instantiate() as DungeonEnemies
	views.setup(content.dungeon_config)
	if arguments.size() > 2 and arguments[2] == "tint":
		views.element_config = null
	add_child(views)
	var number_layer := Node2D.new()
	number_layer.z_index = 4000
	add_child(number_layer)
	var number_scene := load(NUMBER_SCENE_PATH) as PackedScene
	var projectile_count := int(arguments[3]) if arguments.size() > 3 else 0
	var element: Element.Kind = ELEMENT_NAMES.get(
		arguments[4] if arguments.size() > 4 else "fire", Element.Kind.FIRE
	)
	var fireball := (load(FIREBALL_SCENE_PATH) as PackedScene).instantiate() as DungeonFireball
	fireball.z_index = 4000
	add_child(fireball)
	var camera := Camera2D.new()
	camera.position = AREA / 2.0
	add_child(camera)
	# Die Ansichten (und die Kamera) sind erst nach dem ersten Bild bereit (`@onready`).
	await get_tree().process_frame
	camera.make_current()

	var total_us := 0
	var viewport_rid := get_viewport().get_viewport_rid()
	RenderingServer.viewport_set_measure_render_time(viewport_rid, true)
	var process_ms := 0.0
	var sync_us := 0
	var render_cpu_ms := 0.0
	var render_gpu_ms := 0.0
	for frame in WARMUP_FRAMES + frames:
		var started := Time.get_ticks_usec()
		var sync_started := Time.get_ticks_usec()
		views.sync(horde)
		if frame >= WARMUP_FRAMES:
			sync_us += Time.get_ticks_usec() - sync_started
		_keep_flying(fireball, projectile_count, element, rng)
		var highlights := views.get_highlights()
		var shows_highlights := arguments.size() < 6 or arguments[5] != "nohl"
		if (
			highlights != null
			and shows_highlights
			and projectile_count > 0
			and frame % HIGHLIGHT_EVERY_FRAMES == 0
		):
			var spot := Vector2(rng.randf() * AREA.x, rng.randf() * AREA.y)
			highlights.play(element, spot - Vector2(60.0, 0.0), spot)
		for number_index in NUMBERS_PER_FRAME:
			var at := Vector2(rng.randf() * AREA.x, rng.randf() * AREA.y)
			var number := number_scene.instantiate() as DamageNumber
			number.show_number(at, rng.randf() * 50.0, DamageNumberKind.Kind.DUNGEON_NORMAL)
			number_layer.add_child(number)
		await get_tree().process_frame
		if arguments.size() > 6 and frame == WARMUP_FRAMES:
			get_viewport().get_texture().get_image().save_png(arguments[6])
		if frame >= WARMUP_FRAMES:
			total_us += Time.get_ticks_usec() - started
			process_ms += Performance.get_monitor(Performance.TIME_PROCESS) * MICROSECONDS_PER_MS
			render_cpu_ms += RenderingServer.viewport_get_measured_render_time_cpu(viewport_rid)
			render_gpu_ms += RenderingServer.viewport_get_measured_render_time_gpu(viewport_rid)
	print(
		(
			"Gegner %d mit Zuständen, %d Geschosse (%s), %d Bilder: mittlere Bildzeit %.3f ms"
			% [
				count,
				projectile_count,
				Element.Kind.keys()[element],
				frames,
				total_us / float(frames) / MICROSECONDS_PER_MS
			]
		)
	)
	print(
		(
			"Aufteilung je Bild: Abgleich %.3f ms, Zeichnen CPU %.3f ms, GPU %.3f ms"
			% [
				sync_us / float(frames) / MICROSECONDS_PER_MS,
				render_cpu_ms / frames,
				render_gpu_ms / frames
			]
		)
	)
	get_tree().quit(0)


## Hält `count` Feuerbälle in der Luft: neue fliegen vom linken Rand nach rechts und schlagen am
## rechten Rand ein.
func _keep_flying(
	fireball: DungeonFireball, count: int, element: Element.Kind, rng: RandomNumberGenerator
) -> void:
	var no_targets: Array[TargetCandidate] = []
	fireball.advance(FRAME_MS, no_targets, AREA)
	var missing := count - fireball.get_projectiles().size()
	var flights: Array[FireballFlight] = []
	for index in missing:
		var start := Vector2(0.0, rng.randf() * AREA.y)
		var flight := FireballFlight.launch(start, 0.0, FLIGHT_SPEED, DamageRoll.create(1.0, false))
		flight.element = element
		flights.append(flight)
	if not flights.is_empty():
		fireball.launch_volley(flights)


## Gegner über die Fläche verteilt; je ein Viertel brennt, ist unterkühlt, eingefroren oder
## geschockt.
func _build_horde(content: DungeonContent, count: int, rng: RandomNumberGenerator) -> EnemyHorde:
	var horde := EnemyHorde.new()
	var dungeon := content.dungeons[content.dungeons.size() - 1]
	var run_scaling := RunEnemyScaling.create(
		content.create_resolver(), dungeon, content.enemies, dungeon.min_tier
	)
	var rules := content.status_effects
	for index in count:
		var enemy_id := content.enemies[rng.randi() % content.enemies.size()].id
		var prepared := PreparedEnemy.build(
			run_scaling, content, dungeon.min_tier, enemy_id, false, 0.0, rng
		)
		var spawn_point := Vector2(rng.randf() * AREA.x, rng.randf() * AREA.y)
		var enemy := horde.spawn(prepared.enemy_def, spawn_point, rng, prepared.elite)
		enemy.has_entered_world = true
		var max_hp := enemy.get_def().hp
		match index % STATE_COUNT:
			0:
				var burn := StatusParams.for_element(rules, Element.Kind.FIRE, 0.0)
				enemy.conditions.apply(burn, max_hp, &"bench", max_hp, false)
			1:
				var chill := StatusParams.for_element(rules, Element.Kind.FROST, 0.0)
				enemy.conditions.apply(chill, max_hp * 0.2, &"bench", max_hp, false)
			2:
				var freeze := StatusParams.for_element(rules, Element.Kind.FROST, 0.0)
				enemy.conditions.apply(freeze, max_hp, &"bench", max_hp, false)
			3:
				var shock := StatusParams.for_element(rules, Element.Kind.LIGHTNING, 0.0)
				enemy.conditions.apply(shock, 1.0, &"bench", max_hp, false)
	return horde
