class_name SpritePortrait
extends Control
## Ein Clip einer Figur in einem Control (PRD UI-Überarbeitung, Etappe 5; neu, ohne Vorbild in
## TheIdle): Kacheln und das Detailfenster zeigen damit einen Boss. Es ruht auf dem ersten Bild;
## solange `playing` an ist, läuft der Clip (wie `SpriteClipDef` es sagt), danach steht es wieder
## auf dem ersten Bild. Gezeichnet wird mittig mit Nearest, damit die Pixel scharf bleiben: in
## einem festen Maßstab, wenn einer gesetzt ist (Sprites haben viel leeren Rand, was übersteht,
## schneidet der Elternbereich ab), sonst ganzzahlig passend; nur wenn kein ganzes Bild passt, wird
## verkleinert.

## Der Clip läuft.
var playing: bool = false:
	set(should_play):
		playing = should_play and _clip != null
		_elapsed_ms = 0.0
		_frame_index = 0
		set_process(playing)
		queue_redraw()

var _clip: SpriteClipDef = null
var _frame_size: int = 0
## Fester Maßstab; 0 = passend zur Fläche (`compute_scale`).
var _pixel_scale: float = 0.0
var _frame_rects: Array[Rect2i] = []
var _elapsed_ms: float = 0.0
var _frame_index: int = 0


func _init() -> void:
	texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	set_process(false)


## Godot schaltet `_process` beim Eintritt in den Baum ein; es läuft aber nur, solange der Clip
## spielt.
func _ready() -> void:
	set_process(playing)


## Zeigt diesen Clip (Bildgröße des Sheets in Pixeln), ruhend auf dem ersten Bild; `pixel_scale`
## über 0 vergrößert fest, 0 passt das Bild in die Fläche ein. `smooth`: geglättet zeichnen (Linear)
## für Figuren, die keine Pixel-Art sind (`EnemySpriteDef.smooth_filter`).
func show_clip(
	clip: SpriteClipDef, frame_size: int, pixel_scale: float = 0.0, smooth: bool = false
) -> void:
	texture_filter = (
		CanvasItem.TEXTURE_FILTER_LINEAR if smooth else CanvasItem.TEXTURE_FILTER_NEAREST
	)
	_clip = clip
	_frame_size = frame_size
	_pixel_scale = pixel_scale
	_frame_rects = SpriteSheetMath.get_frame_rects(clip.frames, frame_size)
	playing = false


func get_clip() -> SpriteClipDef:
	return _clip


## Das Bild, das gerade zu sehen ist (0-basiert im Clip).
func get_frame_index() -> int:
	return _frame_index


## Der Maßstab, in dem das Bild gezeichnet wird.
func get_draw_scale() -> float:
	if _pixel_scale > 0.0:
		return _pixel_scale
	return compute_scale(size, _frame_size)


func _process(delta: float) -> void:
	_elapsed_ms += delta * 1000.0
	var frame_index := SpriteSheetMath.get_frame_index_at_time(
		_frame_rects.size(), _clip.fps, _clip.loop, _elapsed_ms
	)
	if frame_index != _frame_index:
		_frame_index = frame_index
		queue_redraw()


func _draw() -> void:
	if _clip == null or _frame_rects.is_empty():
		return
	var draw_size := Vector2.ONE * _frame_size * get_draw_scale()
	var draw_position := ((size - draw_size) / 2.0).round()
	draw_texture_rect_region(
		_clip.sheet, Rect2(draw_position, draw_size), Rect2(_frame_rects[_frame_index])
	)


## Der Maßstab, in dem ein Bild dieser Größe in die Fläche passt: ganzzahlig, wenn mindestens ein
## ganzes Bild passt, sonst kleiner.
static func compute_scale(area: Vector2, frame_size: int) -> float:
	var fit := minf(area.x, area.y) / frame_size
	if fit < 1.0:
		return fit
	return floorf(fit)
