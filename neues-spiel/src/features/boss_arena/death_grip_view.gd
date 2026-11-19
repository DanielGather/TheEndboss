class_name DeathGripView
extends Node2D
## Der Todesgriff des Deathknight auf dem Boden (PRD Boss2_Deathknight 3.3): Beim Zielen eine Linie
## vom Boss zur Figur (mit dem Zielen deckender). Hängt die Kette, eine Linie vom Boss zur Figur,
## ein Ring um sie und in der Mitte das Kettenglied, das mit seinem Leben durchsichtiger wird. Die
## Szene führt nur aus: Sie zeigt, was ihr `show_grip` sagt. Sie liegt im Ursprung der Arena und
## fängt keine Klicks (ein `Node2D`).

## Was gerade zu sehen ist.
enum Look {
	NONE,
	AIM,
	CHAIN,
}

var _config: DeathGripConfig = null
var _look: Look = Look.NONE
var _from: Vector2
var _to: Vector2
var _link: Vector2
var _progress: float = 0.0


## Farben und Maße aus der Config des Griffs.
func setup(config: DeathGripConfig) -> void:
	_config = config
	queue_redraw()


## Zeigt diesen Griff eines Bosses an dieser Position; beim Zielen reicht die Linie bis zur Figur.
func show_grip(grip: DeathGripAbility, boss_position: Vector2, player_position: Vector2) -> void:
	_look = Look.NONE
	_progress = 0.0
	_from = boss_position
	match grip.get_state():
		DeathGripAbility.State.AIMING:
			_look = Look.AIM
			_to = player_position
			_progress = grip.get_aim_progress()
		DeathGripAbility.State.BOUND:
			_look = Look.CHAIN
			_to = grip.get_bound_center()
			_link = grip.get_link_center()
			_progress = grip.get_chain_fraction()
	queue_redraw()


func get_look() -> Look:
	return _look


## Die Farbe des Kettenglieds jetzt (das Alpha folgt seinem Leben).
func get_link_color() -> Color:
	var color := _config.link_color
	return Color(color.r, color.g, color.b, color.a * _progress)


func _draw() -> void:
	match _look:
		Look.AIM:
			var color := _config.aim_color
			var faded := Color(color.r, color.g, color.b, color.a * _progress)
			draw_line(_from, _to, faded, _config.chain_width * 0.5)
		Look.CHAIN:
			draw_line(_from, _to, _config.chain_color, _config.chain_width)
			draw_arc(
				_to,
				_config.bound_ring_radius,
				0.0,
				TAU,
				32,
				_config.bound_color,
				_config.chain_width * 0.6
			)
			draw_circle(_link, _config.chain_hitbox_radius, get_link_color())
