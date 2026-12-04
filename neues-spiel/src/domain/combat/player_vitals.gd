class_name PlayerVitals
extends RefCounted
## Das Leben der Spielfigur im Echtzeit-Lauf (`player.hp`, `applyDamageToPlayer`, `updateHpRegen`,
## `applyLifesteal` und `invulnerabilityRemainingMs` in BossGame.ts in TheIdle): voll mit `max_hp`
## aus den Endwerten, Schaden senkt es bis 0, Regeneration (`hp_regen`) und Lebensraub (`lifesteal`)
## heilen es (Regel 9: beide aus den Endwerten), die Unverwundbarkeit läuft ab (Blink setzt sie, ein
## längeres Fenster wird nie verkürzt). Nichts heilt über `max_hp` hinaus und nichts heilt eine tote
## Figur (0 Leben).
##
## Die Barriere (PRD Barriere, Schwarzglut und Verderben 4.1) liegt vor dem Leben: Schaden trifft
## zuerst sie, der Rest das Leben. Nach `recharge_delay_ms` ohne erlittenen Schaden lädt sie sich
## mit `recharge_per_s_percent` der vollen Barriere je Sekunde auf (`BarrierConfig`); jeder Treffer
## setzt die Wartezeit neu. Heilung füllt nur das Leben, Heilungsreduktion betrifft sie nicht, ein
## tödlicher Treffer geht an ihr vorbei.
##
## Das Objekt hat Zustand und wird verändert; der Spielstand ändert sich dadurch nie (das Leben
## gehört dem Lauf). Tod und Ergebnis des Kampfes entscheidet `BossEncounter` (Phase 7d).
##
## Regeln der Figur (`CharacterRules`, PRD Berufungen und Passivbaum 4.4): Gerinnung lädt die
## Barriere schneller, Zähne zeigen stärkt den Lebensraub mit wenig Leben, Überfluss lässt Heilung
## über das volle Leben die Barriere füllen – bis `max_barrier` = höchstens ein Anteil des maximalen
## Lebens, auch ohne eigenen Barriere-Wert. Das Aufladen füllt weiter nur bis zum eigenen Wert.

## Quelle der Heilung durch Regeneration (`heal`).
const SOURCE_REGEN: StringName = &"regen"
## Quelle der Heilung durch Lebensraub (`heal`).
const SOURCE_LIFESTEAL: StringName = &"lifesteal"
## Quelle der Heilung durch ein Upgrade (Glutherz).
const SOURCE_UPGRADE: StringName = &"upgrade"
## Quelle einer Belohnung (Ersatzkarte "Heilung"): wird nie durch Heilungsreduktion gemindert.
const SOURCE_REWARD: StringName = &"reward"
## Quelle der Heilung durch den Zusatzbonus Blutquell einer verderbten Rune.
const SOURCE_BLOOD_SPRING: StringName = &"blood_spring"

## Das maximale Leben (`max_hp` der Endwerte).
var max_hp: float
## Das aktuelle Leben, 0 bis `max_hp`.
var hp: float

## Die volle Barriere (`barrier` der Endwerte); 0 = keine. Mit Überfluss die größere aus diesem Wert
## und dem Anteil des maximalen Lebens, bis zu dem Überheilung sie füllt.
var max_barrier: float = 0.0
## Die aktuelle Barriere, 0 bis `max_barrier`.
var barrier: float = 0.0

## Die aktiven Heilungsreduktionen (Geisterbrand); jede Heilung außer einer Belohnung fragt sie.
var debuffs: PlayerDebuffs = PlayerDebuffs.new()
## Faktor auf jeden Schaden an der Figur (`take_damage`; Zusatzbonus Glaskern einer verderbten
## Rune, gesetzt vom Zaubernden). 1 = unverändert; tödliche Treffer betrifft er nicht.
var damage_taken_factor: float = 1.0

var _invulnerability_remaining_ms: float = 0.0
## Wie sich die Barriere auflädt; `null` = gar nicht.
var _barrier_config: BarrierConfig = null
## Wie lange die Barriere noch wartet, bis sie sich auflädt (Millisekunden).
var _barrier_delay_remaining_ms: float = 0.0
## Hat `set_maximums` die Barriere schon einmal gesetzt (beim ersten Mal ist sie voll)?
var _has_barrier_maximum: bool = false
## Die eigene Barriere aus den Endwerten: bis dorthin lädt sie sich auf.
var _own_barrier: float = 0.0
## Die Regeln der Figur (nie `null`).
var _rules: CharacterRules = CharacterRules.create_empty()


