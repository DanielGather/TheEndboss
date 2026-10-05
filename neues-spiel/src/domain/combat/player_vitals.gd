class_name PlayerVitals
extends RefCounted
## Das Leben der Spielfigur im Echtzeit-Lauf (`player.hp`, `applyDamageToPlayer`, `updateHpRegen`,
## `applyLifesteal` und `invulnerabilityRemainingMs` in BossGame.ts in TheIdle): voll mit `max_hp`
## aus den Endwerten, Schaden senkt es bis 0, Regeneration (`hp_regen`) und Lebensraub (`lifesteal`)
## heilen es (Regel 9: beide aus den Endwerten), die Unverwundbarkeit läuft ab (Blink setzt sie, ein
## längeres Fenster wird nie verkürzt). Nichts heilt über `max_hp` hinaus und nichts heilt eine
## tote Figur (0 Leben).
##
## Das Objekt hat Zustand und wird verändert; der Spielstand ändert sich dadurch nie (das Leben
## gehört dem Lauf). Tod und Ergebnis des Kampfes entscheidet `BossEncounter` (Phase 7d).

## Das maximale Leben (`max_hp` der Endwerte).
var max_hp: float
## Das aktuelle Leben, 0 bis `max_hp`.
var hp: float

var _invulnerability_remaining_ms: float = 0.0


static func create(full_hp: float) -> PlayerVitals:
	assert(full_hp > 0.0, "Das Leben der Figur ist größer als 0: %f" % full_hp)
	var vitals := PlayerVitals.new()
	vitals.max_hp = full_hp
	vitals.hp = full_hp
	return vitals


## Lebt die Figur noch?
func is_alive() -> bool:
	return hp > 0.0


## Das Leben als Bruchteil des maximalen Lebens (0 bis 1).
func get_hp_fraction() -> float:
	return hp / max_hp


## Schaden an der Figur: Das Leben sinkt, höchstens bis 0 (`applyDamageToPlayer`).
func take_damage(amount: float) -> void:
	hp = maxf(0.0, hp - amount)


## Ein neues maximales Leben (die Endwerte haben sich geändert, `GameState.stats_changed`): Ein
## höheres heilt nicht, ein niedrigeres begrenzt das Leben darauf.
func set_max_hp(new_max_hp: float) -> void:
	assert(new_max_hp > 0.0, "Das Leben der Figur ist größer als 0: %f" % new_max_hp)
	max_hp = new_max_hp
	hp = minf(hp, max_hp)


## Regeneration (`updateHpRegen`): `hp_regen` Leben pro Sekunde über `delta_ms` Millisekunden, aus
## den Endwerten. Nichts bei ausgeschalteter Regeneration (`hp_regen_enabled_in_boss_fight` der
## `PlayerCombatConfig`), ohne Regeneration, bei voller und bei toter Figur.
func regenerate(hp_regen_per_s: float, delta_ms: float, is_enabled: bool) -> void:
	if not is_enabled or hp_regen_per_s <= 0.0:
		return
	if hp <= 0.0 or hp >= max_hp:
		return
	hp = minf(max_hp, hp + hp_regen_per_s * (delta_ms / 1000.0))


## Lebensraub (`applyLifesteal`): "geheilt = verursachter Schaden mal lifesteal (nicht über
## maxHp)". `damage_dealt` ist die volle Zahl des Treffers, auch der Überlauf über das Leben des
## Ziels (dieselbe Zahl, die in `account_stats.total_damage_dealt` landet).
func apply_lifesteal(damage_dealt: float, lifesteal: float) -> void:
	if lifesteal <= 0.0 or hp <= 0.0:
		return
	hp = minf(max_hp, hp + damage_dealt * lifesteal)


## Macht die Figur für `duration_ms` Millisekunden unverwundbar. Ein Fenster, das noch länger
## läuft, wird nie verkürzt (ein Blink während der Kontakt-Unverwundbarkeit).
func grant_invulnerability(duration_ms: float) -> void:
	_invulnerability_remaining_ms = maxf(_invulnerability_remaining_ms, duration_ms)


## Ist die Figur gerade unverwundbar?
func is_invulnerable() -> bool:
	return _invulnerability_remaining_ms > 0.0


## Wie lange die Unverwundbarkeit noch dauert, in Millisekunden.
func get_invulnerability_remaining_ms() -> float:
	return _invulnerability_remaining_ms


## Lässt Zeit vergehen (das gedeckelte Delta des Frames in Millisekunden).
func tick(delta_ms: float) -> void:
	_invulnerability_remaining_ms = maxf(0.0, _invulnerability_remaining_ms - delta_ms)


## Flackert die Figur gerade aus (`isBlinkedOut` in `updateInvulnerability`)? Während der
## Unverwundbarkeit ist sie in jedem zweiten Abschnitt von `period_ms` Millisekunden abgeblendet
## (die geraden Abschnitte der Restzeit), sonst nie.
func is_flickering_out(period_ms: float) -> bool:
	if not is_invulnerable():
		return false
	return floori(_invulnerability_remaining_ms / period_ms) % 2 == 0
