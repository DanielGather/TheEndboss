class_name WorldTextOversampling
extends Node
## Hält Texte in der Spielwelt scharf (PRD UI-Überarbeitung, Nachtrag zu Etappe 1; neu, ohne Vorbild
## in TheIdle). Godot erzeugt Schrift für den Maßstab des Fensters (UI-Größe 100 % = 0,8). Die
## Kamera eines Kampfes vergrößert die Welt aber wieder (Boss-Arena 1,33); ohne Ausgleich würden
## Lebensbalken-Texte und Schadenszahlen hochskaliert und unscharf (Daniel, 21.11.2026). Solange
## dieser Knoten im Baum ist, erzeugt das Fenster Schrift für die Vergrößerung der Kamera, wenn sie
## größer als 1 ist; das HUD wird dann leicht verkleinert gezeichnet und bleibt scharf. Beim
## Verlassen gilt wieder der Maßstab des Fensters. Folgt jedem Frame, auch in der Pause: So greift
## eine neue UI-Größe aus dem Pausenmenü sofort.

## Die Kamera der Welt.
@export var camera: Camera2D


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS


func _process(_delta: float) -> void:
	var viewport := get_viewport()
	var override := compute_override(viewport.get_screen_transform().get_scale().x, camera.zoom.x)
	if not is_equal_approx(viewport.oversampling_override, override):
		viewport.oversampling_override = override


func _exit_tree() -> void:
	get_viewport().oversampling_override = 0.0


## Die Schrift-Auflösung für diesen Maßstab des Fensters und diesen Kamera-Zoom; 0 = die des
## Fensters (eine Kamera, die nicht vergrößert, braucht keinen Ausgleich).
static func compute_override(screen_scale: float, camera_zoom: float) -> float:
	if camera_zoom <= 1.0:
		return 0.0
	return screen_scale * camera_zoom
