class_name WarlockAudioCues
extends RefCounted
## Die Töne der Angriffe des Warlock (PRD Sound-System 4): Zauberbeginn der Arkankugel
## (`BOSS_CAST`), Vorwarnung der Feuerwand (`BOSS_WALL_WARNING`, je Wand einmal) und des
## Strahlenkreuzes (`BOSS_BEAMS_CHARGE`) sowie die Wut (`BOSS_ENRAGE`). Die Ansicht des Warlock
## ruft `observe` nach jedem Schritt; der Ton erklingt beim Wechsel in die Vorwarnung, nicht in
## jedem Bild. Welche Datei klingt, steht in der `AudioConfig`; ohne Datei bleibt alles still.

var _was_casting_orb: bool = false
var _was_beams_charging: bool = false
var _walls_telegraphing: Dictionary[SweepWallAbility, bool] = {}


## Vergleicht den Zustand der Angriffe mit dem des letzten Schritts und spielt, was neu begann.
func observe(attacks: WarlockAttacks) -> void:
	var is_casting_orb := attacks.orbs.is_casting()
	if is_casting_orb and not _was_casting_orb:
		AudioService.play(SoundEvent.Id.BOSS_CAST)
	_was_casting_orb = is_casting_orb

	var is_charging_beams := attacks.beams.get_state() == RotatingBeamsAbility.State.TELEGRAPH
	if is_charging_beams and not _was_beams_charging:
		AudioService.play(SoundEvent.Id.BOSS_BEAMS_CHARGE)
	_was_beams_charging = is_charging_beams

	_observe_wall(attacks.wall)
	_observe_wall(attacks.wall_second)


## Die Wut beginnt.
func play_enrage() -> void:
	AudioService.play(SoundEvent.Id.BOSS_ENRAGE)


func _observe_wall(wall: SweepWallAbility) -> void:
	var is_telegraphing := wall.get_state() == SweepWallAbility.State.TELEGRAPH
	if is_telegraphing and not _walls_telegraphing.get(wall, false):
		AudioService.play(SoundEvent.Id.BOSS_WALL_WARNING)
	_walls_telegraphing[wall] = is_telegraphing
