class_name CardMechanics
extends RefCounted
## Was die Mechanik-Karten (PRD Karten, Builds und Entwicklungen 7) an einem Zauber ändern,
## aufsummiert aus den gewählten `CardMechanicEffect`. Gibt es eine Rune mit derselben Mechanik,
## wirkt die Karte doppelt, wenn die Rune im Stab steckt: Das entscheidet `resolve_into` erst nach
## allen Effekten, damit die Reihenfolge der Wahl keine Rolle spielt.

## Abpraller der Geschosse von Prellschuss (vor der Verdopplung durch die Rune Abpraller).
var bounces: int = 0
## Lenkung der Geschosse in Grad je Sekunde von Spürsinn (vor der Verdopplung durch Zielsuche).
var seek_turn_deg_per_s: float = 0.0
## Zug der Flächentreffer zur Mitte von Wirbelsog (vor der Verdopplung durch Strudel).
var area_pull_px: float = 0.0
## Fläche: Wiederholung der Flächentreffer (Bebenecho) in Prozent des Treffers; 0 = keine.
var area_echo_percent: float = 0.0
## Fläche: so viele Millisekunden später kommt die Wiederholung.
var area_echo_delay_ms: float = 0.0
## Aura: Schaden des zweiten Rings in Prozent des Takts (Zweite Schicht); 0 = kein zweiter Ring.
var second_layer_percent: float = 0.0
## Aura: äußerer Radius des zweiten Rings als Vielfaches des Aura-Radius.
var second_layer_radius_factor: float = 1.0
## Aura: Abstand der Vergeltung in Millisekunden (höchstens ein Takt je Abstand); 0 = keine.
var retaliation_cooldown_ms: float = 0.0
## Aura: Verlangsamung der Gegner in der Aura in Prozent (Zähe Luft).
var aura_slow_percent: float = 0.0


## Gibt es eine Aura-Karte?
func has_aura_cards() -> bool:
	return second_layer_percent > 0.0 or retaliation_cooldown_ms > 0.0 or aura_slow_percent > 0.0


## Trägt die Karten in die Formen der Summe ein. Steckt die Rune derselben Mechanik im Stab (die
## Form hat schon einen Wert), zählt der Anteil der Karte doppelt.
func resolve_into(tally: AbilityEffectTally) -> void:
	var course := tally.projectile_course
	if bounces > 0:
		course.bounces += bounces * _rune_factor(course.bounces > 0)
	if seek_turn_deg_per_s > 0.0:
		course.seek_turn_deg_per_s += (
			seek_turn_deg_per_s * _rune_factor(course.seek_turn_deg_per_s > 0.0)
		)
	if area_pull_px > 0.0:
		tally.area_shape.pull_px += area_pull_px * _rune_factor(tally.area_shape.pull_px > 0.0)


static func _rune_factor(has_rune: bool) -> int:
	return 2 if has_rune else 1