## Eine Figur mit vollem Leben, noch ohne Barriere (die gibt `set_maximums`), mit den Regeln
## `rules` (`null` = keine).
static func create(
	full_hp: float, barrier_config: BarrierConfig = null, rules: CharacterRules = null
) -> PlayerVitals:
	assert(full_hp > 0.0, "Das Leben der Figur ist größer als 0: %f" % full_hp)
	var vitals := PlayerVitals.new()
	vitals.max_hp = full_hp
	vitals.hp = full_hp
	vitals._barrier_config = barrier_config
	if rules != null:
		vitals._rules = rules
	return vitals


## Die Regeln der Figur in diesem Lauf (leer, wenn keine gegeben).
func get_rules() -> CharacterRules:
	return _rules


## Lebt die Figur noch?
func is_alive() -> bool:
	return hp > 0.0


## Das Leben als Bruchteil des maximalen Lebens (0 bis 1).
func get_hp_fraction() -> float:
	return hp / max_hp


## Schaden an der Figur (`applyDamageToPlayer`): zuerst die Barriere, der Rest das Leben, höchstens
## bis 0. Jeder Treffer startet die Wartezeit der Barriere neu, auch einer, den sie ganz schluckt.
func take_damage(amount: float) -> void:
	if amount <= 0.0:
		return
	_barrier_delay_remaining_ms = (
		_barrier_config.recharge_delay_ms if _barrier_config != null else 0.0
	)
	var taken := amount * damage_taken_factor
	var absorbed := minf(barrier, taken)
	barrier -= absorbed
	hp = maxf(0.0, hp - (taken - absorbed))


## Zahlt Leben für einen Wurf (Zusatzbonus Aderlass): nur vom Leben, an der Barriere vorbei, nie
## unter 1 (nie tödlich). Kein Treffer: Die Wartezeit der Barriere bleibt, wie sie ist. Gibt das
## bezahlte Leben zurück.
func pay_life(amount: float) -> float:
	if amount <= 0.0 or not is_alive():
		return 0.0
	var paid := clampf(amount, 0.0, maxf(0.0, hp - 1.0))
	hp -= paid
	return paid


## Ein tödlicher Treffer (Boss-Mechanik, Schadens-Check der Wut, Aufgeben): Das Leben fällt auf 0,
## an der Barriere vorbei (PRD Barriere 4.1).
func take_lethal_damage() -> void:
	hp = 0.0


## Ein neues maximales Leben (die Endwerte haben sich geändert, `GameState.stats_changed`): Ein
## höheres heilt nicht, ein niedrigeres begrenzt das Leben darauf.
func set_max_hp(new_max_hp: float) -> void:
	assert(new_max_hp > 0.0, "Das Leben der Figur ist größer als 0: %f" % new_max_hp)
	max_hp = new_max_hp
	hp = minf(hp, max_hp)


## Neue Endwerte für Leben und Barriere: Das Leben wie `set_max_hp`. Beim ersten Aufruf ist die
## Barriere voll (Beginn des Kampfes); danach füllt eine höhere volle Barriere nichts auf (das macht
## das Aufladen), eine niedrigere begrenzt die Barriere darauf.
func set_maximums(new_max_hp: float, new_max_barrier: float) -> void:
	set_max_hp(new_max_hp)
	_own_barrier = maxf(0.0, new_max_barrier)
	max_barrier = maxf(_own_barrier, max_hp * _rules.get_overheal_barrier_ratio())
	barrier = _own_barrier if not _has_barrier_maximum else minf(barrier, max_barrier)
	_has_barrier_maximum = true


## Die einzige Stelle, an der die Figur Leben zurückbekommt (PRD Fähigkeiten-Upgrades 10.3):
## Regeneration, Lebensraub und Upgrades rufen sie auf, keine Heilung erhöht `hp` selbst. Heilt
## höchstens bis `max_hp` und nie eine tote Figur. Gibt die tatsächliche Heilung zurück; mit
## Überfluss füllt der Rest die Barriere bis `max_barrier` und zählt mit.
## `source` benennt die Quelle (`SOURCE_*`) für Statistik und Fehlersuche.
func heal(amount: float, source: StringName) -> float:
	if amount <= 0.0 or hp <= 0.0:
		return 0.0
	var reduced_amount := amount
	if source != SOURCE_REWARD:
		reduced_amount = HealingCalc.apply(amount, debuffs.get_active_reductions())
	var healed := minf(reduced_amount, max_hp - hp)
	hp += healed
	if not _can_overheal():
		return healed
	var overflow := minf(reduced_amount - healed, maxf(0.0, max_barrier - barrier))
	barrier += overflow
	return healed + overflow


