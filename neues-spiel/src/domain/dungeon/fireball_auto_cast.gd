class_name FireballAutoCast
extends RefCounted
## Auto-Zielen und Auto-Feuer des Feuerballs im Dungeon (`update` in AbilityController.ts in
## TheIdle, PRD 5.4): Ziel ist der nächste Gegner in Reichweite (`Targeting.find_nearest_target`),
## ohne Ziel gibt es keinen Leerschuss. Die Abklingzeit läuft mit Ziel immer, ohne Ziel nur mit
## `CONTINUE` (`cooldownWhileNoTarget`), und startet beim Schussbefehl mit `cooldown_ms` der
## effektiven Werte (die Cast-Animation gibt den Feuerball später frei). Zustand eines Laufs.

var cooldown: AbilityCooldown = AbilityCooldown.new()
## Der Schussrhythmus (gleichmäßig oder die Salve eines Stabs, aus den effektiven Werten).
var pattern: CastPattern = CastPattern.new()


## Ein Schritt (das gedeckelte Delta in Millisekunden) von der Figur `origin` aus. Gibt das Ziel
## zurück, auf das jetzt geschossen wird, oder `null`.
func advance(
	delta_ms: float,
	origin: Vector2,
	enemies: Array[TargetCandidate],
	stats: EffectiveAbilityStats,
	while_no_target: DungeonConfig.NoTargetCooldown
) -> TargetCandidate:
	var target := Targeting.find_nearest_target(origin, enemies, stats.range_px)
	if target != null or while_no_target == DungeonConfig.NoTargetCooldown.CONTINUE:
		cooldown.tick(delta_ms)
	if target == null or not cooldown.is_ready():
		return null
	cooldown.start_ms(
		pattern.next_cooldown_ms(stats.cooldown_ms, stats.volley_shots, stats.volley_interval_ms)
	)
	return target
