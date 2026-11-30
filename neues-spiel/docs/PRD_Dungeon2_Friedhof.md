# PRD: Dungeon 2 „Friedhof“ – unendliche Karte, Tileset, Eisen

Stand 29.11.2026, Entwurf von Claude Code nach Daniels Auftrag. Daniel ist abwesend und hat
gesagt: „Schreibe dir selber ein PRD und arbeite das dann ab … baue also alles fertig. Ich prüfe das
später nach.“ Alle Entscheidungen, die er nicht vorgegeben hat, stehen in Abschnitt 2 als
**Annahme** und lassen sich in den Configs ändern.

## 1. Auftrag (Daniel, 29.11.2026)

- Der Ghul wird der Gegner des 2. Dungeons, vorerst der einzige.
- Der 2. Dungeon heißt „Friedhof“ und bekommt ein feines, detailreiches Tileset, wenn möglich mit
  Fässern und Gräbern.
- Die Karte ist unendlich: Man kann dauerhaft in eine Richtung laufen. Die Gegner kommen wie bisher
  aus allen Richtungen; Spawnen usw. wie im 1. Dungeon.
- Im 2. Dungeon fallen Eisenerz und Eisenbarren, die Barren nur sehr selten. Der Ghul selbst lässt
  sie nicht fallen (erst spätere Gegner).

## 2. Entscheidungen

| Frage | Entscheidung |
| --- | --- |
| Ghul in der Krypta | **Raus aus dem Pool der Krypta** („Den Ghul nutzen wir für den 2. Dungeon“). Er bleibt in `DungeonContent.enemies`. |
| Freischaltung | **Annahme:** `BOSS_DEFEATED(warlock)` wie im Fahrplan vom 20.11. und `PRD_Freischaltungen.md` (F1: Dungeon 2 kommt vorher). Vorhandenes System, nur Daten. |
| Woher kommt Eisen, wenn der Ghul es nicht droppt? | Aus der **Zusatzbeute des Dungeons** (`DungeonLootConfig`): Elite-Zusatz, Truhen, Schatz-Goblin. Der Ghul behält seine Kupfer-Drops. |
| Mengen (Annahme) | Elite-Zusatz: Eisenerz 25 % (10–20), Eisenbarren 0,5 % (1). Bronze-Truhe: Eisenerz sicher 10–20. Silber: Eisenerz sicher 20–30, Barren 1 %. Gold: Eisenerz sicher 30–50, Barren 3 % (1–2). Schatz-Goblin: Eisenerz sicher 40–80, Barren 5 % (1). Verbrauchsgüter wie in der Krypta. |
| Spawnen | Wie die Krypta: `HYBRID`, Director mit Ghul-Rudeln (Gewicht 10, 2–5), zwei „Ghul-Horde!“-Ereignisse bei 3:30 und 4:15, 300 s Endbedingung, Endlos-Weiterspielen erlaubt, keine Zeit-Skalierung der Werte. |
| Unendliche Karte | Die Logik spielt in einem **Spielbereich** (Rechteck in Größe von `DungeonConfig.world_size`), der mit der Figur mitläuft. Alles, was heute „die Welt“ meint (Spawn am Rand, Gegner im Feld halten, Feuerball verlässt das Feld, Pfeile, Magnete, Goblin-Flucht, Meteore, Blink), meint dort den Spielbereich. In der Krypta steht er fest auf (0, 0) bis `world_size`: unverändertes Verhalten. |
| Kamera | Folgt der Figur, Zoom wie bisher (der Spielbereich passt ins Fenster). |
| Tiefe (z_index) | Godot erlaubt nur ±4096. Auf der unendlichen Karte zählt die Tiefe relativ zu einem Ursprung, der in Schritten mitwandert (`depth_origin_step_px`). |
| Tileset | Eigenes, prozedural erzeugtes HD-Tileset (Skript in `tools/graveyard_art/`, reproduzierbar): Boden aus 128-px-Kacheln einer nahtlosen 1024er-Textur mit Varianten (gleiche Ränder, anderes Inneres), dazu Deko-Bilder. Gefiltert „Linear“ wie der Ghul. |
| Deko | Gräber (rund, Kreuz, Obelisk, zerbrochen, Grabplatte), Fässer (stehend, liegend), toter Baum, Kerzen, flache Deko (Grasbüschel, Laub, Steine, Knochen, Erd- und Moosflecken). Rein optisch, keine Kollision (es gibt keine Physik). Aufrechte Deko wird nach Tiefe mit Figur und Gegnern sortiert, flache liegt unter allem. |
| Platzierung | Je Chunk (1024 px) mit einem Zufall aus Seed des Laufs und Chunk-Koordinate: gleich, wenn man zurückläuft; jeder Lauf anders. Reine Funktion in `domain/`. |
| Akzentfarbe (Regel 14) | **Annahme:** Grabmoos-Oliv, deutlich verschieden von Krypta (Sandgold), Warlock (Violett), Deathknight (Eisblau), Seelenhirte (Geistergrün). |
| Kachel-Bild | Der Ghul (geglättet gezeichnet). |
| Regeln-Fenster (Regel 12) | Übersicht des Dungeons bekommt eine Zeile zur unendlichen Karte (Text in der Config). Gegner und Beute erscheinen automatisch aus den Configs. |
| Commits | Keine (der Ghul davor sollte nicht committet werden, alles baut darauf auf). Daniel prüft und entscheidet. |

