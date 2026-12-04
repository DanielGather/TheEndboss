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
var _amount: float = 0.0
var _text: String = ""
var _kind: DamageNumberKind.Kind = DamageNumberKind.Kind.BOSS_NORMAL
## Element des Treffers (Farbe, PRD Elemente und Zustände 6.5) und ob er ein Krit auf ein
## geschocktes Ziel war (größer, eigenes Zeichen).
var _element: Element.Kind = Element.Kind.NONE
var _is_shock_crit: bool = false
## Wie weit über `_hit_position` die Zahl beginnt: im Boss-Kampf der Startpunkt der Config, im
## Dungeon 0 (der Aufrufer gibt die Stelle genau an).
var _spawn_offset_y_px: float = 0.0
var _style: DamageNumberStyle = null
## Eine eigene Schriftfarbe statt der Farbe der Art (`show_colored_text`).
var _has_color_override: bool = false
var _color_override: Color = Color.WHITE
var _age_ms: float = 0.0

@onready var _label: Label = %Label


## Sagt der Zahl, wo und was getroffen wurde. Wird vor dem Einhängen aufgerufen; angewendet wird es
## in `_ready()`.
## `element` färbt einen normalen Treffer, `is_shock_crit` macht einen Krit auf ein geschocktes Ziel
## größer.
func show_hit(
	hit_position: Vector2,
	damage_roll: DamageRoll,
	element: Element.Kind = Element.Kind.NONE,
	is_shock_crit: bool = false
) -> void:
	_hit_position = hit_position
	_amount = damage_roll.damage
	_kind = DamageNumberKind.for_hit(damage_roll)
	_element = element
	_is_shock_crit = is_shock_crit
	_spawn_offset_y_px = config.spawn_offset_y_px


## Eine Zahl im Dungeon: genau an `number_position` (Kopf des Gegners, über der Figur), in der Art
## `kind` (Treffer, Krit, Schaden an der Figur, Heilung). Vor dem Einhängen aufrufen.
func show_number(number_position: Vector2, amount: float, kind: DamageNumberKind.Kind) -> void:
	_hit_position = number_position
	_amount = amount
	_kind = kind
	_spawn_offset_y_px = 0.0


## Wie `show_number`, mit dem Element des Treffers und ob er ein Krit auf einen geschockten Gegner
## war. Vor dem Einhängen aufrufen.
func show_element_number(
	number_position: Vector2,
	amount: float,
	kind: DamageNumberKind.Kind,
	element: Element.Kind,
	is_shock_crit: bool
) -> void:
	show_number(number_position, amount, kind)
	_element = element
	_is_shock_crit = is_shock_crit


## Ein kurzer Text statt einer Zahl (Hinweis über der Figur). Vor dem Einhängen aufrufen.
func show_text(text_position: Vector2, text: String, kind: DamageNumberKind.Kind) -> void:
	show_number(text_position, 0.0, kind)
	_text = text


## Wie `show_text`, aber in `text_color` statt der Farbe der Art (z. B. „Truhe!“ in der Farbe ihrer
## Stufe). Vor dem Einhängen aufrufen.
func show_colored_text(
	text_position: Vector2, text: String, kind: DamageNumberKind.Kind, text_color: Color
) -> void:
	show_text(text_position, text, kind)
	_has_color_override = true
	_color_override = text_color


func _ready() -> void:
	_style = config.get_hit_style(_kind, _element, _is_shock_crit)
	_label.text = _text if not _text.is_empty() else _style.prefix + config.format_amount(_amount)
	var font_color := _color_override if _has_color_override else _style.color
	_label.add_theme_color_override(&"font_color", font_color)
	_label.add_theme_font_size_override(&"font_size", _style.font_size_px)
	_label.add_theme_color_override(&"font_outline_color", config.outline_color)
	_label.add_theme_constant_override(&"outline_size", config.outline_size_px)
	# Die Größe des Textes steht erst nach den Schrift-Überschreibungen fest: Der Text sitzt mit
	# seiner Mitte auf der Position der Zahl.
	_label.size = _label.get_minimum_size()
	_label.position = -_label.size / 2.0
	position = _hit_position - Vector2(0.0, _spawn_offset_y_px)


func _process(delta: float) -> void:
	advance(delta * 1000.0)


## Lässt Zeit vergehen: steigt, blendet aus und räumt sich am Ende der Dauer auf.
func advance(delta_ms: float) -> void:
	_age_ms += delta_ms
	var start_position := _hit_position - Vector2(0.0, _spawn_offset_y_px)
	position = start_position - Vector2(0.0, config.rise_distance_px * _style.get_progress(_age_ms))
	modulate.a = _style.get_alpha(_age_ms)
	if _age_ms >= _style.duration_ms:
		queue_free()
