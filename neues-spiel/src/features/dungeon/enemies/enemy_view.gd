@abstract class_name EnemyView
extends Node2D
## Die Ansicht eines Gegners im Dungeon (`acquireBodyGraphics`, `syncInstanceVisual` und
## `updateDebugOverlay` in EnemyController.ts in TheIdle): ein `Sprite2D`, dessen Ausschnitt das
## Bild des laufenden Clips ist. Was zu sehen ist (Clip, Bild, Blickrichtung, Position), entscheidet
## die Domain (`DungeonEnemy`); die Ansicht liest es in `sync` und zeichnet nur (Regel 5). Je
## Archetyp eine Szene mit einer Unterklasse (`skeleton_melee.tscn`, `skeleton_archer.tscn`,
## `ghostfire.tscn`), die sagt, welcher Clip gerade läuft.
##
## Zustände der Elemente (Brand, Kälte, eingefroren, Schock) zeigt der Shader der Zustände
## (`ConditionLookMaterial`, PRD Elemente und Zustände 6.5); ohne dessen Material und für Versengen
## bleibt der Farbton als Rückfall (`self_modulate`).
##
## Lage: Die Wurzel sitzt auf der Mitte der Hitbox (der Position der Logik), das Bild hängt mit
## seinem Anker am Fuß und wird um den Anker gespiegelt (negatives `scale.x`, wie bei der
## Spielfigur). Tiefe (M14): `z_index` = Höhe des Fußes plus Fußversatz (`EnemyBody.get_depth_y`),
## gerundet; die Spielfigur bekommt dieselbe Art Wert, Leichen liegen in einer Ebene darunter.
## Das Hitbox-Debug (M15) zeichnet ein eigener Knoten über allem (`EnemyDebugMarks`).

## Größter `z_index`, den Godot erlaubt (`RenderingServer.CANVAS_ITEM_Z_MAX`).
const MAX_Z_INDEX: int = 4096
## Nach so vielen Gegnern wiederholt sich der Versatz des Zustandsmusters.
const SEED_CYCLE: int = 97

## Der Gegner der Domain, den diese Ansicht zeigt.
var enemy: DungeonEnemy = null
## Ab welcher Höhe die Tiefe zählt (auf der unendlichen Karte die Oberkante des Spielbereichs).
var depth_origin_y: float = 0.0
## Das geteilte Material der Zustände (`null` = nur Farbton); vor dem Einhängen setzen.
var condition_material: ShaderMaterial = null
## In so vielen Millisekunden wächst der Eisblock beim Einfrieren zu (0 = sofort).
var freeze_grow_ms: float = 0.0

var _dungeon_config: DungeonConfig = null
## Was der Shader zuletzt bekommen hat (Zustände und Größe des Bildes): Nur bei einer Änderung wird
## das Material neu gesetzt (Leistung, 150 Gegner je Bild).
var _shown_conditions: Vector4 = Vector4.ZERO
var _shown_scale_y: float = 0.0
var _is_condition_shown: bool = false

@onready var _sprite: Sprite2D = %Sprite
@onready var _debug_marks: EnemyDebugMarks = %DebugMarks


## Gibt der Ansicht ihren Gegner und die Config (Debug-Farben). Vor dem Einhängen aufrufen.
func setup(shown_enemy: DungeonEnemy, dungeon_config: DungeonConfig) -> void:
	enemy = shown_enemy
	_dungeon_config = dungeon_config


func _ready() -> void:
	if enemy.elite != null:
		var marks := EliteMarks.new()
		marks.setup(enemy)
		add_child(marks)
	_sprite.centered = false
	_sprite.region_enabled = true
	if enemy.get_def().get_sprite().smooth_filter:
		_sprite.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR
	_debug_marks.view = self
	sync()


## Liest den Zustand des Gegners: Lage, Tiefe, Blickrichtung, Bild.
func sync() -> void:
	var sprite_def := enemy.get_def().get_sprite()
	position = enemy.position
	z_index = clampi(
		roundi(EnemyBody.get_depth_y(enemy.position, sprite_def) - depth_origin_y),
		-MAX_Z_INDEX,
		MAX_Z_INDEX
	)
	var size_scale := enemy.get_size_scale()
	_sprite.position = (
		(EnemyBody.get_foot(enemy.position, sprite_def) - enemy.position) * size_scale
	)
	_sprite.offset = -sprite_def.anchor_px
	_sprite.scale = (
		Vector2(sprite_def.scale * PlayerMovement.get_facing_sign(enemy.facing), sprite_def.scale)
		* size_scale
	)
	var clip := _get_clip()
	_sprite.texture = clip.sheet
	var frame_number := clip.frames[enemy.get_frame_index()]
	_sprite.region_rect = Rect2(SpriteSheetMath.get_frame_rect(frame_number, sprite_def.frame_size))
	var shown := ConditionStrengths.vector_of_enemy(enemy.conditions, freeze_grow_ms)
	if shown != _shown_conditions or _sprite.scale.y != _shown_scale_y:
		_shown_conditions = shown
		_shown_scale_y = _sprite.scale.y
		var strengths := ConditionStrengths.of_enemy(enemy.conditions, freeze_grow_ms)
		var pattern_seed := float(enemy.id % SEED_CYCLE)
		_is_condition_shown = ConditionLookMaterial.apply(
			_sprite, condition_material, strengths, pattern_seed
		)
	_sprite.self_modulate = Color.WHITE if _is_condition_shown else enemy.get_condition_tint()
	if _debug_marks.visible:
		_debug_marks.queue_redraw()


## Zeigt Hitbox, Anker (und je Art Mündung oder Strahlzone): Action `debug_toggle`, nur im
## Debug-Build.
func set_debug_visible(should_show: bool) -> void:
	_debug_marks.visible = should_show
	_debug_marks.queue_redraw()


func is_debug_visible() -> bool:
	return _debug_marks.visible


## Das Sprite (für Tests und Bilder).
func get_sprite() -> Sprite2D:
	return _sprite


## Zeichnet die Debug-Marken in `canvas` (Koordinaten relativ zur Mitte der Hitbox): Hitbox-Kreis
## und Anker; eine Unterklasse hängt ihre an.
func draw_debug(canvas: CanvasItem) -> void:
	var sprite_def := enemy.get_def().get_sprite()
	canvas.draw_arc(
		Vector2.ZERO,
		enemy.get_hitbox().radius,
		0.0,
		TAU,
		32,
		_dungeon_config.debug_hitbox_color,
		_dungeon_config.debug_line_width_px,
		true
	)
	var anchor := EnemyBody.get_foot(enemy.position, sprite_def) - enemy.position
	canvas.draw_circle(anchor, 2.0, _dungeon_config.debug_anchor_color)


## Der Clip, der gerade läuft (das Bild darin sagt `DungeonEnemy.get_frame_index`).
@abstract func _get_clip() -> SpriteClipDef
