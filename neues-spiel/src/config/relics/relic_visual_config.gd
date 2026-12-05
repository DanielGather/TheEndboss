class_name RelicVisualConfig
extends Resource
## Darstellung der Relikte (PRD_Sockel_Praegen 4.5): Farbe und Name je Stufe, die Schwelle für den
## Stern eines perfekten Wurfs und die festen Zeilen im Tooltip.

@export_group("Stufen")
## Farbe von Selten.
@export var rare_color: Color = Color("6a8cff")
## Farbe von Legendär.
@export var legendary_color: Color = Color("ffc23d")
## Farbe von Verflucht.
@export var cursed_color: Color = Color("e0464b")
## Namen der Stufen in der Reihenfolge Selten, Legendär, Verflucht.
@export var tier_names: Array[String] = ["Selten", "Legendär", "Verflucht"]

@export_group("Wurf")
## Ab dieser Wurf-Qualität (0 bis 1) bekommt ein Relikt einen Stern.
@export_range(0.0, 1.0, 0.01) var perfect_roll_threshold: float = 0.98
## Zeile je Wurf bei gehaltener Alt-Taste; Platzhalter `{label}`, `{value}` und `{range}`.
@export var roll_detail_format: String = "{label}: {value} (möglich {range})"
## Zeile bei gehaltener Alt-Taste für ein Relikt ohne Wurf.
@export var fixed_value_text: String = "Fester Wert, wird nicht gewürfelt."
## Zeile der Wurf-Qualität; Platzhalter `{percent}`.
@export var roll_quality_format: String = "Wurf {percent} %"
## Hängt an die Wurf-Qualität eines perfekten Wurfs.
@export var perfect_roll_mark: String = " ★"

@export_group("Texte")
## Größe; Platzhalter `{count}` (Sockel).
@export var socket_cost_format: String = "{count} Sockel"
## Feste Zeile im Tooltip eines ungeprägten Relikts.
@export var unminted_text: String = "Wirkt nur im Dungeon. Wird beim Prägen verbraucht."
## Zeile, wenn das Relikt eine Fähigkeit braucht; Platzhalter `{ability}`.
@export var requires_ability_format: String = "Benötigt: {ability}"
## Namen der Fähigkeiten in der Reihenfolge von `DungeonAbility.Id` (für „Benötigt: …“).
@export var ability_names: Array[String] = [
	"Feuerball",
	"Feuerwelle",
	"Flammenmantel",
	"Meteorschauer",
	"Feuersturm",
	"Glutbeben",
	"Weltenbrand",
	"Kettenblitz",
	"Pulsschlag",
	"Frostlanze",
	"Glutstrahl",
	"Glutgeister",
	"Runenmine",
]
## Zeile der Sockel im Infokasten eines Items; Platzhalter `{sockets}`.
@export var socket_line_format: String = "Sockel: {sockets}"
## Zeichen eines belegten Sockels (je Sockel einmal, ein 1×2-Relikt also zweimal).
@export var socket_filled_mark: String = "◆"
## Ein freier Sockel.
@export var socket_free_text: String = "◇ frei"
## Zwischen den Sockeln.
@export var socket_separator: String = " · "
## Ein Relikt, das nach einer Config-Änderung nicht mehr passt; Platzhalter `{relic}`.
@export var socket_no_room_format: String = "⚠ {relic} passt nicht mehr – umprägen"
## Hinweis unter den Sockeln.
@export var sockets_dungeon_hint: String = "Relikte wirken nur im Dungeon"
## Zusatz eines Relikts, das nicht wirkt, weil ein gleiches mit besserem Wurf wirkt.
@export var duplicate_text: String = "doppelt – wirkt nicht"
## Zusatz eines Relikts, das nach einer Config-Änderung nicht mehr auf sein Item passt.
@export var no_room_text: String = "passt nicht mehr – umprägen"

@export_group("Dungeon")
## Beschriftung der Zeile in der Vorbereitung (Dungeon-Auswahl).
@export var active_relics_label: String = "Aktive Relikte:"
## Ohne geprägte Relikte im aktiven Raster.
@export var no_active_relics_text: String = "keine (beim Juwelier prägen)"
## Warnung, wenn Vorbestimmungen keinen Fähigkeitsplatz mehr finden; Platzhalter `{count}`.
@export var start_upgrades_dropped_format: String = "{count} Vorbestimmungen ohne freien Platz"
## Dieselbe Warnung für genau eine; Platzhalter `{count}`.
@export var start_upgrades_dropped_one_format: String = "{count} Vorbestimmung ohne freien Platz"
## Warnung vor dem Lauf je verfluchtem Relikt; Platzhalter `{drawback}`.
@export var cursed_warning_format: String = "Verflucht: {drawback}"
## Kantenlänge der Steine in der Vorbereitung.
@export var preparation_icon_size_px: int = 22
## Überschrift im Tab-Fenster des Laufs.
@export var run_heading: String = "Relikte"
## Dev-Zeile im Tab-Fenster (nur Debug-Build); Platzhalter `{choices}`, `{radius}`, `{damage}`.
@export var dev_modifiers_format: String = "Dev: Karten +{choices}, Radius +{radius}, {damage}"

