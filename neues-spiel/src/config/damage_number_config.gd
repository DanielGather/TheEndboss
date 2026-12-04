class_name DamageNumberConfig
extends Resource
## Der Stil der Schadenszahlen des Spielers im Boss-Kampf (`EFFECTS_CONFIG.damageNumbers` und
## `.bossFight.damageNumbers` in effects.config.ts in TheIdle), in der einfachen Form der Phase 7b:
## Farbe, Größe, Dauer und Ausblenden je Art, dazu Aufstieg, Startpunkt und schwarzer Rand. Pop,
## Wackeln, Zufallsversatz und Pool gehören zur Politur (Phase 9). Die Art je Treffer entscheidet
## `DamageNumberKind`; alle Längen in Arena-Einheiten.

## Die Arten, die die Farbe ihres Elements bekommen (normale Treffer und Treffer auf eine Schwäche).
const ELEMENT_COLORED_KINDS: Array[DamageNumberKind.Kind] = [
	DamageNumberKind.Kind.BOSS_NORMAL,
	DamageNumberKind.Kind.DUNGEON_NORMAL,
	DamageNumberKind.Kind.DUNGEON_WEAK,
]

@export_group("Normaler Treffer")
## Farbe. Referenzwert (bossFight.normal.color): #FFFFFF.
@export var normal_color: Color = Color8(0xff, 0xff, 0xff)
## Schriftgröße in Pixeln. Referenzwert (bossFight.normal.sizePx): 28.
@export var normal_font_size_px: int = 28
## Wie lange die Zahl zu sehen ist (Millisekunden). Referenzwert (damageNumbers.durationMs, von der
## Art geerbt): 750.
@export var normal_duration_ms: float = 750.0
## Anteil der Dauer, in dem die Zahl voll deckend bleibt, bevor sie ausblendet (0 = blendet sofort
## aus). Referenzwert (bossFight.normal.fadeStartFraction): 0.3.
@export var normal_fade_start_fraction: float = 0.3

@export_group("Kritischer Treffer")
## Farbe. Referenzwert (bossFight.crit.color): #FFE600.
@export var crit_color: Color = Color8(0xff, 0xe6, 0x00)
## Schriftgröße in Pixeln. Referenzwert (bossFight.crit.sizePx): 56.
@export var crit_font_size_px: int = 56
## Wie lange die Zahl zu sehen ist (Millisekunden). Referenzwert (bossFight.crit.durationMs): 1000.
@export var crit_duration_ms: float = 1000.0
## Anteil der Dauer, in dem die Zahl voll deckend bleibt. Referenzwert
## (bossFight.crit.fadeStartFraction): 0.55.
@export var crit_fade_start_fraction: float = 0.55

@export_group("Dungeon")
## Farbe eines normalen Treffers am Gegner. Referenzwert (damageNumbers.normal.color): #FFFFFF.
@export var dungeon_normal_color: Color = Color8(0xff, 0xff, 0xff)
## Schriftgröße in Pixeln. Referenzwert (damageNumbers.normal.sizePx): 22.
@export var dungeon_normal_font_size_px: int = 22
## Farbe eines kritischen Treffers am Gegner. Referenzwert (damageNumbers.crit.color): #FFB020.
@export var dungeon_crit_color: Color = Color8(0xff, 0xb0, 0x20)
## Schriftgröße in Pixeln. Referenzwert (damageNumbers.crit.sizePx): 32.
@export var dungeon_crit_font_size_px: int = 32
## Farbe des Schadens an der Figur. Referenzwert (damageNumbers.player.color): #FF4040.
@export var player_hit_color: Color = Color8(0xff, 0x40, 0x40)
## Schriftgröße in Pixeln. Referenzwert (damageNumbers.player.sizePx): 24.
@export var player_hit_font_size_px: int = 24
## Farbe der Heilung durch Lebensraub. Referenzwert (damageNumbers.heal.color): #40E070.
@export var heal_color: Color = Color8(0x40, 0xe0, 0x70)
## Schriftgröße in Pixeln. Referenzwert (damageNumbers.heal.sizePx): 22.
@export var heal_font_size_px: int = 22
## Farbe einer geminderten Heilung (Geisterbrand), gedämpft.
@export var heal_reduced_color: Color = Color8(0x8f, 0xb8, 0x9a)
## Farbe des Hinweises über der Figur.
@export var hint_color: Color = Color8(0x8f, 0xd0, 0xff)
## Schriftgröße des Hinweises in Pixeln. Beispiel: 20.
@export var hint_font_size_px: int = 20
## Farbe eines Brand-Takts (Feuerball-Talent "Brand").
@export var burn_color: Color = Color8(0xff, 0x8a, 0x3d)
## Schriftgröße eines Brand-Takts in Pixeln (kleiner als ein Treffer). Beispiel: 18.
@export var burn_font_size_px: int = 18
## Wie lange jede Zahl im Dungeon zu sehen ist (Millisekunden). Referenzwert
## (damageNumbers.durationMs): 750.
@export var dungeon_duration_ms: float = 750.0
## Anteil der Dauer, in dem die Zahl im Dungeon voll deckend bleibt. Referenzwert: 0 (die Zahl
## blendet von Anfang an aus, `fadeStartFraction` gibt es nur im Boss-Kampf).
@export var dungeon_fade_start_fraction: float = 0.0
## Startpunkt der Zahlen an der Figur über ihrer Körpermitte (nach oben, Einheiten). Referenzwert
## (view25d.playerDamageNumberOffsetPx): 50.
@export var player_number_offset_y_px: float = 50.0

