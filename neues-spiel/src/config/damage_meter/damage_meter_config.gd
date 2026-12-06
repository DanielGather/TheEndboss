class_name DamageMeterConfig
extends Resource
## Alle Werte des Damage-Meters und seiner Auswertung (PRD Damage-Meter A8, Regel 8): Live-Meter
## (Aktualisierung, Anlaufzeit, Zeilen, Startposition), Auswertung (Zeitfenster des Verlaufs,
## Linien), Namen und Farben der Quellen (`DamageMeterSource`), Heil- und Absorb-Quellen, alle
## Texte und die Akzentfarbe des Meters (Regel 14). Die Szenen bekommen sie per `@export`.

## Zeilen, deren Farbe aus ihrer eigenen Config kommt (Regel 14): die Start-Zauber aus ihrer
## Fertigkeits-Rune (`SkillRuneDef.accent_color`), Glutbeben und Weltenbrand aus ihrer Config,
## Todesfunke aus der Unterstützungs-Rune (`SupportRuneDef`), Gewitterzelle aus dem Runenwort
## (`RuneWordDef`). Alle anderen brauchen eine Farbe in `owner_colors`.
const OWNERS_WITH_OWN_ACCENT: Array[StringName] = [
	DamageMeterSource.OWNER_FIREBALL,
	DamageMeterSource.OWNER_CHAIN_LIGHTNING,
	DamageMeterSource.OWNER_PULSE,
	DamageMeterSource.OWNER_FROST_LANCE,
	DamageMeterSource.OWNER_EMBER_BEAM,
	DamageMeterSource.OWNER_EMBER_SPIRITS,
	DamageMeterSource.OWNER_RUNE_MINE,
	DamageMeterSource.OWNER_EMBER_QUAKE,
	DamageMeterSource.OWNER_WORLD_BLAZE,
	DamageMeterSource.OWNER_DEATH_SPARK,
	DamageMeterSource.OWNER_STORM_CELL,
]

## Akzentfarbe des Meters (Regel 14): Fensterkopf und Auswahl-Marker von Meter und Auswertung.
@export var accent_color: Color = Color("ff7a59")

@export_group("Meter")
## Wie oft das Live-Meter seine Zahlen erneuert (ms), nicht jedes Bild.
@export var refresh_interval_ms: float = 500.0
## Anlaufzeit (ms): Solange eine Zeile kürzer aktiv ist, rechnet ihre DPS mit dieser Zeit, damit
## eine eben gewählte Karte nach einem Treffer nicht an der Spitze steht. Gilt auch für die DPS
## über den Lauf.
@export var dps_min_active_ms: float = 10000.0
## Höchstens so viele Zeilen zeigt das Meter; der Rest steht als „+ N weitere“.
@export var max_rows: int = 8
## Eine Zeile zieht an der vor ihr erst vorbei, wenn ihre DPS um so viel Prozent höher ist.
@export var reorder_hysteresis_percent: float = 10.0
## Ist das Meter beim ersten Start sichtbar (E11)?
@export var default_visible: bool = true
## Startposition als Anteil des freien Platzes (0 = links bzw. oben, 1 = rechts bzw. unten);
## (1, 0) = oben rechts (E11).
@export var default_anchor: Vector2 = Vector2(1.0, 0.0)
## Breite des Meters (px, vor dem UI-Maßstab).
@export var panel_width_px: float = 520.0
## Höhe eines Balkens (px, vor dem UI-Maßstab).
@export var bar_height_px: float = 6.0
## Abstand des Meters zum Bildrand (px, vor dem UI-Maßstab); es bleibt immer ganz im Bild.
@export var screen_margin_px: float = 16.0
## Platz oben, den das Meter frei lässt (px, vor dem UI-Maßstab): die Leisten des HUD (Leben und
## EXP im Dungeon) laufen bis an den rechten Rand.
@export var top_reserved_px: float = 72.0
## Breite der Spalten „DPS“ und „Gesamt“ (px, vor dem UI-Maßstab), rechtsbündig.
@export var value_column_px: float = 96.0
## Breite der Spalte „Anteil“ (px, vor dem UI-Maßstab), rechtsbündig.
@export var share_column_px: float = 68.0
## Farbe der Bahn hinter jedem Balken (der Balken selbst hat die Farbe seiner Zeile).
@export var bar_track_color: Color = Color(1.0, 1.0, 1.0, 0.08)

