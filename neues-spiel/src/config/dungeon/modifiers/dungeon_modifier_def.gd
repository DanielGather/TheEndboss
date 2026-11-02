class_name DungeonModifierDef
extends Resource
## Ein Modifikator: eine Regel, die in einem Dungeon oder auf einer Stufe gilt (`DungeonModifierDef`
## in PRD_Dungeon_Skalierung 8.4), z. B. "Laser 30 % länger". Ein neuer Modifikator ist eine
## neue `.tres` in `DungeonContent.modifiers`; ein Dungeon nennt seine IDs (`DungeonDef.modifiers`,
## `TierOverrideDef.add_modifiers`).

@export_group("Modifikator")
## Eindeutige ID (z. B. "swarm").
@export var id: String = ""
## Name im Spiel (Karte und Start-Bildschirm).
@export var label: String = ""
## Erklärung für Karte und Start-Bildschirm.
@export_multiline var description: String = ""
## Symbol (optional).
@export var icon: Texture2D

@export_group("Wirkungen")
## Was der Modifikator bewirkt (mindestens eine).
@export var effects: Array[ModifierEffect] = []


## Prüft sich selbst (Regel 8). Leere Liste = gültig.
func validate() -> Array[String]:
	var problems: Array[String] = []
	if id.is_empty():
		problems.append("id fehlt.")
	if label.is_empty():
		problems.append("label fehlt.")
	if effects.is_empty():
		problems.append("effects ist leer.")
	for effect_index in effects.size():
		if effects[effect_index] == null:
			problems.append("effects[%d] fehlt." % effect_index)
			continue
		for effect_problem in effects[effect_index].validate():
			problems.append("effects[%d]: %s" % [effect_index, effect_problem])
	return problems
