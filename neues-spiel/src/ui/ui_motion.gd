class_name UiMotion
extends RefCounted
## Kleine Helfer für die Bewegung der Oberfläche (PRD UI-Überarbeitung 4; neu, ohne Vorbild in
## TheIdle). Zeiten und Maßstäbe kommen aus der `UiMotionConfig` des `InterfaceService`; mit
## „Animationen reduzieren“ springt alles sofort in den Endzustand. Bewegt werden nur Maßstab und
## Deckkraft, nie Größe oder Layout. Die Tweens laufen in echter Zeit (die Zeitlupe des Dungeons
## bremst sie nicht) und im pausierten Baum, wenn das Control dort läuft. Ein neuer Aufruf für
## dasselbe Control ersetzt den laufenden: Wer während des Schließens wieder öffnet, unterbricht es.

## Unter diesem Schlüssel merkt sich ein Control seinen laufenden Tween.
const _TWEEN_META: StringName = &"ui_motion_tween"
## Hover läuft neben dem Erscheinen (eigener Schlüssel), damit es das Einblenden nicht abbricht.
const _HOVER_META: StringName = &"ui_motion_hover_tween"
## Aufleuchten läuft neben Hover und Erscheinen.
const _FLASH_META: StringName = &"ui_motion_flash_tween"


## Zoomt ein Fenster auf: Es wächst aus seiner Mitte von `window_start_scale` auf 1 und blendet ein,
## der Abdunkler dahinter blendet mit ein. Unterbricht es ein Schließen, geht es von dort weiter.
static func pop_in(panel: Control, dimmer: Control) -> void:
	panel.pivot_offset_ratio = Vector2(0.5, 0.5)
	var was_moving := _stop(panel)
	var motion := InterfaceService.get_motion()
	if InterfaceService.is_motion_reduced():
		_show_fully(panel, dimmer)
		return
	if not was_moving:
		panel.scale = Vector2.ONE * motion.window_start_scale
		panel.modulate.a = 0.0
		dimmer.modulate.a = 0.0
	var tween := _start(panel).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
	tween.tween_property(panel, ^"scale", Vector2.ONE, motion.window_open_duration_s)
	tween.tween_property(panel, ^"modulate:a", 1.0, motion.window_open_duration_s)
	tween.tween_property(dimmer, ^"modulate:a", 1.0, motion.window_open_duration_s)


## Zoomt ein Fenster zu (schneller als das Öffnen) und ruft danach `on_closed` (dort wird es
## versteckt). Mit „Animationen reduzieren“ sofort.
static func pop_out(panel: Control, dimmer: Control, on_closed: Callable) -> void:
	panel.pivot_offset_ratio = Vector2(0.5, 0.5)
	_stop(panel)
	var motion := InterfaceService.get_motion()
	if InterfaceService.is_motion_reduced():
		_show_fully(panel, dimmer)
		on_closed.call()
		return
	var tween := _start(panel).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_IN)
	var end_scale := Vector2.ONE * motion.window_start_scale
	tween.tween_property(panel, ^"scale", end_scale, motion.window_close_duration_s)
	tween.tween_property(panel, ^"modulate:a", 0.0, motion.window_close_duration_s)
	tween.tween_property(dimmer, ^"modulate:a", 0.0, motion.window_close_duration_s)
	tween.chain().tween_callback(on_closed)


## Lässt ein Control kurz aufleuchten (Freischalten, Wahl): `self_modulate` springt auf
## `flash_brightness` und klingt in `flash_duration_s` zurück. Mit „Animationen reduzieren“ nichts.
static func flash(control: Control) -> void:
	_stop(control, _FLASH_META)
	control.self_modulate = Color.WHITE
	if InterfaceService.is_motion_reduced():
		return
	var motion := InterfaceService.get_motion()
	var bright := motion.flash_brightness
	control.self_modulate = Color(bright, bright, bright, 1.0)
	var tween := _start(control, _FLASH_META).set_trans(Tween.TRANS_CUBIC)
	tween.set_ease(Tween.EASE_OUT)
	tween.tween_property(control, ^"self_modulate", Color.WHITE, motion.flash_duration_s)


## Lässt eine Zahl von `from` bis `to` zählen (ease-out); `formatter` macht aus einer Zahl den Text.
## Ist das Ziel ganz, zählt sie in ganzen Schritten. Mit „Animationen reduzieren“ (oder ohne
## Änderung) steht sofort der Endwert da.
static func count_up(label: Label, from: float, to: float, formatter: Callable) -> void:
	_stop(label)
	if InterfaceService.is_motion_reduced() or is_equal_approx(from, to):
		label.text = formatter.call(to)
		return
	var is_whole := is_equal_approx(to, roundf(to))
	var show_step := func(value: float) -> void:
		label.text = formatter.call(roundf(value) if is_whole else value)
	show_step.call(from)
	var tween := _start(label).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
	tween.tween_method(show_step, from, to, InterfaceService.get_motion().count_up_duration_s)


