class_name ExpOrbLootConfig
extends Resource
## Der EXP-Orb, den ein gestorbener Gegner fallen lässt (`DUNGEON_CONFIG.loot.expOrb` in
## dungeon.config.ts in TheIdle): Bild, Größe, Ersatzkreis und Aufnahmeradius. Wie viel EXP er gibt,
## steht je Gegner (`EnemyDef.xp_reward`). Steht als Sub-Resource in der `DungeonConfig`.

@export_group("Bild")
## Das Bild des Orbs. Zum Vergleichen einfach tauschen: `mystic-fruit_32px.png` (36 x 36 px, Frucht)
## oder `glowing-green-experience-orb-icon-8e5f.png` (32 x 32 px, grüne Kugel). Referenz: die grüne
## Kugel.
@export var texture: Texture2D
## Vergrößerung; 1 = Originalgröße des Bildes. Referenzwert (sprite.scale): 1.
@export var sprite_scale: float = 1.0

@export_group("Ersatzkreis")
## Nur der Ersatz, falls das Bild nicht lädt: Radius des Kreises in Einheiten. Unabhängig vom Bild
## und vom Aufnahmeradius. Referenzwert (fallbackCircle.radiusPx): 6.
@export var fallback_radius_px: float = 6.0
## Farbe des Ersatzkreises. Referenzwert (fallbackCircle.color): #09ff00.
@export var fallback_color: Color = Color8(0x09, 0xff, 0x00)

@export_group("Aufnahme")
## Ab diesem Abstand zur Figur wird der Orb aufgenommen, in Einheiten. Referenzwert
## (pickupRadiusPx): 40.
@export var pickup_radius_px: float = 40.0

@export_group("Bewegung")
## Pop-Sprung, Schweben, Magnet und Schrumpfen.
@export var motion: LootMotionConfig
## Obergrenze sichtbarer Orbs; darüber wird die EXP eines neuen Orbs zum zuletzt gespawnten
## addiert statt verworfen (mindestens 1). Referenzwert (effects expOrb.maxAlive): 60.
@export var max_alive: int = 60


## Prüft sich selbst (Regel 8). Leere Liste = gültig.
func validate() -> Array[String]:
	var problems: Array[String] = []
	if texture == null:
		problems.append("texture fehlt.")
	problems.append_array(ConfigChecks.find_positive_problems("sprite_scale", sprite_scale))
	problems.append_array(
		ConfigChecks.find_positive_problems("fallback_radius_px", fallback_radius_px)
	)
	problems.append_array(ConfigChecks.find_positive_problems("pickup_radius_px", pickup_radius_px))
	if motion == null:
		problems.append("motion fehlt.")
	else:
		for motion_problem in motion.validate():
			problems.append("motion: %s" % motion_problem)
	if max_alive < 1:
		problems.append("max_alive muss mindestens 1 sein (ist %d)." % max_alive)
	return problems