@export_group("Auswertung")
## Breite eines Zeitfensters im DPS-Verlauf (ms).
@export var timeline_bucket_ms: float = 5000.0
## Höchstens so viele Zeitfenster; darüber werden je zwei zusammengelegt (endloser Dungeon).
@export var timeline_max_buckets: int = 240
## Höchstens so viele Linien zeigt das Diagramm von selbst (die stärksten); weitere per Klick.
@export var chart_max_lines: int = 5
## Strichlänge je Linie in dieser Reihenfolge (px); 0 = durchgezogen. Linien unterscheiden sich
## durch Farbe und Strichart; mehr Linien als Einträge beginnen wieder vorn.
@export var chart_line_dash_px: PackedFloat32Array = PackedFloat32Array([0.0, 10.0, 4.0, 16.0, 7.0])
## Stärke der Linien im Diagramm (px).
@export var chart_line_width_px: float = 2.0
## Farbe je Linie im Diagramm nach Rang (die stärkste zuerst), unabhängig von der Akzentfarbe der
## Quelle: Die Feuer-Quellen sind fast alle Orange und wären nur an der Strichart zu unterscheiden.
## Jede Farbe hebt sich mit mindestens 3 : 1 vom Fenstergrund ab; mehr Linien beginnen wieder vorn.
@export var chart_line_colors: PackedColorArray = PackedColorArray(
	[
		Color(0.3, 0.79, 0.94),
		Color(1.0, 0.65, 0.26),
		Color(0.48, 0.85, 0.47),
		Color(0.96, 0.45, 0.66),
		Color(0.72, 0.62, 1.0),
		Color(1.0, 0.89, 0.4),
		Color(0.97, 0.42, 0.37),
		Color(0.88, 0.91, 0.94),
	]
)
## Glättung des Verlaufs (ms): Jeder Punkt ist der Schaden von der halben Zeit davor bis zur halben
## Zeit danach, geteilt durch diese Zeit (gleitender Mittelwert). 0 = jedes Zeitfenster für sich.
@export var chart_smoothing_window_ms: float = 20000.0