## Lässt einen Marker zu diesem Rechteck gleiten (Lage und Größe; der Marker ist kein Kind eines
## Containers, sonst setzte der Container beides zurück).
static func slide_to(marker: Control, target: Rect2) -> void:
	_stop(marker)
	if InterfaceService.is_motion_reduced():
		marker.position = target.position
		marker.size = target.size
		return
	var duration_s := InterfaceService.get_motion().marker_move_duration_s
	var tween := _start(marker).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
	tween.tween_property(marker, ^"position", target.position, duration_s)
	tween.tween_property(marker, ^"size", target.size, duration_s)


## Setzt einen Marker sofort auf dieses Rechteck und hält eine laufende Bewegung an.
static func jump_to(marker: Control, target: Rect2) -> void:
	_stop(marker)
	marker.position = target.position
	marker.size = target.size


## Blendet eine neue Seite ein: Sie kommt von `page_slide_px` weiter unten an ihren Platz und wird
## deckend. Erst aufrufen, wenn ihr Container sie platziert hat (die Hauptszene ruft es verzögert).
static func fade_slide_in(page: Control) -> void:
	_stop(page)
	var motion := InterfaceService.get_motion()
	var end_position := page.position
	if InterfaceService.is_motion_reduced():
		page.modulate.a = 1.0
		return
	page.modulate.a = 0.0
	page.position = end_position + Vector2(0.0, motion.page_slide_px)
	var tween := _start(page).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
	tween.tween_property(page, ^"position", end_position, motion.page_fade_duration_s)
	tween.tween_property(page, ^"modulate:a", 1.0, motion.page_fade_duration_s)


## Hebt ein Control bei Hover oder Fokus leicht an (`tile_hover_scale`) oder lässt es zurück; es
## wächst aus seiner Mitte.
static func hover(control: Control, is_hovered: bool) -> void:
	control.pivot_offset_ratio = Vector2(0.5, 0.5)
	_stop(control, _HOVER_META)
	var motion := InterfaceService.get_motion()
	var target := Vector2.ONE * (motion.tile_hover_scale if is_hovered else 1.0)
	if InterfaceService.is_motion_reduced():
		control.scale = target
		return
	var tween := _start(control, _HOVER_META).set_trans(Tween.TRANS_CUBIC)
	tween.set_ease(Tween.EASE_OUT)
	tween.tween_property(control, ^"scale", target, motion.tile_hover_duration_s)


## Lässt Controls nacheinander erscheinen (Kacheln): Jedes blendet ein und wächst aus
## `tile_appear_scale`, das nächste `tile_stagger_step_s` später.
static func stagger_in(controls: Array[Control]) -> void:
	var motion := InterfaceService.get_motion()
	for index in controls.size():
		var control := controls[index]
		control.pivot_offset_ratio = Vector2(0.5, 0.5)
		_stop(control)
		if InterfaceService.is_motion_reduced():
			control.modulate.a = 1.0
			control.scale = Vector2.ONE
			continue
		control.modulate.a = 0.0
		control.scale = Vector2.ONE * motion.tile_appear_scale
		var delay_s := motion.tile_stagger_step_s * index
		var duration_s := motion.tile_appear_duration_s
		var tween := _start(control).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
		tween.tween_property(control, ^"modulate:a", 1.0, duration_s).set_delay(delay_s)
		tween.tween_property(control, ^"scale", Vector2.ONE, duration_s).set_delay(delay_s)


static func _show_fully(panel: Control, dimmer: Control) -> void:
	panel.scale = Vector2.ONE
	panel.modulate.a = 1.0
	dimmer.modulate.a = 1.0


## Ein neuer Tween am Control, parallel, in echter Zeit; er ersetzt den unter `key` gemerkten.
static func _start(control: Control, key: StringName = _TWEEN_META) -> Tween:
	var tween := control.create_tween().set_parallel(true).set_ignore_time_scale(true)
	control.set_meta(key, tween)
	return tween


## Hält den laufenden Tween des Controls unter `key` an. true = es war gerade in Bewegung.
static func _stop(control: Control, key: StringName = _TWEEN_META) -> bool:
	if not control.has_meta(key):
		return false
	var running := control.get_meta(key) as Tween
	control.remove_meta(key)
	if running == null or not running.is_valid() or not running.is_running():
		return false
	running.kill()
	return true
