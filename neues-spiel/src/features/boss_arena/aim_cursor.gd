class_name AimCursor
extends Node2D
## Fadenkreuz und Ziellinie der Arena (`createAimCursor` und `updateAimCursor` in
## aimCursor.visuals.ts in TheIdle, "Feuerball mit Maus-Zielen"): Das Fadenkreuz ersetzt den
## Mauszeiger, solange die Arena offen ist (der Zeiger des Betriebssystems ist versteckt,
## `CursorAdapter`), und zeigt, wohin der Feuerball fliegt. Es ist weiß, wenn er bereit ist, und
## grau während der Abklingzeit; die Linie führt von der Spielfigur dorthin.
##
## Er zeichnet in Arena-Koordinaten und rechnet nichts: Die Arena sagt ihm jeden Frame, wo die
## Spielfigur und das Fadenkreuz sind und ob der Feuerball bereit ist (`show_aim`). Er sitzt im
## Ursprung der Arena und liegt als letztes Kind über allem anderen.

## Länge, Lücke, Breiten und Farben.
@export var config: AimCursorConfig

## Der Mauszeiger des Betriebssystems (Regel 3). Ein Test setzt eine Fälschung, bevor die Szene
## eingehängt wird.
var cursor_adapter: CursorAdapter = CursorAdapter.new()

var _player_position: Vector2 = Vector2.ZERO
var _crosshair_position: Vector2 = Vector2.ZERO
var _can_fire: bool = true


## Die Endpunkte der vier Arme des Fadenkreuzes, je zwei Punkte (links, rechts, oben, unten): Jeder
## Arm läuft von `gap` bis `outer` vom Mittelpunkt. Die Reihenfolge ist die von `draw_multiline`.
static func get_arm_segments(center: Vector2, outer: float, gap: float) -> PackedVector2Array:
	return PackedVector2Array(
		[
			center + Vector2(-outer, 0.0),
			center + Vector2(-gap, 0.0),
			center + Vector2(gap, 0.0),
			center + Vector2(outer, 0.0),
			center + Vector2(0.0, -outer),
			center + Vector2(0.0, -gap),
			center + Vector2(0.0, gap),
			center + Vector2(0.0, outer),
		]
	)


func _ready() -> void:
	cursor_adapter.hide_system_cursor()


func _exit_tree() -> void:
	cursor_adapter.show_system_cursor()


## Gibt den Mauszeiger des Betriebssystems zurück und blendet das Fadenkreuz aus: Der Kampf ist
## entschieden, der Ergebnis-Bildschirm liegt über der Arena, und der Spieler braucht seinen Zeiger
## für die Knöpfe.
func release() -> void:
	visible = false
	cursor_adapter.show_system_cursor()


## Die Pause beginnt oder endet: Während sie dauert, gehört der Mauszeiger dem Menü, danach wieder
## dem Fadenkreuz. Die Arena pausiert nur im laufenden Kampf, nie nach `release`.
func set_paused(is_paused: bool) -> void:
	if is_paused:
		visible = false
		cursor_adapter.show_system_cursor()
		return
	visible = true
	cursor_adapter.hide_system_cursor()


## Wo die Spielfigur und das Fadenkreuz sind (Arena-Einheiten; das Fadenkreuz schon auf die Arena
## begrenzt, die Linie beginnt trotzdem an der echten Spielfigur) und ob der Feuerball bereit ist.
func show_aim(player_position: Vector2, crosshair_position: Vector2, can_fire: bool) -> void:
	_player_position = player_position
	_crosshair_position = crosshair_position
	_can_fire = can_fire
	queue_redraw()


func get_player_position() -> Vector2:
	return _player_position


func get_crosshair_position() -> Vector2:
	return _crosshair_position


## Weiß, wenn der Feuerball bereit ist, sonst grau.
func get_crosshair_color() -> Color:
	return config.ready_color if _can_fire else config.cooldown_color


func _draw() -> void:
	draw_line(_player_position, _crosshair_position, config.aim_line_color, config.aim_line_width)
	var arms := get_arm_segments(_crosshair_position, config.crosshair_outer, config.crosshair_gap)
	draw_multiline(arms, get_crosshair_color(), config.crosshair_width)
