class_name AbilityUpgradeOption
extends Resource
## Eine Option der Level-up-Auswahl (`AbilityUpgradeOption` in abilityUpgradeTypes.ts in TheIdle):
## was der Spieler wählen kann, für welche Fähigkeit sie gilt, wie oft sie vorkommen darf und
## wovon sie abhängt. Das Verhalten steckt im `effect` (eine Klasse je Art, Regel 4). Alle Optionen
## stehen in der `DungeonAbilitiesConfig`.

## Für welche Fähigkeit eine Option gilt (`appliesToAbilityId: string | "any"` der Referenz).
## `UNSET` ist der Ausgangswert einer neuen Resource und ungültig.
enum Scope {
	UNSET,
	## Für jede aktive Fähigkeit (die Freischalt-Optionen und die Boni der freigeschalteten).
	ANY,
	FIREBALL,
	FIREWAVE,
	FLAME_CLOAK,
	METEOR_SHOWER,
	FIRESTORM,
	EMBER_QUAKE,
	WORLD_BLAZE,
	## Für den Start-Zauber des Laufs, was immer er ist (PRD Kettenblitz 4.1): Karten, die nichts
	## Feuerball-Eigenes tun. Die `.tres` speichern die Werte als Zahl: Neue kommen nur ans Ende.
	START_SPELL,
	## Nur für den Kettenblitz als Start-Zauber (seine Meisterkarten, PRD Talentbäume der Zauber 4).
	CHAIN_LIGHTNING,
	## Nur für den Pulsschlag als Start-Zauber (seine Meisterkarten, PRD Talentbäume der Zauber 6).
	PULSE,
	## Nur für die Frostlanze als Start-Zauber (ihre Meisterkarten, PRD Talentbäume der Zauber 7.1).
	FROST_LANCE,
	## Nur für den Glutstrahl als Start-Zauber (seine Meisterkarten, PRD Talentbäume der Zauber 7.2).
	EMBER_BEAM,
	## Nur für die Glutgeister als Start-Zauber (ihre Meisterkarten, PRD Talentbäume der Zauber 7.3).
	EMBER_SPIRITS,
	## Nur für die Runenmine als Start-Zauber (ihre Meisterkarten, PRD Talentbäume der Zauber 7.4).
	RUNE_MINE,
	## Für jede aktive Zusatz-Fähigkeit, nie für den Start-Zauber (PRD Karten 5.2, „Zweitruf“).
	ADDITIONAL_ABILITIES,
}

## Zu welcher Gruppe eine Karte bei der Auswahl gehört (PRD Karten, Builds und Entwicklungen 4.5
## und 4.6): Danach richten sich die Plätze (Zauberplatz, Elementplatz) und die Verteilung der
## freien Plätze. Die `.tres` speichern die Werte als Zahl: Neue kommen nur ans Ende.
enum CardPool {
	## Allgemeine Werte (Ebene 1, Abschnitt 5.1) und Überleben.
	GENERAL,
	## Gezielte und bedingte Werte (Ebenen 2 und 3, Abschnitte 5.2 und 5.3).
	TARGETED,
	## Mechanik-Karten je Tag (Abschnitt 7).
	MECHANIC,
	## Element-Karten (Abschnitt 8.1).
	ELEMENT,
	## Neue Fähigkeiten im Lauf (Mantel, Welle, Schauer).
	ABILITY,
	## Zauberkarten und Meisterkarten des Start-Zaubers (Abschnitt 9.2).
	SPELL,
}

@export_group("Anzeige")
## Eindeutige ID, im Lauf mitgezählt (`maxPicksPerRun`, `requiresUpgradeId`), z. B.
## "fireball_double_shot". Nie nachträglich ändern.
@export var id: String = ""
## Name in der Auswahl.
@export var label: String = ""
## Name mit Element-Bezug (PRD Karten, Builds und Entwicklungen 4.4), Platzhalter
## `{element_adjective}` und `{element_area}` aus den `ElementCardWords` des Start-Zaubers. Leer =
## `label` gilt immer. Beispiel: "{element_adjective} Macht" wird „Glühende Macht“ oder „Geladene
## Macht“.
@export var label_template: String = ""
## Beschreibung in der Auswahl.
@export_multiline var description: String = ""
## Gemeinsamer Name derselben Werteart in mehreren Seltenheiten, z. B. "glowing_power" für die
## normale, seltene, epische und legendäre Glühende Macht. Eine Auswahl zeigt nie zwei Karten
## derselben Familie. Leer = die Option steht allein (die Familie ist ihre `id`).
@export var stat_family: String = ""
## Symbol der Option (ein Emoji oder Zeichen) für die Leiste der gewählten Upgrades im Lauf.
## Leer = der erste Buchstabe des Namens.
@export var icon: String = ""
## Hintergrundbild der Karte in der Auswahl, abgedunkelt und mit Umriss um die Schrift (Werte in der
## `DungeonUiConfig`, Gruppe „Level-up“). Leer = die Karte bleibt einfarbig.
@export var card_background: Texture2D

