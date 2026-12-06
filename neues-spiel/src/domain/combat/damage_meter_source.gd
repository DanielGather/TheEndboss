class_name DamageMeterSource
extends RefCounted
## Wem ein Treffer im Damage-Meter gehört (PRD Damage-Meter A1): `owner_id` ist die Zeile (ein
## Start-Zauber, eine Karten-Fähigkeit oder eine eigenständige Quelle wie ein Relikt), `part_id`
## die Unterzeile (wie der Schaden entstand: Direkttreffer, Brand, Splitter, …). Nur für die
## Statistik: Spielmechanik (Kills je Talentbaum, Auslöser, Kunstwerke) liest weiter
## `AbilityHit.source_ability_id`, nie dieses Feld. Nach `create` nie verändert; ein Treffer ohne
## Quelle trägt `null` und zählt als „Sonstiges“ (`OWNER_OTHER`). Alle IDs stehen hier, die
## Zuordnung jeder Trefferstelle in Anhang A des PRD.

# Zeilen: die Start-Zauber, dieselben Werte wie `AbilityHit.SOURCE_*` (Talentbaum,
# Fertigkeits-Rune).
const OWNER_FIREBALL: StringName = &"fireball"
const OWNER_CHAIN_LIGHTNING: StringName = &"chain_lightning"
const OWNER_PULSE: StringName = &"pulse"
const OWNER_FROST_LANCE: StringName = &"frost_lance"
const OWNER_EMBER_BEAM: StringName = &"ember_beam"
const OWNER_EMBER_SPIRITS: StringName = &"ember_spirits"
const OWNER_RUNE_MINE: StringName = &"rune_mine"
# Zeilen: die Karten-Fähigkeiten (der Name ihres `DungeonAbility.Id` in Kleinbuchstaben).
const OWNER_FIREWAVE: StringName = &"firewave"
const OWNER_FLAME_CLOAK: StringName = &"flame_cloak"
const OWNER_METEOR_SHOWER: StringName = &"meteor_shower"
const OWNER_FIRESTORM: StringName = &"firestorm"
const OWNER_EMBER_QUAKE: StringName = &"ember_quake"
const OWNER_WORLD_BLAZE: StringName = &"world_blaze"
# Zeilen: eigenständige Quellen (Regel 2 in A1), Karten mit eigenem Verhalten, Relikte, Kunstwerke,
# Runen und Regeln der Figur. Wo der Code schon eine Quelle hat, derselbe Wert.
const OWNER_SPARK_SOULS: StringName = &"spark_souls"
const OWNER_PHOENIX_ASH: StringName = &"phoenix_ash"
const OWNER_VULCAN_HEART: StringName = &"vulcan_heart"
const OWNER_ASH_CROWN: StringName = &"ash_crown"
const OWNER_EMBER_ORBIT: StringName = &"artwork_ember_orbit"
const OWNER_RETALIATION_RING: StringName = &"artwork_retaliation_ring"
const OWNER_EMBER_LEAP: StringName = &"artwork_ember_leap"
const OWNER_PHASE_EMBER: StringName = &"artwork_phase_ember"
const OWNER_FIRE_NOVA: StringName = &"artwork_fire_nova"
const OWNER_PHOENIX_FEATHER: StringName = &"artwork_phoenix_feather"
const OWNER_DEATH_SPARK: StringName = &"death_spark"
const OWNER_STORM_CELL: StringName = &"storm_cell"
const OWNER_FIRE_DEATH: StringName = &"rule_fire_death"
const OWNER_SHATTER_RAIN: StringName = &"rule_shatter_rain"
## Was keiner Regel entspricht (und jeder Treffer ohne Quelle); im normalen Spiel 0.
const OWNER_OTHER: StringName = &"other"

# Teile (Unterzeilen). Allgemein:
const PART_DIRECT: StringName = &"direct"
const PART_SPLASH: StringName = &"splash"
const PART_BURN: StringName = &"burn"
const PART_IMPACT: StringName = &"impact"
const PART_REVERB: StringName = &"reverb"
const PART_THUNDER_STRIKE: StringName = &"thunder_strike"
const PART_IMPRINT: StringName = &"imprint"
const PART_EXECUTE: StringName = &"execute"
const PART_GROUND: StringName = &"ground"
const PART_DELAYED_BLAST: StringName = &"delayed_blast"
const PART_CHAIN: StringName = &"chain"
# Feuerball:
const PART_SHARD: StringName = &"shard"
const PART_PUDDLE: StringName = &"puddle"
const PART_AFTERGLOW: StringName = &"afterglow"
# Frostlanze:
const PART_SHATTER: StringName = &"shatter"
const PART_STEAM: StringName = &"steam"
const PART_ICE_WALL: StringName = &"ice_wall"
# Kettenblitz:
const PART_TWITCH: StringName = &"twitch"
const PART_BALL_LIGHTNING: StringName = &"ball_lightning"
const PART_THUNDER: StringName = &"thunder"
const PART_CHAIN_REACTION: StringName = &"chain_reaction"
# Pulsschlag:
const PART_IMPLOSION: StringName = &"implosion"
const PART_THORN_PULSE: StringName = &"thorn_pulse"
# Glutstrahl:
const PART_SIDE_BEAM: StringName = &"side_beam"
const PART_GRAZE: StringName = &"graze"
const PART_OUTBURST: StringName = &"outburst"
# Glutgeister:
const PART_TRAIL: StringName = &"trail"
const PART_ORB: StringName = &"orb"
const PART_INHERIT: StringName = &"inherit"
const PART_BURST: StringName = &"burst"
# Karten-Fähigkeiten:
const PART_ECHO: StringName = &"echo"
const PART_CORPSE_EXPLOSION: StringName = &"corpse_explosion"
const PART_EMBER_ARMOR: StringName = &"ember_armor"
const PART_CRATER: StringName = &"crater"
const PART_VORTEX: StringName = &"vortex"
const PART_PULSE: StringName = &"pulse"
const PART_METEOR: StringName = &"meteor"
const PART_RING: StringName = &"ring"
# Kunstwerke:
const PART_EXPLOSION: StringName = &"explosion"

