class_name PracticeTargetState
extends RefCounted
## Der Zustand des Übungsziels, der Debug-Hilfe der Phase 7b (es gibt keine Entsprechung in
## TheIdle): ein Kreis mit Leben, an dem sich die Angriffe der Spielfigur ohne Boss prüfen lassen.
## Er zählt Treffer, Krit und Fehlschüsse und merkt sich den letzten Schaden.
##
## Wie beim Boss der Referenz (`applyDamageToBoss` in BossGame.ts) zählt der Schaden voll, auch der
## Überlauf: Die Summe ist dieselbe Zahl, aus der der Lebensraub rechnet. Ist das Leben
## aufgebraucht, füllt es sich wieder (das Ziel bleibt zum Üben stehen) und `defeat_count` steigt.
##
## Das Objekt hat Zustand und wird verändert (`take_hit`, `register_miss`); der Spielstand ändert
## sich dadurch nie.

## Das volle Leben.
var max_hp: float
## Das aktuelle Leben, über 0 und höchstens `max_hp`.
var hp: float
## Wie oft das Ziel getroffen wurde.
var hit_count: int = 0
## Wie viele der Treffer kritisch waren.
var crit_count: int = 0
## Wie viele Feuerbälle die Arena verlassen haben, ohne zu treffen.
var miss_count: int = 0
## Wie oft das Leben aufgebraucht wurde.
var defeat_count: int = 0
## Die Summe des verursachten Schadens, vor dem Überlauf (nie vom Leben abgeschnitten).
var total_damage: float = 0.0
## Der Schaden des letzten Treffers (0, solange keiner traf).
var last_damage: float = 0.0
## War der letzte Treffer ein Krit?
var last_was_crit: bool = false


static func create(full_hp: float) -> PracticeTargetState:
	assert(full_hp > 0.0, "Das Leben des Ziels ist größer als 0: %f" % full_hp)
	var state := PracticeTargetState.new()
	state.max_hp = full_hp
	state.hp = full_hp
	return state


## Wurde das Ziel schon getroffen?
func has_been_hit() -> bool:
	return hit_count > 0


## Ein Treffer: zählt, merkt sich den Schaden und senkt das Leben. Reicht es nicht mehr, ist das
## Ziel besiegt und das Leben wieder voll.
func take_hit(damage_roll: DamageRoll) -> void:
	hit_count += 1
	if damage_roll.is_crit:
		crit_count += 1
	last_damage = damage_roll.damage
	last_was_crit = damage_roll.is_crit
	take_tick(damage_roll.damage)


## Schaden ohne Treffer (ein Brand-Takt): zählt zum Schaden und senkt das Leben, ist aber kein
## Treffer und nicht der letzte Schaden.
func take_tick(damage: float) -> void:
	total_damage += damage
	hp -= damage
	if hp <= 0.0:
		defeat_count += 1
		hp = max_hp


## Ein Feuerball hat die Arena verlassen, ohne zu treffen.
func register_miss() -> void:
	miss_count += 1


## Das Leben als Bruchteil des vollen Lebens (0 bis 1).
func get_hp_fraction() -> float:
	return hp / max_hp
