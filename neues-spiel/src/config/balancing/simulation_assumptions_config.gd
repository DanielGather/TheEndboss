class_name SimulationAssumptionsConfig
extends Resource
## Die Annahmen der Balancing-Simulation (PRD Balancing-Simulation 2.2 und 3): wie viele Kämpfe je
## Zelle, in welchem Zeitschritt, wie lange höchstens, und wie oft ein durchschnittlicher Spieler
## jeder Mechanik ausweicht. Nur für das Dev-Werkzeug, im Spiel wirkt nichts davon. Eine Instanz in
## `GameContent.simulation`.
##
## Startwerte der Ausweich-Chancen (Daniel, 18.11.2026): „Ausweichen kann man immer alles, aber
## wahrscheinlich sind so ca. 65–75 %.“ Jede Mechanik startet deshalb mit 70 % (Mitte) und wird
## später einzeln gegen das echte Spielgefühl kalibriert (PRD Etappe 8).

## Das Feld der Ausweich-Chance je Mechanik. Eine neue Mechanik braucht hier einen Eintrag (der
## Test der echten Annahmen prüft jede).
const _DODGE_PROPERTIES: Dictionary[CombatMechanic.Kind, String] = {
	CombatMechanic.Kind.CONTACT: "contact_dodge_chance",
	CombatMechanic.Kind.ARCANE_ORB: "arcane_orb_dodge_chance",
	CombatMechanic.Kind.FIRE_WALL: "fire_wall_dodge_chance",
	CombatMechanic.Kind.ROTATING_BEAMS: "rotating_beams_dodge_chance",
	CombatMechanic.Kind.BONE_SPEAR: "bone_spear_dodge_chance",
	CombatMechanic.Kind.GRAVE_FIELD: "grave_field_dodge_chance",
	CombatMechanic.Kind.BONE_CAGE: "bone_cage_dodge_chance",
	CombatMechanic.Kind.SOUL_FLOOD: "soul_flood_dodge_chance",
	CombatMechanic.Kind.ANCHOR_BOLT: "anchor_bolt_dodge_chance",
	CombatMechanic.Kind.ENEMY_MELEE: "enemy_melee_dodge_chance",
	CombatMechanic.Kind.ENEMY_ARROW: "enemy_arrow_dodge_chance",
	CombatMechanic.Kind.ENEMY_LASER: "enemy_laser_dodge_chance",
	CombatMechanic.Kind.SLIME_GLOB: "slime_glob_dodge_chance",
	CombatMechanic.Kind.SLIME_PUDDLE: "slime_puddle_dodge_chance",
	CombatMechanic.Kind.DEATH_EXPLOSION: "death_explosion_dodge_chance",
	CombatMechanic.Kind.DK_CHARGE: "dk_charge_dodge_chance",
	CombatMechanic.Kind.DEATH_GRIP: "death_grip_dodge_chance",
	CombatMechanic.Kind.FROST_NOVA: "frost_nova_dodge_chance",
	CombatMechanic.Kind.FROST_BOLT: "frost_bolt_dodge_chance",
	CombatMechanic.Kind.ARCHIVIST_BOLT: "archivist_bolt_dodge_chance",
	CombatMechanic.Kind.RUNE_WAVE: "rune_wave_dodge_chance",
	CombatMechanic.Kind.MIRROR_REFLECT: "mirror_reflect_dodge_chance",
	CombatMechanic.Kind.SEAL_BACKLASH: "seal_backlash_dodge_chance",
	CombatMechanic.Kind.SIGIL_COLLAPSE: "sigil_collapse_dodge_chance",
	CombatMechanic.Kind.FLOOR_FALL: "floor_fall_dodge_chance",
	CombatMechanic.Kind.CORRIDOR_PAGES: "corridor_pages_dodge_chance",
	CombatMechanic.Kind.CORRIDOR_VOID: "corridor_void_dodge_chance",
	CombatMechanic.Kind.MAZE_BEAM: "maze_beam_dodge_chance",
}