@export_group("Geltung")
## Für welche Fähigkeit die Option gilt. Bei einem Level-up werden die Optionen der aktiven
## Fähigkeiten, die für den Start-Zauber (`START_SPELL`) und die für `ANY` angeboten; Karten mit
## `FIREBALL` nur, wenn der Feuerball der Start-Zauber ist.
@export var scope: Scope = Scope.UNSET

@export_group("Wirkung")
## Was die Option bewirkt: eine Klasse je Art (z. B. `DamageBonusEffect`).
@export var effect: AbilityUpgradeEffect
## Die Wirkung ab der zweiten Stufe, eine je Stufe (erster Eintrag = Stufe 2); hat die Option mehr
## Stufen als Einträge, gilt der letzte weiter. Leer = `effect` wirkt bei jeder Stufe. Beispiel:
## der Flammenmantel schaltet auf Stufe 1 frei und wird mit jeder weiteren Stufe stärker.
@export var later_stack_effects: Array[AbilityUpgradeEffect] = []

@export_group("Seltenheit")
## Wie selten die Karte ist (bestimmt Ziehchance und Rahmenfarbe, `UpgradePoolConfig`).
@export var rarity: UpgradeRarity.Rarity = UpgradeRarity.Rarity.COMMON
## Relative Häufigkeit innerhalb der Seltenheit (größer als 0). Beispiel: 2 = doppelt so oft wie 1.
@export var weight: float = 1.0
## Gruppe der Karte für Plätze und Verteilung der Auswahl (`CardPool`).
@export var card_pool: CardPool = CardPool.GENERAL

@export_group("Voraussetzungen")
## Mindestens eine aktive Fähigkeit muss einen dieser Tags haben (`AbilityTag`). 0 = keine
## Voraussetzung. Beispiel: Fläche + Aura = "Weite Flammen" erscheint nur mit so einer Fähigkeit.
@export_flags(
	"Projektil:1",
	"AOE:2",
	"Feuer:4",
	"Aura:8",
	"Bewegung:16",
	"Frost:32",
	"Blitz:64",
	"Kette:128",
	"Kanal:256",
	"Begleiter:512",
	"Falle:1024"
)
var required_tags: int = 0
## Alle diese Tags müssen bei aktiven Fähigkeiten vorkommen (PRD Karten, Builds und Entwicklungen
## 4.3). 0 = keine Voraussetzung. Beispiel: Falle + Bewegung für den Minenleger.
@export_flags(
	"Projektil:1",
	"AOE:2",
	"Feuer:4",
	"Aura:8",
	"Bewegung:16",
	"Frost:32",
	"Blitz:64",
	"Kette:128",
	"Kanal:256",
	"Begleiter:512",
	"Falle:1024"
)
var required_all_tags: int = 0
## Keine aktive Fähigkeit darf eines dieser Tags haben. 0 = keine Voraussetzung.
@export_flags(
	"Projektil:1",
	"AOE:2",
	"Feuer:4",
	"Aura:8",
	"Bewegung:16",
	"Frost:32",
	"Blitz:64",
	"Kette:128",
	"Kanal:256",
	"Begleiter:512",
	"Falle:1024"
)
var excluded_tags: int = 0
## Mindestens eine aktive Fähigkeit hat einen dieser Kennwerte (AbilityStatKey). 0 = keine
## Voraussetzung. Beispiel: Geschosse für Mehrfachschuss.
@export_flags(
	"Geschosse:1",
	"Durchschlag:2",
	"Sprünge:4",
	"Sprungweite:8",
	"Fläche:16",
	"Takt:32",
	"Dauer:64",
	"Begleiter:128",
	"Fallen:256",
	"Flugtempo:512",
	"Zustandsstärke:1024"
)
var required_stat_keys: int = 0
## Mindestens so viele verschiedene Elemente im Build (wirksame Tags, Wandelkarten eingerechnet).
## 0 = keine Voraussetzung. Beispiel: 2 für die Reaktionen.
@export_range(0, 3) var required_element_count: int = 0
## Höchstens so viele Elemente im Build; 0 = keine Grenze. Beispiel: 1 für Reinheit.
@export_range(0, 3) var max_element_count: int = 0
## Erst ab diesem Spieler-Level im Lauf ziehbar (mindestens 1). Beispiel: 5.
@export var min_player_level: int = 1
## Die Karte erscheint nur, wenn alle diese Talent-Knoten gewählt sind (`MasteryNodeDef.id`, PRD
## Feuerball-Talentbaum 4.4). Leer = immer. Beispiel: ["fireball_sonnenfeuer",
## "fireball_meisterkarte"] = die Meisterkarte nach Sonnenfeuer.
@export var required_mastery_nodes: Array[StringName] = []