@export_group("Elemente")
## Zeichen vor der Zahl eines Treffers auf eine Schwäche (PRD Elemente und Zustände 5.3; die Farbe
## bleibt die des Treffers). Nie nur über Farbe unterscheiden.
@export var weakness_marker: String = "▲"
## Zeichen vor der Zahl eines Treffers auf eine Resistenz.
@export var resistance_marker: String = "▼"
## Gedämpfte Farbe eines normalen Treffers auf eine Resistenz (Schriftgröße wie ein normaler
## Treffer).
@export var dungeon_resisted_color: Color = Color8(0xa4, 0xa9, 0xb3)
## Gedämpfte Farbe eines kritischen Treffers auf eine Resistenz (Schriftgröße wie ein Krit).
@export var dungeon_resisted_crit_color: Color = Color8(0xc2, 0x9e, 0x6a)
## Farbe eines normalen Feuer-Treffers (Glut), im Dungeon und im Boss-Kampf (PRD 6.5). Krits
## behalten ihre Krit-Farbe, Treffer auf eine Resistenz ihre gedämpfte; heller als die Brand-Takte.
@export var fire_number_color: Color = Color8(0xff, 0xc4, 0x94)
## Farbe eines normalen Frost-Treffers (Gletscher).
@export var frost_number_color: Color = Color8(0xb4, 0xf4, 0xff)
## Farbe eines normalen Blitz-Treffers (Sturmgelb), blasser als das Gelb der Krits.
@export var lightning_number_color: Color = Color8(0xf4, 0xee, 0x9c)
## Zeichen vor der Zahl eines Krits auf einen geschockten Gegner (PRD 6.5; die Schrift Inter muss es
## kennen). Nie nur über Farbe unterscheiden.
@export var shock_crit_marker: String = "★"
## Faktor auf die Schriftgröße eines Krits auf einen geschockten Gegner (mindestens 1). Beispiel:
## 1.3.
@export var shock_crit_size_factor: float = 1.3

@export_group("Takte")
## So lange werden die Takte (Brand, Feuerpfützen, Aschefelder) eines Ziels gesammelt und als eine
## Zahl gezeigt, in Millisekunden (0 = jeder Takt einzeln). Summen, die mit `decimals`
## Nachkommastellen 0 wären, erscheinen nicht. Nur Anzeige: Der Schaden kommt je Takt an. Beispiel:
## 1000.
@export var tick_number_interval_ms: float = 1000.0

@export_group("Bewegung")
## Wie weit die Zahl während ihrer Dauer nach oben steigt (Arena-Einheiten). Referenzwert
## (damageNumbers.riseDistancePx): 44.
@export var rise_distance_px: float = 44.0
## Startpunkt der Zahl über der Einschlagstelle (nach oben). Referenzwert
## (bossFight.spawnOffsetYPx): 30.
@export var spawn_offset_y_px: float = 30.0

