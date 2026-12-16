class_name DungeonEnemies
extends Node2D
## Die Ansichten aller Gegner, ihrer Pfeile und Leichen (`EnemyController` in TheIdle ohne die
## Logik, die steht in `EnemyHorde`). `sync` gleicht jeden Frame mit der Horde ab: neu → Ansicht
## anlegen, vorhanden → nachführen, weg → entfernen (Muster der Boss-Ansichten, PATTERNS 31).
## Welche Szene ein Gegner bekommt, steht in `view_scenes` (Gegner-ID → Szene, je Archetyp eine).
##
## Ebenen: Leichen unter allem Lebenden, die Gegner nach Tiefe (`z_index`, dieselbe Skala wie die
## Spielfigur), Pfeile darüber, die Höhepunkte der Elemente über allem.
##
## Zustände (PRD Elemente und Zustände 6.5, Etappe 7a): Je Gegner vergleicht die Ansicht die
## Zustände mit dem letzten Bild (`ConditionSnapshot`): Beginnt ein Zustand, klingt sein Ton
## (`ConditionCues`); taut ein Gegner auf oder verschwindet er eingefroren, zerspringt der Eisblock;
## ein Krit auf einen geschockten Gegner holt einen Blitzeinschlag; ein übergesprungener Brand zeigt
## eine Flammenzunge (`ElementHighlightPool`).
##
## Reaktionen der Element-Karten (Splittertod, Thermoschock) zeigt `show_card_reactions` über allem
## (`CardReactionView`).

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
var _highlights: ElementHighlightPool = null
## Das Zersplittern der Frostlanze (`null` ohne ihren Look).
var _shatter_fx: FrostShatterFx = null
var _shatter_radius_px: float = 0.0
## Das Bild von Splittertod und Thermoschock (`null` ohne Spielinhalt).
var _card_reaction_view: CardReactionView = null
var _snapshots: Dictionary[int, ConditionSnapshot] = {}
## Je Gegner der Schlüssel seiner Zustände im letzten Bild (`ConditionSnapshot.key_of_enemy`).
var _condition_keys: Dictionary[int, int] = {}
var _freeze_grow_ms: float = 0.0

@onready var _corpse_layer: Node2D = %Corpses
@onready var _enemy_layer: Node2D = %Enemies
@onready var _arrow_layer: Node2D = %Arrows
@onready var _explosion_layer: Node2D = %Explosions


func _ready() -> void:
	add_child(_slime_view)
	_condition_material = ConditionLookMaterial.build(element_config, false)
	if element_config == null:
		return
	_highlights = ElementHighlightPool.create(element_config)
	_highlights.z_index = EnemyView.MAX_Z_INDEX
	add_child(_highlights)
	_add_shatter_fx()
	_add_card_reaction_view()
	var frost := element_config.get_element(Element.Kind.FROST)
	if frost != null and frost.look != null:
		_freeze_grow_ms = frost.look.freeze_grow_s * 1000.0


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


## Die Höhepunkte der Elemente (`null` ohne `element_config`).
func get_highlights() -> ElementHighlightPool:
	return _highlights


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
	if _highlights != null:
		_highlights.set_crowd_size(enemies.size())
	var seen: Dictionary[int, bool] = {}
	for enemy in enemies:
		seen[enemy.id] = true
		_show_condition_changes(enemy)
		var view: EnemyView = _enemy_views.get(enemy.id)
		if view != null:
			view.depth_origin_y = depth_origin_y
			view.sync()
			continue
		view = view_scenes[enemy.get_def().id].instantiate() as EnemyView
		view.setup(enemy, _dungeon_config)
		view.depth_origin_y = depth_origin_y
		view.condition_material = _condition_material
		view.freeze_grow_ms = _freeze_grow_ms
		_enemy_layer.add_child(view)
		view.set_debug_visible(_is_debug_visible)
		_enemy_views[enemy.id] = view
	for enemy_id: int in _enemy_views.keys():
		if not seen.has(enemy_id):
			_shatter_if_frozen(enemy_id, _enemy_views[enemy_id])
			_free_view(_enemy_views[enemy_id])
			_enemy_views.erase(enemy_id)


