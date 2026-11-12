class_name SoulHungerBadge
extends Node2D
## Der Zähler des Seelenhungers neben der Boss-Leiste (PRD Boss3_Seelenhirte, Abschnitt 9.9): ein
## türkiser Kreis mit äußerem Ring und der Zahl der Stapel genau in der Mitte (`StatusBadge`), der
## beim neuen Stapel kurz aufblitzt. Ohne Stapel unsichtbar. Dazu, um den Boss kreisend, ein Funke
## je Stapel.

var _look: StatusLook = null
var _stacks: int = 0
var _orbit_s: float = 0.0
var _text: String = ""
## Größe des Symbols beim Aufblitzen (1 = normal); die Zahl bleibt dabei mittig.
var _badge_scale: float = 1.0


func setup(look: StatusLook) -> void:
	_look = look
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
	_text = _look.hunger_badge_format % stacks


## Der Text des Zählers.
func get_text() -> String:
	return _text


func _draw() -> void:
	for index in _stacks:
		var angle := TAU * (_look.hunger_spark_orbit_hz * _orbit_s + float(index) / _stacks)
		var spark := Vector2(cos(angle), sin(angle)) * _look.hunger_spark_orbit_radius
		draw_circle(spark, _look.hunger_spark_size, _look.hunger_spark_color)
	# Das Aufblitzen vergrößert Kreis und Zahl um die Mitte des Symbols.
	var center := _look.hunger_badge_offset
	draw_set_transform(center, 0.0, Vector2.ONE * _badge_scale)
	StatusBadge.draw(
		self,
		_look,
		Vector2.ZERO,
		_look.hunger_badge_radius,
		_look.hunger_badge_color,
		_look.hunger_badge_ring_color,
		_text
	)
	draw_set_transform(Vector2.ZERO)


func _flash() -> void:
	var half_s := _look.badge_flash_ms / 2000.0
	var flash := create_tween()
	flash.tween_property(self, "_badge_scale", _look.badge_flash_scale, half_s)
	flash.tween_property(self, "_badge_scale", 1.0, half_s)
