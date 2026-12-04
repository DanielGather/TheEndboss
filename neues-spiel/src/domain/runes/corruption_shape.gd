class_name CorruptionShape
extends RefCounted
## Was die Zusatzboni verderbter Runen am Zauber ihres Stabs ändern (PRD Barriere/Schwarzglut/
## Verderben 6.4): Die Boni tragen sich über `CorruptionBonusEffect` in die Summe ein
## (`AbilityEffectTally.corruption_shape`); der Dungeon (`DungeonHitApplier`) und der Boss-Kampf
## (`BossArenaConditions`) lesen nur diese Werte. Ohne Bonus ändert es nichts. Zwei Boni derselben
## Art addieren ihre Anteile; Grenzen (Schwelle, Auslöser je Sekunde) nimmt die größere. Die
## Schadens-Zuschläge verschiedener Boni multiplizieren sich.

## Elementgeprägt: Anteil des Treffers je gewürfeltem Element (0,2 = 20 %).
var imprint_shares: Dictionary[Element.Kind, float] = {}
## Nachbrenner: Faktor auf die Dauer der Zustände des Zaubers (1 = unverändert).
var condition_duration_factor: float = 1.0
## Gnadenstoß: Schwelle als Anteil des vollen Lebens (0 = kein Gnadenstoß).
var execute_threshold: float = 0.0
## Gnadenstoß: Zuschlag gegen einen Boss unter der Schwelle (0,3 = +30 %).
var boss_execute_damage_bonus: float = 0.0
## Erstschlag: Zuschlag gegen Gegner mit vollem Leben (0,4 = +40 %).
var full_life_damage_bonus: float = 0.0
## Großwildjäger: Zuschlag gegen Elite und Bosse und Abzug gegen normale Gegner (Anteile).
var strong_damage_bonus: float = 0.0
var normal_damage_price: float = 0.0
## Schildfunke: Anteil der vollen Barriere je Auslöser und höchstens so viele Auslöser je Sekunde.
var barrier_per_trigger: float = 0.0
var barrier_triggers_per_second: int = 0
## Blutquell: Anteil des maximalen Lebens je Auslöser und höchstens so viele Auslöser je Sekunde.
var heal_per_trigger: float = 0.0
var heal_triggers_per_second: int = 0
## Goldader: Chance je Krit auf eine Gold-Kugel (0 bis 1; nur im Dungeon).
var gold_chance: float = 0.0
## Aderlass: Kosten je Wurf als Anteil des maximalen Lebens (`CorruptionCast.pay_cost`).
var cast_life_cost_share: float = 0.0
## Instabil: Chance je Wurf auf eine zweite Kopie und auf einen Ausfall (Anteile, zusammen
## höchstens 1).
var double_cast_chance: float = 0.0
var fizzle_chance: float = 0.0
## Instabil: Drehung der zweiten Kopie gegen die erste in Grad.
var double_cast_angle_deg: float = 0.0
## Glaskern: Faktor auf jeden Schaden an der Figur (1 = unverändert).
var damage_taken_factor: float = 1.0

var _conditions_only: CorruptionShape = null


## Ändert der Bonus überhaupt etwas? Ohne Bonus tragen die Treffer keine Form.
func has_any() -> bool:
	return (
		not imprint_shares.is_empty()
		or condition_duration_factor != 1.0
		or execute_threshold > 0.0
		or full_life_damage_bonus > 0.0
		or strong_damage_bonus > 0.0
		or normal_damage_price > 0.0
		or has_kill_rewards()
		or gold_chance > 0.0
		or cast_life_cost_share > 0.0
		or double_cast_chance > 0.0
		or fizzle_chance > 0.0
		or damage_taken_factor != 1.0
	)


## Elementgeprägt mit diesem Element und Anteil (Anteile desselben Elements addieren sich).
func add_imprint(element: Element.Kind, share: float) -> void:
	if element == Element.Kind.NONE:
		return
	imprint_shares[element] = imprint_shares.get(element, 0.0) + share


## Faktor aus dem Leben des Ziels (`life_fraction`, 0 bis 1, nach früheren Treffern): Erstschlag bei
## vollem Leben, Gnadenstoß gegen einen Boss unter der Schwelle.
func get_life_factor(life_fraction: float, is_boss: bool) -> float:
	var factor := 1.0
	if life_fraction >= 1.0:
		factor *= 1.0 + full_life_damage_bonus
	if is_boss and life_fraction < execute_threshold:
		factor *= 1.0 + boss_execute_damage_bonus
	return factor


## Faktor aus der Art des Ziels (Großwildjäger): Elite und Bosse mehr, normale Gegner weniger.
func get_target_factor(is_strong: bool) -> float:
	if is_strong:
		return 1.0 + strong_damage_bonus
	return maxf(0.0, 1.0 - normal_damage_price)


## Elementgeprägt mit dem Element des Zaubers selbst: Der Treffer macht so viel mehr (kein zweiter
## Zustand).
func get_own_imprint_factor(spell_element: Element.Kind) -> float:
	return 1.0 + imprint_shares.get(spell_element, 0.0)


## Elementgeprägt mit fremden Elementen: Element -> Anteil, ohne das des Zaubers.
func get_foreign_imprints(spell_element: Element.Kind) -> Dictionary[Element.Kind, float]:
	var foreign: Dictionary[Element.Kind, float] = {}
	for element: Element.Kind in imprint_shares:
		if element != spell_element:
			foreign[element] = imprint_shares[element]
	return foreign


## Alle Anteile von Elementgeprägt zusammen (Boss-Kampf: Dort hat Schaden kein Element, der Anteil
## kommt auf den Treffer).
func get_total_imprint_share() -> float:
	var total := 0.0
	for share: float in imprint_shares.values():
		total += share
	return total


## Stirbt ein Gegner (kein Boss) mit diesem Anteil seines Lebens durch Gnadenstoß?
func should_execute(life_fraction: float) -> bool:
	return execute_threshold > 0.0 and life_fraction < execute_threshold


## Schildfunke oder Blutquell?
func has_kill_rewards() -> bool:
	return barrier_per_trigger > 0.0 or heal_per_trigger > 0.0


## Dieselbe Form nur mit dem Nachbrenner: für den zusätzlichen Treffer von Elementgeprägt, der
## keinen Zuschlag, Gnadenstoß, keine Gold-Kugel und keine Belohnung mehr auslöst.
func get_conditions_only() -> CorruptionShape:
	if _conditions_only == null:
		_conditions_only = CorruptionShape.new()
		_conditions_only.condition_duration_factor = condition_duration_factor
	return _conditions_only
