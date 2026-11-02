class_name DungeonInfoUiConfig
extends Resource
## Die Texte, Maße und Farben der Dungeon-Info-Box (PRD Fähigkeiten-Upgrades 11): Überschriften,
## Satzvorlagen und die Beschriftung der Bedienung. Der Inhalt selbst entsteht aus den Inhalten des
## Spiels (`DungeonInfoBuilder`), hier steht nie ein Wert eines Gegners, Affixes oder Items. Die
## Vorlagen haben benannte Platzhalter in geschweiften Klammern; `validate()` prüft, dass jeder da
## ist.

@export_group("Überschriften")
## Titel der Box; Platzhalter `{dungeon}` und `{tier}`.
@export var title_format: String = "{dungeon} · Stufe {tier}"
## Überschrift der Regeln.
@export var rules_heading: String = "Regeln"
## Überschrift der Werte im Dungeon.
@export var stats_heading: String = "Deine Werte im Dungeon"
## Überschrift der Heilungsregeln.
@export var healing_heading: String = "Heilung"
## Überschrift der Gegner.
@export var enemies_heading: String = "Gegner"
## Überschrift der Elites und ihrer Affixe.
@export var elites_heading: String = "Elite-Gegner"
## Überschrift der Beute.
@export var drops_heading: String = "Beute"
## Überschrift der möglichen Upgrades.
@export var upgrades_heading: String = "Mögliche Upgrades"

@export_group("Endbedingung")
## Überleben; Platzhalter `{time}` (m:ss).
@export var end_survival_format: String = "Überlebe {time} Minuten"
## Alle Gegner besiegen.
@export var end_defeat_all_text: String = "Besiege alle Gegner"
## Nur der Tod beendet den Lauf.
@export var end_endless_text: String = "Endlos: Nur dein Tod beendet den Lauf"
## Den Boss besiegen.
@export var end_boss_text: String = "Besiege den Boss"
## Eine Zeile je Modifikator; Platzhalter `{label}` und `{description}`.
@export var modifier_line_format: String = "{label}: {description}"

@export_group("Werte")
## Eine Zeile je geänderten Wert; Platzhalter `{stat}`, `{full}` (mit Ausrüstung) und `{dungeon}`.
@export var stat_line_format: String = "{stat}: {full} → {dungeon} im Dungeon"

@export_group("Heilung")
## Obergrenze des Lebensraubs; Platzhalter `{percent}`.
@export var lifesteal_cap_format: String = (
	"Lebensraub heilt höchstens {percent} % deines" + " Lebens pro Sekunde."
)
## Lebensraub ist aus.
@export var lifesteal_off_text: String = "In diesem Dungeon wirkt kein Lebensraub."
## Fähigkeiten, die nur teilweise heilen; Platzhalter `{abilities}` (Namen, mit Komma).
@export var partial_lifesteal_format: String = "{abilities} heilen mit Lebensraub nur teilweise."
## Eine Zeile je Heilungsreduktion der Gegner; Platzhalter `{name}` und `{description}`.
@export var debuff_line_format: String = "{name}: {description}"

@export_group("Gegner")
## Ein Gegner; Platzhalter `{name}` und `{timing}` (leer oder "ab Minute X").
@export var enemy_line_format: String = "{name}{timing}"
## Zeitversetzt im Pool; Platzhalter `{minute}`.
@export var enemy_timing_format: String = " (ab Minute {minute})"
## Der besondere Effekt eines Gegners hinter seiner Zeile; Platzhalter `{effect}`.
@export var enemy_effect_format: String = " – {effect}"
## Chance auf einen Elite; Platzhalter `{percent}`.
@export var elite_chance_format: String = "Elite-Chance: ca. {percent} %, steigt mit der Zeit"
## Anzahl der Affixe, wenn sie schwankt; Platzhalter `{min}` und `{max}`.
@export var elite_affix_range_format: String = "Affixe pro Elite: {min} bis {max}"
## Anzahl der Affixe, wenn sie feststeht; Platzhalter `{count}`.
@export var elite_affix_fixed_format: String = "Affixe pro Elite: {count}"
## Ein Affix; Platzhalter `{name}` und `{description}`.
@export var affix_line_format: String = "{name}: {description}"

@export_group("Beute")
## Ein Drop; Platzhalter `{item}`, `{frequency}` (Wort), `{percent}` (leer oder Prozentzahl),
## `{quantity}` und `{source}`.
@export var drop_line_format: String = "{item} – {frequency}{percent}, {quantity} – {source}"
## "häufig".
@export var frequency_common_text: String = "häufig"
## "gelegentlich".
@export var frequency_uncommon_text: String = "gelegentlich"
## "selten".
@export var frequency_rare_text: String = "selten"
## Zusatz mit der Prozentzahl; Platzhalter `{percent}`.
@export var drop_percent_format: String = " (ca. {percent} %)"
## Genau ein Stück; Platzhalter `{count}`.
@export var quantity_single_format: String = "{count} Stück"
## Von bis; Platzhalter `{min}` und `{max}`.
@export var quantity_range_format: String = "{min}–{max} Stück"
## Alle Gegner des Pools droppen es.
@export var source_all_text: String = "alle Gegner"
## Nur einige Gegner; Platzhalter `{enemies}` (Namen, mit Komma).
@export var source_some_format: String = "nur {enemies}"
## Die EXP-Orbs, die jeder Gegner fallen lässt.
@export var exp_orbs_text: String = "EXP-Orbs (jeder Gegner)"

