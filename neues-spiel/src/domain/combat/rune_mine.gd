class_name RuneMine
extends RefCounted
## Eine liegende Runenmine (PRD Zauber, Auslöser, Runenwörter 4.4): wo sie liegt, wie alt sie ist
## und was ihre Explosion anrichtet. Schaden und Krit sind beim Legen gewürfelt (ein Wurf je Mine),
## damit die Explosion ohne Zufall auskommt. Teil eines `RuneMineField`.

## Wo die Mine liegt.
var position: Vector2
## Wie lange sie schon liegt, in Millisekunden.
var age_ms: float = 0.0
## Umkreis ihrer Explosion (mit Wirkungsbereich und Flächen-Runen beim Legen).
var radius_px: float = 0.0
## Der beim Legen gewürfelte Schaden ihrer Explosion an jedem Gegner, vor der Kettenzündung.
var damage_roll: DamageRoll = DamageRoll.create(0.0, false)
## Hat eine andere Mine sie gezündet (Kettenzündung: mehr Schaden)?
var is_chained: bool = false
## Nur im Dungeon: die Werte beim Legen (Element, Flächen-Runen, Zusatzboni); `null` im Boss-Kampf.
var ability_stats: EffectiveAbilityStats = null
## Zu welcher Gruppe sie gehört (`RuneMineField.lay` zählt die Höchstzahl je Gruppe): 0 = die
## gewöhnlichen Minen; die Talente der Runenmine legen kleine Minen und Minen ohne Grenze.
var group: int = 0
## Welcher Trefferkreis sie durch Berührung gezündet hat (Index in `bodies` von
## `RuneMineField.advance`); -1 = keiner (Höchstzahl, Kette, Zündschnur).
var touched_by: int = -1
## Nur im Dungeon: was die Talente an ihr merken (`RuneMineTalentState`); `null` ohne.
var talent_state: RuneMineTalentState = null


static func create(at: Vector2, explosion_radius_px: float, roll: DamageRoll) -> RuneMine:
	var mine := RuneMine.new()
	mine.position = at
	mine.radius_px = explosion_radius_px
	mine.damage_roll = roll
	return mine


## Ist sie scharf (zündet bei Berührung)?
func is_armed(arm_ms: float) -> bool:
	return age_ms >= arm_ms


## Der Schaden ihrer Explosion mit der Kettenzündung `trap`.
func get_damage(trap: TrapShape) -> float:
	return damage_roll.damage * trap.get_damage_factor(is_chained)
