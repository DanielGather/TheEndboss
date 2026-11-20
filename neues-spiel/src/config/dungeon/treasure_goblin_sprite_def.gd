class_name TreasureGoblinSpriteDef
extends EnemySpriteDef
## Die Sprites und die Optik des Schatz-Goblins (PRD_Beute_Fortschrittskette 7.2, 7.4 und 12):
## `walk` (Flucht), `death` und dazu `idle` für das Spotten beim Erscheinen; er greift nie an und
## hat keinen Angriffs-Clip. Dazu die goldene Spur hinter ihm, der pulsierende Glanz unter ihm, der
## goldene Blitz beim Entkommen und der Funkenstoß, wenn er erlegt wird. Ist er 15 % größer als ein
## Skelett, steht das in `scale`; die Hitbox ist davon unabhängig (`hitbox_radius_px`).

@export_group("Spotten")
## Der Clip beim Erscheinen (`taunt_s`), z. B. 6 Bilder mit 8 fps als Schleife.
@export var idle: SpriteClipDef

@export_group("Goldene Spur")
## Farbe der Funken hinter ihm.
@export var trail_color: Color = Color(1.0, 0.82, 0.3, 1.0)
## So viele Funken sind gleichzeitig unterwegs.
@export var trail_amount: int = 24
## So lange lebt ein Funke (Sekunden).
@export var trail_lifetime_s: float = 0.6
## Größe eines Funkens in Pixeln.
@export var trail_size_px: float = 5.0
## Tempo, mit dem ein Funke wegfliegt (Pixel je Sekunde).
@export var trail_speed_px: float = 30.0

@export_group("Glanz")
## Farbe des Leuchtkreises unter ihm (die Deckkraft ist die stärkste).
@export var glow_color: Color = Color(1.0, 0.8, 0.3, 0.6)
## Radius des Leuchtkreises in Pixeln.
@export var glow_radius_px: float = 44.0
## Dauer eines Pulses (Millisekunden).
@export var glow_pulse_period_ms: float = 900.0
## Schwächste Stärke des Pulses (0 bis 1).
@export_range(0.0, 1.0, 0.05) var glow_min_strength: float = 0.45

@export_group("Entkommen")
## Zu dieser Farbe blitzt er beim Entkommen auf, während er verblasst.
@export var escape_flash_color: Color = Color(1.0, 0.95, 0.6, 1.0)

@export_group("Erlegt")
## Farbe des Funkenstoßes, wenn er erlegt wird.
@export var burst_color: Color = Color(1.0, 0.85, 0.35, 1.0)
## So viele Funken auf einmal.
@export var burst_amount: int = 60
## So lange fliegt ein Funke (Sekunden).
@export var burst_lifetime_s: float = 0.9
## Tempo der Funken (Pixel je Sekunde).
@export var burst_speed_px: float = 320.0
## Größe eines Funkens in Pixeln.
@export var burst_size_px: float = 6.0


func validate() -> Array[String]:
	var problems := super.validate()
	if frame_size <= 0:
		return problems
	problems.append_array(_find_clip_problems("idle", idle))
	for count_name: String in ["trail_amount", "burst_amount"]:
		if int(get(count_name)) < 1:
			problems.append(
				"%s muss mindestens 1 sein (ist %d)." % [count_name, int(get(count_name))]
			)
	for positive_name: String in [
		"trail_lifetime_s",
		"trail_size_px",
		"glow_radius_px",
		"glow_pulse_period_ms",
		"burst_lifetime_s",
		"burst_size_px",
	]:
		problems.append_array(
			ConfigChecks.find_positive_problems(positive_name, get(positive_name))
		)
	for speed_name: String in ["trail_speed_px", "burst_speed_px"]:
		problems.append_array(ConfigChecks.find_non_negative_problems(speed_name, get(speed_name)))
	return problems
