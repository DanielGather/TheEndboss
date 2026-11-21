extends GutTest

# Neu, ohne TS-Vorlage (PRD UI-Überarbeitung, Nachtrag zu Etappe 1): Godot erzeugt Schrift für den
# Maßstab des Fensters (UI-Größe 100 % = 0,8). Die Kamera eines Kampfes vergrößert die Welt wieder
# (Boss-Arena 1,33); ohne Ausgleich wären Lebensbalken-Texte und Schadenszahlen hochskaliert und
# unscharf (Daniel, 21.11.2026). `WorldTextOversampling` hebt die Schrift-Auflösung des Fensters
# auf die der Welt, solange sie zu sehen ist, und gibt sie beim Verlassen zurück.


func test_without_zoom_the_window_keeps_its_own_text_resolution() -> void:
	assert_eq(WorldTextOversampling.compute_override(0.8, 1.0), 0.0)
	assert_eq(WorldTextOversampling.compute_override(0.8, 0.8), 0.0)


func test_a_zooming_camera_raises_the_text_resolution() -> void:
	assert_almost_eq(WorldTextOversampling.compute_override(0.8, 1.3333), 1.06664, 0.0001)


func test_in_a_world_the_viewport_follows_the_camera_and_resets_on_exit() -> void:
	var container := SubViewportContainer.new()
	add_child_autofree(container)
	var viewport := SubViewport.new()
	container.add_child(viewport)
	var camera := Camera2D.new()
	camera.zoom = Vector2.ONE * 1.5
	viewport.add_child(camera)
	var sharpener := WorldTextOversampling.new()
	sharpener.camera = camera
	viewport.add_child(sharpener)

	await wait_process_frames(2)

	var screen_scale := viewport.get_screen_transform().get_scale().x
	assert_almost_eq(viewport.oversampling_override, screen_scale * 1.5, 0.0001)
	viewport.remove_child(sharpener)
	sharpener.free()
	assert_eq(viewport.oversampling_override, 0.0)


func test_it_keeps_working_while_the_game_is_paused() -> void:
	var sharpener := WorldTextOversampling.new()
	sharpener.camera = Camera2D.new()
	add_child_autofree(sharpener.camera)
	add_child_autofree(sharpener)

	assert_eq(sharpener.process_mode, Node.PROCESS_MODE_ALWAYS)