## Gibt Barriere zurück (Zusatzbonus Schildfunke), höchstens bis zur vollen; nichts ohne Barriere
## und bei einer toten Figur. Die Wartezeit des Aufladens bleibt, wie sie ist. Gibt zurück, wie viel
## dazukam.
func restore_barrier(amount: float) -> float:
	if amount <= 0.0 or hp <= 0.0:
		return 0.0
	var restored := minf(amount, max_barrier - barrier)
	barrier += restored
	return restored


## Regeneration (`updateHpRegen`): `hp_regen` Leben pro Sekunde über `delta_ms` Millisekunden, aus
## den Endwerten. Nichts bei ausgeschalteter Regeneration (`hp_regen_enabled_in_boss_fight` der
## `PlayerCombatConfig`), ohne Regeneration, bei voller und bei toter Figur.
func regenerate(hp_regen_per_s: float, delta_ms: float, is_enabled: bool) -> void:
	if not is_enabled or hp_regen_per_s <= 0.0:
		return
	if hp <= 0.0 or (hp >= max_hp and not _can_overheal()):
		return
	heal(hp_regen_per_s * (delta_ms / 1000.0), SOURCE_REGEN)


## Lebensraub (`applyLifesteal`): "geheilt = verursachter Schaden mal lifesteal (nicht über
## maxHp)". `damage_dealt` ist die volle Zahl des Treffers, auch der Überlauf über das Leben des
## Ziels (dieselbe Zahl, die in `account_stats.total_damage_dealt` landet). Mit wenig Leben stärker
## (Zähne zeigen, `CharacterRules.get_lifesteal_factor`).
func apply_lifesteal(damage_dealt: float, lifesteal: float) -> void:
	if lifesteal <= 0.0 or hp <= 0.0:
		return
	var factor := _rules.get_lifesteal_factor(get_hp_fraction())
	heal(damage_dealt * lifesteal * factor, SOURCE_LIFESTEAL)


## Belebt eine tote Figur wieder (Phönixasche): Das Leben ist `hp_ratio` des Maximums. Keine
## Heilung im Sinne von `heal`: Heilungsreduktion gilt dafür nicht.
func revive(hp_ratio: float) -> void:
	hp = max_hp * clampf(hp_ratio, 0.0, 1.0)
	debuffs.clear()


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
	debuffs.tick(delta_ms)
	_recharge_barrier(delta_ms)


## Flackert die Figur gerade aus (`isBlinkedOut` in `updateInvulnerability`)? Während der
## Unverwundbarkeit ist sie in jedem zweiten Abschnitt von `period_ms` Millisekunden abgeblendet
## (die geraden Abschnitte der Restzeit), sonst nie.
func is_flickering_out(period_ms: float) -> bool:
	if not is_invulnerable():
		return false
	return floori(_invulnerability_remaining_ms / period_ms) % 2 == 0


## Lädt die Barriere auf, sobald die Wartezeit vorbei ist; ein Frame über das Ende der Wartezeit
## lädt nur den Rest. Eine tote Figur lädt nicht. Sie lädt bis zur eigenen Barriere (Überheilung
## darüber bleibt liegen), mit Gerinnung schneller.
func _recharge_barrier(delta_ms: float) -> void:
	var recharge_ms := maxf(0.0, delta_ms - _barrier_delay_remaining_ms)
	_barrier_delay_remaining_ms = maxf(0.0, _barrier_delay_remaining_ms - delta_ms)
	if _barrier_config == null or recharge_ms <= 0.0 or hp <= 0.0 or barrier >= _own_barrier:
		return
	var per_ms := (
		_own_barrier
		* _barrier_config.recharge_per_s_percent
		/ 100.0
		/ 1000.0
		* _rules.get_barrier_recharge_factor()
	)
	barrier = minf(_own_barrier, barrier + per_ms * recharge_ms)


## Füllt Überheilung die Barriere (Überfluss)?
func _can_overheal() -> bool:
	return _rules.get_overheal_barrier_ratio() > 0.0
