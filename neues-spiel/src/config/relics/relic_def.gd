class_name RelicDef
extends Resource
## Ein Relikt (PRD_Sockel_Praegen 4.1): ein Stein (1×1 oder 1×2) mit gewürfelten Werten, der auf ein
## Item geprägt wird und dabei verschwindet. Er wirkt nur geprägt, nur im Dungeon und nur, wenn das
## Item im aktiven Raster liegt. Was er bewirkt, sagen seine `effects`.

## Größe des Steins; 1×1 braucht einen Sockel, 1×2 zwei.
enum Size { ONE_BY_ONE, ONE_BY_TWO }
## Stufe (Farbe in `RelicVisualConfig`).
enum Tier { RARE, LEGENDARY, CURSED }
## Art (fürs Regeln-Fenster und die Pools).
enum Category { ABILITY, CARDS, LOOT, CURSE, BUILD }

@export_group("Anzeige")
## Eindeutige ID (z. B. "glutsplitter"); zugleich die ID seines Items im Lager. Nie nachträglich
## ändern.
@export var id: String = ""
## Name.
@export var display_name: String = ""
## Beschreibung; Platzhalter `{w1}`, `{w2}` … für die gewürfelten Werte (Reihenfolge wie `rolls`).
@export_multiline var description: String = ""
## Kurzform für die Sockel-Zeile (z. B. "Feuerball +{w1}"); leer = nur der Name.
@export var short_description: String = ""
## Bild; leer = gezeichneter Platzhalter (Edelstein in der Farbe der Stufe).
@export var icon: Texture2D
## Größe.
@export var size: Size = Size.ONE_BY_ONE
## Stufe.
@export var tier: Tier = Tier.RARE
## Art.
@export var category: Category = Category.ABILITY

@export_group("Wirkung")
## Die gewürfelten Werte.
@export var rolls: Array[RelicRollDef] = []
## Was das Relikt bewirkt.
@export var effects: Array[RelicEffect] = []
## An: wirkt erst, wenn `required_ability` im Lauf aktiv ist.
@export var requires_ability: bool = false
## Die Fähigkeit, die aktiv sein muss (nur mit `requires_ability`).
@export var required_ability: DungeonAbility.Id = DungeonAbility.Id.FIREBALL
## Ein Upgrade, das gewählt sein muss (z. B. "spark_souls"); leer = keins.
@export var required_upgrade_id: String = ""
## Name dieses Upgrades für „Benötigt: …“.
@export var required_upgrade_name: String = ""
## Der Nachteil eines verfluchten Relikts (rot im Infokasten, Warnung vor dem Lauf); Platzhalter
## `{w1}` … wie in `description`. Leer = keiner.
@export var drawback_text: String = ""


## So viele Sockel braucht das Relikt.
func socket_cost() -> int:
	return 2 if size == Size.ONE_BY_TWO else 1


## Die Werte zu diesen Würfen (Reihenfolge wie `rolls`).
func get_values(rolls_t: PackedFloat32Array) -> Array[float]:
	var values: Array[float] = []
	for index in rolls.size():
		values.append(rolls[index].value_for(rolls_t[index] if index < rolls_t.size() else 0.0))
	return values


## Die Beschreibung mit den gewürfelten Werten; mit `with_ranges` steht der Bereich dahinter
## („17 % (10–20 %)“).
func describe(rolls_t: PackedFloat32Array, with_ranges: bool = false) -> String:
	var values := get_values(rolls_t)
	var placeholders: Dictionary = {}
	for index in rolls.size():
		var text := rolls[index].format_value(values[index])
		if with_ranges:
			text += " (%s)" % rolls[index].format_range()
		placeholders["w%d" % (index + 1)] = text
	return description.format(placeholders)


## Der gewürfelte (erste) Wert kurz für den Stein im Raster; ohne Wurf leer.
func get_badge_text(rolls_t: PackedFloat32Array) -> String:
	if rolls.is_empty():
		return ""
	return rolls[0].format_compact(get_values(rolls_t)[0])


## Der Nachteil mit den gewürfelten Werten (leer ohne `drawback_text`).
func describe_drawback(rolls_t: PackedFloat32Array) -> String:
	return drawback_text.format(_value_placeholders(rolls_t))


## Die Kurzform mit den gewürfelten Werten (leer ohne `short_description`).
func describe_short(rolls_t: PackedFloat32Array) -> String:
	return short_description.format(_value_placeholders(rolls_t))


## Die Beschreibung mit den Bereichen statt Werten (Regeln-Fenster).
func describe_ranges() -> String:
	var placeholders: Dictionary = {}
	for index in rolls.size():
		placeholders["w%d" % (index + 1)] = rolls[index].format_range()
	return description.format(placeholders)


func _value_placeholders(rolls_t: PackedFloat32Array) -> Dictionary:
	var values := get_values(rolls_t)
	var placeholders: Dictionary = {}
	for index in rolls.size():
		placeholders["w%d" % (index + 1)] = rolls[index].format_value(values[index])
	return placeholders


## Die Wurf-Qualität (Durchschnitt aller `t`, 0 bis 1); ohne Würfe 1.
func roll_quality(rolls_t: PackedFloat32Array) -> float:
	if rolls.is_empty():
		return 1.0
	var total := 0.0
	for index in rolls.size():
		total += clampf(rolls_t[index] if index < rolls_t.size() else 0.0, 0.0, 1.0)
	return total / rolls.size()


## Prüft sich selbst (Regel 8).
func validate() -> Array[String]:
	var problems: Array[String] = []
	if id.strip_edges().is_empty():
		problems.append("id fehlt.")
	if display_name.strip_edges().is_empty():
		problems.append("display_name fehlt.")
	for index in rolls.size():
		if rolls[index] == null:
			problems.append("rolls[%d] fehlt." % index)
			continue
		for problem in rolls[index].validate():
			problems.append("rolls[%d]: %s" % [index, problem])
	if effects.is_empty():
		problems.append("effects ist leer.")
	for index in effects.size():
		if effects[index] == null:
			problems.append("effects[%d] fehlt." % index)
			continue
		for problem in effects[index].validate_for(self):
			problems.append("effects[%d]: %s" % [index, problem])
	return problems
