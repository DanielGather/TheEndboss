class_name AmbienceDef
extends Resource
## Der Ambiente-Loop eines Bildschirms (Werkstatt, Juwelier, Dungeon, Boss). Ohne `stream` bleibt
## der Bildschirm still.

## Zu welchem Bildschirm dieser Loop gehört (jeder höchstens einmal, nie `NONE`).
@export var scene: AmbienceScene.Id = AmbienceScene.Id.WORKSHOP
## Der Loop. In der Importeinstellung der Datei muss `loop` an sein. Leer = still.
@export var stream: AudioStream = null
## Grundlautstärke in dB (0 = unverändert, negativ = leiser).
@export var volume_db: float = 0.0
## Einblenden in Millisekunden.
@export var fade_in_ms: int = 800
## Ausblenden in Millisekunden.
@export var fade_out_ms: int = 800
## An = beim Wechsel zu einem anderen Ambiente blendet das alte aus, während das neue einblendet.
## Aus = erst aus-, dann einblenden.
@export var crossfade: bool = true


## Meldungen zu ungültigen Werten (leer = gültig).
func validate() -> Array[String]:
	var scene_name := AmbienceScene.get_key_name(scene)
	var problems: Array[String] = []
	if scene == AmbienceScene.Id.NONE:
		problems.append("%s: NONE ist kein Bildschirm und kann kein Ambiente haben." % scene_name)
	if not is_finite(volume_db):
		problems.append("%s: volume_db muss eine Zahl sein (ist %s)." % [scene_name, volume_db])
	if fade_in_ms < 0:
		problems.append(
			"%s: fade_in_ms muss mindestens 0 sein (ist %d)." % [scene_name, fade_in_ms]
		)
	if fade_out_ms < 0:
		problems.append(
			"%s: fade_out_ms muss mindestens 0 sein (ist %d)." % [scene_name, fade_out_ms]
		)
	return problems
