class_name WorkbenchUiConfig
extends Resource
## Die Werkbank im Schmiede-Fenster (PRD Item-Umschmieden 7, Etappe 4): Texte, Zeiten, Farben und
## Partikel. Welche Schritte es gibt, mit Namen, Beschreibung und Akzentfarbe, steht in der
## `ReforgeConfig` (`actions`); hier nur, wie die Werkbank sie zeigt.

## Texte, die gesetzt sein müssen.
const _TEXTS: Array[String] = [
	"piece_heading",
	"empty_slot_text",
	"no_piece_reason",
	"before_heading",
	"actions_heading",
	"cost_heading",
	"essence_heading",
	"chance_separator",
	"confirm_button_text",
	"cancel_text",
	"result_reroll_text",
	"corrupt_confirm_text",
	"afterglow_keeps_text",
	"result_afterglow_text",
	"hold_heading",
	"transfer_source_heading",
	"transfer_empty_source_text",
	"transfer_source_affix_heading",
	"transfer_target_heading",
	"transfer_no_source_reason",
	"transfer_crumble_text",
	"choice_place_heading",
	"choice_options_heading",
	"choice_page_text",
	"choice_pending_text",
	"choice_pick_button_text",
	"choice_keep_text",
	"choice_no_pick_reason",
]

## Vorlagen und ihre Platzhalter.
const _PLACEHOLDERS: Dictionary[String, Array] = {
	"sockets_format": ["count", "max"],
	"origin_cap_format": ["tier"],
	"cost_line_format": ["name", "need", "owned"],
	"essence_option_format": ["name", "window", "owned"],
	"tier_range_format": ["best", "worst"],
	"single_tier_format": ["tier"],
	"window_format": ["window"],
	"capped_format": ["essence"],
	"tier_chances_format": ["chances"],
	"tier_chance_part_format": ["tier", "percent"],
	"quality_current_format": ["quality"],
	"quality_chances_format": ["chances"],
	"quality_chance_part_format": ["quality", "percent"],
	"quality_confirm_format": ["quality"],
	"result_socket_format": ["before", "after"],
	"result_quality_format": ["before", "after"],
	"result_effect_gained_format": ["effect"],
	"result_effect_lost_format": ["effect"],
	"corrupt_chance_line_format": ["outcome", "percent", "description"],
	"corrupt_window_format": ["window"],
	"result_corruption_format": ["outcome", "description"],
	"hold_line_format": ["affix"],
	"result_hold_format": ["affix"],
	"transfer_preview_format": ["affix"],
	"transfer_capped_format": ["from", "to"],
	"transfer_confirm_format": ["source"],
	"result_transfer_format": ["affix"],
	"choice_window_format": ["window"],
	"result_choice_format": ["affix"],
}

@export_group("Stück")
## Überschrift über dem Stück.
@export var piece_heading: String = "Stück"
## Steht im leeren Platz: wie ein Stück hineinkommt.
@export var empty_slot_text: String = (
	"Ziehe ein Rüstungs- oder Schmuckstück hierher " + "oder wähle es mit Rechtsklick."
)
## Grund am gesperrten Knopf, solange kein Stück gewählt ist.
@export var no_piece_reason: String = "Lege zuerst ein Stück in die Werkbank."
## Die Sockel des Stücks; `{count}` jetzt, `{max}` höchstens.
@export var sockets_format: String = "Sockel: {count} von {max}"
## Die Herkunfts-Grenze des Stücks; `{tier}` das beste Tier, das seine Herkunft gibt.
@export var origin_cap_format: String = "Herkunfts-Grenze: höchstens T{tier}"
## Überschrift über den alten Werten nach einem Wurf.
@export var before_heading: String = "Vorher"

@export_group("Schritte")
## Überschrift über der Liste der Schritte.
@export var actions_heading: String = "Schritte"
## Eine Zeile der Kosten; `{name}` Material, `{need}` nötig, `{owned}` im Besitz.
@export var cost_line_format: String = "{name}: {need} nötig, {owned} vorhanden"
## Überschrift über den Kosten.
@export var cost_heading: String = "Kosten"

