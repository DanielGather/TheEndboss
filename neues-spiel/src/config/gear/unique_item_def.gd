class_name UniqueItemDef
extends Resource
## Was ein Unikat besonders macht (PRD Boss-Ressourcen und Unikate 5.1): statt der zwei Affixe ein
## fester Effekt und ein fester Preis. Hängt als `unique` an einem `GridEquipmentItemDef`; das Stück
## würfelt nur seinen Grundwert, im Tier-Fenster seines Bosses auf `source_tier`. Effekte und Regeln
## gehen über dieselben Sammelstellen wie die Affixe der Ausrüstung (`GearAffixEffects`) und werden
## dort wie sie nach Tags gefiltert. Dasselbe Unikat zweimal im aktiven Raster wirkt einmal.

@export_group("Herkunft")
## ID des Bosses, bei dem das Unikat fällt (`BossLootTable.boss_id`); zugleich die Herkunft des
## Stücks (`ItemAffixes.origin_id`): Sie bestimmt die Barren beim Sockeln und Qualitäts-Wurf.
@export var boss_id: String = ""
## Auf dieser Boss-Stufe fällt das Unikat; ihr Tier-Fenster gilt für den Grundwert (PRD 5.1: Stufe
## 4, Warlock T4–T3, Deathknight T2–T1).
@export var source_tier: int = 4

@export_group("Fund")
## Chance je Sieg gegen seinen Boss auf `source_tier` oder höher (0 bis 1; PRD 5.5: 2 %). Dazu der
## Pech-Ausgleich: eine Regel mit der Item-ID als Schlüssel in `pity_rules.tres` (persistent).
@export_range(0.0, 1.0, 0.001) var drop_chance: float = 0.02

@export_group("Wirkung")
## Die Fähigkeiten-Effekte, solange das Stück im aktiven Raster liegt. Jeder wirkt nur auf Zauber,
## zu deren Tags er passt (`applies_to_tags`, `get_needed_tags`). Sie stehen vor den Runen des
## Stabs, deshalb geht eine Krit-Regel hier jeder Rune vor (PRD 5.2). Die Qualität ändert sie nicht.
@export var effects: Array[AbilityUpgradeEffect] = []
## Die Regeln der Figur, solange das Stück im aktiven Raster liegt (z. B. der Selbstbrand des
## Glutträgers, PRD 5.4). Leer = keine.
@export var rules: Array[PassiveRuleDef] = []
## Der Effekt als Text, im Infokasten unter dem Grundwert („+2 Geschosse …“).
@export_multiline var description: String = ""
## Der Preis als Text, rot unter dem Effekt (wie der Nachteil eines verfluchten Relikts).
@export_multiline var drawback_text: String = ""
## Der Preis kurz für die Warnung vor einem Lauf („Du brennst“); steht nach dem Muster
## `UniqueConfig.run_warning_format`.
@export var run_warning_text: String = ""

@export_group("Aussehen")
## Akzentfarbe des Unikats (Regel 14): Schein im Raster und die Zeile des Effekts. Passt zu seinem
## Bild und unterscheidet sich von der Farbe der Seltenheit.
@export var accent_color: Color = Color(1.0, 0.55, 0.2)

@export_group("Stärke-Messung")
## Geschätzter Faktor auf den Schaden eines passenden Builds, für die gemessene Spielerstärke.
## Solange Daniel Frage F5 nicht anders entscheidet, zählen Unikate nicht zur Stärke; der Wert wird
## dann nicht gelesen (über 0).
@export var power_damage_factor: float = 1.0


## Prüft sich selbst (Regel 8). Ob es den Boss gibt, prüft der `GearContentCheck`.
func validate() -> Array[String]:
	var problems: Array[String] = []
	if boss_id.strip_edges().is_empty():
		problems.append("boss_id fehlt.")
	if source_tier < 1:
		problems.append("source_tier muss mindestens 1 sein (ist %d)." % source_tier)
	if drop_chance <= 0.0 or drop_chance > 1.0:
		problems.append("drop_chance muss über 0 und höchstens 1 sein (ist %s)." % drop_chance)
	if effects.is_empty() and rules.is_empty():
		problems.append("Ein Unikat braucht mindestens einen Effekt oder eine Regel.")
	for effect_index in effects.size():
		var effect := effects[effect_index]
		if effect == null:
			problems.append("effects[%d] fehlt." % effect_index)
			continue
		for problem in effect.validate():
			problems.append("effects[%d]: %s" % [effect_index, problem])
	for rule_index in rules.size():
		if rules[rule_index] == null:
			problems.append("rules[%d] fehlt." % rule_index)
			continue
		for problem in rules[rule_index].validate():
			problems.append("rules[%d]: %s" % [rule_index, problem])
	for field_name: String in ["description", "drawback_text", "run_warning_text"]:
		if (get(field_name) as String).strip_edges().is_empty():
			problems.append("%s fehlt." % field_name)
	problems.append_array(
		ConfigChecks.find_positive_problems("power_damage_factor", power_damage_factor)
	)
	return problems
