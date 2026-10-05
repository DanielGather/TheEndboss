class_name DamageNumberConfig
extends Resource
## Der Stil der Schadenszahlen des Spielers im Boss-Kampf (`EFFECTS_CONFIG.damageNumbers` und
## `.bossFight.damageNumbers` in effects.config.ts in TheIdle), in der einfachen Form der Phase 7b:
## Farbe, Größe, Dauer und Ausblenden je Art, dazu Aufstieg, Startpunkt und schwarzer Rand. Pop,
## Wackeln, Zufallsversatz und Pool gehören zur Politur (Phase 9). Die Art je Treffer entscheidet
## `DamageNumberKind`; alle Längen in Arena-Einheiten.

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

@export_group("Bewegung")
## Wie weit die Zahl während ihrer Dauer nach oben steigt (Arena-Einheiten). Referenzwert
## (damageNumbers.riseDistancePx): 44.
@export var rise_distance_px: float = 44.0
## Startpunkt der Zahl über der Einschlagstelle (nach oben). Referenzwert
## (bossFight.spawnOffsetYPx): 30.
@export var spawn_offset_y_px: float = 30.0

@export_group("Rand")
## Farbe des Rands, der die Zahl vor jedem Hintergrund lesbar macht. Referenzwert
## (damageNumbers.outline.color): 0x000000.
@export var outline_color: Color = Color8(0x00, 0x00, 0x00)
## Breite des Rands in Pixeln (0 = kein Rand). Referenzwert (damageNumbers.outline.widthPx): 6.
@export var outline_size_px: int = 6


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
		_:
			assert(false, "Unbekannte Art der Schadenszahl: %d" % kind)
	return style


## Prüft sich selbst (Regel 8). Leere Liste = gültig.
func validate() -> Array[String]:
	var problems: Array[String] = []
	_validate_kind(
		"normal", normal_font_size_px, normal_duration_ms, normal_fade_start_fraction, problems
	)
	_validate_kind("crit", crit_font_size_px, crit_duration_ms, crit_fade_start_fraction, problems)
	if not is_finite(rise_distance_px) or rise_distance_px < 0.0:
		problems.append(
			"rise_distance_px muss endlich und mindestens 0 sein (ist %s)." % rise_distance_px
		)
	if not is_finite(spawn_offset_y_px):
		problems.append("spawn_offset_y_px muss endlich sein (ist %s)." % spawn_offset_y_px)
	if outline_size_px < 0:
		problems.append("outline_size_px muss mindestens 0 sein (ist %d)." % outline_size_px)
	return problems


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
