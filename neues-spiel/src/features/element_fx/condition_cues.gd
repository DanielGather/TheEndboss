class_name ConditionCues
extends RefCounted
## Die Auflege-Töne der Zustände (PRD Elemente und Zustände 6.5, Etappe 7a): je Zustand ein Ton,
## wenn er an einem Gegner oder am Boss beginnt (`ConditionSnapshot.Change`). Die Töne der
## Höhepunkte spielt der Pool (`ElementHighlightPool`). Welche Datei, wie laut und wie oft, steht in
## der `AudioConfig`; ohne Datei bleibt es still.


## Spielt den Ton zu dieser Änderung (Brand, Kälte, Einfrieren, Schock); andere bleiben still.
static func play(change: ConditionSnapshot.Change) -> void:
	match change:
		ConditionSnapshot.Change.BURN_STARTED:
			AudioService.play(SoundEvent.Id.CONDITION_BURN)
		ConditionSnapshot.Change.CHILL_STARTED:
			AudioService.play(SoundEvent.Id.CONDITION_CHILL)
		ConditionSnapshot.Change.FROZE:
			AudioService.play(SoundEvent.Id.ENEMY_FROZEN)
		ConditionSnapshot.Change.SHOCK_STARTED:
			AudioService.play(SoundEvent.Id.CONDITION_SHOCK)