@export_group("Bedienung")
## Beschriftung des Knopfes, der die Box zeigt (die Schrift hat keine Symbole: ein "i").
@export var info_button_text: String = "i"
## Tooltip-Text des Knopfes (nötig, damit der Tooltip erscheint).
@export var info_button_tooltip: String = "Regeln dieses Dungeons"
## Knopf der angepinnten Box: schließen.
@export var close_button_text: String = "Schließen"
## Knopf im Pausenmenü.
@export var pause_rules_button_text: String = "Dungeon-Regeln"
## Zwischenüberschrift der normalen Upgrades.
@export var upgrade_group_common_text: String = "Normal"
## Zwischenüberschrift der seltenen Upgrades.
@export var upgrade_group_rare_text: String = "Selten"
## Zwischenüberschrift der legendären Upgrades.
@export var upgrade_group_legendary_text: String = "Legendär"
## Zwischenüberschrift der Verschmelzungen.
@export var upgrade_group_fusion_text: String = "Verschmelzung"
## Knopf: die Liste der Upgrades ausklappen.
@export var upgrades_show_text: String = "Mögliche Upgrades anzeigen"
## Knopf: die Liste der Upgrades einklappen.
@export var upgrades_hide_text: String = "Mögliche Upgrades verbergen"

@export_group("Maße und Farben")
## Breite der Box in Pixeln der Basisauflösung (größer als 0).
@export var panel_width_px: int = 420
## Höhe der angepinnten Box in Pixeln (größer als 0); längerer Inhalt scrollt.
@export var popup_height_px: int = 640
## Kantenlänge der Item-Symbole in Pixeln (größer als 0).
@export var icon_size_px: int = 20
## Kantenlänge des Farbpunkts eines Affixes in Pixeln (größer als 0).
@export var swatch_size_px: int = 12
## Farbe von Nachteilen (gedämpftes Orange).
@export var worse_color: Color = Color("e0a060")
## Farbe von Verbesserungen (Grün).
@export var better_color: Color = Color("6fd08c")


## Der Titel der Box.
func build_title(dungeon_name: String, tier: int) -> String:
	return title_format.format({"dungeon": dungeon_name, "tier": str(tier)})


## Die Zwischenüberschrift einer Seltenheit in der Liste der Upgrades.
func get_upgrade_group_text(rarity: UpgradeRarity.Rarity) -> String:
	match rarity:
		UpgradeRarity.Rarity.RARE:
			return upgrade_group_rare_text
		UpgradeRarity.Rarity.LEGENDARY:
			return upgrade_group_legendary_text
		UpgradeRarity.Rarity.FUSION:
			return upgrade_group_fusion_text
		_:
			return upgrade_group_common_text


## Das Wort zu einer Häufigkeit.
func get_frequency_text(frequency: DropFrequency.Frequency) -> String:
	match frequency:
		DropFrequency.Frequency.COMMON:
			return frequency_common_text
		DropFrequency.Frequency.UNCOMMON:
			return frequency_uncommon_text
		_:
			return frequency_rare_text


## Prüft sich selbst (Regel 8). Leere Liste = gültig.
func validate() -> Array[String]:
	var problems: Array[String] = []
	var templates: Dictionary[String, PackedStringArray] = {
		"title_format": PackedStringArray(["dungeon", "tier"]),
		"end_survival_format": PackedStringArray(["time"]),
		"modifier_line_format": PackedStringArray(["label", "description"]),
		"stat_line_format": PackedStringArray(["stat", "full", "dungeon"]),
		"lifesteal_cap_format": PackedStringArray(["percent"]),
		"partial_lifesteal_format": PackedStringArray(["abilities"]),
		"debuff_line_format": PackedStringArray(["name", "description"]),
		"enemy_line_format": PackedStringArray(["name", "timing"]),
		"enemy_timing_format": PackedStringArray(["minute"]),
		"enemy_effect_format": PackedStringArray(["effect"]),
		"elite_chance_format": PackedStringArray(["percent"]),
		"elite_affix_range_format": PackedStringArray(["min", "max"]),
		"elite_affix_fixed_format": PackedStringArray(["count"]),
		"affix_line_format": PackedStringArray(["name", "description"]),
		"drop_line_format":
		PackedStringArray(["item", "frequency", "percent", "quantity", "source"]),
		"drop_percent_format": PackedStringArray(["percent"]),
		"quantity_single_format": PackedStringArray(["count"]),
		"quantity_range_format": PackedStringArray(["min", "max"]),
		"source_some_format": PackedStringArray(["enemies"]),
	}
	for property_name in templates:
		problems.append_array(
			ConfigChecks.find_template_problems(
				property_name, str(get(property_name)), templates[property_name]
			)
		)
	var plain_texts: Array[String] = [
		"rules_heading",
		"stats_heading",
		"healing_heading",
		"enemies_heading",
		"elites_heading",
		"drops_heading",
		"upgrades_heading",
		"end_defeat_all_text",
		"end_endless_text",
		"end_boss_text",
		"lifesteal_off_text",
		"frequency_common_text",
		"frequency_uncommon_text",
		"frequency_rare_text",
		"source_all_text",
		"exp_orbs_text",
		"info_button_text",
		"info_button_tooltip",
		"close_button_text",
		"pause_rules_button_text",
		"upgrades_show_text",
		"upgrades_hide_text",
		"upgrade_group_common_text",
		"upgrade_group_rare_text",
		"upgrade_group_legendary_text",
		"upgrade_group_fusion_text",
	]
	for text_name in plain_texts:
		if str(get(text_name)).strip_edges().is_empty():
			problems.append("%s darf nicht leer sein." % text_name)
	for size_name: String in [
		"panel_width_px", "popup_height_px", "icon_size_px", "swatch_size_px"
	]:
		if int(get(size_name)) <= 0:
			problems.append(
				"%s muss größer als 0 sein (ist %d)." % [size_name, int(get(size_name))]
			)
	return problems
