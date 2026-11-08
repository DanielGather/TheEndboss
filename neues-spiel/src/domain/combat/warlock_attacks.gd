class_name WarlockAttacks
extends RefCounted
## Die drei Angriffe des Warlock (PRD Warlock-Mechaniken): Arkankugel, Feuerwand und Strahlenkreuz,
## jeder in seiner eigenen Klasse mit eigenem Takt. Das Bündel gehört dem Koordinator
## (`WarlockBossState`), der ihre Reihenfolge und ihre Sperren regelt; die Szene liest daraus, was
## sie zeigt (nur lesen; den Takt führt allein `WarlockBossState.advance`).

var orbs: ArcaneOrbAbility
var wall: SweepWallAbility
## Die zweite Wand der Wut: dieselbe Config, startet nie von selbst, sondern nur auf Wunsch
## (`request_cast_from`) und kann zugleich mit der ersten unterwegs sein.
var wall_second: SweepWallAbility
var beams: RotatingBeamsAbility


static func create(gameplay: WarlockGameplayConfig) -> WarlockAttacks:
	var attacks := WarlockAttacks.new()
	attacks.orbs = ArcaneOrbAbility.create(gameplay.arcane_orb)
	attacks.wall = SweepWallAbility.create(gameplay.sweep_wall)
	attacks.wall_second = SweepWallAbility.create(gameplay.sweep_wall)
	attacks.beams = RotatingBeamsAbility.create(gameplay.rotating_beams)
	return attacks
