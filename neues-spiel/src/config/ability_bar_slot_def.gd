class_name AbilityBarSlotDef
extends Resource
## Ein Platz der Fähigkeitenleiste im Boss-Kampf: welche Taste (Action der InputMap, Regel 3) und
## welche Fähigkeit dort liegt, dazu ihr Symbol. Ein Platz ohne Fähigkeit (`NONE`) ist für eine
## spätere Fähigkeit reserviert und wird abgeblendet gezeigt. Neu, ohne Vorbild in TheIdle.

## Die Fähigkeiten, die ein Platz zeigen kann. `NONE`: der Platz ist frei. `START_SPELL`: der
## Start-Zauber der Fertigkeits-Rune im Stab (Feuerball, Kettenblitz, Pulsschlag); sein Bild je
## Zauber steht in `AbilityBarConfig.start_spell_icons`, `icon` gilt für alle übrigen (PRD
## Kettenblitz/Pulsschlag 4.2, Etappe 5; bis dahin hieß der Wert FIREBALL). `BOUND_SPELL`: der
## gebundene Zauber eines Boss-Stabs mit der Sperrzeit seiner Auslöser-Rune (PRD Zauber, Auslöser,
## Runenwörter 5.1, Etappe 12); sein Bild je Zauber wie beim Start-Zauber.
enum Ability { NONE, START_SPELL, BLINK, BOUND_SPELL }

@export_group("Belegung")
## Die Action der InputMap, deren Taste unter dem Platz steht (z. B. `fire`, `ability_1`).
@export var action: StringName = &""
## Die Fähigkeit auf diesem Platz; `NONE` = frei (vorbereitet für später).
@export var ability: Ability = Ability.NONE

@export_group("Symbol")
## Das Bild der Fähigkeit (Pixel-Art, scharf gezeichnet). Leer = `placeholder_text` statt Bild.
@export var icon: Texture2D = null
## Ersatz für ein fehlendes Bild: ein kurzes Zeichen in der Mitte des Platzes (z. B. "»").
@export var placeholder_text: String = ""


## Ist auf diesem Platz eine Fähigkeit?
func has_ability() -> bool:
	return ability != Ability.NONE


## Prüft sich selbst (Regel 8). Leere Liste = gültig. Doppelte Tasten und Fähigkeiten prüft die
## `AbilityBarConfig`.
func validate() -> Array[String]:
	var problems: Array[String] = []
	if String(action).strip_edges().is_empty():
		problems.append("action fehlt.")
	if has_ability() and icon == null and placeholder_text.strip_edges().is_empty():
		problems.append(
			"Platz %s: Eine Fähigkeit braucht ein icon oder einen placeholder_text." % action
		)
	return problems
