class_name DungeonAudioCues
extends RefCounted
## Die Töne des Dungeons, die an die Anzeige gekoppelt sind (PRD Sound-System 4): Der Tod eines
## Gegners (Elite oder normal) und die Schadenszahl, die einen Treffer zeigt (Treffer am Gegner,
## Schaden an der Figur). Die Welt (`dungeon_world.gd`) ruft nur diese zwei Funktionen; welche Datei
## klingt, steht in der `AudioConfig`, ohne Datei bleibt alles still.


## Ein Gegner ist gestorben.
static func play_death(death: EnemyDeath) -> void:
	AudioService.play(SoundEvent.Id.ELITE_DEATH if death.is_elite else SoundEvent.Id.ENEMY_DEATH)


## Eine Schadenszahl erscheint: ein Treffer an einem Gegner oder Schaden an der Figur.
static func play_number(kind: DamageNumberKind.Kind) -> void:
	match kind:
		DamageNumberKind.Kind.DUNGEON_NORMAL, DamageNumberKind.Kind.DUNGEON_CRIT:
			AudioService.play(SoundEvent.Id.ENEMY_HIT)
		DamageNumberKind.Kind.DUNGEON_WEAK, DamageNumberKind.Kind.DUNGEON_WEAK_CRIT:
			AudioService.play(SoundEvent.Id.ENEMY_HIT)
		DamageNumberKind.Kind.DUNGEON_RESISTED, DamageNumberKind.Kind.DUNGEON_RESISTED_CRIT:
			AudioService.play(SoundEvent.Id.ENEMY_HIT)
		DamageNumberKind.Kind.PLAYER_HIT:
			AudioService.play(SoundEvent.Id.PLAYER_HURT)
		_:
			pass
