class_name SoundEvent
extends RefCounted
## Die Ereignisse, zu denen das Spiel einen Ton spielen kann. Der Spielcode sagt nur "Ereignis X ist
## passiert"; welche Datei, wie laut und wie oft gleichzeitig, steht in der `AudioConfig`. Ein
## Ereignis ohne Datei ist erlaubt und bleibt still.

## Neue Ereignisse nur am Ende der Liste ergänzen, die `.tres` speichern die Zahl.
enum Id {
	# Oberfläche
	UI_CONFIRM,
	UI_DENY,
	UI_POP,
	UI_INVENTORY_OPEN,
	UI_ITEM_PLACED,
	UI_ITEM_DESTROYED,
	# Herstellen
	CRAFT_DONE,
	## Unbenutzt, seit kein Rezept mehr eine Qualität würfelt (PRD Item-Affixe 5). Beide bleiben,
	## damit die Nummern der folgenden Ereignisse in der `AudioConfig` gleich bleiben.
	CRAFT_QUALITY_HIGH,
	CRAFT_MASTERPIECE_ART,
	## Unbenutzt, seit die Stationen kein Level mehr haben (06.12.2026). Bleibt, damit die Nummern
	## der folgenden Ereignisse in der `AudioConfig` gleich bleiben.
	CRAFT_LEVEL_UP,
	# Spieler
	FIREBALL_CAST,
	BLINK,
	PLAYER_HURT,
	PLAYER_HEALED,
	PLAYER_DEATH,
	PLAYER_REVIVED,
	# Dungeon
	ENEMY_HIT,
	ENEMY_DEATH,
	ELITE_DEATH,
	MAGE_BEAM_CHARGE,
	LEVEL_UP,
	LEGENDARY_CARD,
	RUN_WON,
	LOOT_COLLECTED,
	# Boss
	BOSS_APPEAR,
	BOSS_HIT,
	BOSS_CAST,
	BOSS_ENRAGE,
	BOSS_BEAMS_CHARGE,
	BOSS_WALL_WARNING,
	BOSS_DEFEATED,
	# Seelenhirte
	SOUL_PORTAL,
	SOUL_ARRIVED,
	ANCHOR_DESTROYED,
	CAGE_CLOSED,
	CAGE_BLAST,
	CAST_ALMOST_FULL,
	# Beute (PRD_Beute_Fortschrittskette 10)
	GOBLIN_SPAWN,
	GOBLIN_ESCAPE,
	CHEST_DROP,
	CHEST_COLLECT,
	CHEST_OPEN,
	RARE_DROP,
	# Essenzen (PRD Essenzen 3)
	ESSENCE_MERGED,
	# Gold (PRD Gold 4)
	GOLD_EARNED,
	GOLD_SPENT,
	# Archivar (PRD Boss4_Archivar 13)
	ARCHIVIST_RUNE_LIT,
	ARCHIVIST_RUNE_REVERSE,
	ARCHIVIST_RUNE_WAVE,
	ARCHIVIST_MIRROR_UP,
	ARCHIVIST_MIRROR_REFLECT,
	ARCHIVIST_SIGN_SHOWN,
	ARCHIVIST_CRYSTAL_BROKEN,
	ARCHIVIST_SIGIL_COLLAPSE,
	ARCHIVIST_SEAL_HIT,
	ARCHIVIST_SEAL_BROKEN,
	ARCHIVIST_PLATE_CRACK,
	ARCHIVIST_FALL,
	ARCHIVIST_CORRIDOR_PATTERN,
	ARCHIVIST_MAZE_EXIT,
	ARCHIVIST_LANTERN_LIT,
	ARCHIVIST_ENRAGE_TICK,
	# Elemente und Zustände (PRD Elemente und Zustände 6.5): je Zustand ein Auflege-Ton, je
	# Höhepunkt einer
	CONDITION_BURN,
	CONDITION_CHILL,
	CONDITION_SHOCK,
	ENEMY_FROZEN,
	FREEZE_SHATTER,
	SHOCK_STRIKE,
	BURN_SPREAD,
	# Start-Zauber (PRD Kettenblitz/Pulsschlag 7): je Zauber Wurf, Treffer und Krit, einmal je Wurf
	CHAIN_LIGHTNING_CAST,
	CHAIN_LIGHTNING_HIT,
	CHAIN_LIGHTNING_CRIT,
	PULSE_CAST,
	PULSE_HIT,
	PULSE_CRIT,
	# Barriere (PRD Barriere, Schwarzglut und Verderben 4.3): sie bricht und zerspringt
	BARRIER_BROKEN,
	# Verderben beim Juwelier (PRD Barriere, Schwarzglut und Verderben 6.7): Glut fließt ein, je
	# Ausgang ein Ende, Zerlegen; ein ausgefallener Wurf (Instabil) verpufft
	RUNE_CORRUPTION_START,
	RUNE_CORRUPTION_BONUS,
	RUNE_CORRUPTION_OVERLOAD,
	RUNE_CORRUPTION_TRANSFORM,
	RUNE_CORRUPTION_NOTHING,
	RUNE_CORRUPTION_SHATTER,
	RUNE_DISMANTLED,
	CAST_FIZZLED,
	# Zauber aus PRD Zauber, Auslöser, Runenwörter 4.10 (Etappe 5): je Zauber Wurf und Höhepunkt
	FROST_LANCE_CAST,
	FROST_LANCE_SHATTER,
	EMBER_BEAM_IGNITE,
	EMBER_BEAM_WHITE_HOT,
	EMBER_SPIRITS_STRIKE,
	EMBER_SPIRIT_REFORM,
	EMBER_SPIRITS_BURST,
	RUNE_MINE_LAID,
	RUNE_MINE_ARMED,
	RUNE_MINE_BLAST,
	# Runenwörter (PRD Zauber, Auslöser, Runenwörter 6.4, Etappe 15): ein Wort wird entdeckt
	RUNE_WORD_DISCOVERED,
	# Werkbank der Schmiede (PRD Item-Umschmieden 7, Etappe 4): Affixe neu gewürfelt, ein hohes
	# Tier erscheint, ein Sockel kommt dazu, die Qualität steigt oder fällt
	REFORGE_REROLL,
	REFORGE_HIGH_TIER,
	REFORGE_SOCKET_ADDED,
	REFORGE_QUALITY_UP,
	REFORGE_QUALITY_DOWN,
	# Verderben von Ausrüstung (PRD Item-Umschmieden 6, Etappe 6): die Risse laufen ein, dann der
	# Ton des Ausgangs (Dritter Affix, Überladen, Umbruch, Nichts, Zerfall)
	ITEM_CORRUPTION_START,
	ITEM_CORRUPTION_THIRD_AFFIX,
	ITEM_CORRUPTION_OVERLOAD,
	ITEM_CORRUPTION_UPHEAVAL,
	ITEM_CORRUPTION_NOTHING,
	ITEM_CORRUPTION_DECAY,
	# Werkbank mit Boss-Ressourcen (Item-Umbau Teil 3): Nachglühen, Festhalten, Übertragen, die
	# Optionen von Auswählen erscheinen, eine Option wird übernommen
	REFORGE_AFTERGLOW,
	REFORGE_HOLD,
	REFORGE_TRANSFER,
	REFORGE_CHOICE_REVEAL,
	REFORGE_CHOICE_PICK,
	# Wegmarken (PRD Karten, Builds und Entwicklungen 10.1): das Fenster öffnet sich nach der Zeitlupe.
	WAYPOINT_OPENED,
}


## Name des Enum-Werts (z. B. "LEVEL_UP") für Meldungen.
static func get_key_name(event: Id) -> String:
	return Id.keys()[event]