@export_group("Wirksame Tags")
## Tags, die die Fähigkeit dieser Option bekommt, sobald sie gewählt ist (Wandlungen und
## Entwicklungen, PRD Karten, Builds und Entwicklungen 4.2). Gilt für die Fähigkeit der Geltung,
## bei `ANY` und `START_SPELL` für den Start-Zauber. 0 = keine.
@export_flags(
	"Projektil:1",
	"AOE:2",
	"Feuer:4",
	"Aura:8",
	"Bewegung:16",
	"Frost:32",
	"Blitz:64",
	"Kette:128",
	"Kanal:256",
	"Begleiter:512",
	"Falle:1024"
)
var adds_tags: int = 0

@export_group("Verschmelzung")
## Nur bei der Seltenheit Verschmelzung: IDs der Optionen, die auf Maximalstufe sein müssen. Sie
## werden durch die Verschmelzung ersetzt. Beispiel: ["flame_cloak", "fire_wave"]. Bei der
## Seltenheit Entwicklung ist es eine Verschmelzung des Start-Zaubers (ab Zauberrang 10, PRD
## Karten 9.5), Beispiel: ["fire_wave"].
@export var fusion_requires_ids: PackedStringArray = PackedStringArray()
## Nur bei Verschmelzungen: Wirken die Voraussetzungen weiter, obwohl sie ersetzt sind? Sie werden
## dann nicht mehr angeboten und nicht mehr gezeigt, ihre Effekte bleiben (Ewige Glut behält
## Phönixasche und Glutherz).
@export var keeps_required_effects: bool = false

@export_group("Wandlung")
## Nur bei der Seltenheit Wandlung: ID der Option, die diese Wandlung umbaut. Erreicht sie ihre
## Maximalstufe, bietet das nächste Level-up ihre Wandlungen an (PRD Fähigkeiten-Wandlung 3).
## Beispiel: "unlock_meteor_shower".
@export var transforms_option_id: String = ""
## Nur für die Seltenheit Entwicklung: Die Vollendung nennt die ID ihrer Entwicklung (PRD Karten,
## Builds und Entwicklungen 9.3); leer = die Entwicklung selbst.
@export var completes_evolution_id: String = ""

@export_group("Grenzen")
## Wie oft die Option in einem Lauf höchstens gewählt werden darf, danach wird sie nicht mehr
## angeboten. 0 = unbegrenzt (`maxPicksPerRun` der Referenz weggelassen).
@export var max_picks_per_run: int = 0
## ID der Option, die schon einmal gewählt sein muss, bevor diese erscheint (z. B. der Radius des
## Flammenmantels erst nach dem Freischalten). Leer = von Anfang an verfügbar
## (`requiresUpgradeId` weggelassen).
@export var requires_upgrade_id: String = ""


## Gilt die Option für diese Fähigkeit (`ANY` oder genau sie)?
func applies_to(ability_id: DungeonAbility.Id) -> bool:
	return scope == Scope.ANY or is_scoped_to(ability_id)


## Gilt die Option ausdrücklich nur für diese Fähigkeit (nicht `ANY`)? Der Dev-Filter fragt so
## nach Optionen einer abgeschalteten Fähigkeit.
func is_scoped_to(ability_id: DungeonAbility.Id) -> bool:
	if scope == Scope.START_SPELL:
		return DungeonAbility.can_be_start_spell(ability_id)
	if scope == Scope.ADDITIONAL_ABILITIES:
		return not DungeonAbility.can_be_start_spell(ability_id)
	return scope == _scope_of(ability_id)


