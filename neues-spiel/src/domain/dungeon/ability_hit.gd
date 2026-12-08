class_name AbilityHit
extends RefCounted
## Ein Treffer einer Fähigkeit an einem Gegner (`AbilityDamageEvent` in AbilityController.ts in
## TheIdle): welcher Gegner (Nummer als Text, wie in `TargetCandidate`), wie viel Schaden und ob es
## ein Krit war (nicht jede Quelle kennt einen: der Flächenschaden der Explosion nicht). Nach
## `create` nie verändert.

## Die Quelle der Treffer des Feuerballs (`source_ability_id`); Schlüssel seines Talentbaums.
const SOURCE_FIREBALL: StringName = &"fireball"
## Die Quelle der Treffer des Kettenblitzes (PRD Kettenblitz/Pulsschlag 4.1).
const SOURCE_CHAIN_LIGHTNING: StringName = &"chain_lightning"
## Die Quelle der Treffer des Pulsschlags (PRD Kettenblitz/Pulsschlag 5.2).
const SOURCE_PULSE: StringName = &"pulse"
## Die Quelle der Treffer der Frostlanze (PRD Zauber, Auslöser, Runenwörter 4.1).
const SOURCE_FROST_LANCE: StringName = &"frost_lance"
## Die Quelle der Treffer des Glutstrahls (PRD Zauber, Auslöser, Runenwörter 4.2).
const SOURCE_EMBER_BEAM: StringName = &"ember_beam"
## Die Quelle der Treffer der Glutgeister (PRD Zauber, Auslöser, Runenwörter 4.3).
const SOURCE_EMBER_SPIRITS: StringName = &"ember_spirits"
## Die Quelle der Treffer der Runenmine (PRD Zauber, Auslöser, Runenwörter 4.4).
const SOURCE_RUNE_MINE: StringName = &"rune_mine"
## Die Quelle eines Widerhalls (Rune Widerhall, PRD Zauber, Auslöser, Runenwörter 5.4): Er gehört
## keinem Zauber, damit er nichts auslöst (keinen Widerhall, keinen Todesfunken, keinen Auslöser).
const SOURCE_REVERB: StringName = &"reverb"
## Die Quelle einer Nova der Rune Todesfunke; sie löst ebenso nichts aus.
const SOURCE_DEATH_SPARK: StringName = &"death_spark"
const SOURCE_STORM_CELL: StringName = &"storm_cell"

