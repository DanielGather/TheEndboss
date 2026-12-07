class_name RuneDropConfig
extends Resource
## Woher Unterstützungs- und Auslöser-Runen fallen (PRD Stäbe/Runen/Passivbaum 5.8, Muster
## `RelicDropConfig`; Auslöser seit dem Shop-Umbau 07.12.):
## die Chance je Truhenstufe, die Chance beim Boss-Sieg und das Gewicht jeder Rune im Pool. Eine
## Instanz in `RuneCatalog.drops`.

@export_group("Truhen")
## Chance einer Bronze-Truhe auf eine Rune (0 bis 1). Beispiel: 0.
@export_range(0.0, 1.0, 0.01) var bronze_chance: float = 0.0
## Chance einer Silber-Truhe auf eine Rune (0 bis 1). Beispiel: 0,15.
@export_range(0.0, 1.0, 0.01) var silver_chance: float = 0.15
## Chance einer Gold-Truhe auf eine Rune (0 bis 1). Beispiel: 0,5.
@export_range(0.0, 1.0, 0.01) var gold_chance: float = 0.5
## Die Stufe einer Rune aus einer Truhe (ab 1). Beispiel: 1.
@export var chest_level: int = 1

@export_group("Boss-Sieg")
## Chance auf eine Rune zusätzlich zur Beute-Auswahl nach einem Sieg (0 bis 1). Beispiel: 0,25.
@export_range(0.0, 1.0, 0.01) var boss_chance: float = 0.25
## Die Stufe der Rune auf niedrigen Boss-Stufen (ab 1). Beispiel: 1.
@export var boss_level: int = 1
## Ab dieser Boss-Stufe fällt die Rune auf `boss_higher_level` (ab 1). Beispiel: 3.
@export var boss_higher_level_from_tier: int = 3
## Die Stufe der Rune ab `boss_higher_level_from_tier`. Beispiel: 2.
@export var boss_higher_level: int = 2

@export_group("Pool")
## Gewicht je Unterstützungs- oder Auslöser-Rune (Kennung -> Gewicht über 0). Gleiches Gewicht =
## gleich häufig.
@export var weights: Dictionary[StringName, float] = {}


## Die Chance einer Truhe dieser Stufe.
func get_chest_chance(tier: ChestTier.Tier) -> float:
	match tier:
		ChestTier.Tier.SILVER:
			return silver_chance
		ChestTier.Tier.GOLD:
			return gold_chance
	return bronze_chance


## Die Stufe der Rune eines Bosses auf dieser Boss-Stufe.
func get_boss_level(boss_tier: int) -> int:
	return boss_higher_level if boss_tier >= boss_higher_level_from_tier else boss_level


## Prüft sich selbst gegen den Katalog (Regel 8). Leere Liste = gültig.
func validate(catalog: RuneCatalog) -> Array[String]:
	var problems: Array[String] = []
	for chance_name: String in ["bronze_chance", "silver_chance", "gold_chance", "boss_chance"]:
		problems.append_array(
			ConfigChecks.find_range_problems(chance_name, get(chance_name), 0.0, 1.0)
		)
	var max_level := catalog.config.max_level if catalog.config != null else 1
	for level_name: String in ["chest_level", "boss_level", "boss_higher_level"]:
		var level: int = get(level_name)
		if level < 1 or level > max_level:
			problems.append(
				"%s muss von 1 bis %d liegen (ist %d)." % [level_name, max_level, level]
			)
	if weights.is_empty():
		problems.append("weights ist leer.")
	for rune_id in weights:
		var trigger_rune := catalog.get_trigger_rune(rune_id)
		if trigger_rune != null:
			problems.append_array(_find_trigger_level_problems(trigger_rune))
		elif catalog.get_support_rune(rune_id) == null:
			problems.append('weights: "%s" ist weder Unterstützungs- noch Auslöser-Rune.' % rune_id)
		if weights[rune_id] <= 0.0:
			problems.append('weights: "%s" braucht ein Gewicht über 0.' % rune_id)
	return problems


## Eine Auslöser-Rune hat weniger Stufen als eine Unterstützungs-Rune: Jede Stufe, auf der sie
## fallen kann, muss es bei ihr geben.
func _find_trigger_level_problems(trigger_rune: TriggerRuneDef) -> Array[String]:
	var problems: Array[String] = []
	var level_count := trigger_rune.lockout_ms_by_level.size()
	for level_name: String in ["chest_level", "boss_level", "boss_higher_level"]:
		var level: int = get(level_name)
		if level > level_count:
			problems.append(
				'weights: "%s" hat keine Stufe %d (%s).' % [trigger_rune.id, level, level_name]
			)
	return problems