@export_group("Neu würfeln")
## Spalten der Essenz-Knöpfe. Zwei halten die Spalte des Schritts schmal (Seitenleiste) und stellen
## die Essenzen paarweise nach Stufe.
@export var essence_columns: int = 2
## Überschrift über der Wahl der Essenz.
@export var essence_heading: String = "Essenz"
## Ein Knopf der Essenz-Wahl; `{name}` Kurzname, `{window}` wirksames Fenster, `{owned}` Vorrat.
@export var essence_option_format: String = "{name} · {window}\n{owned} vorhanden"
## Ein Fenster aus mehreren Tiers wie im PRD, das schlechtere zuerst; `{worst}` und `{best}` die
## Zahlen.
@export var tier_range_format: String = "T{worst}–T{best}"
## Ein Fenster aus einem Tier.
@export var single_tier_format: String = "T{tier}"
## Das Fenster der gewählten Essenz; `{window}` wie oben.
@export var window_format: String = "Tier-Fenster: {window}"
## Zusatz, wenn die Herkunfts-Grenze das Fenster schneidet; `{essence}` das Fenster der Essenz.
@export var capped_format: String = "Die Herkunft deckelt das Fenster der Essenz ({essence})."
## Chancen je Affix; `{chances}` die Teile.
@export var tier_chances_format: String = "Je Affix: {chances}"
## Ein Teil der Chancen; `{tier}` das Tier, `{percent}` die Chance in Prozent.
@export var tier_chance_part_format: String = "T{tier} {percent} %"
## Trennt die Teile der Chancen.
@export var chance_separator: String = " · "

@export_group("Qualität neu würfeln")
## Die Qualität des Stücks jetzt; `{quality}` die Stufe.
@export var quality_current_format: String = "Jetzt: {quality}"
## Die Chancen des Wurfs; `{chances}` die Teile.
@export var quality_chances_format: String = "Chancen: {chances}"
## Ein Teil der Qualitäts-Chancen; `{quality}` die Stufe, `{percent}` die Chance in Prozent.
@export var quality_chance_part_format: String = "{quality} {percent} %"
## Frage vor dem Wurf ab `ReforgeConfig.quality_confirm_from`; `{quality}` die Stufe.
@export var quality_confirm_format: String = (
	"Das Stück ist ein {quality}. Die neue Qualität kann schlechter sein. "
	+ "Trotzdem neu würfeln?"
)
## Knopf, der den Wurf nach der Frage auslöst.
@export var confirm_button_text: String = "Neu würfeln"
## Knopf, der die Frage schließt (hat den Fokus).
@export var cancel_text: String = "Abbrechen"

@export_group("Verderben")
## Ein Ausgang vor dem Verderben; `{outcome}` Name, `{percent}` Chance in Prozent, `{description}`
## was er tut.
@export var corrupt_chance_line_format: String = "{outcome} {percent} %: {description}"
## Das Fenster des dritten Affixes; `{window}` wie `tier_range_format`.
@export var corrupt_window_format: String = "Fenster des dritten Affixes: {window}"
## Frage vor jedem Verderben (PRD 6.1).
@export var corrupt_confirm_text: String = (
	"Das lässt sich nicht rückgängig machen. Danach stehen Affixe und Qualität des Stücks fest. "
	+ "Trotzdem verderben?"
)

@export_group("Nachglühen")
## Was beim Nachglühen bleibt (vor dem Wurf).
@export var afterglow_keeps_text: String = (
	"Affixe, Tiers, Qualität und Sockel bleiben; nur die Werte werden in ihrem Bereich neu "
	+ "gewürfelt und können auch schlechter werden. Stückzahl-Affixe ändern sich nicht."
)
## Nach dem Nachglühen.
@export var result_afterglow_text: String = (
	"Neue Werte in denselben Tiers. " + "Die alten stehen blass darunter."
)

@export_group("Festhalten")
## Überschrift über der Wahl des Affixes, der bleibt.
@export var hold_heading: String = "Festhalten"
## Der Affix, der bleibt (vor dem Wurf); `{affix}` seine Zeile.
@export var hold_line_format: String = "Bleibt: {affix}"
## Nach dem Festhalten; `{affix}` die Zeile, die geblieben ist.
@export var result_hold_format: String = "{affix} ist geblieben, der Rest ist neu."

