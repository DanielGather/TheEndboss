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
##   Bild       Pfad einer PNG-Datei: nach dem Anlauf ein Bildschirmfoto dorthin (`-` = keins).
##   Zauber     chain oder pulse (PRD Kettenblitz/Pulsschlag 7, Etappe 6): Optik des Start-Zaubers
##              unter Dauerlast. Ersatz für Runen, die es noch nicht gibt: Kettenblitz mit
##              Verzweigung 3 und Gabelblitz 3 = alle `CHAIN_EVERY_MS` drei Ketten zu je sieben
##              Gliedern; Pulsschlag mit Pulsieren 3 = alle `PULSE_EVERY_MS` ein Puls (doppelt so
##              oft wie mit der Rune). Jeder dritte Wurf ist kritisch (Licht). `none` = ohne.
##              Mit Zauber liegt ein kariertes Bodenbild unter allem (zeigt Brechung und Boden).
##   Fenster    BreitexHöhe des Fensters für das Bildschirmfoto (Standard: wie gestartet).
##              Seit PRD Zauber, Auslöser, Runenwörter Etappe 5 auch `lance`, `beam`, `spirits`,
##              `mines`: Dauerlast der vier neuen Zauber (`benchmark_spell_load.gd`).
##   Treffer    Das Wort `hits` (PRD Barriere/Schwarzglut/Verderben 6.3, Etappe 4): Die Geschosse
##              prüfen Treffer gegen die ganze Horde und schlagen dort ein (sonst fliegen sie ohne
##              Ziele); dazu die Zeit der Geschosse je Bild (Flug, Treffer, Einschläge).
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
const CHAIN_EVERY_MS: int = 450
const CHAIN_COUNT: int = 3
const CHAIN_LINKS: int = 7
const PULSE_EVERY_MS: int = 300
const PULSE_RADIUS: float = 150.0
const CRIT_EVERY: int = 3
## Wartezeit vor dem Bildschirmfoto nach einem Wurf (Glieder sichtbar, Welle halb draußen).
const SHOT_DELAY_S: Dictionary[String, float] = {"chain": 0.075, "pulse": 0.12}
## Kantenlänge eines Karos des Bodenbilds und seine zwei Farben (nur mit Zauber).
const FLOOR_TILE_PX: int = 48
const FLOOR_COLORS: Array[Color] = [Color(0.16, 0.15, 0.13), Color(0.22, 0.2, 0.17)]
const FLOOR_Z_INDEX: int = -1000
const SPELL_LOAD: GDScript = preload("res://tools/benchmark_spell_load.gd")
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
	var spell_name := arguments[7] if arguments.size() > 7 else "none"
	var spell_fx := _build_spell_fx(spell_name)
	var spell_load: RefCounted = SPELL_LOAD.create_for(spell_name, self, horde, fireball, AREA)
	if spell_fx != null or spell_load != null:
		add_child(_build_floor())
	if arguments.size() > 8:
		var size_parts := arguments[8].split("x")
		get_window().size = Vector2i(int(size_parts[0]), int(size_parts[1]))
	var targets: Array[TargetCandidate] = []
	if arguments.size() > 9 and arguments[9] == "hits":
		targets = horde.get_targets()
	var flight_us := 0
	var casts := 0
	var last_cast_ms := 0
	var camera := Camera2D.new()
	camera.position = AREA / 2.0
	add_child(camera)
	# Die Ansichten (und die Kamera) sind erst nach dem ersten Bild bereit (`@onready`).
	await get_tree().process_frame
	camera.make_current()

	var total_us := 0
	var viewport_rid := get_viewport().get_viewport_rid()
	RenderingServer.viewport_set_measure_render_time(viewport_rid, true)
	var sync_us := 0
	var render_cpu_ms := 0.0
	var render_gpu_ms := 0.0
	for frame in WARMUP_FRAMES + frames:
		var started := Time.get_ticks_usec()
		var sync_started := Time.get_ticks_usec()
		views.sync(horde)
		if frame >= WARMUP_FRAMES:
			sync_us += Time.get_ticks_usec() - sync_started
		var flight_started := Time.get_ticks_usec()
		_keep_flying(fireball, projectile_count, element, targets, rng)
		if frame >= WARMUP_FRAMES:
			flight_us += Time.get_ticks_usec() - flight_started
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
		if spell_load != null:
			spell_load.call("step", rng)
		if spell_fx != null:
			var every := CHAIN_EVERY_MS if spell_fx is ChainLightningFx else PULSE_EVERY_MS
			if Time.get_ticks_msec() - last_cast_ms >= every:
				last_cast_ms = Time.get_ticks_msec()
				casts += 1
				_cast(spell_fx, horde, casts % CRIT_EVERY == 0, false, rng)
		for number_index in NUMBERS_PER_FRAME:
			var at := Vector2(rng.randf() * AREA.x, rng.randf() * AREA.y)
			var number := number_scene.instantiate() as DamageNumber
			number.show_number(at, rng.randf() * 50.0, DamageNumberKind.Kind.DUNGEON_NORMAL)
			number_layer.add_child(number)
		await get_tree().process_frame
		if arguments.size() > 6 and arguments[6] != "-" and frame == WARMUP_FRAMES:
			if spell_fx != null:
				_cast(spell_fx, horde, true, true, rng)
				await get_tree().create_timer(SHOT_DELAY_S[spell_name]).timeout
			get_viewport().get_texture().get_image().save_png(arguments[6])
		if frame >= WARMUP_FRAMES:
			total_us += Time.get_ticks_usec() - started
			render_cpu_ms += RenderingServer.viewport_get_measured_render_time_cpu(viewport_rid)
			render_gpu_ms += RenderingServer.viewport_get_measured_render_time_gpu(viewport_rid)
	if spell_fx != null:
		print("Zauber %s: %d Würfe" % [spell_name, casts])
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
			"Aufteilung je Bild: Abgleich %.3f ms, Geschosse %.3f ms, Zeichnen CPU %.3f ms, GPU %.3f ms"
			% [
				sync_us / float(frames) / MICROSECONDS_PER_MS,
				flight_us / float(frames) / MICROSECONDS_PER_MS,
				render_cpu_ms / frames,
				render_gpu_ms / frames
			]
		)
	)
	get_tree().quit(0)


