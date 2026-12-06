class_name TargetHealth
extends RefCounted
## Was ein Ziel im Boss-Kampf in einem Augenblick aushält, für das Damage-Meter (PRD Damage-Meter
## A2, Etappe 4): Leben des Ziels, was sein Schild bisher geschluckt hat, und wie viele Ziele der
## Kampf bis dahin besiegt hat (`BossCharacter.get_kill_count`, am Übungsziel seine Niederlagen).
## Der `BossDamageRecorder` misst es vor und nach einem Treffer; `damage_between` macht daraus, was
## der Treffer angerichtet hat. Nach `create` nie verändert.

## Leben (nie unter 0; 0, wenn es das Ziel nicht mehr gibt).
var life: float = 0.0
## Was das Schild des Ziels in diesem Kampf insgesamt geschluckt hat (nie unter 0; wächst nur, auch
## wenn das Schild wiederkommt; der Deathknight).
var shield_absorbed_total: float = 0.0
## Besiegte Ziele des Kampfs (Boss, Opferseelen, Schildträger; am Übungsziel seine Niederlagen).
var kill_count: int = 0


## Negative Werte gelten als 0.
static func create(target_life: float, absorbed_total: float, kills: int) -> TargetHealth:
	var health := TargetHealth.new()
	health.life = maxf(target_life, 0.0)
	health.shield_absorbed_total = maxf(absorbed_total, 0.0)
	health.kill_count = maxi(kills, 0)
	return health


## Was ein Treffer mit dem Schaden `dealt_damage` (mit dem Faktor des Ziels) angerichtet hat,
## gemessen an `before` und `after`: Effektiv sind verlorenes Leben und geschluckter Schild (E4,
## E12), der Rest ist Overkill (über das Restleben hinaus, an einer Phasengrenze oder über ein
## brechendes Schild ohne Überlauf verpufft). Ein Kill (mehr besiegte Ziele) nimmt das ganze
## Restleben, auch wenn das Ziel danach wieder voll ist (Übungsziel). Hat sich nichts geändert, ist
## der Treffer nicht angekommen (Immun, schon besiegt).
static func damage_between(
	before: TargetHealth, after: TargetHealth, dealt_damage: float
) -> DamageTaken:
	var killed := after.kill_count > before.kill_count
	var life_lost := before.life if killed else maxf(0.0, before.life - after.life)
	var shield_absorbed := maxf(0.0, after.shield_absorbed_total - before.shield_absorbed_total)
	if life_lost + shield_absorbed <= 0.0 and not killed:
		return DamageTaken.missed()
	var overkill := maxf(0.0, dealt_damage - life_lost - shield_absorbed)
	return DamageTaken.create(shield_absorbed, life_lost, overkill, killed)
