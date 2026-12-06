class_name CraftingSounds
extends RefCounted
## Die Töne nach dem Herstellen (PRD Sound-System 4), von den Herstell-Panels gerufen, an der
## Stelle, an der das Ergebnis ohnehin schon feststeht: Erfolg = `CRAFT_DONE`, dazu je Qualität
## `CRAFT_QUALITY_HIGH` (ab der Stufe, ab der der Blitz erscheint) oder `CRAFT_MASTERPIECE_ART`
## (Kunstwerk); Fehlschlag = `UI_DENY`. Welche Datei
## dahinter klingt, steht in der `AudioConfig`; ohne Datei bleibt alles still.


## Das Herstellen ist gescheitert (zum Beispiel fehlen Materialien).
static func play_failure() -> void:
	AudioService.play(SoundEvent.Id.UI_DENY)


## Das Herstellen ist gelungen. `quality_tier` ist die Stufe des neuen Stücks (Normal ohne
## Qualität), `high_quality_min_tier` die Stufe, ab der `CRAFT_QUALITY_HIGH` erklingt.
static func play_success(
	quality_tier: ItemQuality.Tier, high_quality_min_tier: ItemQuality.Tier
) -> void:
	AudioService.play(SoundEvent.Id.CRAFT_DONE)
	if quality_tier == ItemQuality.Tier.ARTWORK:
		AudioService.play(SoundEvent.Id.CRAFT_MASTERPIECE_ART)
	elif quality_tier >= high_quality_min_tier:
		AudioService.play(SoundEvent.Id.CRAFT_QUALITY_HIGH)
