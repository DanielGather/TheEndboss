class_name DeathknightConfig
extends Resource
## Alle Zahlen des Deathknight, des zweiten Boss (PRD Boss2_Deathknight): Leben, Phasen, Bewegung,
## Schild, Flächenzauber (solange das Schild steht), Heilung bei Fehlschuss und Körper; jede
## Fähigkeit hat eine eigene Sub-Resource. Bis zum Sprite ist er ein Kreis. Neu, ohne Vorbild in
## TheIdle. Schaden, Krit und Abklingzeit der Spielfigur stehen nicht hier (Regel 9).

@export_group("Leben")
## Volles Leben des Boss.
@export var max_hp: float = 100.0

@export_group("Phasen")
## Lebensanteil, bei dem Phase 2 („Die Kette“) beginnt.
@export var phase_two_hp_ratio: float = 0.75
## Lebensanteil, bei dem Phase 3 („Der Winter“) beginnt.
@export var phase_three_hp_ratio: float = 0.5

@export_group("Bewegung")
## Wie der Boss der Figur nachläuft (Tempo und Anfahren); `min_target_distance` und die Zahl der
## Versuche gelten für ihn nicht, er wandert nie.
@export var movement: BossMovementConfig

@export_group("Fähigkeiten")
## Der Sturmangriff (ab Phase 1).
@export var charge: DeathknightChargeConfig
## Der Todesgriff: Kette, Fessel, Todesstoß (ab Phase 2).
@export var death_grip: DeathGripConfig
## Die Frostnova um den Boss (ab Phase 3).
@export var frost_nova: FrostNovaConfig

@export_group("Schild")
## Das Schild: Stärke, Überlauf und Erneuerung (gar nicht, nach Zeit oder beim Leben). Schaden
## trifft erst das Schild, dann das Leben.
@export var shield: BossShieldConfig

@export_group("Flächenzauber")
## Der Zauber, den er wirkt, solange er ein Schild hat: Dauer und ob er überhaupt zaubert. Wann das
## Schild (neu) da ist, steht in `shield` (Start und Anteile am Leben).
@export var area_cast: AreaCastConfig

@export_group("Heilung")
## Heilung bei jedem Fehlschuss (ein Feuerball verlässt die Arena, ohne zu treffen), in Prozent des
## vollen Lebens. 0 = keine Heilung. Gleicher Wert wie beim Warlock (`miss_heal_percent_of_max_hp`).
@export var miss_heal_percent_of_max_hp: float = 2.0

@export_group("Hitbox")
## Radius des Kollisionskreises in Arena-Einheiten: Er gilt für Kontaktschaden und Treffer des
## Feuerballs. Unabhängig vom sichtbaren Radius.
@export var hitbox_radius: float = 60.0

@export_group("Körper")
## Radius des sichtbaren Kreises in Arena-Einheiten (Optik, unabhängig von der Hitbox).
@export var body_radius: float = 60.0
## Füllfarbe des Kreises.
@export var body_color: Color = Color8(0x4a, 0x2f, 0x6b)
## Farbe des Randes.
@export var outline_color: Color = Color8(0xb8, 0x9b, 0xe0)
## Breite des Randes in Arena-Einheiten (0 = kein Rand).
@export var outline_width: float = 4.0

@export_group("Lebensleiste")
## Größe, Lage und Farben der Leiste über dem Boss. Der Abstand nach oben ist die Höhe von der
## Körpermitte bis zur Unterkante der Leiste.
@export var health_bar: HealthBarConfig

@export_group("Schildleiste")
## Größe, Lage und Farben der Leiste des Schilds. Sie steht über der Lebensleiste: Ihr Abstand nach
## oben (`offset_y`) ist größer als der der Lebensleiste, damit beide nicht überlappen.
@export var shield_bar: HealthBarConfig
## Die Leiste verschwindet, solange das Schild zerstört ist. Aus: Der leere Hintergrund bleibt
## stehen (zeigt, dass ein Schild da war und vielleicht wiederkommt).
@export var hides_shield_bar_when_broken: bool = false

@export_group("Zauberleiste")
## Größe, Lage und Farben der Zauberleiste: Sie füllt sich, bis der Zauber fertig ist. Sie steht
## über der Schildleiste (`offset_y` größer als dort).
@export var cast_bar: HealthBarConfig

@export_group("Flächenzauber-Anzeige")
## Farbe, mit der sich die ganze Arena einfärbt, je weiter der Zauber ist. Das Alpha ist die
## Deckkraft beim fertigen Zauber; sie wächst mit dem Fortschritt von 0 an.
@export var telegraph_color: Color = Color(0.85, 0.1, 0.1, 0.45)

