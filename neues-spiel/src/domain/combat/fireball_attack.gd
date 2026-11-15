class_name FireballAttack
extends RefCounted
## Der eine Angriff der Spielfigur (`FireballAttack` in fireball.behavior.ts in TheIdle), ohne die
## Darstellung: Abklingzeit und Abschuss. Schaden, Krit und Abklingzeit-Verringerung kommen aus den
## Charakterwerten (Regel 9, `FireballCombatStats`), Geschwindigkeit und Basis-Abklingzeit aus der
## `FireballConfig`.
##
## Abklingzeit und Abschuss sind getrennt (`start_cooldown`/`launch`): Die Abklingzeit startet beim
## Befehl, der Feuerball erscheint erst, wenn die Cast-Animation ihn freigibt (sofort oder bei einem
## späteren Release-Bild). Das Objekt hat Zustand (die Abklingzeit) und wird über die Frames des
## Echtzeit-Laufs geführt; die fliegenden Feuerbälle (`FireballFlight`) gehören der Szene.

## Die Abklingzeit des Angriffs (die Anzeige liest Restzeit und Fortschritt).
var cooldown: AbilityCooldown = AbilityCooldown.new()

var _config: FireballConfig


static func create(fireball_config: FireballConfig) -> FireballAttack:
	var attack := FireballAttack.new()
	attack._config = fireball_config
	return attack


## Darf jetzt geworfen werden?
func can_throw() -> bool:
	return cooldown.is_ready()


## Startet die Abklingzeit (Basis aus der Config, mit `cooldown_reduction` aus den Charakterwerten):
## beim Schussbefehl, nicht erst beim Erzeugen des Feuerballs. `multiplier` verkürzt sie danach
## weiter (Schlüsselknoten des Passivbaums, `BossFireballBoost`); 1 = unverändert.
func start_cooldown(cooldown_reduction: float, multiplier: float = 1.0) -> void:
	cooldown.start_ms(
		Cooldown.calculate_cooldown_ms(_config.base_cooldown_s, cooldown_reduction) * multiplier
	)


## Lässt Zeit vergehen (das gedeckelte Delta des Frames in Millisekunden).
func tick(delta_ms: float) -> void:
	cooldown.tick(delta_ms)


## Erzeugt einen Feuerball an `origin` (Stabspitze) mit fester Flugrichtung `direction_rad`. Der
## Schaden wird jetzt aus den Charakterwerten gewürfelt (genau ein Wurf).
func launch(
	origin: Vector2, direction_rad: float, stats: FireballCombatStats, rng: RandomNumberGenerator
) -> FireballFlight:
	var rolled_damage := FireballDamage.roll_fireball_damage(stats, rng)
	return FireballFlight.launch(origin, direction_rad, _config.projectile_speed, rolled_damage)