## Der Name mit den Wörtern dieses Elements (`label_template`); ohne Vorlage oder ohne Wörter
## `label`.
func get_label_for(words: ElementCardWords) -> String:
	if label_template.is_empty() or words == null:
		return label
	return words.fill(label_template)


## Die Fähigkeit, die diese Option betrifft (für `adds_tags`): die der Geltung, bei `ANY` und
## `START_SPELL` der Start-Zauber `start_ability_id`.
func get_target_ability(start_ability_id: DungeonAbility.Id) -> DungeonAbility.Id:
	if scope == Scope.ANY or scope == Scope.START_SPELL:
		return start_ability_id
	for ability_id: DungeonAbility.Id in DungeonAbility.Id.values():
		if scope == _scope_of(ability_id):
			return ability_id
	return start_ability_id


## Die Familie für die Auswahl: `stat_family`, ohne Eintrag die eigene `id`.
func get_family_id() -> String:
	return id if stat_family.is_empty() else stat_family


## Ist die Zahl der Wahlen je Lauf begrenzt?
func has_pick_limit() -> bool:
	return max_picks_per_run > 0


## Die Wirkung dieser Stufe (1-basiert): `effect` für die erste, danach `later_stack_effects`.
func get_effect_for_stack(stack: int) -> AbilityUpgradeEffect:
	if stack <= 1 or later_stack_effects.is_empty():
		return effect
	return later_stack_effects[mini(stack - 2, later_stack_effects.size() - 1)]


## Die Effekte der Stufen 1 bis `stack` in dieser Reihenfolge (Stufe 1 in `effect`, danach
## `later_stack_effects`). Der Feuersturm misst daran den Schaden seiner Vorgänger auf Stufe 5.
func get_effects_up_to_stack(stack: int) -> Array[AbilityUpgradeEffect]:
	var effects: Array[AbilityUpgradeEffect] = []
	for stage in range(1, stack + 1):
		effects.append(get_effect_for_stack(stage))
	return effects


## Sind alle Talent-Knoten gewählt, die die Karte verlangt (`chosen_node_ids`)?
func is_unlocked_by_mastery(chosen_node_ids: Array[StringName]) -> bool:
	for node_id in required_mastery_nodes:
		if not chosen_node_ids.has(node_id):
			return false
	return true


## Ist es eine Verschmelzung?
func is_fusion() -> bool:
	return rarity == UpgradeRarity.Rarity.FUSION


## Ist es eine Wandlung?
func is_transformation() -> bool:
	return rarity == UpgradeRarity.Rarity.TRANSFORMATION


## Ist es eine Entwicklung oder Vollendung des Start-Zaubers?
func is_evolution() -> bool:
	return rarity == UpgradeRarity.Rarity.EVOLUTION


## Ist es die Vollendung einer Entwicklung?
func is_completion() -> bool:
	return is_evolution() and not completes_evolution_id.is_empty()


## Ist es eine Verschmelzung des Start-Zaubers (Seltenheit Entwicklung mit Voraussetzungen)?
func is_spell_fusion() -> bool:
	return is_evolution() and not fusion_requires_ids.is_empty()


## Hängt die Option von einer anderen ab?
func has_requirement() -> bool:
	return not requires_upgrade_id.is_empty()


