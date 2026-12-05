class_name TalentFormPreviewConfig
extends Resource
## Die kleine, laufende Vorschau einer Form im Talente-Screen (PRD Talentbäume der Zauber 8): Über
## der Beschreibung eines Talents, das den Zauber umbaut (Formwahl im vierten Rang), wirkt der
## echte Zauber mit dieser Form auf eine Gruppe stiller Übungsziele, mit seiner echten Optik, ohne
## Ton und ohne Krit. Mit „Animationen reduzieren“ zeigt sie ein stehendes Bild.

@export_group("Fläche")
## Größe der Vorschau in Pixeln (passt in den Infokasten, auch bei 130 % UI-Größe).
@export var size_px: Vector2i = Vector2i(272, 150)
## Maßstab der Welt in der Vorschau (0 bis 1): 0,5 zeigt 544 × 300 Einheiten des Kampfes.
@export var world_scale: float = 0.5
## Hintergrund der Vorschau.
@export var background_color: Color = Color(0.06, 0.05, 0.06, 1.0)
## Rand der Vorschau in der Akzentfarbe des Zaubers, in Pixeln.
@export var border_px: int = 2
## Überschrift über der Vorschau.
@export var heading_text: String = "So sieht die Form aus"

@export_group("Ablauf")
## Abstand zweier Würfe in Millisekunden (größer als 0).
@export var cast_interval_ms: float = 1800.0
## Höchstens so viel Zeit läuft je Bild, in Millisekunden (ein langes erstes Bild nach dem Laden
## springt sonst über den ganzen Wurf hinweg).
@export var max_frame_delta_ms: float = 50.0
## Mit „Animationen reduzieren“: So lange nach dem Wurf bleibt das Bild stehen, in Millisekunden.
@export var still_frame_ms: float = 120.0
## Wie schnell die Figur bei der Feuerwalze läuft, in Einheiten je Sekunde (die Walze braucht eine
## Laufrichtung).
@export var walk_speed_px_per_s: float = 70.0
## So weit pendelt die Figur dabei nach links und rechts, in Einheiten (größer als 0).
@export var walk_span_px: float = 40.0

@export_group("Figur und Ziele")
## Wo die Figur steht, in Einheiten vom linken Rand der Welt der Vorschau.
@export var chain_figure_position: Vector2 = Vector2(40.0, 150.0)
## Die Übungsziele des Kettenblitzes, in Einheiten relativ zur Figur.
@export var chain_target_offsets: PackedVector2Array = PackedVector2Array(
	[
		Vector2(100, 10),
		Vector2(160, -40),
		Vector2(220, 35),
		Vector2(285, -20),
		Vector2(345, 45),
		Vector2(410, -35),
		Vector2(470, 20),
	]
)
## Wo die Figur beim Pulsschlag steht.
@export var pulse_figure_position: Vector2 = Vector2(272.0, 150.0)
## Die Übungsziele des Pulsschlags, relativ zur Figur.
@export var pulse_target_offsets: PackedVector2Array = PackedVector2Array(
	[
		Vector2(90, 0),
		Vector2(-90, 10),
		Vector2(40, 85),
		Vector2(-45, -80),
		Vector2(150, -60),
		Vector2(-140, 70),
		Vector2(200, 50),
		Vector2(60, -110),
	]
)
## Wo die Figur bei der Frostlanze steht.
@export var lance_figure_position: Vector2 = Vector2(40.0, 150.0)
## Die Übungsziele der Frostlanze, relativ zur Figur: das erste ist das Ziel, drei in einer Reihe
## (der Gletscher endet am dritten Durchschlag mitten im Bild), zwei daneben (im Umkreis des
## Frostkerns).
@export var lance_target_offsets: PackedVector2Array = PackedVector2Array(
	[Vector2(170, 0), Vector2(250, 0), Vector2(330, 0), Vector2(230, -75), Vector2(270, 80)]
)
## Wo die Figur beim Glutstrahl steht.
@export var beam_figure_position: Vector2 = Vector2(200.0, 150.0)
## Die Übungsziele des Glutstrahls, relativ zur Figur: das erste ist das nächste (Ziel), zwei neben
## ihm (Prisma, Kegel des Schweißbrenners), zwei weiter weg (Leuchtfeuer).
@export var beam_target_offsets: PackedVector2Array = PackedVector2Array(
	[Vector2(140, 0), Vector2(175, -45), Vector2(180, 50), Vector2(120, -115), Vector2(-130, 60)]
)
## Wo die Figur bei den Glutgeistern steht.
@export var spirits_figure_position: Vector2 = Vector2(190.0, 150.0)
## Die Übungsziele der Glutgeister, relativ zur Figur: drei dicht beieinander (der Stampfring des
## Koloss trifft alle), zwei weiter weg (Glutkugeln der Irrlichter fliegen sichtbar).
@export var spirits_target_offsets: PackedVector2Array = PackedVector2Array(
	[Vector2(120, 0), Vector2(150, -38), Vector2(152, 38), Vector2(260, -20), Vector2(-140, 55)]
)
## Wo die Figur bei der Runenmine steht.
@export var mine_figure_position: Vector2 = Vector2(170.0, 150.0)
## Die Übungsziele der Runenmine, relativ zur Figur (im Sprungumkreis der Springmine).
@export var mine_target_offsets: PackedVector2Array = PackedVector2Array(
	[Vector2(110, -25), Vector2(120, 40), Vector2(190, 0), Vector2(215, -70)]
)
## Die Plätze, an die die Runenmine reihum gelegt wird, relativ zur Figur (die Ziele berühren sie
## nicht: Was zündet, zeigt die Form). Der fünfte liegt in der Mitte: Dort legt der Glyphenkreis
## seinen Ring, der so ganz ins Bild passt.
@export var mine_lay_offsets: PackedVector2Array = PackedVector2Array(
	[Vector2(-30, -50), Vector2(-30, 50), Vector2(40, -80), Vector2(40, 80), Vector2(0, 0)]
)
## Abstand zweier Minen in der Vorschau in Millisekunden (größer als 0; kürzer als die Würfe der
## anderen Zauber, damit der Ring des Glyphenkreises bald kommt).
@export var mine_cast_interval_ms: float = 900.0
## So lange laufen Glutgeister und Runenmine still, bevor das erste Bild zu sehen ist, in
## Millisekunden (ab 0): Ring, Schwarm und tickende Bomben brauchen Zeit, auch für das stehende Bild
## mit „Animationen reduzieren“.
@export var warmup_ms: float = 4000.0
## Radius eines Übungsziels in Einheiten.
@export var target_radius: float = 14.0
## Farbe eines Übungsziels.
@export var target_color: Color = Color(0.55, 0.5, 0.48, 1.0)
## Radius der Figur in Einheiten.
@export var figure_radius: float = 16.0
## Farbe der Figur.
@export var figure_color: Color = Color(0.85, 0.8, 0.72, 1.0)