@export_group("Quellen")
## Name je Zeile (`DamageMeterSource.ALL_OWNERS`).
@export var owner_names: Dictionary[StringName, String] = {
	&"fireball": "Feuerball",
	&"chain_lightning": "Kettenblitz",
	&"pulse": "Pulsschlag",
	&"frost_lance": "Frostlanze",
	&"ember_beam": "Glutstrahl",
	&"ember_spirits": "Glutgeister",
	&"rune_mine": "Runenmine",
	&"firewave": "Feuerwelle",
	&"flame_cloak": "Flammenmantel",
	&"meteor_shower": "Meteorschauer",
	&"firestorm": "Feuersturm",
	&"ember_quake": "Glutbeben",
	&"world_blaze": "Weltenbrand",
	&"spark_souls": "Funkenseelen",
	&"phoenix_ash": "Phönixasche",
	&"vulcan_heart": "Herz des Vulkans",
	&"ash_crown": "Aschekrone",
	&"artwork_ember_orbit": "Glutorbit",
	&"artwork_retaliation_ring": "Rachefeuer",
	&"artwork_ember_leap": "Glutsprung",
	&"artwork_phase_ember": "Phasenglut",
	&"artwork_fire_nova": "Feuernova",
	&"artwork_phoenix_feather": "Phönixfeder",
	&"death_spark": "Todesfunke",
	&"storm_cell": "Gewitterzelle",
	&"rule_fire_death": "Feuertod",
	&"rule_shatter_rain": "Scherbenregen",
	&"other": "Sonstiges",
}
## Name je Teil (`DamageMeterSource.ALL_PARTS`).
@export var part_names: Dictionary[StringName, String] = {
	&"direct": "Direkttreffer",
	&"splash": "Explosion",
	&"burn": "Brand",
	&"impact": "Aufprall",
	&"reverb": "Widerhall",
	&"thunder_strike": "Donnerschlag",
	&"imprint": "Elementgeprägt",
	&"execute": "Gnadenstoß",
	&"ground": "Boden (Verweilen)",
	&"delayed_blast": "Zeitzünder",
	&"chain": "Seelenkette",
	&"shard": "Splitter",
	&"puddle": "Feuerpfützen",
	&"afterglow": "Nachglut",
	&"shatter": "Zersplittern",
	&"steam": "Dampfstoß",
	&"ice_wall": "Eiswand",
	&"twitch": "Nachzucken",
	&"ball_lightning": "Kugelblitz",
	&"thunder": "Weltendonner",
	&"chain_reaction": "Kettenreaktion",
	&"implosion": "Mittelschlag",
	&"thorn_pulse": "Dornenschlag",
	&"side_beam": "Nebenstrahlen",
	&"graze": "Streifglut",
	&"outburst": "Glutausbruch",
	&"trail": "Spur",
	&"orb": "Kugeln",
	&"inherit": "Erbe",
	&"burst": "Explosionen",
	&"echo": "Nachhall",
	&"corpse_explosion": "Leichenzünder",
	&"ember_armor": "Glutpanzer",
	&"crater": "Glutkrater",
	&"vortex": "Wirbel",
	&"pulse": "Puls",
	&"meteor": "Meteore",
	&"ring": "Feuerring",
	&"explosion": "Explosion",
}
## Farbe je Zeile ohne eigene Akzentfarbe (alle außer `OWNERS_WITH_OWN_ACCENT`): Balken, Linie und
## Marker. Der Name steht immer daneben; die Farbe ist nie die einzige Unterscheidung.
@export var owner_colors: Dictionary[StringName, Color] = {
	&"firewave": Color("ff8c3a"),
	&"flame_cloak": Color("ff5a1f"),
	&"meteor_shower": Color("c2410c"),
	&"firestorm": Color("ffb020"),
	&"spark_souls": Color("ffd966"),
	&"phoenix_ash": Color("ff6f91"),
	&"vulcan_heart": Color("b91c1c"),
	&"ash_crown": Color("a8a29e"),
	&"artwork_ember_orbit": Color("f59e0b"),
	&"artwork_retaliation_ring": Color("ef4444"),
	&"artwork_ember_leap": Color("fb923c"),
	&"artwork_phase_ember": Color("a78bfa"),
	&"artwork_fire_nova": Color("fde047"),
	&"artwork_phoenix_feather": Color("f472b6"),
	&"rule_fire_death": Color("dc2626"),
	&"rule_shatter_rain": Color("93c5fd"),
	&"other": Color("8a8a8a"),
}
## Name je Heilquelle (`PlayerVitals.SOURCE_*`).
@export var heal_source_names: Dictionary[StringName, String] = {
	&"lifesteal": "Lebensraub",
	&"regen": "Regeneration",
	&"upgrade": "Karten und Talente",
	&"reward": "Belohnungen",
	&"blood_spring": "Blutquell",
}
## Name je Absorb-Quelle (`DamageMeterTally.ABSORB_*`).
@export var absorb_source_names: Dictionary[StringName, String] = {
	&"barrier": "Barriere",
}

