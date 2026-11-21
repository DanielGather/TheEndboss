class_name DisplayAdapter
extends RefCounted
## Alles, was das Fenster des Betriebssystems betrifft (Regel 3: `DisplayServer` kommt nur in
## `adapters/` vor): zwischen Vollbild und Fenster umschalten und den Maßstab der Oberfläche setzen
## (UI-Größe). Das Spiel startet im Vollbild (`project.godot`); F11 oder Alt+Enter (Action
## `toggle_fullscreen`) schalten um. Der Rest des Spiels sieht nur diese Schnittstelle.
##
## Die Entscheidungen sind reine Funktionen (`next_window_mode`, `compute_windowed_size`,
## `compute_windowed_position`) und getestet; nur `toggle_fullscreen` spricht mit `DisplayServer`.
## In einem Test-Lauf ohne Fenster bewirkt es nichts.

## Größe und Lage des Fensters nach dem Zurückschalten (der Bruchteil des Bildschirms).
var config: DisplayConfig = null


func _init(display_config: DisplayConfig = null) -> void:
	config = display_config if display_config != null else DisplayConfig.new()


## Der Modus, in den ein Fenster im Modus `current_mode` beim Umschalten wechselt: ein Vollbild geht
## ins Fenster zurück, alles andere (Fenster, maximiert, minimiert) ins exklusive Vollbild. Nicht
## der rahmenlose Modus: Der macht das Fenster unter Windows 2 px größer als den Bildschirm, und mit
## dem OpenGL-Renderer blieben die obersten Pixelzeilen ungezeichnet und flackerten (Daniel,
## 21.11.2026).
static func next_window_mode(current_mode: DisplayServer.WindowMode) -> DisplayServer.WindowMode:
	if is_fullscreen_mode(current_mode):
		return DisplayServer.WINDOW_MODE_WINDOWED
	return DisplayServer.WINDOW_MODE_EXCLUSIVE_FULLSCREEN


static func is_fullscreen_mode(window_mode: DisplayServer.WindowMode) -> bool:
	return (
		window_mode == DisplayServer.WINDOW_MODE_FULLSCREEN
		or window_mode == DisplayServer.WINDOW_MODE_EXCLUSIVE_FULLSCREEN
	)


## Die Fenstergröße: der Bruchteil des nutzbaren Bildschirms, auf ganze Pixel gerundet, mindestens
## ein Pixel.
static func compute_windowed_size(usable_screen_size: Vector2i, screen_fraction: float) -> Vector2i:
	return Vector2i(
		maxi(1, roundi(usable_screen_size.x * screen_fraction)),
		maxi(1, roundi(usable_screen_size.y * screen_fraction))
	)


## Die Mitte des nutzbaren Bildschirms: Position der linken oberen Fensterecke.
static func compute_windowed_position(usable_screen: Rect2i, window_size: Vector2i) -> Vector2i:
	return usable_screen.position + (usable_screen.size - window_size) / 2


## Setzt den Maßstab der Oberfläche (UI-Größe, PRD UI-Überarbeitung 3) für dieses Fenster. Dungeon
## und Arena passen ihre Kamera über `size_changed` selbst an, die Spielwelt bleibt gleich groß.
func apply_content_scale(window: Window, factor: float) -> void:
	window.content_scale_factor = factor


## Schaltet zwischen Vollbild und Fenster um. Beim Zurückschalten bekommt das Fenster den
## eingestellten Bruchteil des Bildschirms, auf dem es liegt, und steht in dessen Mitte.
func toggle_fullscreen() -> void:
	var next_mode := next_window_mode(DisplayServer.window_get_mode())
	DisplayServer.window_set_mode(next_mode)
	if is_fullscreen_mode(next_mode):
		return

	var usable_screen := DisplayServer.screen_get_usable_rect(
		DisplayServer.window_get_current_screen()
	)
	var window_size := compute_windowed_size(usable_screen.size, config.windowed_screen_fraction)
	DisplayServer.window_set_size(window_size)
	DisplayServer.window_set_position(compute_windowed_position(usable_screen, window_size))