@export_group("Debug")
## Farbe des Hitbox-Kreises im Debug-Overlay (Action `debug_toggle`, nur im Debug-Build).
@export var debug_hitbox_color: Color = Color8(0xff, 0x40, 0x40)
## Breite der Linie des Hitbox-Kreises in Arena-Einheiten.
@export var debug_line_width: float = 2.0


## Die Schwellen der drei Phasen für `BossPhase`.
func get_phase_thresholds() -> Array[HpThresholdPhase]:
	var thresholds: Array[HpThresholdPhase] = [
		HpThresholdPhase.create(BossPhase.Phase.ONE, 1.0),
		HpThresholdPhase.create(BossPhase.Phase.TWO, phase_two_hp_ratio),
		HpThresholdPhase.create(BossPhase.Phase.THREE, phase_three_hp_ratio),
	]
	return thresholds


## Prüft sich selbst (Regel 8). Leere Liste = gültig.
func validate() -> Array[String]:
	var problems: Array[String] = []
	if not is_finite(max_hp) or max_hp <= 0.0:
		problems.append("max_hp muss endlich und größer als 0 sein (ist %s)." % max_hp)
	if not (0.0 < phase_three_hp_ratio and phase_three_hp_ratio < phase_two_hp_ratio):
		problems.append(
			(
				"phase_three_hp_ratio muss größer als 0 und kleiner als phase_two_hp_ratio sein"
				+ " (ist %s, %s)." % [phase_three_hp_ratio, phase_two_hp_ratio]
			)
		)
	if not phase_two_hp_ratio < 1.0:
		problems.append("phase_two_hp_ratio muss kleiner als 1 sein (ist %s)." % phase_two_hp_ratio)
	problems.append_array(_find_part_problems())
	if (
		not is_finite(miss_heal_percent_of_max_hp)
		or miss_heal_percent_of_max_hp < 0.0
		or miss_heal_percent_of_max_hp > 100.0
	):
		problems.append(
			(
				"miss_heal_percent_of_max_hp muss zwischen 0 und 100 liegen (ist %s)."
				% miss_heal_percent_of_max_hp
			)
		)
	if not is_finite(hitbox_radius) or hitbox_radius <= 0.0:
		problems.append(
			"hitbox_radius muss endlich und größer als 0 sein (ist %s)." % hitbox_radius
		)
	if not is_finite(body_radius) or body_radius <= 0.0:
		problems.append("body_radius muss endlich und größer als 0 sein (ist %s)." % body_radius)
	if not is_finite(outline_width) or outline_width < 0.0:
		problems.append(
			"outline_width muss endlich und mindestens 0 sein (ist %s)." % outline_width
		)
	if not is_finite(debug_line_width) or debug_line_width <= 0.0:
		problems.append(
			"debug_line_width muss endlich und größer als 0 sein (ist %s)." % debug_line_width
		)
	problems.append_array(_find_bar_and_shield_problems())
	return problems


## Bewegung und Fähigkeiten: Jedes Teil muss da und gültig sein.
func _find_part_problems() -> Array[String]:
	var problems: Array[String] = []
	var parts: Dictionary[String, Resource] = {
		"movement": movement,
		"charge": charge,
		"death_grip": death_grip,
		"frost_nova": frost_nova,
	}
	for part_name in parts:
		var part := parts[part_name]
		if part == null:
			problems.append("%s fehlt." % part_name)
			continue
		var part_problems: Array[String] = part.call(&"validate")
		for problem in part_problems:
			problems.append("%s: %s" % [part_name, problem])
	return problems


func _find_bar_and_shield_problems() -> Array[String]:
	var problems: Array[String] = []
	if health_bar == null:
		problems.append("health_bar fehlt.")
	else:
		for problem in health_bar.validate():
			problems.append("health_bar: %s" % problem)
	if shield_bar == null:
		problems.append("shield_bar fehlt.")
	else:
		for problem in shield_bar.validate():
			problems.append("shield_bar: %s" % problem)
	if shield == null:
		problems.append("shield fehlt.")
	else:
		for problem in shield.validate():
			problems.append("shield: %s" % problem)
	if cast_bar == null:
		problems.append("cast_bar fehlt.")
	else:
		for problem in cast_bar.validate():
			problems.append("cast_bar: %s" % problem)
	if area_cast == null:
		problems.append("area_cast fehlt.")
	else:
		for problem in area_cast.validate():
			problems.append("area_cast: %s" % problem)
	return problems
