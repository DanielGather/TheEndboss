class_name CraftingSounds
extends RefCounted
## Die Töne nach dem Herstellen (PRD Sound-System 4), von den Herstell-Panels gerufen, an der
## Stelle, an der das Ergebnis ohnehin schon feststeht: Erfolg = `CRAFT_DONE`, Fehlschlag =
## `UI_DENY`. Eine Qualität würfelt kein Rezept mehr (PRD Item-Affixe 5), also klingt auch keine.
## Welche Datei dahinter klingt, steht in der `AudioConfig`; ohne Datei bleibt alles still.


## Das Herstellen ist gescheitert (zum Beispiel fehlen Materialien).
static func play_failure() -> void:
	AudioService.play(SoundEvent.Id.UI_DENY)


## Das Herstellen ist gelungen.
static func play_success() -> void:
	AudioService.play(SoundEvent.Id.CRAFT_DONE)
