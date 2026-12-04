class_name PlayerCombatConfig
extends Resource
## Die Zahlen des Spielers in der Boss-Arena, die nicht aus den Charakterwerten kommen
## (PLAYER_CONFIG in player.config.ts). Leben und Tempo stehen nicht hier: Sie kommen aus
## `GameState.get_final_stats()` (Regel 9, `max_hp` und `move_speed`). Der Radius der Hitbox
## steht in der `WizardSpriteConfig` (unabhängig von der Größe der Figur).

@export_group("Kontaktschaden")
## Schaden, wenn der Boss die Spielfigur berührt. Referenzwert (contactDamage): 10.
@export var contact_damage: float = 10.0
## Nach einer Berührung ist die Figur so lange unverwundbar, in Sekunden. Referenzwert
## (contactInvulnerabilitySeconds): 1.
@export var contact_invulnerability_s: float = 1.0

@export_group("Unverwundbarkeit")
## Länge eines Abschnitts beim Flackern der Figur während der Unverwundbarkeit (Millisekunden): In
## jedem zweiten Abschnitt der Restzeit ist sie abgeblendet. In BossGame.ts stand der Wert fest im
## Code (`Math.floor(rest / 100) % 2`): 100.
@export var invulnerability_flicker_period_ms: float = 100.0
## Deckkraft der Figur in den abgeblendeten Abschnitten, 0 bis 1. In BossGame.ts stand der Wert
## fest im Code: 0.4.
@export var invulnerability_flicker_alpha: float = 0.4

@export_group("Regeneration")
## Wirkt `hp_regen` aus den Charakterwerten auch im Boss-Kampf? Referenzwert
## (hpRegenEnabledInBossFight): true.
@export var hp_regen_enabled_in_boss_fight: bool = true

@export_group("Lebensleiste")
## Die Leiste, die über der Spielfigur schwebt.
@export var health_bar: HealthBarConfig
## Die dickere Leiste mit Lebenszahl, die im Boss-Kampf über der Spielfigur schwebt (neu, ohne
## Vorbild in der Referenz); der Dungeon nimmt weiter `health_bar`.
@export var boss_fight_health_bar: HealthBarConfig

@export_group("Barriere")
## Wie sich die Barriere der Figur auflädt (PRD Barriere, Schwarzglut und Verderben 4.1), im Dungeon
## und im Boss-Kampf; ihre Größe kommt aus dem Charakterwert `barrier`.
@export var barrier: BarrierConfig


## Prüft sich selbst (Regel 8). Leere Liste = gültig.
func validate() -> Array[String]:
	var problems: Array[String] = []
	if not is_finite(contact_damage) or contact_damage < 0.0:
		problems.append(
			"contact_damage muss endlich und mindestens 0 sein (ist %s)." % contact_damage
		)
	if not is_finite(contact_invulnerability_s) or contact_invulnerability_s < 0.0:
		problems.append(
			(
				"contact_invulnerability_s muss endlich und mindestens 0 sein (ist %s)."
				% contact_invulnerability_s
			)
		)
	if not is_finite(invulnerability_flicker_period_ms) or invulnerability_flicker_period_ms <= 0.0:
		problems.append(
			(
				"invulnerability_flicker_period_ms muss endlich und größer als 0 sein (ist %s)."
				% invulnerability_flicker_period_ms
			)
		)
	if (
		is_nan(invulnerability_flicker_alpha)
		or invulnerability_flicker_alpha < 0.0
		or invulnerability_flicker_alpha > 1.0
	):
		problems.append(
			(
				"invulnerability_flicker_alpha muss zwischen 0 und 1 liegen (ist %s)."
				% invulnerability_flicker_alpha
			)
		)
	if health_bar == null:
		problems.append("health_bar fehlt.")
	else:
		for problem in health_bar.validate():
			problems.append("health_bar: %s" % problem)
	if boss_fight_health_bar == null:
		problems.append("boss_fight_health_bar fehlt.")
	else:
		for problem in boss_fight_health_bar.validate():
			problems.append("boss_fight_health_bar: %s" % problem)
	if barrier == null:
		problems.append("barrier fehlt.")
	else:
		for problem in barrier.validate():
			problems.append("barrier: %s" % problem)
	return problems