## Hält `count` Feuerbälle in der Luft: neue fliegen vom linken Rand nach rechts und schlagen am
## rechten Rand ein, mit `targets` schon am ersten getroffenen Gegner.
func _keep_flying(
	fireball: DungeonFireball,
	count: int,
	element: Element.Kind,
	targets: Array[TargetCandidate],
	rng: RandomNumberGenerator
) -> void:
	fireball.advance(FRAME_MS, targets, AREA)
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


## Die Optik des Start-Zaubers (`chain` oder `pulse`), sonst `null`.
func _build_spell_fx(spell_name: String) -> StartSpellFx:
	var abilities := GameState.game_content.dungeon.abilities
	var elements := GameState.game_content.element_config
	var ability_id := DungeonAbility.Id.FIREBALL
	match spell_name:
		"chain":
			ability_id = DungeonAbility.Id.CHAIN_LIGHTNING
		"pulse":
			ability_id = DungeonAbility.Id.PULSE
	var fx := StartSpellFx.create_for(ability_id, abilities, elements)
	if fx == null:
		return null
	fx.z_index = 4000
	add_child(fx)
	var ground_z := (
		abilities.chain_lightning.look.dungeon_ground_z_index
		if fx is ChainLightningFx
		else abilities.pulse.look.dungeon_ground_z_index
	)
	fx.put_ground_at(ground_z)
	return fx


## Ein Wurf: drei Ketten durch nahe Gegner (Ersatz für Verzweigung 3 und Gabelblitz 3) bzw. ein
## Puls in der Mitte. `with_repeat`: die erste Kette schlägt am Ende noch einmal von oben ein.
func _cast(
	fx: StartSpellFx,
	horde: EnemyHorde,
	is_crit: bool,
	with_repeat: bool,
	rng: RandomNumberGenerator
) -> void:
	var center := AREA / 2.0
	fx.set_crowd_size(horde.get_targets().size())
	if fx is PulseFx:
		var hits: Array[SpellImpact] = [
			SpellImpact.create(0, center, DamageRoll.create(1.0, is_crit))
		]
		fx.show_strike(center, center, hits, PULSE_RADIUS, Element.Kind.FIRE)
		return
	var targets := horde.get_targets()
	var used: Dictionary[int, bool] = {}
	for chain in CHAIN_COUNT:
		var at := center + Vector2.from_angle(rng.randf() * TAU) * 120.0
		var impacts: Array[SpellImpact] = []
		for link in CHAIN_LINKS:
			var nearest := _nearest_unused(targets, at, used)
			at = targets[nearest].position
			var roll := DamageRoll.create(1.0, is_crit and link == 0)
			impacts.append(SpellImpact.create(nearest, at, roll))
		if with_repeat and chain == 0:
			impacts.append(SpellImpact.create(0, at, DamageRoll.create(1.0, false), true))
		fx.show_strike(center, center, impacts, 0.0, Element.Kind.LIGHTNING)


func _nearest_unused(
	targets: Array[TargetCandidate], at: Vector2, used: Dictionary[int, bool]
) -> int:
	var best := -1
	for index in targets.size():
		if used.has(index):
			continue
		if (
			best < 0
			or (
				at.distance_squared_to(targets[index].position)
				< at.distance_squared_to(targets[best].position)
			)
		):
			best = index
	used[best] = true
	return best


## Ein kariertes Bodenbild über die ganze Fläche (unter Gegnern und Zaubern).
func _build_floor() -> Sprite2D:
	var image := Image.create(int(AREA.x), int(AREA.y), false, Image.FORMAT_RGB8)
	for tile_x in ceili(AREA.x / FLOOR_TILE_PX):
		for tile_y in ceili(AREA.y / FLOOR_TILE_PX):
			var tile := Rect2i(
				tile_x * FLOOR_TILE_PX, tile_y * FLOOR_TILE_PX, FLOOR_TILE_PX, FLOOR_TILE_PX
			)
			image.fill_rect(tile, FLOOR_COLORS[(tile_x + tile_y) % FLOOR_COLORS.size()])
	var floor_sprite := Sprite2D.new()
	floor_sprite.texture = ImageTexture.create_from_image(image)
	floor_sprite.centered = false
	floor_sprite.z_index = FLOOR_Z_INDEX
	return floor_sprite
