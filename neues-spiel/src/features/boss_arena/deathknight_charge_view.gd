class_name DeathknightChargeView
extends Node2D
## Der Warnstreifen des Sturmangriffs (PRD Boss2_Deathknight 3.2): Solange der Sturm warnt, liegt
## ein Streifen von der Breite des Bosses vom Boss bis ans Ende des Sturms auf dem Boden. Seine
## Fläche wird mit der Warnung deckender (Alpha der Config mal Fortschritt), der Rand ist voll
## sichtbar. Die Szene führt nur aus: Sie zeigt, was ihr `show_charge` sagt. Sie liegt im Ursprung
## der Arena und fängt keine Klicks (ein `Node2D`).

var _config: DeathknightChargeConfig = null
var _corners: PackedVector2Array = PackedVector2Array()
var _progress: float = 0.0


## Farben und Randbreite aus der Config des Sturms.
func setup(config: DeathknightChargeConfig) -> void:
	_config = config
	queue_redraw()


## Zeigt den Streifen dieses Sturms, solange er warnt (ein Boss mit diesem Radius); sonst nichts.
## Ein Sturm ohne Weg (der Boss steht schon am Rand) hat keinen Streifen.
func show_charge(charge: DeathknightCharge, boss_radius: float) -> void:
	_corners = PackedVector2Array()
	_progress = 0.0
	var is_warning := charge.get_state() == DeathknightCharge.State.WINDUP
	if is_warning and charge.get_end() != charge.get_origin():
		var side := (charge.get_end() - charge.get_origin()).normalized().orthogonal() * boss_radius
		_corners = PackedVector2Array(
			[
				charge.get_origin() + side,
				charge.get_end() + side,
				charge.get_end() - side,
				charge.get_origin() - side,
			]
		)
		_progress = charge.get_windup_progress()
	queue_redraw()


## Ist der Streifen gerade zu sehen?
func is_showing() -> bool:
	return not _corners.is_empty()


## Die vier Ecken des Streifens (leer, wenn er nicht zu sehen ist).
func get_corners() -> PackedVector2Array:
	return _corners


## Die Farbe, in der die Fläche jetzt gezeichnet wird.
func get_current_color() -> Color:
	var color := _config.telegraph_color
	return Color(color.r, color.g, color.b, color.a * _progress)


func _draw() -> void:
	if not is_showing():
		return
	draw_colored_polygon(_corners, get_current_color())
	var outline := _corners.duplicate()
	outline.append(_corners[0])
	draw_polyline(outline, _config.telegraph_edge_color, _config.telegraph_edge_width)