## Töne und Höhepunkte zu dem, was sich an den Zuständen des Gegners seit dem letzten Bild geändert
## hat.
func _show_condition_changes(enemy: DungeonEnemy) -> void:
	if _highlights == null:
		return
	var key := ConditionSnapshot.key_of_enemy(enemy.conditions)
	if _condition_keys.get(enemy.id, 0) == key:
		return
	_condition_keys[enemy.id] = key
	var now := ConditionSnapshot.of_enemy(enemy.conditions)
	var before: ConditionSnapshot = _snapshots.get(enemy.id)
	var changes := now.get_changes_since(before)
	var is_shattered := changes.has(ConditionSnapshot.Change.SHATTERED) and _shatter_fx != null
	for change in changes:
		ConditionCues.play(change)
		match change:
			ConditionSnapshot.Change.SHATTERED:
				if is_shattered:
					_shatter_fx.play(enemy.position, _shatter_radius_px)
			ConditionSnapshot.Change.THAWED:
				if not is_shattered:
					_highlights.play(Element.Kind.FROST, enemy.position, enemy.position)
			ConditionSnapshot.Change.SHOCK_CRIT:
				_highlights.play(Element.Kind.LIGHTNING, enemy.position, enemy.position)
			ConditionSnapshot.Change.BURN_CAUGHT:
				_highlights.play(Element.Kind.FIRE, now.burn_caught_from, enemy.position)
	_snapshots[enemy.id] = now


## Das Zersplittern der Frostlanze (PRD Zauber, Auslöser, Runenwörter 4.10) über den Gegnern, mit
## ihrem Umkreis; ohne Spielinhalt oder Look keins.
func _add_shatter_fx() -> void:
	var content := GameState.game_content
	if content == null or content.dungeon == null:
		return
	var lance := content.dungeon.abilities.frost_lance
	if lance == null or lance.look == null:
		return
	_shatter_radius_px = lance.shatter_radius_px
	_shatter_fx = FrostShatterFx.create(lance.look)
	_shatter_fx.z_index = EnemyView.MAX_Z_INDEX
	add_child(_shatter_fx)


## Das Zersplittern der Frostlanze (`null` ohne ihren Look).
func get_shatter_fx() -> FrostShatterFx:
	return _shatter_fx


## Das Bild von Splittertod und Thermoschock über den Gegnern; ohne Spielinhalt keins.
func _add_card_reaction_view() -> void:
	var content := GameState.game_content
	if content == null or content.dungeon == null:
		return
	var look := content.dungeon.abilities.card_reaction_look
	if look == null:
		return
	_card_reaction_view = CardReactionView.create(look)
	_card_reaction_view.z_index = EnemyView.MAX_Z_INDEX
	add_child(_card_reaction_view)


## Zeigt die ausgelösten Reaktionen der Element-Karten (`CardElementEffects.take_bursts`).
func show_card_reactions(bursts: Array[CardReactionBurst]) -> void:
	if _card_reaction_view == null or bursts.is_empty():
		return
	_card_reaction_view.show_bursts(bursts)


## Das Bild von Splittertod und Thermoschock (`null` ohne Spielinhalt).
func get_card_reaction_view() -> CardReactionView:
	return _card_reaction_view


## Ein Gegner ist weg (gestorben): War er eingefroren, zerspringt der Eisblock; hat ihn die
## Frostlanze im selben Bild zersplittert (und getötet), zeigt es ihr Zersplittern.
func _shatter_if_frozen(enemy_id: int, view: EnemyView) -> void:
	var last: ConditionSnapshot = _snapshots.get(enemy_id)
	_snapshots.erase(enemy_id)
	_condition_keys.erase(enemy_id)
	if last == null or not last.is_frozen:
		return
	var at := view.position
	var shatters := view.enemy.conditions.chill.shatter_count if view.enemy != null else 0
	if _shatter_fx != null and shatters > last.shatters:
		_shatter_fx.play(at, _shatter_radius_px)
		return
	_highlights.play(Element.Kind.FROST, at, at)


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
