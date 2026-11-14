class_name MilestoneCalc
extends RefCounted
## Die Regeln der Meilensteine (PRD Account-Meilensteine 4.2) als reine Funktionen: welche
## Meilensteine erreicht sind, wie viele Punkte es dafür gibt, wie viele noch frei sind und wie weit
## der nächste ist. Ein Meilenstein ist erreicht, sobald die Gesamt-Kills seine Schwelle erreichen
## (genau auf der Schwelle zählt er).


## Wie viele Meilensteine bei diesen Gesamt-Kills erreicht sind (die Liste ist aufsteigend).
static func reached_count(total_kills: int, config: MilestoneConfig) -> int:
	var reached := 0
	for milestone in config.milestones:
		if total_kills < milestone.required_kills:
			break
		reached += 1
	return reached


## Summe der Punkte aller erreichten Meilensteine.
static func points_earned(total_kills: int, config: MilestoneConfig) -> int:
	var points := 0
	for index in reached_count(total_kills, config):
		points += config.milestones[index].points_awarded
	return points


## Noch nicht verteilte Punkte: verdient minus verteilt. Nie negativ (hat eine Änderung der Config
## Punkte weggenommen, stehen 0 frei; die verteilten bleiben, bis der Spieler sie zurücknimmt).
static func get_available_points(state: MetaProgressionState, config: MilestoneConfig) -> int:
	return maxi(0, points_earned(state.total_kill_count, config) - state.get_invested_total())


## Der nächste noch nicht erreichte Meilenstein, oder `null` nach dem letzten.
static func get_next(total_kills: int, config: MilestoneConfig) -> MilestoneDef:
	var reached := reached_count(total_kills, config)
	if reached >= config.milestones.size():
		return null
	return config.milestones[reached]


## Die nächsten bis zu `count` Meilensteine, die noch nicht erreicht sind.
static func get_upcoming(
	total_kills: int, config: MilestoneConfig, count: int
) -> Array[MilestoneDef]:
	var reached := reached_count(total_kills, config)
	var upcoming: Array[MilestoneDef] = []
	for index in range(reached, mini(reached + count, config.milestones.size())):
		upcoming.append(config.milestones[index])
	return upcoming


## Wie weit der Weg vom letzten erreichten (oder 0) zum nächsten Meilenstein ist, 0 bis 1; 1 nach
## dem letzten.
static func get_fraction_to_next(total_kills: int, config: MilestoneConfig) -> float:
	var next := get_next(total_kills, config)
	if next == null:
		return 1.0
	var reached := reached_count(total_kills, config)
	var from_kills := config.milestones[reached - 1].required_kills if reached > 0 else 0
	return clampf(
		float(total_kills - from_kills) / float(next.required_kills - from_kills), 0.0, 1.0
	)