## 3. Technik

### 3.1 Spielbereich
- Neu `PlayArea` (`src/domain/dungeon/play_area.gd`): `rect: Rect2`, `follows_player: bool`,
  `static fixed(size)`, `static following(size, center)`, `follow(center)`.
- Die Platzierungsfunktionen bekommen den Ursprung des Bereichs (`*_in`-Varianten bzw. optionaler
  Ursprung, die alten Aufrufe bleiben gültig): `EdgeSpawn`, `EnemySteering`, `DungeonEnemy`
  (`move`, `contain`, `push_by`, Affixe), `EnemyArrow`, `MagnetSpawnPoint`, `TreasureGoblinFlee`,
  `MeteorSpawnPosition`, `StarfallGrid`, `MeteorShowerAbility`, `DungeonFireballShots`.
- `EnemyHorde.play_area` (leer = fest auf `world_size`), `RunSpawner` spawnt am Rand des Bereichs.

### 3.2 Config
- `DungeonDef.map: InfiniteMapDef` (leer = feste Arena wie bisher).
- `InfiniteMapDef` (`src/config/dungeon/map/`): Boden (`tile_set`, Kachelgröße, Periode,
  Varianten), Deko (`chunk_size_px`, `decorations: Array[MapDecorationDef]`), Tiefe
  (`depth_origin_step_px`), Ansicht (`smooth_filter`, Ladeabstand), `rules_text`.
- `MapDecorationDef`: Bild, Fußpunkt, Skalierung, Anzahl je Chunk (min/max), aufrecht ja/nein,
  Mindestabstand, Spiegeln.

### 3.3 Ansicht
- `DungeonArena` (`src/features/dungeon/map/`): Boden/Rand/Kamera der Welt; feste Arena oder
  unendliche Karte; Spielbereich und Tiefen-Ursprung. Nimmt der `DungeonWorld` Zeilen ab.
- `InfiniteMapView` (`Node2D` mit `TileMapLayer`): lädt Chunks um den sichtbaren Bereich, entfernt
  ferne.

## 4. Etappen

1. Spielbereich in der Domain (Tests: Verschiebung ändert nichts relativ zum Bereich; Krypta unverändert).
2. Config und Chunk-Planung (Tests: `validate()`, gleiche Chunks gleich, Abstände, Kachelwahl).
3. Tileset und Deko-Bilder (Skript, PNGs, `TileSet`), `docs/sprites.md`, `docs/asset-lizenzen.md`.
4. Welt: Kamera folgt, Spielbereich wandert, Boden und Deko, Tiefe (Tests mit der echten Welt: Figur
   läuft weit über `world_size` hinaus, Gegner spawnen um sie herum).
5. Friedhof-Inhalt: `graveyard.tres`, Beute, Freischaltung, Ghul raus aus der Krypta, Kachel.
6. Regeln-Fenster/Enzyklopädie, CHANGELOG, NOTES, `check.ps1`, Bildschirmfoto zur Kontrolle.

Stand 29.11.2026: Etappen 1–6 umgesetzt, `check.ps1` grün, nicht committet (Daniel prüft).

## 5. Abnahme

- Nach einem Warlock-Sieg ist der Friedhof wählbar, vorher „Besiege den Warlock“.
- Im Friedhof kommen nur Ghule, von allen Seiten.
- Man kann minutenlang in eine Richtung laufen; Boden, Gräber und Fässer ziehen vorbei, die Kamera
  folgt.
- Elites, Truhen und der Schatz-Goblin bringen Eisenerz, sehr selten Eisenbarren.
- Die Krypta spielt sich wie vorher (ohne Ghul).
