class_name BerserkView
extends Node2D
## Der Berserker in der Szene (PRD Boss3_Seelenhirte, Abschnitt 9.9): eine rote Zauberleiste über
## dem Boss, die Arena-Färbung wächst mit dem Zauber, ein weißer Blitz über der ganzen Arena, wenn
## er fertig ist. Tönung des Körpers und Kamerawackeln beim Start macht der Boss. Die Ansicht führt
## nur aus; den Zustand gibt die Domain (`Berserk`). Alle Werte stehen in der `StatusLook`.

var _look: StatusLook = null
var _tint: AreaTelegraph = null
var _bar: EntityHealthBar = null
var _flash: Polygon2D = null


## Gibt der Ansicht ihre Optik, die Fläche der Arena-Färbung und die Szene der Leiste. Wird nach
## dem Einhängen aufgerufen.
func setup(look: StatusLook, tint: AreaTelegraph, health_bar_scene: PackedScene) -> void:
	_look = look
	_tint = tint
	_tint.setup(look.berserk_tint_color)
	_bar = health_bar_scene.instantiate() as EntityHealthBar
	add_child(_bar)
	_bar.setup(look.berserk_cast_bar)
	_bar.visible = false
	_flash = Polygon2D.new()
	_flash.color = look.berserk_flash_color
	_flash.visible = false
	add_child(_flash)


## Zeigt den Berserker (oder nichts, solange er nicht läuft) am Boss und in der Arena dieser Größe.
func show_berserk(berserk: Berserk, boss_position: Vector2, arena_size: Vector2) -> void:
	if berserk.consume_completed():
		_play_flash(arena_size)
	if not berserk.is_active():
		_bar.visible = false
		return
	_bar.visible = true
	_bar.position = boss_position
	_bar.show_fraction(berserk.get_progress())
	_tint.show_progress(berserk.get_progress(), arena_size)


## Leiste und Färbung verschwinden (der Boss ist besiegt).
func clear() -> void:
	_bar.visible = false
	_tint.show_progress(0.0, Vector2.ZERO)


func is_bar_visible() -> bool:
	return _bar.visible


func is_flash_visible() -> bool:
	return _flash.visible


## Der Zauber ist fertig: ein Blitz über der ganzen Arena, der verblasst.
func _play_flash(arena_size: Vector2) -> void:
	_flash.polygon = PackedVector2Array(
		[Vector2.ZERO, Vector2(arena_size.x, 0.0), arena_size, Vector2(0.0, arena_size.y)]
	)
	_flash.visible = true
	_flash.modulate.a = 1.0
	if not is_inside_tree():
		_flash.visible = false
		return
	var fade := create_tween()
	fade.tween_property(_flash, "modulate:a", 0.0, _look.berserk_flash_ms / 1000.0)
	fade.tween_callback(func() -> void: _flash.visible = false)
