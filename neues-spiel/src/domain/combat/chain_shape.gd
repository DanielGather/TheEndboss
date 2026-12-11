class_name ChainShape
extends RefCounted
## Was die Ketten-Runen am Kettenblitz ändern (PRD Kettenblitz/Pulsschlag 6, Etappe 7), im Dungeon
## und im Boss-Kampf gleich: weitere Sprünge (Verzweigung), Gabeln am ersten Einschlag (Gabelblitz)
## und Sprünge, die stärker statt schwächer werden (Überspannung). Die Summe der Effekte
## (`AbilityEffectTally`) füllt das Objekt; danach wird es nur gelesen. Ohne Rune ändert es nichts.

## Sprünge zusätzlich zu `ChainLightningConfig.jump_count` (Verzweigung), additiv.
var extra_jumps: int = 0
## So viele Gegner neben dem ersten Ziel trifft der erste Einschlag zusätzlich (Gabelblitz); jeder
## springt für sich weiter. Additiv.
var fork_count: int = 0
## Weitere Startziele je Wurf (Zauberkarte Zweig, PRD Karten 9.2), additiv.
var extra_start_targets: int = 0
## Überspannung: Jeder Sprung macht so viel Prozent mehr als der vorige (statt
## `jump_damage_percent` des vorigen); 0 = ohne Überspannung.
var jump_growth_percent: float = 0.0
## Überspannung: Abzug vom ersten Treffer in Prozent (der Preis der Rune).
var first_hit_price_percent: float = 0.0
## Die Talente des Kettenblitz-Baums für einen Wurf im Dungeon (`with_talents`, PRD Talentbäume der
## Zauber 5); `null` = keine (Boss-Kampf: dort wirken Talente nicht).
var talents: ChainLightningTalents = null
## Je Ziel des Wurfs (Index wie die Mitten): Ist es geschockt? Nur für das Talent Leitfähig.
var shocked_targets: Array[bool] = []
## Karte Fernsprung (PRD Karten, Builds und Entwicklungen 7): Sprungweite in Prozent mehr, additiv.
var jump_range_bonus_percent: float = 0.0
## Karte Rückkopplung: Heilung in Prozent des maximalen Lebens je getroffenem Gegner; 0 = keine.
var feedback_heal_percent: float = 0.0
## Schlüsselstein Gewitterherz (PRD Karten 10.3): Verlust je Sprung in Prozent statt des Anteils
## der Config (0 = ohne) und die Grenze der Sprünge je Wurf.
var storm_heart_loss_percent: float = 0.0
var storm_heart_max_jumps: int = 0
## Reaktion Supraleiter (PRD Karten 8.2): Von einem Eingefrorenen springt die Kette zum nächsten
## Eingefrorenen, egal wie weit, und ohne Abzug. Aus = wie bisher (auch im Boss-Kampf).
var superconducts: bool = false
## Je Ziel des Wurfs (Index wie die Mitten): Ist es eingefroren? Nur für den Supraleiter.
var frozen_targets: Array[bool] = []


## Diese Ketten-Runen mit den Talenten `chain_talents` für einen Wurf an Zielen, von denen
## `shocked` die geschockten und `frozen` die eingefrorenen nennt, und `bonus_jumps` Sprüngen mehr
## (Auge des Sturms). Das Original bleibt unverändert.
func with_talents(
	chain_talents: ChainLightningTalents,
	shocked: Array[bool],
	bonus_jumps: int = 0,
	frozen: Array[bool] = []
) -> ChainShape:
	var shaped := ChainShape.new()
	shaped.extra_jumps = extra_jumps + bonus_jumps
	shaped.fork_count = fork_count
	shaped.jump_growth_percent = jump_growth_percent
	shaped.first_hit_price_percent = first_hit_price_percent
	shaped.talents = chain_talents
	shaped.shocked_targets = shocked
	shaped.jump_range_bonus_percent = jump_range_bonus_percent
	shaped.feedback_heal_percent = feedback_heal_percent
	shaped.storm_heart_loss_percent = storm_heart_loss_percent
	shaped.storm_heart_max_jumps = storm_heart_max_jumps
	shaped.superconducts = superconducts
	shaped.frozen_targets = frozen
	return shaped


## Supraleiter: Ist das Ziel `index` eingefroren und leitet die Kette darüber?
func conducts_at(index: int) -> bool:
	return superconducts and index >= 0 and index < frozen_targets.size() and frozen_targets[index]


## Sprünge eines Wurfs mit diesem Kettenblitz; mit Gewitterherz bis zu seiner Grenze (nie weniger
## als ohne).
func get_jump_count(config: ChainLightningConfig) -> int:
	var jumps := config.jump_count + extra_jumps
	if storm_heart_loss_percent > 0.0:
		return maxi(jumps, storm_heart_max_jumps)
	return jumps


## Umkreis, in dem der Blitz sein nächstes Ziel sucht (mit Weitsprung größer).
func get_jump_radius(config: ChainLightningConfig) -> float:
	var bonus_percent := talents.jump_radius_bonus_percent if talents != null else 0.0
	bonus_percent += jump_range_bonus_percent
	return config.jump_radius_px * (1.0 + bonus_percent / 100.0)


## Faktor eines Sprungs auf den Schaden des vorigen (mit Erdung um ihren Abzug kleiner; sie und
## Überspannung multiplizieren sich). Der Wanderfunke ersetzt den Anteil der Config durch seinen
## Verlust; Überspannung und Erdung kommen darauf.
func get_jump_factor(config: ChainLightningConfig) -> float:
	var factor := config.jump_damage_percent / 100.0
	if jump_growth_percent > 0.0:
		factor = 1.0 + jump_growth_percent / 100.0
	if talents != null and talents.is_wandering():
		factor = 1.0 - talents.get_wander_loss_percent() / 100.0
		factor *= 1.0 + jump_growth_percent / 100.0
	if storm_heart_loss_percent > 0.0:
		# Gewitterherz ersetzt den Anteil; ein Zuschlag je Sprung multipliziert sich darauf.
		factor = 1.0 - storm_heart_loss_percent / 100.0
		factor *= 1.0 + jump_growth_percent / 100.0
	if talents != null:
		factor *= 1.0 - talents.jump_loss_percent / 100.0
	return factor


## Faktor eines Sprungs auf das Ziel `target_index`: mit Leitfähig auf ein geschocktes Ziel
## mindestens dessen Anteil (kein Verlust), sonst `get_jump_factor`.
func get_jump_factor_onto(target_index: int, config: ChainLightningConfig) -> float:
	var factor := get_jump_factor(config)
	if talents == null or talents.shocked_jump_percent <= 0.0:
		return factor
	if target_index >= shocked_targets.size() or not shocked_targets[target_index]:
		return factor
	return maxf(factor, talents.shocked_jump_percent / 100.0)


## Faktor auf den ersten Treffer (und die Gabeln, die zu ihm gehören); Überspannung und Erdung
## multiplizieren sich.
func get_first_hit_factor() -> float:
	var factor := 1.0 - first_hit_price_percent / 100.0
	if talents != null:
		factor *= 1.0 + talents.first_hit_bonus_percent / 100.0
	return factor


## Faktor, um den ein erneuter Einschlag im selben Ziel (Boss-Kampf) je Sprung wächst: Mit
## Überspannung wächst er wie ein Sprung, sonst bleibt er gleich.
func get_repeat_growth() -> float:
	return 1.0 + jump_growth_percent / 100.0