@export_group("Texte")
## Titel des Live-Meters.
@export var meter_title: String = "Schaden"
## Hinweis im Meter, solange noch kein Schaden gezählt ist.
@export var empty_text: String = "Noch kein Schaden. Sobald du triffst, steht hier jeder Zauber."
## Überschrift der Spalte mit den Namen.
@export var column_name_text: String = "Quelle"
## Überschrift der Spalte DPS seit Erhalt.
@export var column_dps_text: String = "DPS"
## Überschrift der Spalte Gesamtschaden.
@export var column_total_text: String = "Gesamt"
## Überschrift der Spalte Anteil am Gesamtschaden.
@export var column_share_text: String = "Anteil"
## Tooltip der Kopfzeile (Ziehen und Rechtsklick).
@export var header_tooltip: String = "Ziehen zum Verschieben, Rechtsklick für mehr"
## Eintrag im Kontextmenü, der das Meter ausblendet.
@export var hide_text: String = "Ausblenden"
## Eine Zahl in Tausend (ab 10.000); Platzhalter `{number}` (z. B. „12,3“).
@export var thousands_format: String = "{number} Tsd."
## Eine Zahl in Millionen; Platzhalter `{number}` (z. B. „1,2“).
@export var millions_format: String = "{number} Mio."
## Gesamt-DPS in der Kopfzeile; Platzhalter `{dps}`.
@export var total_dps_format: String = "{dps} DPS"
## Was nicht mehr ins Meter passt, bei genau einer Zeile; Platzhalter `{count}`.
@export var more_rows_one_format: String = "+ {count} weitere Quelle"
## Dasselbe bei mehreren Zeilen; Platzhalter `{count}`.
@export var more_rows_format: String = "+ {count} weitere Quellen"
## Anteil am Gesamtschaden; Platzhalter `{percent}`.
@export var share_format: String = "{percent} %"
## Zahl der Treffer bei genau einem; Platzhalter `{count}`.
@export var hits_one_format: String = "{count} Treffer"
## Zahl der Treffer sonst; Platzhalter `{count}`.
@export var hits_format: String = "{count} Treffer"
## Zahl der Kills bei genau einem; Platzhalter `{count}`.
@export var kills_one_format: String = "{count} Kill"
## Zahl der Kills sonst; Platzhalter `{count}`.
@export var kills_format: String = "{count} Kills"
## Button im Ergebnisbildschirm und im Pausenmenü (E9).
@export var open_report_text: String = "Schaden anzeigen"
## Button in den Einstellungen und im Kontextmenü des Meters.
@export var reset_position_text: String = "Position zurücksetzen"
## Tooltip des Schließen-Knopfs; Platzhalter `{key}` (die Taste von `toggle_damage_meter`).
@export var close_tooltip_format: String = "Meter ausblenden ({key})"


