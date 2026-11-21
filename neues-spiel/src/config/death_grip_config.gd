class_name DeathGripConfig
extends Resource
## Der Todesgriff des Deathknight (PRD Boss2_Deathknight 3.3, neu nach Daniels Probelauf
## 19.11.2026: „eine garantierte Kette … man wird dann langsam zum Boss gezogen und wenn man da
## ankommt, stirbt man. Man muss entweder rausblinken oder die Kette … zerstören.“): Eine Linie
## zielt auf die Figur, dann hängt die Kette an ihr, ausweichen geht nicht. Die Figur wird langsam
## zum Boss gezogen; erreicht sie ihn, ist es tödlich. Blink zerreißt die Kette, Feuerbälle auf ihr
## Glied auch. Der Boss steht, solange er zielt und zieht.
##
## Seit Daniels Wunsch vom 21.11.2026 macht jede hängende Kette Schaden je Sekunde, und in der Wut
## des Sturms (`DeathknightChargeConfig.enrage_hp_ratio`) wird der Griff zur Fessel: 2 bis 3 Ketten
## aus dem Boden halten die Figur an Ort und Stelle, dann stürmt der Boss auf sie. Jede Kette hat
## ihr eigenes Glied; ein Blink zerreißt nur eine.

@export_group("Ablauf")
## Ist der Todesgriff eingeschaltet? Aus: Er greift nie.
@export var enabled: bool = true
## Ab dieser Phase greift er (1 bis 3).
@export var min_phase: int = 2
## Wann der erste Griff kommt, in Sekunden nach dem Beginn der Phase `min_phase`.
@export var first_cast_s: float = 3.0
## Pause vom Ende eines Griffs (zerrissen, zerstört oder angekommen) bis zum nächsten Zielen, in
## Sekunden.
@export var cooldown_s: float = 14.0

@export_group("Kette")
## So lange zielt die Linie, in Sekunden; sie folgt dabei der Figur. Danach hängt die Kette.
@export var aim_s: float = 0.8
## So schnell zieht die Kette die Figur zum Boss, in Einheiten pro Sekunde.
@export var pull_speed: float = 110.0
## So lange dauert der Zug mindestens, in Sekunden: Steht die Figur schon nah am Boss, zieht die
## Kette langsamer, damit immer Zeit zum Blinken oder Schießen bleibt.
@export var min_pull_s: float = 3.0
## So weit kann die gefesselte Figur noch laufen (Spielraum ihrer Mitte um die Stelle, an der die
## Kette sie hält). Kleiner als ihr Radius, damit die Arena sie beim Ziehen mitnimmt.
@export var hold_slack: float = 6.0
## Grundleben des Kettenglieds (ohne Stufe); die Stufe des Kampfs wirkt darauf wie auf den Boss.
@export var chain_hp: float = 40.0
## Radius des Kettenglieds, das Feuerbälle treffen (in der Mitte zwischen Boss und Figur).
@export var chain_hitbox_radius: float = 26.0

@export_group("Schaden")
## Schaden je Sekunde, solange eine Kette an der Figur hängt (auch in der Fessel der Wut); die Stufe
## des Kampfs wirkt darauf wie auf alle Angriffe. 0 = keiner.
@export var damage_per_s: float = 10.0
## Takt dieses Schadens in Sekunden: Er kommt in Stücken von `damage_per_s` × Takt, damit nicht
## jedes Bild ein Treffer ist (Ton, Funkenschild).
@export var damage_tick_s: float = 0.5

@export_group("Fessel in der Wut")
## So viele Ketten halten die Figur in der Wut mindestens (zufällig bis `root_max_chains`).
@export var root_min_chains: int = 2
## So viele Ketten halten sie höchstens.
@export var root_max_chains: int = 3
## So weit von der Figur hängen die Ketten im Boden; die erste auf der Seite, die vom Boss weg
## zeigt, die übrigen gleichmäßig im Kreis. Der Rand der Arena kürzt eine Kette.
@export var root_chain_length: float = 150.0
## Grundleben jedes Glieds der Fessel (ohne Stufe); die Stufe des Kampfs wirkt darauf wie auf den
## Boss. Kleiner als das Glied des Zugs, weil mehrere zu zerschießen sind.
@export var root_chain_hp: float = 8.0
## So lange warnt der Sturm auf die gefesselte Figur, in Sekunden: die Zeit, sich zu befreien und
## zur Seite zu gehen. Tempo, Weite und Schaden sind die des Sturmangriffs.
@export var root_charge_windup_s: float = 2.5

@export_group("Optik")
## Farbe der Linie, die zielt; die Deckkraft wächst beim Zielen von 0 bis zu diesem Alpha.
@export var aim_color: Color = Color(0.55, 0.85, 1.0, 0.7)
## Farbe der Kette.
@export var chain_color: Color = Color(0.75, 0.8, 0.85, 1.0)
## Breite der Kette und der Linie in Arena-Einheiten.
@export var chain_width: float = 5.0
## Farbe des Kettenglieds bei vollem Leben; es wird mit dem Leben durchsichtiger.
@export var link_color: Color = Color(0.85, 0.9, 1.0, 1.0)
## Farbe des Rings um die gefesselte Figur.
@export var bound_color: Color = Color(0.55, 0.85, 1.0, 0.95)
## Radius des Rings um die gefesselte Figur, in Arena-Einheiten.
@export var bound_ring_radius: float = 28.0


## Greift er in dieser Phase?
func is_available_in(phase: BossPhase.Phase) -> bool:
	return enabled and phase >= min_phase


## Prüft sich selbst (Regel 8). Leere Liste = gültig.
func validate() -> Array[String]:
	var problems: Array[String] = []
	if min_phase < 1 or min_phase > 3:
		problems.append("min_phase muss zwischen 1 und 3 liegen (ist %d)." % min_phase)
	if root_min_chains < 1 or root_max_chains < root_min_chains:
		problems.append(
			(
				"root_min_chains muss mindestens 1 und höchstens root_max_chains sein (ist %d, %d)."
				% [root_min_chains, root_max_chains]
			)
		)
	var positive_values: Dictionary[String, float] = {
		"cooldown_s": cooldown_s,
		"aim_s": aim_s,
		"pull_speed": pull_speed,
		"min_pull_s": min_pull_s,
		"chain_hp": chain_hp,
		"chain_hitbox_radius": chain_hitbox_radius,
		"chain_width": chain_width,
		"bound_ring_radius": bound_ring_radius,
		"damage_tick_s": damage_tick_s,
		"root_chain_length": root_chain_length,
		"root_chain_hp": root_chain_hp,
		"root_charge_windup_s": root_charge_windup_s,
	}
	for value_name in positive_values:
		problems.append_array(
			ConfigChecks.find_positive_problems(value_name, positive_values[value_name])
		)
	var non_negative_values: Dictionary[String, float] = {
		"first_cast_s": first_cast_s,
		"hold_slack": hold_slack,
		"damage_per_s": damage_per_s,
	}
	for value_name in non_negative_values:
		problems.append_array(
			ConfigChecks.find_non_negative_problems(value_name, non_negative_values[value_name])
		)
	return problems
