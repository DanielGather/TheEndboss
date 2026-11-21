class_name UiMotion
extends RefCounted
## Kleine Helfer für die Bewegung der Oberfläche (PRD UI-Überarbeitung 4; neu, ohne Vorbild in
## TheIdle). Zeiten und Maßstäbe kommen aus der `UiMotionConfig` des `InterfaceService`; mit
## „Animationen reduzieren“ springt alles sofort in den Endzustand. Bewegt werden nur Maßstab und
## Deckkraft, nie Größe oder Layout. Die Tweens laufen in echter Zeit (die Zeitlupe des Dungeons
## bremst sie nicht) und im pausierten Baum, wenn das Fenster dort läuft. Ein neuer Aufruf für
## dasselbe Fenster ersetzt den laufenden: Wer während des Schließens wieder öffnet, unterbricht es.

## Unter diesem Schlüssel merkt sich ein Fenster seinen laufenden Tween.
const _TWEEN_META: StringName = &"ui_motion_tween"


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


static func _show_fully(panel: Control, dimmer: Control) -> void:
	panel.scale = Vector2.ONE
	panel.modulate.a = 1.0
	dimmer.modulate.a = 1.0


## Ein neuer Tween am Fenster, parallel, in echter Zeit; er ersetzt den gemerkten.
static func _start(panel: Control) -> Tween:
	var tween := panel.create_tween().set_parallel(true).set_ignore_time_scale(true)
	panel.set_meta(_TWEEN_META, tween)
	return tween


## Hält den laufenden Tween des Fensters an. true = es war gerade in Bewegung.
static func _stop(panel: Control) -> bool:
	if not panel.has_meta(_TWEEN_META):
		return false
	var running := panel.get_meta(_TWEEN_META) as Tween
	panel.remove_meta(_TWEEN_META)
	if running == null or not running.is_valid() or not running.is_running():
		return false
	running.kill()
	return true
