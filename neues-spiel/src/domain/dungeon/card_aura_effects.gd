class_name CardAuraEffects
extends RefCounted
## Die Aura-Karten (PRD Karten, Builds und Entwicklungen 7) am Flammenmantel:
## - Zweite Schicht: Jeder Takt trifft auch die Gegner im Ring außerhalb der Aura (bis
##   `second_layer_radius_factor` mal Radius) mit einem Anteil des Schadens.
## - Vergeltung: Trifft ein Gegner die Figur im Nahkampf, entlädt die Aura sofort einen Takt,
##   höchstens einmal je `retaliation_cooldown_ms`.
## - Zähe Luft: Wen ein Takt trifft, der ist verlangsamt, bis der nächste Takt sicher da ist.
## Zustand eines Laufs (die Wartezeit der Vergeltung).

## So viel länger als ein Takt hält die Verlangsamung von Zähe Luft (damit sie nicht flackert).
const SLOW_MARGIN_FACTOR: float = 1.5

var _retaliation_wait_ms: float = 0.0


## Lässt die Wartezeit der Vergeltung laufen. Gibt zurück, ob die Aura jetzt sofort einen Takt
## entlädt (`was_hit`: ein Gegner hat die Figur in diesem Bild im Nahkampf getroffen).
func should_retaliate(cards: CardMechanics, delta_ms: float, was_hit: bool) -> bool:
	_retaliation_wait_ms = maxf(0.0, _retaliation_wait_ms - delta_ms)
	if cards.retaliation_cooldown_ms <= 0.0 or not was_hit or _retaliation_wait_ms > 0.0:
		return false
	_retaliation_wait_ms = cards.retaliation_cooldown_ms
	return true


## Die Treffer des zweiten Rings um `center` (Aura-Radius `radius_px`) mit `damage` als Schaden
## des Takts; leer ohne Zweite Schicht.
static func second_layer_hits(
	cards: CardMechanics,
	center: Vector2,
	radius_px: float,
	enemies: Array[TargetCandidate],
	damage: float
) -> Array[AbilityHit]:
	var hits: Array[AbilityHit] = []
	if cards.second_layer_percent <= 0.0:
		return hits
	var inner := Targeting.find_enemies_in_radius(center, enemies, radius_px)
	var outer_radius := radius_px * cards.second_layer_radius_factor
	for target_id in Targeting.find_enemies_in_radius(center, enemies, outer_radius):
		if inner.has(target_id):
			continue
		var hit := AbilityHit.create(target_id, damage * cards.second_layer_percent / 100.0)
		hit.area_center = center
		hit.has_area_center = true
		hits.append(hit)
	return hits


## Zähe Luft: verlangsamt jeden Getroffenen bis nach dem nächsten Takt (`tick_interval_ms`).
static func slow(cards: CardMechanics, hits: Array[AbilityHit], tick_interval_ms: float) -> void:
	if cards.aura_slow_percent <= 0.0:
		return
	for hit in hits:
		hit.slow_percent = maxf(hit.slow_percent, cards.aura_slow_percent)
		hit.slow_ms = maxf(hit.slow_ms, tick_interval_ms * SLOW_MARGIN_FACTOR)