@export_group("Durchläufe")
## Simulierte Kämpfe je Boss-Zelle der Tabelle (mindestens 1). Startwert 500 (Daniel,
## 18.11.2026): Kompromiss aus Genauigkeit und Rechenzeit.
@export var runs_per_cell: int = 500
## Simulierte Läufe je Dungeon-Zelle (mindestens 1). Startwert 20 (Daniel, 19.11.2026): Ein Lauf
## durch die Krypta dauert mit hunderten Gegnern viele Sekunden Rechenzeit, 500 wären Stunden.
@export var dungeon_runs_per_cell: int = 20
## Fester Zeitschritt eines simulierten Kampfs in ms (größer als 0). Beispiel: 50.
@export var time_step_ms: float = 50.0
## Kampfzeit in Sekunden, nach der ein Durchlauf als Niederlage zählt (größer als 0), damit nie ein
## Kampf oder Dungeon-Lauf endlos läuft. Beispiel: 600 = 10 Minuten.
@export var time_limit_s: float = 600.0

@export_group("Runen-Aufbauten")
## So weit darf der stärkste Runen-Aufbau einer Figur im simulierten Dungeon-Lauf über dem Mittel
## aller sinnvollen Aufbauten liegen (Anteil, mindestens 0; PRD Stäbe/Runen/Passivbaum 9.5).
## Startwert 0,25 = 25 %. Gemessen mit `tools/measure_runes.gd` (Filter "Aufbau").
@export var rune_build_max_above_mean: float = 0.25

@export_group("Bewegung (Daniel, 19.11.2026: „Die Figur soll sich bewegen“)")
## Gegner näher als das treiben die Figur im Dungeon vor sich her (Pixel, größer als 0): Sie läuft
## weg, je näher einer ist, desto entschiedener. Ein Skelett läuft 240 px/s, die Figur 400 px/s;
## Schützen und Magier halten 700 bis 850 px Abstand und zählen so nicht. Startwert 300.
@export var kite_threat_radius_px: float = 300.0
## Wie stark die Figur im Dungeon zur Mitte zurückläuft, je näher sie einer Wand ist (0 = nie, 1 =
## an der Wand so stark wie die Flucht), damit sie nicht in eine Ecke gerät. Startwert 1.
@export var kite_center_pull: float = 1.0

@export_group("Kampf (dieselben Configs wie die Arena)")
## Größe der Arena und Startpositionen von Figur und Boss (wie `boss_arena.tscn`).
@export var arena_config: ArenaConfig
## Kontaktschaden, Unverwundbarkeit danach, Regeneration im Boss-Kampf (wie `boss_arena.tscn`).
@export var player_combat_config: PlayerCombatConfig
## Blink: Abklingzeit, Weite, Unverwundbarkeit (wie `boss_arena.tscn`).
@export var blink_config: BlinkConfig
## Feuerball: Tempo, Basis-Abklingzeit, Trefferradius, Rand (wie `fireball_weapon.tscn` und
## `dungeon_fireball.tscn`).
@export var fireball_config: FireballConfig
## Hitbox, Stabspitze und Blickrichtung der Figur (wie `player_character.tscn`, in der Arena und im
## Dungeon).
@export var wizard_config: WizardSpriteConfig

@export_group("Warlock (dieselben Configs wie warlock_boss.tscn)")
## Leben, Phasen und Angriffe des Warlocks.
@export var warlock_gameplay: WarlockGameplayConfig
## Hitbox und Zeiten der Animation des Warlocks.
@export var warlock_visual: WarlockVisualConfig

@export_group("Deathknight (dieselbe Config wie deathknight_boss.tscn)")
## Leben, Schild und Flächenzauber des Deathknight.
@export var deathknight_config: DeathknightConfig

@export_group("Seelenhirte (dieselben Configs wie soul_shepherd_boss.tscn)")
## Leben, Phasen, Mechaniken und Anpassung an die Figur des Seelenhirten.
@export var soul_shepherd_gameplay: SoulShepherdGameplayConfig
## Hitbox, Wurfpunkt und Zeiten der Animation des Seelenhirten.
@export var soul_shepherd_visual: SoulShepherdVisualConfig

@export_group("Archivar (dieselben Configs wie archivist_boss.tscn)")
## Leben, Phasen und Mechaniken des Archivars.
@export var archivist_gameplay: ArchivistGameplayConfig
## Wurfpunkt und Zeiten der Animation des Archivars.
@export var archivist_visual: ArchivistVisualConfig

