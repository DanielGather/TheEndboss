class_name DamageNumber
extends Node2D
## Eine Schadenszahl über der Einschlagstelle (`EffectsManager.damageNumber` und
## `BossGame.showDamageNumber` in TheIdle), in der einfachen Form der Phase 7b (die Politur, also
## Pop, Wackeln und Pool, kommt in Phase 9): Sie erscheint `spawn_offset_y_px` über dem Treffer,
## steigt `rise_distance_px` nach oben, bleibt bis zum Ausblenden voll sichtbar, blendet aus und
## räumt sich auf. Ein Krit ist größer, gelb und länger zu sehen (Art: `DamageNumberKind`).
##
## Sie rechnet nichts Eigenes: Stil und Deckkraft kommen aus `DamageNumberStyle` (Config:
## `DamageNumberConfig`), die Szene setzt sie um. `advance` ist die testbare Stelle, `_process`
## ruft nur sie (die Zahl ist Optik, deshalb das echte Delta der Engine und nicht das gedeckelte).

## Stil je Art, Aufstieg, Startpunkt und Rand.
@export var config: DamageNumberConfig

var _hit_position: Vector2 = Vector2.ZERO
var _damage_roll: DamageRoll = null
var _style: DamageNumberStyle = null
var _age_ms: float = 0.0

@onready var _label: Label = %Label


## Sagt der Zahl, wo und was getroffen wurde. Wird vor dem Einhängen aufgerufen; angewendet wird es
## in `_ready()`.
func show_hit(hit_position: Vector2, damage_roll: DamageRoll) -> void:
	_hit_position = hit_position
	_damage_roll = damage_roll


func _ready() -> void:
	_style = config.get_style(DamageNumberKind.for_hit(_damage_roll))
	_label.text = Stats.format_stat_value(Stats.StatFormat.NUMBER, _damage_roll.damage)
	_label.add_theme_color_override(&"font_color", _style.color)
	_label.add_theme_font_size_override(&"font_size", _style.font_size_px)
	_label.add_theme_color_override(&"font_outline_color", config.outline_color)
	_label.add_theme_constant_override(&"outline_size", config.outline_size_px)
	# Die Größe des Textes steht erst nach den Schrift-Überschreibungen fest: Der Text sitzt mit
	# seiner Mitte auf der Position der Zahl.
	_label.size = _label.get_minimum_size()
	_label.position = -_label.size / 2.0
	position = _hit_position - Vector2(0.0, config.spawn_offset_y_px)


func _process(delta: float) -> void:
	advance(delta * 1000.0)


## Lässt Zeit vergehen: steigt, blendet aus und räumt sich am Ende der Dauer auf.
func advance(delta_ms: float) -> void:
	_age_ms += delta_ms
	var start_position := _hit_position - Vector2(0.0, config.spawn_offset_y_px)
	position = start_position - Vector2(0.0, config.rise_distance_px * _style.get_progress(_age_ms))
	modulate.a = _style.get_alpha(_age_ms)
	if _age_ms >= _style.duration_ms:
		queue_free()
