class_name AbilityBarConfig
extends Resource
## Die Fähigkeitenleiste unten im Boss-Kampf: die Plätze von links nach rechts (Taste, Fähigkeit,
## Symbol) und ihr Aussehen. Neu, ohne Vorbild in TheIdle. Die Tasten stehen nicht hier, sondern in
## der InputMap (Regel 3); die Leiste nennt die Taste der Action jedes Platzes. Die Abklingzeit
## kommt aus der Fähigkeit selbst (Regel 9), hier steht nur, wie sie aussieht. Rahmen und Schrift
## kommen aus dem Theme (`RecipeIconFrame`, `SlotLabel`).

@export_group("Plätze")
## Die Plätze von links nach rechts. Jede Action und jede Fähigkeit höchstens einmal.
@export var slots: Array[AbilityBarSlotDef] = []

@export_group("Start-Zauber")
## Bild des Platzes `START_SPELL` je Start-Zauber (PRD Kettenblitz/Pulsschlag 4.2). Ein Zauber ohne
## Eintrag zeigt das `icon` des Platzes (der Feuerball).
@export var start_spell_icons: Dictionary[DungeonAbility.Id, Texture2D] = {}

@export_group("Größe")
## Kantenlänge eines Platzes in Pixeln der Basisauflösung.
@export var slot_size_px: int = 72
## Kantenlänge des Symbols im Platz in Pixeln der Basisauflösung (höchstens `slot_size_px`).
@export var icon_size_px: int = 56

@export_group("Freier Platz")
## Deckkraft eines freien Platzes (0 = unsichtbar, 1 = wie ein belegter).
@export var empty_slot_alpha: float = 0.35

@export_group("Abklingzeit")
## Farbe der Abdeckung über dem Symbol, solange die Fähigkeit abklingt. Sie schrumpft von oben nach
## unten, bis die Fähigkeit bereit ist.
@export var cooldown_overlay_color: Color = Color(0.0, 0.0, 0.0, 0.65)
## Ab dieser Restzeit (Millisekunden) steht die Restzeit in ganzen Sekunden (aufgerundet) auf dem
## Platz; darunter nur die Abdeckung (ein Feuerball mit 0,5 s würde sonst nur flackern).
@export var min_remaining_text_ms: float = 1000.0


## Prüft sich selbst (Regel 8). Leere Liste = gültig.
func validate() -> Array[String]:
	var problems: Array[String] = []
	if slot_size_px <= 0:
		problems.append("slot_size_px muss größer als 0 sein (ist %d)." % slot_size_px)
	if icon_size_px <= 0 or icon_size_px > slot_size_px:
		problems.append(
			"icon_size_px muss zwischen 1 und slot_size_px liegen (ist %d)." % icon_size_px
		)
	if not (empty_slot_alpha >= 0.0 and empty_slot_alpha <= 1.0):
		problems.append(
			"empty_slot_alpha muss zwischen 0 und 1 liegen (ist %s)." % empty_slot_alpha
		)
	if not is_finite(min_remaining_text_ms) or min_remaining_text_ms < 0.0:
		problems.append(
			(
				"min_remaining_text_ms muss endlich und mindestens 0 sein (ist %s)."
				% min_remaining_text_ms
			)
		)
	problems.append_array(_find_slot_problems())
	for ability_id in start_spell_icons:
		if (
			not DungeonAbility.can_be_start_spell(ability_id)
			or start_spell_icons[ability_id] == null
		):
			problems.append(
				"start_spell_icons: %s ist kein Start-Zauber oder hat kein Bild." % ability_id
			)
	return problems


func _find_slot_problems() -> Array[String]:
	var problems: Array[String] = []
	if slots.is_empty():
		problems.append("slots darf nicht leer sein.")
	var seen_actions: Array[StringName] = []
	var seen_abilities: Array[AbilityBarSlotDef.Ability] = []
	for slot in slots:
		if slot == null:
			problems.append("slots enthält einen leeren Eintrag.")
			continue
		problems.append_array(slot.validate())
		if seen_actions.has(slot.action):
			problems.append("Die Action %s steht auf mehr als einem Platz." % slot.action)
		seen_actions.append(slot.action)
		if not slot.has_ability():
			continue
		if seen_abilities.has(slot.ability):
			problems.append(
				(
					"Die Fähigkeit %s steht auf mehr als einem Platz."
					% AbilityBarSlotDef.Ability.keys()[slot.ability]
				)
			)
		seen_abilities.append(slot.ability)
	return problems
