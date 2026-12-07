extends GutTest

# Item-Umbau Teil 3, Etappe 6 (PRD Boss-Ressourcen und Unikate 5.4): Die Optik des Selbstbrands.
# Brennt die lebende Figur, brennt die Kante der Lebensleiste über ihr (`SelfBurnEdge`, Shader und
# Funken), sie trägt Glut mit Licht (`SelfBurnEmbers`), und die Lebensleiste im HUD des Dungeons
# brennt mit (`self_burn_changed` → `DungeonHud.show_self_burn`). Ohne Brand und bei einer toten
# Figur nichts davon. „Animationen reduzieren“ hält das Material still, „Blitzen verringern“ dämpft
# es. Dazu die Akzentfarbe des Glutträgers: lesbar und deutlich anders als Seltenheit und Preis.

const BAR_SCENE: PackedScene = preload("res://src/features/boss_arena/player_health_bar.tscn")
const PLAYER_SCENE: PackedScene = preload("res://src/features/player/player_character.tscn")
const HUD_SCENE: PackedScene = preload("res://src/features/dungeon/ui/dungeon_hud.tscn")
const COMBAT_CONFIG_PATH: String = "res://src/config/player_combat_config.tres"
const LOOK_PATH: String = "res://src/config/combat/self_burn_look.tres"
const BEARER_PATH: String = "res://src/config/items/unique_ember_bearer.tres"
const GRID_UI_PATH: String = "res://src/config/inventory_grid_ui_config.tres"
const QUALITY_PATH: String = "res://src/config/crafting/quality_config.tres"
## So weit (Abstand im RGB-Würfel) muss die Akzentfarbe von ähnlichen Farben weg sein.
const MIN_COLOR_DISTANCE: float = 0.2

var _bar: PlayerHealthBar = null
var _player: PlayerCharacter = null
var _combat: PlayerCombatConfig = null
var _bearer: GridEquipmentItemDef = null
var _burn_events: Array[bool] = []


func before_each() -> void:
	_combat = load(COMBAT_CONFIG_PATH) as PlayerCombatConfig
	_bearer = load(BEARER_PATH) as GridEquipmentItemDef
	_player = PLAYER_SCENE.instantiate() as PlayerCharacter
	add_child_autofree(_player)
	_bar = BAR_SCENE.instantiate() as PlayerHealthBar
	add_child_autofree(_bar)
	_bar.setup(_combat.health_bar)
	_burn_events = []
	_bar.self_burn_changed.connect(func(is_burning: bool) -> void: _burn_events.append(is_burning))


func _burning_vitals() -> PlayerVitals:
	var rules := CharacterRules.create(_bearer.unique.rules)
	return PlayerVitals.create(200.0, _combat.barrier, rules)


func test_the_look_validates() -> void:
	assert_eq((load(LOOK_PATH) as SelfBurnLook).validate(), [] as Array[String])


func test_a_broken_look_is_refused() -> void:
	var look := SelfBurnLook.new()
	look.flame_height = 0.0
	look.band_share = 1.5
	look.spark_count = -1

	assert_eq(look.validate().size(), 3)


func test_a_burning_figure_burns_the_bar_and_carries_embers() -> void:
	_bar.follow(_player, _burning_vitals())

	assert_true(_bar.get_self_burn_edge().is_burning())
	assert_true(_bar.get_self_burn_edge().visible)
	assert_true(_bar.get_self_burn_embers().is_burning())
	assert_gt(_bar.get_self_burn_embers().get_light_energy(), 0.0, "mit Licht")
	assert_eq(_burn_events, [true] as Array[bool], "einmal gemeldet")


func test_without_the_rule_nothing_burns() -> void:
	_bar.follow(_player, PlayerVitals.create(200.0, _combat.barrier))

	assert_false(_bar.get_self_burn_edge().is_burning())
	assert_false(_bar.get_self_burn_edge().visible)
	assert_false(_bar.get_self_burn_embers().is_burning())
	assert_eq(_burn_events, [] as Array[bool])


func test_a_dead_figure_stops_burning() -> void:
	var vitals := _burning_vitals()
	_bar.follow(_player, vitals)
	vitals.take_lethal_damage()

	_bar.follow(_player, vitals)

	assert_false(_bar.get_self_burn_edge().is_burning())
	assert_false(_bar.get_self_burn_embers().is_burning())
	assert_eq(_burn_events, [true, false] as Array[bool])


func test_reduced_motion_stills_the_edge_and_reduced_flashing_dims_it() -> void:
	var look := load(LOOK_PATH) as SelfBurnLook

	var full := SelfBurnMaterial.create(look, false, false)
	var still := SelfBurnMaterial.create(look, true, false)
	var dimmed := SelfBurnMaterial.create(look, false, true)

	assert_eq(full.get_shader_parameter(&"flow_speed"), look.flow_speed)
	assert_eq(still.get_shader_parameter(&"flow_speed"), 0.0)
	assert_almost_eq(
		dimmed.get_shader_parameter(&"flicker") as float,
		look.flicker_amount * look.reduced_flash_factor,
		0.0001
	)
	assert_lt(
		dimmed.get_shader_parameter(&"strength") as float,
		full.get_shader_parameter(&"strength") as float
	)


func test_the_dungeon_hud_burns_its_life_bar_along() -> void:
	var hud := HUD_SCENE.instantiate() as DungeonHud
	add_child_autofree(hud)
	hud.show_hp(150.0, 200.0)

	hud.show_self_burn(true)
	assert_true(hud.is_self_burn_shown())
	hud.show_self_burn(false)
	assert_false(hud.is_self_burn_shown())


func test_the_bearer_accent_is_readable_and_distinct() -> void:
	var accent := _bearer.unique.accent_color
	var theme := load("res://src/ui/theme.tres") as Theme
	var background := (theme.get_stylebox(&"panel", &"TooltipPanel") as StyleBoxFlat).bg_color
	assert_gte(ColorContrast.ratio(accent, background), 4.5, "Text im Infokasten")

	var grid_ui := load(GRID_UI_PATH) as InventoryGridUiConfig
	var similar: Array[Color] = [
		load("res://src/config/gear/gear_affix_config.tres").unique.rarity_color,
		grid_ui.tooltip_danger_color,
	]
	for tier in (load(QUALITY_PATH) as QualityConfig).tiers:
		similar.append(tier.color)
	for other in similar:
		var distance := Vector3(accent.r - other.r, accent.g - other.g, accent.b - other.b).length()
		assert_gt(distance, MIN_COLOR_DISTANCE, "deutlich anders als %s" % other)
