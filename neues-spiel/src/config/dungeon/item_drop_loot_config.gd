class_name ItemDropLootConfig
extends Resource
## Die Darstellung gedroppter Items (`DUNGEON_CONFIG.loot.itemDrop` in dungeon.config.ts in
## TheIdle): Größe, Aufnahmeradius und Ersatzkreis. WAS fällt und mit welcher Chance, steht je
## Gegner (`EnemyDef.drops`); das Bild des Items kommt aus der `ItemIconConfig`, ohne Bild erscheint
## der Ersatzkreis. Die Bewegung (Aufpoppen, Schweben, Magnet) steht in `motion` (`itemDrop` in
## effects.config.ts, aus Phase 9 vorgezogen). Steht als Sub-Resource in der `DungeonConfig`.

@export_group("Bild")
## Vergrößerung des Item-Bildes; 1 = Originalgröße (24 x 24 px). Referenzwert (spriteScale): 1.5.
@export var sprite_scale: float = 1.5
## Ausrüstung im Feld (PRD Item-Affixe 4.6): Ihr Bild füllt ihre Form (88 px je Zelle) und wird so
## verkleinert, dass seine längere Kante so viele Pixel misst. Beispiel: 44.
@export var gear_sprite_size_px: float = 44.0

@export_group("Aufnahme")
## Ab diesem Abstand zur Figur zieht das Item zu ihr, in Einheiten. Referenzwert
## (pickupRadiusPx): 40.
@export var pickup_radius_px: float = 40.0

@export_group("Ersatzkreis")
## Nur der Ersatz, falls das Bild fehlt: Radius des Kreises in Einheiten. Referenzwert
## (fallbackCircle.radiusPx): 6.
@export var fallback_radius_px: float = 6.0
## Farbe des Ersatzkreises. Referenzwert (fallbackCircle.color): #ffffff.
@export var fallback_color: Color = Color.WHITE

@export_group("Bewegung")
## Pop-Sprung, Schweben, Magnet und Schrumpfen.
@export var motion: LootMotionConfig

@export_group("Leuchten")
## Der Schein unter gefundener Ausrüstung in der Farbe ihrer Qualität (PRD Item-Affixe 4.7).
@export var glow: LootGlowConfig


## Prüft sich selbst (Regel 8). Leere Liste = gültig.
func validate() -> Array[String]:
	var problems: Array[String] = []
	problems.append_array(ConfigChecks.find_positive_problems("sprite_scale", sprite_scale))
	problems.append_array(ConfigChecks.find_positive_problems("pickup_radius_px", pickup_radius_px))
	problems.append_array(
		ConfigChecks.find_positive_problems("gear_sprite_size_px", gear_sprite_size_px)
	)
	problems.append_array(
		ConfigChecks.find_positive_problems("fallback_radius_px", fallback_radius_px)
	)
	if motion == null:
		problems.append("motion fehlt.")
	else:
		for motion_problem in motion.validate():
			problems.append("motion: %s" % motion_problem)
	if glow == null:
		problems.append("glow fehlt.")
	else:
		for glow_problem in glow.validate():
			problems.append("glow: %s" % glow_problem)
	return problems