## Prüft sich selbst (Regel 8). Leere Liste = gültig.
func validate() -> Array[String]:
	var problems: Array[String] = []
	problems.append_array(ConfigChecks.find_positive_problems("size_px.x", size_px.x))
	problems.append_array(ConfigChecks.find_positive_problems("size_px.y", size_px.y))
	problems.append_array(ConfigChecks.find_range_problems("world_scale", world_scale, 0.01, 1.0))
	problems.append_array(ConfigChecks.find_non_negative_problems("border_px", border_px))
	problems.append_array(ConfigChecks.find_positive_problems("cast_interval_ms", cast_interval_ms))
	problems.append_array(ConfigChecks.find_non_negative_problems("still_frame_ms", still_frame_ms))
	problems.append_array(
		ConfigChecks.find_positive_problems("max_frame_delta_ms", max_frame_delta_ms)
	)
	problems.append_array(
		ConfigChecks.find_positive_problems("walk_speed_px_per_s", walk_speed_px_per_s)
	)
	problems.append_array(ConfigChecks.find_positive_problems("walk_span_px", walk_span_px))
	problems.append_array(ConfigChecks.find_positive_problems("target_radius", target_radius))
	problems.append_array(ConfigChecks.find_positive_problems("figure_radius", figure_radius))
	if heading_text.is_empty():
		problems.append("heading_text fehlt.")
	if chain_target_offsets.is_empty() or pulse_target_offsets.is_empty():
		problems.append("Kettenblitz und Pulsschlag brauchen je mindestens ein Übungsziel.")
	if lance_target_offsets.is_empty() or beam_target_offsets.is_empty():
		problems.append("Frostlanze und Glutstrahl brauchen je mindestens ein Übungsziel.")
	if spirits_target_offsets.is_empty() or mine_target_offsets.is_empty():
		problems.append("Glutgeister und Runenmine brauchen je mindestens ein Übungsziel.")
	if mine_lay_offsets.is_empty():
		problems.append("mine_lay_offsets braucht mindestens einen Platz.")
	problems.append_array(
		ConfigChecks.find_positive_problems("mine_cast_interval_ms", mine_cast_interval_ms)
	)
	problems.append_array(ConfigChecks.find_non_negative_problems("warmup_ms", warmup_ms))
	return problems