@export_group("Zahl")
## Nachkommastellen jeder Zahl (Schaden, Heilung), immer gezeigt (mindestens 0). Beispiel: 2 =
## "2,53" und "2,00".
@export var decimals: int = 2
## Das Dezimaltrennzeichen. Beispiel: ",".
@export var decimal_separator: String = ","

@export_group("Rand")
## Farbe des Rands, der die Zahl vor jedem Hintergrund lesbar macht. Referenzwert
## (damageNumbers.outline.color): 0x000000.
@export var outline_color: Color = Color8(0x00, 0x00, 0x00)
## Breite des Rands in Pixeln (0 = kein Rand). Referenzwert (damageNumbers.outline.widthPx): 6.
@export var outline_size_px: int = 6


## Der Betrag als Text mit `decimals` Nachkommastellen und dem Dezimaltrennzeichen.
func format_amount(amount: float) -> String:
	var fixed := ("%." + str(decimals) + "f") % amount
	return fixed.replace(".", decimal_separator)


## Der Stil der Zahl eines Treffers: die Art `kind` mit der Farbe seines Elements (nur normale
## Treffer und Treffer auf eine Schwäche) und als Krit auf einen geschockten Gegner größer mit
## eigenem Zeichen.
func get_hit_style(
	kind: DamageNumberKind.Kind, element: Element.Kind, is_shock_crit: bool
) -> DamageNumberStyle:
	var style := get_style(kind)
	var color := style.color
	if kind in ELEMENT_COLORED_KINDS and element != Element.Kind.NONE:
		color = _get_element_color(element)
	var font_size_px := style.font_size_px
	var prefix := style.prefix
	if is_shock_crit:
		font_size_px = roundi(font_size_px * shock_crit_size_factor)
		prefix = shock_crit_marker + prefix
	return DamageNumberStyle.create(
		color, font_size_px, style.duration_ms, style.fade_start_fraction, prefix
	)


## Der kleinste Betrag, der mit `decimals` Nachkommastellen nicht 0 zeigt.
func get_smallest_shown_amount() -> float:
	return 0.5 / pow(10.0, decimals)


## Der Stil einer Art.
func get_style(kind: DamageNumberKind.Kind) -> DamageNumberStyle:
	var style: DamageNumberStyle = null
	match kind:
		DamageNumberKind.Kind.BOSS_NORMAL:
			style = DamageNumberStyle.create(
				normal_color, normal_font_size_px, normal_duration_ms, normal_fade_start_fraction
			)
		DamageNumberKind.Kind.BOSS_CRIT:
			style = DamageNumberStyle.create(
				crit_color, crit_font_size_px, crit_duration_ms, crit_fade_start_fraction
			)
		DamageNumberKind.Kind.DUNGEON_NORMAL:
			style = _dungeon_style(dungeon_normal_color, dungeon_normal_font_size_px)
		DamageNumberKind.Kind.DUNGEON_CRIT:
			style = _dungeon_style(dungeon_crit_color, dungeon_crit_font_size_px)
		DamageNumberKind.Kind.PLAYER_HIT:
			style = _dungeon_style(player_hit_color, player_hit_font_size_px)
		DamageNumberKind.Kind.HEAL:
			style = _dungeon_style(heal_color, heal_font_size_px)
		DamageNumberKind.Kind.HEAL_REDUCED:
			style = _dungeon_style(heal_reduced_color, heal_font_size_px)
		DamageNumberKind.Kind.HINT:
			style = _dungeon_style(hint_color, hint_font_size_px)
		DamageNumberKind.Kind.DUNGEON_BURN:
			style = _dungeon_style(burn_color, burn_font_size_px)
		DamageNumberKind.Kind.DUNGEON_WEAK:
			style = _dungeon_style(
				dungeon_normal_color, dungeon_normal_font_size_px, weakness_marker
			)
		DamageNumberKind.Kind.DUNGEON_WEAK_CRIT:
			style = _dungeon_style(dungeon_crit_color, dungeon_crit_font_size_px, weakness_marker)
		DamageNumberKind.Kind.DUNGEON_RESISTED:
			style = _dungeon_style(
				dungeon_resisted_color, dungeon_normal_font_size_px, resistance_marker
			)
		DamageNumberKind.Kind.DUNGEON_RESISTED_CRIT:
			style = _dungeon_style(
				dungeon_resisted_crit_color, dungeon_crit_font_size_px, resistance_marker
			)
		_:
			assert(false, "Unbekannte Art der Schadenszahl: %d" % kind)
	return style


