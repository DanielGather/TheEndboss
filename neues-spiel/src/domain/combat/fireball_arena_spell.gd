class_name FireballArenaSpell
extends ArenaSpell
## Der Feuerball als Start-Zauber im Boss-Kampf (PRD Kettenblitz/Pulsschlag 4.2). Er liest alles
## bei jedem Aufruf aus seiner Salve (`BossFireballVolley`, die die `FireballWeapon` zeigt): Config,
## Schlüsselknoten und Abklingzeit gelten auch, wenn sie nach dem Erzeugen getauscht werden.

var _volley: BossFireballVolley


static func create(volley: BossFireballVolley) -> FireballArenaSpell:
	var spell := FireballArenaSpell.new()
	spell._volley = volley
	return spell


func can_cast() -> bool:
	return _volley.can_throw()


func start_cooldown(cooldown_reduction: float) -> void:
	_volley.start_cooldown(cooldown_reduction)


func get_cooldown() -> AbilityCooldown:
	return _volley.get_cooldown()


func get_cooldown_duration_ms(cooldown_reduction: float) -> float:
	return _volley.get_cooldown_duration_ms(cooldown_reduction)


func get_base_cooldown_s() -> float:
	return _volley.config.base_cooldown_s


func get_boost() -> BossFireballBoost:
	return _volley.boost


func on_blink() -> void:
	_volley.blink_crits.on_blink()


func get_ability_id() -> DungeonAbility.Id:
	return DungeonAbility.Id.FIREBALL