@export_group("Übertragen")
## Überschrift über dem Platz der Quelle.
@export var transfer_source_heading: String = "Quelle (zerfällt)"
## Steht im leeren Platz der Quelle.
@export var transfer_empty_source_text: String = (
	"Ziehe das Stück hierher, das seinen Affix abgibt, " + "oder wähle es mit Rechtsklick."
)
## Überschrift über den Affixen der Quelle.
@export var transfer_source_affix_heading: String = "Affix der Quelle"
## Überschrift über den Plätzen des Ziels.
@export var transfer_target_heading: String = "Ersetzt am Ziel"
## Grund am gesperrten Knopf, solange keine Quelle liegt.
@export var transfer_no_source_reason: String = "Lege zuerst eine Quelle dazu."
## Der Affix, wie er am Ziel sitzen wird; `{affix}` seine Zeile.
@export var transfer_preview_format: String = "Ergebnis: {affix}"
## Zusatz, wenn die Herkunfts-Grenze des Ziels den Affix deckelt; `{from}` und `{to}` die Tiers.
@export
var transfer_capped_format: String = "Die Herkunfts-Grenze des Ziels deckelt T{from} auf T{to}."
## Hinweis vor dem Übertragen.
@export var transfer_crumble_text: String = "Die Quelle zerfällt und gibt nichts zurück."
## Frage vor jedem Übertragen; `{source}` der Name der Quelle.
@export var transfer_confirm_format: String = (
	"{source} zerfällt dabei und gibt nichts zurück, auch kein Material. " + "Trotzdem übertragen?"
)
## Nach dem Übertragen; `{affix}` die neue Zeile.
@export
var result_transfer_format: String = "{affix} sitzt jetzt am Stück. Die Quelle ist zerfallen."

@export_group("Auswählen")
## Überschrift über der Wahl des Platzes.
@export var choice_place_heading: String = "Platz"
## Überschrift über den Optionen.
@export var choice_options_heading: String = "Optionen"
## Das Tier der Optionen; `{window}` wie `tier_range_format`.
@export var choice_window_format: String = "Tier der Optionen: {window}"
## Hinweis vor dem Aufschlagen.
@export var choice_page_text: String = (
	"Die Seite ist verbraucht, sobald die Optionen da sind. " + "Ohne Wahl bleibt der alte Affix."
)
## Steht da, solange die Optionen auf eine Wahl warten.
@export var choice_pending_text: String = "Wähle eine Option oder behalte den alten Affix."
## Die Hauptaktion, solange die Optionen warten.
@export var choice_pick_button_text: String = "Option übernehmen"
## Knopf, der die Optionen verwirft und den alten Affix behält.
@export var choice_keep_text: String = "Alten Affix behalten"
## Grund am gesperrten Knopf, solange keine Option gewählt ist.
@export var choice_no_pick_reason: String = "Wähle zuerst eine der Optionen."
## Nach der Wahl; `{affix}` die neue Zeile.
@export var result_choice_format: String = "{affix} ersetzt den alten Affix."

@export_group("Ergebnis")
## Nach dem Neu würfeln.
@export var result_reroll_text: String = "Neue Affixe. Die alten stehen blass darunter."
## Nach einem Sockel; `{before}` und `{after}` die Zahl der Sockel.
@export var result_socket_format: String = "Sockel: {before} → {after}"
## Nach dem Qualitäts-Wurf; `{before}` und `{after}` die Stufen.
@export var result_quality_format: String = "Qualität: {before} → {after}"
## Zusatz, wenn ein Kunstwerk-Effekt dazukommt; `{effect}` sein Name.
@export var result_effect_gained_format: String = "Neuer Kunstwerk-Effekt: {effect}"
## Zusatz, wenn ein Kunstwerk-Effekt verloren geht; `{effect}` sein Name.
@export var result_effect_lost_format: String = "Kunstwerk-Effekt verloren: {effect}"
## Nach dem Verderben; `{outcome}` der Ausgang, `{description}` was er tut.
@export var result_corruption_format: String = "{outcome}: {description}"

@export_group("Schauspiel")
## So lange lösen sich die alten Zeilen auf (Sekunden).
@export var dissolve_s: float = 0.35
## So lange braucht eine neue Zeile, bis sie ganz da ist (Sekunden).
@export var row_appear_s: float = 0.3
## Abstand, mit dem die neuen Zeilen nacheinander erscheinen (Sekunden).
@export var row_stagger_s: float = 0.2
## So lange glüht ein neuer Sockel oder eine neue Qualität auf (Sekunden).
@export var pulse_s: float = 0.6
## Ein Tier gilt als hoch und bekommt eigenen Glanz, Funken und Ton, wenn er höchstens so groß ist
## (1 bis 6) oder das beste Tier des wirksamen Fensters trifft, wenn das Fenster mehrere Tiers hat.
@export var high_tier_max: int = 2
## Farbe der Glut, mit der sich alte Zeilen auflösen.
@export var ember_color: Color = Color(1.0, 0.55, 0.2, 1.0)
## Farbe der Asche, wenn eine Qualität schlechter wird.
@export var ash_color: Color = Color(0.55, 0.55, 0.6, 1.0)
## Deckkraft des Lichts hinter neuen Zeilen, solange sie markiert sind (0 bis 1).
@export var new_row_glow_alpha: float = 0.22
## Stärke von Licht und Glanz mit „Blitzen verringern“ (Faktor 0 bis 1).
@export var reduced_flash_factor: float = 0.35
## Deckkraft der alten Werte unter „Vorher“ (0 bis 1).
@export var before_alpha: float = 0.55