@export_group("Ausweichen: alle Bosse")
## Chance, einer Berührung des Bosses oder eines Schildträgers auszuweichen (0 bis 1). Startwert
## 0,7.
@export var contact_dodge_chance: float = 0.7

@export_group("Ausweichen: Warlock")
## Chance, einer Arkankugel auszuweichen (0 bis 1). Startwert 0,7.
@export var arcane_orb_dodge_chance: float = 0.7
## Chance, die Feuerwand zu überstehen (0 bis 1). Startwert 0,7.
@export var fire_wall_dodge_chance: float = 0.7
## Chance, einem Strahl des Strahlenkreuzes auszuweichen (0 bis 1). Startwert 0,7.
@export var rotating_beams_dodge_chance: float = 0.7

@export_group("Ausweichen: Seelenhirte")
## Chance, einem Knochenspeer auszuweichen (0 bis 1). Startwert 0,7.
@export var bone_spear_dodge_chance: float = 0.7
## Chance, ein Grabfeld rechtzeitig zu verlassen (0 bis 1). Startwert 0,7.
@export var grave_field_dodge_chance: float = 0.7
## Chance, dem Einschlag des Knochengefängnisses zu entkommen (0 bis 1). Startwert 0,7.
@export var bone_cage_dodge_chance: float = 0.7
## Chance, der Seelenflut auszuweichen (0 bis 1). Startwert 0,7.
@export var soul_flood_dodge_chance: float = 0.7
## Chance, einem Seelenblitz eines Ankers auszuweichen (0 bis 1). Startwert 0,7.
@export var anchor_bolt_dodge_chance: float = 0.7

@export_group("Ausweichen: Deathknight")
## Chance, dem Sturmangriff zur Seite auszuweichen (0 bis 1). Startwert 0,7.
@export var dk_charge_dodge_chance: float = 0.7
## Chance, sich aus der Kette des Todesgriffs zu blinken, sobald sie hängt (0 bis 1; sonst muss die
## Figur das Kettenglied zerstören).
## Startwert 0,7.
@export var death_grip_dodge_chance: float = 0.7
## Chance, rechtzeitig aus dem Kreis der Frostnova zu laufen (0 bis 1). Startwert 0,7.
@export var frost_nova_dodge_chance: float = 0.7
## Chance, einem Frostblitz im Eis der Frostnova auszuweichen (0 bis 1). Startwert 0,7.
@export var frost_bolt_dodge_chance: float = 0.7

@export_group("Ausweichen: Archivar")
## Chance, einem Runengeschoss auszuweichen (0 bis 1). Startwert 0,7.
@export var archivist_bolt_dodge_chance: float = 0.7
## Chance, bei einer Welle der Runenfolge richtig zu stehen (0 bis 1). Startwert 0,93.
@export var rune_wave_dodge_chance: float = 0.93
## Chance, nicht ins Spiegelschild zu schießen (0 bis 1). Startwert 0,9.
@export var mirror_reflect_dodge_chance: float = 0.9
## Chance, ein Siegel in der richtigen Reihenfolge zu treffen (0 bis 1). Startwert 0,95.
@export var seal_backlash_dodge_chance: float = 0.95
## Chance, sich das Zeichen gemerkt zu haben (0 bis 1). Startwert 0,95.
@export var sigil_collapse_dodge_chance: float = 0.95
## Chance, einem Arena-Schlag ohne Sturz zu entgehen (0 bis 1). Startwert 0,9.
@export var floor_fall_dodge_chance: float = 0.9
## Chance, einem Muster im Flucht-Korridor auszuweichen (0 bis 1). Startwert 0,75.
@export var corridor_pages_dodge_chance: float = 0.75
## Chance, der Leere im Flucht-Korridor zu entkommen (0 bis 1). Startwert 0,98.
@export var corridor_void_dodge_chance: float = 0.98
## Chance, dem Suchstrahl im Labyrinth auszuweichen (0 bis 1). Startwert 0,8.
@export var maze_beam_dodge_chance: float = 0.8
## Chance, rechtzeitig aus dem Labyrinth zu finden (0 bis 1). Startwert 0,95.
@export var maze_escape_chance: float = 0.95

