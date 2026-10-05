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

@export_group("Regeneration")
## Wirkt `hp_regen` aus den Charakterwerten auch im Boss-Kampf? Referenzwert
## (hpRegenEnabledInBossFight): true.
@export var hp_regen_enabled_in_boss_fight: bool = true

@export_group("Lebensleiste")
## Die Leiste, die über der Spielfigur schwebt.
@export var health_bar: HealthBarConfig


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
	if health_bar == null:
		problems.append("health_bar fehlt.")
	else:
		for problem in health_bar.validate():
			problems.append("health_bar: %s" % problem)
	return problems