## Prüft sich selbst (Regel 8). Leere Liste = gültig.
func validate() -> Array[String]:
	var problems: Array[String] = []
	problems.append_array(
		ConfigChecks.find_positive_problems("refresh_interval_ms", refresh_interval_ms)
	)
	problems.append_array(
		ConfigChecks.find_non_negative_problems("dps_min_active_ms", dps_min_active_ms)
	)
	if max_rows < 1:
		problems.append("max_rows muss mindestens 1 sein (ist %d)." % max_rows)
	problems.append_array(
		ConfigChecks.find_non_negative_problems(
			"reorder_hysteresis_percent", reorder_hysteresis_percent
		)
	)
	problems.append_array(
		ConfigChecks.find_range_problems("default_anchor.x", default_anchor.x, 0.0, 1.0)
	)
	problems.append_array(
		ConfigChecks.find_range_problems("default_anchor.y", default_anchor.y, 0.0, 1.0)
	)
	problems.append_array(ConfigChecks.find_positive_problems("panel_width_px", panel_width_px))
	problems.append_array(ConfigChecks.find_positive_problems("bar_height_px", bar_height_px))
	for property_name: String in [
		"screen_margin_px", "top_reserved_px", "value_column_px", "share_column_px"
	]:
		problems.append_array(
			ConfigChecks.find_non_negative_problems(property_name, float(get(property_name)))
		)
	problems.append_array(
		ConfigChecks.find_positive_problems("timeline_bucket_ms", timeline_bucket_ms)
	)
	if timeline_max_buckets < 2:
		problems.append(
			"timeline_max_buckets muss mindestens 2 sein (ist %d)." % timeline_max_buckets
		)
	if chart_max_lines < 1:
		problems.append("chart_max_lines muss mindestens 1 sein (ist %d)." % chart_max_lines)
	if chart_line_dash_px.is_empty():
		problems.append("chart_line_dash_px braucht mindestens einen Eintrag.")
	for dash in chart_line_dash_px:
		problems.append_array(ConfigChecks.find_non_negative_problems("chart_line_dash_px", dash))
	problems.append_array(
		ConfigChecks.find_positive_problems("chart_line_width_px", chart_line_width_px)
	)
	if chart_line_colors.is_empty():
		problems.append("chart_line_colors braucht mindestens eine Farbe.")
	problems.append_array(
		ConfigChecks.find_non_negative_problems(
			"chart_smoothing_window_ms", chart_smoothing_window_ms
		)
	)
	problems.append_array(
		_find_name_problems("owner_names", owner_names, DamageMeterSource.ALL_OWNERS)
	)
	problems.append_array(
		_find_name_problems("part_names", part_names, DamageMeterSource.ALL_PARTS)
	)
	for owner_id in DamageMeterSource.ALL_OWNERS:
		if not OWNERS_WITH_OWN_ACCENT.has(owner_id) and not owner_colors.has(owner_id):
			problems.append("owner_colors braucht eine Farbe für %s." % owner_id)
	problems.append_array(_find_template_list_problems())
	return problems


static func _find_name_problems(
	property_name: String, names: Dictionary[StringName, String], required: Array[StringName]
) -> Array[String]:
	var problems: Array[String] = []
	for id in required:
		if names.get(id, "").strip_edges().is_empty():
			problems.append("%s braucht einen Namen für %s." % [property_name, id])
	return problems


func _find_template_list_problems() -> Array[String]:
	var problems: Array[String] = []
	var templates: Dictionary[String, PackedStringArray] = {
		"meter_title": PackedStringArray(),
		"empty_text": PackedStringArray(),
		"column_name_text": PackedStringArray(),
		"column_dps_text": PackedStringArray(),
		"column_total_text": PackedStringArray(),
		"column_share_text": PackedStringArray(),
		"header_tooltip": PackedStringArray(),
		"hide_text": PackedStringArray(),
		"thousands_format": PackedStringArray(["number"]),
		"millions_format": PackedStringArray(["number"]),
		"total_dps_format": PackedStringArray(["dps"]),
		"more_rows_one_format": PackedStringArray(["count"]),
		"more_rows_format": PackedStringArray(["count"]),
		"share_format": PackedStringArray(["percent"]),
		"hits_one_format": PackedStringArray(["count"]),
		"hits_format": PackedStringArray(["count"]),
		"kills_one_format": PackedStringArray(["count"]),
		"kills_format": PackedStringArray(["count"]),
		"open_report_text": PackedStringArray(),
		"reset_position_text": PackedStringArray(),
		"close_tooltip_format": PackedStringArray(["key"]),
	}
	for property_name in templates:
		problems.append_array(
			ConfigChecks.find_template_problems(
				property_name, str(get(property_name)), templates[property_name]
			)
		)
	for source_names: Dictionary[StringName, String] in [heal_source_names, absorb_source_names]:
		for source_id: StringName in source_names:
			if source_names[source_id].strip_edges().is_empty():
				problems.append("Name der Quelle %s fehlt." % source_id)
	return problems