var target_id: String
var amount: float
var is_crit: bool
## Wie stark dieser Treffer Lebensraub auslöst, 1 = voll, 0 = gar nicht (`AbilityTraits`). Die
## Quelle der Fähigkeit setzt ihn (`tag_all`).
var lifesteal_coefficient: float = 1.0
## Die Fähigkeit, die den Treffer verursacht hat (PRD Feuerball-Talentbaum 4.1), z. B.
## `SOURCE_FIREBALL`. Leer = nicht zuordenbar; ein Kill daraus zählt für keinen Talentbaum.
var source_ability_id: StringName = &""
## Zeile und Teil im Damage-Meter (PRD Damage-Meter A1); nur Statistik, keine Spielmechanik liest
## es. `null` = nicht zugeordnet, zählt als „Sonstiges“.
var meter_source: DamageMeterSource = null
## Was der Treffer am Gegner hinterlässt (Versengen der Feuerball-Talente); `null` = nichts.
var talents: FireballTalents = null
## Wohin und wie weit der Treffer den Gegner stößt (Rückstoß); null = gar nicht.
var push: Vector2 = Vector2.ZERO
## Ist das ein Takt eines Brandes, einer Feuerpfütze oder ein Nachzucken des Kettenblitzes (eigene
## Schadenszahl, kein Trefferton, kein Zustand, kein Auslöser)?
var is_burn: bool = false
## Enthält `amount` schon den Elementfaktor des Gegners? Nur Brand-Takte: Sie rechnen mit dem
## Schaden nach allen Faktoren (PRD Elemente und Zustände 5.1). Feuerpfützen und Aschefelder rechnen
## mit dem Schaden davor und bekommen ihn.
var has_element_factor: bool = false
## Die Art des Schadens (PRD Elemente und Zustände 4.1); die Quelle setzt sie
## (`set_element_all`). NONE = ohne Art (Aufprall, Zug des Aschenwirbels).
var element: Element.Kind = Element.Kind.NONE
## Die Zusatzboni verderbter Runen des Zaubers, von dem der Treffer kommt (PRD
## Barriere/Schwarzglut/Verderben 6.4); `null` = keine. Brand-Takte tragen keine.
var corruption: CorruptionShape = null
## Zuschlag auf die Zustandsstärke nur für diesen Treffer (Wechsel-Rune, PRD Elemente und Zustände
## 7), 0,15 = +15 %; er kommt zur Zustandsstärke der Figur dazu.
var status_power_bonus: float = 0.0
## Ist das ein Blitzschlag von Donnerschlag (PRD Berufungen und Passivbaum 4.3)? Er zählt nicht als
## Treffer für den nächsten Schlag.
var is_thunder_strike: bool = false
## Faktor auf die Kälte, die dieser Treffer auflegt (Frostlanze: doppelt, PRD Zauber, Auslöser,
## Runenwörter 4.1); 1 = wie jeder Frost-Treffer. Wirkt nur mit dem Element Frost.
var chill_factor: float = 1.0
## Feste Kälte, die dieser Treffer zusätzlich auflegt (Explosion mit Runenwort Wintergrab; Punkte
## bis `EnemyChill.MAX_CHILL`); 0 = keine. Wirkt nur mit dem Element Frost.
var chill_fill: float = 0.0
## Zersplittern (Frostlanze): Trifft er einen eingefrorenen Gegner, geht dieser Anteil seines
## Schadens als Frostschaden an alle Gegner im Umkreis `shatter_radius_px` (auch an ihn), und das
## Einfrieren endet. 0 = er zersplittert nicht (auch die Scherben selbst nicht).
var shatter_share: float = 0.0
var shatter_radius_px: float = 0.0
## Ein Takt des Glutstrahls, der für Auslöser je Treffer nicht zählt (Goldader, Krit-Glut,
## Schmelzpunkt, Meisterschaft „Geduld“; Nachbesserung 2 zum PRD Zauber, Auslöser, Runenwörter): Je
## Wurf (Sekunde) zählt nur der erste Takt am Ziel. Schaden, Lebensraub und Zustände wirken.
var is_minor_tick: bool = false
## Faktor auf die Dauer des Zustands, den dieser Treffer auflegt (Talent Breite Front der
## Gewitterwand: der Schock hält länger); 1 = unverändert.
var status_duration_factor: float = 1.0
## Faktor auf die Zustandsstärke dieses Treffers nach allen Zuschlägen (Pulsschlag-Talent Kernhitze:
## 1,5 = der Zustand ist 50 % stärker); 1 = unverändert.
var status_power_factor: float = 1.0
## Der Aufprall, wenn der Treffer den Gegner gegen einen anderen bewegt (Pulsschlag-Talent
## Brandung); `null` = keiner. Den Aufprall des Feuerballs tragen seine `talents`.
var impact: ImpactEffect = null
## Nachdruck (Pulsschlag-Talent): so viel Prozent langsamer, so lange (ms); 0 = gar nicht. Mit
## einer stärkeren Verlangsamung am Gegner gilt die (`EnemyTalentMarks.on_pulse_hit`).
var slow_percent: float = 0.0
var slow_ms: float = 0.0
## Schwarzes Loch (Meisterkarte des Pulsschlags): so lange hält der Treffer den Gegner fest (ms);
## 0 = gar nicht.
var hold_ms: float = 0.0
## Fesselrune (Runenmine): so lange hält der Treffer einen Elite fest (ms); negativ = wie `hold_ms`.
var elite_hold_ms: float = -1.0
## Lockrune (Runenmine): Der Gegner läuft auf diesen Ort zu statt auf die Figur, so lange (ms); 0 =
## gar nicht. Ein Treffer ohne Schaden.
var lure_to: Vector2 = Vector2.ZERO
var lure_ms: float = 0.0
## Schwarzes Loch Stufe 2: so viel Prozent mehr Schaden an einem festgehaltenen Gegner; 0 = ohne.
var held_damage_bonus_percent: float = 0.0
## Die Marke der Frostlanze, von der der Treffer kommt (ihre Talente, PRD Talentbäume der Zauber
## 7.1, `FrostLanceHitRules`); `null` = keine Lanze.
var lance: FrostLanceMark = null
## Ist das der Treffer am ersten Ziel einer Lanze (Eisnagel)?
var is_lance_first_target: bool = false
## Kälte ohne Schaden (Reifbahn, Frostkern): Der Treffer hat keinen Schaden (`amount` 0) und legt
## so viel Kälte auf, wie ein Treffer mit diesem Schaden (vor den Faktoren des Gegners) es täte;
## 0 = keine.
var cold_only_amount: float = 0.0
## Ist das eine Scherbe der Frostlanze: ihr Schaden vor den Faktoren der Gegner (Splitterkette:
## Weitere Eingefrorene zersplittern mit demselben); 0 = keine Scherbe.
var shard_amount: float = 0.0
## Frostkern und Frostkaskade: Kälte ohne Schaden aus dem Platzen (Kernsplitter, Frostkaskade).
var is_core_cold: bool = false
## Frostsaat: friert das Ziel sofort ein (ohne Schaden, wenn es nicht geschützt ist).
var freezes_now: bool = false
## Ein Treffer einer Karte als Folge eines anderen (Bebenecho, Aschenexplosion, Kurzschluss, PRD
## Karten, Builds und Entwicklungen 7 und 8.1): Er löst diese Karten nicht noch einmal aus.
var is_card_reaction: bool = false
## Die Mitte der Fläche, die den Treffer ausgelöst hat (Wirbelsog); gilt nur mit `has_area_center`.
var area_center: Vector2 = Vector2.ZERO
var has_area_center: bool = false