## Prüft sich selbst (Regel 8). Leere Liste = gültig.
func validate() -> Array[String]:
	var problems: Array[String] = []
	if decimals < 0:
		problems.append("decimals muss mindestens 0 sein (ist %d)." % decimals)
	if decimal_separator.is_empty():
		problems.append("decimal_separator darf nicht leer sein.")
	if weakness_marker.is_empty():
		problems.append("weakness_marker darf nicht leer sein.")
	if resistance_marker.is_empty():
		problems.append("resistance_marker darf nicht leer sein.")
	if shock_crit_marker.is_empty():
		problems.append("shock_crit_marker darf nicht leer sein.")
	if not is_finite(shock_crit_size_factor) or shock_crit_size_factor < 1.0:
		problems.append(
			"shock_crit_size_factor muss mindestens 1 sein (ist %s)." % shock_crit_size_factor
		)
	if not is_finite(tick_number_interval_ms) or tick_number_interval_ms < 0.0:
		problems.append(
			(
				"tick_number_interval_ms muss endlich und mindestens 0 sein (ist %s)."
				% tick_number_interval_ms
			)
		)
	_validate_kind(
		"normal", normal_font_size_px, normal_duration_ms, normal_fade_start_fraction, problems
	)
	_validate_kind("crit", crit_font_size_px, crit_duration_ms, crit_fade_start_fraction, problems)
	for prefix: String in ["dungeon_normal", "dungeon_crit", "player_hit", "heal", "hint", "burn"]:
		var font_size_px: int = get("%s_font_size_px" % prefix)
		if font_size_px < 1:
			problems.append(
				"%s_font_size_px muss mindestens 1 sein (ist %d)." % [prefix, font_size_px]
			)
	_validate_kind("dungeon", 1, dungeon_duration_ms, dungeon_fade_start_fraction, problems)
	if not is_finite(player_number_offset_y_px):
		problems.append(
			"player_number_offset_y_px muss endlich sein (ist %s)." % player_number_offset_y_px
		)
	if not is_finite(rise_distance_px) or rise_distance_px < 0.0:
		problems.append(
			"rise_distance_px muss endlich und mindestens 0 sein (ist %s)." % rise_distance_px
		)
	if not is_finite(spawn_offset_y_px):
		problems.append("spawn_offset_y_px muss endlich sein (ist %s)." % spawn_offset_y_px)
	if outline_size_px < 0:
		problems.append("outline_size_px muss mindestens 0 sein (ist %d)." % outline_size_px)
	return problems


func _get_element_color(element: Element.Kind) -> Color:
	match element:
		Element.Kind.FROST:
			return frost_number_color
		Element.Kind.LIGHTNING:
			return lightning_number_color
	return fire_number_color


func _dungeon_style(color: Color, font_size_px: int, prefix: String = "") -> DamageNumberStyle:
	return DamageNumberStyle.create(
		color, font_size_px, dungeon_duration_ms, dungeon_fade_start_fraction, prefix
	)


func _validate_kind(
	prefix: String,
	font_size_px: int,
	duration_ms: float,
	fade_start: float,
	problems: Array[String]
) -> void:
	if font_size_px < 1:
		problems.append("%s_font_size_px muss mindestens 1 sein (ist %d)." % [prefix, font_size_px])
	if not is_finite(duration_ms) or duration_ms <= 0.0:
		problems.append(
			"%s_duration_ms muss endlich und größer als 0 sein (ist %s)." % [prefix, duration_ms]
		)
	if is_nan(fade_start) or fade_start < 0.0 or fade_start >= 1.0:
		problems.append(
			(
				"%s_fade_start_fraction muss mindestens 0 und kleiner als 1 sein (ist %s)."
				% [prefix, fade_start]
			)
		)
