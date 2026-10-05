class_name BossArena
extends FullscreenFeature
## Die Boss-Arena (`BossArenaScreen.tsx` und `BossGame.ts` in TheIdle), Phase 7a: Boden, Spielfigur
## und Bildeinpassung. Die Arena rechnet in den festen Einheiten der `ArenaConfig` (1800 x 1013);
## eine `Camera2D` passt sie ins Fenster ein (Beschluss 12, Ersatz für `computeArenaViewport`),
## was nicht 16:9 passt, füllt die Randfarbe der Config. Boss, Angriffe und Kampfablauf kommen in
## 7b bis 7d.
##
## Sie ist ein Echtzeit-Lauf: `run_frame` liest die Eingabe (`Input.get_vector` auf den Actions
## `move_*`), deckelt das Delta auf `max_frame_delta_ms` der `GameConfig` (Beschluss 24) und lässt
## die Figur einen Schritt gehen. Die Geschwindigkeit ist `get_final_stats().move_speed` (Regel 9);
## die Arena liest sie neu, wenn `GameState.stats_changed` kommt, statt einen Wert festzuhalten.
## Esc (Action `ui_cancel`) meldet `exit_requested`, ein Pausenmenü kommt in Phase 10. Das Overlay
## mit Hitbox, Körpermitte und Mündungspunkt schaltet `debug_toggle` um, nur im Debug-Build.

## Größe, Farben und Startposition der Arena.
@export var arena_config: ArenaConfig

## Das Tempo der Figur in Einheiten pro Sekunde, aus den Endwerten.
var _move_speed: float = 0.0

@onready var _camera: Camera2D = %Camera
@onready var _player: PlayerCharacter = %Player
@onready var _floor: ColorRect = %Floor
@onready var _letterbox_fill: ColorRect = %LetterboxFill


func _ready() -> void:
	_floor.position = Vector2.ZERO
	_floor.size = arena_config.get_size()
	_floor.color = arena_config.background_color
	_letterbox_fill.color = arena_config.letterbox_color
	_camera.position = arena_config.get_size() / 2.0
	_player.place_at(arena_config.get_player_start_position())
	apply_debug_availability()
	_refresh_move_speed()
	GameState.stats_changed.connect(_refresh_move_speed)
	get_viewport().size_changed.connect(_on_viewport_size_changed)
	fit_camera_to(get_viewport().get_visible_rect().size)


func _process(delta: float) -> void:
	run_frame(delta)


## Esc schließt, `debug_toggle` schaltet das Overlay um (nur im Debug-Build).
func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed(&"ui_cancel"):
		# Zuerst als erledigt markieren: Wer schließt, nimmt die Arena aus dem Baum, danach gibt es
		# keinen Viewport mehr.
		get_viewport().set_input_as_handled()
		exit_requested.emit()
	elif event.is_action_pressed(&"debug_toggle"):
		get_viewport().set_input_as_handled()
		toggle_debug()


## Ein Frame: Eingabe lesen, Delta deckeln, die Figur einen Schritt gehen lassen. `raw_delta_s` ist
## das Delta der Engine in Sekunden.
func run_frame(raw_delta_s: float) -> void:
	var max_frame_delta_ms := GameState.game_content.game_config.max_frame_delta_ms
	var delta_ms := FrameDelta.cap_ms(raw_delta_s * 1000.0, max_frame_delta_ms)
	var movement_input := Input.get_vector(&"move_left", &"move_right", &"move_up", &"move_down")
	_player.advance(delta_ms, movement_input, _move_speed, arena_config.get_size())


## Passt die Arena in eine Fläche dieser Größe ein: Die Kamera sitzt in der Mitte der Arena, ihr
## Zoom ist der größte, bei dem noch die ganze Arena zu sehen ist.
func fit_camera_to(view_size: Vector2) -> void:
	_camera.zoom = Vector2.ONE * ArenaGeometry.compute_fit_zoom(view_size, arena_config.get_size())


## Schaltet das Debug-Overlay um. Im Release-Build tut es nichts (Regel 10).
func toggle_debug(is_debug_build: bool = OS.is_debug_build()) -> void:
	if not is_debug_build:
		return
	_player.set_debug_visible(not _player.is_debug_visible())


## Im Release-Build ist das Overlay aus, auch wenn die Config es einschaltet.
func apply_debug_availability(is_debug_build: bool = OS.is_debug_build()) -> void:
	if not is_debug_build:
		_player.set_debug_visible(false)


## Das Tempo steht in den Endwerten (Regel 9): Ausrüstung im aktiven Raster zählt.
func _refresh_move_speed() -> void:
	_move_speed = GameState.get_final_stats().move_speed.total


func _on_viewport_size_changed() -> void:
	fit_camera_to(get_viewport().get_visible_rect().size)