## Prüft sich selbst (Regel 8). Leere Liste = gültig. Ob `requires_upgrade_id` eine Option gibt und
## die IDs eindeutig sind, prüft die `DungeonAbilitiesConfig`.
func validate() -> Array[String]:
	var problems: Array[String] = []
	if id.is_empty():
		problems.append("id fehlt.")
	if label.is_empty():
		problems.append("label fehlt.")
	if description.is_empty():
		problems.append("description fehlt.")
	if scope == Scope.UNSET:
		problems.append("scope fehlt.")
	if max_picks_per_run < 0:
		problems.append("max_picks_per_run darf nicht negativ sein (ist %d)." % max_picks_per_run)
	problems.append_array(ConfigChecks.find_positive_problems("weight", weight))
	if required_element_count < 0 or required_element_count > 3:
		problems.append(
			"required_element_count muss von 0 bis 3 sein (ist %d)." % required_element_count
		)
	if max_element_count < 0 or max_element_count > 3:
		problems.append("max_element_count muss von 0 bis 3 sein (ist %d)." % max_element_count)
	if (required_all_tags & excluded_tags) != 0:
		problems.append("required_all_tags und excluded_tags widersprechen sich.")
	if not label_template.is_empty() and not label_template.contains("{element_"):
		problems.append(
			"label_template braucht einen Platzhalter {element_adjective} oder {element_area}."
		)
	if min_player_level < 1:
		problems.append("min_player_level muss mindestens 1 sein (ist %d)." % min_player_level)
	if is_fusion() and fusion_requires_ids.is_empty():
		problems.append("fusion_requires_ids fehlt (eine Verschmelzung braucht Voraussetzungen).")
	if not is_fusion() and not is_evolution() and not fusion_requires_ids.is_empty():
		problems.append(
			"fusion_requires_ids gilt nur für die Seltenheit Verschmelzung oder Entwicklung."
		)
	if not is_fusion() and not is_spell_fusion() and keeps_required_effects:
		problems.append("keeps_required_effects gilt nur für Verschmelzungen.")
	if has_requirement() and requires_upgrade_id == id:
		problems.append("requires_upgrade_id verweist auf die Option selbst.")
	if is_transformation() and transforms_option_id.is_empty():
		problems.append("transforms_option_id fehlt (eine Wandlung braucht ihre Fähigkeit).")
	if not is_transformation() and not transforms_option_id.is_empty():
		problems.append("transforms_option_id gilt nur für die Seltenheit Wandlung.")
	if not is_evolution() and not completes_evolution_id.is_empty():
		problems.append("completes_evolution_id gilt nur für die Seltenheit Entwicklung.")
	if is_spell_fusion() and not effect is SpellFusionEffect:
		problems.append("Eine Verschmelzung des Start-Zaubers braucht eine SpellFusionEffect.")
	if is_evolution() and not is_spell_fusion() and not effect is SpellEvolutionEffect:
		problems.append("Eine Entwicklung braucht eine SpellEvolutionEffect.")
	if is_spell_fusion() and not completes_evolution_id.is_empty():
		problems.append("Eine Verschmelzung des Start-Zaubers vollendet keine Entwicklung.")

	if effect == null:
		problems.append("effect fehlt.")
	else:
		for effect_problem in effect.validate():
			problems.append("effect: %s" % effect_problem)
	for stack_index in later_stack_effects.size():
		var stack_effect := later_stack_effects[stack_index]
		if stack_effect == null:
			problems.append("later_stack_effects[%d] fehlt." % stack_index)
			continue
		for effect_problem in stack_effect.validate():
			problems.append("later_stack_effects[%d]: %s" % [stack_index, effect_problem])
	return problems


static func _scope_of(ability_id: DungeonAbility.Id) -> Scope:
	var ability_scope: Scope = Scope.UNSET
	match ability_id:
		DungeonAbility.Id.FIREBALL:
			ability_scope = Scope.FIREBALL
		DungeonAbility.Id.FIREWAVE:
			ability_scope = Scope.FIREWAVE
		DungeonAbility.Id.FLAME_CLOAK:
			ability_scope = Scope.FLAME_CLOAK
		DungeonAbility.Id.METEOR_SHOWER:
			ability_scope = Scope.METEOR_SHOWER
		DungeonAbility.Id.FIRESTORM:
			ability_scope = Scope.FIRESTORM
		DungeonAbility.Id.EMBER_QUAKE:
			ability_scope = Scope.EMBER_QUAKE
		DungeonAbility.Id.WORLD_BLAZE:
			ability_scope = Scope.WORLD_BLAZE
		DungeonAbility.Id.CHAIN_LIGHTNING:
			ability_scope = Scope.CHAIN_LIGHTNING
		DungeonAbility.Id.PULSE:
			ability_scope = Scope.PULSE
		DungeonAbility.Id.FROST_LANCE:
			ability_scope = Scope.FROST_LANCE
		DungeonAbility.Id.EMBER_BEAM:
			ability_scope = Scope.EMBER_BEAM
		DungeonAbility.Id.EMBER_SPIRITS:
			ability_scope = Scope.EMBER_SPIRITS
		DungeonAbility.Id.RUNE_MINE:
			ability_scope = Scope.RUNE_MINE
		_:
			assert(false, "Unbekannte Fähigkeit: %d" % ability_id)
	return ability_scope
