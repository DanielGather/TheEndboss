class_name FireNovaEffectDef
extends ArtworkEffectDef
## Feuernova (PRD Schmiede-Kunstwerke 3, Runde 3): Jeder n-te Kill des Laufs löst um die Figur eine
## große Feuerwelle aus, die jeden Gegner, über den sie läuft, einmal trifft; dazu wackelt die
## Kamera. Platzhalter: {kills_per_nova}, {max_radius}, {damage_percent}.

@export_group("Auslöser")
## Jeder so vielte Kill löst eine Welle aus (mindestens 1). Beispiel: 20 (Daniel, 15.11.2026).
@export var kills_per_nova: int = 20

@export_group("Welle")
## Bis zu diesem Radius in Einheiten breitet sich die Welle aus (größer als 0). Beispiel: 300.
@export var max_radius: float = 300.0
## So viele Millisekunden braucht sie bis dahin (größer als 0). Beispiel: 500.
@export var expand_ms: float = 500.0
## Schaden in Prozent des Treffer-Schadens des Feuerballs (größer als 0). Beispiel: 200.
@export var damage_percent: float = 200.0
## Wie stark der Schaden Lebensraub auslöst, 0 bis 1 (1 = voll). Beispiel: 0,25.
@export var lifesteal_coefficient: float = 0.25

@export_group("Optik")
## Farbe der Welle (der hellste Rand; nach innen wird sie durchsichtig).
@export var wave_color: Color = Color(1.0, 0.35, 0.05, 0.95)
## Breite des leuchtenden Rands in Pixeln (größer als 0). Beispiel: 28.
@export var wave_width_px: float = 28.0
## Funken, die beim Auslösen nach außen fliegen (mindestens 0). Beispiel: 160.
@export var burst_particle_count: int = 160
## Farbe der Funken.
@export var burst_color: Color = Color(1.0, 0.7, 0.25, 1.0)
## Wie stark die Kamera beim Auslösen wackelt, in Pixeln (mindestens 0). Beispiel: 16.
@export var shake_px: float = 16.0
## Wie lange sie wackelt, in Millisekunden (mindestens 0). Beispiel: 350.
@export var shake_ms: float = 350.0


func get_placeholder_values() -> Dictionary[String, String]:
	return {
		"kills_per_nova": str(kills_per_nova),
		"max_radius": UpgradeStrengthTexts.format_number(max_radius),
		"damage_percent": UpgradeStrengthTexts.format_number(damage_percent),
	}


func get_required_placeholders() -> PackedStringArray:
	return PackedStringArray(["kills_per_nova", "damage_percent"])


func validate() -> Array[String]:
	var problems := validate_base()
	if kills_per_nova < 1:
		problems.append("kills_per_nova muss mindestens 1 sein (ist %d)." % kills_per_nova)
	for value_name: String in ["max_radius", "expand_ms", "damage_percent", "wave_width_px"]:
		var value: float = get(value_name)
		problems.append_array(ConfigChecks.find_positive_problems(value_name, value))
	for value_name: String in ["shake_px", "shake_ms"]:
		var value: float = get(value_name)
		problems.append_array(ConfigChecks.find_non_negative_problems(value_name, value))
	if burst_particle_count < 0:
		problems.append(
			"burst_particle_count darf nicht negativ sein (ist %d)." % burst_particle_count
		)
	problems.append_array(
		ConfigChecks.find_range_problems("lifesteal_coefficient", lifesteal_coefficient, 0.0, 1.0)
	)
	return problems
