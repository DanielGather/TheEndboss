class_name DungeonCamera
extends Camera2D
## Die Kamera des Dungeons: zeigt die ganze Welt passend zum Fenster und kann kurz wackeln (Puls des
## Feuersturms). Aus `DungeonWorld` herausgelöst, damit die Welt Platz behält.


## Zoomt so, dass die ganze Welt (`world_size`) ins Fenster passt (`view_size`).
func fit_to(view_size: Vector2, world_size: Vector2) -> void:
	zoom = Vector2.ONE * ArenaGeometry.compute_fit_zoom(view_size, world_size)


## Lässt die Kamera kurz wackeln: Der Versatz springt zufällig und klingt in `duration_ms`
## Millisekunden ab. Läuft in echter Zeit, also auch in der Zeitlupe.
func shake(strength_px: float, duration_ms: float) -> void:
	if strength_px <= 0.0 or duration_ms <= 0.0 or not is_inside_tree():
		return
	var shaking := create_tween().set_ignore_time_scale(true)
	shaking.tween_method(
		func(fade: float) -> void:
			offset = Vector2(randf_range(-1.0, 1.0), randf_range(-1.0, 1.0)) * strength_px * fade,
		1.0,
		0.0,
		duration_ms / 1000.0
	)
	shaking.tween_callback(func() -> void: offset = Vector2.ZERO)
