class_name DungeonEnemies
extends Node2D
## Die Ansichten aller Gegner, ihrer Pfeile und Leichen (`EnemyController` in TheIdle ohne die
## Logik, die steht in `EnemyHorde`). `sync` gleicht jeden Frame mit der Horde ab: neu → Ansicht
## anlegen, vorhanden → nachführen, weg → entfernen (Muster der Boss-Ansichten, PATTERNS 31).
## Welche Szene ein Gegner bekommt, steht in `view_scenes` (Gegner-ID → Szene, je Archetyp eine).
##
## Ebenen: Leichen unter allem Lebenden, die Gegner nach Tiefe (`z_index`, dieselbe Skala wie die
## Spielfigur), Pfeile darüber.

## Die Szene der Ansicht je Gegner-ID (`EnemyDef.id`), z. B. "skeleton_melee" → skeleton_melee.tscn.
@export var view_scenes: Dictionary[String, PackedScene] = {}
## Die Szene eines Pfeils (`EnemyArrowView`).
@export var arrow_scene: PackedScene
## Die Elemente mit ihrem Aussehen (Zustände am Körper, `ConditionLookMaterial`); leer = nur
## Farbton.
@export var element_config: ElementConfig

## Ab welcher Höhe die Tiefe zählt (`DungeonArena.get_depth_origin_y`); die Welt setzt es je Bild.
var depth_origin_y: float = 0.0

var _dungeon_config: DungeonConfig = null
var _enemy_views: Dictionary[int, EnemyView] = {}
var _arrow_views: Dictionary[int, EnemyArrowView] = {}
var _corpse_views: Dictionary[int, EnemyCorpseView] = {}
var _explosion_views: Dictionary[DeathExplosion, ExplosionView] = {}
var _is_debug_visible: bool = false
var _slime_view: SlimeView = SlimeView.new()
var _condition_material: ShaderMaterial = null

@onready var _corpse_layer: Node2D = %Corpses
@onready var _enemy_layer: Node2D = %Enemies
@onready var _arrow_layer: Node2D = %Arrows
@onready var _explosion_layer: Node2D = %Explosions


func _ready() -> void:
	add_child(_slime_view)
	_condition_material = ConditionLookMaterial.build(element_config, false)


## Die Config des Laufs (Debug-Farben). Vor dem ersten `sync` aufrufen.
func setup(dungeon_config: DungeonConfig) -> void:
	_dungeon_config = dungeon_config


## Gleicht alle Ansichten mit der Horde ab.
func sync(horde: EnemyHorde) -> void:
	_sync_enemies(horde.get_enemies())
	_sync_arrows(horde.get_arrows())
	_sync_corpses(horde.get_corpses())
	_sync_explosions(horde.get_explosions())
	_slime_view.sync(horde.get_slime_field())


## Zeigt die Debug-Marken aller Gegner und Pfeile (Action `debug_toggle`, nur im Debug-Build).
func set_debug_visible(should_show: bool) -> void:
	_is_debug_visible = should_show
	for view: EnemyView in _enemy_views.values():
		view.set_debug_visible(should_show)
	for arrow_view: EnemyArrowView in _arrow_views.values():
		arrow_view.set_debug_visible(should_show)


func is_debug_visible() -> bool:
	return _is_debug_visible


## Die Ansicht des Gegners mit dieser Nummer, oder `null`.
func get_enemy_view(enemy_id: int) -> EnemyView:
	return _enemy_views.get(enemy_id)


## Klumpen, Spritzer und Pfützen der Spucker.
func get_slime_view() -> SlimeView:
	return _slime_view


func get_enemy_view_count() -> int:
	return _enemy_views.size()


func get_arrow_view_count() -> int:
	return _arrow_views.size()


func get_corpse_view_count() -> int:
	return _corpse_views.size()


func get_explosion_view_count() -> int:
	return _explosion_views.size()


func _sync_enemies(enemies: Array[DungeonEnemy]) -> void:
	var seen: Dictionary[int, bool] = {}
	for enemy in enemies:
		seen[enemy.id] = true
		var view: EnemyView = _enemy_views.get(enemy.id)
		if view != null:
			view.depth_origin_y = depth_origin_y
			view.sync()
			continue
		view = view_scenes[enemy.get_def().id].instantiate() as EnemyView
		view.setup(enemy, _dungeon_config)
		view.depth_origin_y = depth_origin_y
		view.condition_material = _condition_material
		_enemy_layer.add_child(view)
		view.set_debug_visible(_is_debug_visible)
		_enemy_views[enemy.id] = view
	for enemy_id: int in _enemy_views.keys():
		if not seen.has(enemy_id):
			_free_view(_enemy_views[enemy_id])
			_enemy_views.erase(enemy_id)


func _sync_arrows(arrows: Array[EnemyArrow]) -> void:
	var seen: Dictionary[int, bool] = {}
	for arrow in arrows:
		seen[arrow.id] = true
		var view: EnemyArrowView = _arrow_views.get(arrow.id)
		if view != null:
			view.sync()
			continue
		view = arrow_scene.instantiate() as EnemyArrowView
		view.setup(arrow, _dungeon_config)
		_arrow_layer.add_child(view)
		view.set_debug_visible(_is_debug_visible)
		_arrow_views[arrow.id] = view
	for arrow_id: int in _arrow_views.keys():
		if not seen.has(arrow_id):
			_free_view(_arrow_views[arrow_id])
			_arrow_views.erase(arrow_id)


func _sync_corpses(corpses: Array[EnemyCorpse]) -> void:
	var seen: Dictionary[int, bool] = {}
	for corpse in corpses:
		seen[corpse.id] = true
		var view: EnemyCorpseView = _corpse_views.get(corpse.id)
		if view != null:
			view.sync()
			continue
		view = EnemyCorpseView.new()
		view.setup(corpse)
		_corpse_layer.add_child(view)
		_corpse_views[corpse.id] = view
	for corpse_id: int in _corpse_views.keys():
		if not seen.has(corpse_id):
			_free_view(_corpse_views[corpse_id])
			_corpse_views.erase(corpse_id)


func _sync_explosions(explosions: Array[DeathExplosion]) -> void:
	var seen: Dictionary[DeathExplosion, bool] = {}
	for explosion in explosions:
		seen[explosion] = true
		var view: ExplosionView = _explosion_views.get(explosion)
		if view != null:
			view.sync()
			continue
		view = ExplosionView.new()
		view.setup(explosion)
		_explosion_layer.add_child(view)
		_explosion_views[explosion] = view
	for explosion: DeathExplosion in _explosion_views.keys():
		if not seen.has(explosion):
			_free_view(_explosion_views[explosion])
			_explosion_views.erase(explosion)


func _free_view(view: Node) -> void:
	view.get_parent().remove_child(view)
	view.queue_free()
