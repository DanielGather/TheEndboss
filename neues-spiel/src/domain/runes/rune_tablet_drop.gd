class_name RuneTabletDrop
extends RefCounted
## Die Runentafel aus einer Truhe (PRD Zauber, Auslöser, Runenwörter 6.2): Nur eine Gold-Truhe hat
## mit `RuneTabletConfig.gold_chest_chance` eine, und nur solange der Spieler ein Wort noch nicht
## kennt (danach wäre sie nutzlos). Jeder Aufruf verbraucht genau einen Zufallswert, damit die
## Würfe danach nicht davon abhängen. Reine Funktion (Regel 5).


## Hat eine Truhe dieser Stufe eine Tafel?
static func rolls_chest(
	tier: ChestTier.Tier,
	tablet: RuneTabletConfig,
	has_unknown_word: bool,
	rng: RandomNumberGenerator
) -> bool:
	var roll := rng.randf()
	if tablet == null or not has_unknown_word or tier != ChestTier.Tier.GOLD:
		return false
	return roll < tablet.gold_chest_chance