@export_group("Regeln-Fenster")
## Überschrift der Grundregeln.
@export var info_rules_heading: String = "So funktionieren Relikte"
## Die Grundregeln; Platzhalter `{sockets}` (Sockel-Regel), `{cost}` (Prägen Selten) und
## `{major_cost}` (Prägen Legendär/Verflucht).
@export var info_rules_lines: Array[String] = [
	"Relikte findest du in Silber- und Gold-Truhen. Im Lager liegen sie als Stein (1×1 oder 1×2).",
	"Beim Juwelier prägst du sie auf ein Item; dabei verschwinden sie. Sockel: {sockets}.",
	"Prägen kostet {cost} (Legendär und Verflucht {major_cost}); ein 1×2-Relikt braucht 2 Sockel.",
	"Relikte wirken nur im Dungeon und nur, wenn das Item im aktiven Raster liegt.",
	"Gleiche Relikte wirken nur einmal: Es zählt der beste Wurf. Verschiedene addieren sich.",
	"Umprägen zieht ein Relikt mit seinem Wurf auf ein anderes Item um; Leeren zerstört es.",
]
## Zeile bei einer Truhe mit Relikten aus dem seltenen Pool; Platzhalter `{percent}`.
@export var info_chest_format: String = "Dazu mit {percent} % ein Relikt (Selten)"
## Zeile bei einer Truhe mit Gold-Pool; Platzhalter `{percent}`, `{rare}` und `{gold}`.
@export var info_chest_gold_format: String = (
	"Dazu mit {percent} % ein Relikt: {rare} % Selten," + " {gold} % Legendär oder Verflucht"
)
## Überschrift je Art der Relikte; Platzhalter `{category}`.
@export var info_category_format: String = "Relikte: {category}"
## Namen der Arten in der Reihenfolge von `RelicDef.Category`.
@export var category_names: Array[String] = ["Fähigkeit", "Karten", "Beute", "Fluch", "Build"]
## Je Relikt; Platzhalter `{name}`, `{tier}`, `{sockets}`, `{description}` (mit Bereich).
@export var info_relic_format: String = "{name} ({tier}, {sockets}): {description}"

@export_group("Wartende Funde")
## Zeile im Inventar, wenn gefundene Relikte keinen Platz im Lager hatten; Platzhalter `{count}`.
@export var pending_format: String = "{count} gefundene Relikte warten auf Platz im Lager"
## Dieselbe Zeile für genau ein Relikt; Platzhalter `{count}`.
@export var pending_one_format: String = "{count} gefundenes Relikt wartet auf Platz im Lager"
## Knopf daneben.
@export var pending_button_text: String = "Ins Lager legen"

@export_group("Hinweise")
## Hinweis, wenn ein Relikt ins aktive Raster soll.
@export
var active_grid_rejected_text: String = "Relikte wirken nur geprägt – präge sie beim Juwelier."


## Die Farbe einer Stufe.
func get_tier_color(tier: RelicDef.Tier) -> Color:
	match tier:
		RelicDef.Tier.LEGENDARY:
			return legendary_color
		RelicDef.Tier.CURSED:
			return cursed_color
	return rare_color


## Der Name einer Stufe.
func get_tier_name(tier: RelicDef.Tier) -> String:
	return tier_names[tier] if tier < tier_names.size() else ""


## Der Name einer Art.
func get_category_name(category: RelicDef.Category) -> String:
	return category_names[category] if category < category_names.size() else ""


## Der Name einer Fähigkeit.
func get_ability_name(ability: DungeonAbility.Id) -> String:
	return ability_names[ability] if ability < ability_names.size() else ""


## Die Zeile der Wurf-Qualität („Wurf 82 %“, ab der Schwelle mit Stern).
func format_roll_quality(quality: float) -> String:
	var text := roll_quality_format.format({"percent": str(roundi(quality * 100.0))})
	return text + perfect_roll_mark if quality >= perfect_roll_threshold else text


## Prüft sich selbst (Regel 8).
func validate() -> Array[String]:
	var problems: Array[String] = []
	if ability_names.size() != DungeonAbility.Id.size():
		problems.append(
			(
				"ability_names braucht %d Namen (hat %d)."
				% [DungeonAbility.Id.size(), ability_names.size()]
			)
		)
	if category_names.size() != RelicDef.Category.size():
		problems.append(
			(
				"category_names braucht %d Namen (hat %d)."
				% [RelicDef.Category.size(), category_names.size()]
			)
		)
	if tier_names.size() != RelicDef.Tier.size():
		problems.append(
			"tier_names braucht %d Namen (hat %d)." % [RelicDef.Tier.size(), tier_names.size()]
		)
	problems.append_array(
		ConfigChecks.find_template_problems(
			"roll_quality_format", roll_quality_format, PackedStringArray(["percent"])
		)
	)
	problems.append_array(
		ConfigChecks.find_template_problems(
			"socket_cost_format", socket_cost_format, PackedStringArray(["count"])
		)
	)
	problems.append_array(
		ConfigChecks.find_template_problems(
			"requires_ability_format", requires_ability_format, PackedStringArray(["ability"])
		)
	)
	problems.append_array(
		ConfigChecks.find_template_problems(
			"socket_line_format", socket_line_format, PackedStringArray(["sockets"])
		)
	)
	problems.append_array(
		ConfigChecks.find_template_problems(
			"socket_no_room_format", socket_no_room_format, PackedStringArray(["relic"])
		)
	)
	problems.append_array(
		ConfigChecks.find_template_problems(
			"roll_detail_format", roll_detail_format, PackedStringArray(["label", "value", "range"])
		)
	)
	problems.append_array(
		ConfigChecks.find_template_problems(
			"info_relic_format",
			info_relic_format,
			PackedStringArray(["name", "tier", "sockets", "description"])
		)
	)
	for text_name: String in [
		"unminted_text", "active_grid_rejected_text", "socket_filled_mark", "socket_free_text"
	]:
		if String(get(text_name)).strip_edges().is_empty():
			problems.append("%s darf nicht leer sein." % text_name)
	return problems
