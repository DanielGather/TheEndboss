class_name SoulHungerBadge
extends Node2D
## Der Zähler des Seelenhungers neben der Boss-Leiste (PRD Boss3_Seelenhirte, Abschnitt 9.9): ein
## türkiser Kreis mit der Zahl der Stapel, der beim neuen Stapel kurz aufblitzt. Ohne Stapel
## unsichtbar. Dazu, um den Boss kreisend, ein Funke je Stapel.

var _look: StatusLook = null
var _stacks: int = 0
var _orbit_s: float = 0.0
var _label: Label


func setup(look: StatusLook) -> void:
	_look = look
	_label = Label.new()
	_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	_label.add_theme_font_size_override(&"font_size", look.badge_font_size_px)
	_label.add_theme_color_override(&"font_color", look.badge_font_color)
	var size := Vector2.ONE * look.hunger_badge_radius * 2.0
	_label.size = size
	_label.position = look.hunger_badge_offset - size / 2.0
	add_child(_label)
	visible = false


func _process(delta: float) -> void:
	_orbit_s += delta
	queue_redraw()


## Zeigt die Stapel an der Körpermitte `at`; ein neuer Stapel lässt das Symbol aufblitzen.
func show_stacks(stacks: int, at: Vector2) -> void:
	position = at
	if stacks > _stacks and is_inside_tree():
		_flash()
	_stacks = stacks
	visible = stacks > 0
	set_process(visible)
	_label.text = _look.hunger_badge_format % stacks


## Der Text des Zählers.
func get_text() -> String:
	return _label.text


func _draw() -> void:
	draw_circle(_look.hunger_badge_offset, _look.hunger_badge_radius, _look.hunger_badge_color)
	for index in _stacks:
		var angle := TAU * (_look.hunger_spark_orbit_hz * _orbit_s + float(index) / _stacks)
		var spark := Vector2(cos(angle), sin(angle)) * _look.hunger_spark_orbit_radius
		draw_circle(spark, _look.hunger_spark_size, _look.hunger_spark_color)


func _flash() -> void:
	var half_s := _look.badge_flash_ms / 2000.0
	_label.pivot_offset = _label.size / 2.0
	var flash := create_tween()
	flash.tween_property(_label, "scale", Vector2.ONE * _look.badge_flash_scale, half_s)
	flash.tween_property(_label, "scale", Vector2.ONE, half_s)
