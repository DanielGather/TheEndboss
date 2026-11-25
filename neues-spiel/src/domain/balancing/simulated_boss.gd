class_name SimulatedBoss
extends RefCounted
## Ein Boss in der Simulation (PRD Balancing-Simulation 1): die dünne Hülle um den echten
## Boss-Zustand, die im Spiel der Boss-Knoten (`BossCharacter` und seine Unterklassen) bildet.
## Ziele, Schaden je Ziel, Heilung bei Fehlschuss, Kontaktkreise und der Faktor auf die Heilung der
## Figur kommen vom Zustand; die Hülle entscheidet nichts selbst. Jeder Boss hat eine Unterklasse;
## die Standardwerte hier entsprechen denen von `BossCharacter`.

const BOSS_TARGET_ID: int = 0


## Ein Frame des Bosses. Gibt den Schaden an der Figur zurück (schon durch den Filter).
func advance(
	_delta_ms: float, _player: CircleHitbox, _arena_size: Vector2, _rng: RandomNumberGenerator
) -> float:
	return 0.0


## Treffer mit Prozent-Schaden oder tödlich seit dem letzten Abholen (schon durch den Filter).
func pull_mechanic_hits() -> Array[MechanicHit]:
	return []


## Setzt den Filter, der je Mechanik entscheidet, ob ein Treffer ankommt.
func set_hit_filter(_hit_filter: PlayerHitFilter) -> void:
	pass


func is_defeated() -> bool:
	return true


## Ist der Boss gerade treffbar?
func is_targetable() -> bool:
	return true


## Die Hitbox des Bosses.
func get_hitbox() -> CircleHitbox:
	return null


## Alle Ziele, die der Feuerball gerade treffen kann. Standard: nur der Boss (leer, wenn er besiegt
## oder nicht treffbar ist).
func get_targets() -> Array[CombatTarget]:
	if is_defeated() or not is_targetable():
		return []
	return [CombatTarget.create(BOSS_TARGET_ID, get_hitbox(), CombatTarget.Kind.BOSS)]


## Worauf die Figur zielt: Standard das erste Ziel (der Boss), `null` ohne Ziel (dann schießt sie
## nicht, ein Fehlschuss würde den Boss heilen).
func choose_aim_target() -> CombatTarget:
	var targets := get_targets()
	return targets[0] if not targets.is_empty() else null


## Schaden an einem Ziel aus `get_targets`.
func take_damage_on(_target_id: int, _amount: float) -> void:
	pass


## Wehrt der Boss einen Treffer auf dieses Ziel ab (z. B. „Immun“)?
func deflects_hit(_target_id: int) -> bool:
	return false


## Der Faktor auf Schaden an diesem Ziel (für Lebensraub und Schaden).
func get_damage_taken_multiplier(_target_id: int) -> float:
	return 1.0


## Heilt ein Fehlschuss der Figur den Boss?
func heals_on_player_miss() -> bool:
	return true


## Ein Fehlschuss der Figur.
func heal_on_player_miss() -> void:
	pass


## Kreise, die Kontaktschaden machen (keiner, wenn der Boss besiegt oder nicht treffbar ist).
func get_contact_hitboxes() -> Array[CircleHitbox]:
	if is_defeated() or not is_targetable():
		return []
	return [get_hitbox()]


## Der Faktor des Bosses auf Regeneration und Lebensraub der Figur.
func get_player_healing_multiplier() -> float:
	return 1.0


## Die Grenze der Figur (Knochengefängnis); `null` = frei.
func get_player_constraint() -> PlayerConstraint:
	return null