## Alle Zeilen, in der Reihenfolge oben (die Config braucht für jede einen Namen).
const ALL_OWNERS: Array[StringName] = [
	OWNER_FIREBALL,
	OWNER_CHAIN_LIGHTNING,
	OWNER_PULSE,
	OWNER_FROST_LANCE,
	OWNER_EMBER_BEAM,
	OWNER_EMBER_SPIRITS,
	OWNER_RUNE_MINE,
	OWNER_FIREWAVE,
	OWNER_FLAME_CLOAK,
	OWNER_METEOR_SHOWER,
	OWNER_FIRESTORM,
	OWNER_EMBER_QUAKE,
	OWNER_WORLD_BLAZE,
	OWNER_SPARK_SOULS,
	OWNER_PHOENIX_ASH,
	OWNER_VULCAN_HEART,
	OWNER_ASH_CROWN,
	OWNER_EMBER_ORBIT,
	OWNER_RETALIATION_RING,
	OWNER_EMBER_LEAP,
	OWNER_PHASE_EMBER,
	OWNER_FIRE_NOVA,
	OWNER_PHOENIX_FEATHER,
	OWNER_DEATH_SPARK,
	OWNER_STORM_CELL,
	OWNER_FIRE_DEATH,
	OWNER_SHATTER_RAIN,
	OWNER_OTHER,
]
## Alle Teile, in der Reihenfolge oben (die Config braucht für jeden einen Namen).
const ALL_PARTS: Array[StringName] = [
	PART_DIRECT,
	PART_SPLASH,
	PART_BURN,
	PART_IMPACT,
	PART_REVERB,
	PART_THUNDER_STRIKE,
	PART_IMPRINT,
	PART_EXECUTE,
	PART_GROUND,
	PART_DELAYED_BLAST,
	PART_CHAIN,
	PART_SHARD,
	PART_PUDDLE,
	PART_AFTERGLOW,
	PART_SHATTER,
	PART_STEAM,
	PART_ICE_WALL,
	PART_TWITCH,
	PART_BALL_LIGHTNING,
	PART_THUNDER,
	PART_CHAIN_REACTION,
	PART_IMPLOSION,
	PART_THORN_PULSE,
	PART_SIDE_BEAM,
	PART_GRAZE,
	PART_OUTBURST,
	PART_TRAIL,
	PART_ORB,
	PART_INHERIT,
	PART_BURST,
	PART_ECHO,
	PART_CORPSE_EXPLOSION,
	PART_EMBER_ARMOR,
	PART_CRATER,
	PART_VORTEX,
	PART_PULSE,
	PART_METEOR,
	PART_RING,
	PART_EXPLOSION,
]

## Die Zeile.
var owner_id: StringName
## Die Unterzeile.
var part_id: StringName


## Die Quelle mit Zeile `source_owner_id` und Teil `source_part_id`; `null` bei einer leeren ID
## (ein Fehler des Aufrufers: Alle IDs sind Konstanten dieser Klasse). Der Treffer zählt dann als
## „Sonstiges“, statt das Spiel anzuhalten.
static func create(source_owner_id: StringName, source_part_id: StringName) -> DamageMeterSource:
	if source_owner_id.is_empty() or source_part_id.is_empty():
		return null
	var source := DamageMeterSource.new()
	source.owner_id = source_owner_id
	source.part_id = source_part_id
	return source


## Die Zeile einer Fähigkeit des Dungeons (Start-Zauber oder Karten-Fähigkeit): der Name ihres
## Enum-Werts in Kleinbuchstaben, z. B. `FLAME_CLOAK` → `&"flame_cloak"`.
static func owner_of_ability(ability_id: DungeonAbility.Id) -> StringName:
	return StringName(DungeonAbility.get_key_name(ability_id).to_lower())


## Die Quelle eines ausgelösten Treffers (PRD A1, Regel 1): die Zeile des Auslösers `trigger` mit
## dem Teil `part_id` (Widerhall, Aufprall, Zersplittern, …); `null`, wenn der Auslöser keine hat.
static func part_of(trigger: DamageMeterSource, part_id: StringName) -> DamageMeterSource:
	return trigger.with_part(part_id) if trigger != null else null


## Dieselbe Zeile mit einem anderen Teil, z. B. die Brand-Takte eines Treffers (`PART_BURN`).
func with_part(new_part_id: StringName) -> DamageMeterSource:
	return DamageMeterSource.create(owner_id, new_part_id)
