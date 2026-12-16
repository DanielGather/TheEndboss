class_name BossConditionTextConfig
extends Resource
## Der eine Wortlaut für die Zahl der Bedingungen eines Boss-Kampfs (PRD Boss-Bedingungen, Etappe
## 3): Gebucht und in den Beutetabellen steht sie als Stufe (1 + Zahl der Bedingungen, höchstens die
## letzte), der Spieler sieht nur „ohne Bedingung“, „mit 2 Bedingungen“ oder „ab 3 Bedingungen“.
## Hängt an der `DungeonInfoUiConfig` (`boss_conditions`).

@export_group("Genaue Zahl")
## Keine Bedingung.
@export var count_none_text: String = "ohne Bedingung"
## Genau eine Bedingung.
@export var count_one_text: String = "mit 1 Bedingung"
## Mehrere Bedingungen; Platzhalter `{count}`.
@export var count_format: String = "mit {count} Bedingungen"

@export_group("Mindestzahl")
## Schon ohne Bedingung.
@export var from_none_text: String = "auch ohne Bedingung"
## Eine Bedingung oder mehr.
@export var from_one_text: String = "ab 1 Bedingung"
## So viele Bedingungen oder mehr; Platzhalter `{count}`.
@export var from_format: String = "ab {count} Bedingungen"

@export_group("Bereich")
## Keine oder eine Bedingung.
@export var up_to_one_text: String = "bis 1 Bedingung"
## Höchstens so viele Bedingungen; Platzhalter `{count}`.
@export var up_to_format: String = "bis {count} Bedingungen"
## Von bis; Platzhalter `{min}` und `{max}`.
@export var range_format: String = "mit {min} bis {max} Bedingungen"

@export_group("Beute")
## Mit welchen Tiers die Teile der Beute-Auswahl würfeln; Platzhalter `{count}` (Affixe je Teil) und
## `{chances}` (Chance je Tier).
@export var loot_tiers_format: String = (
	"Jedes Teil würfelt einen Grundwert und {count} Affixe, jeden Wert mit eigenem Tier:"
	+ " {chances} (Tier 1 ist der beste)."
)
## Dieselbe Zeile, wenn nur ein Tier fällt; Platzhalter `{count}` und `{tier}`.
@export var loot_single_tier_format: String = (
	"Jedes Teil würfelt einen Grundwert und {count} Affixe, alle in Tier {tier}"
	+ " (Tier 1 ist der beste)."
)
## Ein Tier-Fenster eines Bosses auf der Seite „Ausrüstung und Affixe“; Platzhalter `{conditions}`
## und `{tiers}`.
@export var window_format: String = "{conditions}: {tiers}"


## So viele Bedingungen, genau.
func describe_count(count: int) -> String:
	if count <= 0:
		return count_none_text
	return CountText.pick(count, count_one_text, count_format).format({"count": str(count)})


## Die Bedingungen einer Stufe; die letzte von `tier_count` steht für „so viele oder mehr“.
func describe_tier(tier: int, tier_count: int) -> String:
	if tier > 1 and tier >= tier_count:
		return describe_from_tier(tier)
	return describe_count(tier - 1)


## Diese Stufe oder eine höhere.
func describe_from_tier(tier: int) -> String:
	if tier <= 1:
		return from_none_text
	return CountText.pick(tier - 1, from_one_text, from_format).format({"count": str(tier - 1)})


## Alle Stufen von `from_tier` bis `to_tier`.
func describe_tier_range(from_tier: int, to_tier: int) -> String:
	if to_tier <= from_tier:
		return describe_count(from_tier - 1)
	if from_tier > 1:
		return range_format.format({"min": str(from_tier - 1), "max": str(to_tier - 1)})
	return CountText.pick(to_tier - 1, up_to_one_text, up_to_format).format(
		{"count": str(to_tier - 1)}
	)


## Prüft sich selbst (Regel 8). Leere Liste = gültig.
func validate() -> Array[String]:
	var problems: Array[String] = []
	var templates: Dictionary[String, PackedStringArray] = {
		"count_none_text": PackedStringArray(),
		"count_one_text": PackedStringArray(),
		"count_format": PackedStringArray(["count"]),
		"from_none_text": PackedStringArray(),
		"from_one_text": PackedStringArray(),
		"from_format": PackedStringArray(["count"]),
		"up_to_one_text": PackedStringArray(),
		"up_to_format": PackedStringArray(["count"]),
		"range_format": PackedStringArray(["min", "max"]),
		"loot_tiers_format": PackedStringArray(["count", "chances"]),
		"loot_single_tier_format": PackedStringArray(["count", "tier"]),
		"window_format": PackedStringArray(["conditions", "tiers"]),
	}
	for property_name in templates:
		problems.append_array(
			ConfigChecks.find_template_problems(
				property_name, str(get(property_name)), templates[property_name]
			)
		)
	return problems
