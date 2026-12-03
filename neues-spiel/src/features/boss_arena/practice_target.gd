class_name PracticeTarget
extends Node2D
## Das Übungsziel in der Arena, die Debug-Hilfe der Phase 7b (es gibt keine Entsprechung in
## TheIdle): ein Kreis mit Leben, an dem sich die Angriffe der Spielfigur ohne Boss prüfen lassen.
## Er erscheint nur im Debug-Build und bleibt als Debug-Hilfe. `position` ist die Mitte des
## Kreises; der Kreis ist zugleich die Hitbox (kein Bild, deshalb keine getrennten Größen).
##
## Die Szene führt nur aus: Treffer entscheidet die Domain (`FireballFlight`, reine Kreis-
## Mathematik), den Zustand (Leben, Zähler, letzter Schaden) führt `PracticeTargetState`; die
## Arena meldet ihm Treffer und Fehlschüsse und liest den Zustand für die Anzeige.

## Lage, Größe, Leben und Farben.
@export var config: PracticeTargetConfig

## Der Zustand des Ziels: Leben, Treffer, Krit, Fehlschüsse, Schaden.
var state: PracticeTargetState = null


func _ready() -> void:
	state = PracticeTargetState.create(config.max_hp)
	position = config.position
	queue_redraw()


## Der Trefferkreis (Arena-Einheiten) an der aktuellen Position.
func get_hitbox() -> CircleHitbox:
	return CircleHitbox.create(position, config.radius)


## Ein Feuerball hat getroffen: Der Wurf (Schaden, Krit) geht in den Zustand. Ein Brand-Takt
## (`is_tick`) zählt nur als Schaden, nicht als Treffer.
func take_hit(damage_roll: DamageRoll, is_tick: bool = false) -> void:
	if is_tick:
		state.take_tick(damage_roll.damage)
		return
	state.take_hit(damage_roll)


## Ein Feuerball hat die Arena verlassen, ohne zu treffen.
func register_miss() -> void:
	state.register_miss()


func _draw() -> void:
	draw_circle(Vector2.ZERO, config.radius, config.fill_color)
	draw_arc(
		Vector2.ZERO, config.radius, 0.0, TAU, 64, config.outline_color, config.outline_width, true
	)
