class_name PlayerSpellcaster
extends Node2D
## Das Zaubern der Spielfigur im Boss-Kampf (PRD Kettenblitz/Pulsschlag 4.2, aus `BossArena`
## gezogen): Es hält den Start-Zauber (`ArenaSpell`, heute der Feuerball), seine Werte aus den
## Endwerten (`SpellCombatStats`, Regel 9) und die Waffe, die ihn zeigt (`FireballWeapon`). Der
## Wurfbefehl startet sofort die Abklingzeit und die Cast-Animation der Figur; erst wenn sie den
## Zauber freigibt, zählen Stabspitze, Käfig des Boss und Werte. Treffer und Fehlschüsse meldet
## es per Signal; was sie anrichten, entscheidet die Arena (Regel 10: Call down, signal up). Es
## sitzt in der Welt der Arena (Arena-Koordinaten), damit spätere Zauber dort zeichnen können.

## Ein Treffer des Zaubers: wo, mit welchem Wurf und welches Ziel (`CombatTarget.target_id`).
signal hit_registered(hit_position: Vector2, damage_roll: DamageRoll, target_id: int)
## Ein Treffer eines Kunstwerk-Effekts am Zauber (Zwillingsfeuer, Glutkern): wie ein Treffer, mit
## dem Anteil am Lebensraub, ohne Fehlschuss-Folgen.
signal effect_hit_registered(
	hit_position: Vector2, damage_roll: DamageRoll, lifesteal_factor: float, target_id: int
)
## Der Zauber hat nichts getroffen und die Arena verlassen: wo.
signal missed(impact_position: Vector2)

var _weapon: FireballWeapon = null
var _spell: ArenaSpell = null
var _stats: SpellCombatStats = null
var _player: PlayerCharacter = null
## Sein Käfig begrenzt die Stabspitze (`null`: kein Boss).
var _boss: BossCharacter = null
## Das Spiegelbild schießt mit (gesetzt mit `attach`).
var _actives: ArtworkActives = null


## Ein Zaubernder für diese Figur mit dem Feuerball dieser Waffe.
static func create(weapon: FireballWeapon, player: PlayerCharacter) -> PlayerSpellcaster:
	var caster := PlayerSpellcaster.new()
	caster.name = "PlayerSpellcaster"
	caster._weapon = weapon
	caster._player = player
	caster._spell = FireballArenaSpell.create(weapon.get_volley())
	weapon.hit_registered.connect(caster.hit_registered.emit)
	weapon.effect_hit_registered.connect(caster.effect_hit_registered.emit)
	weapon.fireball_missed.connect(caster.missed.emit)
	return caster


## Boss und Kunstwerke des Kampfs, sobald es sie gibt: Das Spiegelbild schießt mit der Waffe mit.
func attach(boss: BossCharacter, actives: ArtworkActives) -> void:
	_boss = boss
	_actives = actives
	actives.mirror_shot_requested.connect(_weapon.launch_echo)


## Die Werte aus den Endwerten, neu bei jeder Änderung (`GameState.stats_changed`).
func refresh_stats(final_stats: FinalStats) -> void:
	_stats = SpellCombatStats.from_final_stats(final_stats)


func get_stats() -> SpellCombatStats:
	return _stats


## Ist der Zauber bereit?
func can_cast() -> bool:
	return _spell.can_cast()


## Der Wurfbefehl auf diesen Zielpunkt: Die Abklingzeit startet sofort, die Cast-Animation gibt den
## Zauber frei. Während der Abklingzeit geschieht nichts.
func try_cast_at(aim_point: Vector2) -> void:
	if not _spell.can_cast():
		return
	_spell.start_cooldown(_stats.cooldown_reduction)
	_player.play_cast(aim_point.x - _player.position.x, func() -> void: launch_at(aim_point))


## Der Feuerball startet an der Stabspitze und fliegt von dort GERADE auf den Zielpunkt (nicht
## parallel zur Linie Körpermitte-Ziel). Sitzt die Figur in einem Käfig (Bewegungsgrenze des
## Boss), startet er höchstens auf dessen Rand: Ihre Feuerbälle treffen die Käfigwand.
func launch_at(aim_point: Vector2) -> void:
	var muzzle := _player.get_muzzle_position()
	var direction_rad := Aim.launch_angle_rad(_player.position, muzzle, aim_point)
	var constraint := _boss.get_player_constraint() if _boss != null else null
	if constraint != null and constraint.contains(_player.get_hitbox().center):
		muzzle = constraint.clamp_point(muzzle)
	_weapon.launch(muzzle, direction_rad, _stats)
	_actives.on_fireball_launched(aim_point, _stats)


## Ein Frame: Abklingzeit und alles, was der Zauber in der Luft hat (`targets` leer: nichts zu
## treffen).
func advance(delta_ms: float, play_rect: Rect2, targets: Array[CombatTarget]) -> void:
	_weapon.advance_in(delta_ms, play_rect, targets)


## Die Figur ist geblinkt (Blinkfeuer: die nächsten Würfe sind kritisch).
func on_blink() -> void:
	_weapon.blink_crits.on_blink()


## Letzter Funke: ein Treffer wird kritisch, mit dem Krit-Schaden der Endwerte (Regel 9).
func force_crit(damage_roll: DamageRoll, offense: ArtworkOffense) -> DamageRoll:
	return offense.force_crit(damage_roll, _stats.crit_damage)


## Krit-Glut verkürzt die laufende Abklingzeit.
func shorten_cooldown(reduction_ms: float) -> void:
	_spell.get_cooldown().shorten(reduction_ms)


func get_cooldown() -> AbilityCooldown:
	return _spell.get_cooldown()


## Die volle Abklingzeit eines Wurfs mit der Verringerung aus den Endwerten.
func get_cooldown_duration_ms() -> float:
	return _spell.get_cooldown_duration_ms(_stats.cooldown_reduction)


func get_base_cooldown_s() -> float:
	return _spell.get_base_cooldown_s()


## Die Features der Schlüsselknoten und der Wechsel-Rune (Element der Treffer).
func get_boost() -> BossFireballBoost:
	return _weapon.boost


## Trefferkreise des Zaubers im Debug-Overlay.
func set_debug_visible(should_show: bool) -> void:
	_weapon.set_debug_visible(should_show)