## Der Aufprall dieses Treffers: Brandung des Pulsschlags oder Aufprall der Feuerball-Talente;
## `null` = keiner.
func get_impact() -> ImpactEffect:
	if impact != null:
		return impact
	return talents.impact if talents != null else null


## Setzt den Lebensraub-Koeffizienten aller Treffer und gibt sie zurück.
static func tag_all(hits: Array[AbilityHit], coefficient: float) -> Array[AbilityHit]:
	for hit in hits:
		hit.lifesteal_coefficient = coefficient
	return hits


## Multipliziert den Lebensraub-Koeffizienten aller Treffer mit `factor` (dem der Fähigkeit) und
## gibt sie zurück: Treffer mit eigenem Koeffizienten (Zwillingsfeuer, Splitter, Feuerpfützen)
## behalten ihr Verhältnis.
static func scale_lifesteal_all(hits: Array[AbilityHit], factor: float) -> Array[AbilityHit]:
	for hit in hits:
		hit.lifesteal_coefficient *= factor
	return hits


## Ordnet alle Treffer dieser Fähigkeit zu und gibt sie zurück.
static func attribute_all(hits: Array[AbilityHit], source_id: StringName) -> Array[AbilityHit]:
	for hit in hits:
		hit.source_ability_id = source_id
	return hits


## Gibt allen Treffern ohne Meter-Quelle die Quelle `source` (Damage-Meter) und gibt sie zurück;
## Treffer, deren Entstehung schon einen Teil gesetzt hat (Splash, Splitter, …), behalten ihn.
static func claim_meter_all(
	hits: Array[AbilityHit], source: DamageMeterSource
) -> Array[AbilityHit]:
	for hit in hits:
		if hit.meter_source == null:
			hit.meter_source = source
	return hits


## Setzt das Element aller Treffer und gibt sie zurück.
static func set_element_all(
	hits: Array[AbilityHit], element_kind: Element.Kind
) -> Array[AbilityHit]:
	for hit in hits:
		hit.element = element_kind
	return hits


static func create(hit_target_id: String, hit_amount: float, was_crit: bool = false) -> AbilityHit:
	var hit := AbilityHit.new()
	hit.target_id = hit_target_id
	hit.amount = hit_amount
	hit.is_crit = was_crit
	return hit