@export_group("Ausweichen: Dungeon")
## Chance, dem Schlag eines Nahkämpfers auszuweichen (0 bis 1). Startwert 0,7.
@export var enemy_melee_dodge_chance: float = 0.7
## Chance, einem Pfeil eines Schützen auszuweichen (0 bis 1). Startwert 0,7.
@export var enemy_arrow_dodge_chance: float = 0.7
## Chance, dem Strahl eines Magiers auszuweichen (0 bis 1; ausgewichen gibt es auch keinen
## Geisterbrand). Startwert 0,7.
@export var enemy_laser_dodge_chance: float = 0.7
## Chance, dem Schleimklumpen eines Spuckers auszuweichen (0 bis 1). Startwert 0,7.
@export var slime_glob_dodge_chance: float = 0.7
## Chance, einem Takt der Giftpfütze eines Spuckers zu entgehen (0 bis 1). Startwert 0,7.
@export var slime_puddle_dodge_chance: float = 0.7
## Chance, der Explosion eines sterbenden Elite auszuweichen (0 bis 1). Startwert 0,7.
@export var death_explosion_dodge_chance: float = 0.7


## Prüft sich selbst (Regel 8). Leere Liste = gültig.
func validate() -> Array[String]:
	var problems: Array[String] = []
	if runs_per_cell < 1:
		problems.append("runs_per_cell muss mindestens 1 sein (ist %d)." % runs_per_cell)
	if dungeon_runs_per_cell < 1:
		problems.append(
			"dungeon_runs_per_cell muss mindestens 1 sein (ist %d)." % dungeon_runs_per_cell
		)
	problems.append_array(ConfigChecks.find_positive_problems("time_step_ms", time_step_ms))
	problems.append_array(ConfigChecks.find_positive_problems("time_limit_s", time_limit_s))
	problems.append_array(
		ConfigChecks.find_positive_problems("kite_threat_radius_px", kite_threat_radius_px)
	)
	problems.append_array(
		ConfigChecks.find_non_negative_problems("kite_center_pull", kite_center_pull)
	)
	for config_name: String in [
		"arena_config",
		"player_combat_config",
		"blink_config",
		"fireball_config",
		"wizard_config",
		"warlock_gameplay",
		"warlock_visual",
		"deathknight_config",
		"soul_shepherd_gameplay",
		"soul_shepherd_visual",
		"archivist_gameplay",
		"archivist_visual",
	]:
		if get(config_name) == null:
			problems.append("%s fehlt." % config_name)
	problems.append_array(
		ConfigChecks.find_range_problems("maze_escape_chance", maze_escape_chance, 0.0, 1.0)
	)
	if rune_build_max_above_mean < 0.0:
		problems.append(
			"rune_build_max_above_mean muss mindestens 0 sein (ist %s)." % rune_build_max_above_mean
		)
	for kind: CombatMechanic.Kind in CombatMechanic.Kind.values():
		var property_name := _get_dodge_property(kind)
		problems.append_array(
			ConfigChecks.find_range_problems(property_name, get(property_name), 0.0, 1.0)
		)
	return problems


## So weit liegt der stärkste dieser gemessenen Aufbauten über ihrem Mittel (Anteil; 0 ohne Werte).
func get_build_spread(build_strengths: Array[float]) -> float:
	if build_strengths.is_empty():
		return 0.0
	var total := 0.0
	for strength in build_strengths:
		total += strength
	var mean := total / build_strengths.size()
	return build_strengths.max() / mean - 1.0 if mean > 0.0 else 0.0


## Bleibt der stärkste Aufbau innerhalb von `rune_build_max_above_mean` über dem Mittel?
func is_build_spread_allowed(build_strengths: Array[float]) -> bool:
	return get_build_spread(build_strengths) <= rune_build_max_above_mean


## Die Chance, dieser Mechanik auszuweichen (0 bis 1).
func get_dodge_chance(kind: CombatMechanic.Kind) -> float:
	return get(_get_dodge_property(kind))


func _get_dodge_property(kind: CombatMechanic.Kind) -> String:
	assert(_DODGE_PROPERTIES.has(kind), "Mechanik ohne Ausweich-Chance: %d" % kind)
	return _DODGE_PROPERTIES[kind]
