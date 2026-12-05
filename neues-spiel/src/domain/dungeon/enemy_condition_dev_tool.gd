class_name EnemyConditionDevTool
extends RefCounted
## Dev-Schalter (nur im Debug-Build, PRD Elemente und Zustände 9): legt einen Zustand auf alle
## lebenden Gegner ohne Treffer (nur der Brand macht danach seine Takte), damit sich jeder Zustand
## ohne Wechsel-Rune ansehen lässt. Die Regeln kommen aus der `StatusEffectConfig` (ohne
## Zustandsstärke), die Stärke aus der `DungeonDevConfig`. Reine Funktion (Regel 5).

## Die Zustände zur Wahl, in der Reihenfolge von `DungeonDevConfig.condition_names`.
enum Condition { BURN, CHILL, FREEZE, SHOCK }

## Das Element je Zustand.
const ELEMENTS: Dictionary[Condition, Element.Kind] = {
	Condition.BURN: Element.Kind.FIRE,
	Condition.CHILL: Element.Kind.FROST,
	Condition.FREEZE: Element.Kind.FROST,
	Condition.SHOCK: Element.Kind.LIGHTNING,
}
## Einfrieren füllt etwas mehr als die volle Kälte, damit keine Rundung darunter bleibt.
const FREEZE_MARGIN: float = 1.01


## Legt `condition` auf jeden lebenden Gegner aus `enemies`; gibt zurück, auf wie viele. Ein
## eingefrorener oder gerade aufgetauter Gegner nimmt wie sonst keine Kälte an.
static func apply_to_all(
	enemies: Array[DungeonEnemy],
	condition: Condition,
	rules: StatusEffectConfig,
	dev_config: DungeonDevConfig
) -> int:
	var status := StatusParams.for_element(rules, ELEMENTS[condition], 0.0)
	var count := 0
	for enemy in enemies:
		if enemy.is_dying():
			continue
		var max_hp := enemy.get_def().hp
		var damage := _damage_for(condition, max_hp, status, dev_config)
		enemy.conditions.apply(status, damage, &"", max_hp, enemy.elite != null)
		count += 1
	return count


## Der Schaden, aus dem der Zustand rechnet: Brand aus einem Treffer über
## `dev_condition_burn_hit_percent` des Lebens, Kälte genau `dev_condition_chill`, Einfrieren die
## volle Kälte; Schock braucht keinen.
static func _damage_for(
	condition: Condition, max_hp: float, status: StatusParams, dev_config: DungeonDevConfig
) -> float:
	match condition:
		Condition.BURN:
			return max_hp * dev_config.dev_condition_burn_hit_percent / 100.0
		Condition.CHILL:
			return max_hp * dev_config.dev_condition_chill / status.chill_buildup_factor
		Condition.FREEZE:
			return max_hp * EnemyChill.MAX_CHILL / status.chill_buildup_factor * FREEZE_MARGIN
	return 0.0