@export_group("Schauspiel des Verderbens")
## So lange laufen die Risse über die Werte, bevor sich der Ausgang zeigt (Sekunden).
@export var corruption_inflow_s: float = 0.8
## So lange zeigt sich der Ausgang (Sekunden).
@export var corruption_finale_s: float = 0.75
## Karmesin der Risse, des Lichts und der Funken beim Verderben.
@export var corruption_color: Color = Color(0.9, 0.14, 0.26, 1.0)
## Weißglut beim Ausgang „Überladen“ (mit „Blitzen verringern“ gedämpft).
@export var overload_color: Color = Color(1.0, 0.94, 0.84, 1.0)

@export_group("Aufteilung")
## Abstand des Schmiede-Fensters zum Bildrand, oben und unten zusammen (Pixel). Wird das Fenster
## höher als der Bildschirm, rollt die Wahl im gewählten Schritt (Plätze, Optionen, Chancen);
## Kosten und Knopf bleiben stehen.
@export var detail_screen_margin_px: float = 16.0
## So niedrig wird die rollende Wahl höchstens, auch wenn das Fenster dann nicht ganz passt (Pixel).
@export var detail_min_height_px: float = 160.0

@export_group("Partikel")
## Funken, die beim Auflösen aus den alten Zeilen steigen.
@export var dissolve_spark_count: int = 18
## Funken beim Erscheinen eines hohen Tiers, eines Sockels oder einer besseren Qualität.
@export var burst_spark_count: int = 36
## Lebensdauer eines Funkens (Sekunden).
@export var spark_lifetime_s: float = 0.8
## Anfangsgeschwindigkeit eines Funkens (Pixel je Sekunde).
@export var spark_speed_px: float = 140.0
## Schwerkraft auf die Funken (Pixel je Sekunde²; positiv fällt nach unten).
@export var spark_gravity_px: float = 160.0


## Prüft sich selbst (Regel 8). Leere Liste = gültig.
func validate() -> Array[String]:
	var problems: Array[String] = []
	for text_name in _TEXTS:
		if String(get(text_name)).strip_edges().is_empty():
			problems.append("%s darf nicht leer sein." % text_name)
	for format_name: String in _PLACEHOLDERS:
		for placeholder: String in _PLACEHOLDERS[format_name]:
			if not String(get(format_name)).contains("{%s}" % placeholder):
				problems.append("%s braucht den Platzhalter {%s}." % [format_name, placeholder])
	for time_name: String in [
		"dissolve_s",
		"row_appear_s",
		"row_stagger_s",
		"pulse_s",
		"corruption_inflow_s",
		"corruption_finale_s",
	]:
		if float(get(time_name)) <= 0.0:
			problems.append("%s muss über 0 liegen." % time_name)
	if high_tier_max < 1 or high_tier_max > GearAffixDef.TIER_COUNT:
		problems.append("high_tier_max muss zwischen 1 und %d liegen." % GearAffixDef.TIER_COUNT)
	for share_name: String in ["new_row_glow_alpha", "reduced_flash_factor", "before_alpha"]:
		var share := float(get(share_name))
		if share < 0.0 or share > 1.0:
			problems.append("%s muss zwischen 0 und 1 liegen (ist %s)." % [share_name, share])
	for count_name: String in ["dissolve_spark_count", "burst_spark_count"]:
		if int(get(count_name)) < 1:
			problems.append("%s muss mindestens 1 sein." % count_name)
	if essence_columns < 1:
		problems.append("essence_columns muss mindestens 1 sein.")
	if detail_screen_margin_px < 0.0 or detail_min_height_px <= 0.0:
		problems.append(
			"detail_screen_margin_px darf nicht negativ, detail_min_height_px muss über 0 sein."
		)
	if spark_lifetime_s <= 0.0 or spark_speed_px <= 0.0:
		problems.append("spark_lifetime_s und spark_speed_px müssen über 0 liegen.")
	return problems
