# Bewusste Abweichungen vom Referenzprojekt

Hier steht, wo das Godot-Projekt bewusst anders ist als das TypeScript-Referenzprojekt (`C:\Programmieren\Privat\TheIdle`), und warum. Regel 11 in `CLAUDE.md`: Verhalten, Config-Werte, Fehlercodes und Kommentare werden 1:1 übernommen, alles andere gehört hierher.

Eintragsform:

```
## <Thema> (Phase N)
**Referenz:** was das Referenzprojekt tut
**Hier:** was das Godot-Projekt stattdessen tut
**Warum:** Begründung
```

## Abweichungen im Spielcode

Die Einträge halten Beschlüsse fest (Nummern aus der Tabelle „Offene Entscheidungen" in `PLAN.md`). Umgesetzt wird jeweils in der genannten Phase.

## Kein Idle-Spiel (Phasen 2–6, Umplanung, Beschluss 19)
**Referenz:** Idle-Spiel mit Tick-Engine (`progressionEngine.ts`, 100-ms-Tick, Autosave-Timer), Gathering (Holzfäller, Bergbau), zeitbasiertem Herstellen (Sägewerk, Schmelzen), Talenten und Talentpunkten. Im Spielstand stehen dafür `activeAction`, `yieldProgress`, `bankedProgressMs` und `accountResourceTotals`.
**Hier:** Handwerk auf Knopfdruck: Schmelzen und Schmieden stellen sofort her, ohne Produktionszeit. Echtzeit gibt es nur in Dungeon und Boss-Kampf. Der Spielstand ändert sich nur durch Spieleraktionen und durch das Ergebnis eines Laufs; `GameState` hat keine `_process`-Schleife, keinen Tick und keinen Autosave-Timer. Es bleiben zwei Skills (Schmelzen, Schmieden) und 11 Items (6 Ressourcen, 5 Ausrüstungsteile). Rohstoffquelle ist der Dungeon. Was entfällt, steht in der Tabelle „Nicht portieren" in `PLAN.md`.
**Warum:** Neues Spielkonzept: TheEndboss ist kein Idle-Spiel mehr.

## Charakterwerte als typisierte Klassen (Phase 1, Beschluss 2 und 3)
**Referenz:** `Record<StatKey, number>` für Basiswerte, Item-Boni und Endwerte, `StatRange.max` ist optional. Die Ausrüstung steht als eigene Liste `EQUIPMENT_ITEM_DEFS` neben `ITEM_DEFS`, dazu `validateEquipmentConfig.ts` (4 Tests) und `validateEquipmentConfigInDev`.
**Hier:** Enum `Stats.StatKey`, die Klassen `StatBlock` (acht Pflichtwerte) und `FinalStats`, `StatRange.max_value = INF` für „kein Cap". Die Ausrüstungs-Stats werden ein Pflichtfeld `stats` am Item (Phase 2). Phase 1 hat 18 portierte Tests statt 22, die vier Tests von `validateEquipmentConfig` entfallen. Die Prüfung auf doppelte IDs übernimmt `GameContent.validate()` (Phase 2).
**Warum:** Regel 4. „ID existiert in `ITEM_DEFS`", „Typ passt" und „jedes Ausrüstungs-Item hat Stats" sind mit dem Pflichtfeld strukturell unmöglich, eine Laufzeitprüfung wäre überflüssig.

## Ausrüstungs-Stats als Parameter (Phase 1)
**Referenz:** `computeStats(base, activeItems, itemDefs)` bekommt die Liste der `EquipmentItemDef` (id, name, icon, stats) und liest `STAT_RANGES` per Import.
**Hier:** `StatCalculator.compute_stats(base_stats, active_items, equipment_stats_by_item_id, character_config)` bekommt die Zuordnung Item-ID → flache Boni als `Dictionary[String, StatBlock]` und die `CharacterConfig` als Parameter. Name und Icon gehören ab Phase 2 zum Item.
**Warum:** Es gibt in Phase 1 noch keine Item-Klassen, und Configs kommen als Parameter (Regel 5). Phase 2 kann die Zuordnung aus `GameContent` liefern, ohne die Signatur zu ändern.

## Config-Validierung (Phase 1)
**Referenz:** `STAT_RANGES` und die Item-Stats haben keine eigene Prüfung außer dem Typsystem.
**Hier:** `StatRange.validate()` (nur endliche Zahlen, `max_value` darf `INF` sein, `min_value` ≤ `max_value`, Basiswert innerhalb der Grenzen), `CharacterConfig.validate()` (alle acht Bereiche vorhanden) und `StatBlock.validate()` (nur endliche Werte, negative erlaubt).
**Warum:** Regel 8 verlangt `validate()` an jeder Config-Klasse. Die Invarianten sind neu und aus den Werten der Referenz abgeleitet (alle bestehenden Werte erfüllen sie).

## Kupferhut: Referenz-Test und Referenz-Config widersprechen sich (Phase 1, entschieden für Phase 2)
**Referenz:** `equipment.config.ts` gibt dem `iron_hat` `maxHp: 5` und `hpRegen: 0.05` (die Kommentare daneben sagen +10 und +0,25). `equipment.config.test.ts` erwartet +10 Leben und +0,25 Leben/s. Der Test ist in TheIdle rot: `npx vitest run src/features/character/config/equipment.config.test.ts` meldet `expected 105 to be 110` (Stand 2026-10-03, Referenzprojekt unverändert). Die Kupferschultern (15 / 0,15) stimmen mit ihrem Test überein.
**Hier:** In Phase 1 folgten die Fixtures in `tests/domain/test_equipment_stats.gd` dem Test (+10 / +0,25). Seit Phase 2 liest der Test die echten Items aus `game_content.tres`; der Kupferhut hat dort +5 Leben und +0,05 Leben/s, der Test erwartet 105 Leben und 1,05 Regeneration.
**Entschieden (Daniel): egal, die Werte werden ohnehin später angepasst.** Phase 2 übernimmt die Config-Werte 1:1 (Regel 11), also `iron_hat` mit +5 Leben und +0,05 Leben/s. Die Erwartung im Kupferhut-Test ist auf diese Werte gesetzt (105 Leben, 1,05 Regeneration bei Basis 100 und 1); erledigt in Phase 2.

## Werkzeug-Eigenheiten aus Phase 1
- Die GDScript-Fallen aus der Portierung stehen mit ihrer Lösung in `PATTERNS.md`: `gdlint`-Grenze von 6 `return` je Funktion, fehlende Default-Werte in `.tres`, `str(110.0)` ergibt `"110.0"`, `Math.round` gegen `roundi`, Umformatierung von Dictionary-Literalen durch `gdformat`.
- **Smoke-Test entfernt:** `SmokeTally` und `test_smoke.gd` (Phase 0) sind weg. Die Phase-1-Tests belegen denselben Unterbau (`class_name`, typisierte Dictionaries, GUT-Lauf) mit echtem Code.
- **Werkzeug aus Phase 2:** gdtoolkit 4.5.0 parst `@abstract` (Godot 4.5+) und formatiert `@abstract class_name Foo` in eine Zeile, deshalb nutzen `ItemDef` und `RecipeDef` es. `gdlint` erlaubt höchstens 20 öffentliche Methoden je Skript. Windows PowerShell 5.1 zerstört mit `Get-Content | Set-Content` die Umlaute (ANSI statt UTF-8); Dateien nur mit Edit/Write oder Python ändern. Die Einzelheiten stehen in `PATTERNS.md`, Abschnitt 10.
- **Test-Hilfe `tests/config/resource_scan.gd`:** findet alle `.tres` einer Resource-Klasse für den Config-Test (Regel 8). Sie liegt in `tests/config/`, weil sie nur dort gebraucht wird.

## Skill-Config (Phase 2, Beschluss 5)
**Referenz:** Fünf getrennte Config-Dateien (`woodcutting`, `mining`, `sawmill`, `smelting`, `smithing`) mit derselben Form (`maxLevel`, `xpPerLevel`; bei Holzfäller, Bergbau und Sägewerk zusätzlich `skillPoints` und `talents`).
**Hier:** Eine Klasse `SkillConfig` (`max_level`, Level-Kurve `xp_per_level`) für Schmelzen und Schmieden, dazu zwei `.tres`. Kein Talentbaum, keine optionalen Felder. Die Werte bleiben unverändert.
**Warum:** Gleiche Form, deshalb genügen eine Klasse und ein Config-Test je Klasse (Regel 8). Holzfäller, Bergbau, Sägewerk und die Talente entfallen (siehe „Kein Idle-Spiel"), damit braucht es weder `skillPoints` noch ein `null` für „kein Talentbaum" (Regel 4).

## Plausibilitätsprüfungen und Strukturprüfung (Phase 3/4a/4b, Beschluss 7)
**Referenz:** `findAccountStatsPatchViolation` (Codes `SAVE_INVALID_ACCOUNT_STATS`, `SAVE_EQUIPMENT_COUNT_DECREASED`, `SAVE_DAMAGE_TOTAL_DECREASED`, `SAVE_DUNGEON_KILLS_DECREASED`) und `findItemUpgradesPatchViolation` (Codes `SAVE_INVALID_ITEM_UPGRADES`, `SAVE_ITEM_UPGRADES_UNKNOWN_INSTANCE`, `SAVE_ITEM_UPGRADE_LEVEL_TOO_HIGH`, `SAVE_ITEM_UPGRADE_DECREASED`) weisen im Server-Pfad (`save-character`) einen manipulierten Client ab.
**Hier:** Beide Prüfungen entfallen samt ihrer Tests (6 und 7) in der Form, in der sie einen Patch gegen den gespeicherten Stand prüften. Entfallen sind alle Codes, die ein Sinken eines Zählers oder einer Stufe melden (`SAVE_EQUIPMENT_COUNT_DECREASED`, `SAVE_DAMAGE_TOTAL_DECREASED`, `SAVE_DUNGEON_KILLS_DECREASED`, `SAVE_ITEM_UPGRADE_DECREASED`, `SAVE_LEVEL_DECREASED`): Es gibt keinen früheren Stand, mit dem eine Datei zu vergleichen wäre. Stattdessen prüft `SaveData.from_dict` (Phase 4b) das Dokument für sich allein und liefert ein `Outcome` mit stabilen Fehlercodes. Wo die Bedeutung gleich ist, sind es die Codes der Referenz: `SAVE_INVALID_ACCOUNT_STATS`, `SAVE_INVALID_SKILL`, `SAVE_INVALID_ITEM_UPGRADES`, `SAVE_ITEM_UPGRADES_UNKNOWN_INSTANCE`, `SAVE_ITEM_UPGRADE_LEVEL_TOO_HIGH`, `SAVE_UNKNOWN_ITEM`, `SAVE_NEGATIVE_QUANTITY`, `SAVE_INVENTORY_CONTAINS_EQUIPMENT`, `SAVE_INVENTORY_CAP_EXCEEDED`, `UNKNOWN_SAVE_SCHEMA_VERSION` und aus dem Raster `GRID_UNKNOWN_ITEM` und `GRID_DUPLICATE_INSTANCE`. Neu sind nur `SAVE_INVALID_STRUCTURE` (Form des Dokuments), `SAVE_GRID_CONTAINS_NON_EQUIPMENT`, `SAVE_INSTANCE_ID_NOT_ISSUED`, `SAVE_INVALID_BOSS_RECORDS`, `SAVE_INVALID_BOSS_LOOT_CLAIM_COUNT` und, beim Speichern und Laden der Datei, `SAVE_FILE_CORRUPT`, `SAVE_READ_FAILED`, `SAVE_WRITE_FAILED`. Die Prüfungen im Einzelnen (Reihenfolge, was geprüft wird) stehen im Kopf von `SaveContentCheck` und `SaveDictReader`.
**Warum:** Lokal gibt es keinen Server und keinen Client, dem zu misstrauen wäre. Eine beschädigte oder von Hand bearbeitete Datei fängt die Strukturprüfung beim Laden ab.

## Lager-Abgleich und Revision (Phase 4, Beschluss 8)
**Referenz:** `storageGridSync.ts` (`mergeCraftedItemsIntoStorage`, `reconcileStorageGrid`, 10 Tests) sowie `revision` und `expectedRevision` (`SAVE_REVISION_CONFLICT`).
**Hier:** Entfällt ersatzlos.
**Warum:** Reine Server-Mechanik: Sie schützt vor einem veralteten Client und vor zwei gleichzeitigen Tabs. Mit einer lokalen Datei und einem einzigen Prozess gibt es das Problem nicht. `smithingCraft` und `bossLootClaim` legen neue Items über `addItemToGrid` ab.

## Boss-Zähler im Spielstand (Phase 4, Beschluss 9)
**Referenz:** Das Spielstand-Schema v5 hat keine Boss-Zähler. `boss_attempts` und `boss_wins` stehen in der Server-Tabelle `boss_encounter_results` (Insert-only, `core/api/bossResults.ts`).
**Hier:** `SaveData` bekommt `boss_records`: je `boss_id` eine typisierte Klasse mit `attempts` und `wins` (`int`). Profil und Account-Stats summieren daraus. Das ist eine Abweichung vom TS-Schema v5.
**Warum:** Ohne Server gibt es die Tabelle nicht, Profil und Account-Stats brauchen die Zähler aber.

## currentHp (Phase 5, Beschluss 10)
**Referenz:** `currentHp` steht im Spielstand, ist aber laut Referenz ein totes Feld („kein Schreiber seit Entfernung des Auto-Kampfs").
**Hier:** Wird weggelassen.
**Warum:** Niemand schreibt es mehr.

## Tap-zum-Drehen (Phase 6, Beschluss 11)
**Referenz:** Touch-Eingabe „Tap zum Drehen" (Schwelle `GRID_ROTATION_UI.clickMaxMovementPx`).
**Hier:** Entfällt. Gedreht wird nur per Action `rotate_item`.
**Warum:** Rest aus der Web-Zeit. Das Steam-Audit (`docs/reference/steam-readiness-audit.md`, Abschnitt 4.2) fand keinen Mobile-Code, nur diese Eingabe-Konvention; für Desktop ist sie entbehrlich.

## Arena im Fenster (Phase 7, Beschluss 12)
**Referenz:** `arenaViewport.ts` (`computeArenaViewport`, `screenToWorld`) passt die Arena (1800×1013) per Fit ins Fenster ein.
**Hier:** Die Arena-Koordinaten bleiben 1:1, die Arena wird per `Camera2D`-Zoom ins Fenster eingepasst. 1800×1013 ist 16:9 wie 1920×1080, es bleibt praktisch kein Rand. Umgesetzt in 7a: Die `Camera2D` sitzt in der Mitte der Arena, ihr Zoom ist `ArenaGeometry.compute_fit_zoom(sichtbare Fläche, Arena)` (der kleinere der beiden Faktoren; das `|| 1` der Referenz bleibt als Rückfall) und wird beim Öffnen und bei `size_changed` des Viewports neu gesetzt. Bei 1920×1080 ist der Zoom 1,06614 (die Höhe begrenzt, 1080 / 1013; in der Breite ragt die Arena um 0,4 px über das Fenster), bei einem anderen Seitenverhältnis (3840×1080, 1280×1024) bleibt links und rechts bzw. oben und unten Rand. Den Rand füllt `ArenaConfig.letterbox_color` (0x0a0a0d, ein `ColorRect` in einer `CanvasLayer` mit Ebene −1, die die Kamera nicht erfasst). Der Boden ist `ArenaConfig.background_color` (0x14161c; in `BossGame.ts` fest im Code). Die Arena rendert in den Haupt-Viewport (kein `SubViewport`): So bleibt die Auflösung die des Fensters, und der Mauszeiger rechnet später mit `get_global_mouse_position()`. Deshalb blendet die Hauptszene beim Öffnen ihr Layout aus: Die Kamera würde jedes sichtbare `Control` derselben Ebene mitzoomen (siehe „Vollbild-Szene in der Navigation“).
**Warum:** Das entspricht dem Fit-Verhalten von `arenaViewport.ts` und braucht keinen eigenen Viewport-Code. Die Bodenfarbe gleicht der Fensterfarbe (`default_clear_color` 0x14161c): Bei 16:9 ist der Rand der Arena deshalb nicht zu sehen, nur bei anderen Formaten hebt sich die Randfarbe ab.

## Feuerball-Knopf und Hinweistext (Phase 7, Beschluss 13)
**Referenz:** `BossArenaScreen` hat einen Bildschirm-Knopf „Feuerball werfen" (`throwFireball()`). Der Hinweistext in `BossMinigamePanel` sagt „Linksklick oder Leertaste zum Werfen".
**Hier:** Der Knopf entfällt. Der Hinweistext lautet korrekt: Linksklick = Feuerball, Leertaste = Blink.
**Warum:** Im Code feuert nur der Linksklick (gehalten = Dauerfeuer), die Leertaste ist Blink. Der Knopf ist für Desktop-Steam entbehrlich. Umgesetzt in 7d: siehe „Hinweistext im Kampf und deutsche Tastennamen“.

## Sprites: Ordner und Quelle (Phase 7a)
**Referenz:** `public/assets/player/wizard/` und `public/assets/bosses/` laut Plan; in der Referenz liegen die Wizard-Dateien tatsächlich unter `public/assets/charakter/wizard/` (`wizard.config.ts` nennt noch `assets/player/wizard/`).
**Hier:** `assets/charakter/wizard/` (Spielfigur und Feuerball) und `assets/boss/` (Warlock), von Daniel abgelegt. Alle zehn PNGs sind byte-identisch mit der Referenz (SHA-256); damit gelten `wizard.config.ts`, `wizardFireball.config.ts` und `warlock.config.ts` ohne Änderung. Jede Datei wurde geöffnet und in Einzelbilder zerlegt; die Tabelle mit Bildgröße, Bildzahl, Blickrichtung (alle nach rechts) und Bildzuordnung steht in `docs/sprites.md`, die Lizenzzeilen (Status ungeklärt) in `docs/asset-lizenzen.md`.
**Warum:** Daniel pflegt die Ordner selbst. Die Werte der Referenz (Anker, Fußversatz, Mündungspunkt, Hitbox) wurden an den Inhaltsboxen der Bilder gegengeprüft; sie sind Startwerte, die später mit dem Debug-Overlay (Taste H) nachjustiert werden.

## Spielfigur: Config, Blickrichtung, Hitbox (Phase 7a)
**Referenz:** `WIZARD_SPRITE_CONFIG` (`wizard.config.ts`), `PLAYER_CONFIG` (`game/arena/player.config.ts`), `WizardSprite.ts`, `playerMovement.ts` (`normalizeMovementVector`, `resolveFacingDirection`), `playerInput.ts`.
**Hier:** `WizardSpriteConfig` (+ `.tres`) hat alle Werte der Referenz, jeder einzeln, dazu die vier Clips als `SpriteClipDef` (Sheet als `Texture2D`, Bildnummern 1-basiert, fps, loop; `validate()` prüft die Nummern gegen das Sheet). Der Radius der Hitbox ist immer gesetzt (`hitbox_radius_px` 6, Pixel des Sheets mal Skalierung 3, also 18). Der Rückfall der Referenz (`hitbox.radiusPx = null` heißt „Radius des Modus“, `PLAYER_CONFIG.radius` 30) greift dort nie, weil der Wert 6 gesetzt ist, und entfällt samt `PLAYER_CONFIG.radius`. `PLAYER_CONFIG.spriteScale` (3) benutzt in der Referenz nichts und entfällt, ebenso `assetsPath` (die Datei ist die Textur des Clips) und `hitbox.shape` (es gibt nur Kreise). Aus dem Code in die Config gezogen (Regel 8): Radius und Linienbreite der Debug-Marker (`DEBUG_MARKER_RADIUS_PX` 3 und Breite 2 in `WizardSprite.ts`), die Startposition der Figur (`ARENA_CONFIG.height - 120` in `BossGame.ts`) und die Bodenfarbe der Arena. `PlayerCombatConfig` (`player.config.ts`) hat Kontaktschaden, Unverwundbarkeit, Regeneration im Boss-Kampf und die Lebensleiste (`HealthBarConfig`, geteilt mit dem Warlock; Farbe und Deckkraft sind eine `Color`). `resolveFacingDirection` (vier Richtungen, `diagonalFacing`) gehört zur alten Sprite-Schiene (`PlayerSprite.ts`, nicht portiert); die Spielfigur hat nur zwei Blickrichtungen. Es gilt die Regel von `WizardSprite.update`: Nur die horizontale Achse ändert die Blickrichtung, Stehen und senkrechtes Laufen behalten sie, eine Diagonale folgt ihrem horizontalen Teil (`PlayerMovement.resolve_facing`, Enum `Facing`). Die Blickrichtung beim Schuss (Totzone `facing_deadzone_px`) kommt mit 7b. `normalizeMovementVector` ist `Vector2.normalized()` auf dem Ergebnis von `Input.get_vector` (Actions `move_*`): Weil `get_vector` die Diagonale schon normalisiert, ändert die Regel dort nichts; sie hält fest, dass nur die Richtung zählt (die Referenz kennt nur Tasten). Die Hitbox ist ein Kreis aus Daten (`CircleHitbox`), Treffer entscheidet die Domain (Regel 10); `PlayerBody` rechnet Hitbox, Mündungspunkt (x mitgespiegelt) und Fußhöhe aus der Config.
**Warum:** Regel 8 (jeder Wert einzeln, nichts im Code) und Regel 4 (kein „null heißt der Wert eines anderen Modus“). Die Szene `PlayerCharacter` führt nur aus; was zu tun ist, entscheidet `PlayerMovement`.

## Vollbild-Szene in der Navigation (Phase 7a)
**Referenz:** `BossMinigamePanel` zeigt `BossArenaScreen` als Panel der Seitenleiste.
**Hier:** Der Eintrag „Boss“ der Navigation hat kein Panel, sondern `FeatureEntry.fullscreen_scene` (die Arena). Ein Eintrag hat Panel oder Vollbild-Szene, nie beides, und die Wurzel der Szene ist ein `FullscreenFeature` (Signal `exit_requested`); beides prüft `FeatureRegistry.validate()`. Der Knopf öffnet die Arena als Kind der Hauptszene und blendet das Spiel-Layout aus. Er schaltet nichts um (kein Toggle, nicht in der `ButtonGroup`): Nach dem Schließen ist das Feature gewählt, das es vorher war. Esc (Action `ui_cancel` von Godot) meldet `exit_requested`, ein Pausenmenü kommt in Phase 10; F11 funktioniert in der Arena weiter. Das Debug-Overlay schaltet `debug_toggle` um, nur wenn `OS.is_debug_build()`; in einem Release-Build ist es auch dann aus, wenn die Config es einschaltet (`apply_debug_availability`). Die Arena trägt `texture_filter = NEAREST`, denn die Hauptszene filtert linear (Schrift, Beschluss aus 5b), und sonst würde das Pixel-Art verwaschen.
**Warum:** Die Arena soll das Fenster füllen (Auftrag zu 7a); ein Panel in der Mittelspalte täte das nicht. „Call down, signal up“ (Regel 10): Die Arena weiß nichts von der Hauptszene.

## Delta und Geschwindigkeit in der Arena (Phase 7a, Beschluss 24 und Regel 9)
**Referenz:** `BossGame.updatePlayerMovement` rechnet mit `ticker.deltaMS`; Tempo und Leben liest `BossGame` einmal pro Kampf aus dem Store (`readPlayerCombatSnapshot`).
**Hier:** `BossArena.run_frame` deckelt das Delta mit `FrameDelta.cap_ms` auf `max_frame_delta_ms` der `GameConfig` (verworfen, nicht nachgeholt; negativ zählt 0). Das Tempo ist `get_final_stats().move_speed.total`: Die Arena hält es als Wert, liest es aber bei `GameState.stats_changed` neu, statt es einmal festzuhalten (Regel 9: die Oberfläche hört auf das Signal). Die Figur bekommt Delta, Eingabe, Tempo und Arena-Größe als Parameter (`PlayerCharacter.advance`) und kennt weder `GameState` noch die Eingabe. **Offen:** Der Startwert von `max_frame_delta_ms` ist 1000 ms (Referenz, vom 100-ms-Tick); bei 400 px/s springt die Figur nach einem Ruckler bis zu 400 px in einem Frame. Für den Boss-Kampf (Treffer, Gefahrenzonen) ist ein kleinerer Wert wie 100 bis 200 ms wahrscheinlich sinnvoller; er steht in `game_config.tres`.
**Warum:** Beschluss 24 und Regel 9.

## Feuerball: Config, Trefferradius und Darstellung (Phase 7b)
**Referenz:** `FIREBALL_CONFIG` (`fireball.config.ts`: `projectileSpeed` 700, `cooldown` 0,5, `trailLength` 10, `explosionDurationMs` 180, `explosionRadius` 26); der Trefferradius ist `hitboxRadius` 15 mal `scale` 1,5 in `fireball.visualConfig.ts` (der alten Sheet-Variante, mit Rückfall in `wizardFireball.config.ts`: `hitbox.radiusPx = null`); den Rand, ab dem ein Feuerball die Arena verlassen hat, kodiert `fireball.behavior.ts` fest (30). `WIZARD_FIREBALL_CONFIG` hat Datei, Bildgröße, Drehpunkt, Flug- und Einschlag-Clip, `scaleToAoeRadius`, `largestFrameDiameterPx`, `playOnPierce`, `maxConcurrent`.
**Hier:** `FireballConfig` hat die fünf Werte 1:1 und zwei eigene Felder: `hit_radius` 22,5 (der fertige Wert, bewusst unabhängig von der Größe des Sprites, Regel 8) und `arena_exit_margin` 30 (aus dem Code in die Config). `trail_length`, `explosion_duration_ms` und `explosion_radius` liest auch die Referenz nicht mehr (nur die alte Variante `fireball.visuals.ts`, nicht portiert); sie stehen in der Gruppe „Nicht benutzt“ der Config, weil der Auftrag „1:1“ sagte. `FireballSpriteConfig` hat Bildgröße, Drehpunkt (55, 51), Flug (Bilder 1–4, 12 fps, Schleife, Skalierung 3, Drehungskorrektur) und Einschlag (Bilder 5–7, 14 fps, einmal, Skalierung 3, höchstens 40 gleichzeitig) als `SpriteClipDef`; `assetsPath` und `file` entfallen (die Datei ist die `Texture2D` des Clips), `hitbox.radiusPx` entfällt (der Radius steht in der `FireballConfig`), `scaleToAoeRadius`, `largestFrameDiameterPx` und `playOnPierce` kommen mit den Upgrades des Dungeons (Phase 8). Gedreht wird die Wurzel des Geschosses, skaliert das Bild; der Trefferkreis des Debug-Overlays hängt an der Wurzel (`debug_toggle`).
**Warum:** Regel 8: Hitbox und Sprite sind getrennte Werte, und nichts steht fest im Code. Ein Wert, den keine Fähigkeit mehr liest, ist ein Befund; die Entscheidung, ihn zu streichen, liegt bei Daniel (Frage in `PLAN.md`, Ergebnis 7b).

## Feuerball: Abschuss, Abklingzeit und Treffer (Phase 7b, Regel 9)
**Referenz:** `FireballAttack` (`fireball.behavior.ts`) mischt Abklingzeit, Abschuss, Flug, Treffer und Pixi-Sprites; `cooldownFraction` rechnet gegen die ungekürzte Basis-Abklingzeit; `rollFireballDamage` bekommt `random: () => number` (`Math.random()` liefert nie 1); der Treffer ist `Abstand <= Radius des Feuerballs + Radius des Ziels` am Ende des Schritts.
**Hier:** Die Entscheidung steht in der Domain (`FireballAttack`: Abklingzeit und Abschuss, `FireballFlight`: Position, Treffer als reine Kreis-Mathematik, Verlassen der Arena, Ort des Einschlags), die Szene `FireballWeapon` führt aus und meldet per Signal (`hit_registered`, `fireball_missed`). Die Abklingzeit startet beim Befehl, der Feuerball erscheint beim Release der Cast-Animation (wie in der Referenz); sie kommt aus `cooldown_reduction` (`Cooldown`, `AbilityCooldown`, eine Klasse für Feuerball und Blink). Der Fortschritt (`AbilityCooldown.get_progress`) bezieht sich bei beiden auf die verkürzte Dauer (Referenz: Blink so, Feuerball gegen die Basis); er speist nur die Anzeige. Der Wurf nimmt einen `RandomNumberGenerator`, ein Wurf je Treffer. `randf()` kann genau 1,0 liefern: Bei 100 % Krit-Chance zählt deshalb jeder Wurf (`crit_chance >= 1.0 or roll < crit_chance`); bei 0 % trifft keiner. Ohne Ziel (`null`, ein Release-Build ohne Gegner) fliegt der Feuerball nur. Der Zielpunkt beim Schuss ist die echte Mausposition (`get_global_mouse_position()`, die Kamera rechnet zurück), das Fadenkreuz klemmt am Rand der Arena (`updateAimVisual`).
**Warum:** Regel 5 (Entscheidung von Aktion trennen) und Regel 9. **Offen:** Wie die Referenz prüft die Domain nur die Lage am Ende des Schritts. Bei `max_frame_delta_ms` = 1000 (Beschluss 24) bewegt sich ein Feuerball in einem Frame bis zu 700 Einheiten und kann ein kleines Ziel überspringen; der Deckel müsste für den Boss-Kampf kleiner sein (siehe „Delta und Geschwindigkeit in der Arena“) oder der Schritt wird unterteilt.

## Zielcursor und Mauszeiger (Phase 7b)
**Referenz:** `aimCursor.visuals.ts` (Fadenkreuz und Ziellinie mit Konstanten im Code); `BossGame.mount` setzt `canvas.style.cursor = "none"`.
**Hier:** `AimCursorConfig` hat Länge und Lücke der Arme (14 und 4), Breiten (2 und 1,5), die Farben (bereit weiß, Abklingzeit 0x777777) und die Ziellinie (weiß, Alpha 0,25) als Config-Werte. `AimCursor` zeichnet in Arena-Koordinaten, was ihm die Arena sagt; die Geometrie der Arme ist eine reine statische Funktion. Der Mauszeiger des Betriebssystems ist über den neuen `CursorAdapter` (`src/adapters/`, Regel 3, Fälschung `FakeCursorAdapter`) auf `HIDDEN` gesetzt, solange der Zielcursor in der Szene ist (`HIDDEN` liefert weiter Mausbewegungen und Klicks), und kommt beim Verlassen zurück.
**Warum:** Regel 8 und Regel 3. Ohne Fenster (Test-Lauf headless) bleibt `Input.mouse_mode` wirkungslos: Zwei Tests des Adapters sind dort `pending` wie beim `DisplayAdapter`; das Verstecken im echten Fenster ist von Hand zu prüfen (Checkliste im Bericht).

## Blink (Phase 7b)
**Referenz:** `BlinkAbility` (`blink.behavior.ts`), `BLINK_CONFIG` mit `keys: ["Space"]`; `BossGame.tryBlink` liest die Unverwundbarkeit selbst aus der Config und setzt `invulnerabilityRemainingMs` auf das Längere; `updateInvulnerability` flackert mit `Math.floor(rest / 100) % 2` und Deckkraft 0,4 (fest im Code).
**Hier:** Die Taste ist die Action `blink` (Regel 3); `BlinkConfig` hat die drei übrigen Werte 1:1. Die Grenzen sind ein `Rect2` (`ArenaGeometry.get_walkable_rect`: Arena um den Radius der Hitbox verkleinert), `BlinkAbility.use` gibt einen `BlinkJump` (Ziel und Unverwundbarkeit in Millisekunden) oder `null`. Der Sprung setzt die Figur direkt (nicht `place_at`): Im nächsten Frame zählt sie als laufend, weil sie sich schnell bewegt hat (wie in der Referenz). Periode und Deckkraft des Flackerns sind Werte der `PlayerCombatConfig` (`invulnerability_flicker_period_ms` 100, `invulnerability_flicker_alpha` 0,4); `PlayerCharacter.set_figure_alpha` blendet nur das Bild ab (die Referenz setzt `wizard.alpha`). Die Richtung ist die gehaltene Bewegungsrichtung, normalisiert: Nur die Richtung zählt, nicht die Stärke eines analogen Werts.
**Warum:** Regel 3 und 8; `BlinkJump` hält den Wert dort, wo er entschieden wird. Die Referenz-Unverwundbarkeit gilt nur gegen Kontaktschaden; in 7b kann nichts die Figur verletzen, sie wird in 7d wirksam.

## Spielerleben im Kampf (Phase 7b, Regel 9)
**Referenz:** `BossGame` liest Leben, Regeneration und Lebensraub einmal pro Kampf (`readPlayerCombatSnapshot`, „die Ausrüstung ist während des Kampfs gesperrt“). `PLAYER_CONFIG.hpRegenEnabledInBossFight` (true) schaltet die Regeneration (`updateHpRegen`: `hpRegen * Sekunden`, nicht über `maxHp`, nicht bei 0 Leben); `applyLifesteal(damageDealt)` heilt `damageDealt * lifesteal`, nicht über `maxHp`, nicht bei 0 Leben, aus der Summe des Schadens am Boss vor dem Überlauf (`damageDealt` ist auch die Zahl von `BossEncounterEnd`).
**Hier:** `PlayerVitals` (Domain) führt Leben, Regeneration, Lebensraub und Unverwundbarkeit; die Arena baut es aus `GameState.get_final_stats()` (`max_hp`, `hp_regen`, `lifesteal`) und liest die Endwerte bei `stats_changed` neu: Ein höheres Maximum heilt nicht, ein niedrigeres begrenzt das Leben darauf (`set_max_hp`). Der Schalter ist `PlayerCombatConfig.hp_regen_enabled_in_boss_fight` (an). Der Lebensraub rechnet je Treffer aus dem vollen Schaden des Wurfs (die Referenz einmal je Frame aus der Summe, das ist dieselbe Zahl). `BossArena.get_damage_dealt()` summiert diesen Schaden vor dem Überlauf: Es ist dieselbe Zahl, die 7d als `CombatRunTotals.damage_dealt` an `GameState.record_combat_totals` gibt, also die von `account_stats.total_damage_dealt`; in 7b wird nichts gebucht, denn das Übungsziel ist kein Kampf und würde den echten Spielstand verfälschen. Das Signal `player_hp_changed(hp, max_hp)` ersetzt `onPlayerHpChange`. Schaden an der Figur, Kontaktschaden, Tod und Ergebnis kommen mit 7c und 7d.
**Warum:** Regel 9: Die Oberfläche hört auf `stats_changed`, statt Werte zu cachen. Die Referenz kann sich den Schnappschuss leisten, weil die Vollbild-Arena den Charakter-Screen verdeckt; hier ist das Lesen bei `stats_changed` der einfachere Weg, und die Tests prüfen den Wechsel der Ausrüstung bei offener Arena.

## Übungsziel (Phase 7b, Debug-Hilfe)
**Referenz:** keine. Der Auftrag zu 7b verlangt ein Ziel, an dem sich die Angriffe ohne Boss prüfen lassen.
**Hier:** Im Debug-Build (`BossArena.is_debug_build`, ein Flag für alles Debug) steht ein Kreis mit Leben in der Arena (`PracticeTarget`, `PracticeTargetConfig`: Mitte (900, 300), Radius 60 als Trefferradius, Leben 100, Farben) und oben links eine Anzeige (`PracticeReadout`, Zeilen aus `PracticeReport`): Leben und „besiegt“, Treffer mit Krit und verfehlt, letzter Schaden mit Krit-Marke, Gesamtschaden, Abklingzeiten von Feuerball und Blink (Restzeit und die mit `cooldown_reduction` verkürzte Dauer) und das Leben der Spielfigur. Der Schaden zählt voll, auch der Überlauf; ist das Leben aufgebraucht, füllt es sich wieder. Die Texte stehen im Code (Debug-Hilfe), die Zahlen in der Config. Es bleibt als Debug-Hilfe, im Release-Build gibt es weder Ziel noch Anzeige. Das Ziel verletzt die Figur nicht: Regeneration und Lebensraub sind darum in 7b nur mit Tests belegt und werden mit Schaden durch den Boss (7c, 7d) auch von Hand sichtbar.
**Warum:** Der Auftrag zu 7b. Ein Kontaktschaden des Ziels hätte den Tod der Figur vorweggenommen (7d).

## Schadenszahlen (Phase 7b, Politur: Phase 9)
**Referenz:** `damageNumberKindForHit` (`bossNormal`/`bossCrit`), `EFFECTS_CONFIG.damageNumbers` und `.bossFight.damageNumbers` mit Pop, Wackeln, Zufallsversatz und Pool (BitmapText).
**Hier:** `DamageNumberKind.for_hit` (nur die zwei Boss-Arten; die Arten des Dungeons kommen mit Phase 8) und eine einfache Anzeige (`DamageNumber`): Die Zahl erscheint `spawn_offset_y_px` über dem Treffer, steigt `rise_distance_px`, bleibt bis `fade_start_fraction` der Dauer voll sichtbar, blendet linear aus und räumt sich auf; Text über `Stats.format_stat_value`, schwarzer Rand. Die Werte (Farbe, Größe, Dauer, Ausblenden, Aufstieg, Startpunkt, Rand) sind 1:1 aus `effects.config.ts` in der `DamageNumberConfig`; `DamageNumberStyle` trägt sie je Art und rechnet die Deckkraft. Pop, Wackeln, Zufallsversatz und Pool entfallen bis Phase 9.
**Warum:** Der Auftrag zu 7b („nur die Art und eine einfache Anzeige“). Die Zahl läuft mit dem Delta der Engine, nicht mit dem gedeckelten: Sie ist Optik und ändert den Spielstand nie.

## Warlock: Config statt fester Zahlen (Phase 7c, Regel 8)
**Referenz:** `bossMover.ts` und `warlock.behavior.ts` haben einige Zahlen fest im Code: bis zu 20 Versuche für ein Ziel, „Ziel erreicht“ ab Abstand 4, der Rand, ab dem ein Geschoss die Arena verlassen hat (30), der Zusatz 10 zum Radius der Säule beim Randabstand (50 + 10 = 60). Der Boss beginnt in der Mitte der Arena (`width / 2`, `height / 2`).
**Hier:** `BossMovementConfig.max_target_attempts` (20) und `target_reached_distance` (4), `WarlockBoltConfig.arena_exit_margin` (30), `WarlockPillarsConfig.spawn_margin_px` (10; `get_placement_margin()` = `zone_radius` + dieser Wert) sind Config-Werte mit den Werten der Referenz. Die Startposition ist `ArenaConfig.get_boss_start_position()` (Mitte der Arena: 900 / 506,5). Die Fähigkeiten heißen nach dem, was sie tun, nicht nach dem ersten Entwurf: `bolt` (`frostbolt`), `wave` (`waterWave`), `pillars` (`blizzard`); die Config hat je Mechanik eine Sub-Resource und eine `@export_group` (Bewegung, Wut, Geschoss, Welle, Säulen, Phasen).
**Warum:** Regel 8: Nichts, was sich balancieren lässt, steht im Code.

## Warlock: Hitbox-Versatz und tote Werte (Phase 7c)
**Referenz:** `WARLOCK_CONFIG.hitbox` hat `offsetXPx` und `offsetYPx` (beide 0), gelesen wird nur `radiusPx`. `cast.releaseFrame`, `cast.syncAbilityToReleaseFrame` und `pillar.displayName` liest niemand, `isPointInZone` und `HazardZone.radius` sind im Warlock ungenutzt (die Säulen prüfen die Ellipse).
**Hier:** `WarlockShapes.get_boss_hitbox` verschiebt den Kreis um `hitbox_offset_px` mal Skalierung (bei 0 ändert sich nichts); Die drei ungenutzten Werte stehen 1:1 in der Gruppe „Nicht benutzt“ der `WarlockVisualConfig` (wie in 7b beim Feuerball), `isPointInZone` und der Radius der Zone sind als `HazardZone.contains_point` mit portiert.
**Warum:** Ein Versatz, den die Config anbietet und den kein Code liest, wäre ein stiller Fehler; ein Wert 1:1 zu übernehmen, den niemand liest, ist der Auftrag „1:1“. Ob die toten Werte raus sollen, entscheidet Daniel (Frage in `PLAN.md`, Ergebnis 7b).

## Warlock: Tod und Sieg (Phase 7c, Frage 1)
**Referenz:** Der Boss hat keinen Tod-Clip: Bei `hp <= 0` endet der Kampf sofort mit Sieg; `files.death` ist nur die Quelle des Geschoss-Bildes (Bild 9 von `Warlock_Death.png`).
**Hier:** `WarlockVisualConfig.death` ist ein Clip aus den Bildern 1–7 derselben Datei bei 8 fps, einmal, und bleibt auf dem letzten Bild (Annahme; Alternative alle 11 Bilder). Ein besiegter Boss (`WarlockBoss.take_damage` mit 0 Leben) meldet `defeated` einmal, der Körper spielt `death`, Geschosse, Wellen und Säulen verschwinden, und er bewegt sich, schießt und trifft nicht mehr (`advance` gibt 0 zurück); in der Arena ist er kein Ziel des Feuerballs mehr, ein Fehlschuss heilt ihn nicht, und der Kontakt tut nichts. Das Ergebnis des Kampfes (Sieg, Beute) folgt in 7d.
**Warum:** Der Auftrag zu 7c verlangt `death`; ein Boss, der nach dem Sieg weiterschießt, wäre ein Fehler, den die Referenz nur nicht zeigt, weil dort der Kampf endet.

## Warlock: Teile statt Durchreichen, Zufall als Parameter (Phase 7c, Regel 5)
**Referenz:** `WarlockBoss.update` (`warlock.behavior.ts`) mischt Takt, Zielwahl, Treffer, Pixi-Sprites und `Math.random()` (Abstand der Geschosse, Ziel der Bewegung, Ort der Säulen).
**Hier:** `WarlockBossState` (Domain) setzt die Teile zusammen: `BossMover`, `BossPhase`/`HpThresholdPhase`, `WarlockBoltAbility`, `WarlockWaveAbility`, `WarlockPillarAbility` (je mit Takt, Zielen, Treffer, Ausklingen) und `WarlockAnimation`; ein Frame (`advance(delta_ms, player, arena_size, rng)`) läuft in der Reihenfolge der Referenz (Bewegung, Phase, Animationsuhr, Geschoss, Welle ab Phase 2, Säulen ab Phase 3, Blick) und gibt den Schaden an der Figur zurück. Alle drei Zufallsquellen sind `RandomNumberGenerator`-Parameter in derselben Reihenfolge der Würfe (erst x, dann y); Tests würfeln mit einem zweiten Generator gleichen Seeds nach und halten so die Zahl der Würfe fest. Die Fähigkeiten sind Teile, die man abfragt (`get_bolt_ability().get_bolts()` usw.), nicht einzeln durchgereichte Felder. `WarlockBoss` (Szene) führt aus: Ansichten je Geschoss, Welle, Säule und Ausklingen nach Id nachhalten (anlegen, aktualisieren, `remove_child` und `queue_free`), Körper und Leiste setzen, Debug-Overlay.
**Warum:** Regel 5 und 10; der Auftrag zu 7c trennt „Takt, Ziel, Schaden in `domain/`“ von „Spawnen, Bewegen, Zeichnen in der Szene“. **Randfall der Referenz, bewusst übernommen:** Im Frame des Phasenwechsels bewegt sich der Boss noch mit der alten Geschwindigkeit (die Wut gilt erst im nächsten Frame), und die Welle bei einem Sprung von 100 % auf 20 % beginnt trotzdem sofort, weil ihr Timer bei 0 startet.

## Boss in der Arena: Kontakt, Leiste, kein Übungsziel (Phase 7c)
**Referenz:** `BossGame.update` ruft `warlock.update`, wendet den Schaden der Angriffe ohne Prüfung auf Unverwundbarkeit an (`applyDamageToPlayer`), prüft dann den Kontakt (`updateContactDamage`: Abstand der Kreise `<=` Radius des Boss + Radius der Figur und nicht unverwundbar: `contactDamage` 10 und `contactInvulnerabilitySeconds` 1) und danach den Feuerball (`applyDamageToBoss`, `applyMissHealToBoss`). Die Lebensleiste der Figur zeichnet `entityHealthBar.visuals.ts`.
**Hier:** `BossArena._advance_boss` macht dasselbe in derselben Reihenfolge; die Entscheidung ist `ContactDamage.is_hit(boss, figur, ist_unverwundbar)` (Domain, reine Kreis-Mathematik), der Schaden der Angriffe geht über `_damage_player` auf `PlayerVitals` und `player_hp_changed`. Der Boss kommt als `boss_scene` in die Arena (Ebene zwischen Boden und Figur); mit Boss gibt es **kein Übungsziel und keine Anzeige oben links** (der Hinweis in „Für 7c“ aus 7b sah es anders vor: Das Ziel bleibe im Debug-Build, der Boss ersetze nur das Ziel der Waffe; die Waffe nimmt aber genau ein Ziel, und zwei Gegner mit eigenen Zählern in derselben Arena zeigten nur Verwirrung); das Ziel der Waffe ist der Kreis des Boss (`null`, solange er besiegt ist). Dazu eine Leiste über der Figur (`%PlayerHealthBar`, Maße aus `PlayerCombatConfig.health_bar`), ohne die der Schaden nicht zu sehen wäre; der Boss hat dieselbe Szene (`EntityHealthBar`). `H` schaltet die Hitboxen des Boss mit um (nur im Debug-Build). Ein Frame der Arena deckelt das Delta auf `max_frame_delta_ms`, der Boss bekommt das gedeckelte.
**Warum:** Regel 5 und 10; die Leiste und das fehlende Ziel sind Folgen des Kampfes, den 7d vervollständigt. **Randfall der Referenz:** Der Kontakt trifft in der Praxis am Rand (Abstand genau 73): Der Mover schiebt den Boss aus der Hitbox der Figur hinaus auf den Mindestabstand, und die Prüfung zählt den Abstand mit `<=`. Tests stellen die Figur darum so, dass die Rechnung mit 32 Bit exakt aufgeht (40 unter dem Boss: Er landet auf y = 473,5, Abstand 73).

## Kampfablauf als Zustand der Domain (Phase 7d, Regel 5)
**Referenz:** `BossGame.ts` führt den Ablauf mit Feldern und Verzweigungen im Pixi-Ticker (`ended`, `defeatDelayRemainingMs`, `finish("victory" | "defeat")`, `beginDefeat`, `updateDefeatSequence`); `BossArenaScreen.tsx` hat dazu `ArenaPhase` (`idle`, `running`, `result`). Beim Sieg endet der Kampf sofort und der Ergebnis-Bildschirm erscheint im selben Frame; beim Tod der Figur wartet er `death.delayResultScreenMs` (1200 ms). Ein Sieg im selben Frame wie ein Tod gewinnt (`finish("victory")` ist nicht gesperrt).
**Hier:** `BossEncounter` (`src/domain/combat/boss_encounter.gd`) ist die Zustandsfolge bereit → läuft → Sieg oder Niederlage → Ergebnis; die Arena meldet (`report_victory`, `report_defeat`), spielt die Animationen und zeigt den Bildschirm. Die erste Entscheidung gilt; das Ergebnis erreicht der Kampf nur über `advance`, und `advance` meldet es genau einmal, damit das Buchen nur einmal geschieht. Die Arena entscheidet am **Ende des Frames** (Boss 0 Leben = Sieg vor Figur 0 Leben = Niederlage), so gewinnt wie in der Referenz ein Sieg im selben Frame; den Schuss im Frame des Todes sperrt `_is_fighting` (die Referenz sperrt `tryFireAtAim` mit dem Beginn der Niederlage). Mit der Entscheidung ist die Eingabe gesperrt (Bewegung, Schuss, Blink), das Fadenkreuz gibt den Mauszeiger zurück, das Flackern endet. Im Nachlauf laufen Boss und Feuerbälle weiter (außer `death_freezes_world`), treffen nicht mehr und heilen nicht; beim Ergebnis steht die Welt still, nur Feuerbälle in der Luft fliegen aus. **Abweichung:** Auch der **Sieg wartet** (`BossEncounterConfig.victory_result_delay_ms`, 1200 ms), damit der `death`-Clip des Boss (875 ms, Annahme aus 7c) zu sehen ist; in der Referenz hat der Boss keine Todesanimation und der Bildschirm kommt sofort. „Bereit“ ist der Zustand vor `start()`: Die Arena beginnt den Kampf beim Öffnen (wie in 7a bis 7c), die Referenz hat davor ein Panel mit Hinweis und „Kampf starten“, das es hier nicht gibt (der Hinweis steht im Kampf, siehe unten).
**Warum:** Regel 5 (Entscheidung von Aktion trennen) und Regel 4 (kein Ergebnis ohne Entscheidung, kein zweites Ergebnis). Die Wartezeit nach dem Sieg ist ein Config-Wert (Regel 8) und lässt sich auf 0 stellen.

## Ergebnis buchen: erst am Ende (Phase 7d, Beschlüsse 9 und 22)
**Referenz:** `BossMinigamePanel.handleEncounterEnd` ruft `reportBossEncounterResult` (Server-Tabelle) und `recordCombatTotals` (Schaden, Dungeon-Kills 0) und bei einem Sieg die Beute.
**Hier:** Beim Erreichen des Ergebnisses bucht die Arena zwei Aktionen des `GameState`: `record_combat_totals(CombatRunTotals.create(damage_dealt, 0))` (der Schaden zählt auch bei einer Niederlage) und die neue `record_boss_result(boss_id, is_victory)` (ein Versuch, bei einem Sieg zusätzlich ein Sieg in `boss_records`, `BossRecord.add_result_to_records`, neuer Code `BOSS_RESULT_UNKNOWN_BOSS` für einen Boss ohne Beutetabelle); die zweite meldet `boss_records_changed`, auf das der `AccountStatsPanel` hört (auch `_adopt` meldet es). Der `SaveService` speichert nach jeder Aktion. **Während des Kampfes und in der Wartezeit ändert sich nichts**: Ein Absturz oder Esc kostet nur diesen Kampf, die Datei bleibt Byte für Byte, wie sie war (Integrationstests mit echter Datei in einem Temp-Verzeichnis). Ein Fehlschlag beim Buchen wird mit Code geloggt, der Bildschirm kommt trotzdem. **Offen:** Zwei Aktionen heißen zwei Schreibvorgänge; ein Absturz dazwischen bucht den Schaden ohne Versuch (winziges Fenster). Eine einzige Aktion wäre sauberer (Frage in `PLAN.md`).
**Warum:** Beschluss 22 (gespeichert wird bei Lauf- oder Kampfende) und der Auftrag zu 7d (während des Kampfes speichert nichts, ein Absturz verliert nur diesen Kampf).

## Ergebnis-Bildschirm, Wiederholen und Zurück (Phase 7d)
**Referenz:** Das Panel „Sieg!“ oder „Niederlage“ in `BossArenaScreen.tsx` hat nur „Zurück“, das zur Seite mit dem Knopf „Kampf starten“ führt.
**Hier:** `BossResultScreen` (eine Szene in einer `CanvasLayer` der Arena, die die Kamera nicht mitzoomt) zeigt Überschrift, Satz, nach einem Sieg die Beute-Auswahl und die Knöpfe „Wiederholen“ (neu) und „Zurück“; er meldet beide als Signal, die Arena reicht sie als `restart_requested` (neu in `FullscreenFeature`) und `exit_requested` weiter. „Wiederholen“ ersetzt die Arena in der Hauptszene durch eine **neue Instanz** desselben Eintrags (wie schon in 7c festgehalten: ein Neustart ist eine neue Instanz): So beginnen Figur, Boss, Feuerbälle und Abklingzeiten frisch, ohne dass sich die Arena Stück für Stück zurücksetzt. Die Wünsche einer Szene gelten nur ihr selbst (`bind`): Eine Szene, die schon ersetzt ist und im selben Bild noch einmal fragt, trifft ihre Nachfolgerin nicht. Der Bildschirm ist, wie ein Panel, der einzige Teil, der den `GameState` anfasst (Beschluss 35). Die Texte stehen in `BossEncounterUiConfig` (Regel 8).
**Warum:** Der Auftrag zu 7d („Wiederholen und Zurück zur Hauptszene“) und Regel 10 (Call down, signal up).

## Beute-Auswahl: Zustand, Abholen, offene Frage (Phase 7d)
**Referenz:** `useBossLootOffer` hält die Auswahl als React-State in `BossMinigamePanel` (`choosing`, `claiming`, `failed` mit Meldung, `claimed` mit Item); `BossLootChoice` zeigt Karten mit Symbol, Name, Ausrüstungsart und `ItemStatList`. Eine nicht abgeholte Auswahl (z. B. volles Lager) bleibt auch nach dem Schließen des Sieg-Overlays auf der Seite stehen, damit man Platz schaffen und danach wählen kann. `chooseItem` prüft nicht, ob das Item angeboten wurde.
**Hier:** `BossLootOffer` (`src/domain/boss_loot_offer.gd`) hat dieselben vier Zustände; `roll` zieht das Angebot mit `roll_boss_loot_offer` und dem `RandomNumberGenerator` der Arena (`null`, wenn nichts fallen kann), `begin_claim` sperrt die Auswahl und **lehnt ein Item ab, das nicht angeboten wurde**, `finish_claim` übernimmt das `Outcome` von `GameState.claim_boss_loot`: Erfolg ist `CLAIMED`, ein Fehlschlag lässt die Auswahl offen (`FAILED`, Code und Meldung der Domain bleiben, z. B. „Im Lager ist kein Platz mehr für dieses Item.“). `BossLootChoice` mit `BossLootCard` zeigt den Zustand und meldet `item_chosen`; die vier Tests der Referenz sind Szenen-Tests (`tests/features/test_boss_loot_choice.gd`). Ein volles Lager ist ein gewöhnlicher Fall und wird nur gezeigt, jeder andere Fehlschlag (unbekannter Boss, Item nicht in der Beute, kein Spiel) wird mit Code und IDs geloggt. **Abweichung und offene Frage:** Das Angebot lebt im Ergebnis-Bildschirm, nicht auf einer Seite, die stehen bleibt, und nicht im Spielstand: **Wer den Bildschirm verlässt, verliert die Beute**; bei vollem Lager lässt sich im Kampf-Bildschirm kein Platz schaffen (nur das andere Item, falls es noch passt, und ein Hinweistext sagt, wie lange die Auswahl offen bleibt). Ein Absturz nach dem Ergebnis, aber vor der Wahl verliert sie ebenfalls (ein Test hält das fest). Vorschlag in `PLAN.md`: das Angebot als Sitzungszustand im `GameState` halten und beim nächsten Öffnen der Arena zuerst zeigen, oder im Spielstand speichern.
**Warum:** Der Auftrag zu 7d begrenzt die Auswahl auf den Bildschirm („bleibt die Auswahl offen und zeigt eine verständliche Meldung“); die Persistenz über das Verlassen hinaus ist eine Entscheidung (Spielstand-Schema oder Sitzungszustand), die bei Daniel liegt.

## Hinweistext im Kampf und deutsche Tastennamen (Phase 7d, Beschluss 13)
**Referenz:** Der Text steht fest in `BossMinigamePanel.tsx` („Linksklick oder Leertaste zum Werfen“, im Code feuert nur der Linksklick); ein Bildschirm-Knopf ruft `throwFireball()`.
**Hier:** Der Hinweis steht im Kampf unten am Bildschirm (`HudLayer`, fängt keine Klicks, verschwindet mit der Entscheidung) und lautet „Bewegen: WASD · Zielen: Maus · Feuerball: Linksklick (halten: Dauerfeuer) · Blink: Leertaste (in Laufrichtung) · Verlassen: Esc“. Der Satz ist eine Vorlage in `BossEncounterUiConfig` (vier Platzhalter, geprüft), die **Tasten setzt `InputActionText` aus der InputMap ein** (Regel 3): Wer die Belegung ändert, ändert den Hinweis mit (Tests mit umbelegten Actions). `InputActionText` nennt dafür Leertaste, Linksklick, Rechtsklick, Mittelklick und Esc auf Deutsch (`GERMAN_NAMES`, je Teil eines „Ctrl+Space“), kennt Actions, die an den Tastencode gebunden sind (`ui_cancel`; `as_text_physical_keycode` gibt dort „(unset)“) und fasst die vier Bewegungstasten zu „WASD“ zusammen (`get_keys_text`). Den Bildschirm-Knopf gibt es nicht mehr; ein Test prüft, dass die Arena außerhalb des Ergebnis-Bildschirms keinen Button hat. Der Hinweis steht im Kampf, weil es hier kein Panel „Boss-Kampf: Warlock“ vor dem Kampf gibt (der Boss-Knopf öffnet die Arena sofort).
**Warum:** Beschluss 13 (Linksklick = Feuerball, Leertaste = Blink) und Regel 3 (Eingaben nur über InputMap-Actions, nie feste Tasten im Verhaltenscode).
**Später entfernt:** Den Hinweistext im Kampf gibt es nicht mehr (Wunsch des Spielers). Die Tasten nennt die Fähigkeitenleiste unten (`AbilityBar`, `AbilityBarConfig`: Symbol und Taste je Fähigkeit, Rechtsklick und 1–3 vorbereitet); `hint_format` ist aus der `BossEncounterUiConfig` gestrichen. `InputActionText` bleibt (die Leiste nutzt es), ebenso der Test, dass es keinen Knopf zum Werfen gibt.

## Esc im Kampf: Pausenmenü (nach Phase 7d)
**Referenz:** Der Knopf „Aufgeben“ (`forfeit()`) beendet den Kampf als Niederlage; Esc hat keine Funktion.
**Hier:** Esc (Action `ui_cancel`) pausiert den laufenden Kampf (`get_tree().paused`) und öffnet das Pausenmenü (seit 8c `PauseMenu` in `src/ui/`, derselbe Baustein wie im Dungeon; vorher `BossPauseMenu`; `PROCESS_MODE_WHEN_PAUSED`) mit „Weiterspielen“ (oder wieder Esc) und „Aufgeben“. Aufgeben ist eine Niederlage wie bei 0 Leben: Die Figur stirbt, nach der Wartezeit kommt der Ergebnis-Bildschirm, gebucht werden Versuch und Schaden. Nach der Entscheidung (Nachlauf, Ergebnis-Bildschirm) schließt Esc die Arena wie bisher sofort. Verlässt die Arena den Baum, hebt sie die Pause auf. Die Texte stehen seit 8c in der `PauseMenuUiConfig` (vorher Gruppe „Pause“ der `BossEncounterUiConfig`).
**Warum:** Ein Aufgeben, das als Niederlage zählt, braucht ein Menü, damit ein versehentlicher Druck keinen Versuch kostet; das Pausenmenü ersetzt das sofortige Verlassen mitten im Kampf (7a bis 7d), das nichts buchte.

## Richtungs-Sprites im Dungeon (Phase 8, Beschluss 14)
**Referenz:** `model/direction.ts` (8 Sektoren, `direction.test.ts` mit 15 Tests), `enemySprite.visuals.ts` und `DUNGEON_SPRITE_DEFS` (einziger Eintrag `goblin` mit 8 Richtungs-PNGs).
**Hier:** Alle drei entfallen. Phase 8a hat 10 statt 11 Testdateien, die Testzahl sinkt um 15 (135 → 120).
**Warum:** Ungenutzt. Der Ordner `public/assets/enemies/goblin/` existiert nicht mehr, und kein Gegner in `dungeon-enemies.config.ts` setzt `spriteId` (alle nutzen `animatedSpriteId`).

## Tilemap (Phase 8, Beschluss 15)
**Referenz:** `DUNGEON_TILEMAP_CONFIG` (Default `enabled: false`), `shared/tilemap/*` (3 Tests), `public/assets/tilemap/` (`dungeon_arena.tmj`, 3 Tilesets, 61 Objekt-PNGs), `tools/generate-arena-map.mjs`, `objects-catalog.json`.
**Hier:** Zurückgestellt, nicht Teil von Phase 8. Der Dungeon-Hintergrund ist eine einfarbige Fläche, `backgroundColor` (0x3a3a3a) wandert in die `DungeonConfig`. Tilemap-Assets, `shared/tilemap`, `generate-arena-map.mjs` und die 3 Tilemap-Tests werden nicht portiert und nicht kopiert. Neubewertung frühestens nach Phase 9; ein Addon nur nach Rückfrage.
**Warum:** Im Referenzprojekt ist die Tilemap per Default aus (leere Map in `backgroundColor`), die einfarbige Fläche entspricht also dem Default-Verhalten. Das spart Addon, Konverter oder Neuaufbau in der größten Phase.

## Dungeon: Modell und Config (Phase 8a)
**Referenz:** `features/dungeon/model/`, `config/` (ohne Tilemap und 8-Richtungs-Sprites, siehe oben); 120 Tests.
**Hier:** Bewusste Abweichungen, jede mit Test:
- **Schaden als Faktor (Regel 9).** `baseDamage` steht in der Referenz als `STAT_RANGES.attackDamage.default` (Feuerwelle ×1, Flammenmantel ×0,35, Meteorschauer ×1,5). Eine `.tres` kann keinen Ausdruck speichern, ein fester Wert liefe beim Umstellen des Basiswerts auseinander. Die Config hat deshalb ein Vielfaches des Basiswerts (`base_damage_factor`, `base_damage_per_tick_factor`), der Basiswert kommt als `attack_damage_baseline` in `AbilityCharacterStats` (aus `CharacterConfig.attack_damage.default_value`). Die zwei Referenz-Tests zur Kopplung laufen gegen die echte Config und mit jedem Basiswert.
- **Effekte als Klassen, kein Typ-Text.** Die 12 Varianten von `AbilityUpgradeEffect` sind eine abstrakte Basis mit je einer Klasse; statt `effect.type === …` in drei Berechnungen trägt jeder Effekt sich selbst in eine `AbilityEffectTally` ein (`accumulate_into`). Die Regeln der Referenz stecken dort: Abklingzeit multipliziert, Prozente und Mengen addieren, Winkel/Faktor/Tabelle/Explosion gibt der erste Stapel vor. Die Abklingzeit multipliziert die Faktoren der Upgrades zuerst und dann die Basis (Referenz: schrittweise); das kann in der letzten Stelle abweichen. `appliesToAbilityId: string | "any"` ist das Enum `AbilityUpgradeOption.Scope`, `unlockAbility` kann den Feuerball nicht nennen (`UnlockAbilityEffect.Unlockable`).
- **Sonderwerte statt „weggelassen“:** `max_picks_per_run` 0 = unbegrenzt, `requires_upgrade_id` leer = keine Voraussetzung, `end_at_sec` INF = bis zum Dungeon-Ende, `max_alive` 0 = unbegrenzt. Jedes mit Tooltip und Test.
- **`behavior` und `aoeRadiusPx` nicht portiert.** `AbilityDef.behavior` (`aoe | singleTarget | piercing`) und `aoeRadiusPx` liest in der Referenz nichts (nur Durchreichen in `computeEffectiveAbilityStats`); die einzige Def ist `singleTarget`. Fehlen sie, braucht es keine Unterklasse für `aoe`.
- **Meteor-Zustand ist `HazardZone`.** `MeteorStrike` und `tickMeteorStrikes` sind dieselbe Zustandsmaschine wie die Gefahrenzone des Boss-Kampfs (Warnung, aktiv, weg, Treffer höchstens einmal). Die 5 Tests laufen gegen `HazardZone`; das Feld `has_hit_player` heißt dort jetzt `has_hit` (eigener Commit).
- **Würfe mit reinem Kern.** Ein `RandomNumberGenerator` lässt sich nicht auf genau 0, 0,5 oder 1 setzen, die Referenz-Tests brauchen aber solche Werte. `MeteorSpawnPosition.find_valid` und `EnemyDrops.roll` würfeln mit dem Generator und rufen einen reinen Kern auf, der die Würfe als Liste bekommt (`place_from_rolls`, `roll_from_rolls`); die Referenz-Tests laufen gegen den Kern, Seeds prüfen die Verbindung. Folge: Die Platzierung würfelt immer alle 20 Versuche (40 Würfe), ein Drop-Eintrag immer zwei Würfe (Referenz: lazy). Die Verteilung ist dieselbe. `LevelUpChoices.pick_random_subset` mischt mit `randi_range(0, i)`: `randf()` kann 1,0 liefern (Referenz: `Math.random()` nie), der Index läge dann außerhalb. Aus demselben Grund gelten `drop_chance_percent` 100 und die Höchstmenge auch bei einem Wurf von genau 1,0.
- **Wellen und Endbedingung als Klassen** (`DungeonWaveDef`, `WaveSpawnEntryDef`, `DungeonEndCondition` mit `SurvivalTimerEndCondition`, `PlayerDeathEndCondition`, `DefeatAllEnemiesEndCondition`). Die Config nutzt nur die dritte; die anderen zwei sind portiert, weil `checkEndCondition` sie kennt. `is_met` ersetzt den Vergleich des Typ-Texts. **Neu:** `DefeatAllEnemiesEndCondition.find_wave_problems` meldet, wenn eine Welle nach `last_wave_ends_at_sec` endet oder kein Ende hat (die Referenz verlässt sich auf einen Kommentar: „passe diesen Wert mit an“).
- **Gegner:** `EnemyDef` ist abstrakt mit `MeleeEnemyDef`, `RangedEnemyDef`, `MageEnemyDef`; IDs 1:1. Das Sprite hängt direkt am Gegner (`sprite`) statt über `animatedSpriteId` an einer Tabelle (`DUNGEON_ANIMATED_SPRITE_DEFS` entfällt). `placeholderColor` heißt `death_puff_color` (den Strichmenschen-Platzhalter gibt es nicht). `hitbox.shape: "circle"` entfällt (es gibt nur Kreise), der Pfeil-Radius `null` (Rückfall) ebenso: Der Wert steht immer. Der Sprite-Ordner heißt wie in der Referenz `assets/enemies/<Gegner>/`.
- **Assets schon in 8a.** `SpriteClipDef.validate` prüft Bildnummern gegen das echte Sheet; ohne die Dateien wäre die Config nicht prüfbar. Kopiert sind die drei Gegner-Ordner und `exp_orb/` (byte-identisch); `Arrow01(32x32).png` fehlt noch (8b, falls die Pfeil-Grafik des Schützen sie braucht; die Config nutzt `Archer_Arrow.png`).
- **Dev-Schalter nur im Debug-Build:** `DungeonDevConfig.get_disabled_ability_ids(is_debug_build)` und `get_starting_xp(is_debug_build)`; der Aufrufer gibt `OS.is_debug_build()` mit (Regel 5). In einem Release-Build liefern beide „nichts“, auch wenn jemand einen Wert vergessen hat.
- **Aus `DungeonWorld.ts` vorgezogen:** `DungeonConfig.get_xp_threshold(level)` (`currentLevelXpThreshold`: der Eintrag der Tabelle, danach der letzte). Der Rest von `gainXp` kommt mit 8b.
- **Strengere Prüfung als die Referenz** (`validate()`, die Referenz prüft nur die Drops): Pflichtfelder, Wertebereiche, Verweise (Wellen nennen Gegner, die es gibt; `requires_upgrade_id` nennt eine Option; Drops nennen Rohstoffe, die es gibt; Bildnummern liegen im Sheet).
- **`ConfigChecks`** (neu): die wiederkehrenden Zahlenprüfungen der Configs an einer Stelle (positiv, nicht negativ, Bereich).
- **Nicht portiert:** `getActiveDungeonAbilityId` ist die Konstante `DungeonAbility.BASE_ABILITY`; `rollEnemyDrops`' `random: () => number` und `pickRandomSubset`'s Standard-`Math.random` entfallen (Parameter ist der Generator); `pickRandomSubset` ist nicht generisch (nur für Optionen, typisiert).
**Warum:** Regel 4 (Klassen statt optionaler Felder), 5 (Zufall und Basiswerte als Parameter), 8 (jeder Wert einzeln) und 9 (Schaden aus den Endwerten).

## Dungeon: Engine und Controller (Phase 8b)
**Referenz:** `engine/DungeonWorld.ts`, `EnemyController.ts`, `AbilityController.ts`, `FirewaveController.ts`, `FlameCloakController.ts`, `MeteorShowerController.ts`, `ExpOrbController.ts`, `ItemDropController.ts` und die `*.visuals.ts` der Gegner.
**Hier:** Bewusste Abweichungen (aus „Ergebnis 8b“ in `PLAN.md` übernommen):
- **Konstanten als Config-Werte (Regel 8):** Hysterese 15 beim Abstandhalten und Pfeil-Rand 60 (`DungeonConfig`), Debug-Farben (`DungeonConfig`), Randfarbe 0x050506, Ring der Feuerwelle (Deckkraft 0,8, Wachstum 0,15), Meteor-Strich 3 und Deckkräfte 0,7/0,55, Schrumpfen 0,8 der Orbs.
- **Bewegung der Orbs und Items aus Phase 9 vorgezogen** (`expOrbFx.ts`, `effects.config.ts` `expOrb`/`itemDrop` → `LootMotionConfig`), ohne Partikel. Phase 9 hat damit 11 Tests weniger.
- **Effekte des `EffectsManager` fehlen bis Phase 9:** Treffer-Blitz, Partikel, Hitstop, Kamerawackeln, Schatten, Laser-Puls, Pfeil-Spur, Schnitt-Effekt des Skeletts, `playOnPierce` und `scaleToAoeRadius` des Einschlags (beide in der Referenz aus).
- **Animation der Gegner zählt die Domain** (sie entscheidet Treffer- und Freigabebild); die Szene setzt nur `region_rect`, kein `AnimatedSprite2D` je Gegner.
- **Tiefe über `z_index` = Fuß-y** (Gegner und Figur auf derselben Skala), Leichen in einer Ebene darunter, Effekte darüber.
- **Blick des Magiers zur Strahlseite** über das Vorzeichen von x statt `cos(Winkel) >= 0` (32-Bit-Winkel: senkrecht wäre sonst links).
- **Gestrichen:** das unerreichbare Zurücksetzen des wartenden Pfeils am Clip-Ende (`arrowReleasePending = false`); das Freigabebild liegt laut Prüfung immer im Clip.
- **`maxCorpses` 0 heißt keine Leiche** (die Referenz liefe in eine Endlosschleife).
- **Esc gab im Dungeon sofort auf** (Lauf endet wie mit dem Tod, Beute wird gebucht, die Welt schließt; die Referenz hatte einen Knopf „Verlassen“). Ab 8c ersetzt durch das Pausenmenü des Boss-Kampfs.
- **Dev-Schalter und Hitbox-Debug nur im Debug-Build** (wie in 8a angelegt).
- **Kein Pooling:** Die Messung mit 150 Gegnern (Mittel 7,4 ms je Bild) verlangt es nicht (M16).
**Warum:** Regel 5 und 8; die Effekte gehören zu Phase 9, die Messung entscheidet über Pooling.

## Dungeon: Oberfläche und Ablauf (Phase 8c)
**Referenz:** `ui/DungeonScreen.tsx` (Phasen `idle`, `running`, `levelUp`, `result` in `dungeonRunSlice.ts`), `DungeonStartScreen.tsx` (eine Seite der Navigation mit „Dungeon betreten“), `DungeonHud.tsx` (Leben, Zeit, Welle, Kills, EXP-Leiste; Knöpfe „Vollbild“ und „Verlassen“), `LevelUpOverlay.tsx` (Karten mit Name und Beschreibung), `DungeonResultScreen.tsx` (Dauer, Level, Kills, Beute, „Zurück“). Gebucht wird in `onEnd` (`collectDungeonLoot`, dann `recordCombatTotals`), ohne Schutz gegen ein zweites Ende.
**Hier:**
- **Ein Ablauf in der Welt.** `DungeonWorld` ist die Vollbild-Szene des Eintrags „Dungeon“ und hat alle Bildschirme als Ebenen (`DungeonStartScreen`, `DungeonHud`, `LevelUpOverlay`, `DungeonResultScreen`, `PauseMenu`). Der Zustand ist `DungeonRun` (Phasen `READY`, `RUNNING`, `DYING`, `ENDED`); `levelUp` ist kein Zustand des Laufs, sondern die offene Auswahl der Welt. Der Start-Bildschirm liegt über der stillen, abgedunkelten Welt statt auf einer Seite der Navigation und hat „Zurück“ (neu).
- **Wiederholen** (neu, wie im Boss-Kampf) ersetzt die Welt durch eine neue Instanz; die Hauptszene setzt `FullscreenFeature.opened_as_restart`, und der neue Lauf beginnt sofort ohne Start-Bildschirm.
- **Pausenmenü statt „Verlassen“.** Esc pausiert mit dem Menü des Boss-Kampfs (`PauseMenu`, ein Baustein für beide); „Aufgeben“ beendet den Lauf sofort wie mit dem Tod, bucht Beute, Kills und Schaden und zeigt das Ergebnis (in 8b schloss Esc die Welt sofort). Vor dem Start und nach dem Ende schließt Esc, **während des Todes tut es nichts** (das Ergebnis kommt nach `death_result_delay_ms`), während eines Level-ups gibt es keine Pause (das Level-up pausiert schon). Aufgeben nach dem Tod geht nicht (`DungeonRun.forfeit` nur im laufenden Lauf; die Referenz ließe `forfeit` in der Todesphase zu).
- **Genau einmal buchen.** `DungeonRun.take_result()` gibt das Ergebnis nur beim ersten Aufruf nach dem Ende heraus; die Welt bucht darauf, ohne eigenen Merker (Muster von `BossEncounter.advance`). Tests decken Esc im Tod, Aufgeben nach dem Tod, Frames/Esc/Aufgeben nach dem Ende und die echte Datei ab.
- **Stärke auf der Karte** (neu): Unter dem Namen steht die Stärke des Effekts („+5 % Schaden“, „+2 Feuerbälle (±30°)“, „Explosion: Radius 80, 60 % Schaden“), aus den Zahlen des Effekts (`describe_strength`), nie aus einem zweiten Wert. Die Überschrift nennt das Level des Angebots (bei gestauten Level-ups das jeweilige). Bedienung: Klick, oder Pfeiltasten (`ui_left`/`ui_right`, der Fokus bleibt in der Reihe) und Enter (`ui_accept`); ohne `pause_on_level_up` läuft das Overlay mit `PROCESS_MODE_ALWAYS`, sonst nähme es keine Wahl an.
- **HUD:** zusätzlich die lebenden Gegner und ein Hinweis „Pause: Esc“; die Symbole ⏱ und ☠ der Referenz stehen als „Zeit“ und „Kills“ (die Schrift hat sie nicht). Der Knopf „Vollbild“ entfällt (F11/Alt+Enter seit 5b). Nachlauf der Lebensleiste, Puls der EXP-Leiste und das Einfahren der Karten sind Effekte von Phase 9.
- **Ergebnis:** zusätzlich der Schaden, Symbol und Menge je Item in der Reihenfolge der Items, „Keine Beute eingesammelt.“ statt einer fehlenden Zeile, „Wiederholen“.
- **Texte als Config** (`DungeonUiConfig`, Regel 8) mit benannten Platzhaltern (`{hp}`, `{percent}`), weil viele Texte ein Prozentzeichen haben; die Tasten setzt `InputActionText` ein (Bewegen, Pause, Pfeile, Enter). Dass der Feuerball im Dungeon von selbst zielt, steht in der Einleitung.
**Warum:** Der Auftrag zu 8c (ein Pausenmenü für beide Läufe, einmaliges Buchen mit Tests, Stärke aus der Config, Tasten aus der InputMap) und Regel 4/5/10 (Zustand in der Domain, Entscheidung getrennt, Call down, signal up).

## Schmelzen ohne Produktionszeit (Phase 4a, Beschluss 20)
**Referenz:** Schmelzen läuft über die Zeit-Engine (`processing.ts`): `recipes.config.ts` gibt jedem Rezept eine `action_duration_seconds` (300, 600 und 900 s). Nur die Schmiede stellt sofort her (`smithingCraft.ts`).
**Hier:** Schmelzen ist wie Schmieden ein sofortiges Herstellen ohne Produktionszeit (`plan_smelting_craft`/`apply_smelting_craft`, Vorbild `smithingCraft.ts`, Tests neu geschrieben). Eingabe, Ausgabe, Level-Anforderung und XP bleiben 1:1 aus `recipes.config.ts`, `action_duration_seconds` entfällt.
**Warum:** Es gibt keinen Tick und keinen laufenden Fortschritt mehr; beide Handwerke arbeiten damit gleich.

## Erz nur aus Dungeon-Drops (Phase 2/8, Beschluss 21)
**Referenz:** Erz entsteht beim Bergbau (`gatheringNodes.config.ts`: Kupfer-, Eisen- und Mithril-Erz) und zusätzlich als Dungeon-Drop. Die Gegner in `dungeon-enemies.config.ts` droppen heute nur `raw_ore_copper` und `ingot_copper`.
**Hier:** Erz kommt nur aus Dungeon-Drops. Die Schmelz-Rezepte für Eisen- und Mithril-Erz bleiben als Config-Daten erhalten, sind aber unerreichbar, bis ein Gegner das Erz droppt. Die Drops stellt Daniel später in der Gegner-Config ein.
**Warum:** Der Bergbau entfällt, der Dungeon ist die einzige Rohstoffquelle. Die Rezepte als Daten zu behalten kostet nichts, und die Gegner-Config ist der Ort, an dem Drops ohnehin festgelegt werden.

## Speichern ohne Autosave-Timer (Phase 5, Beschluss 22)
**Referenz:** `autosaveIntervalMs` (10 000 ms) speichert in einem Takt; zusätzlich wird bei abgeschlossenem Zyklus, Aktions-Start und -Stopp, beim Wechsel des Tabs auf unsichtbar und bei `beforeunload` gespeichert.
**Hier:** Der `SaveService` speichert nach jeder Spieleraktion, bei Lauf- oder Kampfende, bei `NOTIFICATION_WM_CLOSE_REQUEST` und bei Fokusverlust. Kein Autosave-Timer, kein Tick.
**Warum:** Der Spielstand ändert sich nur durch Aktionen und Lauf-Ergebnisse. Ein Timer hätte nichts zu speichern, was nicht schon gespeichert ist.

## Debug-Item-Geber (Phase 5, Beschluss 23)
**Referenz:** Rohstoffe für Schmelze und Schmiede kommen aus dem Bergbau, zum Testen beschleunigt durch `devToolsConfig.actionSpeedMultiplier`. Einen Item-Geber gibt es nicht.
**Hier:** Ein Debug-Item-Geber, nur wirksam bei `OS.is_debug_build()`, gibt Erze und Barren.
**Warum:** Ohne Bergbau gibt es vor dem Dungeon keine Rohstoffquelle, Schmelze und Schmiede wären sonst nicht testbar. Dev-Funktionen gehören nur in den Debug-Build (Regel 10).

## Delta in den Echtzeit-Läufen (Phase 7/8, Beschluss 24)
**Referenz:** `gameConfig.maxTickDeltaMs` (1000 ms) deckelt das Delta des Ticks im `gameStore`.
**Hier:** Dungeon und Boss-Kampf deckeln `delta` selbst auf `max_frame_delta_ms` aus der `GameConfig` (Startwert 1000, der Referenzwert). Der `GameState` hat keinen Tick.
**Warum:** Es gibt keinen Tick mehr, aber ein Ruckler oder ein gezogenes Fenster darf in einem Echtzeit-Lauf nicht als großer Zeitsprung gutgeschrieben werden.

## Profil ohne Konto: Fortschritt zurücksetzen (Phase 6a, Beschluss 36)
**Referenz:** `ProfileScreen.tsx` zeigt Charaktername und E-Mail, bietet „Abmelden“ und den Passwort-Reset (`PasswordResetFlow.tsx`) und den `ResetProgressButton`: ein Klick öffnet die Frage („Wirklich zurücksetzen? Level, Inventar, Ausrüstung und Talente gehen unwiderruflich verloren. Dein Login bleibt bestehen.“), erst „Ja, endgültig zurücksetzen“ setzt den Spielstand serverseitig zurück (`reset-character`), „Abbrechen“ bricht ab.
**Hier:** Dasselbe zweistufige Zurücksetzen (Knopf „Fortschritt zurücksetzen“, dann die Frage mit „Ja, endgültig zurücksetzen“ und „Abbrechen“), über `GameState.reset_progress`: ein neuer Charakter mit den Starter-Items, gespeichert. **Ohne Sicherung der alten Datei** (anders als „Neu anfangen“ nach einem Ladefehler, Beschluss 29: dort ist die Datei beschädigt und gehört dem Spieler, hier hat er das Löschen ausdrücklich bestätigt). Es gibt keinen Namen, keine E-Mail, kein Abmelden und keinen Passwort-Reset (kein Konto, Regel 11). Der Text der Frage nennt keine Talente (gibt es nicht) und keinen Login. Der Zwischenzustand „resetting“ der Referenz (wartet auf den Server) entfällt, das Zurücksetzen ist sofort fertig.
**Warum:** Die Bestätigung schützt vor dem Verlust des ganzen Fortschritts; eine Sicherung wäre eine zweite Spielstand-Datei, die niemand verlangt hat.

## Gesamtlevel statt Charakter-Level (Phase 6a, Beschluss 37)
**Referenz:** `App.tsx` zeigt in der Kopfzeile „Charakter-Level N“ (`character.level`), `AccountStatsPanel.tsx` das „Gesamtlevel“ (`total_character_level`); beides ist die Summe der Skill-Level und wird von einem DB-Trigger gepflegt (`CharacterRow`, `AccountStatsViewRow`).
**Hier:** Das Gesamtlevel ist die Summe der Level von Schmelzen und Schmieden und wird bei Bedarf aus `SaveData` berechnet (`SkillSet.get_total_level()`); es gibt keinen gespeicherten Wert. Die Kopfzeile der Hauptszene und das Profil zeigen beide „Gesamtlevel N“ (der Begriff „Charakter-Level“ entfällt, damit dasselbe nicht zwei Namen hat). Die Boss-Versuche und -Siege des Profils sind die Summen über `boss_records` (Beschluss 9).
**Warum:** Lokal gibt es keinen Trigger; eine Ableitung kann nie von den Skills abweichen.

## Skills, Items und Rezepte als typisierte Klassen (Phase 2)
**Referenz:** `SkillType` ist ein String-Union mit sechs Skills (dazu `GATHERING_SKILLS` und `RECIPE_SKILLS`). `ItemDef` ist eine Union mit `item_type`, `equipment_slot` und `shape` als Zeilenliste. `RecipeDef` hat `skill_type` und `action_duration_seconds`, `SmithingRecipeDef` ist eine eigene Form.
**Hier:** `Skills.SkillType` ist ein Enum mit `SMELTING` und `SMITHING` (`src/domain/skills.gd`, wie `Stats.StatKey`). `ItemDef` ist abstrakt, `StackableItemDef` (Erze, Barren) und `GridEquipmentItemDef` (Pflichtfelder `equipment_slot`, `shape`, `stats`) sind getrennte Klassen; `consumable` entfällt, weil es kein Verbrauchsgut gibt. `RecipeDef` ist abstrakt mit `SmeltingRecipeDef` (`output_quantity`) und `SmithingRecipeDef` (genau ein Stück); der Skill ergibt sich aus der Klasse, `action_duration_seconds` entfällt. Die Form ist ein `ItemShape` mit Zellen als `Vector2i` statt `GridCell`. Die Emoji-Icons aus `equipment.config.ts` werden nicht übernommen, das Item hat nur `icon_ref`; die Darstellung folgt in Phase 5.
**Warum:** Regel 4. Ein Rohstoff mit Slot, ein Schmelz-Rezept mit Skill „smithing" oder Ausrüstung ohne Form sind nicht darstellbar. Zwei Tests der Referenz entfallen dadurch als Laufzeittest: „rejects a resource item with an equipment_slot set" (ersetzt durch eine Strukturprüfung) und „rejects a non-recipe skill_type" (ersetzt durch eine Prüfung von `get_skill_type()`).

## Config-Validierung strenger als die Referenz (Phase 2)
**Referenz:** Nur die Schmiede-Rezepte werden auf fehlende Zutaten und auf ein `required_level` im Level-Bereich geprüft. Items brauchen nur eine ID und ein `icon_ref`.
**Hier:** `RecipeDef.validate()` verlangt für beide Rezeptarten mindestens eine Zutat und ein Level von mindestens 1, `GameContent.validate()` prüft für beide `required_level` gegen das Höchstlevel des Skills. Jedes Item braucht zusätzlich einen `display_name`.
**Warum:** Dieselben Invarianten für beide Rezeptarten, Regel 8. Alle Werte der Referenz erfüllen sie.

## Mengen-Inventar, Besitz-Zählung und Levelkurve (Phase 2)
**Referenz:** `adjustInventoryQuantity(inventory, itemId, delta, slotCap)` liest `ITEM_DEFS_BY_ID` per Import und schreibt bei einer unbekannten ID `console.error`. `countItemsInGrids(...grids)` nimmt beliebig viele Raster. `leveling.ts` hat eine `DEFAULT_CURVE` (99 Level) für jeden Skill ohne eigene Kurve, `xpForNextLevel` gibt auf dem Höchstlevel `null` zurück.
**Hier:** `InventoryStock.adjust_quantity(inventory, item_id, delta, game_content, slot_cap)` bekommt den Inhalt als Parameter und loggt nicht (der Aufrufer bekommt `false`). `OwnedItems.count_items_in_grids(active_grid, storage_grid)` nimmt die zwei Raster, die es gibt. `LevelCurve` ist eine Klasse mit Instanzmethoden; `default_curve()` bleibt nur als Vergleichswert für die Tests, jeder Skill hat seine Kurve in der `SkillConfig` (`GameContent.get_level_curve`). `xp_for_next_level` gibt `null` zurück (Rückgabetyp `Variant`).
**Warum:** Configs kommen als Parameter (Regel 5), die Domain loggt nicht (Regel 6).

## Kommentar zur Schmiede-Kurve ist veraltet (Phase 2)
**Referenz:** `smithing.config.ts` sagt, die Kurve entspreche „1:1 der bisherigen generischen 99-Level-Formelkurve". Die Werte (60, 120, 180, 500, 614, … 12 500) sind aber von Hand eingestellt und weichen davon ab. Nur die Schmelz-Kurve (50, 131, 232, …) ist die Formelkurve, bei Level 20 gekappt.
**Hier:** Die Config-Werte beider Skills werden 1:1 übernommen (Regel 11). Der Test „Kurve = Formelkurve" gilt nur für das Schmelzen.
**Warum:** Maßgeblich sind die Werte, nicht der Kommentar.

## Raster-Logik (Phase 3)
**Referenz:** `inventoryGrid.ts`: Prüfergebnis `GridCheck` als `{ ok } | { ok: false, code }`; die Form kommt über die Funktion `shapeOf` (`getItemShape` liest `ITEM_DEFS` per Import); die Raster heißen "active"/"storage" (Text), `GridLayouts`, `GridMove` und `GridMoveResult` sind Records; Rastergrößen und Starter-Items sind Konstanten; `addItemToGrid` gibt das neue Raster oder `null` (bei keinem Platz und bei fehlender Form); `validateInventoryGridConfig` wirft beim Start; `findFirstFit` ruft für jede Stelle `checkPlacement`.
**Hier:** `check_placement` und `validate_grid_layout` geben ein `Outcome` mit den `GRID_*`-Codes zurück (alle sechs 1:1, die Texte als Meldung). Die Form kommt als `Dictionary[String, ItemShape]` (Item-ID → Form, `GameContent.get_equipment_shapes_by_item_id()`); `plan_grid_move`, `repair_grid_layouts` und `build_starter_storage_grid` bekommen stattdessen den `GameContent`. Die Raster heißen `GridLayouts.GridName.ACTIVE`/`STORAGE`, Layout, Verschiebewunsch, Plan und Platzierung sind die Klassen `GridLayouts`, `GridMove`, `GridMovePlan` (Erfolg von `plan_grid_move`, mit dem neuen Layout) und `GridPlacement`. Größen und Starter-Items stehen in `InventoryGridConfig` (`Vector2i`, x = Spalten, y = Zeilen). `add_item_to_grid` gibt ein `Outcome` zurück: Erfolg ist ein `GridAddition` mit dem neuen Raster, Fehlschlag `GRID_UNKNOWN_ITEM` (keine Form) oder `GRID_NO_SPACE` (kein Platz); `GRID_NO_SPACE` steht in der Referenz nur in der Codeliste und in der Meldungstabelle und wird dort nirgends erzeugt. `validateInventoryGridConfig` (5 Tests) ist `GameContent.validate()` plus `GridEquipmentItemDef.validate()`: Starter-Items sind Ausrüstung, jede Form passt in ein leeres Raster; "ein Ausrüstungs-Item hat keine Form" meldet das Pflichtfeld `shape`. `find_first_fit` sammelt die belegten Zellen einmal statt `check_placement` je Stelle aufzurufen (gleiches Ergebnis, weniger Parsen).
**Warum:** Regel 4 (Enum statt Text, Pflichtfeld `shape`), 5 (Formen und Größen als Parameter, nichts wird geladen), 6 (Outcome statt `{ ok, code }`). Das billigere `find_first_fit` ist nötig, weil `ItemShape.get_cells()` die Zeilen bei jedem Aufruf neu liest; auf einem 12 x 12-Lager wären es sonst über 500 Prüfungen je Item.

## Drehtests der Referenz erkennen eine Spiegelung nicht (Phase 3)
**Referenz:** Die drei Tests zu `rotateShape` (Balken wird senkrecht, vier Drehungen ergeben die Ausgangsform, Zellenzahl bleibt) bestehen auch, wenn die Funktion x und y vertauscht statt zu drehen.
**Hier:** Zwei zusätzliche Tests rechnen die Drehung eines L von Hand nach (eine Vierteldrehung im Uhrzeigersinn: `["X.", "XX"]` wird `["XX", "X."]`, zwei Vierteldrehungen: `["XX", ".X"]`). Beim Testen mit einer vertauschten Implementierung werden beide rot.
**Warum:** Die Referenz-Tests sind die Spezifikation (Regel 11), aber diese Lücke hätte eine Spiegelung durchgelassen. Das Verhalten der Funktion ist unverändert.

## Reparatur: ein Item ohne Form blockiert die Items dahinter (Phase 3, Befund)
**Referenz:** `repairGridLayouts` prüft jedes Item der Reihe nach mit `checkPlacement` gegen die schon behaltenen. Ein behaltenes Item ohne Form (Config-Fehler, in der Referenz-Absicht "bleibt unverändert, statt zu verschwinden") lässt `checkPlacement` für alle folgenden Items mit `GRID_UNKNOWN_ITEM` scheitern. Sie gelten als verdrängt, und `relocate` findet auch keinen Platz, weil `findFirstFit` am selben Item scheitert.
**Hier:** 1:1 übernommen. Nachgeprüft mit einem Einmal-Skript: aktives Raster `[Item ohne Form, iron_hat (0,0), iron_hat (2,0)]` ergibt aktiv `[Item ohne Form]` und Lager `[iron_hat (0,0), iron_hat (2,0)]`, die beiden Helme verlieren also ihren Platz im aktiven Raster (kein Item geht verloren, die Positionen bleiben).
**Warum / offen:** Wahrscheinlich nicht gewollt, aber das Referenzverhalten. Es tritt nur auf, wenn ein Item ohne Form in einem Raster liegt, also ein Rohstoff oder eine aus der Config entfernte ID. Zwei Auswege standen zur Wahl: (a) `SaveData.from_dict` lehnt Items ohne Form im Raster ab, dann ist der Fall unerreichbar; (b) `repair_grid_layouts` ignoriert Items ohne Form beim Prüfen der anderen (eine Abweichung vom Referenzverhalten).
**Beschluss 28 (Phase 4b, Daniel): (a).** Die Reparatur bleibt 1:1 wie in der Referenz, ohne Abweichung. `SaveData.from_dict` lehnt Items ab, die in einem Raster nichts zu suchen haben: unbekannte Item-ID (`SAVE_UNKNOWN_ITEM`), Nicht-Ausrüstung (`SAVE_GRID_CONTAINS_NON_EQUIPMENT`) und Ausrüstung ohne gültige Form (`GRID_UNKNOWN_ITEM`). Danach ruft es `InventoryGrid.repair_grid_layouts` auf (in der Referenz `withRepairedGrids`), das nur noch Überlappungen und Positionen außerhalb des Rasters zu reparieren hat. Der beschriebene Fall (ein behaltenes Item ohne Form blockiert die Items dahinter) kann über eine Datei nicht mehr entstehen; im Code bleibt er für ein `GameContent` ohne `validate()` möglich, das in einem Release-Build nie vorkommt (Tests laden nur den geprüften Inhalt).

## Item-Upgrade (Phase 3)
**Referenz:** `ITEM_UPGRADE_DEFS` ist eine Liste von Objekten mit `bonusPercent` und `cost: RecipeInput[]` (15 Items, davon 10 Warlock-Teile); `validateItemUpgradesConfig` wirft beim Start; `planItemUpgrade` gibt `{ ok: true, … } | { ok: false, code, message }`; `applyItemUpgrade` gibt `Pick<State, "inventory" | "itemUpgrades">`; `getUpgradeBonusPercent` summiert mit `slice(0, level)`.
**Hier:** `ItemUpgradeConfig` → `ItemUpgradeDef` → `ItemUpgradeStepDef` als Resources (`item_upgrade_config.tres`, `bonus_percent` als `float`, `cost` als `Array[RecipeInput]`). Die Prüfung ist `validate()` jeder Ebene plus `GameContent.validate()` für die Verweise (Eintrag gehört zu einer Ausrüstung, Kosten-Item existiert, jede Ausrüstung hat einen Eintrag). `plan_item_upgrade` gibt ein `Outcome` zurück, Erfolg ist ein `ItemUpgradePlan`; die vier Codes `ITEM_UPGRADE_*` und die Meldungen sind 1:1. `apply_item_upgrade` gibt den ganzen neuen `ItemUpgradeState` zurück. `get_upgrade_bonus_percent` summiert mit `clampi(level, 0, steps.size())` statt `slice`: eine negative Stufe zählt 0 (in JavaScript würde `slice(0, -1)` alle Schritte bis auf den letzten summieren; negative Stufen kommen nicht vor). Der Teil "1,5" des Tests "rejects a cost quantity that is not a whole number above 0" entfällt, `quantity` ist ein `int`. `item_upgrade_config.tres` hatte in Phase 3 die fünf Kupferteile; die zehn Warlock-Einträge (je drei Schritte mit +5 %, Kosten in Eisenbarren) kamen mit den Boss-Items in Phase 4a im selben Commit dazu, sonst wäre `GameContent.validate()` wegen unbekannter Items rot gewesen. Seitdem hat die Config 15 Einträge.
**Warum:** Regel 4, 5, 6 und 8. Die Stärke fließt unverändert über `ActiveItem.upgrade_bonus_percent` und `StatCalculator.scale_item_stats` in die Charakterwerte (Regel 9); die Anbindung an `GameState` folgt in Phase 5.

## Schmelzen: Fehlercodes und Platz im Inventar (Phase 4a)
**Referenz:** Die Zeit-Engine (`resolveProcessing` in processing.ts) prüft nur Level und Material. Die Buchung (`adjustInventoryQuantity`) zieht die Zutaten ab und verwirft das Ergebnis eines neuen Items still, wenn die Kategorie schon 16 verschiedene Items hält. Fehlercodes gibt es für das Schmelzen nicht; die Schmiede hat `SMITHING_*`, `Eligibility` die `RECIPE_*`-Codes.
**Hier:** `SmeltingCraft.plan_smelting_craft` lehnt ab, wenn das Ergebnis nicht ins Inventar passt (`SMELTING_INVENTORY_FULL`), und es wird kein Material verbraucht. Geprüft wird nach dem Abziehen der Zutaten: Verbraucht das Schmelzen eine Zutat ganz, ist ihr Slot frei und das Ergebnis darf ihn belegen; bleibt ein Rest, zählt der Slot weiter. Das Ergebnis eines Items, das schon im Inventar liegt (auch mit Menge 0), passt immer. Fehlercodes: so wenige neue wie möglich. Level und Material melden `RECIPE_LEVEL_TOO_LOW` und `RECIPE_MISSING_MATERIALS` aus `Eligibility.get_recipe_blocker`; neu sind nur `SMELTING_UNKNOWN_RECIPE` (die Rezept-ID gehört zu keinem Schmelz-Rezept, auch nicht zu einem Schmiede-Rezept), `SMELTING_UNKNOWN_OUTPUT_ITEM` und `SMELTING_INVENTORY_FULL`. Ein Rezept, dessen Ergebnis-Item unbekannt ist (Config-Fehler, nach `GameContent.validate()` unmöglich), meldet `SMELTING_UNKNOWN_OUTPUT_ITEM` und loggt Rezept und Item mit `push_error`, damit es nicht als „Inventar voll" erscheint. (Beschluss 25: In 4a meldete dieser Fall noch `SMELTING_UNKNOWN_RECIPE`; ein eigener Code sagt dem Leser des Logs, ob die ID oder die Config falsch ist.) Der Plan enthält das fertig gebuchte Inventar (`SmeltingCraftPlan.inventory_after`), `apply_smelting_craft` kann das Ergebnis also nicht mehr verwerfen. Die Schmiede behält ihre `SMITHING_*`-Codes 1:1 (Regel 11).
**Warum:** Wer nach einem Klick Material verliert und nichts bekommt, hat einen Fehler vor sich, den die Referenz nur nicht sah, weil das Schmelzen im Hintergrund lief. Weniger neue Codes heißt: Die UI übersetzt `RECIPE_*` schon für beide Handwerke.

## GRID_NO_SPACE und GRID_UNKNOWN_ITEM an den Aufrufern (Phase 4a)
**Referenz:** `addItemToGrid` gibt bei „kein Platz" und bei „keine Form" dasselbe `null` zurück; `planSmithingCraft` macht daraus `SMITHING_STORAGE_FULL`, `planBossLootClaim` `BOSS_LOOT_NO_STORAGE_SPACE`, auch wenn in Wahrheit die Form fehlt.
**Hier:** `add_item_to_grid` bleibt mit `Outcome` (Phase 3). `InventoryGrid.add_item_with_full_failure` übersetzt `GRID_NO_SPACE` in den Code des Aufrufers (`plan_smithing_craft`: `SMITHING_STORAGE_FULL`, `plan_boss_loot_claim`: `BOSS_LOOT_NO_STORAGE_SPACE`). `GRID_UNKNOWN_ITEM` kann nach `GameContent.validate()` nicht auftreten (jede Ausrüstung hat eine gültige Form, Rezepte und Beute verweisen nur auf Ausrüstung): Es ist ein Daten- oder Programmierfehler, wird mit Item- und Instanz-ID per `push_error` geloggt und als `Outcome.failure(GRID_UNKNOWN_ITEM)` gemeldet, nicht als „Lager voll" verschluckt (Beschluss von Daniel zu den Fragen aus Phase 3).
**Warum:** Ein Spieler mit vollem Lager braucht eine andere Meldung als ein kaputtes Item. Das `push_error` in der Domain ist eine eng begrenzte Ausnahme zu „die Domain loggt nicht" (PATTERNS, Abschnitt 5): Es gibt an dieser Stelle keinen Aufrufer, der den Fall sonst bemerken würde.

## Boss-Beute als Config (Phase 4a)
**Referenz:** `BossLootDrop` (bossLoot.types.ts) enthält Item-Definition, Stat-Boni, Emoji-Icon, `legacyIds` und `dropChance` an einer Stelle; `bossLoot.ts` leitet daraus `BOSS_LOOT_ITEM_DEFS` (Item-Liste) und `BOSS_LOOT_EQUIPMENT_STATS_DEFS` (Stats) ab. `validateBossLootTables` wirft beim Start.
**Hier:** Die zehn Warlock-Teile sind normale `GridEquipmentItemDef`-Ressourcen (`src/config/items/warlock_*.tres`, Name, Art, Form, Stats 1:1, in `GameContent.items` und mit je einem Eintrag in der `ItemUpgradeConfig`). Die Beutetabelle (`BossLootTable` in `src/config/boss_loot/warlock_loot.tres`) enthält je Teil nur `item_id` und `drop_chance` (`BossLootDrop`), dazu `boss_id` und `offered_item_count`. Die Prüfung ist `BossLootTable.validate()` (eine Tabelle: Pflichtfelder, doppeltes Teil, `drop_chance` ≥ 0 und endlich, `offered_item_count` ≥ 1 und erfüllbar) plus `GameContent.validate()` (eindeutige `boss_id`, jedes Teil ist eine Ausrüstung aus `items` und steht nur in einer Tabelle). Nicht übernommen: `legacyIds` und `LEGACY_BOSS_LOOT_ITEM_IDS` (keine alten Spielstände, Regel 11) samt den zwei Tests „legacy id used by two items" und „legacy id that is also a current item id", das Emoji-Icon (wie bei den übrigen Items) und `BOSS_LOOT_ITEM_DEFS` (die Items stehen direkt in `GameContent`). Der Test „jedes Boss-Item steht in ITEM_DEFS und hat Stat-Werte" ist die Verweisprüfung in `GameContent` plus das Pflichtfeld `stats`.
**Warum:** Regel 4 und 8: Ein Item gibt es einmal (Stats, Upgrade, Form), die Beute verweist nur darauf. Dass in der Referenz alles an einer Stelle stand, war nötig, weil `items.config.ts` und `equipment.config.ts` sonst getrennte Listen gewesen wären; hier gibt es nur noch `GameContent.items`.

## Instanz-ID der Boss-Beute (Phase 4b, Beschluss 27)
**Referenz:** Die Edge Function claim-boss-loot vergibt `boss-loot-${crypto.randomUUID()}` und übergibt sie als Parameter an `planBossLootClaim(storageGrid, bossId, itemId, instanceId)`.
**Hier:** `SaveData` hat einen Zähler `boss_loot_claim_count` (≥ 0). `BossLootClaim.plan_boss_loot_claim(state, boss_id, item_id, game_content)` bildet die ID `boss-loot-<Zähler>` und legt sie in den Plan (`BossLootClaimPlan.instance_id`), `apply_boss_loot_claim` erhöht den Zähler; ein abgelehnter Claim verbraucht keine ID. Der Zustand dafür ist `BossLootClaimState` (Lager + Zähler). Die Signatur hat keinen `instance_id`-Parameter mehr. Die gefertigten Stücke der Schmiede behalten `crafted-<equipment_crafted_count>`; die beiden Präfixe sind getrennt, `crafted-3` und `boss-loot-3` kollidieren nicht. `SaveData.from_dict` lehnt eine ID mit einem der beiden Präfixe ab, deren Nummer den Zähler schon erreicht hat (sonst kollidierte der nächste Fund).
**Warum:** Es gibt lokal keinen Server und keine UUID-Quelle in der Domain (Regel 5: kein `randf()`, keine Zeit), und ein Zähler ist wie bei `crafted-<n>` deterministisch und testbar. **Später:** Kommt eine dritte Quelle für Ausrüstungs-Instanzen dazu, wird auf einen gemeinsamen Zähler umgestellt, statt pro Quelle einen weiteren Zähler und ein weiteres Präfix in `SaveData` zu führen.

## Spielstand: Schema 1, Prüfung beim Laden und lokale Datei (Phase 4b)
**Referenz:** Der Spielstand ist `CharacterSaveData` (Schema v5) als JSON in der Supabase-Tabelle `character_saves`. `migrateCharacterSaveData` bringt alte Schemas hoch und vertraut sonst dem Dokument; nur der Server (`save-character`, `validatePatch`) prüft einen Patch gegen den gespeicherten Stand. Boss-Versuche und -Siege stehen in einer eigenen Server-Tabelle, die Instanz-IDs der Boss-Beute vergibt die Edge Function.
**Hier:** `SaveData` Schema-Version 1 (`skills` für Schmelzen und Schmieden, `inventory`, `active_grid`, `storage_grid`, `account_stats`, `item_upgrades`, `boss_records`, `boss_loot_claim_count`), JSON-Datei `user://savegame.json` über `LocalFileSaveRepository`. Das Dokument hat snake_case-Schlüssel; `to_dict` und `from_dict` sind die einzige Dictionary-Grenze. Keine Migrationen, keine Legacy-Item-IDs (Regel 11). Was das Laden anders macht als die Referenz:
- **Streng:** `SaveDictReader` verlangt genau die Felder des Schemas (ein fehlendes oder unbekanntes Feld ist `SAVE_INVALID_STRUCTURE`, ein Feld aus einem alten Schema würde beim nächsten Speichern still verschwinden) und ganze Zahlen (JSON liefert in Godot nur `float`; 3.0 gilt als 3, 1.5 und alles ab 2 hoch 53 nicht). Die Version wird zuerst geprüft (`UNKNOWN_SAVE_SCHEMA_VERSION`, auch bei fehlendem Feld).
- **Die Datei für sich allein:** `SaveContentCheck` prüft Level ≤ Höchstlevel der `SkillConfig`, Inventar (bekannte Items, keine Ausrüstung, keine negative Menge, Deckel je Kategorie), Raster (bekannte Items, nur Ausrüstung mit gültiger Form, Instanz-IDs über beide Raster eindeutig), Upgrades (Stufe ≥ 0, nur für Instanzen im Raster, höchstens so viele Stufen wie Schritte). Es gibt keinen früheren Stand, daher fallen alle „sinkt nie"-Prüfungen weg (siehe „Plausibilitätsprüfungen", Beschluss 7). Die Level-XP-Zuordnung (passt das Level zur XP?) wird nicht geprüft, wie in der Referenz.
- **Instanz-IDs gegen die Zähler (Beschluss 27):** `crafted-N` nur mit N < `equipment_crafted_count`, `boss-loot-N` nur mit N < `boss_loot_claim_count`, jeweils als Zahl ohne Vorzeichen und ohne führende Nullen; andere Präfixe (die der Starter-Items, `starter-<n>-<item>`) sind ausgenommen. Sonst vergäbe der nächste Fund eine ID, die schon im Raster liegt.
- **Boss-Zähler:** `boss_records` prüft nur `attempts` ≥ `wins` ≥ 0 (`SAVE_INVALID_BOSS_RECORDS`). Eine `boss_id` ohne Beutetabelle bleibt erlaubt: Fiele ein Boss später aus der Config, ginge sonst der ganze Spielstand verloren.
- **Reparatur nach der Prüfung:** `InventoryGrid.repair_grid_layouts` (in der Referenz `withRepairedGrids`) rückt Items, die nach einer Formänderung überlappen oder über den Rand ragen, an die erste freie Stelle; es geht kein Item verloren, Instanz-IDs und Upgrade-Stufen bleiben (Beschluss 28).
- **Datei:** Atomar geschrieben (erst `<Pfad>.tmp`, dann umbenennen; ein Fehler lässt den alten Spielstand unverändert). Godots `rename` ersetzt die Zieldatei; **unter Windows geschieht das durch Entfernen und Verschieben**, ein Absturz genau dazwischen lässt nur die vollständige `.tmp` zurück. **Beschluss 30 (Phase 5a): Das Laden stellt daraus wieder her**, aber nur, wenn die Hauptdatei fehlt und die `.tmp` die volle Prüfung von `SaveData.from_dict` besteht; existiert die Hauptdatei, wird die `.tmp` ignoriert (auch bei einer beschädigten Hauptdatei, die `.tmp` repariert sie nicht), und ist die `.tmp` bei fehlender Hauptdatei ungültig (Absturz beim allerersten Speichern, halb geschrieben), ist es ein neuer Charakter. Das Laden schreibt dabei nie: die `.tmp` bleibt liegen, bis das nächste Speichern sie ersetzt. Eine fehlende Datei ist ein neuer Charakter (`LoadedSave.is_new_character`, `SaveData.create_new` mit den Starter-Items), eine beschädigte Datei `SAVE_FILE_CORRUPT` und eine nicht lesbare `SAVE_READ_FAILED`; **eine beschädigte Datei wird nie überschrieben oder gelöscht**, was damit geschieht, steht im Eintrag „Beschädigte Datei: wegsichern statt überschreiben“ (Beschluss 29). Das Dokument ist eingerückt und mit sortierten Schlüsseln lesbar; Fließkommazahlen (Schaden) werden mit voller Genauigkeit geschrieben (`JSON.stringify(…, full_precision = true)`), sonst ginge z. B. 0.1 + 0.2 als 0.3 zurück.
**Warum:** Lokal gibt es weder Server noch Client, dem zu misstrauen wäre (Beschluss 7), aber eine Datei kann beschädigt oder von Hand bearbeitet sein, und `create`-Funktionen mit `assert` dürfen nie einen ungültigen Wert bekommen (Regel 4). Ein Fehler beim Laden ist ein `Outcome` mit stabilem Code, nie ein Absturz (Regel 6).

## Beschädigte Datei: wegsichern statt überschreiben (Phase 5a, Beschluss 29)
**Referenz:** Der Spielstand liegt auf dem Server. Scheitert `initialize`, setzt der Store `loadError`; eine beschädigte Datei auf der Platte gibt es nicht.
**Hier:** Scheitert das Laden (`SAVE_FILE_CORRUPT`, `SAVE_READ_FAILED` oder ein Code von `SaveData.from_dict`), blockiert der `SaveService`: Er schreibt nichts mehr, auch nicht bei Fokusverlust oder Schließen, und der `GameState` bleibt im Zustand `LOAD_FAILED`, bis der Spieler entscheidet. „Neu anfangen" (`GameState.start_new_character_after_load_failure`) benennt die beschädigte Datei zuerst in `savegame.corrupt-<Zeit>.json` um (`SaveRepository.set_aside_corrupt_save`, Regel 3), nie löschen, und schreibt dann einen neuen Charakter. Die Zeit kommt als Parameter (Unix-Zeit in Sekunden, UTC; Name `savegame.corrupt-2001-09-09T01-46-40.json`, Doppelpunkte sind unter Windows in Dateinamen nicht erlaubt); gibt es den Namen schon, wird `-2`, `-3`, … angehängt, eine frühere Sicherung wird nie überschrieben. Scheitert das Umbenennen, bleibt alles wie es war (`LOAD_FAILED`, kein neuer Spielstand). „Beenden" fasst nichts an. Ein Test mit der echten Datei im Temp-Verzeichnis prüft den ganzen Weg (`test_game_state_with_real_file.gd`).
**Warum:** Ein stilles Neuanfangen nach einem Ladefehler überschriebe beim nächsten Speichern die beschädigte Datei, die vielleicht noch zu retten ist (von Hand reparierbar oder von einer neueren Version lesbar). Das Wegsichern kostet eine Datei, das Überschreiben den Spielstand.

## SaveService: Zusammenfassen, Blockade und letzter Fehler (Phase 5a)
**Referenz:** `persist` im `gameStore` mit `inFlightPersist`, `revision` und `SAVE_REVISION_CONFLICT` (Server-Wettlauf); `flushOnUnload` bei `beforeunload`, Speichern bei `visibilitychange`; ein Autosave-Timer.
**Hier:** Der `SaveService` (Autoload, ohne `class_name`) ist ein dünner Wrapper über ein `SaveRepository`, das `setup(repository)` hineingibt (Tests nehmen `FakeSaveRepository`). `request_save(save_data)` schreibt sofort; kommt während eines laufenden Schreibens eine weitere Anforderung (ein Signal-Empfänger, der eine Aktion auslöst), wird nur der neueste Stand vorgemerkt und danach einmal geschrieben (Zusammenfassen). `save_failed(code, message)` kommt erst, wenn nichts mehr läuft, und nur, wenn das **letzte** Schreiben scheiterte: Hat ein späteres den Stand gesichert, ist nichts mehr zu melden. Es gibt keine Wiederholung und keine Revision. `NOTIFICATION_WM_CLOSE_REQUEST` und `NOTIFICATION_APPLICATION_FOCUS_OUT` schreiben den zuletzt bekannten Stand. Ein Aufruf von `get_tree().quit()` löst `WM_CLOSE_REQUEST` nicht aus; das schadet nicht, weil jede Aktion schon gespeichert ist.
**Warum:** Lokal gibt es keinen zweiten Schreiber, also keinen Revisionskonflikt (Beschluss 8). Das Schreiben ist synchron, ein Zusammenfassen braucht es nur gegen Wiederholung innerhalb eines Schreibens. Dass nur der letzte Fehler gemeldet wird, vermeidet eine Fehlermeldung für einen Stand, der längst ersetzt wurde.

## GameState: Zustand, Signale und Start (Phase 5a)
**Referenz:** `gameStore.ts` ist ein zustand-Store mit `initialize`/`isLoading`/`loadError`, `set(...)` plus `persist` je Aktion, `events` und dem Tick; `moveGridItem` und `claimBossLoot` laufen über Edge Functions.
**Hier:** Der `GameState` (Autoload, ohne `class_name`, kein `_process`, kein Timer) hält die `SaveData` und drei Zustände (`NOT_LOADED`, `LOADED`, `LOAD_FAILED`). Jede Aktion (`craft_smelting_recipe`, `craft_smithing_recipe`, `upgrade_item`, `move_grid_item`, `claim_boss_loot`, `record_combat_totals`, `collect_dungeon_loot`, `reset_progress`) prüft zuerst, ob ein Spiel geladen ist (`GAME_STATE_NOT_LOADED`, ein einziger Code für „kein Spielstand", egal ob noch nicht geladen oder Ladefehler), führt dann `plan_*`/`apply_*` der Domain aus, ersetzt die `SaveData` durch eine neue (`SaveData.with_*`, nichts wird verändert), meldet die Signale und fordert beim `SaveService` das Speichern an. Ein abgelehnter Plan ändert nichts und speichert nichts. Welche Signale kommen, entscheidet der Vergleich der Teile alt gegen neu (`skill_changed`, `inventory_changed`, `grid_changed`, `item_upgrades_changed`, `account_stats_changed`): Unveränderte Teile sind dieselben Objekte. `stats_changed` kommt genauer als `grid_changed`: nur bei einem anderen aktiven Raster oder einer anderen Stufe eines Items **darin**, weil nur diese die Endwerte ändern (Regel 9); ein Upgrade eines Items im Lager oder ein Herstellen meldet es nicht. Ein Lauf-Ende ohne Beute (`collect_dungeon_loot` mit leerer oder Nullbeute) ändert und speichert nichts. `reset_progress` übernimmt einen neuen Charakter, leert die Ereignisse (`events_cleared`) und speichert. Zusätzlich zu den Signalen der Referenz: `events_added(new_events)` (nur die neuen, neueste zuerst in `events`, höchstens `MAX_KEPT_EVENTS` = 20) und `load_state_changed`. Ein gescheitertes Speichern loggt der `GameState` mit `push_error("CODE: Speichern fehlgeschlagen. <Meldung>")` (nie Spielstandinhalte), das Spiel läuft weiter. `_ready()` lädt den Inhalt (`game_content.tres`) und gibt im Debug-Build jedes Problem von `GameContent.validate()` als `push_error` aus; es lädt den Spielstand **nicht**. Das tut `start()` (Aufruf der Hauptszene in 5b): Es lädt über den `SaveService`. Das `LocalFileSaveRepository` mit dem Standardpfad gab in 5a `start()` selbst hinein, falls der Service keins hatte; seit Beschluss 33 tut das die Hauptszene (siehe „Hauptszene startet das Spiel"). `get_final_stats()` liest aktives Raster und Upgrade-Stufen (`CharacterStats.compute_final_stats`), ohne Spiel die Basiswerte.
**Warum:** Der Autoload soll beim bloßen Start des Projekts (Testläufe, Editor) den echten Spielstand unter `user://` nicht berühren; `start()` macht die Zusammenstellung (Regel 3) an einer sichtbaren Stelle, und Tests geben ein anderes Repository über `SaveService.setup`. Ein einziger Code für „kein Spielstand" genügt, weil die UI in beiden Fällen dasselbe tut (keine Aktion anbieten) und der Ladefehler selbst in `load_failure` steht. Die Signale nach dem Teilvergleich halten die UI schlank (Regel 10) und `stats_changed` ehrlich (Regel 9: Wer Endwerte zeigt, rechnet nur bei einer echten Änderung neu).

## Feature-Flags in `GameContent` (Phase 5a)
**Referenz:** `features.config.ts` ist eine eigene Konfiguration (`FEATURE_FLAGS: Record<FeatureKey, boolean>`, `isFeatureEnabled`), die Schlüssel sind Strings (`"processing-smelting"`, `"combat-boss-minigame"`, …) und enthalten Holzfäller, Bergbau und Sägewerk.
**Hier:** `FeatureFlags` ist eine Config-Resource mit dem Enum `Feature` (Regel 4) und sechs Flags: `SMELTING`, `SMITHING`, `BOSS`, `DUNGEON`, `CHARACTER`, `PROFILE` (Holzfäller, Bergbau und Sägewerk entfallen, Beschluss 19). Sie ist als Pflichtfeld `feature_flags` in `GameContent` gebündelt, `GameContent.validate()` prüft sie mit. Ein neues Feature ist ein Eintrag im Enum, ein Feld und ein Zweig in `is_enabled`.
**Warum:** Regel 4 und 8: Eine feste Menge ist ein Enum, kein String; alle Configs kommen gebündelt über `GameContent` zu den Aufrufern (Regel 5). Die Hauptszene fragt `is_enabled` für ihre Navigation (5b).

## Zufall mit RandomNumberGenerator (Phase 4a)
**Referenz:** `rollBossLootOffer(lootTable, random)` bekommt `random: () => number` (Zahlen in [0, 1)); die Tests geben Zahlenfolgen vor (`randomSequence(0.05, 0.99)`).
**Hier:** `BossLoot.roll_boss_loot_offer(loot_table, rng)` bekommt einen `RandomNumberGenerator`, jedes gezogene Item verbraucht genau einen Wurf (`randf()`, Werte in [0, 1], der obere Rand fällt wie in der Referenz auf das letzte Item). Eine Zahlenfolge lässt sich einem `RandomNumberGenerator` nicht vorgeben; die Tests nutzen deshalb feste Seeds, deren erste Würfe mit einem Einmal-Skript abgelesen sind (die erwarteten Ergebnisse sind von Hand aus den Gewichten gerechnet, im Kopf der Testdatei), und prüfen die exakten Gewichtsgrenzen („0,10 liegt schon in b") direkt an `pick_weighted_index`.
**Warum:** Regel 5 und der Beschluss zu Würfen: nur mit übergebenem Generator, Tests mit festem Seed.

## Account-Stats, Ereignisse, Skill-Stand und Herstell-Zustand (Phase 4a)
**Referenz:** `CharacterSaveAccountStats`, `ResolveEvent` und `Record<SkillType, { level, xp }>` sind Records bzw. Dictionaries; `SmithingCraftState` ist ein `Pick<ProgressionState, ...>`; die Ergebnisse sind `{ ok: true, … } | { ok: false, code, message }`.
**Hier:** `AccountStats` (mit `CombatRunTotals` als Beitrag eines Laufs), `GameEvent` (Enum `Kind` mit `CRAFTED` und `LEVEL_UP`, Texte 1:1 aus der Referenz: „+1x iron_hat (+30 XP)", „smithing ist jetzt Level 2!"), `SkillProgress`/`SkillSet` (ein Feld je Skill) und `CraftingState`/`CraftResult` sind typisierte Klassen; Pläne sind Unterklassen von `Outcome` (`SmithingCraftPlan`, `SmeltingCraftPlan`, `BossLootClaimPlan`). Die Zähler und der Skill-Stand prüfen ihre Werte in `create` mit `assert` (Programmierfehler); ungültige Dateien lehnt in 4b die Strukturprüfung von `SaveData.from_dict` vorher ab. `findAccountStatsPatchViolation` mit seinen vier Codes entfällt (Beschluss 7, oben).
**Warum:** Regel 4 bis 6. `ProgressionState` gehörte zum Tick und entfällt.

## Dungeon-Beute (Phase 4a)
**Referenz:** `applyDungeonLoot(state, loot)` bucht über die 16-Slot-Regel, zählt gebuchte Ressourcen in `accountResourceTotals` und loggt unbekannte IDs über `console.error` in `adjustInventoryQuantity`.
**Hier:** `DungeonLoot.apply_dungeon_loot(inventory, loot, game_content)` bucht dasselbe, ohne `accountResourceTotals`. Die unbekannte ID meldet die Funktion selbst per `push_error` (die Domain-Funktion `InventoryStock.adjust_quantity` loggt nicht, Phase 2). Die Reihenfolge der Beute entscheidet, welches neue Item noch einen Slot bekommt. Beute eines neuen Items bei voller Kategorie verfiele wie in der Referenz still; **Beschluss 26** macht den Fall unmöglich, statt ihn zu melden: `GameContent.validate()` lehnt Inhalt ab, in dem es je Inventar-Kategorie mehr verschiedene Stackable-Items gibt als `INVENTORY_SLOT_CAP` (16, Ausrüstung zählt nicht). Mit gültigem Inhalt passt jedes Item, das es gibt, immer ins Inventar (Test: alle anderen Items gehalten, das letzte passt trotzdem). `apply_dungeon_loot` und `InventoryStock` behalten die Slot-Regel als Sicherung; die Tests dafür nutzen absichtlich ungültigen Inhalt mit mehr als 16 Rohstoffen (`SmeltingFixture`). Folge: `SMELTING_INVENTORY_FULL` kann mit gültigem Inhalt nicht mehr auftreten.
**Warum:** Beschluss 19 (kein `accountResourceTotals`); das stille Verfallen ist Referenzverhalten, und anders als beim Schmelzen geht dabei kein Material verloren.

## Hauptszene startet das Spiel (Phase 5b, Beschluss 33)
**Referenz:** `App.tsx` ruft `initializeGame` in einem `useEffect` auf, sobald die Anmeldung steht; der Store legt die Verbindung zum Server selbst an.
**Hier:** `main.gd` ruft in `_ready()` `GameState.start()` auf. Die Hauptszene ist die einzige Stelle, die das echte `LocalFileSaveRepository` verdrahtet (`SaveService.setup(LocalFileSaveRepository.new())`), und nur, wenn der `SaveService` noch kein Repository hat; ein Test, der vorher eine Fälschung gesetzt hat, bleibt unberührt. `GameState.start()` verdrahtet deshalb nichts mehr (in 5a legte es das Repository selbst an, falls es fehlte) und lädt nur.
**Warum:** Eine Stelle für die Zusammenstellung der Produktion (Regel 3) und kein stilles Überschreiben von Test-Fälschungen: Der echte Spielstand unter `user://` wird nur berührt, wenn wirklich das Spiel läuft.

## Ladefehler-Dialog (Phase 5b, Beschluss 34)
**Referenz:** `App.tsx` zeigt bei `loadError` nur den Text „Fehler beim Laden: …"; Wege gibt es nicht (der Spielstand liegt auf dem Server).
**Hier:** `load_failure_dialog.tscn` erklärt in einem deutschen Satz, was passiert ist und was jeder Knopf tut, zeigt darunter klein den Fehlercode (`GameState.load_failure.code`), den Dateipfad (`GameState.get_save_location()`: `SaveRepository.get_location()` gibt ihn als Pfad des Betriebssystems, nie als `user://`, über den `SaveService` weiter, die Oberfläche kennt das Dateisystem nicht) und die Einzelheiten (die Meldung der Domain) und bietet „Neu anfangen" (`GameState.start_new_character_after_load_failure()`, die beschädigte Datei wird vorher gesichert) und „Beenden". Der Dialog meldet „Beenden" per Signal an die Hauptszene, die `get_tree().quit()` ausführt. Solange er offen ist, zeigt die Hauptszene nur ihn: Es läuft kein Spiel und nichts wird gespeichert (Beschluss 29).
**Warum:** Der Spieler muss verstehen, dass seine Datei nicht gelöscht wird und wo sie liegt, bevor er entscheidet (Beschluss 29).

## Panels lesen den GameState in refresh() (Phase 5b, Beschluss 35)
**Referenz:** React-Komponenten lesen den Store mit Selektor-Hooks (`useGameStore((state) => …)`) und rendern bei jeder Änderung neu.
**Hier:** Jedes Panel hat eine `refresh()`, die den aktuellen `GameState` liest (auch vor dem Laden: dann zeigt es „noch nicht geladen"), einmal in `_ready()` läuft und danach bei jedem relevanten Signal (`load_state_changed`, `skill_changed`, `inventory_changed`). Kein Panel hält Spielzustand; die Auswahl in einer Liste und die letzte Meldung nach einem Klick sind Zustand der Oberfläche. Die wiederverwendbaren Bausteine in `src/ui/` kennen den `GameState` nicht: Sie bekommen, was sie zeigen, als Parameter (`show_progress`, `show_recipes`) und melden Klicks per Signal; nur die Panels in `src/features/` lesen den `GameState` und rufen seine Aktionen auf.
**Warum:** Godot hat keinen Selektor-Mechanismus, die Signale ersetzen ihn (Regel 10). Eine `refresh()` je Panel macht die Reihenfolge der `_ready()`-Aufrufe unwichtig: Kinder sind vor der Hauptszene bereit, die Hauptszene startet das Spiel danach, und jedes Signal des Ladens füllt die Panels.

## Theme statt index.css (Phase 5b)
**Referenz:** `index.css` (25 KB) mit CSS-Variablen (`--bg`, `--panel-bg`, `--accent`, …), Klassen je Baustein (`.panel`, `.recipe-list__entry`, …) und Schriftgröße 16 px (`rem`-Angaben für kleinere Texte).
**Hier:** Ein Theme `src/ui/theme.tres`, das Standard-Theme des Projekts (`gui/theme/custom`); der Hintergrund ist `default_clear_color` (`--bg`). Farben, Rahmen und Abstände sind aus `:root` und den Klassen übernommen (`#1e212b`, `#2c303c`, `#4caf50`, `#e05c5c`, …). Jede Klasse der Referenz mit eigenem Aussehen ist eine Theme-Variante (`PanelTitleLabel`, `DimLabel`, `DangerLabel`, `NavButton`, `SecondaryButton`, `RecipeEntryButton`, `XpProgressBar`, `SlotPanel`, `EmptySlotPanel`, `DetailPanel`, `HintPanel`, `RecipeIconFrame`, `ErrorDialogPanel`, `DimmerPanel`, Randabstände und enge Boxen); Szenen nennen nur den Namen der Variante, keine Zahlen und Farben. Ein Test sichert, dass jede Variante, die eine Szene nennt, im Theme steht. **Abweichung:** Die Schrift ist größer (24 px statt 16 px, kleine Texte 21 px statt 12,8 bis 13,6 px, `rem`-Faktor 0,85 bis 0,9). Ein Desktop-Spiel bei 1920x1080 braucht mehr als eine Webseite, und bei 1280x720 skaliert Stretch `canvas_items` alles auf zwei Drittel: Mit 24 px bleiben es dort 16 px. `text-transform: uppercase` (Panel-Titel, Überschriften) macht der Code (`TitledPanel`) bzw. die Szene (Großbuchstaben im Text), das Theme kann es nicht. Kein Hell/Dunkel-Wechsel (`color-scheme: dark` ist die einzige Ausführung).
**Warum:** Regel 8 und 10: Aussehen steht im Theme, nicht in Szenen und Skripten; ein zentrales Theme ist die Godot-Entsprechung der CSS-Datei.

## Item-Icon: Farben und Bilder als Config (Phase 5b)
**Referenz:** `ItemIcon.tsx` hat die Platzhalter-Farben je `icon_ref` fest im Code (`COLOR_BY_ICON_REF`), `itemImages.config.ts` ordnet vier Items ein Bild zu (`ICON_IMAGE_FILES`); ein Item ohne Eintrag ist grau (`#999999`), ein Rohstoff ein Kreis, Ausrüstung ein Quadrat mit 6 px Rundung, ein Bild hat keinen Rahmen.
**Hier:** `ItemIconConfig` (`src/config/item_icon_config.tres`) mit je einem `ItemIconDef` je `icon_ref` (Farbe und optional ein `Texture2D`) sowie Ersatzfarbe, Rahmenfarbe, Rahmenbreite und Rundung (Regel 8, die Referenz hat das als Verstoß). Die Config steht nicht in `GameContent` (reine Darstellung); `ItemIcon` hat sie als Export. Die Einträge für Holz und Bretter entfallen mit den Items (Beschluss 19). Die vier PNGs (`assets/items/`, 24x24 px) werden scharf gezeichnet (Nearest). Ein Config-Test prüft, dass jedes Item des Inhalts einen Eintrag hat, damit ein neues Item nicht still grau bleibt. Die Zeile in `docs/asset-lizenzen.md` hat den Status „ungeklärt“ (die Referenz nennt keine Quelle).
**Warum:** Regel 8.

## Rezept-Bausteine und Schmelz-Fenster (Phase 5b)
**Referenz:** `RecipeLayout`, `RecipeList`, `RecipeDetailHeader`, `RecipeMaterials`, `RecipeIcon` (alle React, Größen in `recipeUi.config.ts`, Spaltenbreite 260 px und Abblendung `opacity: 0.55` in `index.css`), `SmeltingPanel` und `SmeltingRecipeDetail` mit Dauer, Fortschrittsbalken über der Liste, Start- und Stop-Knopf, laufendem Rezept (gelber Punkt) und Tempo-Modifikatoren.
**Hier:** Dieselben Bausteine als Szenen in `src/ui/` (`recipe_*.tscn`, `titled_panel.tscn`, `labeled_progress_bar.tscn`, `skill_badge.tscn`), Größen, Listenbreite und die Abblendung gesperrter Einträge in `RecipeUiConfig` (Regel 8). Sie zeigen nur, was sie bekommen (`show_recipes`, `show_materials`, `show_header`, `show_skill`), und melden Klicks per Signal; den `GameState` kennt nur das Panel. Das Schmelz-Fenster hat keine Dauer, keinen Fortschrittsbalken, keinen Stop, kein „läuft“ und keine Modifikatoren (Beschluss 20, kein Tick); der Knopf heißt „Herstellen“ und stellt sofort her. **Neu:** unter dem Knopf eine Meldung (grün: „1× Kupferbarren hergestellt, +10 XP.“, rot: die Meldung der Domain, wenn die Aktion abgelehnt wird, z. B. `SMELTING_INVENTORY_FULL`); sie bleibt, bis ein anderes Rezept gewählt wird. Der Hinweis „Wähle links einen Barren aus, um Material und Belohnung zu sehen.“ ist der der Referenz ohne „Dauer“. Der Grund, warum ein Rezept nicht herstellbar ist, bleibt wie in der Referenz („Benötigt Schmelz-Level N“, „Nicht genug Material“); er kommt als `Outcome` von `Eligibility.get_recipe_blocker`. Ein Rezept mit unbekanntem Ergebnis-Item wird in der Liste übersprungen wie in der Referenz. `RecipeLayout.detail` wird vom Besitzer der Szene in `_ready()` gesetzt: Ein Export-Verweis auf ein Kind der eingebundenen Layout-Szene wurde beim Laden nicht aufgelöst (siehe `PATTERNS.md`, Abschnitt 22). `EquipmentSlotLabels` (deutsche Namen der Ausrüstungsart) ist portiert, wird aber erst von der Schmiede (Phase 6) gebraucht. `ActionRow.tsx` entfällt wie geplant.
**Warum:** Beschlüsse 20 und 35, Regel 8.

## Loot-Fenster (Phase 5b)
**Referenz:** `LootPanel.tsx`: ein CSS-Grid `repeat(auto-fill, minmax(90px, 1fr))` mit 16 Slots, ein Slot zeigt Symbol, Name und „xMenge“; leere Slots sind gestrichelt und halb durchsichtig; die Items kommen in der Reihenfolge der Einträge im Inventar (`Object.entries`).
**Hier:** Ein festes Raster aus 4x4 Slots in einer 700 px breiten Spalte rechts neben dem Panel des Features, jeder Slot mit Symbol (48 px, doppelte Größe des 24-px-Bilds), Name (bricht bei langen Namen um) und „×Menge“; ein leerer Slot hat dieselbe Größe wie ein voller (sein Inhalt ist nur unsichtbar) und einen blasseren Rand statt der Strichlinie (ein Theme-Rahmen kann nicht gestrichelt sein). Die Slots folgen der Reihenfolge der Item-Liste im Inhalt, nicht der des Inventars: Nach dem Laden sind die Schlüssel der JSON-Datei sortiert, die Items sprängen sonst. Vor dem Laden zeigt das Panel „Noch nicht geladen“. Die Rohstoff-Symbole ohne Bild sind (wie in der Referenz mit `square`) abgerundete Quadrate, keine Kreise.
**Warum:** Ein stabiles Raster ist für ein Spiel mit Klicks auf Knöpfen wichtiger als ein umbrechendes; die Reihenfolge nach dem Inhalt ist deterministisch und testbar.

## Hauptszene, Navigation und Registry (Phase 5b)
**Referenz:** `App.tsx` rendert die Seitenleiste aus `FEATURE_REGISTRY` (Liste von React-Komponenten in `featureRegistry.ts`), filtert mit `isFeatureEnabled`, zeigt nur das gewählte Feature (die anderen sind abgehängt, ihr Zustand geht verloren) und darunter immer das `LootPanel`; ein gelber Punkt markiert die laufende Aktion; Kopf mit Charaktername und -level.
**Hier:** `FeatureRegistry` (`src/features/main/feature_registry.tres`) ist eine Config-Resource mit einem `FeatureEntry` je Feature (Enum `FeatureFlags.Feature`, Beschriftung, Panel-Szene); `validate()` verlangt genau einen Eintrag je Feature. Die Hauptszene baut aus den eingeschalteten Features (`GameContent.feature_flags`, Reihenfolge des Enums) je einen Navigationsknopf und ein Panel: belegt war in 5b nur die Schmelze (seit 6a auch Schmiede, Charakter und Profil, Boss und Dungeon haben keine Szene und zeigen den Platzhalter „Kommt später.“) Alle Panels entstehen einmal und werden nur ein- und ausgeblendet, so bleibt die Auswahl in der Schmelze beim Wechsel erhalten (die Referenz verlor sie). Das Loot-Fenster steht rechts neben dem Panel (nicht darunter) und im Debug-Build darunter der Item-Geber; im Charakter-Fenster ist diese Seitenspalte ausgeblendet (`FeatureEntry.shows_side_column`, siehe Abschnitt Charakter-Screen). Der „läuft im Hintergrund“-Punkt entfällt (es läuft nichts im Hintergrund), der Kopf zeigt den Spielnamen und seit 6a rechts das Gesamtlevel (Beschluss 37; einen Charakternamen gibt es nicht). Spaltenbreiten (Navigation 240, Seitenspalte 700, Dialog 900 px) sind Mindestgrößen in der Szene, keine Positionen; der Rest ergibt sich aus Containern.
**Warum:** Regel 8 und 10; die Registry ist die Stelle, an der jedes Feature bekannt ist (wie `featureRegistry.ts`), und ein neues Feature ist ein Eintrag im Enum, einer in der Registry und eine Panel-Szene.

## Debug-Item-Geber: Umsetzung (Phase 5b, Beschluss 23)
**Referenz:** keiner.
**Hier:** `src/features/debug/debug_item_giver.tscn`: je ein Knopf für jeden Rohstoff und Barren des Inhalts („+10 Kupfererz“), Menge je Klick in `DebugItemGiverConfig` (Standard 10: genau ein Kupferbarren aus Kupfererz). Er bucht über `GameState.collect_dungeon_loot`, die 16-Slot-Regel gilt und der `SaveService` speichert; ein Klick ohne Spiel zeigt „Es ist kein Spielstand geladen.“ Im Release-Build (`OS.is_debug_build()` falsch) entfernt sich die Szene in `_ready()` selbst; die Hauptszene bindet sie immer ein.
**Warum:** Regel 10 (Dev-Funktionen nur im Debug-Build) und Beschluss 23.

## Schmiede-Fenster (Phase 6a)
**Referenz:** `SmithingPanel.tsx` ruft `planSmithingCraft` mit dem Zustand des Stores selbst auf und zeigt `craftPlan.message` neben dem Knopf; `RecipeDetail.tsx` schreibt Titel, Überschriften, „Schmiede-Level N“ und „Belohnung: +N XP“ fest in den Code, nur drei Texte stehen in `smithingUi.config.ts`.
**Hier:** `SmithingPanel` und `SmithingRecipeDetail` (`src/features/smithing/`) nach dem Vorbild des Schmelz-Fensters. Alle Texte stehen in `SmithingUiConfig` (`src/config/smithing_ui_config.tres`, mit Prüfung der Platzhalter `%d` und `%s`). Den Grund, warum ein Rezept nicht herstellbar ist, fragt das Panel bei `GameState.check_smithing_recipe`: dieselbe Entscheidung wie beim Herstellen (`plan_smithing_craft`), ohne etwas zu ändern, zu melden oder zu speichern; Code und Meldung sind die der Domain (`SMITHING_LEVEL_TOO_LOW`: „Benötigt Schmiede-Level N“, `SMITHING_MISSING_MATERIALS`: „Nicht genug Material“, `SMITHING_STORAGE_FULL`: „Das Lager ist voll“), 1:1 wie in der Referenz. **Abweichung:** Die Meldung steht unter dem Knopf (in der Referenz daneben), wie im Schmelz-Fenster; nach dem Herstellen kommt eine grüne Meldung („Kupferhut hergestellt, +30 XP.“), die bis zur nächsten Auswahl bleibt, und eine abgelehnte Aktion zeigt die Meldung rot. Die Liste ist nach Level sortiert (stabil, `sort_recipes_by_level`), „Im Besitz“ zählt wie in der Referenz aktives Raster und Lager zusammen. Das Panel hört auf `inventory_changed`, `grid_changed` und `skill_changed` des Schmiedens.
**Warum:** Panels lesen nur den `GameState` (Beschluss 35); der Zustand des Spiels ist ein Detail der Autoloads. Alle Texte an einer Stelle (Regel 8, Auftrag zu 6a).

## Item-Werte: ItemStatList (Phase 6a)
**Referenz:** `ItemStatList.tsx` zeigt die Werte ≠ 0 eines Items („+5 Leben“, „+5 % Kritische Trefferchance“, „+0,25 Lebensregeneration/s“), die Zahl mit `Math.round(value * 100) / 100` und Komma.
**Hier:** `src/ui/item_stat_list.tscn`, gleiche Texte. **Abweichung (nur im Grenzfall):** Die Zahl wird mit `Stats.format_stat_value` gerundet (wie die Werteübersicht, mit `FLOAT_EPSILON`) und danach der Punkt durch ein Komma ersetzt: ein Wert wie 1,005 wird 1,01 statt 1. Alle Werte der Configs haben höchstens zwei Nachkommastellen, die beiden Wege liefern dort dasselbe. Der Baustein liest den `StatBlock` des Items (Config) und rechnet nichts.
**Warum:** Eine Rundung statt zwei; Werteübersicht und Item-Anzeige können nicht auseinanderlaufen.

## Werteübersicht und Charakter-Screen (Phase 6a)
**Referenz:** `CharacterScreen.tsx` ist eine Spalte aus `StatList` und `InventoryGrids`; `StatRow.tsx` ist ein Knopf mit Symbol, Name, Erklärung, Wert und Bonus-Etikett, ein Klick klappt „Basis X · Ausrüstung +Y · Gesamt Z“ auf; die Liste ist ein CSS-Grid `repeat(auto-fill, minmax(260px, 1fr))`.
**Hier:** `StatList` (Panel, liest `GameState.get_final_stats()` und hört auf `stats_changed`) mit je einer `StatRow` (Baustein, kennt den `GameState` nicht) in einem Raster mit zwei Spalten, 1:1 im Verhalten (Etikett nur bei flachem Bonus, Hervorhebung auch bei Prozent-Bonus, Vorzeichen, Klick klappt auf). Der Knopf hat eine eigene Theme-Variante (`StatRowButton`, gleiches Aussehen wie `RecipeEntryButton`: gedrückt = aufgeklappt). Der `CharacterScreen` hat unter der Werteübersicht den leeren Platz `%GridHost` für das Raster (6b). Die Anzeige zeigt Zahlen im Format von `format_stat_value` („0.05/s“ mit Punkt, wie in der Referenz; nur `ItemStatList` nimmt ein Komma).
**Warum:** Regel 9 (Werte nur aus den Endwerten) und Beschluss 35.

## Profil: Account-Stats (Phase 6a, Beschlüsse 9, 36 und 37)
**Referenz:** `AccountStatsPanel.tsx` lädt Gesamtlevel, gefertigte Ausrüstung, Boss-Versuche und -Siege aus einer Server-View (`AccountStatsViewRow`) und die „Produzierten Ressourcen“ aus `accountResourceTotals`; Schaden und Kills kommen aus dem Store; `.profile-screen` hat eine Höchstbreite von 480 px.
**Hier:** `AccountSummary.from_save_data` rechnet alle sechs Zahlen aus dem Spielstand (Gesamtlevel = Summe der Skill-Level, Boss-Zahlen = Summen über `boss_records`); die Kacheln zeigen Schaden und Kills mit Tausenderpunkt (`GermanNumberFormat`, `toLocaleString("de-DE")`). „Produzierte Ressourcen“ entfällt (`accountResourceTotals` gibt es nicht mehr, Beschluss 19), ebenso die Höchstbreite (die Spalte füllt das Panel). Das Panel hört auf `skill_changed`, `account_stats_changed` und `load_state_changed`; die Boss-Zahlen ändern sich erst mit dem Boss-Kampf (Phase 7, siehe dort). Das Profil-Fenster enthält nur den Reset-Knopf (Beschluss 36).
**Warum:** Lokal gibt es weder Server-View noch Trigger.

## Raster-UI: Drehen, Wählen, Farben, Tooltip, Verbessern (Phase 6b, Beschlüsse 38 bis 40)
**Referenz:** `InventoryGrids.tsx` fängt `pointerdown`, `pointermove`, `pointerup` und `keydown` selbst ab; gedreht wird mit der Taste `GRID_ROTATION_UI.rotateKey` ("r") oder, wenn der Zeiger sich höchstens `clickMaxMovementPx` (5 px) bewegt hat, durch einen Klick (Touch). Rechtsklick (`onContextMenu`) wählt das Item für das Verbessern-Fenster. Den Ort der Zeigerereignisse rechnet `resolveDropTarget` mit `getBoundingClientRect`, der Infokasten setzt sich per `placeTooltip` selbst. Farben, Zellgröße und Texte stehen in `inventoryGridUi.config.ts`, die Rechnung der Item-Werte steht in `ItemTooltip.tsx`, `InventoryGrids.tsx` und `UpgradePanel.tsx` je einmal.
**Hier:**
- **Drehen (Beschluss 38):** Action `rotate_item` in der InputMap (Taste R, physisch). Kein Tastenwert in einer Config, `rotateKey` entfällt; Tap-zum-Drehen bleibt gestrichen (Beschluss 11), ein Klick ohne Bewegung dreht also nichts mehr. Das Drehen gilt nur während des Ziehens: Das Item hört nur dann auf die Taste (`_input` ist sonst aus), gehalten wiederholt sie nicht (`echo` zählt nicht).
- **Wählen (Beschluss 39):** Rechtsklick wählt das Item; die rechte Maustaste ist die Action `select_item` (Regel 3 gilt auch für Mausknöpfe). Die Wahl geht an beide Raster (gelber Rahmen um alle Zellen des Items) und an das Verbessern-Fenster, folgt dem Item beim Verschieben ins andere Raster und fällt weg, wenn es in keinem Raster mehr liegt (in der Referenz leitet sich das aus `selectedInstanceId` ab).
- **Farben und Maße (Beschluss 40):** `InventoryGridUiConfig` (Zellgröße 44 px, Symbol in der Zelle 28 px, Symbol beim Ziehen 28 px, Zellfarben, Vorschau `rgba(76, 175, 80, 0.5)` gültig und `rgba(224, 92, 92, 0.5)` ungültig, Rahmen des aktiven Rasters, Stufenmarke, Titel, Hinweis) und `UpgradeUiConfig` (Texte und Breite des Verbessern-Fensters). Der Rahmen des Tooltips ist die Theme-Variante `TooltipPanel` (Farben der Referenz). **Abweichung:** Die Stufenmarke "+N" ist 16 px groß statt 11 px: Die Referenz rechnet mit einer Grundschrift von 16 px, das Theme hier mit 24 px; bei 1280x720 waren 11 px nur noch ein Punkt.
- **Drag & Drop mit Godots Bordmitteln:** `_get_drag_data` am Item (`GridItemView`, Mausfilter `PASS`, damit die Fragen an das Raster durchgereicht werden), `_can_drop_data` und `_drop_data` am Raster (`ItemGridBoard`). Godot ruft `_can_drop_data` bei jeder Mausbewegung über dem Raster auf, daran hängt die Vorschau; welches Raster unter dem Zeiger liegt, entscheidet Godot (`isPointerInside` und `getBoundingClientRect` der Referenz entfallen), die Zelle unter dem Zeiger berechnet `GridGeometry.pointer_to_grid_position` 1:1 (das Item hängt mit der Mitte am Zeiger). Die Entscheidung, ob es dort passt, kommt aus der Domain (`GameState.check_grid_move`, `plan_grid_move`): Das Raster rechnet nichts selbst, es färbt nur grün oder rot und zeigt nur die Zielzellen innerhalb des Rasters (wie die Referenz). Ein ungültiges Ablegen ändert nichts und erscheint als Meldung "Verschieben fehlgeschlagen: …" mit dem Text der Domain; Godot bricht ein Ziehen mit Escape selbst ab.
- **Drehen ohne Mausbewegung (Fehler, den die Referenz nicht hat):** Godot merkt sich beim Ziehen, was `_can_drop_data` bei der letzten Mausbewegung geantwortet hat, und fragt beim Loslassen nicht neu. Wer mit R dreht, ohne die Maus zu bewegen, sähe die Vorschau grün werden, und das Loslassen würde mit der alten Antwort ("passt nicht") verworfen. Das Raster hört deshalb auf `GridDragData.rotation_changed`, rechnet die Vorschau neu und löst danach eine Mausbewegung ohne Weg aus (`Viewport.push_input`, nur während eines echten Ziehens); Godot fragt dann neu. Aufgedeckt hat es der Test mit Mausereignissen im `SubViewport` (`test_item_grid_board_real_drag.gd`).
- **Tooltip:** `GridItemView._make_custom_tooltip` liefert den Baustein `ItemTooltip` (Symbol, Name, ab Stufe 1 die Stufe in Gold, `ItemStatList` mit dem Bonus oder "Keine Werte"). Godot positioniert und begrenzt den Tooltip selbst (`placeTooltip`, `offsetPx`, `screenMarginPx`, `zIndex` und `maxWidthPx` entfallen); er erscheint nur, wenn nicht gezogen wird (Godot blendet Tooltips beim Ziehen aus, die Referenz blendet den Kasten beim Ziehen ebenfalls aus) und nach der Verzögerung von 0,5 s (`gui/timers/tooltip_delay_sec`).
- **Werte mit Bonus:** Die Referenz rechnet `scaleItemStats(def.stats, getUpgradeBonusPercent(...))` in drei Komponenten je selbst. Hier ist es `CharacterStats.compute_item_stats`: dieselben zwei Schritte wie `compute_final_stats` (`ItemUpgrade.get_upgrade_bonus_percent`, `StatCalculator.scale_item_stats`); ein Test zeigt, dass die Anzeige am Item Wert für Wert den Beitrag nennt, den das Item zu den Endwerten leistet. Tooltip und Verbessern-Fenster zeigen also nie andere Zahlen als die Werteübersicht.
- **Verbessern-Fenster:** Alle Texte stehen in der `UpgradeUiConfig` (die Referenz hat nur zwei davon in der Config). Die Kosten zeigt der Baustein der Rezept-Fenster (`RecipeMaterials`: Symbol, Name, "vorhanden / nötig", Fehlendes rot) statt einer Textzeile "Name: vorhanden / nötig". Die Überschriften ("Nächste Stufe: …", "Kosten") stehen wie in der Referenz (`text-transform: uppercase`) in Großbuchstaben. Den Grund, warum ein Verbessern nicht geht, fragt das Panel mit `GameState.check_item_upgrade` (Code und Meldung der Domain, in der Referenz ruft das Panel `planItemUpgrade` selbst auf); "Höchste Stufe erreicht." und "Nicht verbesserbar" haben wie in der Referenz keinen Knopf. Die Meldung einer abgelehnten Aktion steht rot unter dem Knopf (`ITEM_UPGRADE_UNKNOWN_INSTANCE`, `_NOT_UPGRADABLE`, `_MAX_LEVEL`, `_MISSING_MATERIALS` mit dem Wortlaut der Domain); sie kommt nur zustande, wenn sich der Stand ändert, ohne dass das Panel es bemerkt hat, denn der Knopf ist aus, solange `check_item_upgrade` ablehnt.
- **Symbole:** Die Referenz zeichnet das Symbol eines Items als Emoji (`def.icon`); hier ist es `ItemIcon` (Bild oder farbiger Platzhalter laut `ItemIconConfig`), in der Zelle, am Zeiger, im Tooltip und im Verbessern-Fenster.
- **Entfallen:** das „Item“-Fenster unter den Rastern, das Name und Werte des Items unter dem Zeiger zeigte: Der Tooltip zeigt dasselbe an der Stelle, auf die der Spieler schaut. Der Hinweistext (`Item ziehen, um es zu verschieben. Beim Ziehen mit R drehen.`) steht als Zeile unter den Rastern; die Taste nennt `InputActionText` aus der InputMap, der Satz "ein Klick dreht auf der Stelle" entfällt mit dem Tap-zum-Drehen.
- **Layout:** Oben die Werteübersicht, darunter von links nach rechts aktives Raster, Lager und Verbessern-Fenster in einer festen `HBoxContainer`-Zeile (Wunsch des Spielers; die Referenz bricht per `flex-wrap` um, und in 6b war es hier ein `HFlowContainer`, bei dem das Verbessern-Fenster bei 1920x1080 unter die Raster rutschte). Die Zeile ist rund 1130 px breit (Zellen 44 px, Verbessern-Fenster 340 px) und passt nicht in die Mittelspalte (rund 916 px), solange rechts die Seitenspalte (Loot, 700 px) steht. Darum blendet die Hauptszene die Seitenspalte im Charakter-Fenster aus: `FeatureEntry.shows_side_column` ist dort aus (`feature_registry.tres`), in allen anderen Fenstern an; die Mittelspalte hat dann rund 1630 px. Loot und Debug-Geber sind im Charakter-Fenster also nicht zu sehen; was ein Verbessern kostet und wie viel davon da ist, zeigt das Verbessern-Fenster selbst. Verworfen: Zellen auf 35 px und Verbessern-Fenster auf 250 px schrumpfen (wirkt gedrängt) und die Seitenspalte auf 480 px verschmälern (die Loot-Namen brachen mitten im Wort um: "Kupferer|z", "Kupferba|rren"). `TitledPanel` bricht lange Überschriften um: Die Überschrift "Aktives Raster (Werte zählen)" machte das 180 px schmale Panel sonst 370 px breit. Bei 1920x1080 braucht der Charakter-Screen noch etwas vertikales Scrollen (Lager 12 x 12 Zellen, 604 px hoch; die Werteübersicht ist nur noch rund 390 px hoch statt 535 px).
**Warum:** Regel 3 (Eingaben nur über Actions), Regel 8 (keine Zahlen und Farben im Code), Regel 9 (eine Rechnung der Werte) und Regel 10 (Godot-Idiome statt Nachbau der Zeigerereignisse des Browsers).

## Bild einer Szene: tools/screenshot.gd (Phase 5b)
**Hier:** `godot --path . -s res://tools/screenshot.gd -- <Szene> <Ziel.png> [BreitexHöhe] [new|rich|damaged] [start]` rendert die Szene in einen `SubViewport` (ein Fenster lässt sich nicht größer machen als der Bildschirm) und speichert ein PNG, nur im Temp-Ordner (nie im Projekt, nie in `user://`). Bei 1280x720 skaliert `size_2d_override` den Inhalt wie Stretch `canvas_items`, bei einem anderen Seitenverhältnis wie `expand` (breiteres oder höheres Format: die Fläche wächst in diese Richtung). Das Skript gibt den Autoloads eine eigene Spielstand-Datei im Temp-Ordner mit dem gewünschten Zustand (neuer Charakter, „reicher“ Spielstand, beschädigte Datei), damit der echte Spielstand nie berührt wird. Die Autoloads sind in diesem Modus vorhanden; ihr `_ready()` läuft aber erst mit dem ersten Bild, das Skript wartet deshalb einmal. Das Skript hängt die Szene in einen Container, der den Bildschirm füllt (ein Panel als Wurzel bekäme sonst nur seine Mindestgröße).
**Warum:** Layout und Lesbarkeit prüft man nicht mit Tests; mit dem Bild lässt sich jede Szene bei beiden Auflösungen ansehen.

## Vollbild, Seitenverhältnis und Textfilter (Nachtrag zu 5b, Phase 10 „Vollbild“ vorgezogen)
**Referenz:** Eine Webseite im Browser; Vollbild und Skalierung übernimmt der Browser (`BossArenaScreen.tsx` und `DungeonScreen.tsx` haben je einen Vollbild-Knopf, Audit S8/S12).
**Hier:** Das Spiel füllt auf jedem Bildschirm das ganze Fenster und startet im Vollbild.
- **Vollbild:** `display/window/size/mode` = exklusives Vollbild (Modus 4; bis 21.11.2026 rahmenlos, Modus 3), F11 oder Alt+Enter (Action `toggle_fullscreen`, Regel 3) schalten um. Das Umschalten steht im `DisplayAdapter` (`src/adapters/display_adapter.gd`, nur dort kommt `DisplayServer` vor); die Hauptszene reicht die Action an ihn weiter (`_unhandled_input`). Zurück im Fenster bekommt es `DisplayConfig.windowed_screen_fraction` (0,8) des nutzbaren Bildschirms und steht in dessen Mitte; die Entscheidungen (nächster Modus, Größe, Lage) sind reine Funktionen mit Tests. Die Einstellungen (Vollbild-Start, Seitenverhältnis, Action) prüft `tests/ui/test_display_settings.gd`.
- **Seitenverhältnis `expand` statt `keep`:** Mit `keep` blieb auf einem 3840x1080-Bildschirm (Ultrabreit) nur die mittlere Fläche von 1920x1080 genutzt, links und rechts waren schwarze Balken. Mit `expand` behält der Inhalt den Maßstab (kleinerer der beiden Faktoren zur Basisgröße 1920x1080) und die Fläche wächst in die andere Richtung; die Oberfläche besteht aus Containern und füllt sie (3840x1080, 2560x1080, 1280x1024 und 16:9 sind mit `tools/screenshot.gd` angesehen). Auf sehr breiten Bildschirmen wird das Panel in der Mitte breit; ein Maximalbreiten-Container wäre ein späterer Feinschliff.
- **Exklusives statt rahmenloses Vollbild (21.11.2026):** Im rahmenlosen Modus 3 macht Godot das Fenster unter Windows absichtlich 2 px größer als den Bildschirm (`_get_screen_expand_offset` in `display_server_windows.cpp`; ohne Bildschirm darunter nach unten), damit Windows es nicht als exklusives Vollbild behandelt. Mit dem OpenGL-Renderer zeichnet das Spiel aber nur die Bildschirmhöhe, die obersten zwei Pixelzeilen blieben ungezeichnet und zeigten wechselnde Reste (Daniel sah eine flackernde Linie oben, im Hauptmenü und im Boss-Kampf; gemessen: erste Spielzeile 2). Modus 4 deckt den Bildschirm genau ab. Start und F11 gehen deshalb ins exklusive Vollbild; hin und zurück ist auf beiden Bildschirmen des Entwicklungsrechners geprüft.
- **Fenster-Normalgröße 1280x720 (`window_width_override`, `window_height_override`):** Unter Windows blieb ein Fenster, dessen Normalgröße so groß war wie der Bildschirm (die Basisgröße 1920x1080 auf einem Full-HD-Bildschirm), nach `window_set_mode(WINDOWED)` ein Vollbild (der Modus wurde „exklusives Vollbild“ gemeldet, Größe und Lage ließen sich nicht ändern). Mit einer kleineren Normalgröße funktioniert das Zurückschalten auf jedem Bildschirm; die Basisgröße des Inhalts bleibt 1920x1080. Gemessen auf beiden Bildschirmen des Entwicklungsrechners (1920x1080 und 3840x1080).
- **Textfilter linear in der Oberfläche:** Der Projektstandard bleibt Nearest (Phase 0, Pixel-Art), die Hauptszene setzt `texture_filter` auf linear (gilt für alle Panels und den Dialog darunter), die Item-Bilder bleiben ausdrücklich Nearest (`ItemIcon`). Mit Nearest wurde Text bei gebrochenem Maßstab (maximiertes Fenster, 1600x900 = 0,83, 1366x768 = 0,71) uneben: ungleiche Buchstabenabstände, „verzerrt“. Pixel-Snapping (`snap_2d_transforms_to_pixel`) bleibt an, es war nicht die Ursache (gemessen mit vier Varianten: Nearest/linear mit und ohne Snap).
**Warum:** „Egal welcher Bildschirm vernünftig im Vollbild“: kein Rand auf Ultrabreit, keine Vollbild-Falle beim Zurückschalten, saubere Schrift bei jedem Maßstab.

## Werkzeug und Projekteinstellungen (Phase 0)

Das sind keine Abweichungen im Spielverhalten, aber Festlegungen und Eigenheiten, die man später sonst suchen würde.

- **gdformat schreibt unter Windows CRLF; `tools/format.ps1` stellt LF her (Beschluss 32).** Formatiert `gdformat` eine Datei um, steht danach CRLF im Arbeitsverzeichnis, obwohl `.editorconfig` LF verlangt. Im Repository war trotzdem überall LF, weil `.gitattributes` `* text=auto eol=lf` setzt; im Arbeitsverzeichnis waren dadurch 63 von 160 Skripten CRLF oder gemischt (`git ls-files --eol`), und jedes Skript, das Text ersetzt, musste das Zeilenende erst erkennen. Seit Phase 5b gibt es `tools/format.ps1`: erst `gdformat src tests`, dann alle `.gd`-Dateien in `src` und `tests` auf LF, UTF-8 ohne BOM und ohne Inhaltsänderung (`[IO.File]::WriteAllText` mit `UTF8Encoding($false)`; `Set-Content` in Windows PowerShell 5.1 schreibt ein BOM, an dem `gdlint` scheitert). Einmal ausgeführt zeigt `git ls-files --eol` nur noch `w/lf` und `w/none` (Binärdateien `w/-text`). `CLAUDE.md`, `README.md` und der Hinweis in `tools/check.ps1` nennen `tools/format.ps1` statt `gdformat` direkt. Wer ohne das Skript formatiert, bekommt CRLF zurück, und `git` meldet einmalig „CRLF will be replaced by LF" (harmlos, im Repository bleibt LF).
- **gdtoolkit 4.5.0 versteht die Godot-4.7-Syntax, die wir bisher nutzen.** Geprüft am Smoke-Test (Phase 0, inzwischen entfernt): `Dictionary[String, int]` wird von `gdformat` und `gdlint` geparst. Die Phase-1-Klassen bestätigen es (`Dictionary[String, StatBlock]`, `Dictionary[Stats.StatKey, float]`-Literale, Sonderzeichen in Strings). Sollte ein späteres Skript eine Syntax enthalten, die sie nicht lesen, wird es nicht verbogen, sondern hier eingetragen (Regel in `CLAUDE.md`).
- **GUT ist auf 9.7.1 gepinnt** (`addons/gut`, Tag `v9.7.1` von github.com/bitwes/Gut; Stand 2026-10-04). Phase 0 bis 3 liefen mit 9.6.1, das bei jedem Testlauf „may not be compatible with Godot 4.7.2" meldete. Das Update (eigener Commit, Regel 7) tauschte nur `addons/gut`: 322 Tests wie vorher, die Warnung ist weg. Ein weiteres Update ist wieder eine eigene Änderung.
- **`.gitignore`:** Zusätzlich zu `.godot/` und `/android/` sind `*.translation` und `export_credentials.cfg` ausgeschlossen. `export_presets.cfg` bleibt bewusst versioniert, weil Phase 10 ein Windows-Export-Preset braucht und die Datei keine Zugangsdaten enthält (die stehen in `export_credentials.cfg`).
- **Renderer `gl_compatibility`** für das reine 2D-Spiel (größte Hardware-Reichweite). In Phase 9 neu bewerten.
- **Aus der alten `project.godot` nicht übernommen:** die 3D-Physik-Einstellung (Jolt) und der D3D12-Treiber. Beides ist für ein reines 2D-Spiel mit `gl_compatibility` ohne Wirkung. Das Icon (`icon.svg`) bleibt.
- **`godot --path .` startet seit Phase 5b die Hauptszene** (`run/main_scene` in `project.godot`). Bis dahin gab es keine, Godot meldete „no main scene defined" und beendete sich headless nicht. Eine Startprobe ohne Fenster: `godot --headless --path . --quit-after 10` (lädt die Hauptszene, schreibt nichts: ohne Aktion gibt es keinen Spielstand zu speichern).
- **Godot schreibt `project.godot` beim Import um** (Reihenfolge der Einträge, das Standardfeld `window/stretch/aspect="keep"` entfällt, weil `keep` der Standard ist). Der Diff gehört nicht zu einer Änderung des Spiels; wer `project.godot` anfasst, bekommt Godots Form.
- **Altbestand `scenes/` und `scripts/`:** `scenes/main.tscn` und `scripts/player.gd` stammten aus dem Vorgänger-Projekt „Neues Spiel" (ein Quadrat mit Pfeiltasten-Steuerung) und gehörten nicht zur Zielstruktur. Sie wurden nach der Abnahme von Phase 0 gelöscht, ebenso die unversionierten Asset-Kopien unter `assets/` (nur `.gitkeep` bleibt). Assets werden pro Phase kopiert, siehe `docs/asset-lizenzen.md`.

## Spielname (Phase 0)

**Referenz:** Das Spiel heißt TheIdle.
**Hier:** Das Spiel heißt TheEndboss (`config/name` in `project.godot`, bestimmt den Fenstertitel). Das Referenzprojekt behält seinen Namen, alle Verweise darauf bleiben unverändert.
**Warum:** Neuer Spielname. Der `user://`-Pfad ändert sich entsprechend (`%APPDATA%\Godot\app_userdata\TheEndboss`); Spielstände unter dem alten Namen gibt es noch nicht.

## Zweiter Boss „Deathknight“ und Boss-Auswahl (neu, ohne Vorbild in TheIdle)

**Referenz:** Es gibt einen Boss (`BOSS_ID = "warlock"`); der Boss-Knopf öffnet den Kampf sofort. Ob ein Boss „bekannt“ ist, hängt hier an seiner Beutetabelle.
**Hier:** Die Bosse stehen in `GameContent.boss_encounters` (je Boss ein `BossEncounterConfig` mit `boss_id`, neu `display_name` und der Wartezeit nach dem Sieg; `boss_name` der `BossEncounterUiConfig` entfällt, der Siegtext nimmt den Namen aus den Inhalten). `GameState.record_boss_result` lehnt einen Boss ab, der dort fehlt (`BOSS_RESULT_UNKNOWN_BOSS`, vorher: keine Beutetabelle); eine Beutetabelle muss zu einem Boss aus `boss_encounters` gehören, ein Boss darf aber ohne Tabelle sein (der Deathknight hat noch keine Beute: Sieg ohne Auswahl). Die Boss-Arena kennt nur die Schnittstelle `BossCharacter` (abstrakt: `begin`, `advance`, `take_damage`, `heal_on_player_miss`, `get_hitbox`, `defeated`); `WarlockBoss` und `DeathknightBoss` erben sie. Eine Arena je Boss ist eine geerbte Szene von `boss_arena.tscn` (`deathknight_arena.tscn`: anderer Boss, anderer Kampf). Der Eintrag „Boss“ der Navigation zeigt jetzt die Boss-Auswahl (`BossSelectPanel`: Name, Versuche, Siege, „Kampf beginnen“) statt die Arena sofort zu öffnen; sie bittet mit `fullscreen_scene_requested` um die Arena aus dem `BossRoster` (`boss_roster.tres`), die Hauptszene öffnet sie (jedes Panel mit diesem Signal darf das; „Wiederholen“ öffnet dieselbe Arena neu). Der Deathknight ist ein Kreis in der Mitte, der sich nicht bewegt und nichts tut außer Kontaktschaden (`DeathknightState`, `DeathknightConfig`: 100 Leben, Hitbox- und Körperradius 60, Heilung 2 % je Fehlschuss wie beim Warlock; Fähigkeiten folgen). Die Spielfigur ist unverändert.
**Warum:** Ein zweiter Boss braucht eine Auswahl, und die Arena soll für den nächsten Boss nicht geändert werden müssen. **Offen:** Beute und Fähigkeiten des Deathknight, sein Sprite; ob die Heilung bei Fehlschuss für ihn gelten soll (`miss_heal_percent_of_max_hp` auf 0 schaltet sie ab).

## Schild des Deathknight (neu, ohne Vorbild in TheIdle)

**Hier:** Der Deathknight hat ein Schild (`BossShieldConfig` in `DeathknightConfig.shield`, Zustand `BossShield` in der Domain, wiederverwendbar für andere Bosse). Start und Maximum 50. Schaden der Spielfigur trifft erst das Schild; was darüber hinausgeht, trifft das Leben (`overflow_to_life`, aus: der Rest verfällt). Fehlschuss-Heilung heilt nur das Leben. Besiegt ist der Boss erst, wenn auch das Leben 0 ist. Die Erneuerung wählt `regen_mode`: `NONE` (Standard: das Schild bleibt zerstört), `AFTER_TIME` (`regen_delay_ms` nach der Zerstörung, die Zeit läuft im Frame des Boss mit dem gedeckelten Delta) oder `AT_HP_PERCENT` (fällt das Leben auf oder unter eine Schwelle aus `regen_hp_percent_thresholds` in Prozent, jede Schwelle einmal je Kampf). `regen_restore_fraction` bestimmt, wie viel vom größten Schild eine Erneuerung zurückgibt (1 = ganz). Eine zweite Leiste (`ShieldBar`, blau, `DeathknightConfig.shield_bar`) steht über der Lebensleiste (`offset_y` 100 gegen 90); `hides_shield_bar_when_broken` blendet sie bei zerstörtem Schild aus (Standard: leerer Hintergrund bleibt). Ein `max_shield` von 0 heißt: kein Schild, keine Leiste.
**Warum:** Wunsch des Spielers: Das Schild geht zuerst weg, jeder Wert ist einstellbar, beide Erneuerungsarten vorbereitet, offen gelassen, welche gilt. **Zählung:** `get_damage_dealt()` und der Lebensraub rechnen weiter mit dem vollen Wurf (auch dem Teil, den das Schild aufnimmt), wie beim Überlauf über das Leben.

## Flächenzauber des Deathknight: Schild-Phasen (neu, ohne Vorbild in TheIdle)

**Hier:** Solange der Deathknight ein Schild hat, zaubert er (`AreaCast` in der Domain, `AreaCastConfig` in `DeathknightConfig.area_cast`: `is_enabled`, `cast_duration_ms`, Standard 30 000). Ist der Zauber fertig, trifft er die ganze Arena mit tödlichem Schaden (`AreaCast.LETHAL_DAMAGE` = `INF`: größer als jedes Leben, ignoriert wie die Angriffe des Warlock die Unverwundbarkeit, also auch einen Blink); der Kampf ist verloren. Das Schild zu brechen unterbricht den Zauber (`DeathknightState.take_damage` ruft `interrupt()`; das gilt auch, wenn das Schild im selben Schlag wiederkommt, `BossShield.get_break_count()`). Eine **Phase** ist „Schild steht“: Sie beginnt mit dem Kampf (`start_shield`) und bei jeder Erneuerung. Wann das ist, stellt die `BossShieldConfig` ein: Mit `regen_mode` `AT_HP_PERCENT` und `regen_hp_percent_thresholds` (echte Config: 50 und 25 %, beliebig viele, jede einmal je Kampf) beginnt bei jeder Schwelle eine neue Phase; `AFTER_TIME` startet sie nach fester Zeit nach dem Bruch neu. Jede Phase hat die volle Zauberzeit. Anzeige: Zauberleiste (orange, `cast_bar`, über der Schildleiste, nur solange ein Zauber läuft) und eine Färbung der ganzen Arena (`AreaTelegraph`, `telegraph_color`, Deckkraft wächst mit dem Fortschritt) unter dem Körper.
**Warum:** Wunsch des Spielers (Zauber, solange das Schild steht, tödlich, Phasen bei Start, 50 % und ggf. 25 %, variabel). **Offen:** Die 30 s sind ein Schätzwert (mit den Basiswerten, Schaden 1 und 0,5 s Abklingzeit, bricht das Schild in rund 25 s); sie gehören mit dem Schaden der Spielfigur abgestimmt. Ob ein Zauber der Phase ohne Schild-Bruch (Blink hilft nicht) ausweichbar sein soll.

## Statistik, Bestzeiten und Spielstand-Schema 2 (neu, ohne Vorbild in TheIdle; Vorbereitung der Rangliste)

**Hier:** `SaveData.SCHEMA_VERSION` ist 2. Neu im Spielstand: je Boss `best_time_ms` (`-1` = keine), `best_time_at_unix`, `best_time_build` (`BossRecord`); in den Account-Stats `dungeon_best_survival_ms`, `dungeon_best_kills`, `play_time_ms`. Die Kampfdauer zählt `BossEncounter.advance_fight_time` nur in `RUNNING` (gedeckelte Deltas des Frames; Nachlauf, Ergebnis und Pause zählen nicht). Gebucht wird am Kampf- oder Laufende: `GameState.record_boss_result(boss_id, is_victory, fight_time_ms, finished_at_unix, game_version)` und `record_combat_totals` mit `CombatRunTotals.active_time_ms` (Spielzeit) und `dungeon_survival_ms` (nur Dungeon, speist den Bestwert). Die Spielzeit der Boss-Arena ist die Kampfdauer; die des Dungeons die Laufzeit des Laufs. Spielversion: `application/config/version` in `project.godot`, gelesen nur im `BuildInfoAdapter`, angezeigt als „vX.Y.Z“ in der Kopfzeile. Anzeige: Bestzeit in der Boss-Auswahl (`best_time_format`), Gesamtspielzeit und Dungeon-Bestwerte im Profil.
**Migration:** `SaveMigration.upgrade` hebt ein Dokument der Version 1 vor dem Lesen auf Version 2 (Leerwerte); `SaveDictReader` liest weiter nur die aktuelle Version genau. Eine weitere Version bekommt eine Stufe in `SaveMigration`. Versionen ab 3 lehnt der Leser weiter mit `UNKNOWN_SAVE_SCHEMA_VERSION` ab. Fixture: `tests/domain/fixtures/savegame_v1.json`.
**Abweichung vom PRD:** Das PRD verlangt „`best_time_ms == -1` genau dann, wenn `wins == 0`“ und gleichzeitig Leerwerte `-1` für alle Bosse beim Heben von Version 1. Ein Boss mit Siegen aus Version 1 hat aber keine gemessene Zeit. Die Invariante gilt deshalb nur in einer Richtung: Ohne Sieg gibt es nie eine Bestzeit, mit Sieg darf sie fehlen (`-1`); der nächste Sieg setzt die erste Bestzeit. Ein Sieg zählt mindestens 1 ms.
**Dungeon:** `dungeon_best_survival_ms` ist die Laufzeit des Laufs (egal wie er endet), `dungeon_best_kills` die Kills des Laufs. Aufgeben bucht wie jedes Laufende.

## Balance: Dungeon-Gegner und Schild-Phasen (bewusst anders als TheIdle)

**Referenz:** `dungeon-enemies.config.ts`: Skelett-Nahkämpfer Kontaktschaden 8, Erz-Drop 50 % (1–1); Skelett-Schütze Leben 14, XP 18, Pfeilschaden 6, Pfeiltempo 280, Abklingzeit 3000 ms, Erz-Drop 60 %; Kultist XP 24, Laserschaden 4, Laserlänge 900, Erz-Drop 80 %, Barren-Drop 2 %.
**Hier:** Nahkämpfer Kontaktschaden 15, Erz-Drop 15 % (1–2), Abklingzeit weiter 800 ms (sie muss länger sein als der Schlag-Clip, sonst startet der Clip neu und der Schaden fällt nie). Schütze Leben 16, XP 14, Pfeilschaden 8, Pfeiltempo 290, Abklingzeit 2700 ms, Erz-Drop 30 % (1–2). Kultist XP 20, Laserschaden 8, Laserlänge 1200, kein Erz-Drop, Barren-Drop 5 %. Die Config-Tests prüfen diese Werte.
**Schild des Deathknight:** Erneuerung beim Leben (`AT_HP_PERCENT`) bei 75, 50 und 25 % statt 50 und 25 %.
**Warum:** Wunsch des Spielers (Balance). Die Tests der Szenen hängen nicht an diesen Werten, wo es nicht nötig ist (Schildleisten-Test setzt seine Schwelle selbst).

## Lebensleiste im Boss-Kampf mit Zahl

Bewusst anders als die Referenz: Im Boss-Kampf sind die Leisten von Spieler (`boss_fight_health_bar` in `PlayerCombatConfig`, 90 x 16) und Bossen (120 x 18) dicker und zeigen "aktuell / maximal" als Zahl im Balken (`HealthBarConfig.shows_value`). Der Dungeon behält die dezente Leiste (50 x 6). Lebensraub zeigt im Boss-Kampf wie im Dungeon eine grüne Heilzahl über der Leiste der Figur.

## Schnellere Zauber gilt für alle Fähigkeiten

Bewusst anders als die Referenz: Das Upgrade `fireball_cooldown_reduction` ("Reduziert den Cooldown aller Fähigkeiten um 5 %") hat den Scope `ANY` statt `FIREBALL`. Der Faktor wirkt auf die Abklingzeit des Feuerballs, der Feuerwelle, den Takt des Flammenmantels und den Abstand der Meteorschwünge (multiplikativ, wie die Abklingzeit-Verringerung des Charakters). Die ID bleibt, damit nichts anderes bricht. **Warum:** Wunsch des Spielers; zum Ausprobieren, ob es zu stark ist. Zurück auf den Feuerball: Scope wieder `FIREBALL` in `dungeon_abilities.tres`.

## Prozentwerte mit einer Nachkommastelle

`Stats.format_stat_value` zeigt Prozent mit höchstens einer Nachkommastelle und Komma ("7,2 %"), ganze Werte bleiben "7 %". Die Referenz rundet auf ganze Prozent. **Warum:** Eine Krit-Chance von 7,2 % wirkt mit 7,2 %, das Charakterfenster zeigte 7 % und passte nicht zur Fähigkeiten-Anzeige.

## Dungeon-Wellen und Gegnergrenze (von Daniel eingestellt)

**Referenz:** zehn Wellen mit 10 bis 25 Gegnern je Eintrag, höchstens 150 Gegner gleichzeitig (`maxTotalAliveEnemies`).
**Hier:** `dungeons/crypt.tres` (früher `dungeon_config.tres`, siehe "Dungeon-Skalierung") hat deutlich mehr Gegner (z. B. 75 bis 350 Skelette je Welle, Welle 10 mit 350 Skeletten im Takt 100 ms) und `max_total_alive_enemies = 5000`. Einträge mit `count = 0` spawnen nicht; die Validierung erlaubt deshalb 0 (negativ bleibt ungültig). Die Config-Tests prüfen diese Werte.
**Warum:** Wunsch des Spielers (Balance).

## Patchnotes im Spiel (neu, ohne Vorbild in TheIdle)

TheIdle hat keine Patchnotes. Hier: `CHANGELOG.md` (eine Quelle, Format `## <Version> – <Datum>` mit `- `-Stichpunkten) wird von `Changelog.parse` gelesen (reine Domain, `GameVersion` vergleicht semantisch). Nach dem Laden entscheidet `PatchNotesPlan.plan_patch_notes`, die Hauptszene führt aus: erster Start merkt die Version still, eine neuere Version zeigt den Dialog `PatchNotesDialog` mit allen Abschnitten seit der gemerkten Version (bis einschließlich der aktuellen) und merkt sie erst nach "OK", ein Downgrade zeigt nichts. Gibt es im Bereich keinen Abschnitt, erscheint kein Dialog und die Version wird trotzdem gemerkt (das PRD sagt "kein Eintrag für die aktuelle Version"; hier zählt jeder Abschnitt dazwischen, damit ein ausgelassener Eintrag nicht die älteren verschluckt). Ein Klick auf die Versionsnummer zeigt alle Patchnotes.

**Speicherort:** nicht im Spielstand, sondern `user://settings.cfg` (`LocalSettingsRepository`, Schlüssel `last_seen_version`), damit das Zurücksetzen des Fortschritts sie nicht berührt. Adapter: `SettingsRepository` (abstrakt), `ChangelogSource` / `FileChangelogSource`. Die Hauptszene nimmt in Tests Fälschungen über `MainScreen.default_settings_repository` und `default_changelog_source`, die `UiStateTestCase` setzt.

**Export:** `.md` exportiert Godot nicht von selbst; im Preset "Windows Desktop" steht deshalb `include_filter="CHANGELOG.md"` in `export_presets.cfg`. Zu prüfen bei der Abnahme: Im Release-Build erscheint der Text.

## Dungeon-Skalierung, Etappe 1 (neu, ohne Vorbild in TheIdle; PRD `docs/PRD_Dungeon_Skalierung.md`)

Umgesetzt sind PRD-Schritte 1–4: Kurven, Override-Hierarchie, Gegner-Skalierung, Dungeons als Resource. Abweichungen vom PRD (TypeScript) zu Godot:

- **Kurven:** `ScalingCurve` ist eine abstrakte Resource mit je einer Klasse pro `mode` (`NoScalingCurve`, `LinearScalingCurve`, `ExponentialScalingCurve`, `TableScalingCurve`, Regel 4) statt einer Union. `min`/`max` sind `min_multiplier`/`max_multiplier` (Standard `-INF`/`INF`, wie `end_at_sec` bei den Wellen).
- **Overrides (`DeepPartial`):** GDScript hat keine optionalen Felder. Eine Überschreibung (`ConfigOverride`, je Config-Art eine Unterklasse) trägt eine vollständige typisierte Config (`values`) und die Liste `overridden_fields` mit Pfaden wie `hp.per_tier` oder `base_chance`; nur diese Felder gelten. Resources und Listen werden kopiert/ersetzt. `validate()` meldet Tippfehler in den Pfaden (`ConfigFieldPath`). Basiswerte pro Dungeon (`enemyOverrides[id].base`) sind auf Zahlenwerte beschränkt (`EnemyBaseOverride`).
- **`enemyOverrides` und `tierOverrides`** sind Listen (`Array[DungeonEnemyOverride]`, `Array[TierOverrideDef]`) mit `enemy_id` bzw. `tier` statt Dictionaries.
- **`computeEnemyStats`:** `EnemyDef.scaled(multipliers, limits)` gibt eine Kopie der Gegner-Config mit skalierten Werten zurück (statt eines `EnemyRuntimeStats`); der Gegner liest sie wie bisher aus `get_def()`. Die Multiplikatoren berechnet `EnemyStatMultipliers.compute`; `RunEnemyScaling` löst beim Laufstart je Gegner einmal auf (`DungeonValueResolver`) und skaliert beim Spawn nach Laufzeit (`timeScalingAppliesAt: 'spawn'`; `'continuous'` und die Overtime-Kurve fehlen noch, sie kommen mit ihren Schritten).
- **Grenzen:** `limits` gelten immer, auch auf Stufe 1 (liegt ein Basiswert außerhalb, wird er begrenzt). Die Vorwarnzeit des Lasers wird nur nach unten begrenzt.
- **EXP-Belohnung** wächst standardmäßig nicht (`xp_reward` mit `NoScalingCurve`), wie im PRD empfohlen.
- **Spawn-Seiten** des Directors sind eine Bitmaske (`spawn_sides`, im Inspector Häkchen) statt einer Liste.
- **Krypta spielt unverändert (Akzeptanzkriterium 13):** Die globale Zeit-Kurve (+8 % Leben, +4 % Schaden, +2 % Tempo je Minute) würde den Bestands-Dungeon über 5 Minuten merklich verändern. Die Krypta (`dungeons/crypt.tres`) schaltet sie deshalb per Dungeon-Override ab (`hp.per_minute`, `damage.per_minute`, `move_speed.per_minute`); die Stufen-Kurven gelten ab Stufe 2. Neue Dungeons erben die Zeit-Kurve.
- **Migration:** `waves` und `end_condition` wanderten aus der `DungeonConfig` in die `DungeonDef` (`scripted_waves`, `end_condition`); der Ablauf ist unverändert. `spawn_mode`, `enemy_pool`, Modifikatoren, Overtime, Boss und `unlock_requirement` fehlen noch (spätere Schritte). Die Welt spielt vorerst den Dungeon mit der kleinsten `sort_order` auf seiner niedrigsten Stufe (`DungeonContent.get_first_dungeon`).
- **Noch ohne Verbraucher:** `DirectorConfig` und `EliteConfig` samt Überschreibungen werden aufgelöst (PRD 4), aber noch nicht gelesen.

## Dungeon-Skalierung, Etappe 2: Director und Fortschritt (PRD-Schritte 5 und 6)

- **Director:** `SpawnPlanner` (rein, Würfe in fester Reihenfolge Eintrag, Packgröße, Seite, Ort) und `DirectorRun` (Konto, Takt, Schonfrist, Obergrenze) ersetzen den `DirectorController`. Vor Ablauf von `start_delay_sec` gibt es weder Zuwachs noch Kauf. Der Elite-Wurf (PRD 7.3 e) fehlt bis Schritt 9. `max_total_alive_enemies` zählt feste Wellen mit.
- **Zufall:** Es gibt keinen eigenen `Rng`-Dienst. Die Welt nutzt weiter einen `RandomNumberGenerator`; `DungeonConfig.debug_rng_seed` (0 = zufällig) sät ihn (PRD 15). Ein Test setzt ihn über `rng_override`.
- **`spawn_mode`:** `SCRIPTED` ist der Standard (PRD: `HYBRID`), damit ein leerer Pool nicht ungültig ist. `DIRECTOR` und `HYBRID` brauchen einen Pool; "alle besiegen" als Endbedingung passt nur zu `SCRIPTED`. Eine Stufe ersetzt den Pool über `TierOverrideDef.enemy_pool`.
- **Spawn-Seiten** des Packs: Die Streuung (`pack_spread_px`) folgt der Kante nicht und kann Gegner leicht in die Welt oder weiter hinaus setzen.
- **Fortschritt:** `SaveData.dungeon_progress` (Schema **3**, `SaveMigration` 2 → 3 setzt ein leeres Objekt). `DungeonProgress` (rein) entscheidet Stufen- und Dungeon-Freischaltung und bucht das Ergebnis; `GameState.record_dungeon_result` führt aus und speichert am Laufende. "Geschafft" ist `Ending.COMPLETED`.
- **Freischaltung:** `tier_unlock_mode`, `start_unlocked_tier`, `unlock_ahead` stehen flach in der `DungeonConfig`. Der Dev-Schalter "alle Stufen" (PRD 13.2) fehlt noch; `ALL` leistet dasselbe in der Config.
- **Offen:** `endlessClearAtSec` (Stufe in Endlos-Dungeons mit `playerDeath` gilt als geschafft) gibt es nicht; es gibt noch keinen solchen Dungeon. Die Welt spielt weiter die niedrigste Stufe, die Wahl kommt mit der UI (Schritt 7).

## Dungeon-Skalierung, Etappe 3: Stärke und Oberfläche (PRD-Schritte 7 und 8)

- **Stärke:** `PlayerPower` (DPS aus Feuerball ohne Upgrades, EHP, Normierung auf den Standard-Charakter) und `RecommendedPower` (`DERIVED`, `CURVE`, `TABLE`, Bewertung nach Schwellen); `TierAssessment` fasst beides für eine Stufe zusammen. Die empfohlene Stärke ist pro Dungeon und Stufe überschreibbar (`RecommendedPowerOverride`). Ohne gesetzten Referenz-Gegner zählt der erste des Pools, sonst der erste der ersten festen Welle.
- **Keine eigene Dungeon-Auswahl-Szene:** Die Karten der Dungeons stehen oben im Start-Bildschirm (`DungeonStartScreen`), darunter Stufenwahl (−/+/Direkteingabe) und Stärke-Anzeige. Der Wechsel des Dungeons oder der Stufe stellt den Lauf neu ein (`DungeonWorld._select`), solange er bereit ist. Gesperrte Dungeons sind abgeblendet und nennen im Text, was fehlt; die Bewertung steht als Wort und in der Farbe (nie nur Farbe).
- **Neustart:** "Wiederholen" und "Nächste Stufe" ersetzen die Welt durch eine neue Instanz; Dungeon und Stufe reicht `DungeonWorld.restart_dungeon_id` und `restart_tier` (statisch, nur ein Neustart liest und leert es) weiter. Das Öffnen aus dem Menü nimmt die zuletzt gespielte Stufe aus dem Spielstand, begrenzt auf die freien.
- **Noch offen aus PRD 14:** Modifikatoren auf Karte und Start-Screen (es gibt noch keine), Banner für feste Wellen (`label` an `DungeonWaveDef` fehlt) und für die Overtime.
- Die Oberfläche wurde nur durch Tests geprüft, nicht im Spiel angesehen.

## Dungeon-Skalierung, Etappe 4: Elites und der Affix "Explosiv" (PRD-Schritt 9, erster Affix)

- **Elite-Wurf:** `EliteRoll` (rein): Chance `min(max_chance, base_chance x Stufen-Kurve x Zeit-Kurve)`, Anzahl Affixe nach `affix_count`, Wahl nach Gewicht mit `min_tier`, Art des Gegners und Unverträglichkeit. Bei Chance 0 wird nicht gewürfelt. Die Elite-Config kommt aus der Override-Hierarchie (`RunEnemyScaling.get_elite`).
- **Werte:** Elite-Multiplikatoren (Leben x4, Schaden x1,5, EXP x7, Größe x1,35) gehen in `EnemyStatMultipliers.compute` ein; die harten Grenzen gelten danach auch für Elites. Die Größe wirkt auf Bild und Hitbox (`DungeonEnemy.get_size_scale`); die Mündung des Schützen wächst nicht mit.
- **Director:** Jedes Exemplar eines Packs wird auf Elite gewürfelt; ein Elite kostet `cost_multiplier` mal so viel, reicht das Konto nicht, bleibt es normal (PRD 7.3 e). Feste Wellen würfeln mit der normalen Chance (`eliteChanceOverride` je Eintrag fehlt noch).
- **Zufall:** Elite-Würfe der Welt laufen über einen eigenen Generator (`Seed + 1`), damit der Hauptzufall unverändert bleibt.
- **Affix "Explosiv":** `AffixDef` mit `DeathExplosionEffect` (`explosive.tres`: Vorwarnung 600 ms, Radius 90, Schaden 15, skaliert mit dem Schaden-Multiplikator des Gegners). Beim Tod entsteht eine `DeathExplosion`: ein sichtbarer Warnkreis, dann genau ein Treffer auf die Figur, wenn ihr Kreis den Radius berührt, dann ein kurzer Blitz. Alle Deckkraft-, Breiten- und Segmentwerte der Darstellung stehen in `DeathExplosionEffect` und `EliteVisualConfig`. Neue Affixe mit anderen Wirkungen sind eine weitere Unterklasse von `AffixEffect`.
- **Darstellung:** Ring (`EliteMarks`) in der Farbe des ersten Affixes, optional Leuchtring, bei mehreren Affixen Farbpunkte; `ExplosionView` zeichnet die Explosion. Beides wurde nur durch Tests geprüft.
- **Noch offen aus PRD 8:** Modifikatoren (8.4). Die übrigen Affixe stehen unten (Etappe 4b).
- **Krypta:** Sie spielt jetzt mit Elites (2 % Grundchance, wächst mit Zeit und Stufe); die Elite-Config wird nicht per Dungeon-Override abgeschaltet.

## Dungeon-Skalierung, Etappe 4b: die weiteren Affixe

Zusammen mit Daniel besprochen (Werte wie im PRD, wo es eines gibt):
- **Flink** (`StatMultiplierEffect`, Tempo x1,4): Der Faktor geht beim Spawnen in die Multiplikatoren ein (deshalb werden die Affixe vor den Werten gewürfelt), das Tempo-Maximum gilt danach.
- **Geschützt** (`ShieldEffect`, `ShieldRuntime`): Schild = 50 % des Lebens beim Spawnen, fängt Schaden vor dem Leben ab, nach 3 s ohne Treffer füllt es sich mit 20 % des Maximums pro Sekunde (nur die Zeit nach der Pause zählt). Statt eines zweiten Balkens ein Bogen um den Ring, der sich mit dem Schild leert (es gibt keine Lebensleisten über Gegnern).
- **Teilend** (`SplitEffect`, `SplitSpawn`): Beim Tod zwei Kopien mit 40 % des Lebens des toten Elites und Größe x0,7 im Kreis um die Todesstelle. Die Welt spawnt sie als normale Gegner (kein Elite, keine Affixe, also keine Kettenteilung), solange die Obergrenze es zulässt. Nur der Elite zählt als Kill der Teilung.
- **Teleportierend** (neu, nicht im PRD; `TeleportEffect`, `TeleportRuntime`): Alle 6 s wählt der Elite einen Landepunkt 250 Einheiten um die Figur in zufälliger Richtung, zeigt ihn 600 ms als Kreis und springt dann. Ein Magier springt nicht, solange er zielt oder feuert. Die Zahlen sind meine Vorschläge, nicht abgestimmt.
- **Unverträglichkeiten:** Es sind noch keine eingetragen (`incompatible_with` ist leer).
- **Zustand im Lauf:** `AffixRuntime` (Schild, Teleport-Takt) hängt am Gegner; `EnemyHorde.update` lässt sie laufen, `DungeonEnemy.take_damage` lässt das Schild zuerst aufnehmen.

## Dungeon-Skalierung, Etappe 5: Balancing-Vorschau (PRD-Schritt 12)

- **Rechnung:** `BalancingPreview.build_rows` (rein) nutzt die Funktionen des Spiels (`DungeonValueResolver`, `EnemyStatMultipliers`, `EnemyDef.scaled`, `DirectorRun.compute_credits_per_second`, `EliteRoll`, `TierAssessment`), keine Kopie der Formeln. `BalancingRow` kennt die Zellen und Überschriften, `BalancingCsv` baut den Text; Tabelle und CSV zeigen damit dieselben Zahlen. Hits: Treffer bis Kill nutzt den mittleren Treffer des Feuerballs ohne Upgrades (mit Krit), Treffer bis Tod das maximale Leben durch den Schaden eines Treffers des Gegners (`EnemyDef.get_hit_damage`).
- **Fenster:** `DebugBalancingWindow` (aus Containern im Code gebaut, ein Werkzeug) mit Dungeon, Gegner, Stufenbereich und Minute; der Tooltip auf Leben, Schaden und Tempo nennt Stufen- und Zeitfaktor und die Ebene der Hierarchie. Geöffnet wird es über `DebugBalancingPanel` in der Seitenspalte neben dem Item-Geber; im Release-Build entfernt es sich selbst (Regel 10). Texte, Spalten, Zahlenformat und Minuten stehen in `BalancingUiConfig`.
- **CSV:** `BalancingCsvExporter` (Adapter, Regel 3) schreibt `balancing_preview.csv` in den Benutzerordner (`user://`); Trennzeichen `;`, Dezimalkomma wie im deutschen Excel (beides einstellbar).
- **Abweichung vom PRD:** Das PRD spricht vom Dev-Schalter `devTools.dungeonBalancing`; hier gilt der Debug-Build. Der Dungeon-Auswahl-Hinweis "Treffer bis Kill" nutzt immer den Feuerball.

## Dungeon-Skalierung, Etappe 6: Grenzen der Level-up-Upgrades (PRD-Schritt 11)

- **`maxStacks`** gab es schon als `AbilityUpgradeOption.max_picks_per_run` (die Option wird danach nicht mehr angeboten, die Karte zeigt "Noch n von m Wahlen"); es ist nichts Neues nötig.
- **`stacking`:** `CooldownReductionEffect.stacking` (`MULTIPLICATIVE` wie bisher, `ADDITIVE` addiert die Prozente, Faktor `1 - Summe`, nie unter 0). Beide Arten zusammen multiplizieren sich.
- **Grenzen:** `UpgradeLimits` (`DungeonConfig.upgrade_limits`): `min_cooldown_multiplier` 0,25 und `max_additional_projectiles` 8. Sie gelten in `AbilityEffectTally.from_effects` und damit für Feuerball, Feuerwelle, Flammenmantel und Meteorschauer; ohne übergebene Grenzen (Tests, Stärke-Berechnung ohne Upgrades) gibt es keine. Statt `leveling.limits` des PRD steht es flach als eigene Gruppe in der `DungeonConfig`.
- **Werte nicht angefasst:** `fireball_cooldown_reduction` bleibt bei 5 % und ohne Wahl-Grenze (Daniels Balance, siehe "Schnellere Zauber gilt für alle Fähigkeiten"). Die Untergrenze 0,25 greift damit erst nach etwa 27 Wahlen; das PRD schlägt 20 %, multiplikativ, höchstens 5 Wahlen vor.

## Dungeon-Skalierung, Etappe 7: Modifikatoren und Druckphase (PRD-Schritt 10)

- **Modifikatoren:** `DungeonModifierDef` mit Wirkungen je Ziel: `EnemyModifierEffect` (alle skalierbaren Werte plus Laserdauer, -länge, -breite und Haltedistanz, filterbar nach Gegner-ID und Art), `DirectorModifierEffect` (Credits pro Sekunde, Elite-Chance, Gegnergrenze) und `PlayerModifierEffect` (Charakterwert x Faktor, nur im Lauf auf eine frische Kopie der Endwerte). `ActiveModifiers` fasst sie zusammen. Zugeordnet über `DungeonDef.modifiers` und `TierOverrideDef.add_modifiers`. Der Faktor auf die Elite-Chance gilt vor der Obergrenze. Beispiele aus dem PRD liegen in `config/dungeon/modifiers/` (`long_lasers`, `swarm`, `fragile`); kein Dungeon nutzt sie bisher.
- **Abweichung:** `DirectorKey` steht in `ModifierEffect` statt in `DirectorModifierEffect` (ein Enum in der Unterklasse und eine Verwendung in der Basis ergeben einen Ladezyklus).
- **Druckphase:** `OvertimeConfig` (global ausgeschaltet, Werte des PRD) mit Hinweistext; ein Dungeon schaltet sie per `OvertimeOverride` ein. Leben und Schaden neuer Gegner und die Credit-Rate des Directors wachsen nach den Kurven (Eingabe: Minuten seit Beginn). Die Kurve liegt nicht je Wert in `StatScaling` wie im PRD (`StatScaling.overtime`), sondern gebündelt in der `OvertimeConfig`.
- **Anzeige:** Karte und Start-Bildschirm nennen die Modifikatoren; das HUD zeigt einen Hinweis (`banner_duration_ms`) beim Beginn der Druckphase und bei Wellen mit `label` (neu an `DungeonWaveDef`).
- **Aufräumen:** Die Auswahl beim Öffnen (`DungeonSelection`) und das Vorbereiten eines Gegners (`PreparedEnemy`) sind aus der Welt gezogen, weil `dungeon_world.gd` die Zeilengrenze von 1000 erreicht hatte.

## Dungeon-Skalierung, Etappe 8: Boss-Anschluss, Supabase-Platzhalter, Performance (PRD-Schritte 13 bis 15)

- **Boss-Anschluss (13):** `DungeonBossDef` (`DungeonDef.boss`: ID, Zeitpunkt, Director ruht, Skalierung), `BossKilledEndCondition` und `BossHook` (Zustand im Lauf, `world.boss_hook`). Die Welt meldet den Boss einmal zur Zeit über das Signal `boss_spawn_requested` und lässt den Director ruhen; das Boss-Framework meldet `boss_hook.report_killed()`, dann ist die Endbedingung erfüllt (`DungeonRun.check_end(alive, boss_killed)`; `DungeonEndCondition.is_met` hat den dritten Parameter `boss_killed`, Standard `false`). Der Boss selbst fehlt bewusst.
- **Supabase (14):** Migration `supabase/migrations/20261102000000_dungeon_progress.sql` (wird nicht ausgeführt), `DungeonProgressRepository` (abstrakt) und `SupabaseDungeonProgressRepository` als Platzhalter (`SUPABASE_NOT_CONNECTED`); die Umwandlung Zeile <-> Eintrag ist fertig und getestet. Der Spielstand bleibt lokal.
- **Performance (15):** `tools/benchmark_horde.gd` misst die Gegner-Domain ohne Ansichten (`godot --headless --path . -s res://tools/benchmark_horde.gd -- 150 0.3`). Messwerte (mittlere Dauer eines `EnemyHorde.update`, Elite-Anteil 0,3 mit zufälligen Affixen): 150 Gegner 1,9 ms (ohne Elites 2,0 ms: Elites kosten praktisch nichts), 1000 Gegner 14 ms, 5000 Gegner 120 ms. Vorher (alle Paare prüfen): 150 Gegner 2,1 ms, 1000 Gegner 36 ms, 5000 Gegner 684 ms. Ursache war `EnemySeparation.separate` (O(n²)); jetzt schlägt ein Raster nur Nachbarn vor, bei exakt demselben Ergebnis (Tests vergleichen mit der Prüfung aller Paare). Ohne Auseinanderschieben: 1000 Gegner 7,7 ms. Gemessen ist nur die Rechnung, nicht das Zeichnen. Der Rest je Gegner (Bewegung, Angriff) kostet etwa 7 µs.

### Abnahme der Akzeptanzkriterien (PRD 17)

1 bis 8 (Kurven, Overrides, Skalierung): Unit-Tests (`test_scaling_curve`, `test_dungeon_value_resolver`, `test_enemy_stat_scaling`, `test_run_enemy_scaling`). 9 bis 14 (Director und Wellen): `test_spawn_planner`, `test_director_run`, `test_dungeon_world_director`, die Krypta auf Stufe 1 ohne Veränderung in `test_run_enemy_scaling`. 15 bis 17 (Elites, Affixe): `test_elite_roll`, `test_elite_stats`, `test_affixes`, `test_death_explosion`, `test_dungeon_world_elites`; die Sichtbarkeit (Ring, Warnkreis) nur durch Tests, nicht angesehen. 18 und 19 (Modifikatoren, Druckphase): `test_modifiers`, `test_overtime`, `test_dungeon_world_modifiers`. 20 bis 24 (Stärke, Fortschritt, Freischaltung): `test_player_power`, `test_recommended_power`, `test_dungeon_progress`, `test_save_dungeon_progress`. 25: `max_picks_per_run` und `test_upgrade_limits`. 26: `test_balancing_preview`, `test_debug_balancing_window`. 27: Messung oben. 28: Migration und Platzhalter mit Test. 29: `tools/check.ps1` grün; einen Export-Build habe ich nicht gemacht, das Projekt startet headless ohne Fehler.
- **Abweichungen zu 3 ("jeder Zahlenwert in einer Config"):** Die Rechengrößen der Darstellung und der Umrechnung (`SECONDS_PER_MINUTE`, Maße im Benchmark) stehen als benannte Konstanten im Code. Alle Spielwerte und Darstellungswerte der neuen Funktionen stehen in Configs.

## Dungeon-Skalierung: Krypta als HYBRID und zwei Korrekturen am Director

- **Krypta:** `crypt.tres` läuft jetzt als `HYBRID`. Der Director kauft aus einem Pool (Skelett Gewicht 10, Pack 2 bis 5; Schütze Gewicht 3, Pack 1 bis 2, ab 30 s, höchstens 8; Magier Gewicht 1 mit +30 % pro Minute, ab 90 s, höchstens 3), die zehn Wellen von Daniel sind durch sechs Ereignisse ersetzt (0 s: 15 Skelette; 60 s: 60; 120 s "Horde!": 100; 180 s: 3 Magier; 240 s: 8 Schützen und 60 Skelette; 270 s "Letzte Welle!": 200 Skelette und 5 Magier). Die Endbedingung ist "nach 300 s" (`SurvivalTimerEndCondition`), weil "alle besiegen" mit einem Director, der dauerhaft spawnt, nie endet. Die alten Wellen stehen in der Git-Historie (Commit vor dieser Änderung). Die HUD-Zahl "Welle n" zählt jetzt die Ereignisse.
- **Elite auf Kredit:** Der Director gibt sein Konto laufend bis auf einen Rest aus; der Aufschlag eines Elites (`cost_multiplier`) war dann nie gedeckt und es gab praktisch keine Elites (Messung: 0 in 5 Minuten). Jetzt kauft er Elites auf Kredit: Das Konto darf ins Minus, er kauft danach nichts, bis es wieder positiv ist. Weicht vom PRD ab (dort bleibt das Exemplar normal).
- **Sparen statt Billigeres kaufen:** Die Wahl nach Gewicht geschieht unter allen verfügbaren Einträgen (Zeit, Stufe, `max_alive`), nicht nur unter den bezahlbaren. Ist der Gewählte zu teuer, endet der Einkauf dieses Takts und die Credits bleiben; die Wahl wird im nächsten Takt neu gewürfelt. Vorher kam ein teurer Gegner nie vor, weil das Konto immer gleich für Billiges ausgegeben wurde (Messung: 0 Magier in 5 Minuten). Mit der Krypta kommen in 5 Minuten etwa 540 Skelette, 20 Schützen, 1 Magier und 20 Elites aus dem Director.

## Dungeon-Skalierung: Endlos-Dungeons werden automatisch schwieriger

- **Endlos** ist ein Dungeon, dessen Endbedingung nur der Tod ist (`PlayerDeathEndCondition`, `DungeonDef.is_endless`). Einen solchen Dungeon gibt es noch nicht; die Krypta ist keiner.
- **Automatik:** Der Resolver (`_apply_endless_rules`) setzt dort die Skalierung über die Zeit wieder auf den globalen Wert, auch wenn der Dungeon sie per Override abschaltet (`EnemyScalingConfig.time_scaling_always_in_endless`, Standard an), und schaltet die Druckphase ein (`OvertimeConfig.enabled_in_endless_dungeons`, Standard an). Beide Schalter lassen sich global ausschalten. Die Herkunft im Tooltip der Balancing-Vorschau ist "global" bzw. "Dungeon".
- **Stufe geschafft:** `DungeonDef.endless_clear_at_sec` (Standard 300): Ein Endlos-Lauf zählt als geschafft, wenn er so lange dauerte, auch wenn er mit dem Tod endet (`is_run_cleared`, PRD `endlessClearAtSec`). Der Ergebnis-Bildschirm zeigt dann weiter "Niederlage" als Titel (er richtet sich nach dem Ende), die Zeile "Stufe geschafft" stimmt.
- **Aufgeräumt:** Der Aufbau des Directors steht in `DirectorRun.create_for_dungeon`, weil `dungeon_world.gd` wieder an die Zeilengrenze stieß.

## Dungeon-Skalierung: "Endlos weiterspielen" nach einer geschafften Stufe

- **Ablauf:** Ist die Endbedingung des Dungeons erfüllt, pausiert der Lauf und `EndlessOfferOverlay` fragt "Endlos weiterspielen" oder "Beenden" (Esc tut dort nichts). "Beenden" beendet den Lauf wie bisher als Sieg. "Endlos weiterspielen": Die Endbedingung gilt nicht mehr, nur noch der Tod beendet den Lauf, die Stufe zählt als geschafft (auch beim Aufgeben oder Sterben), und die Druckphase beginnt in diesem Moment (`RunEnemyScaling.start_overtime`, `DirectorRun.set_overtime`) mit ihrem Banner. Leben und Schaden neuer Gegner wachsen ab dann nach den Kurven der Druckphase (x1,6 und x1,35 je Minute), die Credits des Directors x1,3 je Minute. Kein Sprung zu Beginn.
- **Config:** `DungeonDef.allows_endless_continuation` (Standard an; die Krypta nutzt es), Texte in `DungeonUiConfig` (Gruppe "Endlos"). Die Entscheidung hält `EndlessContinuation`.
- **Aufgeräumt:** Das Spawnen (Wellenplan, Director, Teilungen, Obergrenze) steht in `RunSpawner`, weil `dungeon_world.gd` an die Zeilengrenze stieß.
- **Verhältnis zu Endlos-Dungeons:** Ein Dungeon mit `PlayerDeathEndCondition` ist von Anfang an endlos und bekommt Zeitskalierung und Druckphase automatisch (siehe oben). Das Weiterspielen braucht keinen eigenen Dungeon.

## Dungeon-Fenster: Leisten statt Start-Bildschirm in der Welt

- **Neu (Wunsch von Daniel):** Der Eintrag "Dungeon" der Navigation ist jetzt ein Panel (`DungeonPanel`, `shows_side_column = false`) statt einer Vollbild-Szene. Je Dungeon eine Leiste (`DungeonBar`): Name, Fortschritt oder was zur Freischaltung fehlt (Text, nicht nur abgeblendet), Reihe der Stufenknöpfe (frei wählbar, danach gesperrte zur Vorschau mit Tooltip), Modifikatoren, Stärke/Empfehlung/Bewertung und "Dungeon betreten". Texte und Maße in `DungeonUiConfig` (Gruppe "Dungeon-Fenster"), Knöpfe mindestens 48 px.
- **Start:** "Dungeon betreten" setzt `DungeonWorld.restart_dungeon_id`/`restart_tier` und bittet mit `fullscreen_scene_requested(scene, true)` um die Welt; das zweite Argument ist das bestehende `is_restart` der Hauptszene, die Welt beginnt also sofort wie nach "Wiederholen".
- **Neues Signal:** `GameState.dungeon_progress_changed`, damit das Fenster nach einem Lauf den neuen Fortschritt zeigt.
- **Entfernt:** Der `DungeonStartScreen` samt Tests und seinen Texten in `DungeonUiConfig`. Die Welt beginnt den Lauf nur noch mit `opened_as_restart`; ohne bleibt sie "bereit" (nur Tests).

## Fenstergröße und Beenden-Knopf

- **Ursache des abgeschnittenen Fensters:** Die Seitenspalte (Loot, im Debug-Build zwei Debug-Fenster) war mit 1002 px Mindesthöhe höher als die Basisauflösung (1080 px) abzüglich Kopf- und Fußzeile; das Layout wuchs über den Bildschirm. `SideColumn` ist jetzt ein `ScrollContainer` (Inhalt in `SideContent`), das Layout hat dadurch eine kleine Mindesthöhe. Test: `test_main_footer.gd`.
- **Beenden:** `QuitButton` unten links in der Fußzeile, ruft wie der Ladefehler-Dialog `get_tree().quit()`. Gespeichert ist schon, weil jede Aktion den Stand sofort schreibt.

## Keine Starter-Items

- **Bewusst anders als TheIdle (Wunsch von Daniel):** `starter_storage_item_ids` in `inventory_grid_config.tres` ist leer, ein neuer Charakter beginnt mit leerem Lager und leerem Inventar. Die Mechanik (`build_starter_storage_grid`) bleibt. Die Tests nehmen über `SaveFixture.load_content()` Starter-Items dazu, weil viele ein Item zum Verschieben brauchen.

## Elites größer, Teilend-Kopien mit Ring

- **Größe:** `EliteMultipliers.size_scale` von 1,35 auf 1,75 (PRD-Standard war 1,35). Neu `AffixEffect.get_elite_size_multiplier()`; `SplitEffect.elite_size_multiplier` (1,2) macht Teilend-Elites noch größer (1,75 x 1,2 = 2,1).
- **Kopien:** Bleiben normale Gegner ohne Elite-Werte und Affixe (keine Kettenteilung), tragen aber den Elite-Look: `SplitSpawn.look` (`EliteInfo.create_split_look`) mit Ring und Leuchten in der Farbe des Elites, in der Größe der Kopie. Bewusst ohne Affix-Punkte.

## Fähigkeiten, Upgrades und Seltenheit (PRD_Faehigkeiten_Upgrades_Seltenheit)

Das bestehende Optionssystem wurde erweitert, es gibt kein zweites.

- **Namen:** `AbilityUpgradeOption` und `AbilityUpgradeEffect` statt `UpgradeDef`/`StatEffect` aus dem PRD; Bezeichner und IDs englisch, Dateien unter `src/`.
- **Gewichtung:** `DungeonStatWeights` hat ein Feld je Wert statt eines Dictionarys (Inspector-Tooltip, Tippfehler fallen auf). Neu: `StatWeightsOverride` an `DungeonDef` (Ebene 3) und `TierOverrideDef` (Ebene 5), aufgelöst in `DungeonValueResolver` (`ResolvedValues.stat_weights`, Vorsatz `stat_weights`). Das Balancing-Fenster rechnet mit der Von-Stufe.
- **Stufen:** `max_picks_per_run` bleibt statt `max_stacks`; `later_stack_effects` trägt die Wirkung je Stufe. Tags als Bitmaske, `UpgradePoolConfig` ohne eigene Upgrade-Liste (die steht im Katalog).
- **Kartentext:** Beschreibung statisch, die Stärke steht in einer eigenen Zeile (kein `{wert}`-Platzhalter). Icons sind Buchstaben/Symbole, keine Bilddateien.
- **Ersatzkarten:** Nur, wenn nichts anderes ziehbar ist.
- **Verstärkter Feuerball** wurde durch Glühende Macht ersetzt; **Meteorschauer** behält seine alten Upgrades (keine fünf Stufen).
- **Geisterbrand:** Der Hinweis erscheint als Text über der Figur wie die Schadenszahlen.
- **Info-Box:** Das „i“ sitzt an der `DungeonBar` (Dungeon-Fenster) statt auf einem Start-Bildschirm, der entfiel.
- **Dev-Panel (F7):** nur im Debug-Build, meldet Wünsche, die Welt führt sie aus.
- **Schnellere Zauber:** als Schnellzauber mit −10 % je Stufe.
- **Auslagerungen** wegen der Zeilengrenze: `UnlockedAbilities`, `UpgradeBehaviors`, `DungeonRunBooking`, `DungeonCamera`.
- **Flachere EXP-Kurve und 4 Karten:** `xp_per_level` ab Level 10 flacher (165, 200, 240, 285, 335, 390, 450, 520, 600, 690, 790 statt 170 bis 2000), `choices_per_level_up` 4 statt 3 (Referenz: 3). Bewusst, weil Level-ups ab Level 10 zu selten kamen.
- **Begriffe für Größen:** „AOE-Radius“ (Feuerwelle, Flammenmantel, Meteorschauer, Feuersturm; Upgrade „Weite Flammen“ und die Radius-Stufen), „Aufsammelradius“ (EXP-Orbs, „Magnetismus“) und „Explosionsradius“ (Feuerball). Die Explosion des Feuerballs wächst bewusst nicht mit „Weite Flammen“, dafür kommt später ein eigenes Upgrade. Der Tag „Fläche“ heißt im Editor jetzt „AOE“ (Wert 2 unverändert).
- **Dungeon-Regeln als großes Fenster:** `popup_screen_ratio` (0,92) statt fester Höhe (`popup_height_px` entfällt); die Abschnitte stehen in Spalten (`wide_section_width_px`), jeder in der bisher kürzesten Spalte. Neue Abschnitte „Fähigkeiten“ (Beschreibung und Verbesserungen, `AbilityDisplay.upgrade_hint`) und „Begriffe“ (`StatTermDef` in `AbilityListUiConfig.terms`, „i“ mit Tooltip). Der Tooltip beim Überfahren des „i“-Knopfs bleibt schmal (eine Spalte).
- **Regeln-Fenster als eigenes Menü:** Das Fenster der Dungeon-Regeln hat eine linke Leiste (`NavButton`) mit Seiten (`InfoSection.Category`: Überblick, Fähigkeiten, Upgrades, Werte, Gegner, Elite-Gegner, Affixe, Beute) und einen undurchsichtigen Hintergrund (Theme-Variation `RulesWindowPanel`); die Texte brechen um, statt über den Rand zu laufen (keine feste Mindestbreite der Abschnitte mehr). Jeder Abschnitt gehört zu einer Seite; neue Inhalte werden dort einsortiert. Fähigkeiten und Upgrades sind je ein Abschnitt (Karte) pro Fähigkeit bzw. Seltenheit, die Affixe stehen getrennt von den Elites, dazu eine Zeile mit der Stärke der Elites (`EliteMultipliers`). Der Tooltip am „i“-Knopf zeigt weiter nur den Lauf (`DungeonInfoData.TOOLTIP_CATEGORIES`). Entfallen: das Einklappen der Upgrade-Liste, `Tone.SUBHEADING`, `subheading_gap_px`, `popup`-Texte zum Aus-/Einklappen.
- **Farben und Gegnerkarten im Regeln-Fenster:** Upgrades haben die Überschrift und den Farbpunkt ihrer Seltenheit (`UpgradePoolConfig.get_color`), die Begriffe einen Farbpunkt je `StatTermDef.color`. Jeder Gegner hat eine Karte (Kommt ab, Leben, Schaden mit Pause zwischen Angriffen, Lauftempo, EXP, Wirkung); die Werte sind die Basiswerte des Dungeons und der Stufe (`DungeonValueResolver`), ohne die Skalierung über die Zeit. Die Farben der Gegnerwerte stehen in `DungeonInfoUiConfig`.
- **Explosiv-Radius:** `explosive.tres` setzt `DeathExplosionEffect.radius_px` auf 270 (Referenz und Skript-Vorgabe: 90), bewusst dreifach.
- **(erledigt, wieder 12) Skelett-EXP war vorläufig 200:** `skeleton_melee.tres` hat `xp_reward = 200` (Referenz: 12), zum Testen. Der Test `test_the_melee_enemy_has_the_values_of_the_reference` schlägt deshalb fehl, bis der Wert endgültig entschieden ist (ausstehend, vom Nutzer später).
- **EXP-Werte angehoben (Daniels Wahl):** Skelett 14 (Referenz 12), Goblin 16 (14), Kultist 22 (20); der Elite-Faktor für EXP ist 7 statt 5. Die Tests und das Regeln-Fenster lesen die Werte aus den `.tres`.
- **Affix-Werte vom Nutzer:** Explosiv: Radius 270, Schaden 30 (Referenz 90 und 15). Teilend: Elite-Größe 1,4, Kopien 120 % Leben und Größe 0,9 (Referenz 1,2, 40 %, 0,7). Teleportierend: Landeabstand 150 (Referenz 250). Die Tests erwarten diese Werte. Feuersturm steht wieder auf den Standardwerten.
- **Feuersturm doppelt:** `tick_damage_ratio` und `pulse_damage_ratio` in `firestorm_config.tres` auf 3,0 (Skript-Vorgabe 1,5), bewusst.
- **Optik von Flammenmantel und Feuerwelle:** Der Mantel nutzt dieselbe Zeichnung wie der Feuersturm (`AuraDrawing`, Werte in `FlameCloakConfig.visuals`) und ist Feuerfarbe mit Deckkraft 0,25 (Referenz: grün 0x33cc44, 0,45). Die Feuerwelle läuft in `expand_ms` von der Figur zum Radius, mit durchgehendem Band (`band_width_px`) und Partikeln (`particle_spacing_px` usw. in `FirewaveConfig`); der Schaden bleibt wie in der Referenz im Moment des Pulses.
- **Feuersturm übernimmt den Radius:** `FirestormStats.radius_px` ist mindestens der größere gewachsene Radius von Flammenmantel und Feuerwelle (`inherited_radius_px`), sonst `radius_px` der Config mal Flächen-Boni. In der Referenz-Vorlage (PRD 9) nur die Config; Fehler zeigte sich im Spiel (Verschmelzung kleiner als die Vorgänger). Der Puls dehnt sich weiter um `pulse_scale` auf dem Radius aus.
- **Karten in vier Seltenheiten:** `UpgradeRarity.EPIC` (Wert 4, damit die gespeicherten Zahlen der .tres gleich bleiben; Rangfolge in `UpgradeRarity.ORDER`), `weight_epic` 7 und `color_epic` im Pool. Schaden (`glowing_power`), AOE-Radius (`wide_flames`, braucht AOE oder Aura) und Bewegungsgeschwindigkeit (`swift_feet`, neuer `MoveSpeedBonusEffect`) sind je vier Optionen mit +2, +5, +9, +20 %, ohne `max_picks_per_run`. Die Normal-Variante behält die alte ID, die anderen enden auf `_rare`, `_epic`, `_legendary`. Statt zufälliger Werte je Karte (Gedanke aus `project_faehigkeiten_wertebereiche`) würfelt die Ziehung die Seltenheit und damit den Wert. Legendäre Karten unterliegen weiter `max_legendary_per_run` (2) und `legendary_min_player_level` (5); Karten ohne Wahl-Grenze zeigen keine „Stufe“.
- **Spawn-Kosten Schütze und Magier 2:** `spawn_cost` von `goblin_ranged` (3) und `cultist_mage` (5) auf je 2. Mit den alten Kosten spart der Director für den teuren Eintrag, kauft im nächsten Takt aber meist ein billiges Skelett; der Magier kam in 5 Minuten etwa einmal vor (Simulation). Jetzt etwa 30 Magier und 50 Schützen in 5 Minuten.

## Wählbare Modifikatoren mit Beute-Bonus (Wunsch von Daniel, PRD_Dungeon_Skalierung 19 "Flüche/Heat")

- **Config:** `DungeonModifierDef` hat `is_selectable` (der Spieler darf ihn zuschalten) und `loot_bonus_percent` (mehr Beute, Prozent, nicht negativ). `swarm` +25, `fragile` +20, `long_lasers` +15, alle wählbar. Die Werte sind meine Vorschläge, nicht abgestimmt.
- **Beute:** Nur Items, keine EXP (Daniels Wahl). `ActiveModifiers.get_loot_multiplier()` = 1 + Summe der Boni / 100; die Boni mehrerer Modifikatoren werden addiert (die Wirkungen auf Gegner, Director und Figur multiplizieren sich weiter). `EnemyDrops.roll` bekommt den Faktor und vergrößert die Menge je Drop: der ganze Teil sicher, der Rest als Chance auf eins mehr (`scale_quantity`; 1 x 1,25 gibt in jedem vierten Fall 2). Bei Faktor 1 gibt es keinen zusätzlichen Wurf, die Zufallsfolge bleibt gleich. Die Dropchance ändert sich nicht.
- **Zusammenführen:** `DungeonContent.find_active_modifiers(dungeon, tier, chosen_ids)` = feste Modifikatoren des Dungeons und der Stufe, dann die gewählten; unbekannte oder nicht wählbare IDs fallen weg, jeder zählt einmal.
- **Übergabe:** `DungeonPanel` merkt die Wahl je Dungeon und gibt sie beim Betreten über `DungeonWorld.restart_modifier_ids` weiter (wie `restart_tier`, einmal gelesen und geleert). "Wiederholen" und "Nächste Stufe" behalten sie.
- **Oberfläche:** Schalter rechts neben den Stufen (`ModifierChoice` in `DungeonBar`, Tooltip mit Wirkung und Bonus); die Modifikator-Zeile nennt gewählte Modifikatoren und "Beute +x %". Die Dungeon-Regeln listen wählbare Modifikatoren mit Bonus ("Wählbar: ..."). Alle Texte in `DungeonUiConfig` und `DungeonInfoUiConfig`.
- **Offen:** Die Wahl wird **nicht im Spielstand** gespeichert; sie gilt nur, solange das Dungeon-Fenster besteht (wie die gewählte Stufe). Speichern hieße Schema 4 (`DungeonProgressEntry`, `SaveDictReader`, Migration). Die Stufen-Freischaltung zählt unabhängig von der Wahl. Die empfohlene Stärke und die Bewertung berücksichtigen die Modifikatoren nicht; der Ergebnis-Bildschirm nennt den Bonus nicht.

## Juwelier und Rahmen mit Bonusfeldern (PRD_Juwelier_Rahmen_Bonusfelder)

- **Form-Raster in `ItemShape`:** Das Raster mit `X` (Rahmenfeld), `O` (Bonusfeld) und `.` steht in `ItemShape.rows` des Rahmen-Items, nicht in `FrameDef.pattern`. Der Keilrahmen hängt nur über Ecken zusammen; `ItemShape` lässt Eck-Kontakt zu, sobald die Form ein `O` hat, und prüft, ob der Rahmen offen ist (`validate()` statt `push_warning`: ein fehlerhafter Rahmen macht `GameContent.validate()` ungültig und ist damit nicht spielbar).
- **Rahmen sind `GridEquipmentItemDef` mit `frame: FrameDef`**, Slot `FRAME`, Werte alle 0, leerer Upgrade-Eintrag. `FrameDef` hat nur `item_bonus` und `complete_item_bonus`. Es fehlen bewusst `complete_modifiers`, `required_item_tags` und `complete_effect_id` (es gibt weder `StatModifier` noch Item-Tags; nichts auf Vorrat) und der leere Talentbaum (es gibt kein Talentsystem).
- **Upgrade-Bonus statt Qualität:** Die Formel des PRD `wert × (1 + qualität) × (1 + item_bonus + complete_item_bonus)` rechnet im Spiel `wert × (1 + upgrade) × Rahmenfaktor` (`ActiveItem.frame_factor`). Die Aufschlüsselung der Werte hat eine eigene Quelle „Rahmen +X“ (`StatBreakdown.frame_bonus`, Teil von `flat_bonus`).
- **Eingabe:** Die Action heißt `mirror_item` (Taste F), nicht `inventory_mirror`; `rotate_item` bleibt. `allow_mirror` steht in `InventoryGridConfig`.
- **Aktives Raster 8 x 6** (Referenz 4 x 6), damit der Keilrahmen (6 x 5) hineinpasst. Das Lager bleibt 12 x 12.
- **Juwelier** ist `Skills.SkillType.JEWELCRAFTING` (Enum statt `StringName`-ID), Config `skills/jewelcrafting.tres` mit der Kurve der Schmiede, Rezept `craft_copper_wedge_frame` (30 Kupferbarren, 15 XP, Level 1) als `JewelcraftingRecipeDef`. Eigene Fehlercodes `JEWELCRAFTING_*`. Rahmen zählen als gefertigte Ausrüstung (`crafted-<n>`).
- **Spielstand:** Schema 5 enthält `mirrored` je Raster-Eintrag (Migration 3 → 4 setzt `false`) und den Skill `jewelcrafting` (Migration 4 → 5 setzt Level 1 / 0 XP).
- **Feature-Flag `jewelcrafting`:** Aus nimmt den Juwelier aus der Navigation und schaltet den Rahmenbonus ab (`CharacterStats` rechnet dann keinen Rahmenfaktor).
- **Dev:** Der Debug-Item-Geber hat einen Knopf „Kupferner Keilrahmen ins Lager“ (`GameState.add_debug_equipment_to_storage`, Instanz `debug-<n>`). Juwelier-Level setzen, Overlay und Konsolenausgabe von `FrameBonusResult` fehlen noch (kein F8-Skill-Screen im Projekt).

## Rahmenkatalog (PRD_Rahmenkatalog)

- **18 Rahmen als `.tres`:** Je Rahmen ein Item `src/config/items/<id>.tres` (nicht `res://data/items/frames/`: das Projekt nutzt `src/config/`) mit eigener `FrameDef` (keine geteilte Resource) und ein Rezept `src/config/recipes/craft_<id>.tres` (10 Kupferbarren, 15 XP, Level 1), je mit leerem Upgrade-Eintrag. Alle 18 Raster aus dem PRD sind unverändert übernommen: Sie sind geschlossen, die Rahmenfelder hängen (auch über Ecken) zusammen, die Zahlen der Übersichtstabelle stimmen, jede Form passt in 8 x 6, und für jeden Rahmen gibt es eine Beispiel-Füllung (die Tests halten sie als feste Tabelle in `FrameCatalogFixture`).
- **Katalog-Felder als Enum:** `FrameDef.catalog_group` ist ein Enum `CatalogGroup { LARGE, SMALL, MULTI }` (Regel 4) statt `StringName`, dazu `sort_order`. Die Gruppennamen „Groß“, „Klein“, „Mehrfach“ stehen in `JewelcraftingUiConfig.catalog_group_titles` (je ein Eintrag je Enum-Wert).
- **Keilrahmen bleibt bei 30 Kupferbarren** (das PRD nennt 20; Daniel hat 30 festgelegt). Er ist Gruppe Groß, `sort_order` 0.
- **Keine Beschreibung:** `ItemDef` hat kein Beschreibungsfeld, die Rezeptkarte zeigt Bonusfelder und Boni. Das Icon ist weiter der gemeinsame Platzhalter `equip-frame`; die Formvorschau der Rezeptkarte ersetzt ein eigenes Icon.
- **Juwelier-Fenster:** Die Rezepte stehen nach Gruppe, `sort_order`, Level und Name (`JewelcraftingPanel.sort_recipes_by_catalog`) mit Zwischenüberschriften. `RecipeList.show_recipes` hat dafür den optionalen Parameter `section_titles`; Schmelze und Schmiede übergeben keinen und sind unverändert.
- **Dev:** Der Debug-Geber legt die Rahmen nach Katalog sortiert an („[Groß] Kupferner Keilrahmen ins Lager“); „Alle Rahmen prüfen“ schreibt je Rahmen eine Zeile in die Konsole (`FrameCatalogCheck.build_report`: Rahmen-/Bonusfelder, passt in 8 x 6).

## UI-Überarbeitung (Theme)

- **Neues Erscheinungsbild** in `src/ui/theme.tres`, keine Funktionsänderung: tieferer Hintergrund (#0b0e14), Flächen in drei Stufen (#111620 / #181e2b / #212939), feine Ränder (#262e3f), größere Radien (10 Knöpfe, 14 Panels), Akzent Smaragd (#34d399) statt dem alten Grün.
- **Knöpfe:** Primärknopf mit sanftem Leuchten bei Hover, Sekundärknopf als Fläche mit Rand, Navigation ruhig (aktiver Eintrag getönt mit Akzentrand statt vollem Grün), Listen-Knöpfe (Rezept, Statuszeile, Upgrade-Karte) mit Fläche und Akzent bei Auswahl. Der Fokus ist ein 2 px Akzentring (vorher helles Grau), damit die Tastaturbedienung sichtbar bleibt.
- **Tooltip** weicht bewusst vom Referenzprojekt ab (GRID_TOOLTIP_UI: #14161c, #4a5170, Radius 6): #0e131c, Rand #364158, Radius 10, Schatten. Der Test in `tests/ui/test_theme.gd` hält den neuen Rahmen fest.
- **Raster-Farben** (`InventoryGridUiConfig`) an die neue Palette angeglichen: Linien/Rahmen #262e3f, aktives Raster #34d399, Item-Zellen #1e2638 / #3a4660, Hover #2a3550 / #7b8fc0 (Referenz: #2c303c, #4caf50, #2b3042, #4a5170, #3a4263, #8a94c4). Gewähltes Item (#ffd54f) und Upgrade-Marke bleiben.

## Warlock-Umbau: Arkankugel, Feuerwand, Strahlenkreuz (PRD Warlock-Mechaniken, 08.11.2026)

- **Ersetzt:** Geschoss (Nadel), Welle und Feuersäulen des Warlock sind samt Config, Szene und Tests entfernt; die Ausnahmen von Regel 11 oben („1:1 aus der Referenz“) gelten für sie nicht mehr. Behalten sind Bewegung (`BossMover`), Animationen, Hitbox, Lebensleiste, Beute, die Wut und die Heilung bei Fehlschuss (Logik, Werte und Tests unverändert). `HazardZone` (Meteoren im Dungeon), `AreaCast` (Deathknight) und `ObbShape` bleiben, weil andere Teile sie brauchen. `Warlock_Attack02_Effect.png` wird nicht mehr referenziert (die Datei bleibt), `Warlock_Death.png` nur noch für den `death`-Clip.
- **Pfade statt Vorschlag des PRD:** Configs in `src/config/` (Klassen `Warlock*Config`, `.tres` unter `src/config/warlock_attacks/`), Entscheidungen als reine Domain-Klassen in `src/domain/combat/` (`ArcaneOrbAbility`, `SweepWallAbility`, `RotatingBeamsAbility`, gebündelt in `WarlockAttacks`), Ansichten in `src/features/boss_arena/attacks/`. Die Kreis-gegen-Rechteck-Kollision der alten Welle ist `ObbCollision` (Domain), der Dungeon-`MageLaser` nutzt sie ebenfalls. Statt einer eigenen `WarlockPhasesParams`-Datei steht `WarlockPhasesConfig` als Teil der `warlock_gameplay_config.tres` (ersetzt `WarlockEnrageConfig` und die drei Schwellen).
- **Phasen und Wut:** `BossPhase.THREE` heißt jetzt Wut (`WarlockBossState.is_enraged()`); Phase 2 beginnt bei 75 %, die Wut bei 30 % (`phase2_hp_ratio`/`enrage_hp_ratio` in `WarlockPhasesConfig`; das PRD nannte zunächst 60 % und 25 %, nachgeschärft in 0.1.7). Die Wut multipliziert die Abklingzeiten mit 0,6, das Zaubertempo mit 1,3 und das Bewegungstempo mit 2,5 (der Wert der Referenz bleibt), die Vorwarnzeiten mit 1; dazu Farbton, Blitz und Kamerawackeln beim Beginn (neu, die Referenz hatte keine Wut-Optik).
- **Nicht umgesetzt (das PRD nennt es optional oder mit Standard 0):** Zusatzschaden der Feuerwand in Prozent des Lebens der Figur und Rückstoß, das Ghostfire-Sprite als Strahl und das Fließen der Strahltextur. Zusätzlich zu den Werten des PRD: `teleport_in_sec` (Einblenden in der Mitte), `beam_length_buffer_px`, `arena_exit_margin_px` der Kugel und die Maße der Optik, damit keine Zahl im Code steht (Regel 8).
- **Abweichung vom PRD:** Der Zauber der Arkankugel fliegt erst am Freisetzungsbild (Bild 4, 250 ms nach dem Beginn) los; während des Zaubers und 0,5 s davor bremst der Boss (`telegraph_duration_s`), wie vor dem alten Geschoss. Debug-Tasten (7, 8, 9 und 0 statt F7 bis F10, weil F8 im Godot-Editor das Spiel beendet; dazu Knöpfe unten rechts) ignorieren Abklingzeit und Phase, aber nicht die Sperre der großen Mechaniken (Feuerwand und Strahlenkreuz laufen nie zugleich).
- **Regeln-Fenster:** Die Erklärung steht nicht im Dungeon-Regeln-Fenster selbst, sondern im Pausenmenü des Boss-Kampfes (Knopf „Boss-Regeln“, nur gegen den Warlock); es öffnet dasselbe Fenster (`DungeonInfoPopup`) mit den neuen Seiten `InfoSection.Category.BOSS_ATTACKS` und `BOSS_PHASES`, gebaut von `WarlockInfoBuilder` aus der Config und den Texten in `WarlockInfoUiConfig`.

## Sound-System (PRD Sound-System, nur Gerüst; Phase 9 „Sound“ und Phase 10 „Einstellungen, Teil Ton“)

Gebaut ist das komplette Gerüst, **keine neuen Sounds**: Nur `LEVEL_UP` hat eine Datei (`assets/audio/spells/level_up.wav`), alle übrigen Ereignisse und alle Ambiente-Szenen sind still. Ein neuer Sound ist ein Eintrag in `src/config/audio/audio_config.tres` (Anleitung: `docs/sound_hinzufuegen.md`). Probe aus PRD 10 gemacht: eine Datei bei `UI_CONFIRM` eingetragen, der Klick auf einen Navigationsknopf klang auf dem Bus `Ui`, ohne Codeänderung (Probe-Test und Eintrag danach wieder entfernt).

- **Abweichungen vom PRD (Etappen):**
  - `SoundEventDef` kommt schon in Etappe 2 (nicht 3), weil der `VoiceLimiter` es liest. `level_up.wav` wird schon in Etappe 3 mit eingecheckt (sie lag unversioniert in `assets/audio/` und die Config verweist darauf); das Verschieben nach `spells/` folgt in Etappe 6.
  - Etappe 7: Szenen-Umbau getrennt von der Logik (`level_up_overlay.tscn` ohne die beiden Player); `DungeonUiConfig.level_up_sound` (lag nur uncommittet im Arbeitsverzeichnis) und `UpgradePoolConfig.legendary_sound` sind entfernt.
  - Etappe 10 (Boss) und 11 (Einstellungen) haben je einen eigenen Commit für Szenen (`.tscn`) und Logik.
- **Abweichungen vom PRD (Signaturen):**
  - `VoiceLimiter.plan_play(event_def, elapsed_ms, rng)` bekommt den `RandomNumberGenerator` als Parameter (das PRD nennt ihn nur im Text); `apply_play(plan, event_def, voice_id, elapsed_ms)` bekommt zusätzlich die Definition. `AudioService.setup(config, rng)` und `use_settings_repository(repository)` sind die Einspritzstellen für Tests und die Hauptszene; `get_default_settings()` kommt dazu (Knopf „Standard“).
  - `SettingsRepository.load_audio_settings(fallback)` bekommt die Standardwerte mit, weil kaputte einzelne Werte zu den Standardwerten werden sollen und das Repository sie sonst nicht kennt; `null` heißt weiter „noch nichts gespeichert“.
  - `AudioConfig.pause_ducking_fade_ms` (neu, Standard 250): Dauer des Leiser- und Wieder-Lauterwerdens im Pausenmenü (Regel 8, keine Zahl im Code). `play_for(event, duration_ms)` (Anhang 6.2) ist nicht gebaut, das PRD zählt es zur späteren Eintragung.
- **Config mit Einträgen für alle Ereignisse:** `audio_config.tres` hat einen Eintrag je Ereignis (ohne Datei, Kanal `Ui` für `UI_*`, sonst `Sfx`) und einen je Ambiente-Szene (ohne Datei), damit ein neuer Sound nur „Datei ziehen“ ist. Die Werte aus PRD 6 sind **nicht** übernommen (nur `max_voices` 1 und Priorität 8 bei `LEVEL_UP`). `LEVEL_UP` klingt mit 0 dB wie bisher; durch die Standard-Lautstärken (Gesamt 0,8 × Effekte 0,8) ist er etwa 4 dB leiser als vor dem Umbau.
- **Aufrufstellen (PRD 4), alle still bis auf `LEVEL_UP`:**
  - Navigation: `FeatureEntry.select_sound` (Standard `UI_CONFIRM`, Charakter: `UI_INVENTORY_OPEN`) und `FeatureEntry.ambience_scene` (Standard Werkstatt, Juwelier: `JEWELER`) in `feature_registry.tres`; eine Vollbild-Szene nennt ihr Ambiente selbst (`FullscreenFeature.ambience_scene`: Dungeon, Warlock-Arena, Deathknight-Arena), die Hauptszene setzt es beim Öffnen und stellt beim Schließen das des Panels wieder her.
  - Herstellen: `CraftingSounds` (`src/ui/`), aufgerufen von Schmelze, Schmiede, Juwelier; „hohe Qualität“ ab `QualityConfig.craft_flash_min_tier`.
  - Raster: `UI_ITEM_PLACED`/`UI_DENY` im `ItemGridBoard`, `UI_ITEM_DESTROYED` im `UpgradePanel`.
  - Dungeon: Treffer (`ENEMY_HIT`) und Schaden an der Figur (`PLAYER_HURT`) hängen an der Schadenszahl (`DungeonAudioCues.play_number`), Tod (`ENEMY_DEATH`/`ELITE_DEATH`, dafür hat `EnemyDeath` jetzt `is_elite`) an `_drop_loot`; `FIREBALL_CAST` im `DungeonFireball`/`FireballWeapon`, `PLAYER_DEATH` in `PlayerCharacter.play_death` (einmal), `PLAYER_REVIVED` in `UpgradeBehaviors`, `MAGE_BEAM_CHARGE` beim Wechsel des Strahls in die Vorwarnung (`MageEnemyView`), `UI_POP` bei Kartenwahl und Pausenmenü. `dungeon_world.gd` steht am Zeilenlimit: Das Dev-Panel holt den Geisterbrand über `DungeonContent.find_first_on_hit_debuff`, damit die zwei neuen Zeilen Platz haben.
  - Boss: `BOSS_APPEAR`, `BOSS_HIT`, `BOSS_DEFEATED`, `BLINK`, `PLAYER_HURT`, `PLAYER_REVIVED` in `boss_arena.gd`; die Angriffe des Warlock in `WarlockAudioCues` (Zauberbeginn der Kugel, Vorwarnung von Wand und Kreuz je beim Wechsel, Wut). Der Deathknight hat nur die allgemeinen Ereignisse.
  - Pausen: `PauseMenu.open/close` und das Level-up-Overlay rufen `set_paused_ducking`.
  - **Ohne Aufrufstelle** (das PRD nennt sie in Abschnitt 4 nicht): `RUN_WON`, `LOOT_COLLECTED`, `PLAYER_HEALED`.
- **Einstellungen-Fenster:** `PROCESS_MODE_ALWAYS` statt nur `WHEN_PAUSED`, damit es in der Hauptszene (ungepausiert) und im Pausenmenü funktioniert. „Standard“ lässt „Ton aus“ unverändert. Der Knopf in der Kopfzeile heißt „⚙ Einstellungen“ (Text in `SettingsUiConfig.open_button`); ob die Schrift das Zahnrad zeigt, ist ungeprüft (kein Fenster im Testlauf). Das Fenster speichert beim Loslassen, beim Schalter, bei „Standard“ und beim Schließen; ein Speicherfehler zeigt eine Meldung und wird mit `push_error` geloggt. „Fortschritt zurücksetzen“ berührt die Datei `settings.cfg` nicht (eigenes Repository, eigene Datei).
- **Leistung (PRD 7):** `AudioService.play()` für ein Ereignis ohne Datei braucht 0,15 µs je Aufruf (200 000 Aufrufe, vor Limiter und Nodes zurück). Horde-Benchmark (`tools/benchmark_horde.gd`, misst nur die Domain): 150 Gegner 1,97 ms (vorher 1,9 ms), 1000 Gegner 16,1 ms (vorher 14 ms, im Rauschen der Maschine; die Rechnung hat sich nur um ein Feld in `EnemyDeath` geändert). Nach dem Eintragen echter Treffer-Sounds Benchmark wiederholen.
- **Stand der Prüfung:** `tools/check.ps1` ist bis auf **einen** Test grün, der schon vor dem Sound-Umbau fehlschlug: `test_build_info_adapter` erwartet Version 0.1.6, `project.godot` steht (uncommittet, nicht von diesem Umbau) auf 0.1.7.

## Inventar 2.0, Phase A (Darstellung und Fenster-System)

- **Umfang:** Schriftzug und Itemfarbe (`ItemDef.short_name`/`color`/`description`), „Kategorie · Größe“ und Beschreibung im Infokasten, „Belegt X / Y Felder“, `InventoryWindow`, `InventoryWindowManager` (Öffnen-Arten schwebend/Seitenleiste, Esc), `ToastLabel`, Flag `FeatureFlags.inventory_labels`. Spieltest steht aus.
- **Flag nicht im Enum `Feature`:** `inventory_labels` ist ein eigenes `bool` in `FeatureFlags`, weil jedes `Feature` einen Navigationseintrag bekäme.
- **Config in `InventoryGridUiConfig`** statt einer neuen `inventory_ui_config.tres` (vorhandener Name hat Vorrang, PRD 7.2). Die Öffnen-Art liegt im `SettingsRepository` (`load/save_window_open_mode`, Sektion `inventory`), nicht im Spielstand.
- **Noch nicht umgesetzt, weil es ohne Taschen/Stationen nichts zu tun gibt (Phase B):** Doppelklick/Rechtsklick öffnet ein Fenster, grüner Innenrand offener Items, Mengenzahl unten rechts, Marke `▦`/`⚒`, Streifenmuster, Zieh-Schwelle 4 px und Doppelklick-Zeit 380 ms. Lager und aktives Raster bleiben `TitledPanel`; das Fenster-System hat noch keinen Aufrufer (der Manager hängt in `InventoryGrids`, Knopf und Test erreichen es).
- **Bewusst anders als der Prototyp:** Abgerundete Ecken und 1 px Abstand zur Zellkante fehlen (das Raster zeichnet Zelle für Zelle mit Rand); Tooltip-Verzögerung bleibt Godots Standard (Projekteinstellung), nicht 0 ms; Tooltip ist Godots eigener Infokasten.
- **Items:** Alle Ausrüstungen haben eine Farbe (Kupfer/Eisen braun, Warlock lila), Ringe und Ketten einen Kurznamen. Rahmen behalten ihre Rahmenfarbe. Beschreibungen sind noch leer (`description`).


## Inventar 2.0, Phase B, Teil 2 (Taschen im Spiel)

Teil 1 war das Container-Modell (`ItemCategory`, `ContainerDef`, `BagItemDef`, `ItemContainer`, `InstanceIdSource`). Teil 2 schließt es an und ersetzt das Mengen-Inventar.

- **Besitz:** `ItemHoldings` (src/domain) hält aktives Raster, Lager, `bag_contents` (Instanz-ID der Tasche -> `BagContents`) und `next_stack_number`. `SaveData.holdings` ersetzt `inventory`; `active_grid` und `storage_grid` sind Getter darauf. Wie viel es von einem Material gibt, ergibt sich aus den Stapeln (`count_of`, `get_quantities`); es gibt keinen zweiten Mengen-Stand. Hineinlegen von Material (`with_material_added`): passende Taschen (engster Filter zuerst, bei gleicher Enge in der Reihenfolge im Lager), dann Lager; Verbrauchen (`with_taken`): erst Taschen, dann Lager, kleinste Stapel zuerst. Neue Stapel bekommen `stack-<n>` aus `next_stack_number`; Ausrüstung behält ihre ID (Qualität und Upgrade hängen daran).
- **Spielstand Schema 7:** Einträge haben `count`, dazu `bag_contents` und `next_stack_number`. Das Dokument legt die Taschen-Inhalte als eigenes Objekt neben die Raster (PRD 6 sah `inner` im Eintrag vor; gleichwertig, aber ohne Verschachtelung im Leser). `SaveMigration` (6 -> 7) kennt den Inhalt nicht und benennt `inventory` in `legacy_inventory` um; `SaveInventoryMigration` legt danach (typisiert, mit `GameContent`) die Starter-Taschen ins Lager und das alte Inventar als Stapel. Was beim Umstellen nirgends Platz findet, wird mit `push_error("SAVE_MIGRATION_ITEMS_LOST ...")` gemeldet; PRD 6.4 („Lager vorübergehend vergrößern“) ist bewusst nicht umgesetzt, weil die Lagergröße eine Config ist und nicht pro Spielstand wächst (bei 12 x 12 und Stapeln von 50 praktisch nie nötig).
- **Prüfung beim Laden (`SaveContentCheck`):** Jedes Item muss in den Filter seines Containers passen (`SAVE_CONTAINER_REJECTS_ITEM`), die Stückzahl liegt zwischen 1 und der Stapelgröße (`SAVE_INVALID_STACK_COUNT`), ein Inhalt gehört zu einer Tasche im Lager (`SAVE_BAG_CONTENTS_UNKNOWN_BAG`), `stack-N` nur mit N < `next_stack_number`. Entfallen sind `SAVE_NEGATIVE_QUANTITY`, `SAVE_INVENTORY_CONTAINS_EQUIPMENT`, `SAVE_INVENTORY_CAP_EXCEEDED`, `SAVE_GRID_CONTAINS_NON_EQUIPMENT`.
- **16-Slot-Regel entfällt** (`InventoryStock`, `InventoryCategory`, `GameContent._validate_inventory_slots`, Beschluss 26): Der Platz ist jetzt der in Taschen und Lager. Schmelzen lehnt weiter ab, wenn das Ergebnis nicht hineinpasst (`SMELTING_INVENTORY_FULL`, Plan nach dem Abziehen der Zutaten, sodass ein ganz verbrauchter Stapel sein Feld freigibt); Schmieden und Juwelier planen das Ablegen des Stücks nach dem Abziehen der Zutaten ebenso. Pläne (`SmeltingCraftPlan` usw.) tragen `holdings_after`. `DungeonLoot.apply_dungeon_loot` gibt jetzt `DungeonLootBooking` zurück (Bestand und verfallene Mengen; Beschluss 26 hatte das Gegenteil verlangt, weil die Kategorie nie voll sein konnte, jetzt kann das Lager voll sein); `GameState` meldet es als Signal `dungeon_loot_lost`.
- **Zerstören** gilt nur für Ausrüstung (`ITEM_DESTROY_NOT_EQUIPMENT`); die Instanz darf in jedem Container liegen. `ItemUpgrade.apply_item_upgrade` bekommt den `GameContent` (Kosten kommen aus allen Containern).
- **Signale:** `grid_changed` kommt bei jeder Änderung eines Containers (auch beim Schmelzen, weil Stapel im Lager liegen), `inventory_changed` nur, wenn sich eine Materialmenge ändert (die Panels hören darauf).
- **Verschieben:** `GridMove` kann in eine Tasche zielen (`create_in_bag`, `get_target_container_id`); `InventoryGrid.plan_grid_move` arbeitet auf `ItemHoldings` und prüft den Filter des Ziels (`GRID_CONTAINER_REJECTS_ITEM`, `GRID_UNKNOWN_CONTAINER`). Neu `InventoryTransfer` (`plan_insert_into_container`, `plan_merge_stacks`, `plan_quick_move`, Ergebnis `TransferPlan`) und `GameState.check_item_transfer/transfer_item/check_stack_merge/merge_stacks/quick_move_item`. `GridLayouts` bleibt als Namensraum des Enums `GridName` und als Eingabe der Reparatur.
- **Oberfläche:** `GridItemView` zeigt auch Material und Taschen (Mengenzahl unten rechts, Marke `▦ 5×4`, diagonales Streifenmuster, grüner Innenrand bei offenem Fenster) und meldet Doppelklick und Shift + Klick; `ItemGridBoard` zeigt jeden Container (`bag_instance_id`), legt beim Ablegen auf eine Tasche hinein (blaue Vorschau `preview_transfer_color`), legt Stapel zusammen und meldet Kurzmeldungen; `BagWindowContent` ist das Innere eines Taschen-Fensters; `InventoryGrids` öffnet die Fenster, aktualisiert die grünen Ränder und führt Shift + Klick aus. Neue Texte, Farben und Maße stehen in `InventoryGridUiConfig` (Gruppen „Taschen und Stapel“, „Tooltip“, „Texte“). Das Material-Fenster (`LootPanel`) ist gelöscht; Material sieht man im Lager und in den Taschen.
- **Die Taschen-Fenster sind nicht gespeichert:** Beim Neustart sind alle zu (wie in der Referenz-Vorgabe „Fenster öffnet sich auf Wunsch“).
- **Offen / bewusst nicht umgesetzt:** Reparatur von Taschen-Inhalten nach einer Änderung der Item-Formen (nur Lager und aktives Raster, `repair_grid_layouts`); die Meldung „Lager voll – X verloren“ erscheint nur, solange das Inventar-Fenster offen ist (am Laufende gibt es noch keine Anzeige im Ergebnisbildschirm); Ziehbeginn erst ab 4 px (PRD 3.3) ist nicht gesetzt (Godot-Standard 10 px); Stapel teilen (PRD 10).

## Inventar-Look (docs/PRD_Inventar_Look_Godot.md)

- **Umgesetzt:** Item als ein Block (`GridItemView._draw`: StyleBox je Zelle, Rand und Rundung nur an Außenkanten, gecacht, Zellen überlappen 1 px, damit bei 1280x720 keine Naht bleibt); Smaragd-Palette und Linien 2 px in `InventoryGridUiConfig`; Inter (Variable Font, `tnum` für Tabellenziffern, SemiBold als `InventoryTitleLabel`/`InventoryItemLabel`) als Standardschrift; Theme-Varianten `InventoryWindowPanel`/`-Header`/`-Body`, `InventoryButton(Selected)`, `InventoryToastPanel`, `Inventory{Dim,Text,Title,Item}Label`, neuer `TooltipPanel`; `texture_filter = Linear` an den Inventar-Wurzeln; Tooltip-Verzögerung 0,05 s (`project.godot`); Tweens für Hover (0,08 s), Fenster-Öffnen (0,12 s), Aufblinken (0,5 s), Toast (0,2 s), alle in der Config.
- **Lager und aktives Raster** sind jetzt feste `InventoryWindow` (Kopfzeile mit grauem Zusatz, graue Zeile über dem Raster, ohne ✕).
- **Test-Werte geändert:** Die Tests, die Farben, Linienbreite und Tooltip-Rahmen aus TheIdle festnagelten, prüfen jetzt die Werte des Looks (jeweils mit Kommentar).
- **Globale Folgen:** Die neue Standardschrift gilt für das ganze Spiel. `tnum` hält die Breiten von Zahlen gleich (sonst schwankte die Breite des Juwelier-Panels je nach Ziffern). Die übrigen Panels (z. B. „Verbessern“) bleiben im blaugrauen Theme; nur das Inventar ist smaragdgrün.
- **Nicht umgesetzt:** `CountLabel`/`MarkLabel`/Streifenmuster (gehören zu Stapeln, Taschen, Stationen, Phase B/C); F12-Screenshot-Taste (stattdessen `tools/screenshot.gd`, Zustand `items`; die Hilfsszene dazu ist seit 25.11.2026 gelöscht).
- **Abweichung vom Prototyp:** Lange Namen in schmalen Items werden mit „…“ gekürzt statt umgebrochen („Kupferha…“ bei 2 Zellen).

- **Smaragd-Theme für das ganze Spiel:** Die blaugrauen Farben in `src/ui/theme.tres` sind auf die Smaragd-Palette umgestellt (Text #e3efe9, Panel #14201c, Panel2 #1a2a25, Linie #24382f, Akzent #10b981, gedämpft #7f978c, Hintergrund #0c1311; Hover-Akzent #34d399), dazu `default_clear_color` in `project.godot`. Andere Configs hatten keine blaugrauen UI-Farben. Geprüft per Screenshot (Hauptszene, Charakter); Dungeon- und Boss-Oberflächen nicht einzeln angesehen.

## Inventar 2.0, Phase C, Teil 1 (Schmelzofen)

Stationen sind Items im Lager mit eigenen Fächern; als Erstes der Schmelzofen. Schmiede und Juwelier folgen nach dem Spieltest (PRD 9, Schritt 4).

- **Station als Item:** `StationItemDef` (Form, Art, Fächer) mit `StationCompartmentDef` (Name, Überschrift, Rolle Eingabe/Zusatz/Ausgabe, `ContainerDef` mit Filter). `ItemCategory.of` kennt `STATION`; ein Fach lässt weder Taschen noch Stationen zu. Der Schmelzofen steht in `station_smelter.tres` (4×3; Eingabe 3×2 Erz, Zusatz 2×1 Glutkohle, Ausgabe 3×2 Barren), die Glutkohle in `glow_coal.tres` (Stapel 20).
- **Fächer im Besitz:** Der Inhalt eines Fachs liegt wie der einer Tasche in `ItemHoldings.bag_contents`, unter dem Namen `<Instanz-ID der Station>/<Fach>` (`ContainerIds.of_compartment`). So funktionieren Ziehen, Verschieben, Tooltips und Speichern ohne neue Wege. Abweichung vom PRD 6 (`slots: {name: container}` im Eintrag), aus demselben Grund wie bei den Taschen.
- **Material im Ofen zählt nicht:** `count_of` und `get_quantities` ignorieren Stationsfächer, `with_taken` holt nichts heraus. Sonst würde ein anderer Beruf Erz zählen, das er nicht nehmen kann.
- **Spielstand Schema 8:** Ein Dokument von Version 7 oder älter bekommt beim Laden die Starter-Stationen (`InventoryGridConfig.starter_station_item_ids`, deterministische ID `starter-station-<Index>-<Item>`); die Migration merkt das nur mit dem Schlüssel `add_starter_stations` vor (wie `legacy_inventory` bei Version 7). Hat das Lager keinen Platz, fehlt der Ofen (wird geloggt nur durch den fehlenden Eintrag; bei 12×12 praktisch ausgeschlossen). `SaveContentCheck` prüft die Fächer wie Taschen.
- **Schmelzen:** `SmelterCraft` (`plan_fill_ore`, `smelt`, `plan_empty_output`) im Muster plan/apply. Jeder Barren nimmt das Erz des ersten Rezepts, für das genug in der Eingabe liegt und das Level reicht, und Glutkohle, wenn sie Erz spart (`SmelterConfig.coal_ore_saving` = 3, also 10 → 7; ein Barren kostet mindestens 1 Erz, bei Eisen und Mithril mit 1 Erz wird keine Kohle verbraucht). XP und Ereignisse kommen aus `SmeltingCraft.apply_smelting_craft`, je Barren einmal. Die Vorschau in der Infozeile rechnet dasselbe durch (`GameState.preview_smelter`).
- **Ziehen auf die Station:** `InventoryTransfer` legt ein Item auf einer Station in das erste Fach, das Shift + Klick annimmt (Eingabe, Zusatz) und dessen Filter es durchlässt; die Ausgabe nimmt von außen nichts an (per Ziehen direkt in das Ausgabe-Raster geht es, weil sein Filter Barren zulässt).
- **Oberfläche:** `SmelterWindowContent` (Infozeile, Regelzeile, drei Fächer als `BagWindowContent` mit eigener Überschrift, vier Knöpfe), Texte in `SmelterUiConfig`. `InventoryGrids` öffnet Stationen wie Taschen; die Marke ist `⚒`.
- **Flag `stations_in_inventory`** (Standard an): Die Navigation zeigt dann keinen Eintrag „Schmelze“ (`FeatureFlags.is_replaced_by_station`, `FeatureRegistry.get_enabled_entries`); mit `false` läuft alles wie vor Phase C (der Ofen liegt dann trotzdem im Lager und funktioniert). Die Test-Hilfe `SaveFixture.load_content` stellt das Flag auf `false`, damit die Tests der Hauptszene die Schmelze weiter prüfen.
- **Glutkohle als Beute:** 5 % bei allen drei Gegnern (Elites haben ihren Beute-Faktor); PRD 5.4 nennt Elites und „kleine Chance bei allen“, die Zahlen stehen in den Gegner-Configs.
- **Noch offen in Phase C:** Schmiede (Qualität für Rüstung, Knochenstaub, Geisteressenz, Rezeptliste im Fenster), Juwelier-Station; der alte Schmelz-Panel-Code bleibt, solange das Flag ihn noch ermöglicht.

## Inventar 2.0, Phase C, Teil 2 (Schmiede)

- **Station:** `station_forge.tres` (3×3; Barren 2×2 nur Barren, Zusatz 2×1 Knochenstaub/Geisteressenz, Fertig 4×4 nur Ausrüstung), `StationType.FORGE`. Neue Materialien `bone_dust` (Stapel 20) und `spirit_essence` (10), Icons als Platzhalterfarben.
- **Gemeinsames:** `StationBays` (die drei Fächer einer Station) und `StationBulk` (alles Passende einfüllen, Ausgabe leeren) gehören Schmelzofen und Schmiede; `SmelterCraft` nutzt sie jetzt. Beim Leeren geht Ausrüstung mit ihrer Instanz-ID ins Lager (daran hängen Qualität und Upgrade), Material wie Beute in Taschen und Lager. `StationWindowContent` ist die gemeinsame Basis der Fenster.
- **Schmieden:** `ForgeCraft.forge` nimmt die Barren aus der Eingabe (nicht aus dem Lager), bei gewähltem Zusatz ein Stück aus dem Zusatzfach, legt das Stück als `crafted-<n>` in die Ausgabe und bucht XP und Zähler über `SmithingCraft.apply_smithing_craft`. Die Qualität würfelt `QualityRoll.pick_tier` mit den Chancen aus `ForgeConfig` (PRD-Tabelle, je Zusatz ein `ForgeAdditiveDef`; Normal ist der Rest). Kein Level-Abstand, kein Mitleid (PRD 5.3: nur für Schmuck). Die Fehlercodes für Rezept, Level und Material bleiben die `SMITHING_*`, neu sind `FORGE_*`.
- **Kunstwerk-Rüstung** hat keinen Effekt (PRD: offener Punkt); sie bekommt nur den Wertebonus, `item_artwork_effects` bleibt leer.
- **Zusatz wählen:** Das gewählte Rezept und der Zusatz sind Zustand des Fensters (Knopf-Gruppen). Ein Zusatz, der nicht im Zusatzfach liegt, ist nicht wählbar.
- **Spielstand Schema 9:** Wie bei 7 → 8 merkt die Migration (`8 → 9`) nur vor, dass die Starter-Stationen ins Lager gehören (`add_starter_stations` legt nur fehlende an), so bekommen schon umgestellte Spielstände die Schmiede.
- **Navigation:** Das Flag `stations_in_inventory` blendet jetzt auch „Schmiede“ aus (`FeatureFlags.is_replaced_by_station`). Das alte Schmiede-Panel bleibt für `false`.
- **Noch offen:** Drops für Knochenstaub und Geisteressenz (PRD 5.4: Skelett, Kultist; bewusst später), Juwelier-Station, die Kontext-Dateien.
- **Rezeptauswahl statt Knopf-Spalte:** Das Schmiede-Fenster zeigt keine Rezeptliste mehr neben den Fächern, sondern den Knopf „Rezept wählen …“. Er ersetzt die Fächer durch eine scrollbare Liste (nach dem ersten Barren des Rezepts gruppiert, je Rezept Kosten, Werte des Stücks mit `ItemStatList`, XP; gesperrte grau). Ein Klick wählt und kehrt zurück, „Zurück“ bricht ab. Das gewählte Rezept steht mit seinen Werten über den Fächern. Die Auswahl ist eine Seite im Fenster, kein zweites Fenster (kein Unterfenster-Verhalten zu pflegen). Texte in `ForgeUiConfig`.

## Taschen in Taschen

- **Regel:** Ein Container nimmt Taschen und Stationen nur auf, wenn `accepts_bags_and_stations` gesetzt ist (Lager) oder ihre ID einzeln in `accepted_item_ids` steht; die Kategorie Tasche im Filter genügt nie. Der Lederrucksack nennt `bag_ore` und `bag_jewelry_box`. Das ändert die PRD-Entscheidung 3 („keine Verschachtelung“) bewusst nach Wunsch; Stationen bleiben nur im Lager.
- **Config-Prüfung:** `GameContent` meldet eine Tasche, die sich selbst, eine Station oder einen Kreis (A nimmt B, B nimmt A) annimmt.
- **Besitz:** Der Inhalt einer Tasche liegt weiter unter ihrer ID in `bag_contents`, egal wo sie liegt, und wandert deshalb mit. `get_container_def` findet jede Tasche, `with_taken` und `with_material_added` suchen alle Taschen (erst die im Lager, dann die darin; der engste Filter zuerst), `without_instance` nimmt den ganzen Teilbaum mit. Der Spielstand bleibt Schema 9 (Rucksack-Inhalt war schon vorher in `bag_contents` lesbar; `SaveContentCheck` prüft den Filter jeder Tasche).
- **Infokasten:** Der Filter-Text einer Tasche nennt auch einzeln angenommene Items („Material, Ausrüstung, Schmuck, Rahmen, Erzbeutel, Schmuckschatulle“).

## Inventar 2.0, Phase C, Teil 3 (Juwelier-Station)

- **Station:** `station_jeweler.tres` (3×3; Barren 2×2 nur Barren, Fertig 7×6 nur Schmuck und Rahmen), `StationType.JEWELER`. **Kein Zusatzfach** (Entscheidung mit Daniel: PRD 5.5 nennt eines, aber der Juwelier hat keinen Zusatz; die Qualität bleibt Level-Abstand, Garantie und Kunstwerk-Effekte). `StationBays.find` bekam dafür den Parameter `needs_additive` (Standard `true`; der Juwelier ruft mit `false`, `additive_id` bleibt dann leer).
- **Ausgabegröße 7×6:** Der größte Rahmen ist 7 breit und 6 hoch; `test_every_jeweler_output_fits_into_the_output_compartment` prüft, dass jedes Rezept hineinpasst.
- **Herstellen:** `JewelerCraft.craft` nimmt die Barren aus der Eingabe (nicht aus dem Lager), legt das Stück als `crafted-<n>` in die Ausgabe und ruft dann `JewelcraftingCraft.apply_jewelcrafting_craft` auf (XP, Zähler, Qualitätswurf mit Level-Abstand, Mitleid und Kunstwerk-Effekt unverändert). Fehlercodes für Rezept, Level und Material bleiben die `JEWELCRAFTING_*`, neu sind `JEWELER_*`. `JewelerResult` trägt zusätzlich den gewürfelten Effekt.
- **Fenster:** `JewelerWindowContent` (Rezeptauswahl wie bei der Schmiede, Werte bei Schmuck, Rahmen-Boni bei Rahmen, Chancenzeile über `QualityRecipeLine`, Kunstwerk-Pop-up). Die Texte stehen in `JewelerUiConfig`; Gruppen-Überschriften und Bonus-Formate kommen aus der `JewelcraftingUiConfig`.
- **Spielstand Schema 10:** wie 8 → 9: Die Migration merkt nur vor, dass die Starter-Stationen ins Lager gehören.
- **Navigation:** `stations_in_inventory` blendet jetzt auch „Juwelier“ aus; das alte Panel bleibt für `false`.
- **Nicht übernommen:** Die Dev-Werkzeuge des alten Panels (erzwungener Qualitätswurf, `JewelcraftingDebugTools`) gibt es in der Station nicht; `JewelerCraft.craft` hat den Parameter `forced_roll`, falls sie später gebraucht werden. Der Blitz am Symbol nach dem Herstellen entfällt (die Station zeigt kein Rezept-Symbol).
- **`game_state.gd`** ist mit den Station-Aktionen über 1000 Zeilen; `max-file-lines` ist deshalb in `game_state.gd` abgeschaltet. Die Station-Aktionen (Schmelzofen, Schmiede, Juwelier) sind ein guter Schnitt für eine spätere Auslagerung.

## Inventar 2.0, Phase C: Rezeptübersicht für Schmiede und Juwelier

- **Übersicht statt Knopfliste:** `RecipePicker` (PopupPanel, 80 × 85 % des Bildschirms) zeigt eine `RecipeCard` je Rezept, nach Gruppen geordnet. `RecipeInfo` (Form, Name, Kosten, Größe, Werte) steckt in jeder Karte und ist zugleich die Zusammenfassung oben im Station-Fenster. `RecipeChoice` bereitet ein Rezept für beide auf; Maße und Texte stehen in `RecipePickerUiConfig`. Schmiede und Juwelier nutzen dieselben Bausteine, nur ihre Gruppen und Zeilen unterscheiden sich.
- **Form sichtbar:** `FramePatternPreview` bekam `cell_size_px`, `item_color` und `show_grid` (Raster hinter der Form, `FrameUiConfig.preview_grid_color`). Die Größe ist einheitlich (16 px je Feld), damit sich Stücke vergleichen lassen. Belegt sind die Rahmenfelder; Bonusfelder bleiben für andere Items frei und stehen extra in der Größenzeile.
- **Kleinere Schrift:** Die Station-Fenster nehmen die Varianten `InventoryTextLabel`/`InventoryDimLabel`/`InventoryAccentLabel` (neu, 15 px) und `InventoryButton` statt der Standardgröße 24. `ItemStatList` hat dafür `label_variation`. Neu im Theme: `InventoryCard`/`InventoryCardHover`.
- **Zwei Stolpersteine:** (1) Ein umbrechendes Label berechnet seine Höhe beim ersten Layout für Breite 0 und bläht das Fenster auf; deshalb haben die Labels in `RecipeInfo` eine feste Mindestbreite (`text_width_px`). (2) Ein Unterfenster (PopupPanel), das schon im Baum der Station hängt, vergrößerte das Fenster; die Übersicht wird deshalb erst beim ersten Öffnen erzeugt (`StationWindowContent._open_recipe_picker`).
- **Entfernt:** die Rezeptknöpfe und die Seite „Rezept wählen“ im Fenster; ihre Texte (`recipe_format`, `group_format` usw.) sind aus `ForgeUiConfig` und `JewelerUiConfig` raus. Beim Juwelier steht der Rahmen-Bonus als eine Zeile (`frame_bonus_format`).
- **Nicht prüfbar mit dem Screenshot-Werkzeug:** Das PopupPanel (eingebettetes Unterfenster) wird im SubViewport nicht mitgezeichnet; das Bild der Übersicht entstand aus dem umgehängten Inhalt. Wie das Fenster im echten Spiel aussieht, muss Daniel prüfen.

## Dritter Boss „Der Seelenhirte“, Etappe 1: Grundlage in der Arena (PRD_Boss3_Seelenhirte, Abschnitt 6)

- **Mehrere Ziele:** `BossCharacter` hat Funktionen mit Standardverhalten (`get_targets`, `take_damage_on`, `get_player_constraint`, `get_contact_hitboxes`, `heals_on_player_miss`, `set_player_profile`, `get_player_healing_multiplier`). Warlock und Deathknight überschreiben keine davon und verhalten sich wie vorher. Die Waffe bekommt `Array[CombatTarget]` statt eines Kreises; `hit_registered` und `effect_hit_registered` melden die `target_id` als **letzten** Parameter (die Indizes der bestehenden Tests bleiben).
- **„Erstes Ziel auf dem Weg“ ohne `strike_crowd`:** `FireballFlight.find_first_target` wählt unter den berührten Zielen das, in dessen berührbaren Kreis der Feuerball auf seiner Bahn zuerst eingetreten ist (nicht die Reihenfolge der Liste). `strike_crowd` aus dem Dungeon passt nicht: Es nimmt das getroffene Ziel aus der Explosion heraus und kennt Durchschlag und String-IDs. In der Arena trifft die Glutkern-Explosion das getroffene Ziel aber zusätzlich; mit `strike_crowd` hätte der Warlock Schaden verloren.
- **Kunstwerk-Effekte über die Zielliste:** Die Glutkern-Explosion und die Phönixfeder treffen jedes Ziel in ihrem Radius (bei einem Ziel wie vorher). Schmelzpunkt zählt je Ziel (`str(target_id)`), `MELTING_TARGET_ID` entfällt.
- **Bewegungsgrenze:** Die Arena begrenzt den Schritt nur, wenn die Mitte der Figur vor dem Schritt im Kreis lag. Wer hinausgeblinkt ist, wird nicht zurückgeholt, egal, ob der Boss das Verlassen schon bemerkt hat. Die ganze Hitbox bleibt im Kreis (Käfig 70, Figur 18: 52 Platz).
- **Kontaktschaden:** höchstens einmal je Frame über alle Kontaktkreise.
- **Profil fest beim Kampfstart:** Die Arena liest die Endwerte jetzt vor `_install_boss` und baut das `PlayerCombatProfile` einmal vor `begin`; ein späteres `stats_changed` ändert es nicht (PRD 4.1: „einmal beim Kampfstart“).
- **Keine Rundung (Daniel, 12.11.2026):** `EncounterScaling` rundet weder Leben noch Schaden, abweichend von PRD 4.1 („auf ganze Zahlen gerundet“). Opferseele bei Schaden × 2 also 13,6 statt 14, Seelenflut bei Leben × 2,38 also 68,81 statt 69. Die Tests späterer Etappen rechnen mit den genauen Werten.
- **Boss-Regeln-Knopf** (Abschnitt 6, letzter Punkt) ist nicht Teil dieser Etappe; er wird mit dem Regeln-Fenster in Etappe 7 verallgemeinert (Entscheidung mit Daniel).

## Dritter Boss „Der Seelenhirte“, Etappe 2: Boss-Gerüst und Phase 1 ohne Seele

- **Phasen ohne Seelenernte:** Bis Etappe 4 wechselt der Boss bei 70 % und 40 % direkt in Phase 2 und 3 (Takt von Speer und Grabfeld je Phase). Er nutzt dafür `BossPhase` (ONE/TWO/THREE); das eigene Enum mit den Ernte-Phasen (PRD 7) kommt mit der Seelenernte.
- **Knochenspeer:** drei `ArcaneOrbAbility`, je Phase eine (`min_phase` = `max_phase`). Die Kugeln aller fliegen weiter, werfen darf nur die der aktuellen Phase; beim Phasenwechsel beginnt der Speer der neuen Phase mit voller Abklingzeit. Abschuss an der Mündung (+30, +8 mal Skalierung 5, gespiegelt), beim Freisetzungsbild 6 des Wurfs (357 ms). Der Boss bleibt vor dem Wurf nicht stehen (anders als der Warlock vor der Kugel; das PRD sieht nur das Stehenbleiben bei lebender Opferseele vor).
- **Neue Optik-Werte der Arkankugel:** `body_stretch` (Splitter statt Kreis) und `glow_tint` (Glühen in eigener Farbe); Standard 1 × 1 und Weiß, der Warlock bleibt unverändert. Knochenspeer: Durchmesser 28 × (1,21; 0,36) = 34 × 10.
- **Grabfeld:** Treffer, wenn sich Zone und Figur berühren (Radius 110 + 18). Kein Boss-Clip beim Grabfeld (Entscheidung mit Daniel: `cast` dauert 1,25 s, länger als die Warnung). `cooldown_s_in_harvest` und `pauses_while_player_caged` (PRD 11) kommen mit Ernte und Käfig.
- **Seelenbrand** startet bei jedem Treffer einer Mechanik (Speer, Grabfeld), nicht bei Kontaktschaden, und auch dann, wenn das Funkenschild den Treffer schluckt (der Boss erfährt davon nichts; Entscheidung mit Daniel).
- **Werte, die das PRD nicht nennt** (von mir festgelegt, Daniel: „wir passen das bei Bedarf an“): Reichweite, Rand, Optik von Glühen, Schweif und Einschlag des Speers und alles an der Bewegung außer dem Tempo wie beim Warlock; Speer-Farben Kern `ece6d2`, Mitte `8f8a78`, Rand und Glühen `3fe0c5`. Grabfeld-Optik (`GraveFieldLook`): Ringbreite 3, Deckkraft der Warnung 0,35, Puls 4 Hz, aktive Deckkraft 0,55 (Mitte × 0,5), Randring `d6fff5` Breite 2, Wirbel 0,15 U/s, Rauschen 6 / Stärke 0,4, 14 Funken (1,2 s, 40 Einheiten/s, Größe 4), Kreis aus 48 Punkten. Lebensleiste wie beim Warlock.
- **Anker (50, 45)** nach Daniels Messung (docs/sprites.md) statt (48, 45) aus dem PRD. Die Hitbox (55) steht in der `SoulShepherdGameplayConfig`, nicht als Pixelwert der Optik.
- **Beute:** keine Beutetabelle (wie beim Deathknight); der vorhandene Weg „Boss ohne Beute“ zeigt nach dem Sieg kein Beute-Fenster.
- **Feature-Schalter:** `BossEntry.enabled` im Roster; ein abgeschalteter Boss erscheint nicht in der Auswahl.
- **Tests mit drei Bossen:** Die Erwartungen „zwei Bosse“ in `test_boss_encounters.gd` und `test_boss_select_panel.gd` sind auf drei angehoben.
- **Regeln-Fenster** (Regel 12) bekommt der Seelenhirte in Etappe 7, mit dem verallgemeinerten Knopf.

## Dritter Boss „Der Seelenhirte“, Etappe 3: Opferseele und Seelenhunger

- **Entscheidungen mit Daniel (12.11.2026):** Seelenhunger verkürzt die Abklingzeiten aller Angriffe des Bosses (Speer, Grabfeld, später Käfig, Flut, Schildträger), **nicht** den Takt der Opferseele (sonst bringt jede Seele die nächste schneller). Speertempo **additiv** + 8 % je Stapel (5 Stapel = + 40 %), Abklingzeit multiplikativ × 0,92 je Stapel. Der Boss bleibt **schon ab dem Portal** stehen (PRD: „solange eine Seele lebt“), sonst liefe er der Seele entgegen und die garantierte Flugzeit von 9,25 s wäre weg. `shake_requested` steht jetzt in `BossCharacter`, die Arena verbindet es für jeden Boss (Warlock unverändert, `enraged` bleibt Warlock-eigen).
- **Abklingzeit beim Neuansetzen:** Der Faktor des Hungers gilt, wenn eine Abklingzeit neu beginnt (wie die Wut des Warlock), nicht rückwirkend. Der Speer bekommt ihn über `cooldown_multiplier` der `ArcaneOrbAbility`, das Grabfeld über einen neuen Parameter von `GraveFieldAbility.advance` (Standard 1). Das Tempo ändert die eigene, skalierte Speer-Config des Zustands; fliegende Speere behalten ihr Tempo.
- **Spawn-Punkt:** zufällig auf dem Rand des um den Hitbox-Radius (26) nach innen versetzten Rechtecks, höchstens `spawn_attempts` (16, von mir gewählt) Würfe; passt keiner, die vom Boss entfernteste Ecke. Ein Wurf je Versuch über den `rng` des Bosses.
- **Ziel-Nummern:** Boss 0, Seelen ab 1 (Zähler der `SacrificeSoulAbility`). Spätere Ziele (Anker, Käfig, Schildträger) brauchen einen gemeinsamen Zähler; das kommt mit ihnen. `SoulShepherdState.get_targets`/`take_damage_on` bekommen die Nummer des Bosses als Parameter, weil die Domain `BossCharacter` (features) nicht kennt.
- **Seelen-Paar** in Phase 3 kommt laut PRD in Etappe 6; bis dahin auch in Phase 3 eine einzelne Seele alle 24 s. „Auflösen bei Beginn der Ernte“ kommt mit Etappe 4.
- **Seelenbrand an der Figur:** Der Boss zeichnet Schimmer, Funken und Symbol selbst an der Position der Figur (`SoulburnBadge`); den Körper der Figur färbt er nicht ein (PRD: `modulate`-Puls), weil die Arena keinen Boss beim Namen kennen soll. Der Schimmer liegt als pulsierender Kreis darüber.
- **Kreisende Funken des Hungers** werden gezeichnet (`_draw`, einer je Stapel), nicht als `GPUParticles2D` mit Menge = Stapel: Eine geänderte Menge startet die Partikel neu.
- **Ruf-Linie:** gestrichelt über eine erzeugte Textur (Strich 12, Lücke 8) und einen kleinen Shader, der sie zum Boss wandern lässt (`call_line.gdshader`).
- **Werte, die das PRD nicht nennt** (von mir festgelegt): Seele Anker (52, 45) aus docs/sprites.md, Skalierung 3, Glühen Radius 40 / Deckkraft 0,45, Schweif 12 Partikel 0,5 s Größe 6, Leiste mit Abstand 40, Linie Breite 3, Wandern 40 Einheiten/s, Todesfunken 16 / 0,4 s / 120, Ankunftsring Start 160 Breite 4; Portal Ringbreite 3, 0,5 U/s, Bogen 75 %, Scheibe `061317`, Sog 16 Funken 0,6 s, Auftauchen 12 Funken mit 100; Hunger-Tönung 8 % je Stapel zu `3fe0c5`, Funken Abstand 70 / Größe 4 / 0,4 U/s, Zähler bei (80, −100) Radius 12, Aufblitzen × 1,5 in 200 ms; Seelenbrand Schimmer Radius 30 / Deckkraft 0,35 / 2 Hz, 8 Funken 0,8 s Größe 4 mit 30, Symbol bei (60, −60) Radius 10.
- **Symbole mit Zahl (Nachbesserung nach Daniels Spieltest, vor Etappe 4):** Hunger-Zähler und Seelenbrand zeichnen Kreis, äußeren Ring (Breite 2, Hunger `d6fff5`, Seelenbrand `e3d6ff`) und Zahl selbst (`StatusBadge`), statt ein `Label` zu nutzen: Der Kasten der Zahl (gemessene Breite, Ober- bis Unterlänge der Schrift Inter) liegt genau auf der Kreismitte; im Bild nachgemessen weniger als 1 px Abweichung. Seelenbrand zeigt nur noch die Zahl der Sekunden, die herunterzählt (`%d`, aufgerundet), ohne „s“.

## Dritter Boss „Der Seelenhirte“, Etappe 4: Seelenernte

- **Entscheidungen mit Daniel (12.11.2026):** (1) Abgewehrte Treffer: `BossCharacter.deflect_hit(target_id, hit_position)` (Standard „“) statt des besprochenen `get_immune_text`: Es liefert denselben Text, sagt dem Boss aber zugleich, dass ein Treffer abprallt (Funken am Schutzring). Die Arena zeigt den Text statt einer Zahl und zählt weder Schaden noch Lebensraub noch Schmelzpunkt. (2) Teleport mit den Zeiten des Strahlenkreuzes: 0,4 s verschwinden, 0,6 s Bodenkreis (in beiden kein Ziel, kein Kontakt, Körper beim Bodenkreis unsichtbar), 0,3 s auftauchen (ab hier immun). (3) Eine volle Zauberleiste trifft tödlich; überlebt die Figur (Funkenschild, Phönixfeder), beginnt der Zauber mit den verbliebenen Ankern von vorn.
- **Phasen:** Das PRD-Enum mit fünf Phasen ist als Kampfphase 1 bis 3 (`BossPhase`, an ihr hängen die Takte) plus `SoulShepherdState.Stance` (`FIGHTING`, `HARVESTING`, `EXHAUSTED`) gebaut. Die Kampfphase springt erst nach dem Erschöpft-Zustand weiter. Bis die Ernte beginnt, sinkt das Leben nicht unter ihre Schwelle (210 bzw. 120), der Rest verfällt. Ist die Ernte abgeschaltet (`soul_harvest.enabled`), wechseln die Phasen direkt wie in Etappe 2; die Test-Fixtures „still“, „quiet“ und „fast soul“ schalten sie deshalb ab, damit die Tests der Etappen 2 und 3 unverändert gelten.
- **Während der Ernte:** Speere werfen weiter im Takt der Phase und pausieren nur beim Teleport und erschöpft (PRD 3.1); das Grabfeld kommt alle 4 s (`cooldown_s_in_harvest`), pausiert erschöpft. Beginnt die Ernte, verkürzt sie die Wartezeit des Grabfelds auf 4 s (`shorten_wait_to`), sonst überdeckte ein langer Takt der Phase den der Ernte. Opferseelen lösen sich auf (ihr Verschwinden zeigt der Todeseffekt) und kommen erst nach der Ernte wieder; ihr Takt steht so lange.
- **Anker:** Fokus-Heilung, sobald 3 s (genau) ohne Treffer vergangen sind; ein Treffer setzt die Zeit zurück. Ein zerstörter Anker schießt nicht mehr, seine Blitze fliegen aus. Seelenhunger wirkt nicht auf die Seelenblitze (kein Angriff des Bosses). Ziel-Nummern aller Seelen und Anker kommen aus einem Zähler (`TargetIds`).
- **Seelenblitz:** die Kugel des Knochenspeers ohne Streckung, Skalierung 1,4, Kern `d6fff5`, Mitte `3fe0c5`, Rand `0f6e7a`, Glühen `3fe0c5` (PRD 9.1); Abschuss ohne Zauberverzögerung.
- **gdlint:** `SoulShepherdState` hat als Koordinator mehr als 20 öffentliche Abfragen; `max-public-methods` ist dort abgeschaltet (wie in `game_state.gd`, `ability_effect_tally.gd`, `upgrade_strength_texts.gd`).
- **Shader:** `COLOR` enthält im `fragment()` eines `canvas_item`-Shaders die Texturfarbe schon; ein zweites `texture(TEXTURE, UV)` hat den Körper beim ersten Bild fast schwarz gemacht.
- **Werte, die das PRD nicht nennt** (von mir festgelegt): Bodenkreis Radius 90 / Deckkraft 0,5; Schutzring Breite 3, 0,25 U/s, Bogen 80 %; Schimmer 1,5 Durchläufe/s, Band 20 % der Höhe; Abprall 8 Funken 0,25 s mit 120; Zauberleiste 140 × 10 über dem Boss (Abstand 125), rot `ff3b6b`, Puls 4 Hz bis Deckkraft 0,5; letzte Sekunden Blinken 6 Hz, Wackeln je 100 ms; Zerspringen der Leiste 20 Splitter 0,4 s mit 160; Erschöpft-Text 16 px `cfe8ff` 130 über dem Boss, 10 fallende Funken 1 s mit 30. Anker: Umriss 2, Puls 1,5 Hz (Warnung 6 Hz) bis Deckkraft 0,2, Sockel Deckkraft 0,35, Leiste 50 × 6 Abstand 60, Aufblitzen Helligkeit 3, Warnblinken 6 Hz, Heilring `6dff8a` 300 ms Breite 3 flach 0,33, Splitter 16 / 0,5 s / 160 / Größe 5, Wackeln 150 ms; Band Kern `d6fff5` 3, Glühen `3fe0c5` 12 mit 0,35, Abschnitte 16 / 16, Fluss 80 Einheiten/s.

## Dritter Boss „Der Seelenhirte“, Etappe 5: Knochengefängnis und Schildträger

- **Entscheidungen mit Daniel (13.11.2026):** (1) Kein `blink_escapes`: Blink ist nie eingeschränkt, ein Schalter „aus“ verlangte ein Verhalten, das das PRD nicht beschreibt. (2) Kein `contact_damage` im `ShieldBearerConfig`: Der Schildträger nutzt die gemeinsame Kontaktregel der Arena (10 Schaden, 1 s Schutz), wie der Boss.
- **Käfigwand:** Ein Ziel der Art `CAGE` ist in `FireballFlight.find_first_target` eine Wand: berührt, wenn der Feuerball die Kreislinie berührt (Abstand zur Mitte zwischen Radius − Trefferradius und Radius + Trefferradius), innen fern der Wand fliegt er frei. Die Stabspitze der Figur liegt 72 Einheiten vor ihr und ragt am Käfigrand hinaus; deshalb startet der Feuerball einer gefangenen Figur höchstens auf dem Rand (`PlayerConstraint.clamp_point`, in der Arena). Getroffen wird damit immer die Wand, und der Einschlag sitzt an ihr. Die getroffene Seite erfährt die Szene über `deflect_hit` (Rückgabe „“).
- **Ablauf Käfig:** Die Ansage folgt der Figur und schließt sich nach 1,0 s dort, wo sie steht. Der Zünder zählt ab dem Schließen (4,5 s) und schlägt auch nach Zerstören oder Verlassen ein; Treffer, wenn der Sprengkreis die Hitbox der Figur berührt (90 + 18). Verlassen heißt: Die Mitte der Figur liegt außerhalb des Käfigs (nur per Blink möglich). Beginnt eine Ernte, endet das Gefängnis samt Zünder ohne Einschlag. Seelenhunger verkürzt den Abstand der Gefängnisse (es ist ein Angriff), nicht den der Schildträger (Ruf wie die Opferseele).
- **Grabfeld:** `pauses_while_player_caged` (PRD 11): Solange die Figur gefangen ist, steht die Uhr des Grabfelds. Warnungen, die beim Schließen den Käfig berühren, verschwinden (sonst wäre ihr Treffer unvermeidbar); aktive Zonen bleiben.
- **Schildträger:** Läuft geradewegs zum Wachpunkt (kein Ausweichen). Mehrere stehen quer zur Linie nebeneinander; der Wachpunkt bleibt so weit vom Rand, dass der Ritter ganz in der Arena steht. Jeder abgefangene Feuerball ist ein Block (Clip `block`, weißer Bogen zur Figur hin). Er bleibt während Ernte und Erschöpfung und bewacht den Boss in der Mitte; gerufen wird dann keiner (die Uhr steht). Ist die Höchstzahl erreicht, fällt ein Ruf aus und der Takt beginnt neu.
- **Animation:** Neuer Zustand `CAST` (Clip `cast`, 1,25 s): beim Zauber des Gefängnisses und beim Ruf des Schildträgers, gleichrangig mit dem Wurf (der jüngere gilt), Blick zur Figur.
- **Optik:** Die Optik des Schildträgers mit seinen Clips liegt in `shield_bearer_look.tres` (PRD 11 nennt `shield_bearer_sprite.tres`; die Datei hält mehr als die Clips). Zacken stehen aufrecht im Kreis (Seitenansicht wie die Figuren). Das ganze Gefängnis liegt wie alle Effekte des Bosses unter der Figur.
- **Test-Fixtures:** „still“ schaltet Gefängnis und Schildträger ab, damit die Tests der Etappen 2 bis 4 unverändert gelten; neu sind „cage“ und „bearer“.
- **Vorab-Commits:** `ArenaEdge` (Randpunkt der Opferseele, jetzt geteilt mit dem Schildträger) und die Käfigwand in der Arena.
- **Werte, die das PRD nicht nennt** (von mir festgelegt): erstes Gefängnis 8 s und erster Schildträger 5 s nach Beginn der ersten Phase, in der sie verfügbar sind; Abstand nebeneinander 64; Bodenkreis mindestens 300 von der Figur, 16 Versuche. Käfig: Zacken 16 × 34, Umriss `8f8a78` 2, Ring Deckkraft 0,6 Breite 2, Leiste 70 breit Abstand 98; Ansage-Zacken 10 × 18; Treffer: Aufblitzen 80 ms Helligkeit 3 in 70°, 8 Splitter 0,35 s mit 140; Zünder Ring Breite 3, Füllung bis Deckkraft 0,55, Blinken 8 Hz; Einschlag: Säule `ffb3c8` 70 × 520, Ring Breite 5 in 260 ms, 24 Funken 0,5 s mit 260, Wackeln 220 ms; Zerspringen 24 Splitter 0,5 s mit 220. Schildträger: Leiste 56 breit Abstand 62, Bodenkreis Radius 44 Ring 3 Füllung 0,25, Einblenden 250 ms, Bogen Radius 40 über 100° Breite 4, 8 Funken 0,25 s mit 160, Wachlinie aus (Deckkraft 0,25, Breite 1,5), Ausblenden nach dem Tod 400 ms.

## Dritter Boss „Der Seelenhirte“, Etappe 6: Seelenflut, Seelen-Paar, Berserker, Abstandsregel

- **Entscheidungen mit Daniel (13.11.2026):** (1) Die erste Flut kommt eine volle Abklingzeit (18 s) nach Beginn von Phase 3, nicht sofort (`starts_ready` aus). (2) „Gegenüber“ beim Seelen-Paar heißt: das erste Portal an der Arenamitte gespiegelt; liegt dieser Punkt näher als `min_spawn_distance` am Boss, nimmt die zweite Seele einen zufälligen Randpunkt wie sonst (die Flugzeit, mit der die Schaffbarkeit rechnet, bleibt garantiert). (3) Die Abstandsregel zählt ab dem Beginn der Ansage (Käfig-Zauber bzw. Warnstreifen); die wartende Mechanik startet, sobald die 3 s um sind (ihre Uhr läuft weiter). (4) Im Berserker steht der Boss (Pose `channel`), wirft weiter Speere und Grabfelder, ruft aber keine Seelen, Käfige, Schildträger oder Fluten; laufende gehen weiter. Er ist nicht immun. (5) Läuft beim Ablauf der 480 s eine Ernte oder Erschöpfung, wartet der Berserker, bis der Boss wieder kämpft. (6) Während des Berserkers beginnt keine Ernte mehr; das Leben bleibt auf ihrer Schwelle stehen.
- **Seelenflut:** Baustein `SweepWallAbility` mit einer eigenen `WarlockSweepWallConfig` in `soul_shepherd_gameplay_config.tres` (nicht umbenannt, PRD 7: „kein Muss“). Neu im Baustein: `cancel()`, damit eine laufende Flut beim Beginn einer Ernte ohne Schaden endet (der Warlock ruft es nie). Seelenhunger verkürzt die Abklingzeit der Flut wie die der anderen Angriffe. In Ernte II wird die Flut einmal per `request_cast` ausgelöst, sobald der Zauber `flood_at_cast_fraction` erreicht (beginnt der Zauber nach einem überlebten Ende neu, kommt keine zweite). Die Ansicht ist die der Feuerwand (`sweep_wall_view.tscn`) mit den Farben der Flut.
- **Berserker:** `Berserk` mit eigenem `AreaCast`; der Zauber läuft ab dem Schritt nach seinem Beginn. Überlebt die Figur (Funkenschild, Phönixfeder), beginnt er von vorn, wie die Ernte. Neben `berserk_after_s = 0` schaltet `enabled` ihn ab (PRD 11: jede Mechanik hat `enabled`). Die Kampfzeit zählt ab dem ersten Schritt, auch während Ernte und Erschöpfung.
- **Optik Berserker:** „Arena-Färbung wie bei der Seelenernte, aber schneller“ ist umgesetzt als eigene Färbung, die mit dem Zauber wächst (8 s statt 24/30 s, also schneller). Die rote Leiste ist eine eigene `HealthBarConfig` in der `StatusLook`.
- **Debug-Overlay:** zeigt zusätzlich die fahrende Flut und ihren überstrichenen Bereich (in der Farbe der Grabfelder, keine neue Farbe).
- **Test-Fixtures:** „still“ schaltet Seelenflut und Berserker ab; neu sind „flood“ und „berserk“.
- **Werte, die das PRD nicht nennt** (von mir festgelegt): erste Flut nach 18 s in Phase 3; Warnstreifen `ff3b6b` mit Deckkraft 0,55, sonst die Werte der Feuerwand (Kamerawackeln 3 px, 200 ms). Berserker: Körper `modulate` (1; 0,45; 0,45), Leiste `ff1e3c` 140 × 10, Färbung `7a0f1e` bis Deckkraft 0,45, Kamerawackeln 6 px, 400 ms, Blitz weiß 150 ms.

## Dritter Boss „Der Seelenhirte“, Etappe 7: Abschluss

- **Entscheidungen mit Daniel (13.11.2026):** `01_STAND_IMPLEMENTIERT.md` gibt es weder hier noch in TheIdle; sie wird nicht angelegt (PLAN und NOTES decken das ab). Eine verletzte Schaffbarkeit lässt den Test der echten Configs fehlschlagen und meldet beim Kampfstart einen Fehler (`BOSS_NOT_FEASIBLE`), der Kampf läuft weiter. Der Berserker bekommt die Ansage „Berserker!“ als fünfte. Die neuen Sound-Ereignisse bekommen vorerst Dateien aus Daniels Auswahl, nach Dateinamen zugeordnet (Daniel hört sie sich an).
- **Schaffbarkeit (PRD 12):** `SoulShepherdFeasibility.find_problems(gameplay, baseline)` statt einer Erweiterung von `validate()`: `validate()` bleibt ohne Parameter (Regel 8, alle `.tres` werden geprüft), die Grundwerte der Figur kommen als `PlayerBaseline` (aus `CharacterConfig`, Feuerball, Blink, Radius der Figur, Arena). Die Arena ruft die Prüfung über `BossCharacter.find_feasibility_problems` (Standard: keine). Die Regeln zu Skalierungs- und Heilfaktoren (0 bis 1) prüft schon `SoulShepherdScalingConfig.validate()`; ausgeschaltete Mechaniken werden nicht geprüft. Grenzfälle: „größer“ und „kleiner“ des PRD sind streng (gleich ist ein Fehler). Am knappsten ist der Käfig (4,5 s gegen 4,29 s).
- **Regeln-Fenster:** Der Knopf im Pausenmenü kommt für jeden Boss, der `build_rules_info()` liefert (Warlock, Seelenhirte; Deathknight nicht). Die Texte des Warlock hängen dafür an seiner Szene (`WarlockBoss.info_ui`) statt an der Arena; der Knopftext steht in `BossEncounterUiConfig.rules_button_text` (aus `WarlockInfoUiConfig` entfernt). Neue Seiten `BOSS_ADDS` („Adds und Ziele“), `BOSS_STAGES` („Phasen“), `BOSS_EQUIPMENT` („Ausrüstung“); `BOSS_PHASES` heißt weiter „Phasen und Wut“ (Warlock unverändert). Die Faktoren auf der Seite „Ausrüstung“ kommen aus dem Profil beim Kampfstart. Die Seite „Phasen“ beschreibt die Phasen mit festen Sätzen (welche Mechanik neu dazukommt), nur die Schwellen sind Zahlen.
- **Ansagen:** `BossCharacter.announced(text)`; die Arena zeigt sie oben in der Mitte (Theme-Variante `BannerLabel` wie der Hinweis im Dungeon) für `announcement_duration_ms` (1,8 s, von mir gewählt). Schalter und Texte in `SoulShepherdUiConfig`. Die Seelen-Ansage kommt bei jedem Portal (beim Paar zweimal).
- **Sounds:** sechs neue `SoundEvent.Id` am Ende (`SOUL_PORTAL`, `SOUL_ARRIVED`, `ANCHOR_DESTROYED`, `CAGE_CLOSED`, `CAGE_BLAST`, `CAST_ALMOST_FULL`). Zugeordnet: `blitz_arc`, `heilung_buff`, `eis_treffer_crack`, `eis_treffer_crush`, `gegner_tod_explosion`, `strahl_aufladen`; die drei langen Dateien (Ankunft, Anker, fast voll) werden nach 2,5 s ausgeblendet, alle mit höchstens 2 Stimmen. Vorhandene Ereignisse: `BOSS_CAST` bei Ernte und Käfig-Zauber, `BOSS_WALL_WARNING` bei der Flut, `BOSS_ENRAGE` beim Berserker. „Zauber fast voll“ ab 80 % (`cast_almost_full_fraction`, von mir gewählt), bei Ernte und Berserker. `SoulShepherdCues` liest Käfig und Flut über ihren Zustand, weil der Zustand die `consume_*`-Ereignisse des Käfigs schon selbst abholt.
- **Debug-Tasten:** U Opferseele, I Knochengefängnis, O Schildträger, P Seelenflut, J nächste Seelenernte, K Phase 3, L Berserker, G Spieler unverwundbar, statt der geplanten F1 bis F8: F5 bis F8 steuern im Godot-Editor das laufende Spiel (deshalb hat auch der Warlock 7 bis 0). Die acht Knöpfe stehen untereinander am rechten Rand (in einer Reihe verdeckten sie die Fähigkeitenleiste). Die Anfragen übergehen Abklingzeit und Phase, nicht die Sperren (lebende Seele, Ernte, Abstandsregel; der Wunsch wartet) und nicht `enabled`. Ein Schildträger kommt auch in Phase 1 (höchstens einer). „Nächste Ernte“ setzt das Leben auf ihre Schwelle (ohne Ernte: die der nächsten Phase), „Phase 3“ beendet eine laufende Ernte und überspringt die übrigen. „Unverwundbar“ ist ein Schalter der Arena (`player_debug_invulnerable`), nur gegen den Seelenhirten installiert.
- **Debug-Zeile:** ein `Label` im Debug-Overlay (erscheint mit H): Phase, Zustand, Hunger, aufgerundete Sekunden bis Seele, Käfig, Schildträger, Flut und Berserker („–“, wenn sie nicht kommen), Faktoren und die Heilung in diesem Augenblick. Die Wörter stehen im Code (`SoulShepherdDebugLine`), wie die Beschriftung der Debug-Knöpfe.
- **gdlint:** `SoulShepherdBoss` hat mit der ganzen `BossCharacter`-Schnittstelle mehr als 20 öffentliche Funktionen; `max-public-methods` ist dort abgeschaltet (wie in `SoulShepherdState`).

## Feuerball-Talentbaum, Etappen 1–7 (Kern, PRD_Feuerball_Talentbaum)

- **Entscheidungen mit Daniel (13.11.2026, oben im PRD):** Im Boss-Kampf zählen die Kills, die Talente wirken dort nicht (der Boss-Feuerball hat keine Level-up-Upgrades). Rang 2 bietet Versengen, Weitschuss und Rückstoß statt „Aufprall“ und „Durchschlag“ (beide gibt es schon als Level-up-Karte). Eigener Navigationseintrag „Talente“. Erst der Kern, dann Spieltest; Rang 2–5 folgen.
- **Namen der PRD → Projekt:** `UpgradeEffect`/`StatEffect` → `AbilityUpgradeEffect` mit einer Klasse je Art (Glutkraft = `DamageBonusEffect`, Windfeuer = neu `ProjectileSpeedBonusEffect`); `AbilityStatCalc.compute` → `AbilityStats.compute` mit neuem Parameter `mastery_effects` (vor den Lauf-Upgrades); `UpgradeDef` → `AbilityUpgradeOption` (für Rang 5). Pfade `src/config/mastery/` und `src/features/talents/` statt `res://data/talents` und `res://features/talents`.
- **Kill-Zuordnung:** keine eigene Klasse `KillEvent` und kein `AbilityMasteryTracker`. `AbilityHit.source_ability_id` (Feuerball: `SOURCE_FIREBALL`, gesetzt in `DungeonFireball.advance`), der Gegner merkt sich die Quelle des Treffers, der ihn sterben lässt (`DungeonEnemy.killed_by_ability_id`), `EnemyDeath.source_ability_id`, `DungeonRun.record_deaths` zählt je Fähigkeit, `CombatRunTotals.kills_by_ability` bringt es zum `GameState`. Nur Feuerball-Treffer tragen bisher eine Quelle; Funkenseelen, Feuerwelle usw. zählen für keinen Baum (wie in PRD 11). Glutkraft verstärkt auch die Funken, weil deren Schaden ein Anteil des Feuerball-Schadens ist.
- **Boss-Kampf:** Jedes besiegte Ziel zählt als Feuerball-Kill (`BossCharacter.get_kill_count`: der Boss nach dem Sieg, beim Seelenhirten dazu jede getötete Opferseele und jeder Schildträger; Anker und Käfig sind keine Kreaturen). Im Boss-Kampf richtet nur der Feuerball (samt Kunstwerk-Effekten) Schaden an.
- **Spielstand:** eigener Block `ability_mastery` auf oberster Ebene (nicht in `AccountStats`), Schema 11, je Fähigkeit `total_kills` und `chosen_option_index` (-1 = nicht gewählt). Eine Wahl, die nicht mehr zum Baum passt, wirkt nicht und wird nicht abgelehnt. Beide Reset-Arten behalten den Fortschritt (PRD 14).
- **Talentbaum-Optik (24.11.2026):** Knoten zeigen `icon_texture` (eigene SVGs in `assets/icons/talents/`), das Emoji `icon` bleibt als Ersatz und für andere Stellen. Ein Talent braucht einen gewählten Knoten aus dem Rang davor (`MasteryNodeDef.required_node_ids`, zugleich die Pfeile). Eine abgeschnittene Wahl bleibt im Spielstand, wirkt aber nicht (keine Migration nötig).
- **Configs:** Symbole der Knoten als Emoji-Text wie bei Fähigkeiten und Karten statt `Texture2D` (der UI-Skill rät von Emoji ab; Projektkonvention geht vor). `MasteryPoolConfig.respec_gold_cost` (seit 24.11.2026, vorläufig 1 Gold) gilt je umgeskilltem Rang. `MasteryGlyphLayout.positions` ist `Array[PackedVector2Array]` mit Anteilen 0 bis 1 statt Pixeln, damit die Glyphe mitwächst. Ein Rang mit genau einer Option gilt mit der Freischaltung als gewählt.
- **Sperre während Lauf/Kampf:** ohne eigenen Schalter: Dungeon und Boss-Kampf sind Vollbild, der Talente-Screen ist dann nicht erreichbar.
- **Navigation:** `FeatureFlags.Feature.TALENTS` und `InfoSection.Category.TALENTS` stehen am Ende ihrer Aufzählung (gespeicherte Nummern der Registry bleiben), „Talente“ steht deshalb hinter „Profil“. „Zu den Talenten“ meldet `FullscreenFeature.feature_requested`, die Hauptszene schließt die Vollbild-Szene und wählt das Feature.
- **gdlint:** `DungeonWorld` lag kurz über 1000 Zeilen. Vor Rang 2 ausgelagert: Trefferanwendung (`DungeonHitApplier`) und Schadenszahlen (`DungeonDamageNumbers`); die Welt hat wieder unter 1000 Zeilen, `max-file-lines` gilt dort wieder. `DungeonRun` und `BossCharacter` haben `max-public-methods` abgeschaltet (je ein Getter je Zahl, Schnittstelle aller Bosse).

## Feuerball-Talentbaum, Etappen 8–11 (Rang 2–5)

- **Rang 2 (Etappe 8):** Die Verhalten der Talente sammeln sich in `FireballTalents` (in der Summe `AbilityEffectTally.fireball_talents`, an `EffectiveAbilityStats.talents`), statt je Talent ein Feld in Summe, Werten und Flug. Jeder Feuerball nimmt sie beim Abschuss mit (`FireballFlight.talents`, `origin` für die Flugstrecke), jeder Treffer trägt sie (`AbilityHit.talents`, `push`). Die Zahlen stehen direkt in den Effekten (`ScorchEffect`, `LongShotEffect`, `KnockbackEffect` unter `src/config/mastery/effects/`) wie bei `ExplosionOnImpactEffect`, nicht in eigenen Params-Resources (PRD 5): Es sind je zwei, drei Werte.
- **Versengen:** gilt für jeden Treffer eines Feuerballs, auch die Explosion; der versengende Treffer selbst zählt noch ohne Zuschlag. Ein neuer Treffer frischt die Zeit auf, der Zuschlag stapelt nicht (es gilt der höhere). Optik: Farbton des Gegners (`self_modulate`, Farbe im Effekt).
- **Weitschuss:** in vollen Stufen („je 150 px“), nicht stufenlos; Strecke von der Stabspitze bis zum Treffer. Gilt für Treffer und Explosion, nicht für Funkenseelen.
- **Rückstoß:** nur der direkte Treffer, in Flugrichtung; der Gegner bleibt in der Welt (`contain`). Wer fest steht (`is_fixed`, der Kultist im Strahl), bleibt stehen. Ein Gegner, den der Treffer tötet, wird weder versengt noch gestoßen.
- **Weitschuss misst seit Rang 3 die Flugstrecke** (`FireballFlight.traveled_px`, Summe der Schritte) statt des Abstands zum Start; auf dem geraden Hinweg ist das dasselbe, auf dem Rückweg des Bumerangs wächst die Strecke weiter.
- **Brand (Rang 3):** Schaden in Takten (`tick_ms`, Start 500 ms) statt je Frame, damit nicht jedes Bild eine Zahl zeigt; je Takt der Anteil `damage_per_s_percent` × Takt. Grundlage ist der angerichtete Schaden des entzündenden Treffers (nach Versengen und Mantel). Ein neuer Treffer frischt die Zeit auf, es gilt der stärkere Brand. Die Takte sind Treffer der Fähigkeit, die entzündet hat (Kill zählt für den Feuerball), mit Lebensraub-Koeffizient 0,1 (PRD 5), eigener Schadenszahl (`DamageNumberKind.DUNGEON_BURN`, kleiner, orange) und ohne Trefferton. Sie werden auch während des Todes der Figur angewendet, wie fliegende Feuerbälle.
- **Bumerang (Rang 3):** Die PRD sagt „nach max. Reichweite zurück“. Umgesetzt: Am Ende seiner Bahn (letzter Treffer, Reichweite `range_px` der Fähigkeit als Flugstrecke, Rand der Welt) erlischt der Feuerball nicht, sondern zeigt den Einschlag (nicht an der Reichweite) und fliegt der Figur nach (lenkt jedes Bild auf sie). Auf dem Rückweg trifft er mit 60 % Schaden, jeden Gegner höchstens einmal je Flug, und endet am ersten Treffer (ohne Durchschlag) oder bei der Figur (`catch_radius_px`). Der Rückweg durchschlägt nicht alle Gegner, damit Bumerang neben Brand nicht übermächtig wird.
- **Sonnenfeuer (Rang 4):** Tempo und Abklingzeit als Faktoren in `AbilityEffectTally` (`add_projectile_speed_factor`, `add_cooldown_factor`, multiplikativ wie ein Abklingzeit-Stapel), Größe und Durchdringen in `FireballTalents`. Die Größe gilt für Trefferkreis und Bild (`hit_radius_scale`, `visual_scale`); der Glutkern multipliziert seine Größe seitdem auf die vorhandene, statt sie zu setzen (ohne Talent dasselbe).
- **Splitterglut (Rang 4):** Die Splitter fliegen gleichmäßig im Kreis, der erste in Flugrichtung (kein Zufall, PRD 11: gleiche Lage, gleiche Splitter). Sie sind eigene Feuerbälle (`shard_generation` 1) mit 35 % des Treffers, Tempo 600, Reichweite 220 (beides neu, die PRD nennt keine Zahlen), erlöschen an der Reichweite ohne Einschlag und treffen den Gegner nicht, an dem ihr Feuerball zerfallen ist. Sie tragen die übrigen Talente (Versengen, Brand, Rückstoß), kehren aber nie um. Der Feuerball zerfällt an seinem ersten Treffer und endet dort, auch mit Durchschlag oder Bumerang.
- **Glutsamen (Rang 4):** Pfütze an jedem direkten Treffer des Feuerballs (nicht an Splittern, nicht an der Explosion), höchstens `max_puddles` (40) zugleich. Die Takte sind Treffer des Feuerballs mit der Schadenszahl des Brandes, Lebensraub-Koeffizient 0,1. Die Pfützen zeichnet `EmberPuddlesView` (im Code angelegtes Kind von `DungeonFireball`, `z_index` aus dem Effekt unter den Gegnern), keine neue Szene.
- **Lebensraub der Feuerball-Treffer:** Die Welt hat den Koeffizienten aller Feuerball-Treffer mit dem der Fähigkeit überschrieben (`tag_all`), dadurch galten eigene Koeffizienten (Zwillingsfeuer 0,3, Splitter, Pfützen) nicht. Jetzt wird multipliziert (`AbilityHit.scale_lifesteal_all`); bei Koeffizient 1 des Feuerballs bleibt jeder eigene Wert. Das behebt nebenbei den Zwillings-Wert im Dungeon.
- **Rang 5 (Etappe 11):** Statt `unlocks_card` am Knoten und einem einzelnen `required_mastery_node` an der Karte (PRD 4.2/4.4) trägt die Karte `required_mastery_nodes: Array[StringName]`, die alle gewählt sein müssen: Korona braucht `fireball_sonnenfeuer` und `fireball_meisterkarte`. So erscheint die Karte erst mit Rang 5 und wechselt mit der Wahl auf Rang 4, ohne dass der Baum die Karten kennen muss. Rang 5 hat einen einzigen Knoten „Meisterkarte“ ohne Effekt (wird mit der Freischaltung gewählt); ein Knoten darf deshalb keinen Effekt haben (`MasteryNodeDef.validate` verlangt keinen mehr). Ein Test prüft, dass jede verlangte ID im Baum existiert. Der Filter läuft vor der Ziehung (`LevelUpChoices.filter_by_mastery`), keine zweite Ziehlogik. Das Dev-Panel (F7) kann jede Karte geben, also auch alle drei Meisterkarten (PRD 9).
- **Feuerpfützen als Params (Etappe 11):** Die Werte einer Pfütze stehen in `FirePuddleParams` (Glutsamen: `EmberSeedEffect.puddle`, Korona: `KoronaEffect.trail`), damit beide dasselbe `EmberPuddleField` nutzen.
- **Korona:** Schweif = Pfützen alle 60 Einheiten Flugstrecke (Radius 30, Takt 0,25 s, 10 % des Feuerball-Schadens je Takt, Lebensraub 0,3 wie PRD); Stufe 2: 2 s und 12,5 % je Takt („+25 % Schaden“ bezogen auf den Schweif, nicht auf den Feuerball). Die Zahlen außer 1 s/2 s/+25 % und 0,3 sind neu.
- **Splitterregen:** Splitter der ersten Stufe zerfallen noch einmal (2 bzw. 3, mit denselben Werten der Splitterglut: 35 % ihres Treffers), danach nicht mehr.
- **Flächenbrand:** Stufe 1 +50 % Radius. Stufe 2: Eine neue Pfütze, die eine liegende berührt, verschmilzt mit ihr: Flächen addiert (Mitte nach Fläche gewichtet), Radius höchstens 3 × Grundradius (neu, sonst wüchse sie ohne Ende), brennt so lange wie eine neue plus 1 s, es gilt der stärkere Takt.
- **Hinweis beim Umwählen (PRD 6):** Bringt eine Wahl eine Meisterkarte in den Pool, zeigt der Talente-Screen „Neu im Level-up-Pool: Korona“ in Akzentfarbe (dasselbe Label wie Fehler, die bleiben rot).

## Account-Meilensteine (PRD_Account_Meilensteine)

> **Entfernt am 15.11.2026**, ersetzt durch Charakter-Level und Passivbaum (siehe dort). Der Abschnitt bleibt als Verlauf.

- **Entscheidung mit Daniel (14.11.2026):** Das Profil hat zwei Reiter, „Übersicht“ (wie bisher) und „Meilensteine“ (`ProfileScreen`, `MilestonesPanel`).
- **Gesamt-Kills:** eigenes Feld `MetaProgressionState.total_kill_count`, nicht `AccountStats.dungeon_kill_count` (das zählt nur Dungeon-Gegner und fällt bei „Fortschritt zurücksetzen“ weg). Im Boss-Kampf zählt jedes besiegte Ziel (`BossCharacter.get_kill_count`, wie beim Talentbaum) über `CombatRunTotals.boss_kills`; die Dungeon-Statistik bleibt ohne Boss-Kills. Keine Klasse `AccountKillTracker` als Autoload: eine reine Funktion `AccountKillTracker.add_kills`, gebucht in `GameState.record_combat_totals`.
- **Spielstand:** eigener Block `meta_progression` auf oberster Ebene (Schema 12), die verteilten Punkte unter dem Namen des Werts in Kleinbuchstaben (`attack_damage`). Freie Punkte werden nicht gespeichert, sie ergeben sich aus Kills und Config (PRD 4.4); sind mehr Punkte verteilt als verdient (Config geändert), stehen 0 frei, die verteilten bleiben.
- **Configs:** `MetaBonusDef.stat` ist `Stats.StatKey` (Enum) statt `StringName`, das Symbol ein Emoji-Text statt `Texture2D` (wie Talente). Die drei .tres der PRD stecken gebündelt in `MetaProgressionConfig` (`GameContent.meta_progression`). Lebensraub und Abklingzeit lehnt `MetaBonusDef.validate` ab. Pfade `src/config/meta/`, `src/domain/meta/`, UI unter `src/features/profile/`.
- **Endwerte:** Die Boni gehen als flacher Bonus in `StatCalculator.compute_stats` (`milestone_bonus`), also wie Ausrüstung; `DungeonStatCalc` gewichtet sie mit, weil die Basis ohne sie gerechnet wird. `StatBreakdown.milestone_bonus` trennt sie für die Anzeige („Meilensteine +X“ im Charakterfenster).
- **Reset:** `MetaProgressionReset.on_soft_reset`/`on_hard_reset` mit den zwei Flags (beide `true`); einzige Stellen: `SaveData.restarted_keeping_records` und `GameState.reset_progress`.
- **Ergebnis-Bildschirm:** eigenes Signal `FullscreenFeature.milestones_requested`; die Hauptszene wählt das Profil und den Reiter „Meilensteine“. Das Buchen am Ende des Boss-Kampfs steht dafür in `BossRunBooking` (wie `DungeonRunBooking`), beide geben `CombatRunReports` (Talentbaum und Meilensteine) zurück; die Arena blieb so unter 1000 Zeilen.
- **Dev-Werkzeuge (nur Debug-Build):** unten im Reiter „Meilensteine“: +1.000 Kills, alle Punkte zurück, zurücksetzen. „Alle Punkte eines Bonus auf Maximum“ (PRD 7) fehlt, „+“ reicht dafür.
- **Texte ohne Plural-Fehler:** „Freie Punkte: 1“, „Punkte: 1“, „10 Kills → +1“ statt „1 Punkte“.

## Balancing-Leiter (PRD_Balancing_Leiter)

- **Etappe 1, Talente in der Spielerstärke:** Die Effekte der gewählten Knoten laufen in `PlayerPower` durch `AbilityStats` (wie im Kampf), damit Schaden, Tempo und Abklingzeit exakt zählen. Für Sonderwirkungen steht die Schätzung **am Knoten** (`MasteryNodeDef.power_dps_factor`, `power_ehp_factor`) statt an jedem Effekt und statt Annahmen in der `PowerConfig` (PRD 5.1): Ein Knoten ist die Einheit, die der Spieler wählt, und die echte Wirkung hängt von der Lage ab (wie viele Gegner, Trefferquote). Startwerte im Feuerball-Baum: Versengen 1,08, Weitschuss 1,15, Rückstoß EHP 1,1, Brand 1,15, Bumerang 1,25, Sonnenfeuer 2,4 (die Abklingzeit ×1,5 rechnet `AbilityStats` schon, netto ≈ 1,6), Splitterglut 1,6, Glutsamen 1,6. Die Normierung rechnet ohne Talente.
- **Aufteilung nach Quelle:** `PowerBreakdown`, logarithmisch in fester Reihenfolge (Grundwerte → Ausrüstung → Meilensteine → Talente), damit die Anteile zusammen 1 ergeben und ein reiner Faktor (Talente) unabhängig von der Stelle denselben Anteil bekommt.
- **Etappe 2, Referenzfiguren:** `ReferenceCharacterDef` (Teile mit Qualität und Upgrade-Stufe, Meilenstein-Punkte je Wert, Talent-Knoten-IDs) in `BalancingLadderConfig` (`GameContent.balancing`, optional: der kleine Test-Inhalt hat keine). Rahmen sind ausgeschlossen, weil ihr Bonus von der Lage im Raster abhängt; die Teile liegen rechnerisch alle auf Feld 0/0. `ReferenceCharacterCalc` nutzt `CharacterStats`, `MetaBonusCalc`, `PlayerPower` und `PowerBreakdown`, keine Kopie. Startfiguren: Frisch, Kupfer-Set (Gut, Stufe 1, 3 Punkte, Glutkraft), Warlock-Set (8 Teile, Stufe 1, 7 Punkte, 3 Talente), Endgame (Warlock-Set Meisterwerk Stufe 3, alle 39 Punkte, 5 Talente). Eisen-Teile fehlen bewusst (Dungeon 2).
- **Etappe 3, Budget:** Die Anteile stehen in der `BalancingLadderConfig` (Gruppe „Budget je Quelle“) statt in einer eigenen `PowerBudgetConfig` (PRD 8): eine Config für die ganze Leiter. Die stärkste Verteilung der Meilenstein-Punkte sucht `PowerBudget.find_strongest_milestone_split` Punkt für Punkt (alle Verteilungen wären rund eine Million). Stand 14.11. mit der Endgame-Figur: Ausrüstung 42 %, Meilensteine 43 %, Talente 15 %, Stärke ×14,6. Der Test der echten Inhalte steht deshalb bis Etappe 10 auf „pending“ (mit den Zahlen in der Meldung) und wird rot, sobald eine andere Quelle ihr Budget sprengt.
- **Etappe 4, Dungeon-Stufen:** Der Zuschlag steht je Dungeon (`DungeonDef.drop_chance_bonus_points_per_tier`, Start 10) statt global in der `DungeonConfig` mit Überschreibung je Stufe (PRD 6): Er ist eine Formel über die Stufe, eine eigene Zahl je Stufe braucht es nicht. Ein Drop mit 0 % bleibt aus (bewusst abgeschaltet). Die Tests, die viele Stufen brauchen (Balancing-Vorschau, Stufenreihe), nehmen eine Kopie der Krypta ohne Obergrenze; die Info-Tests rechnen ohne Zuschlag (sie bauen auf Stufe 12).
- **Etappe 5, Boss-Stufen:** Ein Affix ist eine Klasse mit allgemeinen Schaltern (Leben, Schaden, Tempo, Heilung der Figur, Heilung bei Fehlschuss, Wut-Timer), alle neutral, bis das Affix sie setzt (`BossAffixDef`), statt einer Klasse je Affix. Die Stufen stehen je Boss in `BossTierConfig` (`BossEncounterConfig.tiers`, optional: ohne = nur eine Stufe wie bisher), der Pool in `GameContent.boss_affixes`. Die Belohnung je Stufe (`BossTierRewardDef`) kommt erst mit Etappe 7. Die höchste geschaffte Stufe steht im `BossRecord` (`highest_cleared_tier`, Schema 13); die Migration setzt sie auf 1, wenn der Boss schon besiegt wurde (jeder bisherige Sieg war Stufe 1). Startwerte: Kurven Leben ×1,15, Schaden ×1,08, Tempo +0,03 je Stufe (höchstens ×1,2); Zielstärke Stufe 1: Warlock 150, Deathknight 220, Seelenhirte 320; Affixe Warlock Gepanzert/Wütend/Ungeduldig, Deathknight Wütend/Hastig/Zäh, Seelenhirte Gepanzert/Hastig/Ungeduldig (Seelenkälte hat er schon eingebaut). Der Kampf liest die Stufe noch nicht (Etappe 6), gebucht wird bis Etappe 8 Stufe 1.
- **Etappe 6, Affixe wirken:** Die Arena wendet die allgemeinen Schalter an, ohne dass ein Boss sie kennen muss: Tempo über das Delta, das der Boss bekommt (Bewegung, Abklingzeiten, Geschosse und Phasen-Zeiten laufen gemeinsam schneller), Schaden samt Wut-Timer in `_damage_player` (Angriffe und Kontakt), Heilung der Figur über `_get_healing_multiplier`. Leben und Heilung bei Fehlschuss liest jeder Boss beim `begin` aus `BossCharacter.tier_modifiers` (Faktoren an `WarlockBossState`, `DeathknightState`, `SoulShepherdState`; beim Seelenhirten gilt der Faktor für alle Ziele). Das Schild des Deathknights wächst bewusst nicht mit. Die Stufe kommt über `BossArena.selected_tier` (wie `DungeonWorld.restart_tier`), bis Etappe 8 immer 1.
- **Etappe 7, Belohnung je Stufe:** Die Belohnung steht direkt an der Stufe (`BossTierDef.extra_offered_items`, `loot_quality`) statt in einer eigenen `BossTierRewardDef` (PRD 7.3). Das Angebot trägt die Qualität (`BossLootOffer.quality`), die Karte zeigt Name mit Stufe, Farbe und die Werte mit Zuschlag, `GameState.claim_boss_loot` schreibt sie in `item_qualities`. Startwerte aller drei Bosse: Stufe 2 +1 Karte, Stufe 3 +1 Karte in „Gut“, Stufe 4 +2 Karten in „Gut“.
- **Etappe 8, Boss-Auswahl:** Die Zeile bekommt fertige Texte über `BossTierView` (das Panel baut sie mit `BossTierView.build`), die Wörter und Farben der Bewertung kommen aus der `DungeonUiConfig` (`BossSelectUiConfig.rating_ui`), damit sie überall gleich sind. Gewählt ist anfangs die höchste offene Stufe; die Wahl bleibt je Boss beim Auffrischen stehen und geht über `BossArena.selected_tier` in den Kampf. Die Stärke wird ohne Dungeon-Gewichtung gerechnet (der Boss-Kampf nutzt die vollen Endwerte), mit Talenten.
- **Etappe 9, Dev-Tabelle:** Eigenes Fenster `DebugLadderWindow` neben der Balancing-Vorschau (zweiter Knopf, im Code gebaut). Die Zellen zeigen Bewertung und Verhältnis (Stärke durch Ziel) mit der Zielstärke im Tooltip; Dungeon-Zellen nutzen die Dungeon-Gewichtung wie die Stufenwahl, Boss-Zellen die vollen Endwerte. **Abweichung:** Kampfdauer und Treffer bis Tod je Boss (PRD 9/10) fehlen noch: Leben und Angriffe der Bosse stehen in ihren Szenen-Configs, nicht in `GameContent`, und eine zweite Kopie der Zahlen wäre gegen Regel 8. Dungeon-Stufen ohne Obergrenze zeigt die Tabelle mit `BalancingLadderConfig.unlimited_dungeon_tiers_shown` Stufen.
- **Etappe 11, Abschluss:** Die Regeln-Seite „Stärke und Stufen“ baut eine eigene Klasse (`LadderInfoBuilder`), damit `DungeonInfoBuilder` nicht weiter wächst. Etappe 11 kam vor Etappe 10, weil das Einstellen der Werte Daniels Entscheidung braucht; die Seite liest alle Zahlen aus den Configs und passt sich von selbst an.
- **Etappe 10, Einstellen (Entscheidung mit Daniel 14.11.2026):** Meilenstein-Werte je Punkt etwa ein Zehntel: Angriff 0,01, Leben 5, Regeneration 0,01/s, Tempo 0,2, Krit-Chance 0,1 %, Krit-Schaden 0,1 %. Krit und Regeneration liegen über einem Zehntel, weil die Anzeige Prozent auf eine Nachkommastelle rundet (0,02 % wäre „0 %“). Budget: Ausrüstung 70 %, Talente 25 %, Meilensteine 15 % (Höchstwerte; mit 60/20/15 ging die Rechnung nicht auf, weil die Summe der Anteile 100 % ist und die Talent-Schätzungen 22 % ergeben). Endgame mit stärkster Verteilung: alle Quellen im Rahmen. Seelenhirte: `target_hp_scaling_share` und `damage_scaling_share` 0, Heilbremse bleibt; die Tests der Rechnung nehmen in `SoulShepherdFixture` weiter 0,7. Leiter danach: Kupfer-Set 153 gegen Warlock 150, Warlock-Set 303 gegen Deathknight 220 und Seelenhirte 320, Endgame 560.
- **Drop-Chance mit Grenze (Daniel, 21.11.2026):** Statt +10 Prozentpunkte je Stufe ohne Grenze (PRD 6) steigt jede Drop-Chance der Gegner von Stufe 1 an gleichmäßig auf `DungeonDef.drop_chance_max_percent` (40) und erreicht sie auf `drop_chance_max_tier` (10); höhere Chancen bleiben (`DropChanceBoost`, ersetzt `drop_chance_bonus_points_per_tier`). Mit den Dungeons ohne Ende wären sonst ab Stufe 9 alle Drops sicher gewesen. Die Stufenwahl hängt nur noch „höhere Drop-Chancen“ an, die Beute nennt die Chancen der Stufe.

## Kunstwerke der Schmiede (PRD_Schmiede_Kunstwerke)

- **Etappe 1, Pools:** `GameContent.forge_artwork_effect_pool` ist optional (`null` = Kunstwerke der Schmiede ohne Effekt, wie bisher); bis zum ersten Effekt (Etappe 3) bleibt er leer. `GameContent.find_artwork_effect` sucht in beiden Pools und ersetzt alle Stellen, die nur den Juwelier-Pool kannten (Spielstand-Prüfung, Infokasten, Dev). Die Chance eines Effekts (Gewicht durch Summe) steht im Regeln-Fenster und in der Infobox hinter dem Namen. Die Schmiede zieht den Effekt mit einem zusätzlichen Wurf nur bei einem Kunstwerk. Dev-Knöpfe: je Schmiede-Effekt „[Kunstwerk] Kupferhandschuhe: <Effekt> ins Lager“ (`DebugItemGiverConfig.artwork_armor_item_id`).
- **Etappen 2–5, Runde 1:** Platz in der Arena durch `BossArenaChecks` (Prüfungen beim Kampfstart). Der Baustein `ArtworkActives` (`src/features/artwork/`) ist ein `Node2D` in Welt-Koordinaten für Dungeon (über `UpgradeBehaviors`) und Arena; Glutorbit und Rachefeuer liefern `AbilityHit`s, die Arena wendet sie über `_on_effect_hit` an. Hitzestau rechnet `ArtworkOffense` (wie Schmelzpunkt), das Glühen zeichnet `ArtworkActives`. Etappen 3–5 kamen in einem Logik-Commit, weil der Baustein alle drei hält. **Abweichungen:** Der Effekt-Schaden richtet sich im Dungeon nach dem Treffer-Schaden des Feuerballs mit Lauf-Upgrades (`EffectiveAbilityStats.damage_per_hit`, wie die Funkenseelen), im Boss-Kampf nach `FireballCombatStats.damage`. Rachefeuer ist ein wachsender Ring statt acht einzelner Feuerbälle. Glutorbit fängt noch keine Geschosse ab (PRD 6, Frage 2). Optik: gezeichnete Kreise und Ringe, noch keine Sprites.
- **Runde 1, Änderungen mit Daniel (14.11.2026):** Glutorbit mit doppeltem Abstand (140). Rachefeuer: Radius 400, 500 % Schaden, ausgelöst einmal unter 70 % und einmal unter 30 % Leben je Lauf statt einer Abklingzeit (`trigger_below_hp_fractions`; Heilen über die Schwelle löst nicht neu aus, fällt ein Treffer unter beide, verbraucht ein Ring beide). Optik mit Godot-Mitteln: additives Blending (`CanvasItemMaterial`), weiches Glühen aus Schichten, `CPUParticles2D` für Funken (Hitzestau), Glutspuren (je Stein) und den Funkenregen des Rings, Kamerawackeln über `shake_requested`. Mengen und Farben stehen in den Effekt-Configs; Feinwerte der Optik (Lebensdauer und Streuung der Funken, Schichten des Glühens, Pulsieren) stehen noch als Konstanten bzw. Zahlen in `ArtworkActives` (Abweichung von Regel 8, nachziehen, sobald die Optik feststeht). Hitzestau bleibt unverändert, bis Daniel entscheidet.
- **Hitzestau, Pause (Daniel, 14.11.2026):** Nach einem Treffer zählt die Zeit ohne Treffer erst nach `restart_delay_s` (5 s) wieder.
- **Runde 2 (Etappen 7–10, 15.11.2026):** Glutsprung, Aschenwirbel und Glutherz mit reinen Domain-Klassen (`EmberLeap`, `AshVortex`, `EmberHeart`) im Baustein `ArtworkActives`. **Abweichungen:** Sie wirken vorerst **nur im Dungeon**, weil sie Kills und Treffer brauchen; der Dungeon meldet sie über `UpgradeBehaviors.on_deaths` und `apply_offense` (→ `ArtworkActives.on_hits`). Die Arena hat dafür noch keine Haken (sie ist nahe 1000 Zeilen); die Beschreibungen sagen „Wirkt bisher nur im Dungeon“. Glutsprung (geändert mit Daniel, 15.11.2026): eine fliegende Glutkugel (700 je Sekunde wie der Feuerball im Dungeon) statt eines sofortigen Sprungs, Ziel ist der **am weitesten** entfernte Gegner in 600 statt des nächsten in 250; sie trifft nur ihr Ziel, Gegner auf dem Weg nicht. Stirbt das Ziel im Flug, sucht sie von ihrer Stelle aus ein neues. Je Kill des Feuerballs eine Kugel (höchstens 8 zugleich); Kills durch die Kette selbst starten keine neue, weil ihre Treffer keine Quelle tragen. Ein Gegner wird je Kette nur einmal getroffen. Aschenwirbel: Radius 140 statt 120 (PRD), damit er spürbar ist; ausgelöst vom ersten Treffer des Feuerballs eines Bildes an der Stelle des Ziels, nicht am Einschlagpunkt. Seine Züge sind `AbilityHit`s ohne Schaden mit `push`: `DungeonHitApplier` verschiebt den Gegner nur (keine Zahl, kein Lebensraub), `apply_offense` lässt sie aus (sonst zählten sie für Schmelzpunkt). Glutherz heilt über `PlayerVitals.heal` mit `SOURCE_UPGRADE` (Heilungsreduktion wirkt), Würfel aus `ArtworkActives.rng`. Optik: Bögen aus drei Linienschichten, Wirbel aus drehenden Bögen und `CPUParticles2D` (Ring mit Sog und Drall), Funken als Glühen.
- **Runde 3 (Etappen 11–15, 15.11.2026):** Feuernova, Letzter Funke, Phasenglut und Spiegelbild mit reinen Domain-Klassen (`FireNova`, `LastSpark`, `PhaseEmber`, `MirrorImage`). **Abweichungen und Entscheidungen mit Daniel (15.11.2026):** Phasenglut und Spiegelbild wirken **nur im Boss-Kampf**, weil es nur dort Blink gibt (PRD, offene Frage 1: erst so, ein Blink im Dungeon wird später entschieden); die Arena meldet den Blink mit `ArtworkActives.on_blink` und jeden Feuerball mit `on_fireball_launched`. Feuernova braucht Kills und wirkt wie Runde 2 **nur im Dungeon**; sie zählt alle Kills des Laufs (nicht nur die des Feuerballs), überzählige zählen für die nächste Welle, die Welle startet an der Stelle der Figur. Letzter Funke bremst **nur Gegner und ihre Geschosse**, keine Engine-Zeitlupe: Im Dungeon bekommt `EnemyHorde.update` das verlangsamte Delta (damit laufen auch Brand-Takte, Pfeile und Todes-Explosionen langsamer), in der Arena `BossCharacter.advance`. Figur, Feuerbälle, Fähigkeiten, Abklingzeiten, Spawns und die Kampfzeit laufen normal, Dauer und Wartezeit zählen in echter Zeit. „Treffer kritisch“: Ein Treffer ohne Krit wird in `ArtworkOffense.force_crit` nachträglich zum Krit, mal `crit_damage` (Dungeon: Endwerte mit Lauf-Zuschlag, Arena: `FireballCombatStats`), und zählt dann auch für Krit-Glut. Phasenglut: Die Spur ist die Strecke Start–Ziel (Gegner bis 30 Abstand, ihr Rand zählt), 4 Takte bei 0,5 / 1 / 1,5 / 2 s; die Explosion hat Radius 120 (das PRD nennt keinen). Spiegelbild: Das Abbild steht am Start des Blinks, ein neuer Blink versetzt es; seine Feuerbälle fliegen über `FireballWeapon.launch_echo` und zählen nicht als eigener Schuss (kein Zwillingsfeuer, kein Glutkern, kein Ton), ihre Treffer wirken wie Feuerball-Treffer. Feuernova und Phasenglut lösen Lebensraub mit 0,25 aus. `dungeon_world.gd` hat jetzt 999 Zeilen, `boss_arena.gd` 1000 (Limit von gdlint); weitere Haken brauchen vorher Platz.
- **Runde 3, Änderungen nach Daniels Test (15.11.2026):** Feuernova jeder 20. Kill (statt 30). Letzter Funke 5 s, Gegner um 75 % langsamer (`world_time_scale` 0,25), Wartezeit 90 s; die Beschreibung nennt „um 75 % langsamer“ (`{slow_percent}`). Phasenglut: Spur 3 s, Explosion Radius 180, neu ein brennender Boden um das Ziel (`ground_radius` 180), der mit der Spur brennt und mit ihrem Schaden trifft; wer auf Spur und Boden steht, wird je Takt nur einmal getroffen. Optik in `PhaseEmberView`: weiche Glutpunkte aus einer radialen `GradientTexture2D` (keine Stufen, keine Polygone), Flammen als `CPUParticles2D` je Blink, die nach der Brenndauer verlöschen. Spiegelbild: Das Abbild ist eine echte Kopie der Figur (`MirrorFigure`, Clips aus `MirrorImageEffectDef.figure_look` = `wizard_sprite_config.tres`, `figure_scale` 0,7, leicht durchscheinend), schaut in Blinkrichtung, dreht sich beim Mitschießen zum Ziel und spielt den Zauber; der Schuss startet an seiner Stabspitze. Es verblasst im letzten Drittel seiner Zeit (`fade_out_share`).
- **Nur im Dungeon, endgültig (Daniel, 15.11.2026):** Glutsprung, Aschenwirbel, Glutherz und Feuernova bekommen keine Haken im Boss-Kampf; dort wirken sie nicht und sind damit bewusst schwächer. Ihre Beschreibungen sagen „Wirkt nur im Dungeon“ (vorher „bisher“). Glutorbit fängt vorerst keine Geschosse ab (PRD, offene Frage 2).
- **Blink im Dungeon (Daniel, 15.11.2026; PRD offene Frage 1):** Blink ist im Dungeon von Anfang an verfügbar, kein Level-up. `DungeonBlink` (Feature) führt `BlinkAbility` wie `BossArena.try_blink`: Action `blink`, gehaltene Richtung, auf die Welt begrenzt (`ArenaGeometry.get_walkable_rect` mit der Hitbox der Figur), Abklingzeit mit `cooldown_reduction` der Endwerte, Unverwundbarkeit, Ton `BLINK`. Werte aus `DungeonConfig.blink` (Pflicht), die echte Config zeigt auf dieselbe `blink_config.tres` wie der Boss-Kampf. Phasenglut und Spiegelbild wirken damit auch im Dungeon; im Dungeon schießt das Abbild jede Salve des Auto-Feuerballs mit (`UpgradeBehaviors.fire_mirror`, `EffectiveAbilityStats.with_damage_factor`, ohne Zwillingsfeuer und Glutkern). Anzeige: `AbilityBar` des Boss-Kampfs mit eigener Config (`dungeon_ability_bar_config.tres`, nur Blink, 44 / 36 px), über `AbilityListBar.set_trailing` am Ende der Fähigkeiten-Leiste; die Einträge bleiben oben bündig. Regeln-Fenster: Karte „Blink (Leertaste)“ auf der Seite der Fähigkeiten (Text in `DungeonInfoUiConfig`). Platz in `dungeon_world.gd`: Lebensraub-Heilung in `DungeonHitApplier`, Level-up-Filter als `LevelUpChoices.filter_for_run`; `_try_blink` ist privat, weil die Welt sonst mehr als 20 öffentliche Funktionen hätte (gdlint).
- **Balancing-Leiter, Nachtrag (Daniel, 14.11.2026):** Die Stärke im Boss-Kampf (Boss-Auswahl, Spalte „Stärke“ und Boss-Zellen der Dev-Tabelle) rechnet ohne Talente, weil sie dort noch nicht wirken. Die Dungeon-Zellen und die Aufteilung nach Quelle rechnen weiter mit Talenten. Wie Talente in den Boss-Kampf kommen, entscheidet Daniel später.

## Feuerball aus Effekten (Wunsch von Daniel, 14.11.2026)

- `FireballSpriteConfig.use_effect_look` schaltet zwischen Sprite und Effekten (`FireballEffectLookConfig`, `fireball_effect_look.tres`); eingeschaltet. Das Sprite bleibt vollständig erhalten. `FireballEffectView` hängt am Geschoss (Kern, additives Glühen in Schichten mit Flackern, `CPUParticles2D`-Spur mit `local_coords` aus), `FireballImpact` zeigt im Effekt-Modus Lichtblitz und Funkenstoß und räumt sich nach `impact_lifetime_s` selbst auf. Größe und Helligkeit kommen aus `FireballFlight.visual_scale`/`visual_brightness` (Sonnenfeuer, Glutkern, Splitter); Sonnenfeuer (`talents.pierces_all`) bekommt einen Strahlenkranz. Gilt in Boss-Kampf und Dungeon (gemeinsame Szenen). Die Arkankugel des Warlocks bleibt beim Sprite. Die Spur verschwindet mit dem Geschoss (sie ist sein Kind).

## Passivbaum und Charakter-Level (Wunsch von Daniel, 15.11.2026)

- **Ohne PRD gebaut** (Daniel: „erst bauen, dann nachjustieren“), nach Bildern eines Atlas-Baums als Vorlage für Bedienung und Aussehen; keine fremden Grafiken, alles gezeichnet.
- **Level:** EP = Gesamt-Kills × `xp_per_kill` (`MetaProgressionState.total_kill_count`), kein eigener EP-Zähler. Level-Tabelle `xp_per_level` (der letzte Eintrag gilt weiter) bis `max_level`, `points_per_level` Punkte je Level-up (`CharacterLevel`).
- **Baum:** `PassiveTreeConfig` mit Gruppen (`PassiveClusterDef`) in Polarkoordinaten um den Start; `PassiveTree` baut Start, Pfad, Ring (eine Kette, jeder Ringknoten am großen Knoten), großen Knoten, optional einen Schlüsselknoten, und verbindet die nächsten Ringknoten benachbarter Gruppen. Knoten-IDs `<gruppe>:path:<n>`, `:ring:<n>`, `:notable`, `:keystone`; eine Gruppe umbenennen löscht ihre Vergabe.
- **Regeln** (`PassiveAllocation`): vergeben nur angrenzend und mit freiem Punkt, zurücknehmen kostenlos, wenn alle übrigen mit dem Start verbunden bleiben.
- **Wirkung:** Die Boni der Knoten kommen flach in die Endwerte (`GameState._compute_meta_bonus`, `passive_bonus`). Die Schlüsselknoten geben dem Feuerball `AbilityUpgradeEffect`s wie ein Talent (`get_mastery_effects`); seit 15.11. auch im Boss-Kampf (siehe Nachtrag).
- **Spielstand Schema 14:** `meta_progression.passive_nodes`. Beim Lesen behält der `GameState` nur bekannte, mit dem Start verbundene Knoten (`keep_connected`), damit ein geänderter Baum keinen Spielstand unlesbar macht. Die Reset-Knöpfe folgen den Reset-Flags (siehe Nachtrag).
- **Oberfläche:** Seite „Passivbaum“ (`PassiveTreePage`, `PassiveTreeView`), Actions `passive_allocate` (links), `passive_refund` (rechts), `passive_zoom_in`/`passive_zoom_out` (Mausrad). Farben nach der Palette „Card & Board Game“ aus ui-ux-pro-max (Navy-Grund, Gold-Akzent); vergebene Knoten sind auch an Helligkeit, breiterem Ring und Schein erkennbar, nicht nur an der Farbe.
- **Nachtrag 15.11.2026 (Wunsch von Daniel), Meilensteine entfernt:** Alle Meilenstein-Klassen, -Configs und der Profil-Reiter sind weg. Spielstand Schema 15: `meta_progression` hat nur noch `total_kill_count` und `passive_nodes`, die Migration 14 → 15 verwirft `invested_points`. `milestone_bonus` heißt `passive_bonus` (Anzeige „Passivbaum +X“). Der Passivbaum ist ein eigener Eintrag der Navigation (`FeatureFlags.Feature.PASSIVE_TREE`), das Profil hat keine Reiter mehr. Am Lauf-/Kampfende zeigt `LevelUpResultRow` „Level-up!“ (`GameState.build_level_up_report`). Die Reset-Flags heißen `level_survives_soft_reset`/`level_survives_hard_reset` (beide an); eigener Knopf „Charakter-Level zurücksetzen“ im Charakterfenster (`CharacterLevelPanel`, `ResetProgressButton.Action.CHARACTER_LEVEL`).
- **Balancing:** Die Referenzfiguren tragen Passivbaum-Knoten (`ReferenceCharacterDef.passive_nodes`) statt Meilenstein-Punkten; die Suche nach der stärksten Verteilung entfällt. Die Endgame-Figur (39 Knoten) bekommt 29 % ihres Wachstums aus dem Baum, deshalb `passive_tree_max_share` = 0,3 (vorher 0,15 für die Meilensteine). Zum Nachjustieren: Werte der Knoten senken oder den Anteil so lassen.
- **Schlüsselknoten im Boss-Kampf (15.11.2026):** `BossFireballBoost` (Domain) übersetzt die Effekte (`GameState.get_passive_fireball_effects`, ohne Talente) in die `FireballWeapon`: Schaden, Abklingzeit (Faktor nach der Verringerung aus den Endwerten), Tempo, zusätzliche Feuerbälle im Fächer (`AbilityStats.build_projectile_plans`, jetzt öffentlich; ohne Zwillingsfeuer und Glutkern), Durchschlag und Explosion. Durchschlag geht nie durch den Käfig (`CombatTarget.Kind.CAGE`); ein durchschlagender Feuerball merkt sich getroffene Ziele (`FireballFlight.register_strike`). Die Talente der Fähigkeit wirken im Boss-Kampf weiter nicht.
- **Blinkfeuer und Glaskanone (15.11.2026, Wunsch von Daniel):** Zwillingsflamme (`glut:keystone`) und Feuerfächer (`inferno:keystone`) gaben zusätzliche Feuerbälle und doppelten damit das Lauf-Upgrade „Doppelschuss“. Weil `AbilityEffectTally` den Schadensanteil der Zusatzbälle vom ersten Stapel nimmt, drückten sie außerdem dessen 100 % auf 60 bzw. 40 %. Ersetzt durch **Blinkfeuer** (`CritShotsAfterBlinkEffect`, `BlinkCritShots`: nach jedem Blink sind die nächsten 2 Schüsse kritisch; ein neuer Blink füllt auf, addiert nicht; im Dungeon gilt ein Schuss für die ganze Salve und den Zwilling) und **Glaskanone** (flach +0,1 Krit-Chance und +0,4 Krit-Schaden, dazu `keystone_percent_stats` mit Leben -0,4). Die Prozent-Boni sind die erste Quelle für `StatBreakdown.percent_bonus` (`PassiveAllocation.compute_percent_bonus`); die Charakterzeile zeigt sie in Klammern hinter der Ausrüstung. Im Dungeon gewichtet `DungeonStatCalc` nur den flachen Teil; ein Prozent-Bonus wirkt danach voll (Daniel: „die -40 % sollen immer voll greifen“). Infokasten und Regeln-Fenster listen die Werte eines Knotens einzeln über `PassiveBonusText` (mit Vorzeichen); die Beschreibung der Glaskanone wiederholt die Zahlen deshalb nicht mehr. Die Knoten-IDs bleiben, ein Spielstand mit dem alten Knoten hat danach den neuen.
- **Schlüsselknoten am Ringknoten (Fehler, den Daniel am 21.11.2026 meldete):** Bei einer geraden Zahl Ringknoten (die äußeren Gruppen Inferno, Sturm, Seele mit 6) liegt der Ringknoten gegenüber dem Eingang genau auf der Linie vom großen Knoten zum Schlüsselknoten. Der Schlüsselknoten hing am großen Knoten, das Bild zeigte ihn aber am Ringknoten; Glaskanone, Windglut und Seelenfeuer ließen sich so ohne sichtbare Verbindung vergeben. `PassiveTree` hängt ihn jetzt an diesen Ringknoten (Daniel wählte das statt eines anderen Bildes), das kostet einen Punkt mehr. Bei ungerader Zahl (innere Gruppen mit 5) bleibt er am großen Knoten. Alte Spielstände mit einem dieser Schlüsselknoten ohne den Ringknoten verlieren ihn beim Laden (`keep_connected`), der Punkt ist wieder frei. Die Referenzfiguren nutzen nur Durchbohrende Glut (innere Gruppe) und ändern sich nicht.

## Härtung der Balancing-Leiter (PRD_Balancing_Leiter_Haertung, 18.11.2026)

- **Diagnose:** Das Budget-System gab es und es funktionierte; es wurde übergangen. Beim Einbau des Passivbaums (15.11., Commit `9660e08`) wurde `passive_tree_max_share` von 0,15 auf 0,3 gehoben, statt den Baum zu drosseln (Endgame lag bei 29 %). Ausrüstung 70 % und Talente 25 % stammen vom 14.11. (`cc22301`, Etappe 10 oben): Mit der damaligen Messung ergaben die drei Quellen immer zusammen 100 %, Grenzen von 60 + 20 + 15 = 95 % waren nie einzuhalten. Daniels 10–15-Minuten-Test: 1.770 Kills, Level 14, 13 Punkte fast alle in Inferno (+3,75 Angriff bei Grundwert 1 und etwa +0,55 aus der ganzen Ausrüstung).
- **4.1, realistische Spielzeit** (aus Daniels Spielstand): etwa 225 Kills je Minute im Dungeon (bester Lauf 1.943 Kills, längster 8,6 Minuten); Konto 21.525 Dungeon-Kills in rund 4 Stunden, Warlock und Seelenhirte auf Stufe 4 geschafft. Mit der alten Kurve: ein Lauf ≈ 14 Punkte, 5.000 Kills ≈ 28, eine Stunde Dungeon ≈ 66, Level 100 (99 Punkte) nach 20.590 Kills. Die Endgame-Figur hatte 39 Knoten; mit realistischen 99 Punkten in der stärksten Verteilung lag der Baum bei 44 % (alte Messung).
- **Messung (Entscheidung mit Daniel, 18.11.):** `PowerBreakdown` gibt den Grundwerten wieder einen eigenen Anteil (`Source.BASE` = Power der Grundwerte ÷ Power am Ende), wie PRD Balancing-Leiter 5.2 es beschreibt; den Rest teilen Ausrüstung, Passivbaum und Talente wie bisher logarithmisch. Alle vier Anteile ergeben 1, die Grundwerte haben keine Grenze. Budget-Meldung „% der Stärke“, Dev-Tabelle mit Spalte „Grundwerte %“.
- **Schlüsselknoten in der Stärke (Daniel, 18.11.):** `PlayerPower` nimmt die vergebenen Knoten (`passive_nodes`); die Effekte der Schlüsselknoten laufen wie Talente durch `AbilityStats`, Sonderwirkungen schätzt `PassiveClusterDef.keystone_power_dps_factor`/`_ehp_factor`. Gilt überall, wo die Stärke steht: Dungeon-Auswahl, Boss-Auswahl (ohne Talente, mit Schlüsselknoten, weil die im Boss-Kampf wirken), Balancing-Vorschau, Dev-Tabelle, Budget (zählt zum Passivbaum). Schätzungen: Blinkfeuer 1,1 (Blink alle 4,5 s, Feuerball alle 0,45 s, also etwa 10 Schüsse je Blink, 2 davon sicher kritisch: +16 % bei Blink auf Abklingzeit, angenommen jede zweite Abklingzeit genutzt), Durchbohrende Glut 1,15 (im Dungeon oft ein zweiter Gegner in der Linie, gegen Bosse nichts), Glutbersten 1,25 (im Dungeon im Schnitt etwa ein weiterer Gegner mit 50 %, gegen Bosse nichts; vgl. Splitterglut und Glutsamen 1,6). Seelenfeuer, Schnellzauber und Windglut 1 (Schaden und Abklingzeit rechnet die Power selbst, Geschosstempo zählt sie nicht, wie beim Talent Windfeuer).
- **Knotenwerte (Daniel, 18.11.: „auf 1/6“):** Jeder Wert der kleinen und großen Knoten durch 6, gerundet auf den Schritt der Anzeige (Zahl 0,01, Prozent 0,1 %), mindestens ein Schritt, damit nichts als „+0“ erscheint (deshalb liegen Krit-Chance, Lebensraub und Abklingzeit der kleinen Knoten bei 0,1 % statt 0,03–0,05 %). Kleine Knoten alt → neu: Glut Angriff 0,1 → 0,02; Leben 2 → 0,33; Tempo 4 → 0,67; Krit-Chance 0,2 % → 0,1 %; Lebensraub 0,2 % → 0,1 %; Abklingzeit 0,2 % → 0,1 %; Regeneration 0,05 → 0,01/s; Krit-Schaden 1 % → 0,2 %; Inferno Angriff 0,15 → 0,03; Bollwerk Leben 3 → 0,5; Sturm Abklingzeit 0,3 % → 0,1 %; Seele Lebensraub 0,3 % → 0,1 %. Große Knoten: Glutkern Angriff 1 → 0,17, Krit-Schaden 5 % → 0,8 %; Zähes Blut Leben 15 → 2,5, Regeneration 0,3 → 0,05; Leichtfuß Abklingzeit 1 % → 0,2 %, Tempo 20 → 3,33; Scharfes Auge Krit-Schaden 10 % → 1,7 %, Krit-Chance 2 % → 0,3 %; Blutdurst Lebensraub 1 % → 0,2 %, Leben 5 → 0,83; Fokus Abklingzeit 3 % → 0,5 %; Erneuerung Leben 10 → 1,67, Regeneration 0,5 → 0,08; Wucht Krit-Schaden 15 % → 2,5 %, Angriff 0,5 → 0,08; Inferno Angriff 2 → 0,33; Bollwerk Leben 30 → 5, Regeneration 0,5 → 0,08; Sturmruf Abklingzeit 4 % → 0,7 %, Tempo 15 → 2,5; Seelenhunger Lebensraub 2 % → 0,3 %, Krit-Chance 1 % → 0,2 %.
- **Schlüsselknoten als Tausch (Daniel, 18.11., Variante B):** Mit Werten auf 1/6 lag der Baum bei Endgame noch bei 26 %, weil die fünf Schlüsselknoten mit Schadenswirkung zusammen etwa doppelten Schaden geben (allein schon über 15 %, selbst mit Werten auf 1/30). Sie bekommen deshalb einen Prozent-Malus (`keystone_percent_stats`), der ihren Vorteil in der Stärke ungefähr aufhebt: Blinkfeuer −10 % Leben, Schnellzauber −10 % Leben, Seelenfeuer −13 % Leben, Glutbersten −20 % Angriffsschaden, Durchbohrende Glut −13 % Angriffsschaden; die Beschreibungen nennen den Tausch. Windglut bleibt ohne Nachteil (zählt nicht). Die Glaskanone hat wieder ihre vollen Werte (+10 % Krit-Chance, +40 % Krit-Schaden, −40 % Leben); in der Stärke ist sie ein Verlust. Verworfen: Schlüsselknoten schwächer (auf 1/10 noch 15,1 %; Durchschlag +1 lässt sich nicht teilen), nur ein Schlüsselknoten erlaubt (mit Werten auf 1/12 13,0 %, aber neue Regel und sehr kleine Knoten).
- **Kurve und Höchstlevel (Daniel, 18.11.):** `points_per_level` bleibt 1. `max_level` 100 → 51 (höchstens 50 Punkte; ob mehr Punkte möglich sein sollen, entscheidet Daniel später). `xp_per_level` bis 28 Punkte unverändert (ein Lauf ≈ 14 Punkte, 5.000 Kills ≈ 28), danach je Level 40 EP mehr (260 bis 1.100). 50 Punkte nach 19.930 Kills statt 9.810, bei Daniels Schnitt rund 4 Stunden Spielzeit. Daniels Spielstand (1.770 Kills, 13 Knoten) bleibt gültig.
- **Referenzfiguren:** „Endgame“ trägt alle 50 Punkte in der stärksten Verteilung (gierig gesucht: je Schritt der kürzeste Weg zu einem Knoten mit dem besten Zuwachs je Punkt, mit Endgame-Ausrüstung und -Talenten; Inferno, Glut, Wucht, Bollwerk, Fokus mit Schnellzauber …). Ein Test bindet die Zahl ihrer Knoten an `(max_level − 1) × points_per_level`. Neu „Viel gegrindet“ (Daniel, 18.11.): Kupfer-Set mit 28 Punkten (etwa 5.000 Kills, drei Läufe) in der stärksten Verteilung und Glutkraft; der Fall aus Daniels Test.
- **Ergebnis:** Endgame Ausrüstung 52 %, Passivbaum 14 %, Talente 18 %, Grundwerte 16 % (vorher 46/26/16/12 in der neuen Messung). Stärke im Boss-Kampf: Endgame 420 (Warlock 4: 1,42 Leicht, Deathknight 4: 1,04 Angemessen, Seelenhirte 3: 0,81 Schwer, Seelenhirte 4: 0,68 Sehr schwer), Viel gegrindet 202 (Warlock 1: 1,35, Warlock 2: 1,02), Warlock-Set 255. Die Dev-Tabelle im Debug-Build geprüft (Bild mit `tools/screenshot.gd` über eine Hilfsszene): „Budget: alle Quellen im Rahmen.“
- **Absicherung:** Die Grenzen 60/20/15 prüft `test_power_budget_limits.gd` (Konstanten nur mit Daniels Freigabe ändern), dazu CLAUDE.md Punkt 13. Der Eintrag „Balancing“ unter „Passivbaum und Charakter-Level“ oben (Anteil 0,3) ist damit überholt.

## Balancing-Simulation (PRD_Balancing_Simulation, 18./19.11.2026)

- **Grundsatz (PRD 1):** Die Simulation baut keine zweite Logik. Sie treibt die echten Domain-Zustände an: `WarlockBossState`, `DeathknightState` und `SoulShepherdState` über dünne Hüllen (`SimulatedWarlock`, `SimulatedDeathknight`, `SimulatedSoulShepherd`), im Dungeon `DungeonRun`, `RunSpawner`, `EnemyHorde`, `FireballAutoCast`, die Fähigkeiten und das Level-up. Was dafür noch im Node steckte, ist in die Domain gezogen: die Feuerbälle des Boss-Kampfs (`BossFireballVolley`), die des Dungeons (`DungeonFireballShots`), die freigeschalteten Fähigkeiten (`UnlockedAbilities` mit `UnlockedAbilitiesDisplay`) und die Trefferanwendung (`DungeonHitApplier` mit `HitNumberDisplay`). Im Spiel ändert sich nichts; die Szenen zeigen nur noch an. Ein Test vergleicht die Configs der Simulation mit denen der Szenen (Arena, Feuerball, Figur, Bosse, Dungeon-Welt).
- **Ausweichen (PRD 2.2, Daniel 18.11.: „Ausweichen kann man immer alles, aber wahrscheinlich sind so ca. 65–75 %“):** Boss-Zustände und Gegner melden jeden Treffer mit seiner Mechanik (`CombatMechanic.Kind`) an einen `PlayerHitFilter`; im Spiel ist er `null`. Die Simulation würfelt mit `DodgeHitFilter` je Treffer die Ausweich-Chance der Mechanik, Startwert 70 % für jede (`simulation_assumptions.tres`). Schadens-Checks (Flächenzauber des Deathknight, Ende der Seelenernte, Berserker) sind keine Mechanik, ihnen weicht niemand aus. Blink setzt die Figur nur gegen Feuerwand und Knochengefängnis ein (löst Blinkfeuer aus), allen anderen Treffern weicht sie zu Fuß aus.
- **Die Figur im Boss-Kampf:** steht an ihrem Start, feuert, sobald sie darf, und hält auf bewegte Ziele vor (die Geschwindigkeit misst die Simulation von Schritt zu Schritt). Beim Seelenhirten zielt sie erst auf die Anker, dann auf Seelen und Schildträger, sonst auf den Boss. Talente wirken im Boss-Kampf nicht (Entscheidung vom 14.11.), Schlüsselknoten schon.
- **Die Figur im Dungeon (Daniel 19.11.: Karten „immer zufällig“):** steht, der Feuerball zielt und feuert von selbst wie im Spiel, jeder Treffer der Gegner (Schlag, Pfeil, Strahl, Todesexplosion) wird mit seiner Ausweich-Chance gewürfelt, ein ausgewichener Strahl bringt keinen Geisterbrand. Jeder EXP-Orb wird eingesammelt, sobald er fällt; beim Level-up wählt sie eine zufällige Karte ohne Neu-Würfeln. Kein Blink, keine Beute, kein Endlos-Modus.
- **Läufe (Daniel 18./19.11.):** 500 je Boss-Zelle, 20 je Dungeon-Zelle, Zeitschritt 50 ms, Zeitlimit 10 Minuten. Rechenzeit gemessen: ein Boss-Kampf 50–170 ms, ein Krypta-Lauf 0,1–2 s (die Figuren sterben früh, siehe unten). Das Fenster rechnet auf allen Kernen (`WorkerThreadPool`, ein Durchlauf je Aufgabe, Seed = Nummer des Durchlaufs, also unabhängig von der Reihenfolge); 640 Läufe (10 je Boss-Zelle, 2 je Dungeon-Zelle) brauchten 36–45 s.
- **Referenzfiguren (Daniel 19.11.: „Freigabe erstmal“, „Normales Gear ist Kupfer, mittleres Gear ist derzeit das Warlock-Gear, echtes Endgame gibt es noch nicht“, „Kunstwerke erstmal weglassen“):** Frisch → „Kein Gear“, Kupfer-Set → „Normales Gear“ (14 Punkte: Inferno 10, Glut 4), „Viel gegrindet“ bleibt (28), Warlock-Set → „Mittleres Gear“ (35 Punkte: Inferno 12, Glut 8, Wucht 5, Erneuerung 3, Fokus 3 mit Schnellzauber, Leben 2, Raub 1, Seele 1), Endgame → „Endgear“ (50, Budget-Figur; `budget_reference_name` mitgezogen). Ausrüstung und Talente wie vorher. Kunstwerke tragen die Figuren nicht: Ihre Wirkung im Kampf steckt noch in Nodes (`ArtworkActives`), die Simulation lässt sie aus.
- **Dev-Fenster (PRD 3):** Knopf „Balancing-Simulation“ im Debug-Panel neben Vorschau und Leiter (wie die anderen Dev-Werkzeuge, nicht als eigener Navigationspunkt). Tabelle Figuren × (Krypta 1–4, Warlock, Deathknight, Seelenhirte je 1–4), Zelle = Erfolgsquote in % in der Farbe der Bewertung (ab 90 % leicht, ab 60 % angemessen, ab 30 % schwer), bei Bossen dazu Median der Kampfdauer und des Restlebens bei Sieg, im Dungeon der Median der Zeit bis zur Niederlage; der Tooltip zeigt die ganze Auswertung samt Treffern und Ausweichen je Mechanik. „Alles berechnen“, „Zelle berechnen“ (oder Doppelklick), „Abbrechen“, Fortschrittsbalken. Ergebnisse bleiben bis zum Spielende. Texte und Farbstufen in `simulation_ui_config.tres`. Zuerst mit dem Skill `ui-ux-pro-max` geplant (Zahl immer neben der Farbe, sichtbarer Fortschritt, gesperrte Knöpfe während der Rechnung); im Bild geprüft, Spalten so breit wie ihr längster Text, die Tabelle scrollt waagerecht.
- **Erste Werte (10 Läufe je Boss-Zelle, nur Eindruck):** Warlock 1: Mittleres Gear 90 %, Endgear 100 %; Warlock 4 schafft niemand. Deathknight: alle Figuren gewinnen fast immer (er ist nur ein Schadens-Check). Seelenhirte 1: Mittleres Gear 50 %, Endgear 60 %, Stufe 4 niemand. Krypta: keine Figur übersteht auch nur Stufe 1, „Kein Gear“ stirbt nach etwa 10 s, Endgear nach 1–2 Minuten.
- **Für die Kalibrierung (Etappe 8, mit Daniel):** (1) Im Dungeon ist „stehen und ausweichen“ zu hart: Bis zu 16 Skelette schlagen gleichzeitig zu, ein Spieler läuft weg. Entweder eine einfache Laufbewegung (weg von der Menge, an den Wänden entlang) oder eine viel höhere Ausweich-Chance für Schläge. (2) Gegen den Warlock verfehlt die Figur 13–25-mal je Kampf, jeder Fehlschuss heilt ihn (auf Stufe 4 mit „Zäh“ doppelt). (3) Daniel hat Warlock und Seelenhirte auf Stufe 4 geschafft; die Simulation sagt 0 %. Die Ausweich-Chancen sind vermutlich zu niedrig. Messreihe mit 20 Läufen (alle Mechaniken gleich): Endgear gegen Warlock 4 bei 70/80/85/90 % Ausweichen 0/20/30/60 %, gegen Seelenhirte 4 0/5/15/35 %, Krypta 1 0/0/50/50 %. (4) Gegen den Seelenhirten 1 bleibt die Siegquote bei etwa 60 %, auch mit 100 % Ausweichen: Die Figur verliert die Seelenernte, sehr wahrscheinlich weil der immune Boss die Anker hinter ihm verdeckt und die stehende Figur nicht um ihn herumgeht.
- **Bewegung (Etappe 8, Daniel 19.11.: „ja, die Figur soll sich bewegen“):** `SimulatedMovement`. Im Dungeon läuft die Figur von Gegnern näher als 300 px weg (je näher, desto stärker), zieht dabei zur Mitte (an der Wand so stark wie die Flucht) und läuft an der Wand entlang, wenn sich beides aufhebt; Werte in den Annahmen (`kite_threat_radius_px`, `kite_center_pull`). Im Boss-Kampf steht sie weiter, tritt aber von einem Ziel zurück, das näher als ihre Stabspitze ist (der Feuerball startet sonst dahinter), und geht seitlich um ein Ziel herum, das Treffer abwehrt und die Linie von der Stabspitze verdeckt; im Knochengefängnis bleibt sie im Käfig. Damit sind (1) und (4) oben behoben: Endgear verliert mit 100 % Ausweichen keine Seelenernte mehr (vorher 4 von 10), Kein Gear übersteht die Krypta etwa 85 s statt 10 s. Neue Werte (20 Läufe je Boss, 4 je Krypta-Stufe, also grob): bei 70 % Ausweichen Seelenhirte 1 Mittleres Gear 95 %, Endgear 100 %; Warlock 1 95/100 %; Warlock 4 und Seelenhirte 4 0 %; Krypta 1 Endgear 25 %. Bei 85 %: Krypta 1–4 Endgear 100 %, Mittleres Gear 75–100 %; Warlock 4 Endgear 10 %, Seelenhirte 4 Endgear 55 %; Normales Gear Warlock 1 40 %, Seelenhirte 1 80 %.
- **Regel (Etappe 9):** `LEITFADEN_Neuer_Boss.md` verlangt in beiden Checklisten, dass neue Mechaniken reine Domain-Klassen sind und ihre Treffer melden, und dass die Simulation nach jedem neuen Feature neu läuft. `test_simulation_rules.gd` wird rot, wenn ein Boss der Begegnungen keine Simulation hat.
- **Umbenannt:** `BossMechanic` → `CombatMechanic`, `BossRunResult` → `SimulationRunResult`, `BossSimulationSummary` → `SimulationSummary` (gelten jetzt auch für den Dungeon). In den Einträgen oben zur Härtung heißt die Figur „Endgame“ jetzt „Endgear“.
- **Kein CHANGELOG-Eintrag:** Die Simulation ist ein Dev-Werkzeug (nur Debug-Build), für Spieler ändert sich nichts; der CHANGELOG sind die Patchnotes im Spiel.

## Seelenhirte schwerer (Daniel 19.11.2026)

- **Anlass:** Daniel schafft Seelenhirte 1 mit zwei Ausrüstungsteilen und wenigen Punkten, Warlock 1 nicht. Die Simulation sieht es genauso. Seit Balancing-Leiter Etappe 10 wachsen seine Ziele nicht mehr mit der Ausrüstung (Anteil 0), sie sind aber für die Figur ohne Ausrüstung gebaut (Anker 8, Seele 8, Käfig 6, Schildträger 10 Leben).
- **Ziel (Daniel):** „Die Seelenhürde sollte eigentlich erst mit Endgame-Gear schaffbar sein, weil der Death Knight ja noch dazwischen kommt. Der Death Knight sollte mit Warlock-Gear und mittlerem Gear schaffbar sein und dann die Seelenhürde erst mit Endgame-Gear und mit Talenten und mehr Punkten im Passiv.“
- **Schaffbarkeit (Daniel: „Die Schaffbarkeitsregel schaffen wir ab. Bestimmte Bosse sollte man halt auch nur mit Gear schaffen, egal wie gut man spielt.“):** `SoulShepherdFeasibility` rechnet die Zeitfenster nicht mehr mit dem Schaden der Figur ohne Ausrüstung nach. Weg sind die Regeln für Opferseele, Seelen-Paar, Anker und Käfig-Freischießen, dazu `required_time_margin` und `PlayerBaseline.damage_per_second`. Die Prüfungen fürs Ausweichen und die Lage in der Arena bleiben (Seelenflut und Käfig per Blink, Grabfeld verlassbar, Anker heilen nicht zwischen zwei Schüssen, Anker in der Arena, Spawn-Punkt der Seele). Sie hängen nicht an der Ausrüstung.
- **Neue Werte (Daniel: „Mach mehr Leben … Ein Zeitfenster ist auch okay. Mehr Druck ist auch okay.“), nur `.tres`:** Boss 450 Leben (300), Anker 32 (8), Opferseele 20 (8) mit Tempo 100 (80), Käfig 15 (6), Schildträger 25 (10). Ernte 15 s und 20 s (24 s und 30 s), Anker heilen nach 2 s (3 s). Mehr Druck: Käfig schon in Phase 1 (alle 26, 22, 20 s statt –, 24, 22 s), Schildträger schon in Phase 1 (alle 40, 35, 30 s, höchstens 1, 1, 2), Grabfeld alle 6, 5, 4 s (7, 6, 5 s).
- **Mitwachsen bleibt 0 (Daniel: „können wir auch zum Teil einschalten“):** Es würde den Abstand zwischen Mittlerem Gear und Endgear verkleinern, den Daniels Ziel braucht. Die Figuren liegen nah beieinander: Schaden ×3,3 (Mittleres Gear) und ×3,9 (Endgear) gegenüber der Figur ohne Ausrüstung. Mit Anteil 0,2 bräuchte Mittleres Gear je Ziel nur noch 9 % länger als Endgear statt 17 %.
- **Kalibriert mit der Simulation (20 Läufe je Zelle), Anker 24, 32 und 40 verglichen, 32 gewählt.** Seelenhirte 1 bei 70 % Ausweichen: Mittleres Gear 0 %, Endgear 55 %. Bei 85 %: Mittleres Gear 10 %, Endgear 100 %. Normales Gear und Viel gegrindet 0 %. Ab Stufe 2 (Gepanzert, +40 % Leben der Ziele) schafft ihn keine Figur mehr, auch Endgear nicht (vorher bei 85 % 100 %). Zum Vergleich: Deathknight 1 gewinnen Normales Gear bis Endgear in 100 % der Läufe (Kein Gear nicht gemessen).
- **Tests:** `SoulShepherdFixture.gameplay_config()` behält für die Mechanik-Tests die Zahlen des PRD (`_keep_prd_values`, wie der Anteil 0,7 seit dem 14.11.). Die echten Werte prüfen `test_soul_shepherd_gameplay_config` und `test_soul_shepherd_cage_and_bearer_config` direkt an der `.tres`.
- **Zielstärke (Daniel: „Anpassen“):** `base_recommended_power` des Seelenhirten 420 statt 320, die Stärke der Referenzfigur Endgear. Seelenhirte 1 ist damit für Endgear „angemessen“ und für Mittleres Gear (335) „sehr schwer“. Die Stufen 2–4 bleiben vorerst, wie sie sind (Daniel: „Wir haben noch kein Deathknight-Gear“).

## Deathknight, zweiter Boss (PRD_Boss2_Deathknight, 19.11.2026)

- **Auftrag (Daniel):** „Setze die Fähigkeiten erstmal alle um. Auch die Ausrüstung. ca. 8 Items. … vielleicht hat das Deathknight Gear 5 Werte auf der Ausrüstung. Das Sprite liefere ich später nach.“ Stärke der Ausrüstung (Rückfrage nach CLAUDE.md 13): „Wie Leitfaden“. Das DK-Set ohne Verbesserung bringt die Figur auf etwa 420 (Zielstärke Seelenhirte), „Endgear“ wird danach das voll verbesserte DK-Set. Den PRD-Entwurf mit Startwerten hat Claude Code geschrieben; die Werte stellt Etappe 6 mit der Simulation ein.
- **Etappe 1, Gerüst:** `DeathknightState` hat jetzt Phase (75 %, 50 %, einseitig über `BossPhase`) und Bewegung. `BossMover.tick_toward_player` fährt auf die Figur zu (gleiche Beschleunigung und Ränder wie `tick`, neuer Modus `CHASING`); die Figur schiebt ihn wie beim Wandern auf Abstand, Kontaktschaden kommt aus der gemeinsamen Regel der Arena. `advance` bekommt Figur und Arena, wie beim Warlock; Zufall braucht der Deathknight nicht. Die Tests von Leben, Schild und Zauber lassen ihn über `DeathknightFixture.make_still` stillstehen (Tempo 0,0001), so bleiben ihre Rechnungen gültig.
- **Etappe 2, Sturmangriff:** `DeathknightCharge` (Zustände `IDLE`, `WINDUP`, `DASHING`, `RECOVERY`) mit `DeathknightChargeConfig`. Die Richtung steht beim Beginn der Warnung fest; das Ende liegt nach `max_distance` oder dort, wo die Mitte des Bosses den Rand der Bewegung erreicht (Radius plus `edge_margin`). Getroffen wird, wenn der Weg eines Schritts (nicht nur sein Ende) die Figur berührt, so trifft auch ein langer Schritt; einmal je Sturm. Im Sturm schiebt die Figur den Boss nicht weg, die Berührung der Arena kann zusätzlich treffen. Die Pause (`cooldown_s`) zählt ab dem Ende der Erholung. Neue Mechanik `CombatMechanic.Kind.DK_CHARGE` (ans Ende gehängt, die Namen in `SimulationUiConfig` folgen der Reihenfolge) mit Ausweich-Chance 0,7. Der Warnstreifen ist `DeathknightChargeView`, im Code unter den Körper gehängt, damit die `.tscn` unverändert bleibt.
- **Etappe 3, Todesgriff:** `DeathGripAbility` (Zustände `IDLE`, `AIMING`, `FLYING`, `BOUND`) mit `DeathGripConfig`. Die Ziellinie folgt der Figur, die Kette fliegt geradeaus; getroffen wird wie beim Sturm über den Weg eines Schritts. Die Fessel ist eine `PlayerConstraint` um die Figur (Radius der Figur plus `hold_slack` 4), über `BossCharacter.get_player_constraint` wie beim Knochengefängnis; die Arena ändert sich nicht. Blink zerreißt sie, weil die Arena wer draußen steht nicht zurückholt. Der Todesstoß schlägt am Ende immer an der Stelle ein und trifft nur, wer noch darin steht. Zwei Mechaniken: `DEATH_GRIP` (Kette) und `DEATH_STRIKE` (Todesstoß, `is_averted_by_blink` wie Feuerwand und Käfig). Damit eine in der Simulation ausgewichene Kette nicht fesselt, wendet die Fähigkeit den Filter selbst an; `chain_damage` muss deshalb größer als 0 sein. Sturm und Griff laufen nie zugleich: Ein fälliger wartet (`may_start`), bis der andere vorbei ist. Ziellinie, Kette, Ring und Fläche zeichnet `DeathGripView`.
- **Etappe 4, Frostnova und Ausweich-Prüfung:** `FrostNovaAbility` mit `FrostNovaConfig`: Der Kreis bleibt, wo der Boss beim Beginn der Warnung stand; getroffen wird, wer ihn beim Einfrieren berührt. Neue Mechanik `FROST_NOVA`. Alle drei Fähigkeiten schließen sich gegenseitig aus (`may_start`), in der Reihenfolge Sturm, Griff, Nova. `DeathknightFeasibility` prüft wie beim Seelenhirten nur das Ausweichen mit der Figur ohne Ausrüstung: zur Seite aus dem Streifen ((Radius des Bosses + Figur) / Warnung < Tempo), per Blink aus dem Todesstoß (Sprungweite > Radius + Figur), aus dem Kreis der Nova ((Radius + Figur) / Warnung < Tempo). Die Arena meldet einen Verstoß beim Kampfstart (`BOSS_NOT_FEASIBLE`).
- **Etappe 5, Regeln-Fenster und Ansagen (Regel 12):** `DeathknightInfoBuilder` mit `DeathknightInfoUiConfig` nach dem Muster des Warlock. Seite „Angriffe“ (`BOSS_ATTACKS`): Verfolgen, Sturmangriff, Todesgriff, Frostnova, je mit „Verfügbar: …“. Seite „Phasen“ (`BOSS_STAGES`, er hat keine Wut): die drei Phasen mit ihren Fähigkeiten, Schild und Flächenzauber, Heilung bei Fehlschuss. Ausgeschaltete Fähigkeiten erscheinen nicht. Der Knopf „Boss-Regeln“ im Pausenmenü kommt damit von selbst (`build_rules_info`). Ansagen: „Die Kette“ und „Der Winter“ beim Wechsel der Phase, nur die erreichte, wenn ein großer Treffer eine überspringt. Für jede Fähigkeit eine Ansage wäre bei einem Sturm alle 9 s zu viel; ihre Warnungen sind auf dem Boden zu sehen.
- **Etappe 6, Kalibrieren (Simulation, 20 Läufe je Zelle):** Der Kampf entscheidet sich am Schild: Wer es nicht vor dem Ende des Zaubers bricht, stirbt. Verglichen: 100/50/30 s (bisher), 300/100/25 s, 400/120/25 s, 500/150/25 s (Leben/Schild/Zauber). Bisher gewann jede Figur. Mit Schild 120 und 25 s Zauber schaffen Normales Gear (Schaden ×2,0) und Viel gegrindet (×2,2) das Schild nie, Mittleres Gear (×3,3) immer. Gewählt 350 Leben, damit der Kampf mit Mittlerem Gear in der Spanne des Leitfadens bleibt (118 s statt 125 s). Ergebnis bei 70 % / 85 % Ausweichen: Normales Gear und Viel gegrindet 0 % auf allen Stufen; Mittleres Gear Stufe 1 100 % / 100 %, Stufe 2 95 % / 100 %, Stufe 3 85 % / 95 %, Stufe 4 55 % / 90 %; Endgear überall 100 % (Stufe 1 in 93 s). Die Fähigkeiten treffen Mittleres Gear selten tödlich (Restleben im Mittel 80 % und mehr). Zielstärke Stufe 1: 335 statt 220 (= Mittleres Gear, „angemessen“; Normales Gear 189 „sehr schwer“). Die Tests der Szene rechnen weiter mit 100 Leben, Schild 50 und 30 s (`DeathknightFixture.keep_first_values`), die echten Werte prüft `test_deathknight_config`.
- **Etappe 7, Beute (Daniel: „ca. 8 Items … 5 Werte“, Stärke „wie Leitfaden“):** Acht `GridEquipmentItemDef` `deathknight_*` (Todesritter-Helm, -Harnisch, -Beinschienen, -Schulterplatten, -Panzerhandschuhe, -Stiefel, -Amulett, -Siegelring) auf den Plätzen, mit den Formen und Symbolen des Warlock-Sets, je fünf Werte mit dem Schwerpunkt des Warlock-Teils auf dem Platz. Beutetabelle `deathknight_loot.tres` wie beim Warlock (zwei Teile zur Wahl, Dropchancen 3 bis 18), Verbesserung je 3 Schritte zu +5 % für 3/6/9 Eisenbarren (Warlock 2/4/6 bis 3/6/9). Startwerte etwa 1,4-mal das Warlock-Teil, dann alle mit 0,88 skaliert, damit die neue Referenzfigur „Deathknight-Gear“ (DK-Set auf Stufe 1, Passivbaum und Talente wie „Mittleres Gear“) genau 420 erreicht, die Zielstärke des Seelenhirten. „Endgear“ trägt jetzt das DK-Set mit Qualität 3 und Stufe 3: Stärke 548 statt 420. Das Budget (60/20/15) hält, `test_power_budget` ist grün. Die Item-Farben brauchen keinen Eintrag in `item_icon_config.tres` (auch die Warlock-Teile stehen dort nicht).
- **Simulation nach Etappe 7 (20 Läufe, 70 % / 85 % Ausweichen):** Seelenhirte Stufe 1: Mittleres Gear 0 % / 10 %, Deathknight-Gear 85 % / 100 %, Endgear 100 %; Stufe 2 bis 4 schafft weiter keine Figur, auch Endgear (548) nicht. Deathknight: Mittleres Gear Stufe 1 bis 4 100 bis 55 % / 100 bis 90 %, Deathknight-Gear und Endgear fast immer. Offen für Daniel: Sollen Seelenhirte 2 bis 4 mit dem DK-Set erreichbar werden (er hat „Gepanzert“ ab Stufe 2, das die Ernte-Anker mit wachsen lässt)?
- **Etappe 8, Sprite (Daniel: „Benutz die Sprites“, Black Knight_C in `assets/boss/deathknight/`):** `DeathknightLook` mit zehn Clips, `DeathknightBody` ist jetzt ein `AnimatedSprite2D` (Skalierung 5, Anker (50, 47) wie beim Schildträger Black Knight_B, gespiegelt nach Blickrichtung). Welcher Clip gilt, entscheidet `DeathknightAnimation` in der Domain: Tod, dann Frostnova (Attack03 ohne Strahl, 13 Bilder über die 1,4 s Warnung), Todesgriff (Attack01: Ausholen beim Zielen, Schlag beim Wurf, dessen Pose er hält, solange die Kette zieht), Sturmangriff (Attack02: Ausholen, Bild 5 als Stoß im Sturm, Schwung in der Erholung), sonst Walk oder Idle. Er schaut zur Figur, im Sturm in Sturmrichtung. Treffer spielen Hurt nur beim Stehen oder Laufen, der Tod spielt Death und der Ritter bleibt liegen (vorher verschwand der Kreis). Die Werte des Kreises (`body_radius`, `body_color`, `outline_color`, `outline_width`) sind entfernt. Sichtprüfung mit Bildschirmfotos der Arena: Größe passt, Sturm und Treffer sind zu sehen. Das Sheet `Beam` und `Attack03` mit Strahl sind noch ungenutzt.

### Nach Daniels Probelauf (19.11.2026): „an sich cool, aber noch ein bisschen zu einfach“

- **Etappe 9, Todesgriff neu (Daniel: „eine garantierte Kette … langsam zum Boss gezogen und wenn man da ankommt, stirbt man. Man muss entweder rausblinken oder die Kette entsprechend zerstören.“):** Keine fliegende Kette mehr: Nach dem Zielen (0,8 s) hängt sie sofort. Die Fessel ist ein Kreis (Radius der Figur plus 6), dessen Mitte mit 110 je Sekunde zum Boss wandert; die Arena nimmt die Figur darin mit, weil sie wer vor dem Schritt im Kreis stand, wieder hineinholt (das geht, solange der Zug je Frame kleiner ist als der Radius der Figur). Berührt sie den Boss, ist es tödlich (`LETHAL_DAMAGE`, unendlich, kein Filter). Auswege: Blink (wer draußen steht, ist frei) oder das Kettenglied zerschießen, ein neues Ziel `CombatTarget.Kind.CHAIN` in der Mitte zwischen Boss und Figur mit 40 Leben (mal Faktor der Stufe), eigene Nummer je Kette ab 1. Da es zwischen Figur und Boss hängt, trifft ein Schuss auf den Boss zuerst das Glied. Der Todesstoß und `DEATH_STRIKE` sind weg. `DEATH_GRIP` ist jetzt per Blink abwendbar; in der Simulation würfelt der Filter beim Anlegen, ob die Figur hinausblinkt, sonst zielt sie auf das Glied. Beim Ziehen hält der Ritter die Pose des Wurfs. Die Ausweich-Prüfung prüft den Griff nicht mehr (man weicht ihm nicht aus, man entkommt).
- **Etappe 10, Winter neu (Daniel: „80–85 % des Bildschirms sollen weiß eingedeckt werden und es soll nur ein kleiner Kreis auf der Karte noch frei sein … 30–40 % des Lebens … 5 Sekunden“):** `FrostNovaAbility` wählt beim Beginn einen freien Kreis an einer zufälligen Stelle, ganz in der Arena; sein Radius folgt aus `frozen_share` 0,85 (Arena 1800 × 1013: 295). Nach 5 s Warnung verliert, wessen Mitte nicht im Kreis ist, 35 % seines vollen Lebens (`damage_percent_of_max_hp`; die Stufe wirkt wie auf jeden Schaden). Dafür bekommt der Deathknight den Zufall (`advance(…, rng)`, die Szene würfelt in `_ready`, die Arena setzt ihren `boss_rng`, die Simulation gibt ihren) und das volle Leben der Figur beim Kampfstart (`set_player_profile`, in der Simulation aus dem Profil wie beim Seelenhirten). Die Fläche zeichnet `FrostNovaView` aus waagerechten Streifen links und rechts des Kreises, weil Godot kein Polygon mit Loch zeichnet. Der Clip des Ritters ist auf die 5 s gestreckt. Die Ausweich-Prüfung rechnet den längsten Weg in den Kreis (Kreis in einer Ecke, Figur in der anderen: 1372 in 5 s, nötig 274 je Sekunde bei Tempo 400). Offen: Der Kreis kann auch dort liegen, wo die Figur gerade steht (Daniel: „Das soll random sein“). `DeathknightBoss.get_area_cast()` ist entfernt (die Szene hatte sonst mehr als 20 öffentliche Funktionen); Tests nehmen `get_state().get_area_cast()`.
- **Etappe 11, Sturm-Serie (Daniel: „ab 40 % oder 30 % … dass der Sturmangriff 2, 3, 4 Mal hintereinander kommt … und wird auch immer schneller dabei“):** Unter 30 % Leben (`enrage_hp_ratio`; von Daniels zwei Werten den späteren, damit sie wirklich „kurz vorm Ende“ kommt) beginnt jeder fällige Sturm eine Serie von 2 bis 4 Stürmen (Länge über den Zufall des Bosses). Zwischen zwei Stürmen steht er 0,25 s, der nächste zielt neu auf die Figur und warnt 0,5 s; das Tempo wächst je Sturm um 20 % des Grundtempos (1100, 1320, 1540, 1760). Nach dem letzten steht er wie sonst 0,8 s, dann beginnt die Pause. Das Regeln-Fenster nennt die Serie im Abschnitt des Sturms.
- **Etappe 12, Kalibrieren nach dem Umbau:** Die Simulation zeigte zuerst Mittleres Gear Stufe 1 nur 20 % / 45 % (70 % / 85 % Ausweichen), Endgear 30 % / 70 %. Ursache: Der Deathknight läuft der Figur nach und steht oft neben ihr; hängt die Kette dann, war sie sofort am Ziel. Neu ist `min_pull_s` 3 s: Steht die Figur nah, zieht die Kette langsamer, tödlich frühestens nach 3 s. Das reichte allein nicht: Misslingt in der Simulation das Hinausblinken, muss die Figur das Glied zerschießen, und 40 Leben in 3 s schafft kaum eine Figur. Verglichen (Glied / Mindest-Zug): 20 / 3 s, 20 / 4 s, 30 / 4 s.
- **Etappe 12b, Werte:** Glied 20 Leben (statt 40), Mindest-Zug 3 s. Simulation Stufe 1 (70 % / 85 % Ausweichen): Normales Gear und Viel gegrindet 0 %, Mittleres Gear 70 % / 90 %, Deathknight-Gear 85 % / 95 %, Endgear 100 %; Stufe 4: Mittleres Gear 5 %, Deathknight-Gear 5 % / 30 %, Endgear 15 % / 50 %. Mit 20 / 4 s gewänne Mittleres Gear Stufe 1 immer (zu leicht nach Daniels Probelauf), mit 30 / 4 s nur 40 % / 60 %. Die Kette ist in der Simulation der häufigste Tod: Sie würfelt das Hinausblinken mit der Ausweich-Chance; im Spiel ist Blink meist bereit.
- **Etappe 13a, das Eis bleibt liegen (Daniel 19.11.2026: der Winter „noch zu einfach“, „lass dann in den Kreis vom Bildschirmrand Frostblitze reinfliegen“; abgestimmt: Eis nach dem Einfrieren, 92 % gefroren, etwa 6 Blitze zu je 10 %):** Nach dem Einfrieren liegt das Eis `hold_s` 4 s, der Boss steht weiter. Wer den Kreis in dieser Zeit verlässt, verliert den Anteil noch einmal, bei jedem Verlassen (von drinnen nach draußen); wer beim Einfrieren draußen stand und draußen bleibt, zahlt nicht weiter. Die Pause zählt ab dem Ende des Eises.
- **Etappe 13b, Wert:** 92 % der Arena frieren (statt 85 %), der freie Kreis hat in der Standard-Arena Radius 215 statt 295. Der längste Weg hinein braucht ohne Ausrüstung 3,9 s von 5 s. Der Test der Ausweich-Prüfung hält 85 % fest, damit seine Grenzwerte gelten.
- **Etappe 14, Frostblitze:** Neue Domain-Klasse `FrostBoltBarrage`, sie gehört der Frostnova. Solange das Eis liegt, fliegen `bolt_count` 6 Blitze los (erster 0,3 s nach dem Einfrieren, dann alle 0,6 s, Tempo 800, Radius 14), jeder von einer zufälligen Stelle am Rand gerade auf die Stelle der Figur beim Abflug; ist der Startpunkt näher als 400, wird er an der Arena-Mitte gespiegelt (dann ist er mindestens kürzere Seite − 400 weg). Treffer über den Weg des Schritts (kein Durchtunneln bei 50 ms in der Simulation), 10 % des vollen Lebens. Die Daten eines Blitzes sind `ArcaneOrb` (Nummer, Ort, Geschwindigkeit), keine neue Klasse. Im Frame, in dem das Eis beginnt, läuft die Uhr der Blitze noch nicht. Die Frostnova filtert ihren Schaden jetzt selbst (Eis `FROST_NOVA`, Blitze `FROST_BOLT`, neu in `CombatMechanic` mit Ausweich-Chance 0,7 und Namen „Frostblitz“). Die Ausweich-Prüfung rechnet (Figur + Blitz) / (Mindestabstand / Tempo) < Lauftempo und Mindestabstand ≤ halbe kürzere Arena-Seite. Gezeichnet als Kreis mit Schweif in `FrostNovaView` (kein Sprite).
- **Etappe 15, Kalibrieren:** Simulation nach Etappe 13 und 14 (20 Läufe je Zelle, 70 % / 85 % Ausweichen), Stufe 1: Normales Gear und Viel gegrindet 0 %, Mittleres Gear 60 % / 85 % (vorher 70 % / 90 %), Deathknight-Gear 90 % / 95 %, Endgear 100 %; Stufe 4: Mittleres Gear 0 % / 15 %, Deathknight-Gear 20 % / 55 %, Endgear 10 % / 30 %. Das Ziel (Mittleres Gear schafft Stufe 1, Normales nicht) hält, also keine Werte geändert. Die Simulation bildet den Winter nur grob ab: Sie würfelt Einfrieren und Blitze mit der Ausweich-Chance, das Verlassen des Kreises im Eis kommt bei ihr nicht vor. Im Spiel ist der Winter darum vermutlich härter, als die Zahlen zeigen.
- **Nachtrag 21.11.2026, Todesgriff überarbeitet (Daniels Wunsch):** „Sobald die [Kette] an einem dran ist, soll pro Sekunde Damage machen … im Enraged 2 oder 3 Ketten mich festhalten an Ort und Stelle und dann soll der Boss chargen.“ Antworten auf die Rückfragen: Zug und Tod bei Ankunft bleiben, dazu 10 Schaden je Sekunde; in der Wut halten Ketten mit je eigenem Glied, ein Blink zerreißt nur eine; die Fessel ersetzt den Griff in der Wut (Schwelle `enrage_hp_ratio` des Sturms, 30 %), die Sturm-Serien bleiben, der Sturm macht seine 35. Umsetzung: `GripChain` je Kette, neuer Zustand `ROOTED` in `DeathGripAbility`; der Schaden kommt in Takten (`damage_tick_s` 0,5), damit nicht jedes Bild ein Treffer ist (Ton, Funkenschild). Die Ketten hängen 150 weit im Boden, die erste vom Boss weg, die übrigen gleichmäßig; der Rand der Arena kürzt sie. Startwerte von Claude Code, zum Nachjustieren: 2–3 Ketten, Glied 8 Leben (Stufe wirkt), Warnung des Sturms 2,5 s. Der Sturm startet über `DeathknightCharge.start_forced`; ist er vorbei, lässt `DeathknightState` die Ketten los, wer vorher alle Glieder zerschießt, kann ausweichen. Blink in der Fessel: `BossCharacter.catch_blink` (Vorlage, der Boss überschreibt `_catch_blink`, weil `DeathknightBoss` und `DeathknightState` schon je 20 öffentliche Methoden haben); die Arena bewegt die Figur dann nicht, die Abklingzeit läuft, die schwächste Kette wird über `take_damage_on` zerstört. Simulation: Die Fessel fragt keinen Filter (einem Blink entkommt man ihr nicht), die simulierte Figur schießt auf die Glieder; wer gefesselt ist, bekommt den Sturm ohne Filter. Die Ausweich-Prüfung prüft die Fessel nicht (der Sturm danach ist geprüft).

## Magnet im Dungeon (PRD_Magnet_Pickup, 19.11.2026)

- **Etappe 1, Logik:** `MagnetPickupConfig` (Sub-Resource `magnet` der `DungeonConfig`; ob der Rand `edge_margin_px` Platz in der Welt lässt, prüft die `DungeonConfig`, denn nur sie kennt die Welt). `MagnetSpawnTimer` rechnet die Zeitpunkte aus ihrer Nummer (erster + n × Abstand), nicht aufaddiert; ein Schritt über mehrere Zeitpunkte bringt einen Magnet, liegt schon die Höchstzahl, verfällt der Zeitpunkt. `MagnetSpawnPoint` wie `MeteorSpawnPosition`: immer 20 Versuche vorgewürfelt (40 Würfe, erst x, dann y), Kern `pick_from_rolls`; das Versuchsbudget ist wie dort eine Konstante (Algorithmus-Wert), kein Config-Feld. `MagnetField` mit `DungeonMagnet` (Nummer, `LootPickup`, Alter). `LootPickup.force_magnet(speed_factor)` setzt auch aus dem Pop-Sprung sofort auf Zug (ab dem Bild, aus dem Stand) und multipliziert Beschleunigung und Höchsttempo; `ExpOrbField` und `ItemDropField` haben `pull_all` (alles) und `pull_landed` (nur Gelandetes).
- **Bewusst anders als im PRD:** (1) Welche Beute angezogen wird und die Nachwirkung (`pull_duration_s`) entscheidet `MagnetField.advance` in der Domain (Regel 5), nicht die Welt: Es bekommt Orbs und Drops als Parameter, ruft im Frame des Aufhebens `pull_all` und danach bis zum Ablauf `pull_landed` („direkt nach dem Pop“). Die Welt ruft in Etappe 2 nur `advance` vor Orbs und Drops und zeigt die Rückmeldung, wenn es einen aufgehobenen Magnet meldet. (2) `pulls_chests` gibt es noch nicht, weil es noch keine Truhen gibt; Feld und Truhen-Parameter kommen mit `PRD_Beute_Fortschrittskette` 8.1a. (3) Die Werte der Darstellung (`texture`, `sprite_scale`, Leuchtkreis, Ring, Text) kommen mit der Darstellung in Etappe 2. (4) Ein Objekt, das schon zieht, behält bei `force_magnet` sein Tempo; nur der Faktor gilt ab dann. (5) Ein Magnet, der schon zur Figur zieht, läuft nicht mehr ab (`lifetime_s`).
- **Etappe 2, Szene:** Statt `magnet_view` ein Knoten `DungeonMagnets` (wie `DungeonFireball`), der Takt, Feld und Darstellung hält: `DungeonWorld` hatte 998 Zeilen und 20 öffentliche Funktionen (gdlint: höchstens 1000 und 20) und bekommt so netto nur eine Zeile dazu (jetzt 999). Die Welt ruft `advance` in `_collect_loot` vor Orbs und Drops, also nur im laufenden Lauf (nicht beim Tod, nicht in der Pause, im Endlos-Modus weiter); der Faktor von Magnetismus gilt für Orbs und Magnet. Der Spawnpunkt nimmt einen eigenen Zufall (Seed des Laufs + 2, wie die Elites mit + 1), damit der Magnet die Würfe der Gegner nicht verschiebt (Test). Bild 1,5-fach wie Items (z 2650, zwischen Items und Orbs); Leuchtkreis als Verlaufsbild (`GradientTexture2D`, additiv, z −400: unter den Gegnern, über Boden und Leichen), Puls als Sinus zwischen `glow_pulse_min_strength` 0,4 (neu, das PRD nennt nur die Periode) und 1; Ring `MagnetPulseRing` (gleichmäßig auf 1800 in 450 ms, verblasst, Breite 8 neu), z 3150; Text über `DungeonDamageNumbers.show_hint` an der Stelle der Zahlen der Figur. Ring und Puls laufen mit der Zeit des Laufs, wie die anderen Effekte. Fehlt das Bild, meldet `validate()` einen Fehler wie beim EXP-Orb (das PRD wollte eine Warnung; `validate()` kennt keine). Ohne Sound (Daniel, 20.11.2026): keine Sound-Felder. `MagnetField.trigger` ist die Wirkung ohne Magnet (Dev-Knopf). Die Info-Box nennt den Magnet unter Beute nach den EXP-Orbs, nur wenn er an ist. Eine Lauf-Statistik mit Zählern gibt es nicht (das Tab-Fenster zeigt Werte, das Ergebnis Dauer, Kills, Beute), deshalb kein „Magnete aufgehoben“. Bild geprüft mit einer Hilfsszene und `tools/screenshot.gd` (Magnet im Feld, Ring nach der Wirkung).

## Beute und Fortschrittskette (PRD_Beute_Fortschrittskette, 20.11.2026)

- **Umbau vorab (von Daniel erlaubt, 20.11.2026):** `DungeonRunLoot` (`RefCounted` mit `create`, wie `DungeonBlink`) hält Orbs, Item-Drops, Magnete und ihre Ansichten; die Welt meldet die Toten (`drop_from`) und lässt einsammeln (`collect`). Würfe in derselben Reihenfolge, Tests greifen über `get_loot()` zu. `DungeonWorld` 999 → 986 Zeilen, 20 → 19 öffentliche Funktionen; weitere Beute dockt am Helfer an. Der Name `DungeonLoot` war schon vergeben (Ablage der Beute am Laufende).
- **Entscheidungen (Daniel, 20.11.2026):** (1) Es gilt PRD 4.0, nicht 4.3, die Beschreibung von Etappe 1 und Abnahmekriterium 1: Die Gegner-Drops bleiben in `EnemyDef.drops`, `EnemyDrops` würfelt sie weiter, keine Migration in Krypta-Tabellen; die Info-Box liest sie wie bisher. Die Tabellen gelten nur für die neuen Quellen (Elite-Zusatz, Schatz-Goblin, Truhen, Boss-Material). (2) Einen `reward_multiplier` gibt es nicht. In den neuen Tabellen erhöht die Stufe keine Chance (der Zuschlag `drop_chance_bonus_points_per_tier` gilt nur für Gegner-Drops; sonst wären aus 3 % Eisen auf Stufe 3 schon 23 %); die Stufe wirkt dort nur über `min_tier`/`max_tier` (bei den Truhen später auch `gold_shift_per_tier`). Die Menge wächst nur mit `loot_multiplier` der Modifikatoren, mit der Rundung der Gegner-Drops (`EnemyDrops.scale_quantity`: der Rest als Chance; das PRD wollte aufrunden). Das Feld `scales_with_reward_multiplier` entfällt.
- **Etappe 1, bewusst anders als im PRD:** (1) `LootEntryDef` ist eine Unterklasse von `ItemDropDef` statt neuer Felder an `ItemDropDef`: Die Gegner-Drops kennen Stufen, Gewicht und Pech-Ausgleich nicht, ein Feld dort täte still nichts. Damit gelten die Chance in Prozent (0–100, nicht 0–1), `quantity_min`/`quantity_max` und die Würfel-Regeln von `EnemyDrops` (`is_dropped`, `pick_quantity`; `roll_fraction` ist dafür öffentlich). (2) Das Ergebnis ist `RolledItemDrop` (Item, Menge) statt eines neuen `LootResult`. `is_rare` kommt mit `LootFeedbackConfig` in Etappe 6, `LootGrant` und `DungeonLootConfig` mit den ersten Quellen in Etappe 2. (3) `pity_key` wirkt nur bei unabhängigen Einträgen (`validate` meldet ihn sonst); Gold-Truhe und Goblin-Spawn zählen ihre Versuche später direkt über `PityState`. Ein Eintrag außerhalb seiner Stufen zählt nicht als Versuch. (4) Garantie wie im Tooltip des PRD: nach `guarantee_after` Fehlversuchen ist der nächste sicher (60 → spätestens der 61. Elite). Die Meisterwerk-Garantie der Herstellung zählt anders (dort ist der n-te Versuch sicher). (5) Spielstand Schema 16: Die Zähler stehen in `meta_progression.loot_pity` statt als eigenes Feld, weil `SaveData` schon 20 öffentliche Funktionen hat (gdlint). Sie folgen damit den Reset-Regeln von Level und Passivbaum (`MetaProgressionResetConfig`). Zähler eines Schlüssels ohne Regel lädt der Spielstand; `PityState.create` lässt sie fallen, damit eine geänderte `pity_rules.tres` keinen Spielstand unlesbar macht. Ein Schlüssel ohne Regel beim Würfeln wird mit `LOOT_UNKNOWN_PITY_KEY` geloggt. (6) Würfe: garantiert einer, unabhängig immer zwei (auch bei Fehlschlag oder erzwungenem Treffer), je Zug der Auswahl zwei, bei einem Faktor mit Rest einer mehr je Treffer; Einträge außerhalb ihrer Stufen würfeln nicht, Gewicht 0 wird nie gezogen. Gewichtete Ziehung `LootRoller.pick_weighted_index` wie `BossLoot.pick_weighted_index`, aber über eine Gewichtsliste.
- **Etappe 2, bewusst anders als im PRD:** (1) Das Boss-Material hängt an der `BossEncounterConfig` (`material_loot`) statt an einer eigenen Tabelle je Boss neben der Item-Beute: Der Seelenhirte hat keine `BossLootTable`, jeder Boss aber eine Encounter-Config. Die Dateien heißen wie im PRD (`warlock_material_loot.tres` usw. unter `src/config/boss_loot/`). (2) `LootGrant` entfällt vorerst: Material ist die einzige Kategorie, die Gutschrift bleibt `GameState.collect_dungeon_loot` (Taschen, dann Lager, Überschuss verfällt), auch für das Boss-Material. Die eine Stelle für mehrere Kategorien kommt mit der zweiten Kategorie (Verbrauchsgüter). (3) Der Einmal-Hinweis erscheint in beiden Ergebnisfenstern (Dungeon und Boss), weil auch Bosse Eisenerz geben; der Merker steht in `meta_progression.first_iron_found` (Schema 17, wie die Zähler in Schema 16, weil `SaveData` an der gdlint-Grenze ist). Er ist eine Textzeile in der Theme-Variante `AccentLabel` (der Text sagt, worum es geht; `theme.tres` unverändert). (4) Der Elite-Zusatz würfelt mit eigenem Zufall (Seed des Laufs + 3), damit er die Würfe der Gegner-Drops nicht verschiebt; die Zusatz-Drops fallen wie Gegner-Drops ins Feld. Der Pech-Ausgleich des Laufs beginnt mit dem Spielstand und wird am Ende gebucht (auch nach Tod oder Aufgeben). (5) Das Material eines Sieges würfelt nach der Item-Auswahl mit demselben Zufall (`boss_loot_rng`), so bleibt die Auswahl je Seed, wie sie war; das Ziehen der Auswahl ist dafür aus `BossArena` nach `BossRunBooking.roll_loot_offer` gewandert (Arena 1000 → 988 Zeilen). Ohne Pech-Ausgleich und ohne Mengen-Faktor; die Boss-Stufe wirkt nur über `min_tier`/`max_tier`. (6) Die Beuteliste des Dungeon-Ergebnisses ist als `LootListView` (`src/ui/`) herausgelöst, damit das Boss-Ergebnis sein Material genauso zeigt (Texte und Größe in der `BossEncounterUiConfig`). (7) Regeln-Fenster: Die Beute-Seite der Dungeon-Regeln nennt den Elite-Bonus mit Chance, Menge, Stufe und Pech-Ausgleich auch auf Stufen, auf denen er noch nicht gilt. Auf Daniels Wunsch (20.11.2026) steht die Beute jedes Bosses vor dem Kampf im „i“ der Boss-Auswahl, nicht in den Regeln im Kampf (dort bleiben nur Mechaniken): `BossTierInfoBuilder` hängt die Seite „Beute“ an (neue Kategorie `BOSS_LOOT`, nach „Stärke und Stufen“). `BossLootInfoBuilder` zeigt die Item-Auswahl (Zahl der Teile und Qualität nach der Stufe), je Teil mit Chance über 0 einen Abschnitt mit seinen Werten auf dieser Stufe (Faktor der Qualität wie auf den Karten nach dem Sieg) und das Material (garantiert und mit Chance, nur Einträge dieser Stufe). Der Tooltip des „i“ zeigt nur die Seite der Stufe, die Beute steht im angehefteten Fenster. Die Formatierung eines Item-Werts steht dafür jetzt in `Stats.format_bonus` (Domain); `ItemStatList.format_bonus` ruft sie auf. Die Seite „Ausrüstung“ des Seelenhirten (Skalierung, Heilbremse, Faktoren) steht auf Daniels Antwort vom 20.11.2026 ebenfalls im „i“: `BossEncounterConfig` verweist dafür auf die Spielwerte und Texte des Seelenhirten (`soul_shepherd_gameplay`, `soul_shepherd_texts`), `BossTierInfoBuilder` hängt die Seite mit `SoulShepherdInfoBuilder.add_equipment` an; die Faktoren rechnet die Boss-Auswahl mit der aktuellen Ausrüstung (`PlayerCombatProfile.from_stats`, Basis-Abklingzeit aus `fireball_config.tres`). Die Kampf-Regeln haben nur noch Angriffe, Adds und Ziele, Phasen.
- **Etappe 3, Eisenteile, bewusst anders oder ergänzt:** (1) IDs `iron_helmet`, `iron_pauldrons`, `iron_gloves`, `iron_greaves`, `iron_boots`: Neben `iron_hat` ist auch `iron_shoulders` schon ein Kupferteil (Kupferschultern), deshalb heißen die Eisenschultern `iron_pauldrons`. (2) Werte Kupfer × 1,5, gerundet wie die Kupferwerte (Leben ganz, sonst zwei Nachkommastellen, halbe nach oben): Helm 8 Leben/0,08 Regeneration, Schultern 23/0,23, Handschuhe 75 Leben, Beinschienen 23 Leben/0,15 Regeneration/0,15 Angriffsschaden, Stiefel 0,23 Regeneration/75 Tempo. Farbe Stahlgrau. (3) Die Kupferrezepte haben kein Zusatzmaterial, „verdoppelt“ ergibt deshalb keins; die Eisenrezepte kosten nur Eisenbarren (Frage an Daniel, ob Eisen Glut/Knochen/Geisteressenz kosten soll). (4) Das PRD nennt keine Verbessern-Kosten; die Eisenteile spiegeln die Stufen ihres Kupferteils (+5/+10/+15 %, gleiche Barrenzahl, aber Eisenbarren). (5) Die Level-up-Meldung der Schmiede nennt neue Rezepte wie der Juwelier (`SmithingCraft._find_unlocked_names`). (6) Balancing (11.1): Mit den Passivknoten von „Normales Gear“ und Kupferschmuck hat ein volles Eisenset Stärke 235 (Kupferset 207), auf Verbessern-Stufe 3 259 (Kupfer 224); „Mittleres Gear“ (Warlock) hat 392. Der Anteil der Ausrüstung liegt mit 36–41 % unter dem Budget von 60 %; der Budget-Test misst weiter „Endgear“ und bleibt grün. (7) Schmiede-Level (11.3): bis Level 10 braucht man 5794 XP, bis 14 zusammen 11918 XP. Mit Kupferrezepten (beste Ausbeute: Kupferstiefel, 30 XP für 2 Barren) sind das bis Level 10 rund 194 Stiefel (387 Kupferbarren), bis 14 rund 398 (795 Barren); ab Level 10 helfen die Eisenrezepte (40–64 XP). Die Kurve ist unverändert, Daniel entscheidet, ob das realistisch ist.
- **Etappe 3, Nachtrag (Entscheidungen von Daniel vom 20.11.2026):** (1) Glutkohle droppt bei allen drei Gegnern mit 2 % (vorher 5 %) und ohne Stufen-Zuschlag: neuer Schalter `ItemDropDef.gets_tier_bonus` (Standard an), `EnemyDrops.get_chance_percent` und damit die Info-Box beachten ihn. (2) Eisen schmilzt wie Kupfer 10:1 (TheIdle: 1:1), die Glutkohle spart damit 3 Erz (10 → 7). Alle Eisenerz-Mengen dieses PRDs sind × 10: Elite-Bonus 10, Warlock 20–30, Deathknight 30–50, Seelenhirte 40–60; später Schatz-Goblin 20–40 und Truhen 10 / 10–20 / 20–40. Mithril schmilzt weiter 1:1 (der Test „Kohle spart nichts“ nutzt jetzt Mithril). (3) Drei Eisenteile haben drei Werte: Eisenhelm +1,5 % kritische Trefferchance, Eisenstiefel +3 % Abklingzeitverringerung, dazu die Eisenbeinschienen. Volles Eisenset (Passiv wie „Normales Gear“, Kupferschmuck): Stärke 241, auf Stufe 3 267, Ausrüstungsanteil 37–43 % (Budget 60 %). (4) Die XP-Kurve bleibt. (5) Fahrplan von Daniel: Kupfer-Krypta → Warlock schaltet Dungeon 2 frei (mehr Eisen) → mit Eisen-Ausrüstung den Warlock farmen und den Deathknight schaffen → Deathknight schaltet Dungeon 3 frei (Mithril) → Seelenhirte als letzter Boss. Drei Dungeons, drei Bosse; die Boss-Tore aus PRD 13 sind damit bestätigt.
- **Umbau 2 (von Daniel erlaubt, 20.11.2026):** `DungeonLevelUps` (`RefCounted` mit `create`, wie `DungeonRunLoot`) hält den Level-up-Ablauf der Welt: Angebot, Warten, Wahl, Neu würfeln, nur noch Legendäres, Dev-Gabe. Die Welt verbindet seine Signale (`offered`, `resumed`) und wendet die gewählte Option an. Damit war Platz für den Schatz-Goblin; `DungeonWorld` hat jetzt 943 Zeilen.
- **Etappe 4, Schatz-Goblin, bewusst anders oder ergänzt:** (1) Namen englisch wie überall im Code: `TreasureGoblinConfig` (Erscheinen, `src/config/dungeon/treasure_goblin.tres`), `TreasureGoblinDef` (Verhalten, eine Unterklasse von `EnemyDef` mit Archetyp `TREASURE`, `enemies/treasure_goblin.tres`, Tempo 330, Größe 48) und `TreasureGoblinSpriteDef` (Sprites und Optik). Statt einer eigenen `SchatzGoblinVisualConfig` stehen Spur, Glanz, Blitz und Funkenstoß im Sprite-Def; die Ansage nutzt das vorhandene Banner des HUD (Farbe und Dauer von dort), nur die drei Texte stehen in der `TreasureGoblinConfig`. Kein Shader und kein `use_shader`: Der Glanz ist ein pulsierender Verlaufskreis (`GlowTexture`, mit dem Magnet geteilt). (2) Leben = Leben des Skeletts derselben Stufe × 10 (PRD: × 25, Daniel fand das am 20.11.2026 zu viel; `hp_reference_enemy_id`, damit die Referenz einstellbar bleibt), EXP = EXP eines Elite-Skeletts × 3. (3) Eine Prüfung, die während eines lebenden Bosses oder einer Welle mit Ansage fällig wird, wartet bis danach; in der Level-up-Pause läuft die Zeit ohnehin nicht. Garantiert (erster Goblin ab dem 2. Lauf, oder nach 6 Läufen ohne ihn über den Pech-Ausgleich `schatz_goblin_spawn`) erscheint er bei der ersten Prüfung. Ein Versuch zählt nur, wenn der Goblin an ist, der Dungeon einen Jackpot hat und die Stufe reicht. (4) Er wird nicht über den Spawner gesetzt, sondern direkt in die Horde: keine Elite-Affixe, keine Modifikatoren, kein Teilen; er läuft durch andere Gegner (keine Separation) und zählt beim Tod als ein Kill. Er entsteht an der Ecke der Arena, die am weitesten von der Figur liegt, mit Zufall (`TreasureGoblinFlee`). (5) Höchstens 4 Spritzer (bei 20, 40, 60 und 80 % verlorenem Leben); der Rest ist der Jackpot. Jackpot und Spritzer würfeln mit dem Zufall des Elite-Zusatzes (Seed + 3), das Erscheinen mit eigenem Zufall (Seed + 4). (6) Jackpot ohne Truhe, bis es in Etappe 5 Truhen gibt: Kupferbarren 15–25 sicher, Glutkohle 3–6, Geisteressenz 2–4, Knochen 4–8 (je 60 %), Eisenerz 20–40 (50 %, × 10 wie alle Eisenmengen). Die Sounds (`goblin_spawn`, `goblin_escape`, `rare_drop`) kommen mit Etappe 6. (7) Spielstand Schema 18: `AccountStats` zählt die Läufe (`dungeon_run_count`, für „erster Goblin im 2. Lauf“) und `treasure_goblins` (gesehen, erlegt, entkommen). Im Profil sind das drei Kacheln wie die anderen Zahlen statt einer Zeile. (8) Regeln-Fenster: Abschnitt „Schatz-Goblin“ auf der Seite „Beute“, nur in einem Dungeon mit Jackpot (`TreasureGoblinInfoBuilder`): Chance je Lauf aus den Prüfungen bis zum geplanten Ende (Krypta: 8 Prüfungen, etwa 34 %), Pech-Ausgleich, Verhalten, Spritzer und Jackpot.
- **Etappe 5, Truhen, bewusst anders oder ergänzt:** (1) Mehrere Auswahl-Gruppen je Truhe (8.2): `DungeonLootConfig` hat je Stufe eine Liste von Tabellen (`bronze_chest_tables` usw.), jede mit eigener Auswahl und eigenem `pick_count`; Verbrauchsgüter und Relikte kommen später als weitere Tabelle dazu. Statt `Dictionary[StringName, LootTableDef]` drei feste Felder, damit keine Stufe vergessen werden kann; ein Dungeon hat nur Truhen, wenn alle drei Stufen Inhalt haben. (2) Die Goblin-Truhe (7.4, Silber, 15 % Gold) steht als `goblin_gold_chance` in `ChestConfig`, nicht als Eintrag der Jackpot-Tabelle (eine Truhe ist kein Item). Sie zählt für den Gold-Pech-Ausgleich mit (jede erschienene Truhe ist ein Versuch), aber nicht für die Grenze der Elite-Truhen. (3) Eigener Zufall für Truhen (Seed + 5); ein Elite würfelt die Truhe auch über der Grenze, damit die Würfe danach nicht davon abhängen. (4) `ChestConfig` (`src/config/loot/chests.tres`) hat `pickup` (`ChestPickupConfig`) und `reveal` (`ChestRevealConfig`) als Unter-Resources, dazu `enabled` (17.12: einzeln abschaltbar). Zusätzliche Werte: Blinken (`blink_slowest_s`, `blink_fastest_s`), Größe am Ende des Flugs, Lichtsäule (Breite, Höhe, Deckkraft), Wackeln in Schwüngen (`shake_swing_s`, `shake_angle_deg`), Aufspringen (`open_s`, `open_scale`), Symbolgröße im Inhalt. (5) Die Truhe im Feld nutzt `LootPickup` für Sprung und Schweben mit einem Aufnahmeradius, den die Figur nie erreicht (kein Magnet-Zug); eingesammelt wird über den Abstand zum Bild. Die Buchführung (eingesammelt, verloren, Elite-Truhen) steht in `ChestRunLog` in `DungeonRunLoot`, nicht in `DungeonRun`, weil `DungeonRun` an der gdlint-Grenze für öffentliche Funktionen ist; der Inhalt geht beim Einsammeln über `collect_loot` in die Beute des Laufs und wird damit wie bisher am Ende gebucht (8.4). (6) Der Magnet hat den Schalter `pulls_chests` (aus); an sammelt er beim Aufheben alle Truhen ein (ohne Zug). (7) Grafik: Das PRD nennt als Inhalt x 41–1222, y 152–1183, das ist ein fast durchsichtiger Schein um die Truhe. Die 64-px-Kopie ist auf die sichtbare Truhe zugeschnitten (64 × 59), Filter Nearest (scharf wie die Item-Symbole, Linear mit Mipmaps wirkte weich); das Ergebnisfenster zeigt das Original als `AtlasTexture`-Ausschnitt auf 128 px. Ohne Bild zeichnet `ChestFallbackShape` ein Rechteck mit Deckel in der Farbe der Stufe. (8) Ergebnisfenster (8.3, 9): Der Inhalt erscheint unter jeder Truhe (kleinere Symbole), statt in die Beuteliste zu fliegen; die Beuteliste zeigt wie bisher die ganze Beute samt Truhen. Klick oder `ui_accept` (Leertaste, Enter) öffnet alle sofort und wird dabei verbraucht, damit kein Knopf mitgedrückt wird. „Truhen: 2 eingesammelt, 1 verloren“ steht über den Truhen, „Schatz-Goblin erlegt/entkommen“ bei den Zahlen. Noch nicht: seltene Inhalte blitzen und Sounds (Etappe 6), Quellen-Symbole und Sortierung nach Seltenheit in der Beuteliste (braucht `is_rare` aus Etappe 6), der Meilenstein-Balken (`PRD_Account_Meilensteine` gibt es nicht).
- **Etappe 6, Sound und Feedback, bewusst anders oder ergänzt:** (1) Keine `AudioStream`-Felder in der `LootFeedbackConfig`: Die Klänge sind Ereignisse des Sound-Systems (`SoundEvent.Id` am Ende ergänzt: `GOBLIN_SPAWN`, `GOBLIN_ESCAPE`, `CHEST_DROP`, `CHEST_COLLECT`, `CHEST_OPEN`, `RARE_DROP`) mit Dateien in `audio_config.tres`, wie jeder Klang im Projekt (Kanal, Stimmen-Begrenzung, Lautstärkeregler); ein Ereignis ohne Datei bleibt still. `UpgradePoolConfig.legendary_sound` gibt es nicht; das vorhandene Ereignis `LEGENDARY_CARD` hat jetzt dieselbe Datei wie `RARE_DROP`. (2) Dateien vorläufig aus `SoundEffekte/_Auswahl_Spiel_Godot` nach Namen gewählt (Daniel hört sie sich an): Goblin erscheint `magier_gegner_schmerz` (Stimme, zum Spotten), entkommt `feuerball_whoosh` (auf 1,2 s gekürzt), Truhe fällt `ui_pop`, eingesammelt `ui_muenzen`, öffnet `ui_inventar_oeffnen`, seltene Beute und legendäre Karte `crafting_fertig_magie` (auf 2 s gekürzt). (3) Selten (`RolledItemDrop.is_rare`) setzt `LootRoller` nur für unabhängige Einträge unter der Schwelle oder mit `pity_key`; sichere Einträge und die Auswahl sind nie selten, und die Drops der Gegner (`EnemyDrops`, keine Tabellen, PRD 4.0) auch nicht, sonst würde jede Glutkohle (2 %) blitzen. Mit den Startwerten ist damit selten: Eisenerz vom Elite-Zusatz (3 % mit Pech-Ausgleich) und aus der Bronze-Truhe (5 %). (4) Im Feld zeigt sich ein seltener Drop mit Klang und „Eisenerz!“ in der Seltenheitsfarbe über ihm (`rare_drop_format`, `rare_color`); in der Truhe steht Seltenes oben, in der Seltenheitsfarbe, und blitzt beim Öffnen hell auf (`rare_flash_s`). Der Lauf merkt sich, welche Items selten eingesammelt wurden (`DungeonRunLoot.get_rare_item_ids`). (5) Beuteliste am Ende (9.2): Seltenes zuerst und in der Seltenheitsfarbe, ohne Quellen-Symbole (Entscheidung von Daniel, 20.11.2026: Es gibt keine Symbol-Grafiken, und ein Material aus mehreren Quellen bräuchte mehrere Zeilen; die Truhen zeigen ihren Inhalt schon darüber). (6) Der Tod des Schatz-Goblins spielt `RARE_DROP` (7.4); Überspringen beim Öffnen spielt das Öffnen (und bei Seltenem die seltene Beute) einmal statt je Truhe. (7) Regeln-Fenster: Abschnitt „Seltene Beute“ auf der Seite „Beute“ (`RareLootInfoBuilder`), nur in einem Dungeon mit eigenen Tabellen.
- **Etappe 7, Dungeon-Freischaltung, bewusst anders oder ergänzt:** (1) Statt einer neuen `UnlockConditionDef` bekommt die vorhandene `DungeonUnlockRequirement` (aus PRD_Dungeon_Skalierung) eine Art: `DUNGEON_TIER_REACHED` (wie bisher, Standard, alte `.tres` unverändert) oder `BOSS_DEFEATED` mit `boss_id`, dazu den optionalen `locked_text`; `NONE` ist wie bisher `unlock_requirement = null`. Zwei Klassen für dieselbe Frage wären doppelt. (2) `DungeonProgress.is_dungeon_unlocked` nimmt zusätzlich die Boss-Rekorde (ein Sieg genügt, `BossRecord.wins > 0`); `GameContent` prüft, ob es den Boss gibt. (3) Der Hinweis „Neuer Dungeon freigeschaltet: …“ entsteht per Vergleich vorher/nachher beim Buchen (`DungeonUnlockHint`) in Dungeon- und Boss-Ergebnis, ohne eigenes Spielstand-Feld; er steht unter dem Hinweis zur Beute. (4) Gesperrte Dungeons zeigen kein „i“ (die Leiste nennt Name und Bedingung, „Gesperrt – freischalten: Warlock besiegen“). (5) Dummy-Dungeon: Schalter `DungeonDevConfig.show_dummy_dungeon` (aus), nur im Debug-Build in der Auswahl; zur Laufzeit eine Kopie des ersten Dungeons (ID `debug_dummy`, Name „Dummy-Dungeon (Debug)“, freigeschaltet vom Warlock), keine eigene `.tres`. Sein Fortschritt steht unter seiner ID im Spielstand. (6) Die Boss-Tore aus Daniels Fahrplan (Warlock → Dungeon 2, Deathknight → Dungeon 3) kommen mit den Dungeons selbst; es reicht dann `kind = BOSS_DEFEATED` in deren `.tres`.
- **Etappe 8, Abschluss:** (1) Dev-Werkzeuge (15) als Beute-Teil im Dev-Panel (F7, nur Debug-Build, `DevLootSection`, verdrahtet von `DungeonLootDevTools`): Schatz-Goblin sofort (zählt nicht für Stats und Pech-Ausgleich), Truhe je Stufe neben der Figur, „Eisen geben“ (20 Erz, 10 Barren ins Feld), Zähler des Pech-Ausgleichs (frischt beim Öffnen des Panels auf) und Zurücksetzen auf 0 (wird am Laufende so gebucht), Haken für den Dummy-Dungeon (nur zur Laufzeit), Beute-Simulation (`LootSimulation`, 1000 Kills mit 5 % Elites, ohne Grenze der Elite-Truhen, Tabelle in die Konsole). Eisenbarren geben statt in Taschen ins Feld, damit der normale Weg (Einsammeln, Buchen) mitgetestet wird. (2) `01_STAND_IMPLEMENTIERT.md` gibt es in diesem Repository nicht; der Stand steht in PLAN, NOTES und CHANGELOG. (3) Abnahmekriterien (17): 1 bewusst anders (PRD 4.0, Gegner-Drops bleiben in `EnemyDef.drops`, Entscheidung von Daniel); 2–9 erfüllt (Info-Box mit Eisenerz, Truhen und Goblin; Eisen-Teaser mit Hinweis; Goblin mit Ansage, Klang, Spur, Spritzern, Jackpot samt Truhe; Truhen im Feld mit Leuchten, Öffnen mit Überspringen, vorher gebucht; Eingesammeltes bleibt nach dem Tod; `LEGENDARY_CARD` und seltene Beute mit Klang; Boss-Material); 10 teilweise (fünf Eisenteile ab Level 10–14 mit Werten × 1,5, aber nur Eisenbarren ohne Zusatzmaterial, Frage an Daniel offen); 11 erfüllt mit dem Dummy-Dungeon; 12 erfüllt (Goblin `enabled`, Truhen `enabled`, Eisen-Teaser über eine leere `elite_bonus_table`); 13 erfüllt (Migrationen bis Schema 18); 14 erfüllt (Panel nur im Debug-Build); 15 erfüllt (`check.ps1` grün).

## Verbrauchsgüter und Verbannen (PRD_Verbrauchsgueter_Verbannen, 20.11.2026)

- **Arbeitsweise:** Auf Daniels Auftrag vom 20.11.2026 ohne Stopp zwischen den Etappen; Entscheidungen, die sonst Fragen gewesen wären, stehen hier.
- **Bewusst anders oder ergänzt:** (1) Bestand im `MetaProgressionState` (`consumables`, `first_consumable_found`, Schema 19) statt als eigenes Feld des `SaveData` (gdlint-Grenze, wie Pech-Ausgleich und Eisen-Merker). Beide Resets im Profil leeren den Bestand ausdrücklich wie das Inventar (`MetaProgressionReset`), obwohl das Level den Neustart übersteht. Unbekannte ID: `SAVE_UNKNOWN_CONSUMABLE` in der Inhaltsprüfung; negative Anzahl: `SAVE_INVALID_META_PROGRESSION`. (2) Die Gutschrift für alle Kategorien bleibt `GameState.collect_dungeon_loot` (statt eines `LootGrant`): Es trennt Verbrauchsgüter von Material (`ConsumableStock.split_off`), Material geht wie bisher in Taschen und Lager, Verbrauchsgüter in den Bestand (höchstens `max_stack` 99; der Rest verfällt mit dem vorhandenen „Lager voll“-Hinweis, der jetzt auch Verbrauchsgüter beim Namen nennt). Eine ID darf nur in einem Katalog stehen (`GameContent.validate`). (3) `RunModifiers` ist die einzige Stelle, über die Verbrauchsgüter den Lauf ändern; `RunUpgradeState.apply_run_modifiers` übernimmt Rerolls und Verbannungen. (4) Verbannen: Die Bestätigung mit „Feuersturm ist danach nicht mehr möglich“ ist ein Zusatz im Tooltip des Knopfes, kein eigener Dialog (ein Klick mehr würde jedes Verbannen bremsen). Die verbannte Karte zerfällt nicht sichtbar; die neue fährt ein. Tasten Umschalt + 1–6 (`level_up_banish_1` …). Die Liste „Verbannt: …“ steht im Level-up selbst statt im Tab-Fenster, dort, wo man sie braucht (die Welt bekommt keine weitere Verdrahtung). (5) Vorbereitung: in der Dungeon-Auswahl unter den Dungeons (das ist der Startbildschirm, der Lauf startet beim Betreten). Der Vorschlag gilt für die Sitzung, nicht pro Gerät: Das `SettingsRepository` kommt nur über die Hauptszene, die Auswahl kennt es nicht; pro Gerät braucht eine eigene Etappe (Frage an Daniel, ob das nötig ist). Ein Neustart aus dem Ergebnis setzt keine Verbrauchsgüter ein. „Deine Werte im Dungeon“ zeigt die Boni nicht (die Level-up-Anzeige zeigt Rerolls und Verbannungen). (6) Truhen: je Stufe eine zweite Tabelle mit der Auswahl (Bronze und Silber 1, Gold 2; Gewichte laut PRD), dank der Tabellen-Listen aus PRD 2 Etappe 5. (7) Platzhalter-Symbole als Zeichnung (`ConsumableIcon`: Würfel, Siegel, Funke in der Farbe aus der Config), austauschbar über `ConsumableDef.icon`. (8) Regeln-Fenster: Abschnitt „Verbrauchsgüter“ auf der Seite „Upgrades“ mit Herkunft, Wirkung und Grenze je Lauf und der Regel des Verbannens. (9) Dev-Werkzeuge im Beute-Teil des Dev-Panels (F7): Verbrauchsgüter +10, leeren, Verbannung +1. (10) DungeonWorld: 982 Zeilen.

## Sockel und Prägen (PRD_Sockel_Praegen, 20.11.2026)

- **Arbeitsweise:** Auf Daniels Auftrag vom 20.11.2026 ohne Stopp zwischen den Etappen; Entscheidungen, die sonst Fragen gewesen wären, stehen hier.
- **Bewusst anders oder ergänzt:** (1) Spielstand: alle Relikt-Daten (Würfe im Lager, Sockel je Item, wartende Funde, Zähler `relic-N`) als `RelicHoldings` im `MetaProgressionState` (Schema 20) statt `SaveData.relic_rolls`/`item_sockets` (gdlint-Grenze). Beide Resets leeren sie mit dem Inventar. (2) Ein Relikt ist zugleich ein Item: `RelicItemDef` entsteht aus dem `RelicDef` (keine eigene Item-`.tres`), Kategorie `RELIC`; das aktive Raster und alle Taschen nehmen es nicht an. Ein Relikt im aktiven Raster im Spielstand ist damit ein Ladefehler der vorhandenen Prüfung (`SAVE_CONTAINER_REJECTS_ITEM`) statt einer Verschiebung (kann nur durch Bearbeiten der Datei entstehen). (3) Mehr belegte Sockel als erlaubt (Config geändert) lehnt die Ladeprüfung nicht ab, auch bei Rahmen: Sie bleiben gespeichert, wirken nicht und stehen mit „passt nicht mehr – umprägen“ da. (4) Enums englisch (`RelicDef.Tier.RARE/LEGENDARY/CURSED`, `Category.ABILITY/CARDS/LOOT/CURSE/BUILD`), `requires_ability` als Schalter + `required_ability: DungeonAbility.Id` statt StringName; `RelicModifierEffect.Target` als Enum, Fähigkeit als `DungeonAbility.Id`. Sockel je Qualität als Liste statt Dictionary. Neu: `RelicRollDef.shown_as_percent`, `RelicDef.short_description` (Kurzform der Sockel-Zeile). (5) „Mit Qualität“ heißt: Schmuck oder eine Stufe über Normal; alle übrigen Ausrüstungen haben `sockets_without_quality`. (6) „Wartende“ Relikte (`requires_ability`): Ihre Effekte werden zu Laufbeginn mit addiert, weil sie nur an der verlangten Fähigkeit greifen (Schaden dieser Fähigkeit); angezeigt wird „wartet“ erst, wenn ein Relikt des Katalog-PRDs es braucht. (7) Gewürfelt wird beim Buchen am Lauf-Ende (`GameState.relic_rng`) statt beim Drop: für den Spieler gleich, die Truhe trägt nur die ID. (8) Die Wurf-Qualität steht als Text („Wurf 82 %“, ab 98 % mit Stern), ohne Farbbalken. (9) Prägen: eigenes Fenster über den Knopf „Prägen…“ im Juwelier (keine Reiter im Juwelier-Fenster); die Regeln („Infobox Prägen“) stehen unten in diesem Fenster statt im „i“ der Qualität. Kein eigener Präge-Moment (Blitz) und kein eigener Sound: Erfolg spielt `CRAFT_DONE`. Juwelier-XP mit Level-up-Ereignis. (10) Ohne Platz im Lager warten gefundene Relikte; im Inventar steht dann „N gefundene(s) Relikt(e) warten auf Platz im Lager“ mit „Ins Lager legen“. (11) Magnetstein wirkt auf EXP-Orbs und Item-Drops, nicht auf Truhen und Magnete. Der Schadensbonus geht als `DamageBonusEffect` in dieselbe Summe wie die Upgrades (gilt für jede Fähigkeit mit Bonus). (12) Mehr als 4 Karten teilen sich die Breite von 4 (`level_up_cards_at_full_width`). (13) „Deine Werte im Dungeon“ zeigt die Relikt-Boni nicht (der Domain-Builder kennt die Relikte des Spielers nicht); dafür stehen sie in der Vorbereitung (mit Tooltips) und im Tab-Fenster. (14) Dev: Relikt-Geber mit Wurf-Regler im Debug-Item-Geber, „Prägen ohne Kosten“ und „alle Sockel leeren“ im Fenster „Prägen“, Dev-Zeile der Relikt-Werte im Tab-Fenster (alles nur im Debug-Build). (15) DungeonWorld: 991 Zeilen – vor dem Katalog-PRD wird ausgelagert.

## Relikt-Katalog (PRD_Relikte_Katalog, 20.11.2026)

- **Arbeitsweise:** Auf Daniels Auftrag vom 20.11.2026 ohne Stopp zwischen den Etappen; Entscheidungen, die sonst Fragen gewesen wären, stehen hier.
- **Bewusst anders oder ergänzt:** (1) Die 18 Relikt-`.tres` des PRDs (Vorbestimmung als vier Relikte, zusammen 21 im Katalog) erzeugt ein Hilfsskript (`.godot/relic_gen.py`, nicht im Repository); im Editor sind es gewöhnliche `RelicDef`-Ressourcen. Alle Effekte laufen über `RelicModifierEffect` (Ziel-Enum) und die `RunModifiers`; `RelicBehaviorEffect` bleibt ungenutzt, die Verhalten (Aschekrone, Herz des Vulkans, Zeitsand) sitzen in `DungeonRelicBehaviors` mit festen Werten in `relic_run_config.tres`. (2) Faktor-Würfe („×1,5–2“) zeigen den Faktor, das Feld bekommt den Bonus (`value_offset` -1). Bereiche, bei denen kleiner besser ist, stehen vom schlechtesten zum besten Wert („25–15 %“). (3) „Feuermantel“ heißt im Spiel Flammenmantel; die IDs `vorbestimmung_*` folgen dem PRD. (4) Gezinkte Karte: zählt als fällige Pity, sobald das Level erreicht ist (dieselbe Ziehung wie die Pity, `legendary_min_player_level` gilt weiter, einmal je Lauf). (5) Vorbestimmung: zu Laufbeginn vor den Start-Level-ups über dieselbe Stelle wie eine gewählte Karte; überzählige (Fähigkeitsplätze) fallen weg, die Vorbereitung warnt. (6) Wartende Relikte (Aschekrone braucht Feuerwelle, Seelenkette Funkenseelen) wirken ohnehin nur mit ihrer Fähigkeit; eine eigene „wartet“-Markierung im Lauf gibt es nicht (Infokasten zeigt „Benötigt: …“). (7) Spiegelscherbe: Lebensraub des Rückwärtsschusses wie beim Feuerball (nicht 0,5), weil die Treffer eines Feuerballs keinen eigenen Koeffizienten je Geschoss kennen. (8) Seelenkette: jeder Funken-Treffer springt einmal (bei Durchschlag also je Treffer, nicht erst nach dem letzten); „Blitz“ als Aufleuchten der Funken-Ansicht entfällt (der Sprung-Treffer zeigt seine Schadenszahl). (9) Krone des Schwarms: Spawnrate über die Credits des Directors (Wellen mit festem Plan nicht); Material heißt Gegner-Drops und Elite-Zusatz (nicht Truhen, nicht der Goblin-Jackpot aus Truhen). (10) Herz des Vulkans: die Kettentiefe eines Kills ist die tiefste gemerkte Explosion (1 s), in deren Radius er lag, plus 1 (die Tode kennen ihre Explosion nicht); Explosions-Kills zählen als Quelle `vulcan_heart` (stehen im Spielstand der Talente ohne Baum, wie andere Quellen). Die Zahl der Explosionen steht noch nicht in der Lauf-Statistik. (11) Zeitsand: Banner „Zeitsand!“ statt Bildschirm-Tönung und Sanduhr mit Countdown (`TimeSand.get_seconds_until_next` steht bereit). (12) Geisterschild: die HUD-Anzeige von Geisterbrand zeigt weiter den Grundwert; die Heilung rechnet mit dem Deckel. (13) Dev: „Alle Relikte ins Lager“ im Debug-Item-Geber; „Zeitsand sofort“ und „Vulkan 100 %“ fehlen (Dev-Zeile der Relikt-Werte im Tab-Fenster gibt es). (14) „Deine Werte im Dungeon“ zeigt die Faktoren nicht (wie in PRD 4); Vorbereitung und Tab-Fenster zeigen sie. (15) Balancing gegen die Balancing-Leiter nicht geprüft (Relikte sind Lauf-Boni, keine Ausrüstungswerte; die drei Budget-Grenzen sind unberührt).
- **Nachtrag 20.11.2026 (Daniels Wunsch):** Der gewürfelte Wert steht auf dem Stein im Raster (unten rechts, wie die Stückzahl; Relikte ohne Wurf ohne Wert). Der Infokasten zeigt nur den konkreten Wert; Bereich und Wurf-Qualität erscheinen, solange die neue Aktion `tooltip_details` (Alt) gehalten wird (`QualityLook.detail_lines`, `ItemTooltip.set_details_held`), sonst steht dort „Alt halten: mehr Infos“. Ausrüstung mit geprägten Relikten zeigt deren Bereich ebenfalls mit Alt. Im Rechtsklick-Fenster stehen Bereich und Wurf immer (bewusst angesehen). Vorbereitung und Prägen-Fenster nennen den Wert ohne Bereich.
- **Nachtrag 21.11.2026 (Daniels Wunsch):** Die Verfluchte Münze gibt 10 Start-Level-ups statt 2 (PRD 6.2), und die Gegner haben immer 25 % mehr Leben statt gewürfelter 15–25 %. Sie hat damit keinen Wurf mehr (wie das Seherauge): kein Wert auf dem Stein, mit Alt zeigt der Infokasten den Hinweis auf den festen Wert statt der Wurf-Zeilen; Würfe, die ein Spielstand für sie gespeichert hat, bleiben ungenutzt liegen.

## Rahmen als Umrandung mit Typen (PRD_Rahmen_Umrandung, 21.11.2026)

- **Auftrag (Daniel):** „Wir haben ein Problem mit den Rahmen. Die nehmen zu viel Platz weg …“ Entscheidungen per Rückfrage (Umrandung, Typen statt Grenze, Wurf beim Herstellen, 1 Wert +25 % / 2 Werte +15 %, volle Fläche +10 %, voll umrahmtes Raster +10 % auf alle Werte, Bestand bleibt liegen); das PRD hat Claude Code geschrieben, die offenen Punkte A–D gelten „wie empfohlen“.
- **Etappe 1, Typen und Würfeln:** Die Typen stehen im Spielstand bei der Meta-Progression (`frame_types`, Schema 21), nicht als eigenes Feld im `SaveData` (gdlint-Grenze, wie die Relikte). Alte Rahmen (Punkt B) bekommen ihren Typ nicht beim Laden geschrieben, sondern `FrameTypeRoll.resolve` gibt ihnen bei jedem Lesen denselben aus einem festen Zufall ihrer Instanz-ID (`hash`); dasselbe gilt für einen gespeicherten Typ, den die Config nicht mehr kennt. `SaveContentCheck` prüft die Typen deshalb nicht (eine entfernte Typ-ID macht keinen Spielstand kaputt). Schmelzen, Schmieden und die Schmiede-Station reichen die Typen im `CraftingState` unverändert weiter; `GameState` schreibt sie nur zurück, wenn sich etwas geändert hat. Die Juwelier-Station nennt den Typ in ihrer Meldung („… hergestellt – Typ: Krit“); wirken tut er erst ab Etappe 3.
- **Etappe 2, Umrandung im Raster:** `ContainerDef.frames_as_outline` (nur das aktive Raster, `InventoryGridConfig.get_container_def`); `InventoryGrid` führt dort zwei Ebenen: Items stören nur Items (Form), Rahmen nur Rahmen (Bonusfläche, neuer Code `GRID_FRAME_OVERLAP`). Nur die Bonusfläche muss im Raster liegen, die Rahmenfelder dürfen hinausragen, sonst ließen sich die Randfelder nie umrahmen und der Voll-Bonus (Etappe 3) wäre unerreichbar; die obere linke Ecke eines Rahmens darf dafür negativ sein (der Spielstand prüft nur die Drehung). Lager und Taschen bleiben wie bisher (Punkt A). Bewusst anders als PRD 3.4: Ein Rahmen, dessen Fläche beim Laden eine andere überlappt, geht wie jede Reparatur erst an die erste freie Stelle des aktiven Rasters, dann ins Lager (mit den alten Regeln kaum möglich). „Belegt X / Y Felder“ zählt Rahmen im aktiven Raster nicht. Das Raster legt die Ansichten der Rahmen zuerst an, damit ein Klick auf ein Item auf einem Rahmenfeld das Item trifft. Noch nicht angepasst: `FrameBonusCalc` zählt die Rahmenfelder eines anderen Rahmens weiter als Belegung einer Fläche (Etappe 3), und die Rahmen sehen noch aus wie Items (Etappe 4). Ein alter Test (Hut halb auf einem Rahmenfeld passt nicht) prüft jetzt das Gegenteil und dazu einen Hut außerhalb des Rasters.
- **Etappe 4 vorgezogen (Daniel, 22.11.2026: „das sieht visuell schrecklich aus … eine dünne goldene Linie … und dafür ein Symbol in eine Ecke, womit man den Rahmen ziehen kann“):** Im aktiven Raster zeichnet die Item-Ansicht eines Rahmens nichts mehr (`GridItemView.show_as_outline`), und `_has_point` lässt nur den Griff gelten; Ziehen, Umschalt + Klick, Rechtsklick und Infokasten (mit dem Füllstand) laufen so unverändert über ihn, der Zeiger wird zum Verschieben-Pfeil. Die `FrameBonusLayer` zieht die Linie um die Außenkanten der Fläche (`outline_color` Gold, 2 px, beim Darüberfahren 3 px; ein voller Rahmen leuchtet darunter) und zeichnet über allen Linien die Griffe (Lucide `move`, 20 px, mittig auf der oberen linken Ecke der Fläche). Die Rahmen-Ansichten liegen dafür wieder über den Items (in Etappe 2 darunter). Der Füllstand („3 / 4“) steht nicht mehr im Raster, nur im Infokasten des Griffs. Beim Ziehen eines Rahmens ins aktive Raster zeigt die Vorschau seine Fläche grün oder rot, die frühere zweite Tönung entfällt. Im Lager sehen Rahmen aus wie bisher. Nach dem UI-Skill braucht Ziehen eine Klick-Alternative; wie bei allen Items gibt es dafür Umschalt + Klick (ins Lager bzw. ins aktive Raster), ein Klick-Aufnehmen-Klick-Ablegen gibt es im Inventar bisher für kein Item.
- **Etappe 3, Wirkung:** Der Rahmenbonus wirkt je Wert: `FrameBonusResult.get_stat_bonus` gibt je Item einen `StatBlock` mit Anteilen (0,25 = +25 %), der in `ActiveItem.frame_bonus` und `StatCalculator.scale_item_stats` statt des früheren Faktors für alle Werte steht; die Aufteilung „davon Rahmen“ in der Werteübersicht rechnet je Wert. `FrameDef.item_bonus` und `complete_item_bonus` sind weg (aus den 19 Rahmen-`.tres` entfernt); die Zahlen stehen in `FrameTypeConfig` (`single_stat_bonus` 0,25, `double_stat_bonus` 0,15, `complete_bonus` 0,10, `full_grid_bonus` 0,10). Eine Fläche füllen nur noch Items, keine Rahmen. Flächen überlappen sich nicht mehr, darum zählt für ein Item der erste Rahmen, in dem es liegt (der „beste Rahmen“ entfällt). `CharacterStats.compute_final_stats` bekommt die Typen als letzten Parameter (`GameState` gibt `meta_progression.frame_types` mit); die Referenzfiguren der Balancing-Leiter haben noch keine Rahmen (Etappe 6). Vorgezogen aus Etappe 4, weil der Bonus des vollen Rasters sonst nirgends zu sehen wäre: die Zeile „· In Rahmen: X / 48“ bzw. „· Raster voll umrahmt: +10 % auf alle Werte“ hinter der Belegung des aktiven Rasters. Die Rahmenzeilen im Juwelier nennen statt fester +10 % die Boni der Typen; Chancen je Typ folgen in Etappe 5.

## Rahmen in Referenzfiguren (23.11.2026, PRD_Rahmen_Umrandung 6)

Referenzfiguren können Rahmen haben (`ReferenceCharacterDef.frames`, `ReferenceFrameDef` mit Typ und
Lage; Teile haben dann auch eine Lage). `ReferenceCharacterCalc` rechnet sie wie das echte aktive
Raster (`CharacterStats.compute_final_stats` mit Rahmen-Typen); Rahmen zählen zur Ausrüstung.

„Endgear“ bekommt vorerst **keine** Rahmen (Daniel 23.11.2026, „Erst mal lassen“): Ohne Rahmen liegt
die Ausrüstung schon bei 59,9 % (Grenze 60 %, Regel 13). Ein voll umrahmtes Raster ergab 64,1 %;
damit es passt, müssten die Rahmen-Boni auf rund 2 % ihrer Werte (ein Wert +0,5 % statt +25 %).
Nur der Bonus „Raster voll umrahmt“ allein ergab schon 62,3 %. Geprüfte Anordnung (8 × 6, alle 48
Felder umrahmt; Teil/Rahmen Spalte Zeile Drehung):

- Teile: Brustpanzer 0 0 1, Stiefel 3 0 1, Beinschienen 0 2 1, Amulett 3 2 0, Siegelring 4 2 0,
  Helm 6 0 0, Handschuhe 6 2 0, Schultern 0 4 0
- Rahmen: Riegel −1 −1 0 (Raserei), Riegel −1 1 0 (Blutrausch), Achteck 5 −1 0 (Krit), Achteck 5 1 0
  (Wucht), Achteck 2 3 0, Stab 4 −1 1, Fassung 3 0 0, Schiene 3 2 0, Stab −1 3 0 (Krit), Stab 4 3 0,
  Stab −1 4 0, Stab 4 4 0 (ohne Teile: Leben)

Offen für Daniel: Grenze anheben, Ausrüstung drosseln oder Rahmen schwächer (Regel 13). Auch
Veredelung und Extra-Sockel (PRD Essenzen) fehlen noch in der Leiter.

## Talentbaum-Umbau: neuer Rang 3 (24.11.2026)

Neuer Rang nach Rang 2 (Zunder, Ruhige Hand, Aufprall), Schwellen vorläufig
200/1.000/2.000/3.500/8.000/15.000. Spielstand-Schema 24: Die Wahlen ab dem alten Rang 3 rücken
eins weiter, der neue Rang ist ungewählt. Die Referenzfiguren der Balancing-Leiter mit Brand haben
jetzt auch Zunder (es ist der Weg dorthin); die Grenzen sind unverändert. Die drei Talente wirken
wie alle Talente nur im Dungeon. Gegen viele gleichzeitige Feuerbälle: Zunder höchstens ein Stapel
je 0,5 s und Gegner, Aufprall je Gegner höchstens einmal je Sekunde und ohne Kette.

## Talentbaum-Umbau: Ränge 4 bis 8 (25.11.2026)

Zehn weitere Talente, zwei neue Ränge (5.500 und 11.500 Kills), Spielstand-Schema 26
(`_insert_fireball_rank` an Index 4 und 6). Die letzte Stufe hat drei Optionen; die Meisterkarte
bleibt Option 0 und gilt nicht mehr automatisch. Zustände am Gegner: `EnemyTalentMarks`. Nachglut gilt
nur für Pfützen des Feuerballs (Glutsamen, Schweif der Korona), nicht fürs Lavafeld. Letzte Glut wirkt
auf den Lebensraub der geworfenen Feuerbälle, nicht auf Splitter. Die Werte sind gegenüber dem
Vorschlag gedrosselt, damit die Referenzfigur unter der Grenze von 20 % bleibt (Regel 13):
Brennpunkt 8/40 → 3/15, Rückenwind 30 → 15, Sonnenwende 30/30 → 10/10, Nachglut 60 → 15, Letzte Glut
40 → 15, Feuertanz 15 → 5, Suchsplitter Sichtweite 260 → 150 px. Die volle Referenzfigur geht jetzt
über Versengen, Zunder, Brand, Brennpunkt, Sonnenfeuer, Sonnenwende und Letzte Glut.

Offen für Daniel: Wege über Weitschuss, Ruhige Hand und Bumerang sind nach der Schätzung
(`power_dps_factor`) stärker als die Referenzfigur und kommen auf bis zu 23 %. Der Test misst nur die
Figur. Den Weg gab es schon vorher.

Suchsplitter (Daniel, 25.11.2026): Mit 240° je Sekunde war der Wendekreis (143 px) größer als der
Trefferkreis, die Splitter kreisten am Ziel vorbei. Jetzt 1440° je Sekunde, ein Splitter behält sein
Ziel und fliegt ihm bis 150 px über seine Reichweite nach. Gemessen in einem künstlichen Aufbau (ein
Feuerball alle 0,5 s, 15 unsterbliche Gegner): Gesamtschaden +79 % gegenüber Splitterglut allein (mit
240° +17 %), bei 6 Gegnern +92 %, bei 40 +27 %. Daniel hat die Splitter
deshalb mit Suchsplitter auf 15 % Schaden gedrosselt (Splitterglut allein bleibt bei 35 %). Damit
+31 % bei 6, +14 % bei 15 und -19 % bei 40 Gegnern; `power_dps_factor` 1,09.

## Schmiede-Levelkurve (25.11.2026)

Level 9 → 10 kostet 1165 statt 1600 XP (Abweichung von TheIdle, Daniel): Danach ging es mit 1255
weiter, der Schritt war billiger als der davor. Gesenkt statt die folgenden gehoben, damit niemand
ein Level verliert (das Level wird aus der XP-Summe neu berechnet).

## Boss-Auswahl verdeckt Beute (25.11.2026)

Nie gefundene Boss-Ausrüstung steht auch im Detailfenster der Boss-Auswahl als „???“ (`InfoMask`,
`FoundItems.get_hidden_names`), wie in der Enzyklopädie.

## Enzyklopädie, Etappe 1 (24.11.2026)

Nachschlagewerk in der Navigation (`EncyclopediaScreen`), Kapitel in `EncyclopediaConfig`. Die
Inhalte kommen aus `DungeonInfoSource`, derselben Quelle wie das Regeln-Fenster; jede Seite
(`InfoSection.Category`) steht in genau einem Kapitel. Das Regeln-Fenster zeigt nur noch
`DungeonInfoData.RULES_CATEGORIES`. Gesperrte Dungeons erscheinen als „???“, ihr Name wird überall
verdeckt (`InfoMask`); zurzeit ist keiner gesperrt. Stufen sind nur bis zur freigeschalteten wählbar.

Etappe 2: Kapitel „Bosse“ (`EncyclopediaSource.list_bosses`) aus den Regeln der Boss-Szenen und
`BossTierInfoBuilder`, dazu „Alle Boss-Stufen“ (`LadderInfoBuilder.build_bosses`, neue Seite
`BOSS_OVERVIEW`). Die Boss-Stufen sind aus der Dungeon-Seite „Stärke und Stufen“ dorthin gezogen;
noch nicht freie Stufen und ihre Affixe stehen als „???“ da.

Etappe 3: Seiten nur in der Enzyklopädie (`EncyclopediaInfoBuilder`, `CraftingInfoBuilder`, Texte in
`EncyclopediaInfoConfig`). Rezepte stehen offen da, auch wenn das Level noch fehlt, wie in der
Station. Die Seite „Werte“ mit den Fähigkeits-Begriffen heißt jetzt „Begriffe“.

Etappe 4: Suche (`EncyclopediaSearch`), `EncyclopediaButton` (die Hauptszene hört auf alle in ihren
Panels). Spielstand-Schema 25: `meta_progression.found_items` merkt jede je besessene Ausrüstung
(`FoundItems`); nicht herstellbare Ausrüstung bleibt bis dahin in der Enzyklopädie verdeckt. Was vor
Schema 25 schon wieder weg war, gilt als nicht gefunden. Die Boss-Auswahl zeigt die Beute weiter.

## Dungeon 2 „Friedhof“ (PRD_Dungeon2_Friedhof, 29.11.2026)

Neu, ohne Vorbild in TheIdle. Eine unendliche Karte (`DungeonDef.map`, `InfiniteMapDef`): Der
Spielbereich (`PlayArea`) läuft mit der Figur mit; Spawnen, Magnete, Meteore, Blink, Goblin und
Pfeile rechnen in diesem Rechteck statt ab (0, 0). Gegner werden nicht im Bereich gehalten; wer
mehr als `recycle_margin_px` außerhalb ist, wird auf einen Randpunkt gesetzt (nicht der Goblin).
Die Tiefe (z) zählt ab der Oberkante des Bereichs. Boden und Deko kommen in Stücken
(`MapChunkPlanner`, aus Lauf-Seed und Koordinaten, also bei jedem Besuch gleich) und werden
außerhalb der Sicht wieder entladen. Ohne Karte (Krypta) bleibt alles wie zuvor.

## EXP-Orbs über der Obergrenze (29.11.2026)

TheIdle (`decideOrbSpawn`) legt die EXP eines neuen Orbs über `maxAlive` in den zuletzt gespawnten. Auf der unendlichen Karte des Friedhofs blieben die Orbs weit hinten liegen; war die Grenze voll, verschwand jede neue EXP in einem davon, und Gegner schienen keine Erfahrung mehr zu geben. Jetzt entsteht der neue Orb immer am Ort des Todes und schluckt die EXP des ältesten (`ExpOrbField.spawn`); es geht weiter keine EXP verloren. `LootMotion.get_merge_index` und seine portierten Tests sind entfallen.

## Stäbe, Runen und großer Passivbaum (PRD_Staebe_Runen_Passivbaum, ab 29.11.2026)

Neu, ohne Vorbild in TheIdle; Vorbild für Aufbau und Bedienung ist CFBTS (nur gelesen).

### Etappe 0: Vorher-Messung (29.11.2026)

Gemessen mit `tools/measure_ladder.gd` (`godot --headless --path . -s res://tools/measure_ladder.gd
-- 100 5`: 100 Boss-Kämpfe und 5 Dungeon-Läufe je Zelle, Seeds ab 0), mit dem Kartenpool vor
diesem PRD und samt dem noch nicht eingecheckten Friedhof. „Stärke“ ist die der Leiter (Boss-Kampf,
ohne Talente), „mit Talenten“ die des Dungeons. Die Anteile decken sich mit PRD 9.1.

| Figur | Stärke | mit Talenten | DPS | EHP | Grundwerte | Ausrüstung | Passivbaum | Talente |
|---|---|---|---|---|---|---|---|---|
| Kein Gear | 100 | 100 | 2.10 | 100 | 100,0 % | 0,0 % | 0,0 % | 0,0 % |
| Normales Gear | 189 | 198 | 4.57 | 180 | 50,5 % | 25,8 % | 20,2 % | 3,5 % |
| Viel gegrindet | 202 | 212 | 5.10 | 185 | 47,1 % | 25,0 % | 24,5 % | 3,3 % |
| Mittleres Gear | 335 | 407 | 11.38 | 306 | 24,5 % | 48,8 % | 16,2 % | 10,4 % |
| Deathknight-Gear | 420 | 510 | 13.80 | 395 | 19,6 % | 57,5 % | 13,3 % | 9,6 % |
| Endgear | 548 | 894 | 31.02 | 542 | 11,2 % | 57,9 % | 11,0 % | 19,9 % |

| Figur | Krypta 1 | Krypta 2 | Krypta 3 | Krypta 4 | Friedhof 1 | Friedhof 2 | Friedhof 3 | Friedhof 4 | Warlock 1 | Warlock 2 | Warlock 3 | Warlock 4 | Deathknight 1 | Deathknight 2 | Deathknight 3 | Deathknight 4 | Der Seelenhirte 1 | Der Seelenhirte 2 | Der Seelenhirte 3 | Der Seelenhirte 4 |
|---|---|---|---|---|---|---|---|---|---|---|---|---|---|---|---|---|---|---|---|---|
| Kein Gear | 0 % (78 s) | 0 % (107 s) | 0 % (73 s) | 0 % (89 s) | 0 % (77 s) | 0 % (98 s) | 0 % (107 s) | 0 % (88 s) | 0 % · 39 s · 0 % | 0 % · 45 s · 0 % | 0 % · 32 s · 0 % | 0 % · 30 s · 0 % | 0 % · 25 s · 0 % | 0 % · 24 s · 0 % | 0 % · 21 s · 0 % | 0 % · 20 s · 0 % | 0 % · 41 s · 0 % | 0 % · 38 s · 0 % | 0 % · 29 s · 0 % | 0 % · 32 s · 0 % |
| Normales Gear | 0 % (223 s) | 0 % (186 s) | 0 % (135 s) | 0 % (132 s) | 60 % (170 s) | 20 % (183 s) | 20 % (169 s) | 0 % (137 s) | 8 % · 52 s · 33 % | 2 % · 59 s · 26 % | 0 % · 51 s · 0 % | 0 % · 44 s · 0 % | 0 % · 25 s · 0 % | 0 % · 24 s · 0 % | 0 % · 21 s · 0 % | 0 % · 20 s · 0 % | 0 % · 67 s · 0 % | 0 % · 64 s · 0 % | 0 % · 46 s · 0 % | 0 % · 45 s · 0 % |
| Viel gegrindet | 0 % (160 s) | 0 % (151 s) | 0 % (171 s) | 0 % (119 s) | 80 % (280 s) | 20 % (247 s) | 20 % (212 s) | 0 % (103 s) | 29 % · 48 s · 28 % | 0 % · 54 s · 0 % | 0 % · 50 s · 0 % | 0 % · 45 s · 0 % | 0 % · 25 s · 0 % | 0 % · 24 s · 0 % | 0 % · 21 s · 0 % | 0 % · 20 s · 0 % | 0 % · 64 s · 0 % | 0 % · 64 s · 0 % | 0 % · 46 s · 0 % | 0 % · 45 s · 0 % |
| Mittleres Gear | 40 % (130 s) | 60 % (212 s) | 20 % (220 s) | 80 % (182 s) | 100 % | 100 % | 100 % | 100 % | 97 % · 30 s · 58 % | 33 % · 54 s · 26 % | 1 % · 49 s · 5 % | 0 % · 48 s · 0 % | 54 % · 121 s · 42 % | 6 % · 66 s · 27 % | 2 % · 53 s · 21 % | 1 % · 56 s · 26 % | 0 % · 47 s · 0 % | 0 % · 74 s · 0 % | 0 % · 62 s · 0 % | 0 % · 52 s · 0 % |
| Deathknight-Gear | 40 % (182 s) | 0 % (163 s) | 20 % (196 s) | 60 % (180 s) | 100 % | 100 % | 100 % | 100 % | 99 % · 27 s · 74 % | 82 % · 45 s · 54 % | 23 % · 49 s · 43 % | 10 % · 54 s · 19 % | 89 % · 94 s · 60 % | 49 % · 95 s · 44 % | 11 % · 55 s · 36 % | 1 % · 58 s · 28 % | 73 % · 85 s · 23 % | 0 % · 53 s · 0 % | 0 % · 67 s · 0 % | 0 % · 73 s · 0 % |
| Endgear | 60 % (160 s) | 60 % (173 s) | 60 % (163 s) | 40 % (219 s) | 100 % | 100 % | 100 % | 100 % | 100 % · 23 s · 85 % | 98 % · 38 s · 62 % | 68 % · 46 s · 44 % | 36 % · 56 s · 32 % | 100 % · 78 s · 63 % | 75 % · 83 s · 55 % | 28 % · 72 s · 50 % | 12 % · 64 s · 41 % | 100 % · 73 s · 58 % | 0 % · 47 s · 0 % | 0 % · 60 s · 0 % | 0 % · 67 s · 0 % |

Boss-Zellen: Erfolgsquote · Median der Kampfdauer · Restleben bei Sieg. Dungeon-Zellen:
Erfolgsquote (erreichte Zeit bei Niederlage). Aufgefallen: Bei nur 5 Läufen je Zelle schwanken die
Dungeon-Quoten stark, und die Krypta fällt in der Simulation schwerer aus als der Friedhof.

### Etappe 1: Stäbe (29.11.2026)

Bewusst anders als im PRD:
- **Rezepte ohne Knochenstaub.** Das Barren-Fach der Schmiede nimmt nur Barren an
  (`station_forge.tres`, `accepted_item_ids`); ein Rezept mit Knochenstaub ließe sich dort nicht
  schmieden. Die drei Stab-Rezepte kosten deshalb nur Barren, Mengen und XP wie die Beinschienen
  derselben Stufe (ein Brustteil aus Kupfer oder Eisen gibt es nicht).
- **Stäbe lassen sich nicht verbessern.** Sie haben keine Werte, ein Upgrade brächte nichts; ihr
  Eintrag in der `ItemUpgradeConfig` hat keine Schritte.
- **Die Eigenschaften sind Unterklassen** von `StaffTraitDef` (`StaffTraitRuneLevelBonus`,
  `…DuplicateSupport`, `…Volley`, `…FocusedProjectiles`, `…LifePrice`) statt eines Enums `Kind`:
  Die Klasse sagt schon, welche Art es ist.
- **Massen-Einschmelzen und Massen-Verkauf bieten nie einen Stab an** (`find_bulk_candidates`).
  Einzeln geht es, solange ein Stab übrig bleibt.
- Die Sperre der Eisenstäbe „wie die anderen Eisenteile“ (PRD_Freischaltungen) gibt es im Code
  noch nicht; sie haben das Schmiede-Level der Eisenbeinschienen (13).
- Die Prüfungen für `GameContent.validate()` stehen in `RuneContentCheck`, weil
  `game_content.gd` an der 1000-Zeilen-Grenze von gdlint liegt.

Die Stärke der sechs Figuren ist unverändert (`tools/measure_ladder.gd -- 1 0`).

### Etappe 2: Runen und Spielstand 27 (29.11.2026)

Bewusst anders als im PRD:
- **Der Preis einer Rune steht getrennt von ihrer Wirkung** (`SupportRuneDef.damage_cost_percent_by_level`
  und `cooldown_cost_percent_by_level`), nicht als negativer `DamageBonusEffect` in
  `effects_by_level`. So kann der Blutpakt den Preis erlassen und die Oberfläche ihn nennen, ohne
  die Effekte zu durchsuchen.
- **Item-IDs:** Unterstützungs-Runen `rune_<id>_<stufe>`, Fertigkeits-Runen `skill_rune_<id>` (sie
  haben keine Stufe).
- **Runen sind stapelbare Items** (`RuneItemDef extends StackableItemDef`, Kategorie Material):
  Sie liegen im Lager und in Taschen, die Material annehmen, nie im aktiven Raster.
- **Der Starter-Stab kommt nicht aus der Migration, sondern aus `StaffStarter.ensure`:** Wer keinen
  Stab besitzt, bekommt ihn beim Anlegen und bei jedem Laden (aktives Raster, sonst Lager). Passt
  er nirgends hin, versucht es das nächste Laden wieder; ein eigener Merker wie bei den
  Starter-Stationen ist nicht nötig. Wer keine Fertigkeits-Rune besitzt, bekommt sie in den Stab.
  Dasselbe läuft nach „Fortschritt zurücksetzen“ und „Neustart“ (die Runen gehen dort mit dem
  Inventar).
- **Runen-Stapel lassen sich zerstören** (Rechtsklick wie bei Relikten), sonst gäbe es für
  `RUNE_LAST_SKILL` keinen Fall. Verkaufen und Einschmelzen gibt es für Runen nicht.
- **Feuerring:** Die Stufen 1/2/3 schalten 1/2/4 Stufen der vorhandenen Ring-Tabelle frei
  (±45°, ±90°, ±135°, 180°). Zwei Feuerringe im Resonanz-Stab zählen ihre Stufen zusammen.
- **Weitere Fehlercodes:** `RUNE_UNKNOWN_STAFF`, `RUNE_NOT_OWNED`, `RUNE_UNKNOWN_SLOT`,
  `RUNE_SLOT_EMPTY`, `SAVE_INVALID_STAFF_RUNES`.
- `FoundItems`: Der Starter-Stab gilt als bekannt (er ist kein verdecktes Beutestück).
- Der Test-Inhalt (`SaveFixture.load_content`) hat keinen Starter-Stab, so wie er schon eigene
  Starter-Items hat; den Starter-Stab prüfen die Tests mit dem echten Inhalt.

Die Migration 26 → 27 leert `passive_nodes` schon jetzt, der neue Baum kommt erst in Etappe 6.
Unbekannte Knoten-IDs fallen beim Laden ohnehin heraus (`PassiveAllocation.keep_connected`).

### Etappe 3: Runen wirken, Start-Sperre, Budget-Quelle (29.11.2026)

Bewusst anders als im PRD:
- **Schadens-Preise addieren sich** (wie im PRD: `DamageBonusEffect` mit negativem Wert in derselben
  Summe wie alle Zuschläge). Drei Preis-Runen der Stufe 3 kämen so auf −95 %. Deshalb fällt der
  Schaden einer Fähigkeit nie unter `UpgradeLimits.min_damage_factor` (neu, Startwert 0,1), im
  Dungeon und in der Arena.
- **Der Tag-Filter von `DamageBonusEffect` heißt `affected_tags`** und passt, wenn mindestens ein
  Tag stimmt (wie bei `AreaBonusEffect`), damit „Schaden mit Flächen und Auren“ ein Effekt ist.
- **Aufschlag auf die Abklingzeit:** `CooldownCostEffect` (neu, steht in keiner `.tres`). Der
  `StaffLoadout` addiert die Aufschläge aller wirkenden Runen und erzeugt einen Effekt.
- **Reihenfolge der Effekte am Feuerball:** Runen → Schlüsselknoten → Talente → Lauf-Upgrades
  (`GameState.get_mastery_effects`); bisher standen die Talente vor den Schlüsselknoten.
- **Die Grenze von 8 zusätzlichen Geschossen** (`UpgradeLimits.max_additional_projectiles`) galt
  bisher nur für den Fächer. Sie gilt jetzt für Fächer und Ring zusammen (PRD 9.5), auch für die
  Karten, solange es sie noch gibt.
- **Start-Fähigkeit:** `RunUpgradeState.configure` bekommt sie als Parameter (die Klasse liegt an
  der gdlint-Grenze von 20 öffentlichen Funktionen), die Welt reicht
  `GameState.get_start_ability_id()` durch.
- **Start-Sperre:** `GameState.check_run_start()`; der Dungeon zeigt den Grund in der Statuszeile
  und im Tooltip des Knopfs, die Boss-Auswahl in einem Label über dem Knopf.
- **Referenzfiguren** tragen Stab und Runen schon jetzt als Felder (`staff_item_id`,
  `staff_quality`, `skill_rune_id`, `support_runes`); belegt werden sie in Etappe 9. Bis dahin
  hat „Stab und Runen“ bei allen sechs Figuren 0 %.
- In die Spielerstärke gehen nur `power_dps_factor_by_level` und die Faktoren der
  Stabeigenschaft ein (Zielwerte 1,10 / 1,18 / 1,28 und 1,10; Blutpakt vorläufig 1,25).

### Etappe 3a: Lehrmeister, Resonanz, Blutpakt (29.11.2026)

Wie im PRD, ohne Kampfcode. Der Lebenspreis des Blutpakts steht als Prozent-Wert auf `MAX_HP` in
den Endwerten (`StaffLoadout.with_percent_stats`, addiert zu den Prozent-Werten der
Schlüsselknoten); die Grenzen der Charakterwerte halten das Leben über 0. In der Aufteilung der
Stärke zählt er zur Quelle „Stab und Runen“ (`PowerBreakdown` bekommt dafür die Endwerte mit Stab
als eigenen Schritt). Im Resonanz-Stab wirkt eine zweite Rune Glutbersten nicht (die Explosion
gibt es nur einmal), hat aber auch keinen Preis.

### Etappe 3b: Salve und Brennglas (29.11.2026)

Beide Eigenschaften kommen als Effekt aus dem `StaffLoadout` (`VolleyCastEffect`,
`FocusedProjectilesEffect`, stehen in keiner `.tres`) und laufen durch dieselbe Summe wie alle
Effekte; Welt und Arena brauchen keine eigene Verdrahtung, und die Simulation bekommt sie von
selbst.
- **Salve:** `CastPattern` (Domain) entscheidet die Abklingzeit nach jedem Schuss. Bewusst anders
  als der Wortlaut „lädt dreimal so lang“: Nach der Salve lädt der Stab 3 × Abklingzeit **minus**
  die beiden kurzen Abstände, damit über eine Salve genau so viel Zeit vergeht wie für drei
  gleichmäßige Schüsse (Prüfschritt „gleicher Schaden pro Sekunde“). Ist die Abklingzeit kürzer
  als der Abstand der Salve, gilt die Abklingzeit. Der Schadensbonus (+15 %) zählt in dieselbe
  Summe wie alle Schadens-Zuschläge.
- **Brennglas:** `AbilityProjectilePlan.delay_ms`; die gebündelten Geschosse haben Winkel 0 und
  starten je `shot_delay_ms` (Startwert 80 ms) nacheinander. In der Arena zählt jedes als eigener
  Feuerball (Treffer und Fehlschuss), anders als der Zwilling des Zwillingsfeuers.

### Etappe 4: Runen-Fenster, Regeln, Enzyklopädie (30.11.2026)

Vorher `ui-ux-pro-max` befragt (Ziehen braucht eine Alternative mit einem Klick; gesperrte Knöpfe
müssen als gesperrt erkennbar sein); geprüft mit `tools/screenshot.gd` in 1920×1080 und 1280×720.

Bewusst anders als im PRD:
- **Kein eigener Reiter im Verbessern-Fenster.** Das Fenster hat keine Reiter. Ein Stab hat weder
  Werte noch Stufen, deshalb zeigt es bei einem gewählten Stab an dieser Stelle sein Runen-Fenster
  (`RunePanel`). Im Charakter-Screen öffnet der Knopf „Runen im Stab“ dasselbe Fenster als Popup
  für den Stab im aktiven Raster.
- **Herausnehmen mit Linksklick** auf den belegten Platz (nicht Rechtsklick), Einsetzen per Klick
  auf die Rune (erster freier Platz) oder per Ziehen auf einen Platz.
- **Runen-Symbole sind vorerst gezeichnet** (`RuneIcon`: rund = Fertigkeit, eckig = Unterstützung,
  Punkte = Stufe), bis Etappe 8 die Bilder bringt.
- **Die Änderung des Schadens pro Sekunde** im Fenster ist das Produkt der gemessenen Faktoren der
  wirkenden Runen (`power_dps_factor_by_level`), dieselbe Zahl wie in der Spielerstärke.
- **Begriffe** stehen als `RuneUiConfig.info_terms` auf der Seite „Stäbe und Runen“ (mit „i“),
  nicht als `StatTermDef` in der `AbilityListUiConfig`: Deren Pflichtfelder („wirkt auf“, „erhöht
  durch“) passen nicht. Schlüsselknoten und Fassung folgen mit dem Baum (Etappe 6).
- Die Seite steht im Regeln-Fenster des Dungeons **und** in der Enzyklopädie (eigenes Kapitel
  „Stäbe und Runen“). Jeder Stab und jede Rune hat einen eigenen Abschnitt; die Enzyklopädie
  verdeckt Boss-Stäbe und Runen, die der Spieler noch nie hatte, als „???“ (`FoundItems` merkt
  jetzt auch Runen).
- Dev: `GameState.add_debug_runes`. Die Oberfläche des Item-Gebers folgt in Etappe 5.

### Etappe 5: Runen-Quellen, Verschmelzen, Karten entfernt (30.11.2026)

- **Quellen** wie im PRD (`RuneDropConfig`): Silber-Truhe 15 %, Gold-Truhe 50 %, Boss-Sieg 25 %
  (ab Boss-Stufe 3 Stufe 2), alle sieben Unterstützungs-Runen gleich wahrscheinlich. Händler:
  Durchbohren, Schnelle Geschosse, Schwere Glut auf Stufe 1 für je 120 Gold. Die Runen der Truhen
  haben einen eigenen Zufall je Lauf (`RUNE_SEED_OFFSET`), damit sich die übrigen Würfe eines
  Laufs mit gleichem Seed nicht verschieben. Die Boss-Rune wird mit dem Material des Bosses
  gebucht.
- **Verschmelzen** (`RuneMerge`): 3 gleiche → 1 der nächsten Stufe, kostet 1 Kupferbarren, gibt
  10 Juwelier-EP (Startwert in `RuneConfig`). Bewusst anders: Der Knopf „Verschmelzen“ steht in
  der Runen-Liste des Runen-Fensters, nicht in der Juwelier-Station (dort gibt es keinen Platz für
  Runen, und der Spieler hat die Runen im Runen-Fenster vor sich). Zusätzlicher Fehlercode
  RUNE_MERGE_MISSING_MATERIALS (der Barren fehlt); das PRD nennt nur drei Codes.
- **Karten entfernt:** `multi_shot`, `fireball_piercing`, `fireball_directional_ring` sind aus
  `dungeon_abilities.tres` heraus. Oberflächen-Tests, die sie als Beispielkarte nutzten, bauen sie
  in `tests/config/dungeon/former_card_fixture.gd` nach; die Effekt-Klassen leben in den Runen
  weiter. Das Kartenbild `assets/upgrade_cards/mehrfachschuss_feuerbaelle.png` ist damit unbenutzt
  (nicht gelöscht).
- **Offen für Etappe 9:** was die drei Karten einem Spieler ohne Runen fehlen (Frage an Daniel).
- Aufgefallen: `test_debug_simulation_window.gd` ist in einem Teil-Lauf einmal mit Exit 139
  abgestürzt (Hintergrund-Thread), danach in drei Läufen nicht mehr. Nicht von dieser Etappe.

### Etappe 6: Neuer Passivbaum (30.11.2026)

In drei Teilen: 6a Generator und Inhalte, 6b Effekte für alle Fähigkeiten, 6c Fassungen.

Bewusst anders als im PRD:
- **Zwei Wegabstände statt einem.** Mit dem Startwert aus CFBTS (`path_spacing` 95) hätte der Baum
  369 Knoten. Mit einem einzigen größeren Abstand (190) wären es 257 Knoten, aber ein
  Schlüsselknoten läge nur 14 bis 16 Punkte vom Start. Jetzt: `path_spacing` 350 für die Wege im
  Ring, `radial_path_spacing` 125 für die Wege nach außen. Ergebnis: **253 Knoten**, ein
  Schlüsselknoten liegt **18 bis 19 Punkte** vom Start (beides wie im PRD). Im inneren Ring sind
  Nachbar-Cluster dadurch direkt verbunden (kein Wegknoten dazwischen).
- **Der Sektor eines Clusters steht in der Config** (`PassiveClusterDef.zone`) und ergibt sich
  nicht aus dem Winkel: Der mittlere Ring hat drei Cluster der Zerstörung bei 45° Abstand, das
  passt in keinen 60°-Sektor. Ein Test prüft, dass jeder Cluster in der Richtung seines Sektors
  liegt. Winkel: Ring 1 bei 270/330/30/90/150/210°, Ring 2 in 45°-Schritten ab 0° (Fokus), Ring 3
  in 36°-Schritten ab 18° (Sturmruf).
- **Sektoren als eigene Resource** (`PassiveZoneDef`: Name, Farbe, Winkel, Leitwert) statt
  `zone_angles` und `way_bonus_by_zone` als Dictionaries.
- `PassiveNodeBonus` hat zusätzlich `display_name` und `description` (Text eines Knotens mit
  Effekt, z. B. „+1 % Schaden mit Geschossen“; Regel 12: Beschreibungen in der Config).
- **Weg-IDs:** im Ring `way:<kleinerer Winkel>:<größerer Winkel>:<n>`, nach außen
  `way:<innen>:<außen>:<n>`, zum Schlüsselknoten `way:<cluster>:<schlüsselknoten>:<n>`, vom Start
  `way:start:<cluster>:<n>`. Eine Fassung ersetzt den Knoten 0 ihres Wegs.
- `PassiveTree.path_to` (kürzester Weg) gibt es schon jetzt, weil Tests und Referenzfiguren ihn
  brauchen; die Ansicht nutzt ihn ab Etappe 7.
- **Referenzfiguren (Zwischenstand bis Etappe 9):** neue Knotenlisten mit derselben Punktzahl
  (14 / 28 / 35 / 35 / 50). Stärke vorher → jetzt: Normales Gear 189 → 163, Viel gegrindet 202 →
  195, Mittleres Gear 335 → 324, Deathknight-Gear 420 → 407, Endgear 548 → 548 (Passivbaum 11,0 %,
  Talente 19,9 %, wie vorher). Frühe Punkte sind im neuen Baum schwächer, weil das Inferno
  (Angriff) jetzt im äußeren Ring liegt. Keine Grenze und kein Knotenwert wurde dafür geändert;
  alle Tests der Simulation blieben grün. Etappe 9 baut die Figuren neu.
- **Effekte für alle Fähigkeiten (7.4):** `GameState.get_passive_effects()` liefert alles,
  `get_passive_effects_for(ability)` das Passende für eine Fähigkeit, die nicht die Fertigkeit des
  Stabs ist. Gefiltert wird nach den Tags der Fähigkeit (`AbilityStats.filter_by_tags`). Vorher
  bekam die Fertigkeit des Stabs jeden Effekt ungefiltert; jetzt erreicht „Schaden mit Flächen“
  kein Geschoss mehr. Der Aufsammelradius der Knoten wirkt in `DungeonRunLoot`.
- **Spielerstärke:** Sie misst weiter nur die Fertigkeit des Stabs. Flächen-Knoten zählen dort mit
  einem Schätzfaktor (`power_dps_factor`: kleine Knoten 1,003, Flächenglut 1,02, Feuersbrunst
  1,03, Aschenmeer 1,3). Das sind Startwerte für Etappe 9. Knoten für Geschosstempo und
  Aufsammelradius zählen nicht in die Stärke.
- **Simulation:** Feuerwelle, Flammenmantel und Meteorschauer bekommen die Baum-Effekte auch dort.
  Den Aufsammelradius bildet die Simulation nicht ab (gab es dort auch vorher nicht).
- **Fassungen (7.7):** wie im PRD unter dem Halter `tree:<fassung>` in `RelicHoldings.item_sockets`.
  Ob eine Fassung vergeben ist, liest die Regel aus den gespeicherten Knoten. Der Juwelier listet
  vergebene Fassungen unter den Items; eine nicht vergebene Fassung erscheint dort nur, wenn noch
  ein Relikt darin steckt (damit man es herausholen kann). **Offen bis Etappe 7:** die Fassung im
  Baum eckig zeichnen und das Relikt als Stein und im Tooltip zeigen.
- Der kleinste Zoom der Baum-Ansicht ist 0,12 statt 0,3, damit der größere Baum ins Fenster passt.

### Etappe 7: Passivbaum-Ansicht (30.11.2026)

Vorher `ui-ux-pro-max` befragt (Suche: bei null Treffern nicht leer bleiben, sondern sagen, was sich
suchen lässt, und beim Tippen suchen; nichts Wichtiges nur über Hover; wenige bewegte Elemente,
Dauer aus gemeinsamen Werten). Geprüft mit `tools/screenshot.gd` in 1920×1080 und 1280×720
(Übersicht, Suche, Weg-Vorschau).

- **Suche:** `PassiveSearch` liest Name, Werte (wie im Infokasten) und Beschreibung. Daneben steht
  die Zahl der Treffer; ohne Treffer ein Vorschlag. Erreichbar über die Action `passive_search`
  (Strg+F).
- **Weg-Vorschau und Vergeben:** Ein Linksklick vergibt immer den kürzesten Weg zum Knoten
  (`PassiveAllocation.plan_allocate_path`, ganz oder gar nicht). Reichen die Punkte nicht, nennt
  die Meldung, wie viele der Weg braucht. `allocate_passive_node` (ein Nachbar) gibt es weiter.
- **Wert-Vorschau:** `GameState.preview_passive_nodes` misst die Stärke mit und ohne die Knoten
  (`PlayerPower`, mit Stab, Talenten und Ausrüstung von jetzt). Der Infokasten zeigt nur, was sich
  ändert: Stärke in Punkten, Schaden pro Sekunde und effektives Leben in Prozent, Gewinn grün,
  Verlust rot. Bewusst anders: Knoten, die die Stärke nicht kennt (Geschosstempo,
  Aufsammelradius), zeigen keine Vorschau.
- **Orientierung:** Ringlinien bei den Radien der Config, Sektorgrenzen auf den Winkeln der
  Mischzonen, Sektornamen hinter den Schlüsselknoten (in der Farbe des Sektors, nie kleiner als 13
  Pixel). Beim Öffnen passt der Baum samt Namen ins Fenster.
- **Fassungen** sind eckig; ein Relikt darin zeigt die Ansicht als Stein in der Farbe seiner Stufe,
  der Infokasten nennt Relikt, Wurf und Wirkung. Bewusst anders: Der Stein ist in der Ansicht
  selbst gezeichnet (sechseckig wie `RelicGemIcon`), nicht als eigenes `RelicGemIcon`-Control, weil
  die Ansicht alles in einem Durchgang zeichnet.
- **Rückmeldung:** Jeder Knoten eines neu vergebenen Wegs bekommt Lichtring und Funken; Dauer und
  Helligkeit aus der `UiMotionConfig` (`flash_duration_s`, `flash_brightness`), Zahl und Weite der
  Funken aus der `PassiveTreeUiConfig`. Mit „Animationen reduzieren“ nichts davon.
- Gezeichnet wird nur, was im Fenster liegt (Knoten, Scheiben, Verbindungen).

### Etappe 8: Item-Bilder (30.11.2026)

Vorher `ui-ux-pro-max` befragt (Bilder mit ihrem Behälter skalieren und nie verzerren, keine
übergroßen Dateien). Geprüft mit `tools/screenshot.gd` in 1920×1080 und 1280×720 (aktives Raster
mit gedrehten Teilen, Lager mit allen Ausrüstungsarten und Stäben).

- **Werkzeug und Bilder** kamen vom Nebenbranch `staebe-bilder` (zwei Commits, per Cherry-Pick):
  `tools/item_art/` (Zeichencode nach CFBTS, statisch typisiert), `tools/bake_item_icons.gd` und 59
  PNGs unter `assets/items/equipment/` (31 Ausrüstungsteile, 6 Stäbe, 22 Runen; 88 Pixel je Zelle).
- **Bewusst anders:** Die Formbilder stehen in einer eigenen Datei `item_art_icons.tres`
  (`ItemIconConfig.equipment_art`), nicht in `item_icon_config.tres`, damit 59 Einträge nicht in
  der großen Liste landen. Die alten Einträge `equip-head`, `equip-ring` usw. bleiben stehen
  (unbenutzt außer `equip-frame`).
- **Bewusst anders:** Der Schalter `inventory_labels` gilt weiter so, wie der Code ihn schon
  kannte: Schriftzug und Farbe nur für Items **ohne** Bild. Ausrüstung, Stäbe und Runen haben jetzt
  ein Bild und zeigen es deshalb immer; Rahmen, Taschen und Stationen zeigen weiter ihren
  Schriftzug. Das PRD nennt den Schalter „Name statt Bild“; so gelesen hätte bei eingeschaltetem
  Schalter (Standard) niemand die neuen Bilder gesehen. Der Name eines Teils steht im Infokasten.
- Das Bild dreht und spiegelt sich mit dem Item (`ShapeUtil.build_image_transform`, dieselbe
  Reihenfolge wie `transform_cells`: erst spiegeln, dann drehen). Formbilder werden weich
  gezeichnet, die Pixel-Art der Rohstoffe bleibt scharf.
- Runen-Symbole im Runen-Fenster nutzen jetzt die Bilder; die gezeichnete Form bleibt als Ersatz.
- Tests: jedes Ausrüstungsteil hat ein eigenes Bild in der Größe seiner Form; in leeren Zellen
  sind höchstens 2 % der Pixel gezeichnet, in belegten mindestens 2 %.
- Laut dem Agenten, der gezeichnet hat, am schwächsten: Schultern, Kupferhut, Beinschienen. Im
  Raster sind sie gut zu erkennen; nachzeichnen ginge über `tools/bake_item_icons.gd`.

### Etappe 9: Balancing (30.11.2026)

**Stand: gemessen und eingestellt; die Zielstärken der Bosse und die empfohlene Stärke der
Dungeon-Stufen sind unverändert und warten auf Daniels Freigabe (PRD 9.4, Schritt 5).**

**Messweg (PRD 9.2).** `tools/measure_runes.gd` lässt die Figur „Deathknight-Gear“ mit dem
Lehrlingsstab gegen den Warlock (Stufe 1, 300 Kämpfe) und in die Krypta (Stufe 1, 8 Läufe von 120 s)
laufen, einmal ohne und einmal mit der Rune, und teilt den ausgeteilten Schaden pro Sekunde. Die
Figur ist dabei unverwundbar (1 000 000 Leben) und zieht keine Karten, sonst misst man Rauschen
statt Runen. Der Faktor einer Rune ist das Mittel aus Boss und Dungeon. Eingestellt wurde über den
Preis, bis der Faktor am Zielwert lag (10 / 18 / 28 %).

| Rune | Preis je Stufe | Faktor Stufe 1 | Stufe 2 | Stufe 3 |
|---|---|---|---|---|
| Mehrfachprojektile | −47 / −50 / −55 % Schaden (PRD: 30 / 40 / 30) | 1,09 | 1,20 | 1,28 |
| Durchbohren | −23 / −24 / −21 % Schaden (PRD: keiner) | 1,12 | 1,22 | 1,30 |
| Feuerring | −41 / −44 / −45 % Schaden (PRD: 25 / 35 / 45) | 1,12 | 1,20 | 1,29 |
| Glutbersten | −34 / −33 / −30 % Schaden (PRD: keiner) | 1,10 | 1,18 | 1,29 |
| Schnelle Geschosse | keiner | 1,12 | 1,18 | 1,24 |
| Schwere Glut | +15 / +20 / +25 % Abklingzeit | 1,10 | 1,16 | 1,24 |
| Schnellfeuer | −5 / −10 / −16 % Schaden (PRD: 10 / 15 / 20) | 1,10 | 1,19 | 1,28 |

| Stabeigenschaft | Faktor | Anmerkung |
|---|---|---|
| Lehrmeister | 1,00 | Zählt über die höhere Stufe der Runen, nicht über einen eigenen Faktor. |
| Resonanz | 1,00 | Gemessen 0,99: Die zweite gleiche Rune bringt nicht mehr als eine andere Rune. Ziel waren rund 10 %. Offen für Daniel. |
| Salve | 1,08 | |
| Brennglas | 1,07 | Dafür `extra_damage_percent` von 30 auf 46 gehoben. |
| Blutpakt | 1,50 | Keine Preise; dazu −15 % Leben je Rune. Der Wert hängt von den Runen ab: Mit sechs Aufbauten gemessen liegt der Schaden beim 1,07- bis 1,50-Fachen dessen, was die Faktoren der Runen erwarten lassen; die Stärke rechnet mit dem höchsten. |

**Bewusst anders als im PRD:**
- **Durchbohren und Glutbersten haben einen Schadens-Preis.** Ohne Preis lagen sie in der Messung
  weit über dem Zielwert; der Preis bringt sie auf die Zielwerte.
- **Die Schadens-Preise mehrerer Runen multiplizieren sich** (`DamagePriceEffect`), statt sich als
  negativer `DamageBonusEffect` zu addieren (PRD 5.4). Addiert lagen drei Runen über 100 %
  (Durchbohren, Mehrfachprojektile und Glutbersten auf Stufe 3: 106 %), und im Boss-Kampf blieb kein
  Schaden übrig. Das fiel erst in der Nachher-Messung auf. Jetzt bleibt bei 30 % und 50 % ein Rest
  von 35 %. Zuschläge (Schwere Glut, Karten) addieren sich weiter untereinander; die Preise nehmen
  ihren Anteil vom Ergebnis. Die Alternative wäre: Preise addieren, dafür Durchbohren und
  Glutbersten ohne Preis und mit schwächerer Wirkung, und jede Rune neu messen.
- **Die Boss-Simulation hält die Untergrenze des Schadens ein** (`UpgradeLimits.min_damage_factor`),
  wie die Arena es schon tat.
- **Ein Geschoss, das schon getroffen hat, ist kein Fehlschuss** (`BossFireballVolley`): Mit
  Durchbohren flog jeder Feuerball nach dem Treffer aus der Arena und heilte den Warlock; kein Kampf
  endete mehr. Geschosse, die nichts treffen, heilen ihn weiter (PRD 5.6, gewollt).
- **Endgear trägt nicht die Runen aus der PRD-Tabelle, sondern den Aufbau, der in der Simulation am
  stärksten ist:** Eisenstab der Salve als Meisterwerk (3 Plätze) mit Schwere Glut, Schnellfeuer und
  Schnelle Geschosse auf Stufe 3. Das Knochenzepter (Blutpakt) bringt Endgear höchstens 11,5 % (es
  kostet 45 % Leben).
- **Keine Referenzfigur trägt Mehrfachprojektile oder Feuerring.** Jedes Geschoss, das vorbeifliegt,
  heilt den Warlock und den Deathknight (je 2 % ihres Lebens; der Seelenhirte nicht). Mit
  Mehrfachprojektile gewann die Figur „Deathknight-Gear“ gegen den Warlock 1 keinen von 20 Kämpfen
  (rund 2 900 Fehlschüsse je Kampf), ohne die Rune 19 von 20. Ein Test hält das fest.
- **Knoten gesenkt, damit die stärkste Belegung unter 12 % bleibt (Regel 13):** kleine
  Geschoss-Knoten +0,5 % (Startwert 1 %), Zielwasser +3 % (4 %), Meisterschütze +4 % (6 %),
  Scharfschütze +16 % / −16 % (25 %). Flächen-Knoten zählen in der Stärke mit dem halben Prozentwert
  (PRD 9.2).
- **Das Produkt der Faktoren überschätzt ganze Aufbauten.** Drei Runen der Stufe 3 sind nach den
  Einzel-Faktoren rund das 2,0-Fache; gemessen sind es 1,2 bis 1,8 (Tabelle unten). Die Stärke und
  der Anteil „Stab und Runen“ sind damit eine Obergrenze.

**Ganze Aufbauten** (drei Runen Stufe 3 gegen den leeren Stab, `measure_runes.gd -- 300 8 Aufbau`):

| Aufbau | Runen | Boss | Dungeon | Mittel |
|---|---|---|---|---|
| Horde | Durchbohren, Mehrfachprojektile, Glutbersten | 0,74 | 1,71 | 1,22 |
| Einzelziel | Schwere Glut, Schnellfeuer, Schnelle Geschosse | 2,00 | 1,65 | 1,83 |
| Ring | Feuerring, Glutbersten, Durchbohren | 0,72 | 1,74 | 1,23 |
| Fächer | Mehrfachprojektile, Schwere Glut, Schnellfeuer | 1,53 | 1,84 | 1,68 |
| Durchschlag | Durchbohren, Schwere Glut, Schnelle Geschosse | 1,22 | 1,95 | 1,58 |
| Explosion | Glutbersten, Schwere Glut, Schnellfeuer | 1,76 | 1,73 | 1,74 |

Im Dungeon liegt der stärkste Aufbau 10 % über dem Mittel (erlaubt 25 %,
`SimulationAssumptionsConfig.rune_build_max_above_mean`).

**Budget.** Grenzen seit dieser Etappe 0,55 / 0,18 / 0,12 / 0,15 (`balancing_ladder.tres`, Vorgaben
der Klasse, `test_power_budget_limits.gd`, Regel 13 in `CLAUDE.md`). Endgear mit der stärksten
Knotenliste der Suche (`tools/find_passive_build.gd`, Schlüsselknoten Scharfschütze): Ausrüstung
50,5 %, Talente 17,1 %, Passivbaum 11,8 %, Stab und Runen 13,3 %. Mit den drei Runen der höchsten
Faktoren wären es 14,8 %; kein Stab kommt über 15 %, auch nicht das Knochenzepter als Meisterwerk
mit vier Plätzen (11,1 %; mit drei Plätzen 11,5 %, die vierte Rune kostet dort mehr Leben, als
sie bringt).

**Nachher-Messung** (`measure_ladder.gd -- 100 5`, wie Etappe 0):

| Figur | Stärke | mit Talenten | DPS | EHP | Grundwerte | Ausrüstung | Passivbaum | Talente | Stab und Runen |
|---|---|---|---|---|---|---|---|---|---|
| Kein Gear | 100 | 100 | 2.10 | 100 | 100,0 % | 0,0 % | 0,0 % | 0,0 % | 0,0 % |
| Normales Gear | 177 | 186 | 4.02 | 180 | 53,9 % | 26,5 % | 10,5 % | 3,6 % | 5,5 % |
| Viel gegrindet | 218 | 229 | 6.12 | 180 | 43,7 % | 24,2 % | 21,6 % | 3,2 % | 7,3 % |
| Mittleres Gear | 383 | 465 | 13.88 | 327 | 21,5 % | 46,4 % | 15,0 % | 9,9 % | 7,1 % |
| Deathknight-Gear | 499 | 607 | 31.30 | 247 | 16,5 % | 53,9 % | 12,4 % | 9,0 % | 8,1 % |
| Endgear | 850 | 1378 | 71.76 | 555 | 7,3 % | 50,5 % | 11,8 % | 17,1 % | 13,3 % |

| Figur | Krypta 1 | Krypta 2 | Krypta 3 | Krypta 4 | Friedhof 1 | Friedhof 2 | Friedhof 3 | Friedhof 4 | Warlock 1 | Warlock 2 | Warlock 3 | Warlock 4 | Deathknight 1 | Deathknight 2 | Deathknight 3 | Deathknight 4 | Der Seelenhirte 1 | Der Seelenhirte 2 | Der Seelenhirte 3 | Der Seelenhirte 4 |
|---|---|---|---|---|---|---|---|---|---|---|---|---|---|---|---|---|---|---|---|---|
| Kein Gear | 0 % (98 s) | 0 % (107 s) | 0 % (73 s) | 0 % (89 s) | 0 % (96 s) | 0 % (98 s) | 0 % (107 s) | 0 % (88 s) | 0 % · 39 s · 0 % | 0 % · 45 s · 0 % | 0 % · 32 s · 0 % | 0 % · 30 s · 0 % | 0 % · 25 s · 0 % | 0 % · 24 s · 0 % | 0 % · 21 s · 0 % | 0 % · 20 s · 0 % | 0 % · 41 s · 0 % | 0 % · 38 s · 0 % | 0 % · 29 s · 0 % | 0 % · 32 s · 0 % |
| Normales Gear | 0 % (145 s) | 0 % (136 s) | 0 % (135 s) | 0 % (122 s) | 0 % (210 s) | 0 % (152 s) | 0 % (180 s) | 0 % (103 s) | 19 % · 53 s · 16 % | 0 % · 57 s · 0 % | 0 % · 46 s · 0 % | 0 % · 46 s · 0 % | 0 % · 25 s · 0 % | 0 % · 24 s · 0 % | 0 % · 21 s · 0 % | 0 % · 20 s · 0 % | 0 % · 69 s · 0 % | 0 % · 64 s · 0 % | 0 % · 52 s · 0 % | 0 % · 44 s · 0 % |
| Viel gegrindet | 0 % (173 s) | 0 % (154 s) | 0 % (119 s) | 0 % (97 s) | 20 % (152 s) | 20 % (137 s) | 0 % (196 s) | 0 % (106 s) | 52 % · 41 s · 33 % | 4 % · 49 s · 17 % | 0 % · 45 s · 0 % | 0 % · 42 s · 0 % | 1 % · 75 s · 19 % | 0 % · 64 s · 0 % | 0 % · 21 s · 0 % | 0 % · 20 s · 0 % | 0 % · 55 s · 0 % | 0 % · 64 s · 0 % | 0 % · 51 s · 0 % | 0 % · 44 s · 0 % |
| Mittleres Gear | 80 % (187 s) | 0 % (183 s) | 20 % (291 s) | 40 % (214 s) | 100 % | 100 % | 80 % (268 s) | 80 % (246 s) | 99 % · 27 s · 67 % | 85 % · 41 s · 44 % | 12 % · 47 s · 38 % | 4 % · 48 s · 12 % | 74 % · 113 s · 38 % | 20 % · 91 s · 21 % | 3 % · 61 s · 15 % | 2 % · 52 s · 14 % | 6 % · 73 s · 17 % | 0 % · 70 s · 0 % | 0 % · 67 s · 0 % | 0 % · 60 s · 0 % |
| Deathknight-Gear | 0 % (112 s) | 0 % (124 s) | 0 % (145 s) | 0 % (121 s) | 100 % | 100 % | 100 % | 100 % | 98 % · 12 s · 84 % | 95 % · 22 s · 59 % | 71 % · 24 s · 51 % | 47 % · 25 s · 33 % | 100 % · 53 s · 92 % | 94 % · 56 s · 70 % | 80 % · 59 s · 58 % | 60 % · 62 s · 47 % | 94 % · 47 s · 51 % | 33 % · 59 s · 21 % | 0 % · 39 s · 0 % | 0 % · 40 s · 0 % |
| Endgear | 20 % (186 s) | 20 % (152 s) | 20 % (171 s) | 0 % (161 s) | 100 % | 100 % | 100 % | 100 % | 100 % · 7 s · 100 % | 100 % · 18 s · 91 % | 100 % · 20 s · 82 % | 100 % · 24 s · 74 % | 100 % · 40 s · 86 % | 99 % · 42 s · 77 % | 96 % · 44 s · 66 % | 89 % · 47 s · 68 % | 100 % · 35 s · 91 % | 100 % · 57 s · 71 % | 90 % · 70 s · 40 % | 25 % · 84 s · 19 % |

**Vorher gegen Nachher (Stärke im Boss-Kampf / mit Talenten):** Kein Gear 100 / 100 → 100 / 100,
Normales Gear 189 / 198 → 177 / 186, Viel gegrindet 202 / 212 → 218 / 229, Mittleres Gear 335 / 407
→ 383 / 465, Deathknight-Gear 420 / 510 → 499 / 607, Endgear 548 / 894 → 850 / 1378 (+55 %, das PRD
rechnete mit +52 %).

**Die drei entfernten Karten** (Krypta 1 und Friedhof 1, je 15 Läufe, mit und ohne die drei Karten
im Pool): „Kein Gear“ merkt nichts (stirbt nach rund 100 s, bevor die Karten zählen; 4,8 gegen 4,6
und 2,9 gegen 3,3 Schaden je Sekunde). „Normales Gear“ verliert in der Krypta 14 % Schaden je
Sekunde (16,3 → 14,1; erreichte Zeit 180 s → 162 s), im Friedhof 26 % (23,7 → 17,7; 219 s → 203 s).
Ohne jede Rune (der Spieler direkt nach dem Update) wiegen die Karten schwerer: „Normales Gear“ ohne
Rune macht in der Krypta 13,2 statt 19,2 Schaden je Sekunde (−32 %, 175 s statt 191 s), im Friedhof
11,2 statt 19,1 (−41 %, 164 s statt 180 s). „Mittleres Gear“ ohne Rune schafft den Friedhof 1 mit
und ohne Karten in 15 von 15 Läufen.

**Die Dungeon-Spalten hängen an der Wahl der Runen, nicht nur am Balancing.** Krypta, 10 Läufe je
Stufe, Endgear: mit den eingecheckten Runen (Einzelziel) 2 / 2 / 2 / 0 geschafft, mit Durchbohren,
Schwere Glut und Schnelle Geschosse 9 / 5 / 7 / 10, mit dem Fächer 10 / 6 / 4 / 3. Deathknight-Gear
schafft die Krypta mit keinem Aufbau (Blutpakt: 45 % weniger Leben). Eine empfohlene Stärke der
Dungeon-Stufen lässt sich aus der Nachher-Tabelle deshalb nicht ableiten. Dazu kommt der neue Baum:
„Normales Gear“ fiel von 189 auf 177, weil 14 Punkte im neuen Baum weniger bringen (Passivbaum
20,2 % → 10,5 %).

**Aufbauten im Knochenzepter (Blutpakt, ohne Preise)**, gegen den leeren Stab: Horde 2,29,
Einzelziel 2,43, Ring 2,18, Fächer 3,04, Durchschlag 1,99, Explosion 2,91 (Mittel aus Boss und
Dungeon). Das Leben, das der Blutpakt kostet, steckt nicht in diesen Zahlen.

**Runen-Nachschub** (`tools/measure_rune_supply.gd -- 10 500`, Krypta): 0,09 bis 0,14 Runen je Lauf
aus Truhen (0,5 bis 1,1 Truhen je Lauf). Die Figuren verlieren die meisten dieser Läufe, ein
geschaffter Lauf bringt mehr Elites. Händler und Boss (25 % je Sieg, ab Boss-Stufe 3 gleich Stufe 2
= drei Runen der Stufe 1) sind nicht eingerechnet. Ein voller Stab braucht 27 passende Runen; weil
sieben Runen gleich häufig fallen, sind es im Mittel 54 Funde, bis irgendwelche drei Runen je
neunmal da sind, und 81 Funde für drei bestimmte (mit viertem Platz 61 und 86). Allein aus Truhen
wären das rund 400 bis 900 Läufe.

**Nicht gemessen:** die vier Fassungen (PRD 7.7). Die Simulation kennt keine Relikte (weder
`RunModifiers` noch die Verhalten der Relikte); dafür müsste sie erst alle Relikt-Wirkungen
nachbauen.

## Elemente und Zustände (PRD_Elemente_Zustaende, ab 03.12.2026)

### Etappe 0: Abschnitt 2 gegen den Code, Vorher-Messung (03.12.2026)

Branch `feat/elemente-zustaende` ab `91d8485f`. Nichts am Code geändert.

**Abschnitt 2 stimmt mit dem Code**, mit diesen Ergänzungen:

- **Tags:** `AbilityTag` liegt in `src/config/dungeon/ability_tag.gd` (PROJECTILE 1, AREA 2, FIRE 4,
  AURA 8, MOVEMENT 16). Die Liste `@export_flags("Projektil:1", …)` steht wörtlich in den fünf
  genannten Dateien. Filter-Masken in den `.tres`: `affected_tags` 1 und 10, `required_tags` 0, 1
  und 10; kein Filter nutzt Feuer.
- **Treffer und Anwendung:** wie beschrieben (Mantel × Versengen × Brennpunkt, dann Schadenszahl, dann
  Versengen, Talent-Marken, Brand, Rückstoß, Aufprall). `ignite` bekommt den Schaden nach allen
  Faktoren.
- **`is_burn = true` setzen vier Stellen, nicht nur die Brand-Takte:** Brand-Takte
  (`enemy_horde.gd`), Takte der Feuerpfützen und die Nachglut-Explosion (`ember_puddle_field.gd`)
  und die Aschefelder (Relikt Aschekrone, `ash_fields.gd`). Nur die Brand-Takte rechnen mit dem
  Schaden **nach** den Gegner-Faktoren. Pfützen und Nachglut rechnen mit dem gewürfelten
  Feuerball-Schaden, die Aschefelder mit dem Schaden der Feuerwelle, beide **vor** den Faktoren. Die
  Begründung in PRD 5.1 („ihr Schaden stammt aus einem Treffer, der ihn schon hatte“) gilt also nur für
  die Brand-Takte. Offene Frage für Etappe 2.
- **Trefferquellen, die PRD 4.1 nicht nennt:** Funkenseelen (`spark_field.gd`), Seelenkette (Relikt,
  `spark_chain.gd`), Explosion von Phönixasche und Phönixfeder (`phoenix_revive.gd`,
  `phoenix_feather_revive.gd`), Aufprall (Talent, `enemy_impact.gd`), Dornen der Glutrüstung
  (`unlocked_abilities.gd`), Kunstwerk-Nova und der Zug des Wirbels (Treffer mit 0 Schaden,
  `artwork_actives.gd`). „Splitter“ aus 4.1 hat keine eigene Erzeugung; vermutlich ist die
  Explosion des Glutbersten (`fireball_flight.gd`) gemeint. Offene Frage für Etappe 1.
- **Gegner:** Die Anzeigenamen heißen „Skelett“ (`skeleton_melee.tres`), „Skelett-Schütze“
  (`goblin_ranged.tres`) und „Schatz-Goblin“ (`treasure_goblin.tres`). `EliteMultipliers` hat
  `hp` 4, `damage` 1,5, `size_scale` 1,75 und `xp_reward` 5.
- **Talentwerte:** Brand 3000 ms, 15 %/s, Takt 500 ms, Lebensraub 0,1; Versengen 3000 ms, 10 %;
  Gegenwind 30 %, 1500 ms; Lauffeuer 2 Ziele.
- **Runen und Händler:** sieben Unterstützungs-Runen plus die Fertigkeits-Rune `fireball`. Der Händler
  hat Durchbohren, Schnelle Geschosse und Schwere Glut der Stufe 1 für je 120 Gold.
- **Zeilen:** `dungeon_world.gd` 997, `boss_arena.gd` 990.
- **Spielstand (A8):** Werte stehen dort als Namen (`ItemRefinement` speichert `StatKey`-Namen), nur
  `frame_types.tres` speichert Zahlen. Neue Werte am Ende von `StatKey` sind damit sicher. **Aber:**
  Rahmen ohne gespeicherten Typ bekommen ihn über `FrameTypeRoll.resolve` fest aus der Instanz-ID
  (`hash(instance_id)` als Seed, Wurf über die Gewichte aller Typen). Kommen die Typen „Weite“ und
  „Nachwirkung“ mit Gewicht dazu, wechseln solche Rahmen ihren Typ. Offene Frage für Etappe 5.
- **Abschnitt 10:** `PlayerPower`, `ReferenceCharacterCalc`, `LadderRow` und die Budget-Tests kennen
  weder `DungeonHitApplier` noch `EnemyDef`, `EnemyHorde` oder die Simulationen. Die Stärke ändert
  sich durch Resistenzen und Zustände also nicht. Die Dungeon-Simulation nutzt dagegen denselben
  `DungeonHitApplier` und wendet auch die Brand-Takte an (`dungeon_run_simulation.gd`), ihre Zahlen
  werden sich ändern.
- **Tests, die die echte `DungeonRunSimulation` laufen lassen:** `test_dungeon_simulation_runner.gd`,
  `test_simulation_damage.gd`, `test_simulation_rules.gd`, `test_simulation_column.gd`. Sie prüfen
  fast nur Verhältnisse und Wiederholbarkeit. Feste Zahlen hat nur
  `test_a_strong_figure_survives_the_short_crypt_reproducibly` (Laufzeit 20 s).
- **PRD-intern:** Abschnitt 8 sagt „vor Etappe 4 prüfen“, die Werte kommen aber erst in Etappe 5.
  Die Prüfung steht oben unter A8.

**Ausgangslage der Tests (`91d8485f`, `tools/run_tests.ps1`):** 9606 Tests, 9600 grün, 4
Risky/Pending, **2 rot**, beide in `test_reference_builds.gd`, bewusst seit dem Hirtenstab (30.11.):
`test_the_budget_figure_carries_the_strongest_staff` (1378 statt 1490) und
`test_no_three_runes_in_any_staff_break_the_budget_of_staff_and_runes` (17,1 % statt höchstens
15 %). Sie warten auf Daniels Werte für die neuen Stäbe. Grenzen und Budget-Figur bleiben unberührt.

**Vorher-Messung** mit Godot 4.7.2, `godot --headless --path . -s res://tools/measure_ladder.gd -- 100 5`
(100 Boss-Kämpfe und 5 Dungeon-Läufe je Zelle, Seeds ab 0, Dauer rund 23 Minuten), wie Etappe 0 und 9
der Stäbe:

| Figur | Stärke | mit Talenten | DPS | EHP | Grundwerte | Ausrüstung | Passivbaum | Talente | Stab und Runen |
|---|---|---|---|---|---|---|---|---|---|
| Kein Gear | 100 | 100 | 2.10 | 100 | 100,0 % | 0,0 % | 0,0 % | 0,0 % | 0,0 % |
| Normales Gear | 177 | 186 | 4.02 | 180 | 53,9 % | 26,5 % | 10,5 % | 3,6 % | 5,5 % |
| Viel gegrindet | 218 | 229 | 6.12 | 180 | 43,7 % | 24,2 % | 21,6 % | 3,2 % | 7,3 % |
| Mittleres Gear | 384 | 467 | 13.99 | 327 | 21,4 % | 46,4 % | 15,0 % | 9,9 % | 7,3 % |
| Deathknight-Gear | 558 | 678 | 31.52 | 306 | 14,8 % | 51,9 % | 12,0 % | 8,7 % | 12,8 % |
| Endgear | 850 | 1378 | 71.76 | 555 | 7,3 % | 50,5 % | 11,8 % | 17,1 % | 13,3 % |

| Figur | Krypta 1 | Krypta 2 | Krypta 3 | Krypta 4 | Friedhof 1 | Friedhof 2 | Friedhof 3 | Friedhof 4 | Warlock 1 | Warlock 2 | Warlock 3 | Warlock 4 | Deathknight 1 | Deathknight 2 | Deathknight 3 | Deathknight 4 | Der Seelenhirte 1 | Der Seelenhirte 2 | Der Seelenhirte 3 | Der Seelenhirte 4 |
|---|---|---|---|---|---|---|---|---|---|---|---|---|---|---|---|---|---|---|---|---|
| Kein Gear | 0 % (98 s) | 0 % (107 s) | 0 % (73 s) | 0 % (89 s) | 0 % (96 s) | 0 % (98 s) | 0 % (107 s) | 0 % (88 s) | 0 % · 39 s · 0 % | 0 % · 45 s · 0 % | 0 % · 32 s · 0 % | 0 % · 30 s · 0 % | 0 % · 25 s · 0 % | 0 % · 24 s · 0 % | 0 % · 21 s · 0 % | 0 % · 20 s · 0 % | 0 % · 41 s · 0 % | 0 % · 38 s · 0 % | 0 % · 29 s · 0 % | 0 % · 32 s · 0 % |
| Normales Gear | 0 % (145 s) | 0 % (136 s) | 0 % (135 s) | 0 % (122 s) | 0 % (210 s) | 0 % (152 s) | 0 % (180 s) | 0 % (103 s) | 19 % · 53 s · 16 % | 0 % · 57 s · 0 % | 0 % · 46 s · 0 % | 0 % · 46 s · 0 % | 0 % · 25 s · 0 % | 0 % · 24 s · 0 % | 0 % · 21 s · 0 % | 0 % · 20 s · 0 % | 0 % · 69 s · 0 % | 0 % · 64 s · 0 % | 0 % · 52 s · 0 % | 0 % · 44 s · 0 % |
| Viel gegrindet | 0 % (173 s) | 0 % (154 s) | 0 % (119 s) | 0 % (97 s) | 20 % (152 s) | 20 % (137 s) | 0 % (196 s) | 0 % (106 s) | 52 % · 41 s · 33 % | 4 % · 49 s · 17 % | 0 % · 45 s · 0 % | 0 % · 42 s · 0 % | 1 % · 75 s · 19 % | 0 % · 64 s · 0 % | 0 % · 21 s · 0 % | 0 % · 20 s · 0 % | 0 % · 55 s · 0 % | 0 % · 64 s · 0 % | 0 % · 51 s · 0 % | 0 % · 44 s · 0 % |
| Mittleres Gear | 20 % (222 s) | 20 % (274 s) | 60 % (202 s) | 40 % (222 s) | 100 % | 100 % | 80 % (270 s) | 100 % | 99 % · 26 s · 70 % | 83 % · 41 s · 44 % | 17 % · 48 s · 34 % | 5 % · 46 s · 15 % | 77 % · 111 s · 42 % | 17 % · 81 s · 17 % | 1 % · 54 s · 2 % | 3 % · 59 s · 21 % | 9 % · 74 s · 15 % | 0 % · 69 s · 0 % | 0 % · 67 s · 0 % | 0 % · 60 s · 0 % |
| Deathknight-Gear | 0 % (105 s) | 0 % (136 s) | 0 % (159 s) | 20 % (161 s) | 100 % | 100 % | 100 % | 100 % | 100 % · 16 s · 87 % | 98 % · 23 s · 68 % | 84 % · 26 s · 47 % | 59 % · 27 s · 41 % | 100 % · 48 s · 90 % | 97 % · 51 s · 78 % | 84 % · 55 s · 60 % | 74 % · 59 s · 53 % | 99 % · 45 s · 65 % | 77 % · 71 s · 25 % | 3 % · 53 s · 11 % | 0 % · 39 s · 0 % |
| Endgear | 20 % (186 s) | 20 % (152 s) | 20 % (171 s) | 0 % (161 s) | 100 % | 100 % | 100 % | 100 % | 100 % · 7 s · 100 % | 100 % · 18 s · 91 % | 100 % · 20 s · 82 % | 100 % · 24 s · 74 % | 100 % · 40 s · 86 % | 99 % · 42 s · 77 % | 96 % · 44 s · 66 % | 89 % · 47 s · 68 % | 100 % · 35 s · 91 % | 100 % · 57 s · 71 % | 90 % · 70 s · 40 % | 25 % · 84 s · 19 % |

Boss-Zellen: Erfolgsquote · Median der Kampfdauer · Restleben bei Sieg. Dungeon-Zellen: Erfolgsquote
(erreichte Zeit bei Niederlage).

**Gegenüber der Nachher-Messung der Stäbe (30.11.):** Kein Gear, Normales Gear, Viel gegrindet und
Endgear sind Zeile für Zeile gleich, die Messung lässt sich also wiederholen. Mittleres Gear (383 →
384) und Deathknight-Gear (499 → 558) haben sich durch `5493a7e9` geändert (Angriffsschaden vom Stab,
Deathknight-Gear ohne „Schnelle Geschosse“).

**Für die Nachher-Messung:** Mit 5 Läufen je Zelle schwanken die Dungeon-Quoten um 20 Punkte je Lauf.
Ob ±25 % Resistenz oder der Basis-Brand dort sichtbar werden, ist offen.

### Etappe 1: Element, Tags Frost und Blitz, ElementConfig, Element jedes Treffers (03.12.2026)

**Fertig:**

- `Element.Kind` (`NONE`, `FIRE`, `FROST`, `LIGHTNING`) in `src/domain/combat/element.gd` mit
  `from_tags`, `count_tags`, `get_tag`. `AbilityTag.Tag` hat `FROST = 32` und `LIGHTNING = 64`; die
  fünf `@export_flags`-Listen nennen „Frost:32“ und „Blitz:64“, `test_ability_tag_flags.gd` vergleicht
  jede Liste mit dem Enum. `AbilityTraits.get_element()` liest das Element aus den Tags,
  `AbilityTraits.validate()` lehnt zwei Element-Tags ab.
- `AbilityHit.element` (Vorgabe `NONE`) und `AbilityHit.set_element_all`. Wer welches Element setzt:
  - **Fähigkeiten mit Tags** aus ihren `traits`: Feuerball über `AbilityStats.compute` →
    `EffectiveAbilityStats.element` (auch in `with_damage_factor`, also Seelenernte, Ruhige Hand,
    Rückwärtsschuss) → `FireballVolley` → `FireballFlight.element` → Haupttreffer und Explosion;
    Splitter erben das Element ihres Feuerballs (`FireballShatter`). Feuerwelle, Flammenmantel
    (samt Leichenzünder und Glutpanzer-Dornen), Meteorschauer, Feuersturm (Takt und Puls),
    Glutbeben (Meteore und Ring) und Weltenbrand in `UnlockedAbilities.advance` (`_with_element`).
  - **Quellen ohne Tags** setzen Feuer im Code: Brand-Takte (`EnemyHorde`), Feuerpfützen und
    Nachglut, Funkenseelen, Phönixasche und Phönixfeder, Aschefelder, Herz des Vulkans,
    Kunstwerk-Treffer (Glutorbit, Rachefeuer, Feuernova, Glutsprung, Phasenglut, alle über
    `ArtworkActives._build_hits`). Die Seelenkette übernimmt das Element ihres Funkens.
  - **Ohne Element:** Aufprall (`EnemyImpact`) und der Zug des Aschenwirbels (Treffer ohne Schaden).
- `ElementConfig` mit drei `ElementDef` (Name, Beschreibung, Akzentfarbe, Symbol) in
  `src/config/combat/element_config.tres`, Feld `element_config` im `GameContent` (Gruppe „Kampf“).
  Farben wie im PRD: Feuer `#ff7a2f`, Frost `#9ff3ea`, Blitz `#f4e04d`.
- `RuneUiConfig.tag_names` nennt auch „Frost“ und „Blitz“: `validate()` verlangt einen Namen je Tag.
- Kein Verhalten geändert: Nichts liest `AbilityHit.element`, die Tags der Fähigkeiten und alle
  Filter-Masken der `.tres` sind gleich geblieben.

**Bewusst anders als im PRD:**

- **„Splitter“ aus 4.1** (offene Frage aus Etappe 0): Gemeint sind die Splitter der Splitterglut
  (`FireballShatter`) und die Explosion des Glutbersten (`FireballFlight.explosion_radius`). Beide
  haben das Element ihres Feuerballs, nicht fest Feuer, damit eine Wechsel-Rune (Etappe 6) sie
  mitnimmt.
- **Quellen ohne Tags** (Pfützen, Brand, Relikte, Funken, Phönix, Kunstwerke) setzen `Element.Kind.FIRE`
  im Code, nicht über ein Config-Feld. Sie sind dem Bild nach Feuer; ein Feld kommt, sobald eine von
  ihnen ein anderes Element braucht.
- **Symbol (`icon`)** der `ElementDef` ist leer und darf es sein: Es gibt noch keine Bilder. Sie
  kommen mit der Optik (Etappe 7/8).
- `element_config` darf im `GameContent` `null` sein (wie `shop_config` oder `runes`), damit die
  kleinen Test-Inhalte gültig bleiben; der echte Inhalt hat sie (Test).
- `test_ability_hit_elements.gd` vergleicht die Dateien in `src/`, die `AbilityHit.create(`
  aufrufen, mit einer festen Liste (16 Dateien). Eine neue Trefferquelle macht ihn rot, bis sie ihr
  Element setzt und dort eingetragen ist.

**Von Claude Code entschieden:**

- Ein Treffer ohne gesetztes Element ist `NONE` (Vorgabe in `AbilityHit`), nicht Feuer. So fällt eine
  vergessene Quelle in Etappe 2 durch „kein Elementfaktor“ auf, statt still als Feuer zu zählen.
- Die Beschreibungen der drei Elemente (noch nirgends zu sehen; erst im Regeln-Fenster, Etappe 8):
  Feuer „Getroffene Gegner geraten in Brand …“, Frost „… werden langsamer und frieren schließlich
  ein“, Blitz „Kritische Treffer auf geschockte Gegner machen mehr Schaden“.
- Die Feuerbälle der Boss-Arena (`FireballAttack`) tragen noch kein Element (`NONE`); die Arena
  baut keine `AbilityHit`. Das gehört zu Etappe 6a (Zustände im Boss-Kampf).

**Risiken:** Teile des Querschlägers zählen im Boss-Kampf als eigene Fehlschüsse, wenn sie nichts treffen; die
Explosionen des Kugelblitzes zeigt die Kettenblitz-Optik im Boss-Kampf als erneute Einschläge (eigene Optik:
Etappe 15). `dungeon_hit_applier.gd`, `FireballFlight` und die Spellcaster liegen nahe an ihren Grenzen.

**Erwartete Simulationswerte:** unverändert (kein Verhalten geändert).

**Prüfpunkte im Spiel:** Nichts sichtbar. Wer will, prüft im Godot-Inspector an einer Fähigkeit
(`traits.tags`) oder einer Unterstützungs-Rune (`required_tags`), dass die Liste jetzt auch „Frost“
und „Blitz“ zeigt, und öffnet `src/config/combat/element_config.tres` (drei Elemente mit Farbe).

### Etappe 2: Schwächen und Resistenzen (03.12.2026)

**Fertig:**

- `ElementResistances` (`src/config/combat/element_resistances.gd`): `fire_percent`, `frost_percent`,
  `lightning_percent`, positiv = Resistenz, negativ = Schwäche, erlaubt -100 bis 75; Faktor eines
  Treffers `1 - Prozent / 100`, ohne Element oder ohne Werte 1. `EnemyDef.resistances` (Gruppe
  „Elemente“, leer = alles 0).
- Werte der Gegner wie PRD 5.2 in den `.tres` (`src/config/dungeon/enemies/`): Skelett und
  Skelett-Schütze Frost +25 / Blitz -25, Kultist Feuer +25 / Frost -25, Ghul Feuer -25 / Blitz +25,
  Seuchen-Ghul Feuer -25 / Frost +25, Schatz-Goblin ohne Werte.
- Stufe, Elite, Obergrenze: `EnemyScalingConfig` bekommt die Gruppe „Elemente“
  (`resistance_start_tier` 5, `resistance_per_tier_percent` 5, `resistance_cap_percent` 75),
  `EliteMultipliers.resistance_factor` 2,0. Gerechnet wird in `EnemyResistanceScaling.resolve`:
  `min(Deckel, (Grundwert + max(0, Stufe - 5 + 1) × 5) × Elite-Faktor)`, nur für positive Werte.
  Die Beispiele aus PRD 5.1 (Skelett gegen Frost 25/30/75, Elite 50/60/75) stehen als Test.
- `RunEnemyScaling.scale` schreibt die Resistenzen der Stufe (und als Elite mit Faktor) ins Abbild
  des Gegners beim Spawnen; der Gegner behält sie wie seine übrigen Werte. Der Gegnertyp bleibt
  unverändert (neues Objekt, kein Schreiben in die geteilte Sub-Resource).
- `DungeonHitApplier.apply`: Schaden × Mantel × Versengen × Brennpunkt × **Elementfaktor**. Brand,
  Lebensraub und der gezählte Schaden des Laufs rechnen mit dem Schaden danach.
- Schadenszahlen: vier neue Arten `DUNGEON_WEAK`, `DUNGEON_WEAK_CRIT`, `DUNGEON_RESISTED`,
  `DUNGEON_RESISTED_CRIT`. Schwäche: „▲“ vor der Zahl, Farbe und Größe wie Treffer bzw. Krit.
  Resistenz: „▼“ und gedämpfte Farbe, Größe wie Treffer bzw. Krit. Zeichen und Farben in der
  `DamageNumberConfig` (Gruppe „Elemente“); `DamageNumberStyle.prefix` trägt das Zeichen. Die
  Schrift (Inter) hat beide Zeichen (Test mit `has_char`).

**Bewusst anders als im PRD:**

- **Nur Brand-Takte sind vom Elementfaktor ausgenommen** (Entscheidung vom 03.12.2026, offene Frage
  aus Etappe 0). Feuerpfützen, Nachglut und Aschefelder setzen ebenfalls `is_burn`, rechnen aber mit
  dem Schaden vor den Gegner-Faktoren und bekommen ihn. Dafür gibt es ein eigenes Merkmal
  `AbilityHit.has_element_factor`, das nur `EnemyHorde` an Brand-Takten setzt; `is_burn` bleibt
  nur für Zahl und Ton zuständig.
- Die Grenzen des Grundwerts (-100 und 75) stehen als Konstanten in `ElementResistances`, nicht in
  einer Config: Sie sind die Regel aus PRD 5.1, kein Spielwert. Die Obergrenze nach Stufe und Elite
  steht in der Config (`resistance_cap_percent`, 0 bis unter 100).
- Die Werte der Skalierung stehen als Vorgaben im Skript; `enemy_scaling.tres` und `elite.tres`
  sind unverändert, weil Godot Vorgabewerte nicht speichert (wie die übrigen Elite-Werte).

**Von Claude Code entschieden:**

- **Takte zeigen kein Zeichen.** Pfützen und Aschefelder bekommen den Elementfaktor, ihre Zahlen
  bleiben aber im kleinen Brand-Stil ohne „▲“/„▼“. Sonst flackern bei vielen Takten überall
  Zeichen; die Schwäche sieht man an den direkten Treffern.
- **Ein Krit bleibt als Krit erkennbar**, auch auf Schwäche oder Resistenz (eigene Arten mit
  Krit-Größe), damit der Schock (Etappe 4) sichtbar bleibt.
- Gedämpfte Farben: Treffer auf Resistenz `#a4a9b3` (Grau), Krit auf Resistenz `#c29e6a`
  (gedämpftes Gold); beide mit schwarzem Rand gut lesbar.
- **Teilungen** (Affix „Teilend“) sind normale Gegner: Sie bekommen den Stufen-Zuschlag, aber nicht
  den Elite-Faktor. Der Seuchen-Ghul kann kein Elite werden, der Elite-Faktor trifft ihn also nie.
- Die Grundwerte gelten für jeden Gegner des Typs; Stufen-Zuschlag und Elite-Faktor kommen über
  `RunEnemyScaling.scale` (alle Gegner, die der `RunSpawner` erzeugt). Der Schatz-Goblin hat keine
  Werte.
- **Lauffeuer:** Springt ein Brand von einem Toten auf einen Nachbarn, nimmt er seinen Takt-Schaden
  mit, also mit dem Elementfaktor des Toten; die Resistenz des neuen Ziels wirkt nicht. Folgt aus
  „Brand-Takte ohne zweiten Faktor“; Etappe 3 baut den Brand ohnehin neu und prüft es dort.
- Treffer auf Schwäche oder Resistenz spielen denselben Trefferton wie jeder Treffer
  (`DungeonAudioCues`).

**Erwartete Simulationswerte:** Kein Test mit festen Zahlen hat sich geändert; die Tests der
Lauf-Simulation (`test_dungeon_simulation_runner.gd`, `test_simulation_damage.gd`,
`test_simulation_rules.gd`, `test_simulation_column.gd`) sind ohne Anpassung grün. Die Läufe
selbst ändern sich (Ghule nehmen 25 % mehr, Kultisten 25 % weniger Feuerschaden); die
Nachher-Messung kommt mit Etappe 8. Spielerstärke und Budget-Tests kennen keine Gegner und sind
unverändert.

**Regeln-Fenster und Enzyklopädie:** noch nicht, das ist Etappe 8 (PRD 11).

**Prüfpunkte im Spiel:**

- Krypta Stufe 1 mit Feuerball: Zahlen an Kultisten (Geisterfeuer) haben „▼“ und sind grau bzw.
  gedämpft gold, an Skeletten und Schützen normal (Feuer 0).
- Friedhof: Zahlen an Ghulen und Seuchen-Ghulen haben „▲“ in normaler Farbe; sie sterben spürbar
  schneller als vorher.
- Ein Elite-Kultist hält deutlich mehr aus (50 % Feuer-Resistenz). Auf Stufe 5 und höher werden
  Kultisten weiter zäher (Stufe 5: 30 %, Elite 60 %; ab Stufe 14 75 %, Elite ab Stufe 7).
- Die Zeichen „▲“/„▼“ sind in der Schrift gut zu erkennen und nicht zu klein.

### Etappe 3: Brand für jede Feuerquelle, StatusEffectConfig, StatusParams, EnemyConditions (03.12.2026)

**Fertig:**

- `StatusEffectConfig` (`src/config/combat/status_effect_config.gd/.tres`), Gruppe „Brand“:
  `burn_duration_ms` 3000, `burn_tick_ms` 500, `burn_base_damage_per_s_percent` 5,
  `burn_lifesteal_coefficient` 0,1, `burn_tint` (Farbton wie bisher beim Talent). Mit `validate()`
  und Test, der die `.tres` lädt.
- `StatusParams` (`src/domain/combat/status_params.gd`): die fertigen Zahlen des Brands eines Treffers.
  `StatusParams.for_hit(config, hit)` gibt für jeden Feuer-Treffer den Brand zurück (Grundwert plus
  Zuschlag des Talents „Brand“, Lauffeuer aus dem Talent), sonst `null`: andere Elemente, ohne
  Element und Takte (`is_burn`: Brand, Feuerpfützen, Nachglut, Aschefelder) legen nichts auf.
- `EnemyConditions` (`src/domain/dungeon/enemy_conditions.gd`) ersetzt `DungeonEnemy.burn`
  (`enemy.conditions.burn`) und läuft in `advance_conditions`. Kälte und Schock kommen in Etappe 4
  dazu. `EnemyBurn.ignite` nimmt `StatusParams`, nicht mehr `FireballTalents`.
- `DungeonHitApplier`: Jeder Feuer-Treffer, der Schaden macht und den Gegner leben lässt, legt den
  Brand aus dem Schaden nach allen Faktoren auf (`_apply_talents`). Damit brennen Gegner durch
  Feuerwelle, Flammenmantel, Meteorschauer, Feuersturm, Glutbeben, Weltenbrand, Funken, Phönix,
  Kunstwerke, Relikte (Herz des Vulkans) und den Feuerball ohne Talent.
- Talent „Brand“: `BurnEffect.bonus_damage_per_s_percent` = 10 statt `damage_per_s_percent` = 15;
  Dauer, Takt, Lebensraub und Farbton kommen jetzt aus der `StatusEffectConfig`. Mit Talent 5 + 10 =
  15 % wie vorher (Test gegen die echten `.tres`: Summe 15 und dreimal der Grundwert).
- Neue Texte: „Brand“ = „Der Brand deiner Feuerbälle ist dreimal so stark: Gegner nehmen jede Sekunde
  15 % statt 5 % des Treffers als Schaden.“ (PRD 6.2); Stärke-Text „Brand der Feuerbälle +10 % des
  Treffers pro s“. „Lauffeuer“ = „Stirbt ein Gegner, den dein Feuerball in Brand gesetzt hat,
  springt sein Brand …“.
- Lauffeuer springt nur beim Brand eines Feuerballs mit dem Talent (Test: Brand der Feuerwelle springt
  nicht).
- **Offener Punkt aus Etappe 2 gelöst:** Ein überspringender Brand nimmt die Feuer-Resistenz des neuen
  Ziels statt der des Toten (`EnemyHorde._spread_burns`: Schaden je Takt × Faktor des Nachbarn /
  Faktor des Toten). Test Ghul (−25) → Kultist (+25): Takt × 0,75 / 1,25.

**Bewusst anders als im PRD:**

- **Kein `AbilityHit.status`.** Der `DungeonHitApplier` rechnet die `StatusParams` beim Auflegen aus
  Element und Talenten des Treffers (`StatusParams.for_hit`), statt dass alle 16 Trefferquellen ein
  Feld setzen. Grund: eine Stelle statt 16, und die Quellen setzen ihr Element schon (Etappe 1).
  Kommt in Etappe 5/6 ein Zuschlag je Zauber dazu (Zustandsstärke der Wechsel-Runen), braucht der
  Treffer dafür ein Feld (z. B. über `FireballTalents` oder `EffectiveAbilityStats`).
- **`StatusEffectConfig` hängt am `DungeonContent`** (Feld `status_effects`, Gruppe „Zustände“), nicht
  am `GameContent`: Der Applier hält den `DungeonContent` schon, `dungeon_world.gd` und die
  Simulation bleiben unverändert, und `game_content.gd` (986 Zeilen) wächst nicht. Die Boss-Arena
  (Etappe 6a) erreicht sie über `game_content.dungeon.status_effects`.
- Die Config hat nur die Gruppe „Brand“; Unterkühlung, Einfrieren und Schock kommen mit Etappe 4.
- Die Feldnamen tragen das Präfix `burn_` (`burn_duration_ms` statt `duration_ms`), weil später
  mehrere Zustände in derselben Config stehen.

**Von Claude Code entschieden:**

- **Der stärkere Brand gilt:** Schaden je Takt, Quelle (Kill für den Talentbaum), Lebensraub und
  Farbton kommen vom stärkeren Brand; ein schwächerer Treffer frischt nur die Zeit auf. Vorher
  übernahm jeder Treffer die Quelle, auch der schwächere. Ein Meteor, der stärker brennt als der
  Feuerball, bekommt also den Kill durch den Brand.
- **Lauffeuer bleibt am laufenden Brand,** sobald ein Feuerball mit dem Talent ihn entzündet oder
  aufgefrischt hat, auch wenn gerade der stärkere Brand einer anderen Quelle (z. B. Meteorschauer)
  gilt. Dann springt dieser stärkere Brand. Sonst würden große Treffer anderer Fähigkeiten das
  Lauffeuer abschalten, was sich für den Spieler wie ein Fehler anfühlt. Ein Gegner, den nur andere
  Quellen in Brand gesetzt haben, gibt nichts weiter.
- Ein neuer Brand nach einem erloschenen springt nicht mehr von selbst (vorher blieb `spread_count`
  stehen; harmlos, solange nur der Feuerball brannte).
- Der Lebensraub des Basis-Brands ist 0,1 wie beim Talent (PRD 6.2).
- Ein Brand-Takt zeigt weiter die kleine Brand-Zahl. Beim Basis-Brand sind die Takte klein (2,5 %
  des Treffers je Takt): Früh im Lauf (Feuerwelle trifft mit rund 1,25) zeigen sie Zahlen wie
  „0,03“ (zwei Nachkommastellen, `DamageNumberConfig.decimals`). Nicht geändert; Prüfpunkt unten.

**Erwartete Simulationswerte:** Kein Test der Lauf-Simulation und kein Budget-Test hat sich geändert
(die Simulation läuft durch denselben Applier und brennt jetzt, ihre Tests prüfen keine festen
Schadenszahlen). Geändert hat sich nur `test_dungeon_world_stage_five.gd`
(`test_the_firewave_has_no_second_pulse_below_stage_five`): Die Feuerwelle legt jetzt Brand auf, in
der halben Sekunde fällt ein Takt (5 % × 0,5 s des ersten Pulses); erwartet wird genau dieser Takt
statt 0. Die Nachher-Messung kommt mit Etappe 8.

**Regeln-Fenster und Enzyklopädie:** noch nicht, das ist Etappe 8 (PRD 11). Die neuen Talent-Texte
stehen schon im Talente-Screen und in der Talent-Seite des Regeln-Fensters.

**Prüfpunkte im Spiel:**

- Krypta mit Feuerwelle oder Flammenmantel (ohne Feuerball-Talent „Brand“): Getroffene Gegner färben
  sich orange und zeigen kleine Brand-Zahlen, etwa 3 s lang nach dem letzten Treffer.
- Talente-Screen, Feuerball Rang 4: „Brand“ hat den neuen Text („dreimal so stark … 15 % statt 5 %“),
  der Stärke-Text darunter „Brand der Feuerbälle +10 % des Treffers pro s“. „Lauffeuer“ (Rang 5)
  sagt jetzt „den dein Feuerball in Brand gesetzt hat“.
- Mit Talent „Brand“: Feuerball-Brand fühlt sich an wie vorher (15 %). Mit „Lauffeuer“: Stirbt ein
  vom Feuerball brennender Gegner, brennen zwei Nachbarn; stirbt einer, der nur durch die Feuerwelle
  brennt, springt nichts.
- **Wichtig:** Früh im Lauf zeigen Feuerwelle und Flammenmantel je Gegner sechs winzige Brand-Zahlen
  („0,03“ bis „0,1“). Prüfen, ob das stört; falls ja, in Etappe 7 (Optik) kleine Brand-Zahlen
  zusammenfassen oder ausblenden.
- Spürbar: Feuer-Builds machen insgesamt etwas mehr Schaden (PRD Abschnitt 0, F4 erlaubt).

### Etappe 4: Unterkühlung, Einfrieren und Schock (03.12.2026)

**Fertig** (noch ohne Quelle im Spiel; getestet über gebaute Frost- und Blitz-Treffer):

- `StatusEffectConfig` hat die Gruppen „Unterkühlung“ (`chill_buildup_factor` 250,
  `chill_max_slow_percent` 40, `chill_decay_delay_ms` 1000, `chill_decay_per_s` 25, `chill_tint`),
  „Einfrieren“ (`freeze_duration_ms` 1500, `freeze_elite_duration_factor` 0,5, `freeze_immunity_ms`
  4000, `freeze_tint`) und „Schock“ (`shock_duration_ms` 4000, `shock_crit_damage_bonus_percent` 25,
  `shock_tint`), alle mit `validate()` und Test gegen die `.tres`.
- `StatusParams.for_hit` gibt für Frost-Treffer die Kälte (`create_chill`), für Blitz-Treffer den
  Schock (`create_shock`) zurück; Takte (`is_burn`) und Treffer ohne Element weiter nichts.
- `EnemyChill` (`src/domain/dungeon/enemy_chill.gd`): Kälte 0 bis 100, je Frost-Treffer
  `Schaden nach allen Faktoren / maximales Leben × 250`. Unterkühlt: `Kälte / 100 × 40 %` langsamer.
  Nach 1 s ohne Frost-Treffer sinkt sie um 25 je Sekunde. Bei 100 eingefroren (1,5 s, Elite 0,75 s):
  Der Gegner bewegt sich nicht, greift nicht an (`EnemyHorde` ruft `attack` nicht auf, ein laufender
  Angriff oder Strahl pausiert) und der Takt des Affixes „Teleportierend“ pausiert. Danach ist die
  Kälte 0 und er nimmt 4 s keine an. Ein langes Bild taut auf und zählt den Rest schon für die Sperre.
- `EnemyShock` (`src/domain/dungeon/enemy_shock.gd`): 4 s geschockt, ein neuer Blitz-Treffer frischt
  auf. Im `DungeonHitApplier` steht der Faktor direkt nach dem Elementfaktor: Krits jedes Elements
  (auch ohne Element) auf einen geschockten Gegner machen 25 % mehr; Treffer ohne Krit nicht; der
  auflegende Treffer nicht (der Zustand kommt erst nach dem Schaden).
- `DungeonEnemy.move`: Von Kälte und Gegenwind gilt die stärkere Verlangsamung (`minf` der Faktoren),
  eingefroren steht er. Keine neue öffentliche Funktion an `DungeonEnemy` (gdlint-Grenze 20).
- `EnemyConditions` hält `burn`, `chill` und `shock`; `apply` bekommt dazu das maximale Leben und ob
  der Gegner Elite ist.
- Tests: `test_enemy_chill.gd` (20 schwache Treffer = einer gleich groß, Verlangsamung, Pause und
  Abklingen, Einfrieren, Sperre nach dem Auftauen, Elite halb so lang), `test_dungeon_hit_applier_cold_shock.gd`
  (Kälte nach Elementfaktor, stärkere Verlangsamung gegen Gegenwind, eingefroren kein Schritt und kein
  Angriff, Schock-Krit +25 %, ohne Krit und auflegender Treffer nicht, Ablauf, Farbtöne),
  `test_status_effect_config.gd` erweitert.

**Bewusst anders als im PRD:**

- **Kein `AbilityHit.status`** (wie Etappe 3): `StatusParams.for_hit` baut Kälte und Schock aus dem
  Element des Treffers. Die Zustandsstärke (`× Zustandsstärke` in PRD 6.3/6.4) gibt es erst ab
  Etappe 5; bis dahin wirken die Grundwerte.
- `StatusParams` trägt für Kälte und Schock nur die Werte, die eine Quelle später verstärken kann
  (`chill_buildup_factor`, `shock_crit_damage_bonus_percent`), und für den Rest die Config selbst
  (`rules`: Verlangsamung, Abklingen, Einfrieren, Dauer, Farbtöne). Sonst bräuchte `create_chill`
  neun Parameter mit Werten, die keine Quelle ändert.
- **Die Boss-Werte aus PRD 6.6** (`boss_buildup_factor`, `brittle_*`) kommen erst mit Etappe 6a, wo sie
  jemand liest; jetzt wären es Felder ohne Verbraucher.
- `MAX_CHILL` (100) ist eine Konstante in `EnemyChill`: die Skala der Kälte aus PRD 6.3, kein
  Spielwert. Wie schnell sie sich füllt, steht in der Config.

**Von Claude Code entschieden:**

- **Farbtöne als Rückfall schon jetzt** (PRD 6.5 nennt sie für die Optik): eingefroren `#8ceaff`,
  unterkühlt `#c7f7ff`, geschockt `#fff280`, Reihenfolge eingefroren → Brand → Schock → unterkühlt →
  versengt (`EnemyConditions.get_tint`). Sonst sähe man ab Etappe 6 (Wechsel-Runen) an Gegnern nur
  die Verlangsamung. Die richtige Optik kommt in Etappe 7.
- **Während des Einfrierens nimmt der Gegner keine Kälte an**, sie wäre nach dem Auftauen ohnehin 0.
- **Teleportierende Elite springen eingefroren nicht** (ihr Takt pausiert), sonst würde ein Eisblock
  durch die Arena springen. **Rückstoß** und das Auseinanderschieben bewegen einen eingefrorenen
  Gegner weiter (ein gestoßener Eisblock wirkt nicht falsch, und Gegenwind/Aufprall bleiben nutzbar).
- **Maximales Leben = Leben aus der Config des Gegners** (`get_def().hp`, mit Stufe, Elite und
  Relikten). Kopien des Affixes „Teilend“ starten mit weniger Leben als ihr Gegnertyp und füllen ihre
  Kälte daher etwas langsamer; sie tragen den Elite-Ring (`elite` gesetzt) und sind wie Elite nur halb
  so lang eingefroren (wie sie auch sonst als Elite-Tod zählen).
- **Schild-Affix:** Kälte (wie der Brand) rechnet mit dem Schaden des Treffers vor dem Schild. Ein
  Elite mit Schild lässt sich also einfrieren, während der Schild die Treffer schluckt.
- Bei einem neuen Blitz-Treffer gilt der stärkere Schock-Zuschlag (wie beim Brand); heute haben alle
  denselben, ab Etappe 5/6 (Zustandsstärke) kann er sich unterscheiden.
- Ein geschockter Krit zeigt dieselbe Schadenszahl-Art wie sonst (Krit, Schwäche-Krit,
  Resistenz-Krit); ein eigenes Zeichen für den Schock-Krit kommt mit der Optik (Etappe 7, PRD 6.5).
- `test_dungeon_hit_applier_elements.gd` (`test_a_neutral_element_and_a_hit_without_element_deal_full_damage`):
  Reihenfolge der zwei Treffer getauscht (erst der Krit ohne Element, dann der Blitz-Treffer), weil der
  Krit nach dem Blitz-Treffer jetzt den Schock-Zuschlag bekäme. Die geprüfte Aussage bleibt gleich.

**Erwartete Simulationswerte:** unverändert. Kein Treffer im Spiel und in der Simulation ist Frost
oder Blitz, die neuen Zustände greifen also nirgends. Volle Testsuite: 9700 Tests, 9694 grün, 4
Risky/Pending, 2 rot (die bekannten in `test_reference_builds.gd`).

**Regeln-Fenster, Enzyklopädie, CHANGELOG:** nichts, es ist nichts spielersichtbar. Regeln-Fenster und
Begriffe kommen in Etappe 8, der CHANGELOG-Eintrag mit den Wechsel-Runen (Etappe 6).

**Prüfpunkte im Spiel:** Nichts sichtbar, weil noch keine Quelle Frost- oder Blitzschaden macht (erst
die Wechsel-Runen in Etappe 6). Wer will, öffnet im Inspector
`src/config/combat/status_effect_config.tres` und sieht die neuen Gruppen „Unterkühlung“,
„Einfrieren“ und „Schock“ mit ihren Tooltips. Im Spiel darf sich nichts geändert haben (Gegner laufen
und greifen an wie vorher, Teleport-Elite springen wie vorher).

### Etappe 5: Wirkungsbereich und Zustandsstärke, Rahmen-Typen Weite und Nachwirkung (03.12.2026)

**Fertig:**

- Zwei neue Charakterwerte am Ende von `Stats.StatKey`: `AREA_OF_EFFECT` „Wirkungsbereich“ (◎,
  „Vergrößert den Radius von Flächen, Auren und Explosionen.“) und `STATUS_POWER` „Zustandsstärke“
  (✺, „Verstärkt Brand, Unterkühlung und Schock.“), beide Prozent als Dezimalzahl (0,2 = 20 %).
  Felder in `StatBlock`, `FinalStats`, `CharacterConfig` (Bereich 0 bis 200 %, Start 0,
  `character_config.tres`) und `DungeonStatWeights`. Der Charakter-Screen, das Verbessern-Fenster,
  die Item-Anzeige und der Passivbaum zählen die Werte über `Stats.get_definitions()` von selbst auf.
- `AbilityCharacterStats` trägt `area_of_effect` und `status_power` (aus den Endwerten, bleiben in
  `with_run_bonuses` erhalten) und `get_area_factor(bonus_percent)` = 1 + Zuschläge / 100 +
  Wirkungsbereich.
- **Verbraucher Wirkungsbereich** (addiert zu `area_bonus_percent` und den Radius-Zuschlägen der
  Fähigkeit): Feuerwelle, Flammenmantel, Meteorschauer, Feuersturm (Wirbel), Weltenbrand (über
  Feuersturm und Meteore), Glutbeben (Meteore; der Ring über den Radius der Welle, also genau einmal),
  Explosion des Glutbersten im Dungeon (`AbilityStats`) und im Boss-Kampf
  (`BossFireballBoost.from_effects(..., area_of_effect)` aus `fireball_weapon.gd` und der
  Boss-Simulation; `boss_arena.gd` unverändert).
- **Verbraucher Zustandsstärke:** `StatusParams.for_hit(config, hit, status_power)` multipliziert den
  Brand-Schaden je Sekunde (Grundwert plus Zuschlag des Talents „Brand“), die Kälte je Treffer und
  den Krit-Zuschlag des Schocks mit (1 + Zustandsstärke). `DungeonHitApplier.apply` nimmt statt
  `lifesteal: float` die `AbilityCharacterStats` der Figur (Lebensraub und Zustandsstärke);
  `dungeon_world.gd` bleibt bei 997 Zeilen. Lauffeuer übernimmt den Takt-Schaden des Toten und
  rechnet die Zustandsstärke nicht ein zweites Mal ein.
- **Rahmen-Typen** in `frame_types.tres`: „Weite“ (Wirkungsbereich, `#ffd23f`) und „Nachwirkung“
  (Zustandsstärke, `#f4ecdc`), Gewicht 10 wie die Typen mit einem Wert. Neue Felder an
  `FrameTypeDef`: `flat_bonus_per_cell` (fester Bonus je belegtem Bonusfeld; Weite 0,025, Nachwirkung
  0,05) und `in_fixed_roll` (beide neuen Typen `false`). `FrameBonusCalc` sammelt den festen Bonus in
  `FrameBonusResult.flat_bonus`, `StatCalculator.compute_stats` zählt ihn als flachen Bonus und als
  Rahmenbonus der Aufschlüsselung. Texte: `FrameTypeConfig.info_type_flat_format` („… je belegtes
  Feld“), eine neue Regel-Zeile auf der Seite „Rahmen“, `FrameUiConfig.tooltip_type_flat_format`.
- **Alte Rahmen behalten ihren Typ:** `FrameTypeRoll.resolve` würfelt den festen Typ nur unter den
  Typen mit `in_fixed_roll`. Test mit einer Tabelle von 34 Instanz-IDs, aufgenommen mit dem Code vor
  der Etappe. Beim Herstellen würfelt der Juwelier alle 15 Typen.
- Tests: `test_area_of_effect.gd` (Feuerwelle mit 20 % = Radius × 1,2, zusammen mit „Weite
  Flammen“, Mantel, Meteore, Feuersturm, Glutbeben-Ring nur einmal, Glutbersten im Dungeon und im
  Boss-Kampf), `test_dungeon_hit_applier_status_power.gd` (Brand mit 50 % = Takt × 1,5, auch mit
  Talent; Kälte, Schock-Zuschlag), `test_character_stats_frame_flat.gd` (Weite-Rahmen im aktiven
  Raster → Endwerte → Dungeon-Gewichtung → Lauf → Radius der Feuerwelle), `test_player_power_new_stats.gd`,
  `test_frame_tooltip_lines.gd`, Erweiterungen in `test_frame_type_roll.gd`,
  `test_frame_type_config.gd`, `test_frame_bonus_calc.gd`, `test_stats.gd`,
  `test_character_config.gd`, `test_quality_info_box.gd`, `test_frame_info_builder.gd` (Chancen
  8 % statt 9,5 %, 15 Typen), `test_stat_list.gd` (zehn Zeilen).
- Volle Testsuite (`tools/run_tests.ps1`): 9730 Tests, 9724 grün, 4 Risky/Pending, 2 rot (die bekannten in
  `test_reference_builds.gd`); gdformat und gdlint sauber.

**Bewusst anders als im PRD:**

- **`DungeonStatWeights` mit Gewicht 1, nicht 0** (PRD 8.3). Das Gewicht dort bestimmt, wie viel
  Ausrüstungs- und Rahmenbonus im Dungeon zählt; mit 0 wären beide Werte im Dungeon immer 0 und die
  Rahmen nutzlos. „Zählt nicht zur Spielerstärke“ ist trotzdem erfüllt: `PlayerPower` liest keinen der
  beiden Werte (Test: Stärke mit 100 % Wirkungsbereich und 200 % Zustandsstärke = ohne).
- **Rahmen-Typen mit festem Bonus statt Prozent auf Items.** Rahmen verstärken sonst die Werte der
  Items in ihrer Fläche um 25 %; kein Item trägt Wirkungsbereich oder Zustandsstärke (das kommt mit
  PRD 4), „Weite“ gäbe also +25 % von 0. Deshalb gibt jedes belegte Bonusfeld den Wert direkt.
- **Kein Feld `AbilityHit.status` / kein Zuschlag je Treffer.** Die Zustandsstärke der Figur kommt
  über `DungeonHitApplier.apply` (eine Stelle statt 16 Trefferquellen). Etappe 6 (Wechsel-Runen,
  +15/+30 % nur für diesen Zauber) legt dafür ein Feld neben `AbilityHit.element` an und reicht
  `character.status_power + hit.<Zuschlag>` an `StatusParams.for_hit` weiter.
- Der Wirkungsbereich wirkt (wie PRD 8.1) nur auf Fähigkeiten mit Fläche/Aura und den Glutbersten.
  **Nicht** vergrößert: Feuerpfützen, Explosionen des Leichenzünders, Relikte (Aschefelder, Herz des
  Vulkans, Seelenkette), Funkenseelen, Phönixasche, Kunstwerke (Feuernova, Glutkern, Phasenglut,
  Phönixfeder), Splitter, Aufprall, Sprungweite des Lauffeuers.
- Im Boss-Kampf wirkt die Zustandsstärke noch nicht: Brand, Schock und Frostleiste am Boss kommen erst
  mit Etappe 6a (sie soll dann `final_stats.status_power` lesen).

**Von Claude Code entschieden:**

- **Stärke der Rahmen-Typen** (Startwerte): Weite +2,5 % Wirkungsbereich, Nachwirkung +5 %
  Zustandsstärke je belegtem Bonusfeld; eine volle Fläche macht diesen Bonus um `complete_bonus` (10 %)
  höher, also mal 1,1 (bei den übrigen Typen kommen 10 Prozentpunkte dazu). Der Infokasten sagt dafür
  „Volle Fläche: Bonus um 10 % höher“ (`FrameUiConfig.tooltip_complete_flat_format`).
  Der Keilrahmen (9 Bonusfelder) gibt voll also 24,75 % Wirkungsbereich bzw. 49,5 % Zustandsstärke.
  Je Feld statt je Item, damit die Größe der Items keine Rolle spielt.
- Bereich beider Werte 0 bis 200 % (PRD 8.3), Startwert 0.
- Symbole ◎ (Wirkungsbereich) und ✺ (Zustandsstärke); wie die übrigen Wert-Symbole liegen sie nicht in
  der Inter-Schrift und kommen aus der Ersatzschrift des Systems.
- Akzentfarben: Weite Sonnengelb `#ffd23f`, Nachwirkung Aschweiß `#f4ecdc` (beide über 4,5 : 1 auf dem
  Griff und deutlich anders als die 13 übrigen, Test). Die Chancen der alten Typen sinken dadurch
  (Leben 8 % statt 9,5 %, Krit 4 % statt 4,8 %).
- Der Infokasten eines Items in einem Weite-/Nachwirkung-Rahmen zeigt, was der ganze Rahmen gerade gibt
  („Keilrahmen (Weite): Wirkungsbereich +10 %“), weil das Item selbst nichts bekommt.
- Die Zeile „Fläche +X %“ im Lauf-Werte-Fenster zeigt weiter nur die Karten, nicht den Wirkungsbereich
  (der steht im Charakter-Screen); das Fähigkeiten-Fenster zeigt den fertigen Radius.

**Erwartete Simulationswerte:** unverändert. Die Referenzfiguren haben weder Wirkungsbereich noch
Zustandsstärke, ihre Rahmen haben gespeicherte oder feste alte Typen; Spielerstärke und Budget-Tests
lesen die Werte nicht.

**Regeln-Fenster und Enzyklopädie:** Die Seite „Rahmen“ und das „i“ des Juweliers nennen die neuen Typen
und die Regel „je belegtes Feld“ von selbst (aus der Config). Begriffe „Wirkungsbereich“ und
„Zustandsstärke“ mit „i“ kommen in Etappe 8.

**Prüfpunkte im Spiel:**

- Charakter-Screen: zwei neue Zeilen „Wirkungsbereich ◎ 0 %“ und „Zustandsstärke ✺ 0 %“ unter
  „Abklingzeitverringerung“; Symbole lesbar, Beschreibung im Tooltip.
- Juwelier, „i“ und Regeln-Fenster Seite „Rahmen“: „Weite (8 %) – Wirkungsbereich +2,5 % je belegtes
  Feld“ und „Nachwirkung (8 %) – Zustandsstärke +5 % je belegtes Feld“, neue Regel-Zeile.
- Vorhandene Rahmen im Spielstand haben denselben Typ wie vorher (Farbe des Griffs prüfen).
- Rahmen herstellen, bis Weite oder Nachwirkung kommt (je rund 8 %; einen Dev-Schalter dafür gibt es
  nicht). Im aktiven Raster Items in die Fläche legen: Der Wert im Charakter-Screen steigt je belegtem
  Feld, der Infokasten des Rahmens sagt „je belegtes Feld der Fläche“, die Griff-Farbe ist gelb bzw.
  aschweiß.
- Mit Weite: im Dungeon sind Feuerwelle, Flammenmantel, Meteore und Feuersturm sichtbar größer; mit dem
  Schlüsselknoten Glutbersten ist die Explosion größer, auch im Boss-Kampf.
- Mit Nachwirkung: Brand-Zahlen an Gegnern sind größer (z. B. +20 % bei 4 belegten Feldern).

### Etappe 6: Wechsel-Runen Frostwechsel und Blitzwechsel (03.12.2026)

**Fertig:**

- `ElementConversionEffect` (`src/config/runes/element_conversion_effect.gd`, `AbilityUpgradeEffect`):
  `element` und `status_power_bonus_percent`. Er trägt sich über `AbilityEffectTally.add_element_conversion`
  ein (`converted_element`, `status_power_bonus_percent`; die erste Wechsel-Rune in der Summe gewinnt).
  `AbilityStats.compute` setzt `EffectiveAbilityStats.element` auf das neue Element und
  `status_power_bonus` (Anteil, 0,15 = +15 %). Der Zuschlag läuft wie das Element weiter:
  `with_damage_factor`/`with_cooldown_factor` → `FireballVolley` → `FireballFlight.status_power_bonus` →
  Haupttreffer und Explosion → `AbilityHit.status_power_bonus`; Splitter (`FireballShatter`) und
  Seelenkette (`SparkChain`) übernehmen ihn. `DungeonHitApplier` reicht
  `character.status_power + hit.status_power_bonus` an `StatusParams.for_hit`.
- Katalog (`rune_catalog.tres`): `frost_conversion` „Frostwechsel“ und `lightning_conversion`
  „Blitzwechsel“, passen zu allen, Stufe 1 nur der Wechsel, Stufe 2 +15 %, Stufe 3 +30 %
  Zustandsstärke, kein Preis, `power_dps_factor_by_level` 1,0 (zählen nicht zur Spielerstärke),
  Akzentfarbe = Farbe ihres Elements aus der `ElementConfig`. Beute-Pool (`rune_drop_config.tres`)
  Gewicht 1 wie alle anderen; Händler Stufe 1 für je 120 Gold (`shop_config.tres`).
- **Nur die vordere wirkt:** `StaffLoadout.build` setzt bei einer zweiten (passenden) Wechsel-Rune
  `LoadoutRune.is_overridden` und `is_active = false` (kein Effekt, keine Stärke, kein Lebenspreis des
  Blutpakts). Das gilt auch für zweimal dieselbe Wechsel-Rune. Das Runen-Fenster zeigt sie ausgegraut
  wie eine unpassende Rune, der Tooltip sagt aber „Wirkt nicht: Die Wechsel-Rune davor wechselt das
  Element schon“ (`RuneUiConfig.overridden_text`) statt „Passt nicht zu Feuerball“.
- **Tags:** `Element.replace_tag` und `StaffLoadout.get_skill_tags(base_tags)` tauschen das Element-Tag
  der Fertigkeit (Feuer → Frost/Blitz). Genutzt im `GameState` für die Effekte des Passivbaums der
  Fertigkeit (`_get_start_ability_passive_effects`).
- Texte: `UpgradeStrengthTexts.element_conversion_format` („{element}schaden statt des eigenen
  Elements“), `status_power_bonus_format` („+{percent} % Zustandsstärke“), `element_names`. Die Seite
  „Stäbe und Runen“ im Regeln-Fenster und in der Enzyklopädie nennt die zwei Runen von selbst (aus dem
  Katalog); bis zum ersten Fund stehen sie dort als „???“ (`FoundItems`).
- **Aussehen (vorläufig, Tönung):** `FireballEffectLookConfig.tinted(tint)` macht eine Kopie, deren
  Farben den Farbton der Akzentfarbe und ihre Sättigung mal die der Akzentfarbe bekommen; Helligkeit und
  Deckkraft bleiben. `DungeonFireball.get_sprite_config_for(element)` gibt Feuer die Config, Frost und
  Blitz eine getönte Kopie (Kern, Glühen, Funkenspur, Einschlag).
- **Shop:** In jeder Gruppe des Reiters „Kaufen“ stehen höchstens `ShopUiConfig.max_cards_per_row` (3)
  Karten nebeneinander (`HFlowContainer` statt `HBoxContainer`, Mindestbreite drei Karten). Vorher
  hätten die fünf Runen eine Zeile von über 1500 Einheiten gebraucht; das passt bei 130 % UI-Größe
  neben der Navigation nicht mehr (`PanelScroll` in `main.tscn` scrollt nur nach unten). Der Preis:
  eine Kartenzeile mehr, die Seite wird höher und scrollt.
- Tests: `test_element_conversion.gd` (Element und Zuschlag über Werte, Salve, Treffer samt Explosion,
  Splitter; Kälte mit Zuschlag ohne Brand, Schock ohne Brand; zwei Wechsel-Runen: die vordere wirkt;
  zweimal dieselbe stapelt nicht; Tags; Boss-Kampf unverändert; Texte),
  `test_dungeon_fireball_element_look.gd`, Erweiterungen in `test_rune_catalog.gd`, `test_rune_drop.gd`
  (9 Runen, je 1/9), `test_rune_info_builder.gd`, `test_rune_panel.gd`, `test_game_state_rune_sources.gd`,
  `test_shop_panel_layout.gd` (Gruppen 3/3/1/5, keine Gruppe breiter als drei Karten, Seite unter
  1280 px; gleiche Höhe je Zeile jetzt nach Position der Karte), `test_item_art.gd`,
  `test_debug_item_giver.gd`, `test_shop_config.gd` (27 Runen-Items, Händler).
- Volle Testsuite (`tools/check.ps1`): 9753 Tests, 9747 grün, 4 Risky/Pending, 2 rot (die bekannten in
  `test_reference_builds.gd`, unverändert 1378 statt 1490 und 17,1 %); gdformat und gdlint sauber.

**Bewusst anders als im PRD:**

- **Aussehen nur als Tönung im Dungeon** (Auftrag der Etappe): Kein eigenes Geschoss, kein eigener
  Einschlag (Etappe 7a). Die Einschläge nehmen das Element des zuletzt abgeschossenen Feuerballs, weil
  `DungeonFireballStep` nur Positionen liefert; in einem Lauf haben alle Feuerbälle dasselbe Element.
- **Boss-Arena:** Die Rune ändert dort noch nichts, weder Element noch Aussehen;
  `BossFireballBoost` ignoriert die neuen Felder (Test). Das kommt mit Etappe 6a.
- **Tag-Tausch nur für den Passivbaum der Fertigkeit.** Auf den rohen Tags der Config bleiben:
  Karten-Pool und `_applicable_effects` im Lauf (`dungeon_world.gd`, `RunUpgradeState.configure`),
  `PlayerPower`, `SimulatedFighter`/`DungeonRunSimulation`, `SkillDamagePanel`, `RunStatsWindow` und
  `fits_tags` der Runen im selben Stab. Heute filtert kein Effekt und keine Rune nach einem
  Element-Tag, es ändert sich also nichts. Sobald PRD 2/4 Element-Filter bringt, müssen diese Stellen
  `StaffLoadout.get_skill_tags` nutzen (`dungeon_world.gd` darf dabei nicht länger werden).
- Der Hinweis „wirkt nicht“ ist ein eigener Text statt des vorhandenen „Passt nicht zu {skill}“, weil die
  Rune ja passt.

**Von Claude Code entschieden:**

- **Was beim Wechsel Feuer bleibt:** Nur die Treffer des Feuerballs selbst (Haupttreffer, Explosion des
  Glutbersten, Splitter, Zwillings- und Spiegelschüsse) wechseln das Element. Feuerpfützen
  (Glutsaat, Korona, Nachglut), Aschefelder, Funkenseelen, Phönix, Kunstwerke und die Fähigkeiten aus
  den Karten (Feuerwelle, Flammenmantel, Meteore …) bleiben Feuer und legen weiter Brand auf.
- **Folge für die Feuerball-Talente:** „Brand“ und „Lauffeuer“ wirken nur auf den Brand eines
  Feuer-Treffers; mit einer Wechsel-Rune sind sie für den Feuerball wirkungslos. Versengen, Rückstoß,
  Aufprall und die übrigen Talente wirken weiter. Das ist der Preis des Wechsels (die Beschreibung sagt
  „brennen aber nicht“). Daniel sollte entscheiden, ob die Brand-Talente später auf Kälte/Schock
  umgemünzt werden.
- Zwei Wechsel-Runen: Auch der Zuschlag der hinteren zählt nicht (sie wirkt ganz nicht), ebenso bei
  zweimal derselben Rune.
- Beschreibungen der Runen, kurz, damit die Shop-Karte nicht zu hoch wird: „Die Fertigkeit macht
  Frostschaden statt Feuerschaden: Gegner werden langsamer und frieren ein, brennen aber nicht.“ und
  „… Blitzschaden statt Feuerschaden: Krits auf geschockte Gegner treffen härter, Gegner brennen aber
  nicht.“ „Feuerschaden“, weil heute nur der Feuerball eine Fertigkeits-Rune hat; mit PRD 2 prüfen.
  Dass nur die vordere Wechsel-Rune wirkt, sagt der Tooltip des Platzes (Regeln-Seite in Etappe 8).
- Tönung: Farbton und Sättigung der Akzentfarbe (Frost helles Türkis, Blitz Gelb), damit Kern und
  Spur hell bleiben. Frost sollte dadurch blass-türkis wirken, Blitz hellgelb – nur berechnet und per
  Test geprüft, **im Spiel nicht angesehen** (kein Bild im Lauf möglich ohne Spielstand mit Rune); noch
  kein „Highend“.
- **Shop:** höchstens drei Karten je Gruppe nebeneinander (Gruppe „Fähigkeiten“ jetzt 3 + 2; geprüft
  mit `tools/screenshot.gd` in 1920 × 1080).
- **Bilder der Runen:** Frostwechsel als Schneeflocke, Blitzwechsel als Blitz auf einem Stein in der
  Farbe des Elements (`tools/item_art`, gebacken mit `bake_item_icons.gd`, nur die sechs neuen PNGs
  übernommen). Die
  Reihenfolge der Runen-Karten: Durchbohren, Schnelle Geschosse, Schwere Glut, Frostwechsel,
  Blitzwechsel.

**Erwartete Simulationswerte:** unverändert. Keine Referenzfigur trägt eine Wechsel-Rune, ihre
Stärke-Faktoren sind 1,0, und die Simulation würfelt keine Runen. Die Beute-Würfe verteilen sich auf 9
statt 7 Runen (je 1/9); geseedete Tests mit festen Runen-Drops gab es außer `test_rune_drop.gd` nicht.

**Prüfpunkte im Spiel:**

- Händler, Reiter „Kaufen“: In „Fähigkeiten“ stehen fünf Runen, drei oben, Frostwechsel und Blitzwechsel
  darunter, je 120 Gold; in 1280 × 720 und 1920 × 1080 läuft nichts über den Rand, Karten einer Zeile
  sind gleich hoch.
- Frostwechsel kaufen und in den Stab stecken (Runen-Fenster): Tooltip „Frostschaden statt des eigenen
  Elements“ (Stufe 2: „…, +15 % Zustandsstärke“). Im Dungeon: Feuerbälle und Einschläge sind
  hell-türkis, getroffene Gegner werden langsamer und frieren nach einer Weile ein, kein Brand an ihnen;
  Skelette zeigen „▼“ (Frost-Resistenz), Kultisten „▲“ (Frost-Schwäche).
- Blitzwechsel: Feuerbälle gelb, Krits auf getroffene Gegner sind größer (+25 %); Skelette zeigen „▲“,
  Ghule „▼“.
- Beide Runen in einen Stab mit zwei Plätzen: Die hintere ist ausgegraut, ihr Tooltip sagt „Wirkt nicht:
  Die Wechsel-Rune davor wechselt das Element schon“; Tauschen der Plätze tauscht das Element.
- Feuerwelle, Flammenmantel und Meteore aus den Karten brennen weiter (orange, Brand).
- Boss-Kampf mit Wechsel-Rune: Feuerbälle sehen aus und wirken wie bisher (erst Etappe 6a).
- Regeln-Fenster/Enzyklopädie, Seite „Stäbe und Runen“: die zwei Runen mit Text je Stufe; vor dem ersten
  Fund „???“.

### Etappe 6a: Brand, Schock und Frostleiste im Boss-Kampf (03.12.2026)

**Fertig:**

- `StatusEffectConfig` hat die Gruppe „Frostleiste (Boss)“ (`boss_buildup_factor` 1200,
  `brittle_duration_ms` 5000, `brittle_damage_taken_percent` 20, `brittle_immunity_ms` 5000) und
  „Frostleiste (Anzeige)“ (`frost_bar` als `HealthBarConfig`, `frost_bar_gap`, `brittle_bar_color`),
  mit `validate()` und Test gegen die `.tres`. Das Abklingen der Leiste nutzt die Werte der Kälte
  (`chill_decay_delay_ms`, `chill_decay_per_s`).
- Domain: `BossConditions` (`src/domain/combat/`) hält je Ziel (`target_id`) Brand (`EnemyBurn`),
  Schock (`EnemyShock`) und die Frostleiste `BossFrostGauge`. `StatusParams.for_element` (aus
  `for_hit` herausgezogen) und `StatusParams.for_boss_hit` (Frost mit `boss_buildup_factor`, Brand
  ohne Talente). Brand: dieselben Werte wie im Dungeon; Takte kommen mit dem Faktor von Spröde, den
  eigenen Faktor des Ziels rechnet die Arena. Schock: Krits auf das geschockte Ziel × (1 + 25 % ×
  (1 + Zustandsstärke)). Frostleiste: `Schaden / maximales Leben × 1200 × (1 + Zustandsstärke)`;
  voll → 5 s spröde (× 1,2 auf jeden Schaden, auch Brand-Takte), danach leer und 5 s gesperrt; ein
  Frost-Treffer während Spröde verlängert nichts. Kein Verlangsamen, kein Einfrieren (die Klasse
  bietet dafür nichts an).
- `BossFireballBoost` trägt `element` (Feuer, außer eine Wechsel-Rune wechselt es) und
  `status_power_bonus` aus `AbilityEffectTally`; Schaden und alles andere bleiben gleich.
- `BossArenaConditions` (`src/features/boss_arena/`) verbindet Arena und Domain: Element der Treffer
  (Feuerball nach dem Boost, Kunstwerke immer Feuer ohne Zuschlag), Zustandsstärke aus den Endwerten
  plus Zuschlag der Rune, volles Leben der Ziele, Brand-Takte nur an Zielen, die es noch gibt und die
  gerade nicht abwehren (`deflect_hit`), Zustände verschwundener Diener werden vergessen.
- Arena: `_on_effect_hit` wendet nach den Kunstwerk-Effekten Schock und Spröde an (auf den Wurf, den
  der Boss bekommt, so multipliziert sich Spröde mit seinem eigenen Faktor), danach legt der Treffer
  seinen Zustand auf. Neu `_deal_damage` für Treffer und Brand-Takte: Takte laufen durch
  `get_damage_taken_multiplier`, lösen Lebensraub mit dem Brand-Koeffizienten (0,1) aus, zeigen die
  kleine Brand-Zahl (`DUNGEON_BURN`) und spielen keinen Trefferton. Zustände laufen nur im laufenden
  Kampf (`_run_fight_frame`), nicht im Nachlauf.
- **`boss_arena.gd` 990 → 983 Zeilen.** Ausgelagert: die Debug-Tasten des Warlock
  (`WARLOCK_DEBUG_ACTIONS`, `BossArenaDebug.handle_warlock_input`), die Abklingzeiten der
  Übungsanzeige (`FireballWeapon.get_cooldown_duration_ms`, `BlinkAbility.get_cooldown_duration_ms`)
  und die Zustände selbst (`BossArenaConditions`).
- Übungsziel: nimmt alle Zustände an; Brand-Takte zählen als Schaden, aber nicht als Treffer und nicht
  als „letzter Schaden“ (`PracticeTargetState.take_tick`).
- Frostleiste (schlicht, Etappe 7 macht die Optik): ein `EntityHealthBar` aus Code, als Kind der
  Lebensleiste des Bosses (`BossCharacter.get_health_bar` sucht `%HealthBar`, alle vier Bosse haben
  ihn), so breit wie diese und 3 Einheiten darunter (beim Deathknight liegen Schild- und Zauberleiste
  darüber, nichts überlappt); beim Übungsziel unter dem Kreis. Sichtbar, solange Frost drin ist, der
  Boss spröde ist (Eisweiß mit der Restzeit: die Leiste läuft leer statt voll, also nicht nur Farbe)
  oder die Sperre danach läuft (leer). Keine Szene geändert.
- Tests: `test_boss_conditions.gd` (Brand-Takte aus der Config, Dauer, Zustandsstärke; Schock-Krit,
  ohne Krit nichts, Ablauf; Frostleiste relativ zum Leben, schneller mit Zustandsstärke, spröde
  ×1,2 für 5 s, Sperre 5 s, Abklingen nach der Pause, Spröde verstärkt Brand-Takte, Ziel ohne Leben
  ohne Leiste), `test_boss_arena_conditions.gd` (Blitz-Feuerball schockt, Kunstwerke bleiben Feuer,
  Zuschlag der Rune, Frost macht spröde, Diener ohne Leiste, Takte fallen bei Abwehr und
  verschwundenen Zielen weg, Leiste unter Übungsziel und unter der Lebensleiste des Warlock, Takt in
  der Arena durch den Faktor 1,5 des Bosses, immun = kein Takt, Übungsziel zählt Takte nicht als
  Treffer; durchgehend über `GameState.insert_rune`: Blitzwechsel im Stab → Krit am Boss × 1,25,
  Frostwechsel → spröde × 1,2 und der Boss bekommt dasselbe Delta (kein Verlangsamen); der Schild des
  Deathknight schluckt den Takt), `test_element_conversion.gd` (Boost trägt Element und Zuschlag),
  `test_status_effect_config.gd` erweitert.

**Bewusst anders als im PRD:**

- **Spröde nicht in `get_damage_taken_multiplier` der Bosse,** sondern als Faktor auf den Wurf, bevor
  der Boss ihn bekommt. Ergebnis gleich (multipliziert sich mit seinem Faktor), aber kein Eingriff in
  vier Boss-Klassen und ihre Domain-Zustände.
- **Frostleiste nur am Boss selbst und am Übungsziel.** Von Dienern, Ankern, Käfig und Kette kennt die
  Arena kein volles Leben; Frost-Treffer auf sie machen nur Schaden. Brand und Schock wirken an allen
  Zielen, die Schaden nehmen.
- **Grundlage von Brand und Frostleiste** ist der Wurf nach den Kunstwerk-Effekten, aber vor Schock,
  Spröde und dem Faktor des Bosses (im Dungeon: nach allen Faktoren). Sonst rechneten die Takte den
  Faktor des Bosses doppelt.
- **Element über den Boost, nicht über jeden Treffer:** Alle Feuerbälle eines Kampfs (Haupttreffer,
  Zwilling, Fächer, Explosion) haben dasselbe Element. Die Signale der Waffe sind unverändert.
- **Zustandsstärke** wird beim Kampfstart gelesen (wie der Boost), nicht bei jedem Treffer neu.
- **Aussehen in der Arena:** Der Feuerball sieht mit Wechsel-Rune weiter wie Feuer aus; die
  Sprite-Animation lässt sich nicht sinnvoll tönen (orange × türkis = braun). Kommt mit Etappe 7a.
  Am Boss sieht man Brand nur an den kleinen Brand-Zahlen, Schock nur an größeren Krits; Tönung bzw.
  Optik am Boss kommt mit Etappe 7.

**Von Claude Code entschieden:**

- **Kunstwerke im Boss-Kampf sind Feuer** (Glutorbit, Rachefeuer, Phönixfeder-Explosion), wie im
  Dungeon, und setzen auch mit Wechsel-Rune in Brand. Der Zwilling des Zwillingsfeuers und die
  Explosion des Glutkerns sind Feuerbälle und haben das Element der Rune.
- **Ohne Wechsel-Rune brennt der Boss jetzt** durch jeden Feuerball: rund 5 % des Treffers je Sekunde,
  stapelt nicht. Bei zwei Schuss je Sekunde sind das grob +2–3 % Schaden. Die Boss-Simulation rechnet
  weiter ohne Zustände (PRD 6.6), die gemessene Spielerstärke ändert sich nicht; echte Kämpfe werden
  minimal leichter.
- **Brand-Takte an einem gerade immunen Boss** (Seelenhirte in der Seelenernte, Archivar in den
  Zwischenphasen) machen keinen Schaden und zeigen keine „Immun“-Zahl; der Seelenhirte zeigt seine
  Funken am Schutzring je Takt. Ein Schild (Deathknight) schluckt Takte wie Treffer (läuft über
  `take_damage`, Test). Takte an Dienern wirken wie kleine Treffer: Ein Schildträger zeigt je Takt
  sein Abblocken, ein Seelenanker setzt seine Erholung zurück.
- Ein ausgeblendeter Boss (Warlock im Strahlenkreuz) brennt weiter, die Takte in dieser Zeit verfallen.
- Brand-Takte zählen als verursachter Schaden des Kampfs (Buchung, Lebensraub mit 0,1).
- Maße der Frostleiste: 5 Einheiten hoch, Ecken 2, 3 Einheiten unter der Lebensleiste, Hintergrund
  dunkles Blau (55 %), Füllung Frost-Akzentfarbe `#9ff3ea`, spröde `#eefcff`.

Volle Testsuite (`tools/check.ps1`): 9783 Tests, 9777 grün, 4 Risky/Pending, 2 rot (die bekannten in
`test_reference_builds.gd`); gdformat und gdlint sauber.

**Hinweis zum Ablauf:** Die Tests dieser Etappe sind nach der Umsetzung geschrieben, nicht rot vorweg.
Einzelne Testdateien lassen sich so filtern: `"$GODOT_BIN" --headless --path . -s addons/gut/gut_cmdln.gd
-gconfig= -gdir=res://tests/features -gprefix=test_ -gselect=boss_arena_conditions -gexit` (das leere
`-gconfig=` hebelt `.gutconfig.json` aus). Ein Test auf `ArenaCombatTestCase` mit eigenem
`before_all` muss `super.before_all()` rufen.

**Erwartete Simulationswerte:** unverändert (Boss-Simulation und Spielerstärke kennen keine Zustände).
Geändert hat sich nur die Test-Hilfe `hit_the_boss_once` (`arena_encounter_test_case.gd`): Sie
wartet jetzt, bis kein Feuerball mehr fliegt, weil ein Brand-Takt des vorigen Treffers den Schaden
sonst schon vor dem zweiten Treffer steigen ließ (`test_the_damage_booked_is_the_whole_damage_of_the_fight`).

**Regeln-Fenster und Enzyklopädie:** noch nicht (Etappe 8). Die Boss-Seiten nennen die Zustände nicht.

**Prüfpunkte im Spiel:**

- Warlock (oder ein anderer Boss) ohne Wechsel-Rune: Nach Treffern steigen kleine orange Brand-Zahlen
  über dem Boss auf, etwa alle 0,5 s, bis 3 s nach dem letzten Treffer. Stört das, sind sie in Etappe 7
  zusammenzufassen.
- Mit Frostwechsel: Unter der Lebensleiste erscheint eine türkise Leiste, die sich mit Treffern füllt
  und ohne Treffer nach 1 s sinkt. Voll wird sie eisweiß und läuft in 5 s leer; in dieser Zeit sind die
  Schadenszahlen 20 % größer. Danach bleibt sie 5 s leer. Der Boss bewegt sich normal. Prüfen: Breite
  und Abstand bei allen vier Bossen (Seelenhirte, Archivar mit großen Leisten), Lesbarkeit.
- Mit Blitzwechsel: Krits sind nach dem ersten Blitz-Treffer rund 25 % größer, keine Brand-Zahlen
  mehr vom Feuerball (Glutorbit/Rachefeuer brennen weiter).
- Seelenhirte in der Seelenernte (immun) oder Archivar in der Zwischenphase: Brennt er, kommen keine
  Brand-Zahlen und kein Schaden; die Leiste des Kampfs zählt nichts dazu.
- Übungsziel (Debug-Build, Arena ohne Boss): Brand-Zahlen, Frostleiste unter dem Kreis; die Anzeige
  oben links zählt Takte im Gesamtschaden, nicht bei „Treffer“.

### Etappe 7: Optik der Zustände, Schadenszahlen je Element, Talent-Hinweis (03.12.2026)

**Fertig (PRD 6.5, Teil 1):**

- `ElementLook` je Element (`ElementDef.look`, Sub-Resources in `element_config.tres`): Farbe,
  Lichtfarbe, Deckkraft, Mustergröße, Tempo, Randbreite und Faktor des Musters am Boss; `validate()`
  mit Test.
- Shader der Zustände `condition_look.gdshader` (ein geteiltes `ShaderMaterial`, je Sprite
  `instance uniform`, `ConditionLookMaterial`): Brand = aufsteigende Flammenzungen über dem Umriss,
  flackernder Rand und Glut; Kälte = Reif kriecht je nach Kälte von den Rändern nach innen, mit
  Kristallzellen und Funkeln; eingefroren = Eispanzer mit Facetten und Eisschicht um den Umriss;
  Schock = springende Blitzbögen in Stufen, knisternder Saum, der Körper zuckt um einen Bildpunkt;
  spröde (nur Boss) = Eis mit wachsenden Rissen und Glanz. Form und Bewegung, nicht nur Farbe. Die
  Muster liegen in Welt-Einheiten (kein Springen zwischen Atlas-Bildern).
- `ConditionStrengths` (Domain) übersetzt Gegner-Zustände bzw. `BossConditions.TargetConditions` in
  Stärken 0–1; am Boss ist Reif = Füllung der Frostleiste.
- Gegner: `DungeonEnemies.element_config` (Szene), `EnemyView` setzt das Material nur, solange ein
  Zustand wirkt; Versengen und ein fehlendes Material bleiben beim Farbton (`get_condition_tint`).
- Boss: `BossCharacter.get_body_sprite()` (Knoten „Sprite“ bei allen vier Körpern),
  `BossArenaConditions` setzt den Shader je Frame (Muster am Boss × `boss_pattern_factor`).
- Frostleiste `FrostGaugeBar`: schräge Facetten und gezackte Eiskante, spröde mit Zickzack-Riss;
  Werte in der `StatusEffectConfig` (`frost_bar_crystal_color`, `frost_bar_facet_spacing`,
  `brittle_crack_color`).
- Schadenszahlen je Element (`DamageNumberConfig.get_hit_style`, Gruppe „Elemente“): normale
  Treffer, Schwäche und Boss-Treffer in der Farbe ihres Elements; Krit-Farbe und gedämpfte Resistenz
  bleiben. Krit auf geschocktes Ziel: × 1,3 und „★“ vor der Zahl (Dungeon und Boss).
- Takte (`TickNumberBatcher`, Domain): Brand, Feuerpfützen und Aschefelder erscheinen je Gegner als
  eine Zahl je `tick_number_interval_ms` (1000); Summen, die auf 0 gerundet wären, entfallen. Der
  Schaden kommt weiter je Takt an. Im Boss-Kampf ebenso (je Ziel, eigene Kampfuhr).
- Talente-Fenster: `AbilityUpgradeEffect.get_required_element()` (`BurnEffect`,
  `SpreadingFireEffect` → Feuer). Ist der Feuerball durch eine Wechsel-Rune Frost oder Blitz, sind
  „Brand“ und „Lauffeuer“ grau, Tooltip und Detail zeigen „Wirkt nicht: Dein Zauber ist nicht Feuer.“
  (`MasteryUiConfig.element_mismatch_format`, `TalentElementHint`).
- `tools/benchmark_condition_render.gd`: Bildzeit von 150 Gegnern mit Zuständen im Fenster, mit
  `tint` zum Vergleich ohne Shader.

**Bewusst anders als im PRD:**

- Die Farben der Zahlen stehen in der `DamageNumberConfig` (dort liegen alle Zahlenfarben), nicht im
  `ElementLook`.
- Zeichen des Schock-Krits ist „★“: Die Schrift (Inter) hat kein ϟ, ↯ oder ⚡.
- Auch Feuerpfützen und Aschefelder werden gesammelt (alle Takte mit `is_burn`). Im Dungeon erscheint
  ein Rest erst mit dem nächsten Treffer-Durchlauf, also nur, solange irgendetwas trifft; ein Rest
  am Ende des Laufs verfällt. Im Boss-Kampf wird jeden Frame geleert.
- Am Boss trägt nur der Körper den Shader; Diener, Anker, Käfig und das Übungsziel nicht (nur Zahlen
  und Frostleiste). Die Frostleiste ist gezeichnet (Linien, Polygon), kein Shader.

**Von Claude Code entschieden:**

- Der Shader wirkt nur, solange ein Zustand wirkt (sonst kein Material, kein Mehraufwand).
- Feuer `#ff6a1a`, Frost `#9ff3ea` (= Frost-Akzent), Blitz `#f4e04d`; am Boss Muster × 2,5. Frost
  (Türkis, Farbton ≈ 174°) neben dem Deathknight-Eisblau (`#7dd3fc`, ≈ 199°) ist unterscheidbar; der
  spröde Deathknight ist graublau mit dunklen Rissen.
- Zahlenfarben Feuer `#ffc494`, Frost `#b4f4ff`, Blitz `#f4ee9c` (hell, auf dunklem Grund lesbar).
- Muster nie feiner als drei Bildpunkte des Sprites.
- Ein Test der Etappe 6a erwartet jetzt eine Zahl statt zwei (der Takt wird gesammelt):
  `test_burn_ticks_in_the_arena_go_through_the_factor_of_the_boss`.

**Leistung** (`benchmark_condition_render.gd`, 150 Gegner, 1920×1080, ohne VSync): vor der Etappe
(HEAD) 6,35–6,48 ms; jetzt mit Shader 6,75–7,12 ms, im selben Lauf ohne Shader (`tint`) 6,73–6,87 ms.
Mehraufwand rund 2 % (gegen HEAD gemessen höchstens rund 10 %, Streuung zwischen den Läufen).

**Erwartete Simulationswerte:** unverändert (nur Anzeige).

**Regeln-Fenster und Enzyklopädie:** noch nicht (Etappe 8). Geschosse, Einschläge, Partikel,
„Blitzen verringern“ und Töne: Etappe 7a.

Volle Testsuite (`tools/check.ps1`): 9814 Tests, 9807 grün, 4 Risky/Pending, 3 rot: die zwei bekannten
in `test_reference_builds.gd` und `test_chests_view.gd` (`DungeonDamageNumbers.create` ohne Szene);
der dritte ist danach behoben (`create` ohne Szene sammelt keine Takte), die Datei einzeln grün.
gdformat und gdlint sauber. Neue Tests zuerst rot (fehlende Klassen), dann grün.

**Prüfpunkte im Spiel:**

- Dungeon mit Feuerball: Brennende Gegner lodern (Flammen über dem Kopf, Glut), nach 3 s ohne Brand
  wieder normal. Eine Brand-Zahl je Gegner und Sekunde statt vieler kleiner.
- Mit Frostwechsel: Reif wächst von den Rändern, eingefrorene Gegner sind türkises Eis, aber noch
  erkennbar. Mit Blitzwechsel: gelbe Bögen springen, der Gegner zuckt; Krits auf geschockte Gegner
  sind größer mit „★“. Ist es zu unruhig (viele Gegner), Deckkraft/Tempo in `element_config.tres`
  senken.
- Boss mit Frostwechsel: Die Leiste hat Facetten und eine Eiskante, spröde Risse; der Boss überzieht
  sich mit Reif und wird spröde zu Eis mit Rissen. Warlock: Sein Bild hat gerasterte Pixel, Reif und
  Blitzsaum wirken daran körnig (prüfen).
- Talente: Wechsel-Rune einsetzen, Talente öffnen: „Brand“ und „Lauffeuer“ grau mit Hinweis; ohne
  Rune normal.
- Bildrate in großen Horden (Friedhof) mit vielen Zuständen.

### Etappe 7a: Geschosse, Einschläge, Höhepunkte, Blitzen verringern, Töne (03.12.2026)

**Fertig (PRD 6.5, Teil 2):**

- Geschosse je Element: `ElementLook.projectile` (eine `FireballEffectLookConfig` je Element mit
  Kern, Glühen, Schweif und Einschlag-Funken) und `projectile_detail`: Frost = Eiskristalle drehen
  sich um den Kern, Blitz = zuckende Entladungen springen ruckartig vom Kern ab
  (`ElementProjectileDetail`). Feuer bleibt der Feuerball von heute. Fehlt einem Element das
  Geschoss, wird der Feuerball wie bisher in der Akzentfarbe getönt. `ElementFireballLooks` wählt
  das Aussehen für Dungeon (`DungeonFireball`) und Boss-Arena (`FireballWeapon`).
- Einschläge je Element: Das Element reist mit (`DungeonFireballStep.impact_elements`,
  `add_impact`); Pfützen-Explosionen bleiben Feuer. Frost = Reifring am Boden, Blitz = Verästelung
  nach außen und hellerer Lichtblitz (`impact_ring_*`, `impact_fork_*`, `impact_flash_factor`).
  Im Boss-Kampf sieht der Feuerball mit Wechsel-Rune wie sein Element aus (Geschoss und Einschlag).
- Höhepunkte (`ElementHighlight`, gesammelt im `ElementHighlightPool`): Lauffeuer = Flammenzunge im
  Bogen vom toten Gegner zum neuen Ziel; Frost = der Eisblock zerspringt in Scherben, wenn ein
  Gegner auftaut oder eingefroren stirbt; Blitz = Blitzeinschlag von oben bei jedem Krit auf ein
  geschocktes Ziel. Kurzes Licht (`PointLight2D`) bei Frost und Blitz, Partikel (Glut, Eisstaub,
  Funken). Am Boss: Blitzeinschlag beim Schock-Krit, kleine Scherben bei Treffern auf den spröden
  Boss, große Scherben, wenn er nicht mehr spröde ist.
- Auslöser ohne neue Ereignislisten: `ConditionSnapshot` (Domain) vergleicht die Zustände eines
  Gegners mit dem letzten Bild (nur steigende Flanken); dafür zählen `EnemyShock.crits_taken` und
  `EnemyBurn.catch_count`/`caught_from` mit. `ConditionSnapshot.key_of_enemy` ist ein billiger
  Schlüssel je Bild, erst bei einer Änderung wird verglichen (150 Gegner je Bild).
- Der Eisblock wächst beim Einfrieren in `freeze_grow_s` zu (`ConditionStrengths.of_enemy`).
- Obergrenzen (`ElementConfig`, Gruppe „Höhepunkte und Leistung“): höchstens
  `max_highlights_per_element` (6) gleichzeitig je Element, ein weiterer fällt weg; höchstens
  `max_highlight_lights` (2) Lichter, das Licht leuchtet nur `highlight_light_duration_s`; ab
  `particle_enemy_limit` (100) Gegnern im Bild keine Partikel der Höhepunkte.
- „Blitzen verringern“ (Einstellungen, direkt unter „Animationen reduzieren“;
  `UiSettings.reduce_flashing`, `InterfaceService.is_flashing_reduced()`): Lichtblitz der
  Einschläge, Licht und Helligkeit der Höhepunkte × `reduced_flash_factor` (0,25), der
  Blitzeinschlag flackert nicht mehr. Nicht gedämpft: das Flackern des Blitz-Geschosses selbst
  (`flicker_amount` 0,35 bei 14 je Sekunde, Entladungen 18 je Sekunde) und die Shader der Zustände.
  Fehlt der Schlüssel im gespeicherten Stand, gilt
  `InterfaceConfig.default_reduce_flashing` (aus), keine Migration.
- Töne (`SoundEvent.Id` 62–68, `audio_config.tres`): `CONDITION_BURN`, `CONDITION_CHILL`,
  `CONDITION_SHOCK` beim Anlegen, `ENEMY_FROZEN`, `FREEZE_SHATTER`, `SHOCK_STRIKE`,
  `BURN_SPREAD` bei den Höhepunkten (`ConditionCues`, `ElementHighlightPool`). Kleine Höhepunkte
  (Treffer auf den spröden Boss) ohne Ton und Licht.
- `tools/benchmark_condition_render.gd` läuft jetzt als Szene (`benchmark_condition_render.tscn`,
  damit die Autoloads da sind), mit Geschossen, Element, Höhepunkten und Bildschirmfoto.

**Bewusst anders als im PRD:**

- Kein Leuchten über `WorldEnvironment`-Glow (das Projekt hat keins); Geschosse, Einschläge und
  Höhepunkte leuchten durch additives Zeichnen und kurzes `PointLight2D`.
- Der Schweif von Frost und Blitz bleibt wie beim Feuerball (`CPUParticles2D`), nur mit eigenen
  Werten; Partikel der Höhepunkte sind `GPUParticles2D`.
- Ein Höhepunkt über der Obergrenze fällt weg, statt den ältesten zu ersetzen (kein Flackern, wenn
  viele gleichzeitig kommen).
- Boss-Arena: Zwillings-Feuerbälle und Glutkern-Explosionen schlagen im Aussehen der Wechsel-Rune
  ein (die Einschlag-Ereignisse kennen ihr Geschoss nicht), ihr Schaden bleibt Feuer.
- `CONDITION_BURN` hat keine Datei (Brand ist häufig, ein Ton je Gegner wäre zu viel).

**Von Claude Code entschieden:**

- Werte in `element_config.tres`: Frost Kern 7, Schweif 28 Teilchen / 0,4 s, 3 Kristalle, Reifring
  44, Zerspringen 0,6 s mit 10 Scherben, Licht 0,9 für 0,2 s; Blitz 3 Entladungen 18 lang, 18 neue
  je Sekunde, 5 Äste à 46, Lichtblitz × 1,6, Einschlag 0,35 s, 160 hoch, Licht 1,6 für 0,15 s;
  Flammenzunge 0,5 s, 30 hoch, ohne Licht. Der Eisblock wächst in 0,25 s zu.
- Töne aus Daniels Auswahl `SoundEffekte/_Auswahl_Spiel_Godot/02_Zauber` nach `assets/audio/elements/`
  kopiert: `freeze.wav` (eis_zauber_freeze, `ENEMY_FROZEN`), `shatter.wav` (eis_treffer_crush,
  `FREEZE_SHATTER`), `chill.wav` (eis_treffer_crack, `CONDITION_CHILL`), `shock.wav` (blitz_arc,
  `CONDITION_SHOCK` und `SHOCK_STRIKE`), `burn_spread.wav` (feuerball_whoosh, `BURN_SPREAD`).
  Vorschlag, Daniel hört sie sich an.
- Schock-Krit „★“ jetzt × 1,12 statt × 1,3 (`shock_crit_size_factor`): fällt auf, verdeckt die
  Nachbarzahlen aber nicht mehr.
- Für die Leistung: Linien ohne Kantenglättung, Scherben, Äste und Kristalle je ein Zeichenaufruf,
  ein gemeinsames Material, Kristalle drehen den Knoten statt neu zu zeichnen.

**Leistung** (`benchmark_condition_render.tscn`, 150 Gegner mit Zuständen, 20 Geschosse, alle 6
Bilder ein Höhepunkt, 1920×1080, ohne VSync, Läufe abwechselnd; im Hintergrund liefen Editor und
Spiel): Gegen den echten Stand vor Etappe 7 (Worktree auf `221e4f70`, dieselbe Messung ohne
Höhepunkte) 7,66–8,07 ms. Jetzt: ohne Shader und Höhepunkte (`tint`) 8,30–8,50 ms (rund +5 %), mit
Shader ohne Höhepunkte (`nohl`) 8,43–8,96 ms (rund +9 %), mit Shader und Höhepunkten Feuer
8,60–8,96 ms, Frost 8,55–9,00 ms, Blitz 8,97–9,14 ms (rund +11 bis +16 %). **Die Grenze von 10 % ist
in dieser Dauerlast überschritten**, vor allem durch Etappe 7 (Shader) plus die Höhepunkte; zehn
Höhepunkte je Sekunde bei 20 ständig fliegenden Geschossen ist mehr als im Spiel. Bereits gespart:
Linien ohne Kantenglättung, ein Zeichenaufruf je Form, gemeinsames Material, Licht nur 0,15–0,2 s,
Schnappschuss nur bei geändertem Schlüssel, leichterer Frost-Schweif. Weitere Stellschrauben, falls
es im Spiel ruckelt: `max_highlights_per_element`, `particle_enemy_limit`, `trail_amount`.

**Erwartete Simulationswerte:** unverändert (nur Anzeige und Ton; die Zähler zählen nur mit).

**Regeln-Fenster und Enzyklopädie:** Etappe 8.

Volle Testsuite (`tools/check.ps1`): 9861 Tests, 9855 grün, 4 Risky/Pending, 2 rot (die bekannten in
`test_reference_builds.gd`). gdformat und gdlint sauber. Neue Tests zuerst rot, dann grün.
`dungeon_world.gd` (997) und `boss_arena.gd` (982) unverändert.

**Prüfpunkte im Spiel:**

- Dungeon mit Frostwechsel: Geschoss türkis mit kreisenden Kristallen und Reifschweif, Reifring beim
  Einschlag; ein Gegner friert sichtbar zu, beim Auftauen oder Tod springt der Block in Scherben (mit
  Ton).
- Mit Blitzwechsel: gelbes, zuckendes Geschoss mit Entladungen, Verästelung beim Einschlag; Krit auf
  geschockt → Blitzeinschlag von oben mit kurzem Licht, „★“-Zahl nicht mehr zu groß.
- Feuerball mit Lauffeuer: Flammenzunge springt im Bogen vom toten zum neuen Gegner.
- Boss-Kampf mit Wechsel-Rune: Geschoss und Einschlag im Element; Blitz-Krits schlagen ein; spröder
  Boss: kleine Scherben je Treffer, große beim Ende von spröde.
- Einstellungen → „Blitzen verringern“ an: Lichtblitze und Blitzeinschlag deutlich dunkler, kein
  Flackern; bleibt nach Neustart gespeichert.
- Töne anhören (Lautstärke, nicht zu oft); große Friedhof-Horde mit Blitz: Bildrate (Messung über
  10 %, siehe Leistung), wirkt es zu unruhig?
- Mit „Blitzen verringern“: Ist das flackernde Blitz-Geschoss noch zu unruhig? Dann auch dort dämpfen.

### Nachbesserung 7b: Leistung unter 10 %, Blitz-Geschoss bei „Blitzen verringern“ (04.12.2026)

**Fertig:**

- **Leistung.** Die Messung zerlegt jetzt jedes Bild (`benchmark_condition_render.gd` gibt dazu
  den Abgleich `DungeonEnemies.sync`, Zeichnen-CPU und GPU aus). Ergebnis: GPU (1,4–1,6 ms) und
  Zeichnen-CPU (2,8–3,1 ms) sind mit und ohne Optik gleich, der Shader der Zustände kostet auf der
  GPU nichts Messbares. Die Mehrkosten lagen fast ganz im GDScript je Gegner und Bild: Der Abgleich
  stieg von 1,21 ms (vor Etappe 7) auf 1,98–2,09 ms (ein neues `ConditionStrengths`-Objekt, die
  globale Transformation und zwei `set_instance_shader_parameter` je Gegner und Bild).
  Jetzt fragt die Ansicht je Bild nur einen Vektor ab (`ConditionStrengths.vector_of_enemy`, ohne
  neues Objekt) und setzt Material und Shader-Parameter nur, wenn sich Zustände oder Größe ändern
  (`EnemyView`). Der Abgleich liegt bei 1,46–1,50 ms. Am Aussehen ändert sich nichts.
- **„Blitzen verringern“ dämpft das Blitz-Geschoss.** Mit der Einstellung flackert das Glühen
  jedes Geschosses nur mit `reduced_flash_factor` (0,25) seiner Stärke und höchstens
  `reduced_flicker_max_per_s` (neu in `ElementConfig`, 3) je Sekunde: Blitz 0,35 bei 14/s →
  0,0875 bei 3/s; die Entladungen um den Blitz-Kern springen höchstens 3- statt 18-mal je Sekunde
  neu. Frost (0,04 bei 1,5/s) und der Feuerball (0,12 bei 3/s) flackern nur schwächer, im selben
  Takt. `ElementFireballLooks` hält dafür gedämpfte Kopien bereit; die Configs bleiben unverändert,
  und jedes neue Geschoss fragt die Einstellung (umschalten mitten im Lauf wirkt ab dem nächsten
  Geschoss).

**Messung** (gleicher Aufbau wie 7a: 150 Gegner mit Zuständen, 20 Geschosse, alle 6 Bilder ein
Höhepunkt, 1920×1080, ohne VSync; Vergleichsbasis wieder ein Worktree auf `221e4f70` mit derselben
Messung ohne Höhepunkte; fünf Runden abwechselnd, Editor und Spiel liefen im Hintergrund):

| Lauf | Bildzeit min–max (Median) | gegenüber der Basis (Median) | Abgleich (Median) |
|---|---|---|---|
| Basis vor Etappe 7 | 7,79–8,28 ms (8,08) | – | 1,23 ms |
| Feuer mit Höhepunkten | 8,02–8,36 ms (8,23) | +1,9 % | 1,46 ms |
| Frost mit Höhepunkten | 8,37–8,51 ms (8,44) | +4,4 % | 1,50 ms |
| Blitz mit Höhepunkten | 8,27–8,58 ms (8,34) | +3,3 % | 1,46 ms |

Vorher (dieselbe Sitzung, vor der Änderung, Einzelläufe): Feuer 8,99, Frost 8,72, Blitz 8,87–9,27 ms
bei einer Basis von 7,62–8,11 ms (+11 bis +16 %, wie in 7a). Die Grenze von 10 % hält jetzt mit Abstand.

**Bewusst anders als vorgeschlagen:**

- Keine Partikel-Schwelle gesenkt, keine Höhepunkte oder Lichter stärker gedeckelt, kein Shader
  vereinfacht und kein „Shader nur bei sichtbaren Gegnern“: Die Messung zeigt, dass weder GPU noch
  Partikel (bei 150 Gegnern ohnehin aus, `particle_enemy_limit` 100) die Mehrkosten verursachen.
  Die Optik bleibt deshalb genau wie in 7a, und `element_config.tres` behält alle Werte aus 7a.
- Die Messung schmeichelt dem Zwischenspeicher: Die Horde läuft im Messaufbau nicht, die Zustände
  bleiben gleich. Im Spiel sinkt die Kälte jedes Bild, unterkühlte Gegner setzen das Material dann
  weiter je Bild (wie vor 7b; die Zustände werden dabei einmal gelesen, ohne zweites Objekt). Brand,
  Schock und Eingefroren ändern sich selten und sparen voll. Eine große Frost-Horde spart also am
  wenigsten.
- Die Shader der Zustände (Zucken des Schocks, Flackern des Brands am Körper) dämpft „Blitzen
  verringern“ weiter nicht; das stand nicht im Auftrag und bleibt offen.

**Von Claude Code entschieden:**

- Grenze 3 Wechsel je Sekunde (`reduced_flicker_max_per_s`) nach der Lichtblitz-Grenze aus WCAG
  2.3.1; die Stärke des Flackerns sinkt mit demselben Faktor wie die Lichtblitze (0,25).
- Die Dämpfung gilt für alle Geschosse, auch den Feuerball (0,12 → 0,03), damit „Blitzen
  verringern“ überall gleich wirkt.

**Erwartete Simulationswerte:** unverändert (nur Anzeige).

Neue Tests zuerst rot (4 von 6 in `test_element_fireball_looks_flashing.gd`), dann grün; dazu
`test_enemy_view_condition_material.gd` (Material folgt jeder Änderung), `vector_of_enemy` in
`test_condition_strengths.gd`, die neue Grenze in `test_element_look_7a.gd`.
`dungeon_world.gd` (997) und `boss_arena.gd` (982) unverändert. Volle Testsuite (`tools/check.ps1`):
9869 Tests, 9863 grün, 4 Risky/Pending, 2 rot (die bekannten in `test_reference_builds.gd`);
gdformat und gdlint sauber.

**Prüfpunkte im Spiel:**

- Einstellungen → „Blitzen verringern“ an, Dungeon mit Blitzwechsel: Das gelbe Geschoss pulsiert
  nur noch leicht und langsam, die Entladungen springen etwa dreimal je Sekunde statt zu flirren.
  Ohne die Einstellung: wie bisher.
- Große Friedhof-Horde mit Frost oder Blitz: läuft es flüssig? Die Zustände an den Gegnern
  (Flammen, Reif, Eispanzer, Blitzbögen) sehen aus wie vorher; Reif wächst und schwindet weiter
  sichtbar mit der Kälte, ein Gegner verliert seine Zustandsoptik, wenn sie endet.

### Etappe 8: Regeln-Fenster, Enzyklopädie, Begriffe, Dev-Schalter, Abschluss (03.12.2026)

**Fertig:**

- **Seite „Elemente und Zustände“** (`InfoSection.Category.ELEMENTS`, am Ende des Enums, weil die
  Enzyklopädie Seiten als Zahl speichert; Beschriftung in `DungeonInfoUiConfig.category_labels`, im
  Regeln-Fenster über `DungeonInfoData.RULES_CATEGORIES`). `ElementInfoBuilder`
  (`src/domain/combat/element_info_builder.gd`) baut sechs Abschnitte: Elemente (Einleitung, je
  Element Name und Beschreibung mit Farbpunkt), Schwächen und Resistenzen (Regel; Stufe, Elite-Faktor
  und Deckel aus `EnemyScalingConfig`/`EliteMultipliers`; „▲“/„▼“; Reihenfolge der Faktoren in
  einem Satz), Brand, Unterkühlung und Einfrieren, Schock (je Überschrift in der Akzentfarbe des
  Elements, alle Zahlen aus der `StatusEffectConfig`, dazu Feuerball-Talente und Zustandsstärke),
  Zustände gegen Bosse (Brand und Schock wirken; Frost nur Frostleiste, „spröde“, Sperre; kein
  Verlangsamen, kein Einfrieren). Texte in `ElementInfoConfig` (`element_info_config.gd/.tres`,
  Feld `ElementConfig.info`, mit `validate()`), nie im Builder.
- **Seite „Gegner“:** Jede Karte nennt Schwäche und Resistenz mit den Werten der gewählten Stufe
  (`EnemyResistanceScaling.resolve` ohne Elite), Schwäche grün („besser“), Resistenz rot
  („schlechter“), Farbpunkt des Elements; ohne Werte „Keine Schwäche, keine Resistenz“. **„Elite-Gegner“:**
  „Resistenzen: 2-fach (Schwächen bleiben), höchstens 75 %“. **„Stärke und Stufen“:** „Ab
  Dungeon-Stufe 5 steigt jede Resistenz der Gegner um 5 Prozentpunkte je Stufe, höchstens auf 75 %.“
  **„Stäbe und Runen“:** neue Regel-Zeile „Stecken zwei Wechsel-Runen im Stab, wirkt nur die vordere“
  (`RuneUiConfig.info_rules_lines`); die zwei Runen selbst standen dort schon seit Etappe 6.
- **Begriffe** (`StatTermDef` in `ability_list_ui_config.tres`, Seite „Begriffe“ mit „i“): Element,
  Schwäche, Resistenz, Brand, Unterkühlung, Einfrieren, Frostleiste, Spröde, Schock, Wirkungsbereich,
  Zustandsstärke (ohne Zahlen, die stehen auf der Seite).
- **Enzyklopädie:** Die Seite steht im Kapitel „Fähigkeiten“ (neben Fähigkeiten, Upgrades,
  Wandlungen), die Gegner-Karten mit Schwäche/Resistenz im Kapitel „Dungeons“ je Dungeon und Stufe.
- **Dev-Schalter** (F7, nur Debug-Build): Auswahl Brand / Unterkühlung / Einfrieren / Schock und
  Knopf „Zustand auf alle Gegner“ legen den Zustand auf alle lebenden Gegner
  (`EnemyConditionDevTool`, Domain; Stärke in `DungeonDevConfig`, Gruppe „Dev-Panel: Zustände“:
  Brand wie nach einem Treffer über 20 % des Lebens, Kälte 50). `DevUpgradePanel.setup` nimmt jetzt
  `DungeonContent`, Horde und `is_debug_build`; `dungeon_world.gd` bleibt bei 997 Zeilen.
- **Offen aus 7b erledigt:** „Blitzen verringern“ dämpft auch die Zustände am Körper. Der Shader hat
  `flash_factor` (Flackern des Brands, Aufhellen des Schocks × `reduced_flash_factor` 0,25) und
  `max_changes_per_s` (Zucken, Entladungen, Brand-Flackern und Frost-Glitzern höchstens
  `reduced_flicker_max_per_s` = 3 Wechsel je Sekunde, sonst 18 bzw. 24). Gesetzt einmal im geteilten
  Material (`ConditionLookMaterial.build`), keine Rechnung je Gegner und Bild; wirkt ab dem nächsten
  Lauf oder Kampf. Shader mit echtem Renderer geprüft (`benchmark_condition_render.tscn`, 150 Gegner,
  Blitz: 6,7 ms, Bild unauffällig).
- `docs/asset-lizenzen.md`: Runenbilder 27 statt 22 (Frostwechsel, Blitzwechsel aus Etappe 6); die
  Töne aus 7a standen schon drin. `docs/sprites.md` führt nur Sprite-Sheets, keine Runenbilder (unverändert).
- Tests: `test_element_info_builder.gd` (20, zuerst rot, Zahlen aus den Configs nachgerechnet: Brand
  3 s/5 %/0,5 s, Kälte 100/250 = 40 % des Lebens, 4 s Abklingen, Einfrieren 1,5 s/Elite 0,75 s,
  Sperre 4 s, Schock 4 s/+25 %, Frostleiste 100/1200 ≈ 8 %, spröde 5 s/+20 %/5 s, Skelett Frost
  Stufe 4 = 25, Stufe 12 = 65, Stufe 16 = 75; Ghul und Seuchen-Ghul im Friedhof; die
  Enzyklopädie-Maske ungefundener Runen lässt Seite, Begriffe und Runen-Regel lesbar),
  `test_dungeon_dev_conditions.gd` (6),
  `test_condition_look_material_flashing.gd` (2); `test_dungeon_info_pages.gd`: eine Seite mehr.
- Volle Testsuite (`tools/check.ps1`, vor den zwei Nachtrags-Tests): 9895 Tests, 9889 grün, 4 Risky/Pending, 2 rot (die bekannten in
  `test_reference_builds.gd`); gdformat und gdlint sauber. `dungeon_world.gd` 997, `boss_arena.gd` 982.

**Bewusst anders als im PRD:**

- **Schwäche und Resistenz in der Enzyklopädie nicht als „???“, bis der Gegner besiegt ist.** Der
  Spielstand kennt keine Kills je Gegnertyp; dafür bräuchte es ein neues Feld samt Schema-Wechsel
  (A8, „kein Feld ohne Not“). Billige Alternative ohne neues Feld, falls gewünscht: verdecken, bis
  der Dungeon einmal geschafft ist (`DungeonProgressEntry.highest_cleared_tier` > 0). Jetzt stehen die
  Werte da, sobald der Dungeon frei ist, wie Leben, Schaden und
  Tempo der Gegner auch. Für den Spieler ist das eher besser: Er soll vor dem Lauf wissen, dass
  Kultisten Feuer widerstehen, um eine Wechsel-Rune zu wählen.
- Es gibt kein Kapitel „Kampf“ in der Enzyklopädie; die Seite steht im Kapitel „Fähigkeiten“.
- Neue Texte nennen „Wechsel-Runen“ statt „Frostwechsel“/„Blitzwechsel“: Die Enzyklopädie verdeckt
  ungefundene Runen überall mit „???“, sonst stünde dort „??? und ??? im Stab …“.
- Der Schatz-Goblin steht auf der Seite „Beute“, nicht bei „Gegner“, und hat keine Werte; er bekommt
  keine Zeile „Keine Schwäche, keine Resistenz“.
- Die Zeichen „▲“/„▼“ stehen als Text in der `ElementInfoConfig` (die `DamageNumberConfig` hängt nicht
  am Spielinhalt); ein Test prüft, dass sie mit `weakness_marker`/`resistance_marker` übereinstimmen.
- Der Dev-Schalter wirkt auf alle lebenden Gegner der Horde, nicht nur die im Bild (auf der Karte des
  Friedhofs sind die übrigen ohnehin nah). Das Dev-Panel ruft dafür selbst `EnemyConditionDevTool`
  auf, statt ein Signal an die Welt zu schicken: Eine Verbindung mehr hätte `dungeon_world.gd` über
  997 Zeilen gebracht.

**Von Claude Code entschieden:**

- Texte der Seite und der elf Begriffe (Wortlaut in `element_info_config.gd` bzw.
  `ability_list_ui_config.tres`); Schwäche auf der Gegner-Karte als „besser“ (grün), Resistenz als
  „schlechter“ (rot), aus Sicht des Spielers.
- Farben der Begriffe: Elemente in ihrer Akzentfarbe, Schwäche Grün `#73d980`, Resistenz das Grau der
  Resistenz-Zahl, Wirkungsbereich und Zustandsstärke in den Farben ihrer Rahmen-Typen.
- „Blitzen verringern“ gilt für die Zustände am Körper ab dem nächsten Lauf/Kampf (das geteilte
  Material wird einmal gebaut; ein Umbau mitten im Lauf wäre Rechnung je Gegner).

**Nachher-Messung** (`tools/measure_ladder.gd -- 100 5`, gestartet auf `d785380b`, während die
Etappe im Arbeitsbaum entstand; die Stärke-Tabelle stand vor der ersten Änderung fest, und Etappe 8
ändert nur Texte, Dev-Werkzeug und Shader-Optik, keinen Kampf-Code, die Zahlen gelten also für den
Stand nach der Etappe):

Stärke-Tabelle: **Zeile für Zeile gleich** wie die Vorher-Messung in Etappe 0 (Kein Gear 100,
Normales 177/186, Viel gegrindet 218/229, Mittleres 384/467, Deathknight-Gear 558/678, Endgear
850/1378, gleiche DPS, EHP und Anteile). Akzeptanzkriterium 7 erfüllt.

| Figur | Krypta 1 | Krypta 2 | Krypta 3 | Krypta 4 | Friedhof 1 | Friedhof 2 | Friedhof 3 | Friedhof 4 | Warlock 1 | Warlock 2 | Warlock 3 | Warlock 4 | Deathknight 1 | Deathknight 2 | Deathknight 3 | Deathknight 4 | Der Seelenhirte 1 | Der Seelenhirte 2 | Der Seelenhirte 3 | Der Seelenhirte 4 |
|---|---|---|---|---|---|---|---|---|---|---|---|---|---|---|---|---|---|---|---|---|
| Kein Gear | 0 % (98 s) | 0 % (124 s) | 0 % (73 s) | 0 % (89 s) | 0 % (131 s) | 0 % (113 s) | 0 % (108 s) | 0 % (97 s) | 0 % · 39 s · 0 % | 0 % · 45 s · 0 % | 0 % · 32 s · 0 % | 0 % · 30 s · 0 % | 0 % · 25 s · 0 % | 0 % · 24 s · 0 % | 0 % · 21 s · 0 % | 0 % · 20 s · 0 % | 0 % · 41 s · 0 % | 0 % · 38 s · 0 % | 0 % · 29 s · 0 % | 0 % · 32 s · 0 % |
| Normales Gear | 20 % (221 s) | 0 % (157 s) | 0 % (155 s) | 0 % (110 s) | 20 % (216 s) | 0 % (195 s) | 0 % (152 s) | 0 % (148 s) | 19 % · 53 s · 16 % | 0 % · 57 s · 0 % | 0 % · 46 s · 0 % | 0 % · 46 s · 0 % | 0 % · 25 s · 0 % | 0 % · 24 s · 0 % | 0 % · 21 s · 0 % | 0 % · 20 s · 0 % | 0 % · 69 s · 0 % | 0 % · 64 s · 0 % | 0 % · 52 s · 0 % | 0 % · 44 s · 0 % |
| Viel gegrindet | 0 % (195 s) | 0 % (173 s) | 0 % (157 s) | 0 % (103 s) | 80 % (156 s) | 0 % (223 s) | 0 % (144 s) | 0 % (162 s) | 52 % · 41 s · 33 % | 4 % · 49 s · 17 % | 0 % · 45 s · 0 % | 0 % · 42 s · 0 % | 1 % · 75 s · 19 % | 0 % · 64 s · 0 % | 0 % · 21 s · 0 % | 0 % · 20 s · 0 % | 0 % · 55 s · 0 % | 0 % · 64 s · 0 % | 0 % · 51 s · 0 % | 0 % · 44 s · 0 % |
| Mittleres Gear | 20 % (264 s) | 0 % (260 s) | 60 % (277 s) | 20 % (244 s) | 100 % | 100 % | 100 % | 100 % | 99 % · 26 s · 70 % | 83 % · 41 s · 44 % | 17 % · 48 s · 34 % | 5 % · 46 s · 15 % | 77 % · 111 s · 42 % | 17 % · 81 s · 17 % | 1 % · 54 s · 2 % | 3 % · 59 s · 21 % | 9 % · 74 s · 15 % | 0 % · 69 s · 0 % | 0 % · 67 s · 0 % | 0 % · 60 s · 0 % |
| Deathknight-Gear | 0 % (107 s) | 0 % (135 s) | 0 % (129 s) | 20 % (152 s) | 100 % | 100 % | 100 % | 100 % | 100 % · 16 s · 87 % | 98 % · 23 s · 68 % | 84 % · 26 s · 47 % | 59 % · 27 s · 41 % | 100 % · 48 s · 90 % | 97 % · 51 s · 78 % | 84 % · 55 s · 60 % | 74 % · 59 s · 53 % | 99 % · 45 s · 65 % | 77 % · 71 s · 25 % | 3 % · 53 s · 11 % | 0 % · 39 s · 0 % |
| Endgear | 40 % (144 s) | 20 % (153 s) | 80 % (148 s) | 0 % (150 s) | 100 % | 100 % | 100 % | 100 % | 100 % · 7 s · 100 % | 100 % · 18 s · 91 % | 100 % · 20 s · 82 % | 100 % · 24 s · 74 % | 100 % · 40 s · 86 % | 99 % · 42 s · 77 % | 96 % · 44 s · 66 % | 89 % · 47 s · 68 % | 100 % · 35 s · 91 % | 100 % · 57 s · 71 % | 90 % · 70 s · 40 % | 25 % · 84 s · 19 % |

Unterschiede zur Vorher-Tabelle:

- **Boss-Zellen sind alle gleich.** Die Boss-Simulation (`BossFightSimulation`) kennt keine Zustände
  (`BossConditions` steckt nur in der Arena); der Basis-Brand am Boss fehlt dort also. Die echten
  Boss-Kämpfe sind dadurch etwas leichter als die Simulation sagt (rund 5 % des Treffers je Sekunde
  für 3 s, nicht stapelnd).
- **Dungeon-Zellen** (je 5 Läufe, ±20 Punkte Rauschen): überwiegend längere Laufzeiten und einige
  höhere Quoten, wie vom Basis-Brand und den Feuer-Schwächen der Ghule erwartet: Krypta 1 Normales
  Gear 0 % (145 s) → 20 % (221 s), Friedhof 1 Viel gegrindet 20 % → 80 %, Friedhof 3 Mittleres Gear
  80 % → 100 %, Krypta 3 Endgear 20 % → 80 %, Krypta 1 Endgear 20 % → 40 %. Etwas schlechter:
  Krypta 2 Mittleres Gear 20 % → 0 %, Friedhof 2 Viel gegrindet 20 % → 0 % (Rauschen bei 5
  Läufen). Zielstärken und Gegner-Skalierung bleiben, wie PRD 10
  sagt, für das Feintuning.

**Akzeptanzkriterien (PRD 12):**

1. Jeder Treffer hat ein Element, alles Heutige ist Feuer: **erfüllt** (Etappe 1,
   `test_ability_hit_elements.gd`; Aufprall und Zug des Wirbels bewusst ohne Element).
2. Ghul „▲“, Kultist „▼“, Elite-Kultist weniger, Stufe 5+ je +5 bis 75 %, Bosse gleich: **erfüllt**
   (Etappe 2).
3. Jede Feuerquelle setzt in Brand, Talent „Brand“ dreimal so stark = 15 % wie vorher: **erfüllt**
   (Etappe 3).
4. Frostwechsel verlangsamt und friert ein, nicht dauerhaft: **erfüllt** (Etappen 4 und 6, Sperre 4 s).
5. Blitzwechsel schockt, Krits sichtbar stärker („★“, Blitzeinschlag): **erfüllt** (Etappen 4, 6, 7a).
5a. Bosse brennen, lassen sich schocken, Frostleiste mit 5 s +20 %, kein Einfrieren: **erfüllt**
   (Etappe 6a). Die Boss-Simulation rechnet die Zustände nicht ein (siehe oben).
5b. Ohne Farbe an Form und Bewegung erkennbar, Bildzeit höchstens +10 %: **erfüllt** nach Messung 7b
   (+1,9 bis +4,4 %); ob die Formen ohne Farbe reichen, ist Daniels Blick (offen).
6. Wirkungsbereich und Zustandsstärke im Charakter-Screen, über „Weite“/„Nachwirkung“, messbar:
   **erfüllt** (Etappe 5).
7. Stärke unverändert, Budget-Grenzen unberührt: **erfüllt** (Tabelle oben gleich). Die zwei roten
   Tests in `test_reference_builds.gd` sind die bekannten aus dem Hirtenstab (seit 30.11., nicht
   durch dieses PRD); `test_power_budget*` sind grün.
8. `dungeon_world.gd` und `boss_arena.gd` nicht länger: **erfüllt** (997 → 997, 990 → 982).
9. Alles im Regeln-Fenster und in der Enzyklopädie, jedes Element mit Akzentfarbe: **erfüllt** mit
   dieser Etappe; **bewusst anders:** Schwäche/Resistenz ohne „???“-Maske (siehe oben).

**Erwartete Simulationswerte:** unverändert (nur Texte, Dev-Werkzeug und Optik).

**Prüfpunkte im Spiel:**

- Im Dungeon Esc → „Dungeon-Regeln“: In der linken Leiste ganz unten „Elemente und Zustände“. Sechs
  Abschnitte, Überschriften von Brand/Frost/Schock in Orange/Türkis/Gelb gut lesbar, Zahlen stimmen
  mit dem Spiel überein (3 s, 5 %, 40 %, 1,5 s, 25 %, Frostleiste rund 8 %, 5 s, 20 %).
- Seite „Gegner“ (Krypta Stufe 1): Skelett „Resistenz gegen Frost: 25 % weniger Schaden“ (rot) und
  „Schwäche gegen Blitz: 25 % mehr Schaden“ (grün), Kultist Feuer-Resistenz; auf Stufe 12 Frost
  65 %. Seiten „Elite-Gegner“ und „Stärke und Stufen“ mit der neuen Zeile.
- Seite „Begriffe“: elf neue Begriffe, „i“-Tooltip mit „Betrifft“ und „Erhöht durch“. Texte gegenlesen.
- Enzyklopädie → „Fähigkeiten“: neuer Reiter „Elemente und Zustände“; Suche „Schock“ findet ihn.
- „Stäbe und Runen“: Regel-Zeile zu zwei Wechsel-Runen.
- Debug-Build, im Lauf F7: unten „Brand/Unterkühlung/Einfrieren/Schock“ und „Zustand auf alle
  Gegner“ – jede Wahl einmal probieren (Einfrieren: alle Gegner im Eisblock, danach 4 s immun).
- Einstellungen → „Blitzen verringern“ an, **neuer Lauf**, dann per F7 Schock und Brand auf alle:
  Schock zuckt und springt nur noch ruhig (etwa dreimal je Sekunde), kaum Aufhellen; Brand flackert
  schwächer. Ohne die Einstellung wie bisher.

## Zauber: Kettenblitz und Pulsschlag, neue Runen (PRD_Zauber_Kettenblitz_Pulsschlag, Build-Vielfalt Teil 2, ab 03.12.2026)

### Etappe 0: Tabelle 4.4 am Code geprüft, Kunstwerk-Effekte, Erstsiege (03.12.2026)

**Stand:** nur gelesen und geprüft, kein Code geändert. Die Tabelle unten ist der **Ist-Stand** (was
heute mit dem Feuerball verdrahtet ist) und das **Ziel** für Kettenblitz und Pulsschlag; „Ziel“
heißt: Die Etappen 2 bis 5 müssen es bauen, heute wirkt es nur, weil es nur den Feuerball gibt.

**Tabelle 4.4, Zeile für Zeile am Code:**

| Bestand | Ist-Stand im Code | Feuerball | Kettenblitz | Pulsschlag |
|---|---|---|---|---|
| Runen mit Tag Projektil (Mehrfachprojektile, Durchbohren, Feuerring, Glutbersten, Schnelle Geschosse) | `required_tags = 1` (Projektil) im `rune_catalog.tres` | ja | nein | nein |
| Schwere Glut, Schnellfeuer, Wechsel-Runen | `required_tags = 0`; Schaden/Abklingzeit über `DamageBonusEffect`/`CooldownReductionEffect` | ja | ja | ja |
| Stab Salve | `CastPattern` sitzt in `FireballAutoCast` (Dungeon) und `BossFireballVolley` (Arena) | ja | Ziel (Etappe 2/3: in den Start-Zauber heben) | Ziel |
| Stab Brennglas | `FocusedProjectilesEffect`, bündelt nur zusätzliche Geschosse | ja | nein | nein |
| Stäbe Lehrmeister, Resonanz, Blutpakt, Runengeflecht | wirken auf Runen-Stufen und Preise (`StaffLoadout`), zauberunabhängig | ja | ja | ja |
| Stab Seelenernte | Stapel in `SoulHarvestStacks`, gezählt in `DungeonFireballShots`/`BossFireballVolley`; im Boss-Kampf je **Treffer** | ja | Ziel; Achtung: je Treffer zählt jeder Sprung | Ziel; zählt jeden Gegner im Puls |
| Schlüsselknoten Blinkfeuer | `BlinkCritShots` in `BossFireballVolley` (Arena) bzw. im Feuerball des Dungeons | ja | Ziel: die 2 Würfe nach einem Blink | Ziel: die 2 Pulse |
| Schlüsselknoten Scharfschütze | **+16 % Geschosse, −16 % Flächen und Auren** | Bonus ja | weder Bonus noch Preis (weder Projektil noch Fläche) | **nur der Preis (−16 %)** |
| Schlüsselknoten Windglut | +30 % Geschosstempo | ja | nein | nein |
| Schlüsselknoten Aschenmeer | **+25 % Schaden, +15 % Radius mit Flächen und Auren, −20 % Geschosse** | **nur der Preis (−20 %)** | weder noch | Bonus ja |
| Flächen-Cluster des Passivbaums | Tag Fläche/Aura | nein | nein | ja |
| Feuerball-Talente | `get_mastery_effects(SOURCE_FIREBALL)` | ja | nein (PRD 6) | nein (PRD 6) |
| Karten mit `Scope.FIREBALL` | | ja | nicht angeboten | nicht angeboten |
| Karten Feuerwelle, Flammenmantel, Meteorschauer, Verschmelzungen | eigene Fähigkeiten, rechnen aus den Endwerten | ja | ja | ja |
| Funkenseelen, Phönixasche (Lauf-Upgrades) | Schaden aus `_compute_fireball_stats().damage_per_hit`, also **mit** Feuerball-Talenten und Projektil-Runen-Preisen | ja | Ziel: Basis wird der Treffer-Schaden des Start-Zaubers (Etappe 2) | wie Kettenblitz |
| Relikte Zwillingsdocht, Spiegelscherbe | im Feuerball-Code | ja | nein | nein |

Gegenüber dem PRD korrigiert: Scharfschütze und Aschenmeer haben einen **Preis**, der den anderen
Zauber trifft. Das ist gewollt (Schlüsselknoten sind Entscheidungen), muss aber in der Anzeige
„wirkt nicht mit …“ (Etappe 5) getrennt stehen: „Bonus wirkt nicht mit Pulsschlag, Preis schon“.

**Die 16 Kunstwerk-Effekte** (Auslöser, Schadensbasis, wo verdrahtet). `on_hits`/`on_deaths` von
`ArtworkActives` ruft **nur der Dungeon** (so entschieden, Kommentar in `artwork_actives.gd`);
Effekte mit diesen Auslösern wirken im Boss-Kampf heute nicht – unabhängig vom Zauber.

| Effekt | Auslöser | Schadensbasis | Dungeon / Arena | Feuerball | Kettenblitz | Pulsschlag |
|---|---|---|---|---|---|---|
| Zwillingsfeuer | jeder n-te **Schuss** | eigenes Geschoss | beide | ja | nein (Geschoss) | nein |
| Glutkern | jeder n-te **Feuerball** explodiert | Geschoss | beide | ja | nein (Geschoss) | nein |
| Spiegelbild | Blink, schießt **jeden Feuerball** mit | Geschoss | beide | ja | nein (Geschoss) | nein |
| Krit-Glut | jeder kritische **Treffer** | – (verkürzt Abklingzeiten) | beide | ja | ja | ja |
| Schmelzpunkt | jeder **Treffer** je Ziel | Faktor auf jeden Treffer | beide | ja | ja (jeder Sprung stapelt) | ja |
| Hitzestau | Zeit ohne Schaden | Faktor auf jeden Treffer | beide | ja | ja | ja |
| Letzter Funke | Leben unter Schwelle | jeder Treffer kritisch (`crit_damage` der Endwerte) | beide | ja | ja | ja |
| Funkenschild | Treffer gegen die Figur | – | beide | ja | ja | ja |
| Phönixfeder | Tod der Figur | Explosion aus `attack_damage` | beide | ja | ja | ja |
| Glutorbit | Zeit | Anteil am Treffer-Schaden (Arena: `attack_damage`) | beide | ja | ja | ja |
| Rachefeuer | Leben unter Schwellen | wie Glutorbit | beide | ja | ja | ja |
| Phasenglut | Blink | wie Glutorbit | beide | ja | ja | ja |
| Feuernova | jeder n-te **Kill** (alle Quellen) | wie Glutorbit | nur Dungeon | ja | ja | ja |
| Glutherz | **Kill** (alle Quellen) | – (heilt) | nur Dungeon | ja | ja | ja |
| Glutsprung | **Kill durch den Feuerball** (filtert `SOURCE_FIREBALL`) | Anteil am Treffer-Schaden | nur Dungeon | ja | Ziel: Kill des Start-Zaubers (A7) | wie Kettenblitz |
| Aschenwirbel | erster **Treffer des Feuerballs** (filtert `SOURCE_FIREBALL`) | – (zieht) | nur Dungeon | ja | Ziel: Treffer des Start-Zaubers (A7) | wie Kettenblitz |

Regel daraus (A7): Was an einem **Treffer** oder **Kill** hängt, gilt für jeden Start-Zauber; was am
**Geschoss** hängt (Zwillingsfeuer, Glutkern, Spiegelbild), nur für den Feuerball. Glutsprung und
Aschenwirbel filtern heute fest auf `SOURCE_FIREBALL`; Etappe 2 ersetzt den Filter durch „Quelle ist
der Start-Zauber“. Wo „Treffer-Schaden des Feuerballs“ die Basis ist (Glutorbit, Rachefeuer,
Phasenglut, Feuernova, Glutsprung), wird es der Treffer-Schaden des Start-Zaubers.

**Erstsiege aus `boss_records`:**

- „Boss besiegt“ heißt `boss_records[boss_id].highest_cleared_tier > 0`. Das nutzt schon
  `DungeonProgress` für Freischaltungen. Alte Spielstände ohne Stufen bekommen bei der Migration
  `highest_cleared_tier = 1`, wenn sie einen Sieg hatten (`SaveMigration`); der Leser verlangt
  `highest_cleared_tier > 0` nur mit `wins > 0`.
- `wins` taugt **nicht**: „Neustart (Statistiken behalten)“ (`restarted_keeping_records`) behält
  Versuche, Siege und Bestzeiten, setzt aber die Stufen auf 0 und leert Inventar, Runen in den
  Stäben und die Funde der Enzyklopädie. „Fortschritt zurücksetzen“ beginnt ganz neu.
- „Schon bekommen“ ohne neues Spielstand-Feld: Die Rune steht in `found_item_ids`
  (`FoundItems.record` merkt **jede** `RuneItemDef`, die in einem Container liegt, also auch
  Fertigkeits-Runen) oder steckt in einem Stab. Beide Resets leeren beides zusammen mit den Stufen,
  die Regel bleibt also stimmig: nach einem Neustart gibt es die Rune beim nächsten Sieg wieder.
- Regel für Etappe 5: Beim Laden und nach jedem gebuchten Sieg bekommt der Spieler die
  Fertigkeits-Rune des Bosses, wenn der Boss besiegt ist (oben) und die Rune weder gefunden noch in
  einem Stab ist. Lücke: Wartet sie bei vollem Lager (Regel wie bei Relikten), ist sie noch nicht
  „gefunden“; Etappe 5 muss die Warteschlange mitprüfen, sonst käme sie doppelt. Und
  `FoundItems.get_hidden_rune_names` geht heute nur über Unterstützungs-Runen – für die Enzyklopädie
  in Etappe 10 erweitern.
- **Von Claude Code entschieden:** `highest_cleared_tier > 0` statt `wins > 0`, damit ein Neustart
  den Zauber nicht vor dem Sieg schenkt.

**Offene Punkte für die nächsten Etappen:** Salve, Seelenernte und Blinkfeuer sitzen im Feuerball-Code
(Etappe 2 für den Dungeon, Etappe 3 für die Arena); Kunstwerk-Basis „Treffer-Schaden des
Start-Zaubers“ (Etappe 2); Anzeige von Bonus und Preis der Schlüsselknoten getrennt (Etappe 5). Neue
Fehlercodes braucht es nicht.

**Prüfpunkte im Spiel:** keine – nichts geändert.

### Etappe 1: Zaubern der Arena in PlayerSpellcaster/ArenaSpell, SpellCombatStats (03.12.2026)

**Fertig (reiner Umbau, kein geändertes Verhalten):**

- `FireballCombatStats` heißt `SpellCombatStats` (eigener Commit, Datei, `.uid` und Test mit
  umbenannt; der Name aus TheIdle steht im Kopfkommentar).
- `ArenaSpell` (`src/domain/combat/arena_spell.gd`, `@abstract` wie `SaveRepository`): bereit?,
  Abklingzeit starten, Abklingzeit, volle Dauer, Basis-Abklingzeit. `FireballArenaSpell` liest alles
  bei jedem Aufruf aus der `BossFireballVolley` der Waffe (Config, Schlüsselknoten bleiben live,
  auch wenn ein Test sie nach dem Erzeugen tauscht). Die Formel der vollen Abklingzeit sitzt jetzt in
  `BossFireballVolley.get_cooldown_duration_ms`; `FireballWeapon` gibt nur weiter.
- `PlayerSpellcaster` (`src/features/boss_arena/player_spellcaster.gd`, `Node2D`): hält Waffe,
  `ArenaSpell` und `SpellCombatStats`; Wurfbefehl (Abklingzeit sofort, Abschuss beim Freigeben der
  Cast-Animation mit Stabspitze, Käfig-Rand und Werten von diesem Moment), `advance`, Blinkfeuer,
  Krit-Erzwingen (Letzter Funke), Verkürzen (Krit-Glut), Spiegelbild, Debug-Overlay. Treffer,
  Effekt-Treffer und Fehlschüsse reicht er als eigene Signale weiter.
- `boss_arena.gd`: **982 → 961 Zeilen**; hält weder `_weapon` noch `_fireball_stats`. Ein öffentlicher
  Getter für den Zaubernden geht nicht (gdlint: höchstens 20 öffentliche Funktionen); Tests greifen
  wie bei `_blink` auf `_caster` zu.
- Tests: `test_fireball_arena_spell.gd` (4) und `test_player_spellcaster.gd` (6). Vorher/nachher
  gleiche Zahlen: Arena-Tests 44 Skripte / 468 Tests / 1147 Asserts, `FireballWeapon` 7 / 46 / 116,
  `tests/domain/combat` 124 / 1283 / 20947 (danach 125 / 1287 mit dem neuen Test).

**Bewusst anders als im PRD:**

- Der `PlayerSpellcaster` steht nicht in `boss_arena.tscn`, sondern entsteht in `_ready` aus
  `%Fireballs` und wird direkt hinter die Waffe in die Welt gehängt (`add_sibling`). So braucht der
  reine Umbau keine Szenenänderung (Regel 7), `%Fireballs` bleibt, wo es ist, und das Fadenkreuz
  bleibt das letzte Kind der Welt.
- `ArenaSpell` umfasst nur Bereitschaft und Abklingzeit. Wurf und Treffer bleiben für den Feuerball
  in `BossFireballVolley`/`FireballWeapon`; die Schnittstelle für Würfe anderer Zauber kommt mit dem
  Kettenblitz (Etappe 3), damit sie an einem echten zweiten Zauber entsteht.
- `test_boss_arena_artwork_offense.gd`: zwei Zugriffe auf private Teile der Arena gehen jetzt über
  `_caster` (`get_stats().crit_damage` statt `_fireball_stats.crit_damage`,
  `launch_at` statt `_launch_fireball`); die Prüfungen sind unverändert.
- `boss_fight_simulation.gd` nutzt die neuen Klassen nicht (nur die Umbenennung): Die Messung bleibt
  beim Feuerball (A5, Akzeptanzkriterium 7).

**Von Claude Code entschieden:** nichts Spielerisches.

**Simulationswerte:** unverändert (kein Rechenweg geändert).

**Prüfpunkte im Spiel:** Nichts Neues zu sehen. Kurzer Gegentest im Boss-Kampf (Übungsziel oder
Warlock): Dauerfeuer mit gehaltener Maustaste, Fadenkreuz weiß/grau mit der Abklingzeit, Abklingzeit
auf der Fähigkeitenleiste; mit Krit-Glut verkürzen Krits Feuerball und Blink; mit Spiegelbild schießt
das Abbild nach einem Blink mit; im Käfig des Seelenhirten treffen die Feuerbälle die Käfigwand.

### Etappe 2: Dungeon: StartSpell, Feuerball als erste Unterklasse, Scope.START_SPELL (03.12.2026)

**Fertig (reiner Umbau, mit dem Feuerball verhält sich nichts anders):**

- `AbilityUpgradeOption.Scope.START_SPELL` (am Ende des Enums, Wert 9, weil die `.tres` Zahlen
  speichern). Gilt für jede Fähigkeit, die als Start-Zauber taugt (`DungeonAbility.can_be_start_spell`,
  heute nur der Feuerball); ein Lauf hat genau einen. `UpgradeRoller` bietet solche Karten mit jedem
  Start-Zauber an, `FIREBALL`-Karten weiter nur, wenn der Feuerball aktiv ist (Test mit einem
  anderen Start-Zauber).
- Karte „Grundschaden erhöhen“ (`fireball_base_damage_boost`, ID unverändert) hat jetzt
  `START_SPELL` (eigener Commit). Die drei Meisterkarten (Korona, Splitterregen, Flächenbrand)
  bleiben `FIREBALL`: Sie verlangen Feuerball-Talente.
- `StartSpell` (`src/domain/dungeon/start_spell.gd`, `@abstract`): Ability-ID, Quelle der Treffer,
  `AbilityDef`, Blink melden, Werte anpassen; der Takt (`FireballAutoCast`: nächster Gegner,
  Abklingzeit, Schussrhythmus `CastPattern`) sitzt in der Basisklasse, die **Salve gilt damit für
  jeden Start-Zauber**. `FireballStartSpell` umschließt `DungeonFireballShots` der Szene.
- `DungeonSpellcaster` (`src/features/dungeon/dungeon_spellcaster.gd`, RefCounted wie
  `DungeonBlink`): Werte des Zaubers (Talente über `get_source_id`), Dev-Schalter, Wurf mit
  Cast-Animation, Abschuss an der Stabspitze samt Spiegelbild, Flug mit Lebensraub-Anteil aus der
  `AbilityDef` des Zaubers. Er setzt `ArtworkActives.start_spell_source`.
- `ArtworkActives`: Glutsprung und Aschenwirbel hören auf `start_spell_source` statt fest auf
  `SOURCE_FIREBALL` (A7). Funkenseelen, Phönixasche, Phönixfeder, Glutorbit, Rachefeuer und die
  Relikte rechnen mit `_compute_spell_stats()`, also dem Treffer-Schaden des Start-Zaubers.
- `dungeon_world.gd`: **997 → 960 Zeilen**; kein `_auto_cast`, `_fire_fireball`,
  `_launch_volley` mehr. `DungeonFireball.adapt` entfällt (nur die Welt rief es), dafür
  `get_shots`.
- Tests neu: `test_fireball_start_spell.gd` (4, u. a. gleiche Ziele und Abklingzeit wie ein nackter
  `FireballAutoCast`, Letzte Glut über `adapt`; ohne die Weitergabe rot gesehen), `test_upgrade_roller_start_spell.gd` (2), `test_artwork_actives_start_spell.gd`
  (3), `test_dungeon_world_start_spell.gd` (1), je einer in `test_ability_upgrade_option.gd` (2)
  und `test_dungeon_ability.gd`.

**Bewusst anders als im PRD (und als vom Koordinator verlangt):**

- **Blinkfeuer und Seelenernte bleiben in `DungeonFireballShots`**; in die Basisklasse `StartSpell`
  zieht nur die Salve. Grund: Die Balancing-Simulation und rund zehn Domain-Tests lassen dieselben
  Feuerbälle ohne Start-Zauber fliegen; zöge der Start-Zauber die beiden heraus, liefen sie in der
  Simulation nicht mehr oder doppelt, und der reine Umbau müsste Simulation und Tests ändern. Folgen
  für Etappe 3: `StartSpell` hat für Seelenernte **gar keine** Schnittstelle; die Zahl der
  Blinkfeuer-Würfe liest die Szene des Feuerballs (`DungeonFireball._ready`), `StartSpell.on_blink`
  meldet nur weiter. Der Kettenblitz bekommt beides also **nicht** geschenkt: Etappe 3 muss
  Blinkfeuer (`BlinkCritShots` aus dem Passivbaum) und Seelenernte (`SoulHarvestStacks`, Kills aus
  der Gegnerliste) in die Basisklasse heben und dabei Simulation und `DungeonFireballShots` mit
  umstellen, oder der Kettenblitz zählt sie selbst.
- Kein einzelnes `advance(delta_ms, origin, enemies, stats, rng) -> Array[AbilityHit]`: Ein Wurf hat
  zwei Schritte (Entscheidung startet die Abklingzeit, die Cast-Animation gibt ihn später an der
  Stabspitze frei). `StartSpell.plan_cast` entscheidet, `DungeonSpellcaster.launch_volley` und
  `advance` führen aus – wie in Etappe 1 für die Arena.
- `START_SPELL` wird über `DungeonAbility.can_be_start_spell` aufgelöst, nicht über die
  Start-Fähigkeit des Laufs (kein neuer Parameter durch `AbilityStats`/`UpgradeRoller`). Das reicht,
  weil ein Lauf genau einen Start-Zauber hat. `AbilityDef.can_be_start_spell` (PRD 4.1) kommt mit
  den neuen `DungeonAbility.Id`s in Etappe 3; dann beide abgleichen.
- Die Simulation (`dungeon_run_simulation.gd`) nutzt den Start-Zauber nicht, sie bleibt beim
  Feuerball (A5, Akzeptanzkriterium 7).
- Tests mit Zugriff auf private Teile der Welt gehen jetzt über die neuen Namen, Prüfungen
  unverändert: `_compute_fireball_stats` → `_compute_spell_stats` (blink, spark_souls, run_stats,
  relics), `_launch_volley` → `_caster.launch_volley` (blink), `_auto_cast.cooldown` →
  `_caster.spell.get_cooldown()` (artwork_offense). `test_dungeon_abilities_config.gd` erwartet für
  „Grundschaden erhöhen“ jetzt `START_SPELL`.

**Von Claude Code entschieden:** nichts Spielerisches. Im Sterben der Figur fliegen die Geschosse
weiter **ohne** Lebensraub-Anteil wie bisher (vielleicht ein altes Versehen; nicht geprüft, ob es im
Sterben etwas ausmacht); nicht geändert, weil reiner Umbau.

**Simulationswerte:** unverändert (kein Rechenweg geändert).

**Offen für die nächsten Etappen:** neue `DungeonAbility.Id`s und `AbilityDef.can_be_start_spell`;
`GameState.get_start_ability_id` → Wahl der `StartSpell`-Unterklasse im `DungeonSpellcaster` (heute
fest `FireballStartSpell`); Kills je Zauber (`dungeon_run_booking.gd`/`boss_run_booking.gd` zählen
fest `SOURCE_FIREBALL`); `AbilityInfo.from_fireball` in der Fähigkeitsleiste; Stellen mit rohen Tags
(`_applicable_effects` liest `get_ability_tags()[ability_id]`) auf `StaffLoadout.get_skill_tags`.

**Prüfpunkte im Spiel:** Nichts Neues zu sehen. Kurzer Gegentest in einem Dungeon-Lauf: Der
Feuerball schießt von selbst auf den nächsten Gegner; mit dem Stab „Salve“ kommen die Schüsse im
Salventakt; nach einem Blink mit Blinkfeuer sind die nächsten Schüsse kritisch; mit den Kunstwerken
Glutsprung/Aschenwirbel springen Glutkugeln nach Feuerball-Kills bzw. zieht ein Wirbel nach einem
Treffer; die Karte „Grundschaden erhöhen“ erscheint wie bisher in der Level-up-Auswahl.

### Etappe 3: Kettenblitz: Config, Domain für Dungeon und Arena, Fertigkeits-Rune, Tag Kette (03.12.2026)

**Fertig:**

- Tag `AbilityTag.Tag.CHAIN = 128` („Kette“ in `RuneUiConfig.tag_names` und allen `@export_flags`).
- `DungeonAbility.Id.CHAIN_LIGHTNING` (am Ende, Wert 7). `DungeonAbility.START_SPELL_SOURCES` ist die
  eine Quelle für „taugt als Start-Zauber“ und „wem gehören seine Treffer/Kills“
  (`can_be_start_spell`, neu `get_source_id`); `AbilityHit.SOURCE_CHAIN_LIGHTNING = &"chain_lightning"`
  (zugleich ID der Fertigkeits-Rune und künftiger Schlüssel des Talentbaums). `SkillRuneDef.validate`
  lässt jeden Start-Zauber zu.
- `ChainLightningConfig` (`src/config/dungeon/`, erweitert `AbilityDef`) + `chain_lightning_config.tres`
  mit den Startwerten aus 5.1 (erster Treffer 0,8 × Angriffsschaden, 900 ms, Reichweite 520, 3 Sprünge
  im Umkreis 200, je 75 % des vorigen; Arena: Linienbreite 24, erneuter Einschlag 30 % des ersten);
  Tags Blitz + Kette, Lebensraub-Koeffizient 1. Hängt an `DungeonAbilitiesConfig.chain_lightning`.
- Domain: `ChainLightningPath` (erstes Ziel auf einer Linie, Sprünge zum nächsten noch nicht
  getroffenen Ziel; Schaden vor Krit, jeder Treffer würfelt seinen Krit selbst), `ChainLightningLink`,
  `ChainLightningStartSpell` (Dungeon, Unterklasse von `StartSpell`, zählt Blinkfeuer und Seelenernte
  selbst), `ChainLightningArenaSpell` (Arena, Unterklasse von `ArenaSpell`: eigene Abklingzeit mit
  Salve, Blinkfeuer, Seelenernte je Treffer, `BossFireballBoost` für Schaden/Abklingzeit/Element).
- Verdrahtet: `DungeonSpellcaster` und `PlayerSpellcaster` wählen den Zauber aus
  `GameState.get_start_ability_id()`. Der freigegebene Wurf (Ende der Cast-Animation) trifft im
  nächsten Bild mit dessen Gegnern; `dungeon_world.gd` (962) und `boss_arena.gd` (961) unverändert.
- Fertigkeits-Rune „Kettenblitz“ im `rune_catalog.tres` (Akzent Sturmgelb `#FFD647`, Regel 14), mit
  Bild `skill_rune_chain_lightning.png` (gebacken mit `tools/bake_item_icons.gd`, neue Glyphe
  „springender Blitz“; nur dieses eine PNG übernommen). Keine Quelle (Etappe 5), nur der Dev-Geber.
- `GameState.get_mastery_effects`: Der Start-Zauber bekommt Runen und Schlüsselknoten auch ohne
  Talentbaum (vorher gab es ohne Baum gar nichts – der Kettenblitz hätte Stab und Runen verloren).
- **Kills je Zauber (F1):** `BossRunBooking` bucht die besiegten Ziele auf die Quelle des Start-Zaubers
  statt fest auf den Feuerball; im Dungeon zählten Kills schon je Trefferquelle. Der Bericht für den
  Ergebnis-Bildschirm fragt den Start-Zauber (ohne Baum: kein Talent-Bericht). Kein neues
  Spielstand-Feld: `ability_mastery` nimmt jede ID an.
- `BossFireballBoost.from_effects(…, base_element)`: Element des Zaubers ohne Wechsel-Rune (Kettenblitz:
  Blitz, also Schock im Boss-Kampf); eine Wechsel-Rune wechselt es wie beim Feuerball.
- Nebenbei nötig: `RelicVisualConfig.ability_names` braucht einen Namen je `DungeonAbility.Id`
  („Kettenblitz“); `AbilityUpgradeOption._scope_of` kennt die neue ID (sonst Assert in der
  Karten-Ziehung, die über alle IDs läuft).
- Tests neu: `test_chain_lightning_path.gd` (8), `test_chain_lightning_arena_spell.gd` (9),
  `test_chain_lightning_start_spell.gd` (7), `test_chain_lightning_config.gd` (6), dazu je einer in
  `test_player_spellcaster.gd`, `test_game_state_runes.gd` (Runen/Salve ohne Baum, Projektil-Rune
  wirkt nicht), `test_dungeon_ability.gd`, drei in `test_rune_catalog.gd`; angepasst: Zahl der IDs (8),
  Zahl der Runen-Bilder, „alles ist Feuer außer dem Kettenblitz“, Start-Zauber-Karten mit dem
  Kettenblitz statt der Feuerwelle. Neue Trefferquelle in `HIT_SOURCES`. Dazu Tests über den echten
  Weg mit der Rune im Stab: ein Lauf (`test_dungeon_world_start_spell.gd`: kein Feuerball, der Blitz
  trifft), ein Boss-Kampf mit Übungsziel und die Kills je Zauber (`test_player_spellcaster.gd`).
- Der Logik-Commit allein läuft nicht: `get_ability_tags()` braucht `chain_lightning` aus der `.tres`
  des folgenden Commits (Regel 7 trennt beide).

**Bewusst anders als im PRD:**

- Kein Feld `AbilityDef.can_be_start_spell` (PRD 4.1): Die Tabelle `DungeonAbility.START_SPELL_SOURCES`
  ist die einzige Stelle; ein zweites Feld in der `.tres` könnte ihr widersprechen.
- Kein `advance(delta_ms, origin, enemies, stats, rng) -> Array[AbilityHit]` im `StartSpell`: Der
  Kettenblitz hat `strike(…)`, der `DungeonSpellcaster` unterscheidet Feuerball und Kettenblitz an zwei
  Stellen (`_release`, `_strike_pending`), der `PlayerSpellcaster` ebenso. Die gemeinsame Schnittstelle
  für „Wurf ohne Flug“ entsteht mit dem Pulsschlag (Etappe 4), wenn es zwei Beispiele gibt.
- Reichweite in der Arena eigenes Feld `arena_range_px` (1200) statt der 520 des Dungeons: Die Arena
  ist ein fester Raum, in dem man selbst zielt; 520 hätte Würfe auf einen fernen Boss ins Leere
  geschickt.
- Keine Optik und keine Töne (Etappe 6): Der Blitz ist unsichtbar, man sieht nur Schadenszahlen und den
  Schock am Gegner. `ChainLightningStartSpell.get_last_path` und `ChainLightningLink.position` liefern
  den Weg für die spätere Anzeige.
- Die Fähigkeitsleiste (Arena: Platz `fire`) und die Fähigkeitsliste des Laufs zeigen weiter den
  Feuerball (Bild, Name), mit der Abklingzeit des Kettenblitzes; `SkillDamagePanel` rechnet mit
  `abilities.fireball`. Beides ist Etappe 5.

**Von Claude Code entschieden (bitte prüfen):**

- Sprung-Umkreis von Rand zu Rand der Trefferkreise (ein großer Boss ist leichter zu erreichen als
  von Mitte zu Mitte).
- Im **Dungeon** endet die Kette ohne neues Ziel (kein erneuter Einschlag; den gibt es laut PRD nur in
  der Arena). Ist das erste Ziel bis zum Ende der Cast-Animation gestorben, trifft der Blitz den
  nächsten Gegner in Reichweite statt ins Leere.
- **Arena:** Erneute Einschläge im selben Ziel zählen als Effekt-Treffer (voller Lebensraub), nur
  erster Einschlag und Sprünge als Treffer. So wirft der Spiegelschild des Archivars einen Wurf nur
  einmal zurück statt viermal. Im Käfig des Seelenhirten trifft der Blitz nur die Käfigwand, ohne zu
  springen (wie der Feuerball). Die Einschläge liegen auf dem Rand der Ziele, auf der Seite, von der
  der Blitz kommt (Schild-Aufleuchten des Seelenhirten zeigt in die richtige Richtung).
- Blinkfeuer macht alle Treffer eines Wurfs kritisch (ein Wurf = eine Kette, PRD 4.3). Seelenernte:
  im Dungeon je Kill (wie der Feuerball), in der Arena je Treffer, also bis zu 4 Stapel je Wurf.
- Lebensraub-Koeffizient 1 je Treffer (wie der Feuerball); eine Kette macht bei 3 Sprüngen rund
  2,2 × den Schaden eines Treffers, alle 900 ms.
- Spiegelbild, Zwillingsfeuer, Glutkern, Zwillingsdocht, Spiegelscherbe und alle Geschoss-Features
  der Schlüsselknoten (Durchschlag, weitere Geschosse, Explosion, Tempo, Brennglas) wirken mit dem
  Kettenblitz nicht (Tabelle 4.4: Geschoss).

**Simulationswerte:** unverändert (Simulation und `PlayerPower` messen weiter den Feuerball, A5).

**Prüfpunkte im Spiel:**

1. Dev-Panel → Item-Geber → „[Rune] … Kettenblitz“; im Runen-Fenster den Feuerball aus dem Stab nehmen
   und den Kettenblitz einsetzen (Bild: gelber Stein mit Zacken). Projektil-Runen (Durchbohren,
   Mehrfachprojektile …) sind im Stab inaktiv, Schwere Glut/Schnellfeuer wirken.
2. Dungeon-Lauf: Es fliegen keine Feuerbälle; Gegner in Reichweite bekommen gelbe Schadenszahlen,
   bis zu 4 Gegner je Wurf mit abnehmendem Schaden, geschockte Gegner zucken. **Der Blitz selbst ist
   noch unsichtbar** (Etappe 6). Die Fähigkeitsliste zeigt noch „Feuerball“ (Etappe 5).
3. Boss-Kampf (Übungsziel oder Warlock): auf den Boss zielen → eine Zahl für den Einschlag und drei
   kleinere (30 %) für die erneuten Einschläge; daneben zielen → nichts, die Abklingzeit läuft. Der
   Warlock heilt sich nicht an verfehlten Blitzen. Der Boss wird geschockt (nicht gebrannt).
4. Regeln-Fenster (Esc) → Runen: Die Fertigkeits-Rune Kettenblitz steht dort schon mit ihrer
   Beschreibung (die eigentlichen Abschnitte kommen in Etappe 10).

**Offen für die nächsten Etappen:** gemeinsame Schnittstelle „Wurf ohne Flug“ mit dem Pulsschlag;
Fähigkeitsleiste, `AbilityInfo.from_fireball`, `SkillDamagePanel` (Etappe 5); Quelle der Rune und
Nachreichen (Etappe 5); Optik/Töne (Etappe 6); Seiten „Elemente und Zustände“/„Element“ sagen noch
„alles ist Feuer“ (spätestens Etappe 10). `DungeonFireball` liest weiter die Feuerball-Talente: Mit
dem Kettenblitz kann das Zeichen der Ruhigen Hand erscheinen, obwohl es nichts bewirkt (Etappe 5).

### Etappe 4: Pulsschlag: Config, Domain für Dungeon und Arena, Fertigkeits-Rune, Krit-Flag am Puls (03.12.2026)

**Fertig:**

- **Umbau vorab (eigener Commit, kein geändertes Verhalten): „Wurf ohne Flug“** als gemeinsame
  Schnittstelle. `InstantStartSpell` (Dungeon, Unterklasse von `StartSpell`): `strike(…)`, Blinkfeuer,
  Seelenernte je Kill, Zuordnen der Treffer (Quelle, Element, Zustandsstärke). `InstantArenaSpell`
  (Arena, Unterklasse von `ArenaSpell`): `strike(…)`, Abklingzeit mit Salve, Blinkfeuer, Seelenernte
  je Treffer, Ausgangspunkt `get_origin` (Stabspitze oder Mitte der Figur). `SpellImpact` ersetzt
  `ChainLightningLink`. `DungeonSpellcaster` und `PlayerSpellcaster` unterscheiden nur noch
  „fliegt“ (Feuerball) und „ohne Flug“; welcher Zauber, wählt je ein `match` an einer Stelle. Der
  Kettenblitz erbt beides; seine Tests liefen unverändert grün.
- `DungeonAbility.Id.PULSE` (am Ende, Wert 8), `AbilityHit.SOURCE_PULSE = &"pulse"` (zugleich ID der
  Fertigkeits-Rune und künftiger Schlüssel des Talentbaums), Eintrag in `START_SPELL_SOURCES`.
- `PulseConfig` (`src/config/dungeon/`, erweitert `AbilityDef`) + `pulse_config.tres` mit den
  Startwerten aus 5.2: Schaden in der Mitte 1,3 × Angriffsschaden, 1100 ms, Radius 150, am Rand 50 %;
  Tags Feuer + Fläche, Lebensraub-Koeffizient 1. Hängt an `DungeonAbilitiesConfig.pulse`.
- Domain: `PulseWave` (Verteilung Mitte → Rand, gleich für Dungeon und Arena), `PulseStartSpell`
  (Dungeon: pulst nur mit einem Gegner im Kreis, trifft jeden darin; `get_last_pulse` liefert den
  Puls als `AreaPulse` für die Optik in Etappe 6), `PulseArenaSpell` (Arena: Kreis um die Mitte der
  Figur, der Boss muss hineinragen).
- **Krit-Flag am Puls:** Ein Puls würfelt seinen Krit einmal; alle seine Treffer tragen das Flag (für
  Schock, Krit-Glut, Krit-Zahlen). `AreaPulseAbility` (Feuerwelle, Flammenmantel) bleibt, wie sie
  ist – ihre Treffer tragen weiter kein Flag.
- **Radius mit Wirkungsbereich:** `EffectiveAbilityStats.area_factor` (aus `AbilityStats.compute`:
  Wirkungsbereich + Flächen-Zuschläge, `AbilityCharacterStats.get_area_factor`) und
  `BossFireballBoost.area_factor` (Runen/Schlüsselknoten + Wirkungsbereich). Der Feuerball liest
  beide nicht. Mit dem Pulsschlag kommt die Karte „Weite Flammen“ in die Auswahl (Tag Fläche) und
  vergrößert ihn (Test über den echten Weg der Welt).
- Fertigkeits-Rune „Pulsschlag“ im `rune_catalog.tres` (Akzent tiefes Glutrot `#C71F1A`, Regel 14;
  deutlich anders als das Orange des Feuerballs und das Gelb des Kettenblitzes), Bild
  `skill_rune_pulse.png` (gebacken mit `tools/bake_item_icons.gd` in einen Temp-Ordner, neue Glyphe
  „Kern mit zwei Wellen“; nur dieses PNG übernommen). Keine Quelle (Etappe 5), nur der Dev-Geber.
- Kills je Zauber: Boss-Kampf und Dungeon buchen auf `pulse` (Test im Boss-Kampf).
- Nebenbei nötig: `RelicVisualConfig.ability_names` („Pulsschlag“), `AbilityUpgradeOption._scope_of`.
- Tests neu: `test_pulse_config.gd` (5), `test_pulse_start_spell.gd` (9: nur mit Gegner im Kreis,
  großer Gegner mit Rand im Kreis, Radius mit Wirkungsbereich und mit Flächen-Zuschlag, Schaden in
  der Mitte/halbem Radius/am Rand aus der Config, ein Krit-Wurf je Puls über 40 Pulse, Element und
  Quelle, Blinkfeuer, letzter Puls), `test_pulse_arena_spell.gd` (9: Boss muss hineinragen, voller
  Schaden bei Berührung, Adds, ein Krit-Wurf, Mitte der Figur statt Stabspitze, Radius, Käfigwand,
  Abklingzeit, Feuer, Blinkfeuer); dazu in `test_player_spellcaster.gd` (Puls trifft im nächsten
  Frame um die Figur, nie ein Fehlschuss; Rune im Stab → `PulseArenaSpell`, Kills für `pulse`),
  `test_dungeon_world_start_spell.gd` (Lauf mit der Rune: kein Feuerball, der Puls trifft; „Weite
  Flammen“ vergrößert den Radius), `test_upgrade_roller_start_spell.gd` (Flächen-Karten mit dem
  Pulsschlag, nicht mit dem Kettenblitz), `test_rune_catalog.gd`, `test_dungeon_ability.gd`;
  angepasst: Zahl der IDs (9), Zahl der Runen-Bilder und Dev-Geber-Knöpfe, `HIT_SOURCES`, Fixtures.
- Der Logik-Commit allein läuft nicht: `get_ability_tags()` braucht `pulse` aus der `.tres` des
  folgenden Commits (Regel 7 trennt beide, wie in Etappe 3).

**Bewusst anders als im PRD:**

- **Takt nicht über `AreaPulseAbility`** (PRD 5.2: „Nutzt `AreaPulseAbility` als Takt“), sondern
  über den Takt jedes Start-Zaubers (`StartSpell.auto_cast` im Dungeon, `InstantArenaSpell` in der
  Arena). Nur so gelten Salve, Krit-Glut, Abklingzeit-Anzeige und Cast-Animation wie bei Feuerball
  und Kettenblitz; `AreaPulseAbility` bliebe sonst ein zweiter, eigener Takt.
- Eigenes Feld `base_radius_px`; `base_range_px` aus `AbilityDef` liest der Pulsschlag nicht (in der
  `.tres` auf 150 gesetzt, damit nichts Falsches dasteht). Die Zielsuche des Dungeons ist der
  (wachsende) Radius selbst, derselbe Test wie der Treffer.
- Die gemeinsame Schnittstelle heißt `strike(…)` (Wurf ohne Flug), nicht
  `advance(delta_ms, origin, enemies, stats, rng)`: Ein Wurf hat zwei Schritte (Entscheidung,
  Freigabe durch die Cast-Animation), wie seit Etappe 2.
- Keine Optik, keine Töne (Etappe 6): Der Puls ist unsichtbar, man sieht nur Schadenszahlen.
  Fähigkeitsleiste und Fähigkeitsliste zeigen weiter den Feuerball (Etappe 5).

**Von Claude Code entschieden (bitte prüfen):**

- **Abstand für den Abfall zum Rand:** vom nächsten Punkt des Ziels (Rand seines Trefferkreises),
  nicht von seiner Mitte. Voller Schaden heißt: Der Trefferkreis des Ziels reicht bis an die Mitte der
  Figur (ein Gegner, der nur Körper an Körper steht, liegt knapp darunter); wer gerade noch
  hineinragt, nimmt 50 %. Von der Mitte des Ziels gemessen bekäme ein großer Boss nie den vollen
  Schaden.
- **Boss-Kampf mit demselben Radius 150** wie im Dungeon (PRD „derselbe Kreis“): Man muss nah an den
  Boss. Ob das gegen Nahkampf-Angriffe der Bosse spielbar ist, zeigt erst der Spieltest; ein eigenes
  `arena_radius_px` wie beim Kettenblitz wäre ein Feld mehr.
- Der Puls geht in der Arena von der **Mitte der Figur** aus (nicht von der Stabspitze), der
  Zielpunkt der Maus zählt nicht. Er verfehlt nie (kein Fehlschuss: der Warlock heilt sich nie an ihm).
  Jeder Einschlag ist ein Treffer (voller Lebensraub), sein Punkt liegt auf dem Rand des Ziels zur
  Figur hin.
- **Käfig des Seelenhirten:** Sitzt die Figur darin, trifft der Puls nur die Käfigwand, und nur, wenn
  sie im Radius liegt (der Abstand zur Wand zählt für den Abfall); durch die Wand trifft er nichts.
  Von außen trifft er einen Käfig nie.
- **Siegel und Kristalle des Archivars** (müssen in einer Reihenfolge getroffen werden, ein falsches
  setzt zurück bzw. tötet): Ein Puls trifft von ihnen nur das nächste zur Figur. Man stellt sich also
  neben das richtige. Alle anderen Ziele im Kreis (Boss, Adds, Seelenanker, Glieder des Todesgriffs,
  Laternen) trifft er wie sonst, ohne Zielen.
- Ein **leerer Puls** (zum Einschlag niemand mehr im Kreis) verbraucht keinen Wurf des Blinkfeuers;
  die Abklingzeit läuft trotzdem.
- **Lebensraub-Koeffizient 1** (wie Feuerball und Kettenblitz; die Feuerwelle hat 0,3): Wer
  Pulsschlag spielt, steht im Nahkampf, Lebensraub ist sein Ausgleich (PRD 5.2). In großen Horden
  heilt jeder Puls an vielen Gegnern – im Spieltest beobachten, ggf. senken.
- **Blinkfeuer:** Die nächsten Pulse nach einem Blink sind ganz kritisch. **Seelenernte:** im Dungeon
  je Kill, in der Arena je Treffer (bis zu ein Stapel je Ziel im Puls).
- Über das Tag Fläche wirken die Flächen-Teile des Passivbaums (z. B. Aschenmeer-Bonus,
  Scharfschütze-Preis −16 %) und die Flächen-Karten des Laufs; einzeln getestet ist nur „Weite
  Flammen“ (Radius) und der Flächen-Zuschlag allgemein.
- Symbol der Fähigkeit „💥“ (`AbilityDef.icon`), Bild der Rune: roter Stein mit Kern und zwei Ringen.

**Simulationswerte:** unverändert (Simulation und `PlayerPower` messen weiter den Feuerball, A5).

**Risiken:** Krit-Glut verkürzt Abklingzeiten je kritischem Treffer; ein kritischer Puls zählt
einmal je Gegner im Kreis, die Verkürzung wächst also mit der Größe der Horde. Lebensraub ebenso
(Koeffizient 1 je Treffer). Die Pulsschlag-Logik wurde vor ihren Tests geschrieben (nur die Tests des
Umbaus liefen vorher und nachher); rot gesehen wurden nur zwei Testfehler, keine Logikfehler.

**Prüfpunkte im Spiel:**

1. Dev-Panel → Item-Geber → „[Rune] … Pulsschlag“; im Runen-Fenster die Fertigkeits-Rune aus dem
   Stab nehmen und den Pulsschlag einsetzen (Bild: roter Stein mit hellem Kern und zwei Ringen).
   Projektil-Runen sind im Stab inaktiv, Schwere Glut/Schnellfeuer wirken.
2. Dungeon-Lauf: Es fliegen keine Feuerbälle. Sobald ein Gegner nah an der Figur ist (etwa 150),
   bekommen alle Gegner im Umkreis etwa alle 1,1 s orange Schadenszahlen; Gegner direkt an der Figur
   deutlich mehr als am Rand. Ist ein Puls kritisch, sind alle seine Zahlen kritisch. **Der Puls
   selbst ist noch unsichtbar** (Etappe 6); die Fähigkeitsliste zeigt noch „Feuerball“ (Etappe 5).
   Mit der Karte „Weite Flammen“ reicht er weiter. Leben und Lebensraub im Nahkampf beobachten.
3. Boss-Kampf (Übungsziel oder Warlock): linke Maustaste halten – Zahlen gibt es nur, wenn der Boss in
   den Kreis um die Figur ragt; weit weg passiert nichts, der Warlock heilt sich nie. Der Boss brennt
   (Feuer). Seelenhirte: im Käfig trifft der Puls die Wand nur, wenn sie nah genug ist. Archivar:
   Siegel und Kristalle trifft der Puls nur einzeln (das nächste) – neben das richtige stellen;
   Laternen zündet er mit, wenn sie im Kreis sind. Deathknight: Glieder des Todesgriffs im Kreis
   werden mit getroffen.
4. Mit einer Frost-/Blitz-Wechsel-Rune wird der Puls Frost bzw. Blitz (Zahlenfarbe).

**Offen für die nächsten Etappen:** Fähigkeitsleiste, `AbilityInfo`, `SkillDamagePanel`, Anzeige
„wirkt nicht mit …“ (Etappe 5); Quelle der Rune (Deathknight) und Nachreichen (Etappe 5); Optik und
Töne (Etappe 6, `PulseStartSpell.get_last_pulse`; für die Arena fehlt noch ein Weg, den Puls an die
Ansicht zu geben); Regeln-Fenster und Enzyklopädie (Etappe 10). Die Seiten „Elemente und Zustände“
und „Element“ sagen weiter „alles ist Feuer“ (spätestens Etappe 10).

### Etappe 5: Fertigkeits-Runen aus dem ersten Boss-Sieg, Leiste und Liste mit dem Start-Zauber, „wirkt nicht mit …“ (03.12.2026)

**Fertig:**

- **Quelle der Fertigkeits-Runen:** `SkillRuneDef.first_victory_boss_id` (Gruppe „Quelle“) im
  `rune_catalog.tres`: Warlock → Kettenblitz, Deathknight → Pulsschlag; der Feuerball hat keine
  Quelle (jeder Spielstand hat ihn). `SkillRuneGrant` (Domain) leitet die geschuldete Rune aus dem
  Spielstand ab: Boss mit `highest_cleared_tier > 0`, Rune weder in `found_item_ids` noch im Besitz
  noch in einem Stab. Kein neues Spielstand-Feld; dieselbe Ableitung ist zugleich die Warteschlange.
- **Nachreichen:** `GameState.grant_owed_skill_runes()` läuft beim Laden (nach dem Ablegen
  unpassender Relikte) und nach jedem gebuchten Boss-Kampf (`BossRunBooking`). Gespeichert wird nur,
  wenn eine Rune dazukam. Die Rune geht wie Beute erst in die Taschen (der Erzbeutel nimmt Runen),
  dann ins Lager. **Kein Platz:** Sie wird nicht verbucht und nicht als gefunden markiert, bleibt
  also geschuldet und kommt beim nächsten Boss-Kampf oder Spielstart – nie doppelt, nie verloren.
- Ergebnisfenster des Boss-Kampfs: dritte Zeile unter „Neuer Dungeon freigeschaltet“ („Neue
  Fertigkeits-Rune: Kettenblitz. Sie liegt im Lager; …“ bzw. „… wartet: Im Lager ist kein Platz …“).
  Regeln-Fenster, Seite Runen, Abschnitt Quellen: „Kettenblitz: sicher beim ersten Sieg über …“
  (Regel 12, Text in `RuneUiConfig`).
- **Leiste im Boss-Kampf:** Der Platz `FIREBALL` heißt jetzt `START_SPELL` (gleicher Wert 1) und
  zeigt das Bild des Zaubers aus `AbilityBarConfig.start_spell_icons` (Kettenblitz, Pulsschlag; ohne
  Eintrag das Bild des Platzes, also der Feuerball). `ArenaSpell.get_ability_id`,
  `PlayerSpellcaster.get_ability_id`; `boss_arena.gd` 1:1-Tausch einer Zeile (961 Zeilen).
- **Fähigkeitenliste im Dungeon:** `StartSpell.build_info` je Zauber (`AbilityInfo.from_chain_lightning`
  mit Reichweite und Sprüngen, `from_pulse` mit Radius inkl. Wirkungsbereich); eigene Einträge
  Kettenblitz/Pulsschlag in `ability_list_ui_config.tres` (Name, Beschreibung, Farbe, Zeile
  „Springt zu {count} weiteren Gegnern“), eigene Symbole in `ability_icon.gd` (Zickzack, Wellen).
  `dungeon_world.gd` 962 → 960 Zeilen.
- **Schadenszeile (Charakter) und Runen-Fenster** rechnen mit dem Start-Zauber im Stab
  (`DungeonAbilitiesConfig.get_start_spell_def`); der Satz des Stabs nennt ohne Geschosse nur die
  Abklingzeit („Kettenblitz: Abklingzeit … s“).
- **„Wirkt nicht mit …“:**
  - Runen: Infokasten im Lager, Runen-Fenster und „Rune wählen“ sagen „Wirkt nicht mit Kettenblitz
    (braucht Projektil)“; im Auswahlfenster ist die Zeile abgeblendet (Bild halbtransparent, Grund als
    zweite Zeile, nicht nur Farbe). Überschrift der Liste „Runen im Lager“ (statt „Passende …“).
  - Schlüsselknoten: `SpellFit` (Domain) trennt Bonus und Preis über `applies_to_tags`, das Element und
    das neue `get_needed_tags` (Geschoss-Effekte brauchen Projektil). Tooltip im Passivbaum:
    Scharfschütze mit Pulsschlag „Mit Pulsschlag wirkt nur der Preis, nicht der Bonus“, Aschenmeer mit
    Pulsschlag „… nur der Bonus, nicht der Preis“, beide mit dem Kettenblitz „Wirkt nicht mit
    Kettenblitz“, Windglut mit Kettenblitz/Pulsschlag ebenso.
  - Stabeigenschaft: Brennglas sagt im Runen-Fenster „Wirkt nicht mit …“ (`StaffLoadout.build_trait_effects`).
  - Talente: Mit einem anderen Zauber im Stab sagt jedes Feuerball-Talent „Wirkt nicht mit
    Pulsschlag: nur mit Feuerball im Stab.“
  - **Ruhige Hand:** Das Zeichen über der Figur erscheint nur noch, wenn der Feuerball der
    Start-Zauber ist (vorher auch mit dem Kettenblitz, ohne Wirkung).
- **Krit-Glut einmal je Wurf** (Entscheidung): schon so, weil alle Treffer eines Wurfs im selben
  Frame ankommen und Krit-Glut 100 ms innere Abklingzeit hat (`crit_ember.tres`); neuer Test: sechs
  kritische Treffer eines Wurfs verkürzen nur einmal. **Lebensraub** bleibt je Treffer; im Dungeon
  deckelt das Heilbudget (`LifestealBudget` über `DungeonHitApplier`) auch den Start-Zauber.
- Tests: 34 neue (`test_skill_rune_grant.gd` 11, `test_game_state_skill_rune_grant.gd` 4,
  `test_spell_fit.gd` 3, Leiste, Liste, Schadenszeile, Runen-Texte, Picker, Runen-Fenster mit
  Brennglas, Schlüsselknoten-Tooltip, Talente, Ruhige Hand, Krit-Glut); angepasst: `FIREBALL` →
  `START_SPELL`, Hinweis nach dem Warlock-Sieg. `check.ps1`: 10025 Tests, 10023 grün, rot nur die
  zwei bekannten Budget-Tests (`test_reference_builds.gd`).
- Die Logik-Commits allein laufen nicht: Quelle der Runen, Bilder der Leiste und Einträge der Liste
  stehen in den `.tres` des folgenden Commits (Regel 7 trennt beide, wie in Etappe 3 und 4).

**Bewusst anders als im PRD:**

- Ein Platz `START_SPELL` in der Leiste statt eigener Enum-Werte je Zauber (PRD 4.2): Es gibt immer
  genau einen Start-Zauber, sein Bild wechselt.
- Als Bild der Leiste dienen vorläufig die Bilder der Fertigkeits-Runen (eigene Symbole mit der Optik
  in Etappe 6).
- **Händler verkauft die Fertigkeits-Runen noch nicht** (PRD 5.3 „danach beim Händler“): Das
  Händler-Angebot (`ShopOfferDef`) kennt keine Sperre „nach dem ersten Sieg“; verschoben auf Etappe 9
  (Preise und Freischaltung zusammen). Wer die Rune verkauft oder einschmilzt, bekommt sie bis dahin
  nicht wieder (sie gilt als gefunden).
- Kein Hinweis beim Laden eines alten Spielstands (`GameEvent` hat keine Anzeige); der Hinweis steht
  in den Patchnotes, die Rune liegt einfach im Lager.
- Kunstwerke (Zwillingsfeuer, Glutkern, Spiegelbild) und Relikte (Zwillingsdocht, Spiegelscherbe), die
  nur mit Geschossen wirken, sagen noch **nicht** „wirkt nicht mit …“ (Rest von PRD 4.4, offen).

**Von Claude Code entschieden (bitte prüfen):**

- Ein „Neustart (Statistiken behalten)“ setzt die Stufen auf 0: Die Rune kommt erst mit dem nächsten
  Sieg wieder (Erstsieg = `highest_cleared_tier > 0`, wie in Etappe 0 festgelegt).
- Pulsschlag-Farbe in der Fähigkeitenliste heller (`#FF7366`) als der Akzent der Rune (`#C71F1A`),
  damit der Name auf dunklem Grund lesbar ist (4,5 : 1).
- Talent-Hinweis kurz gehalten: „Wirkt nicht mit {skill}: nur mit {ability} im Stab.“

**Simulationswerte:** unverändert (neue Inhalte zählen nicht zur Spielerstärke; Budget-Grenzen nicht
angefasst).

**Risiken:** Krit-Glut „einmal je Wurf“ hängt an `internal_cooldown_ms` ≥ eine Bildzeit; wird sie auf
0 gesetzt, zählt ein kritischer Puls wieder je Gegner. Im Boss-Kampf gibt es kein Heilbudget für
Lebensraub (`_heal_by_lifesteal`); ein Puls auf Boss und viele Diener heilt je Treffer.

**Prüfpunkte im Spiel:**

1. Alten Spielstand mit Warlock- bzw. Deathknight-Sieg laden: Kettenblitz bzw. Pulsschlag liegen in
   einer Tasche (der Erzbeutel nimmt Runen) oder im Lager – ohne eigene Meldung; erneut laden gibt sie nicht doppelt. Volles Lager: kommt nach dem
   nächsten Boss-Kampf, wenn Platz ist.
2. Neuer Spielstand, Warlock zum ersten Mal besiegen: Ergebnisfenster nennt die neue Rune.
3. Regeln-Fenster → Runen: Quellen-Zeilen für Kettenblitz und Pulsschlag.
4. Boss-Kampf mit Kettenblitz/Pulsschlag im Stab: Leiste unten zeigt dessen Bild statt Feuerball.
5. Dungeon (Esc/Fähigkeitenliste): Eintrag Kettenblitz (Sprünge) bzw. Pulsschlag (Radius) statt Feuerball.
6. Runen-Fenster mit Kettenblitz: Durchbohren/Mehrfachprojektile abgeblendet mit Grund, Schwere Glut
   normal; Infokasten im Lager ebenso; Satz des Stabs ohne „Geschosse“.
7. Passivbaum mit Pulsschlag: Tooltip von Scharfschütze/Aschenmeer/Windglut. Brennglas-Stab mit
   Kettenblitz: Hinweis unter der Eigenschaft. Talente-Fenster: Hinweis an jedem Feuerball-Talent.
8. Mit Ruhiger Hand gewählt und Kettenblitz im Stab: kein Zeichen über der Figur.
9. Charakter → Schadenszeile mit Pulsschlag/Kettenblitz: andere Zahl als mit dem Feuerball.

**Offen für die nächsten Etappen:** Optik und Töne (Etappe 6), Händler und Preise (Etappe 9),
„wirkt nicht mit …“ an Kunstwerken und Relikten, Regeln-Fenster/Enzyklopädie der Zauber (Etappe 10).

### Etappe 6: Optik und Töne von Kettenblitz und Pulsschlag (03.12.2026)

**Fertig:**

- **Looks (Regel 8):** `ChainLightningLook` und `PulseLook` (`src/config/combat/`, je mit
  `validate()`), angehängt als `look` (Gruppe „Optik“) an `ChainLightningConfig`/`PulseConfig`
  und deren `.tres`; die Configs melden Fehler des Looks mit „look: …“. Leer = unsichtbar.
- **Gemeinsame Optik** `src/features/spell_fx/`: `StartSpellFx` (Basis, `create_for` je Zauber,
  `null` beim Feuerball; Farben des eigenen Looks, mit einer Wechsel-Rune die des neuen Elements
  aus `ElementLook`; „Blitzen verringern“ über `ElementFireballLooks.get_flash_factor`; ein Ton je
  Wurf plus einer für Treffer **oder** Krit, nicht je Ziel; Boden-Ebene für Nachleuchten/Brandspur).
- **Kettenblitz** (`ChainLightningFx` + Pool aus `ChainLightningBolt`): je Glied eine `Line2D` mit
  Shader `chain_lightning_bolt.gdshader` (Kern und Halo getrennt, Flackern in Stufen, additiv);
  Zacken je Bild neu in den ersten 80 ms, danach steht die Form; Glieder um 30 ms versetzt; am
  Einschlag Funken und ein heller Fleck, am Boden ein Nachleuchten (Dungeon unter den Gegnern, z −1
  wie die Feuerpfützen), bei einem Krit ein kurzes `PointLight2D`. Erneuter Einschlag im selben Ziel
  (Arena) = Blitz von oben. Ein Wurf ins Leere (Arena) zuckt bis zum Zielpunkt, höchstens
  `arena_range_px`, ohne Funken.
- **Pulsschlag** (`PulseFx` + Pool aus `PulseWaveEffect`): Druckwelle als Viereck mit Shader
  `pulse_wave.gdshader` (leuchtender Ring, bricht das Bild dahinter über die Bildschirm-Textur;
  nach `expand_ms` unsichtbar, kostet dann nichts), heller Kern an der Figur, Glut nach außen
  (`GPUParticles2D`, ab `particle_enemy_limit` Gegnern keine), Brandspur als glimmender Ring mit
  Glutpunkten, die über 0,9 s verblasst. **Stärke der Welle folgt dem Schaden:**
  `PulseWave.get_damage_factor` an der Front (Mitte 1, Rand `edge_damage_percent` = 50 %).
- **Anschluss ohne Zeile in `dungeon_world.gd` (961) und `boss_arena.gd` (962):** Der
  `DungeonSpellcaster` hängt die Optik an die Feuerball-Szene und zeigt jeden Wurf direkt nach
  `strike` (Weg aus `get_last_path`, Puls aus `get_last_pulse`); der `PlayerSpellcaster` zeigt
  jeden Wurf in `_release_strikes`, auch ohne Treffer, mit `PulseArenaSpell.get_radius` (damit ist
  die Lücke aus Etappe 4 „Puls an die Ansicht geben“ geschlossen). `get_fx()` an beiden.
- **Töne** (`SoundEvent.Id` 69–74, `audio_config.tres`): `CHAIN_LIGHTNING_HIT` = `archivist/seal_hit.wav`
  (treffer_leicht, höher), `CHAIN_LIGHTNING_CRIT` = `archivist/plate_crack.wav` (boss_treffer_schwer,
  höher), `PULSE_CAST` = `elements/burn_spread.wav` (feuerball_whoosh, tief: dumpfes „Wumm“),
  `PULSE_CRIT` = `hits/cage_blast.wav` (gegner_tod_explosion, tiefer). **Ohne Datei:**
  `CHAIN_LIGHTNING_CAST` (`blitz_arc` klingt schon als `CONDITION_SHOCK`/`SHOCK_STRIKE` im selben
  Moment) und `PULSE_HIT` (der Wurf-Ton reicht, ein Puls ist ein Ereignis). Keine neuen Dateien
  kopiert, nur vorhandene wiederverwendet (`docs/asset-lizenzen.md`).
- `tools/benchmark_condition_render.gd`: neues Argument `Zauber` (`chain`/`pulse`/`none`),
  Bildschirmfoto mit sichtbarem Wurf; `-` statt Pfad = kein Bild.
- Tests: `test_spell_looks.gd` (6), `test_chain_lightning_fx.gd` (15: Pool und Obergrenze,
  Versatz der Glieder, Verblassen, Zacken mit Enden und Ausschlag, Zacken nur in `jitter_ms`,
  „Blitzen verringern“ hält die Zacken und dämpft das Licht, Licht nur bei Krit und gedeckelt, Blitz
  von oben, Wurf ins Leere bis höchstens `arena_range_px`, Farben mit Wechsel-Rune, Boden-Ebene, Töne
  einmal je Wurf, Krit statt Treffer), `test_pulse_fx.gd` (11: Welle mit Mitte und Radius, auch
  ohne Treffer, Front, Stärke aus der Config, Brechung danach aus, Kern und Licht mit „Blitzen
  verringern“, Glut bei großer Horde aus, Pool, Farben, Töne); dazu in
  `test_dungeon_world_start_spell.gd` (Lauf mit Kettenblitz: Blitz zum Gegner; Pulsschlag: Welle mit
  Mitte und Radius des Pulses, Boden absolut; Feuerball: keine Optik) und `test_player_spellcaster.gd`
  (3: Blitz ins Leere bis zum Zielpunkt, Welle ohne Ziel mit dem Radius des Zaubers, Feuerball ohne);
  `test_audio_config.gd` (Liste der Ereignisse mit Datei).
- **Reihenfolge Test/Code ehrlich:** Die Optik wurde vor ihren Tests geschrieben (Grafik-Code, den
  ich erst bauen musste, um zu wissen, was sich prüfen lässt); rot gesehen habe ich nur einen echten
  Fehler über einen Integrationstest (`AbilityHit.amount` statt `damage` im `DungeonSpellcaster`,
  der Blitz wäre im Dungeon ins Leere gezuckt).
- `check.ps1`: 10060 Tests, 10054 grün, 4 Risky/Pending, rot nur die zwei bekannten Budget-Tests
  (`test_reference_builds.gd`); gdformat und gdlint sauber. Der Logik-Commit allein läuft nicht
  (Looks und Ton-Einträge stehen in den `.tres` des folgenden Commits, Regel 7).

**Bewusst anders als im PRD:**

- **Fähigkeitsleiste ohne neues Symbol:** Kettenblitz und Pulsschlag zeigen weiter das Bild ihrer
  Fertigkeits-Rune (Etappe 5). Es ist je Zauber eigen und „gezeichnet wie die Runen-Bilder“ (PRD 7);
  ein zweites Symbol für denselben Zauber würde Leiste und Runen-Fenster auseinanderziehen.
- **Licht nur bei Krits** (PRD: „kurzes `PointLight2D`“ bei jedem Blitz): Daniels Vorgabe „Licht nur
  für Höhepunkte“; bei 0,9 s Abklingzeit und Salven wäre sonst dauernd Licht. Höchstens
  `max_highlight_lights` (2) gleichzeitig je Zauber.
- **Nachleuchten und Brandspur leuchten (additiv), sie dunkeln nicht ab.** Im Dungeon liegen sie unter
  den Gegnern (z −1). Im Boss-Kampf liegt die ganze Optik auf `arena_z_index` 10 (neu in beiden
  Looks): über dem Körper des Bosses (er kommt erst nach dem Zaubernden in die Welt und läge sonst
  darüber), unter den Überlagerungen des Archivars (Dunkelheit ab z 90); auch über den Schadenszahlen
  der Arena (z 0), was additiv nur aufhellt. Eine Boden-Ebene gibt es dort nicht (Boden auf z 0).
- **Schaden kommt sofort, nur das Bild ist versetzt** (30 ms je Glied): Treffer, Zahlen und
  Zustände sind wie in Etappe 3/4.
- **Abpraller, Zielsuche, Strudel, Verweilen** (PRD 7) haben noch keine Optik: Die Runen gibt es erst
  ab Etappe 7/8, ihre Optik steht in Etappe 10.
- **Leistung mit Ersatzlast:** Verzweigung, Gabelblitz und Pulsieren gibt es noch nicht. Gemessen
  wurde stattdessen: alle 450 ms drei Ketten zu je sieben Gliedern (= 3 Sprünge + Verzweigung 3,
  Gabelblitz 3), jeder dritte Wurf kritisch; Pulsschlag alle 300 ms (doppelt so oft wie mit
  Pulsieren 3). **In Etappe 7/8 mit den echten Runen neu messen.**

**Von Claude Code entschieden (bitte prüfen):**

- Farben: Kettenblitz Halo Goldgelb `#FFD14D`, Kern fast Weiß `#FFFAE0` (passt zur gelben Rune);
  Pulsschlag Welle Glutrot `#FF4D29`, Kern `#FFDBA3`, Glut `#FF8F33`, Brandspur dunkelrot. Mit Frost-
  bzw. Blitzwechsel die Farben des Elements (z. B. Kettenblitz mit Frostwechsel türkis).
- Zeiten und Größen: Blitz 22 breit, Kern 30 %, Knicke alle 18 mit höchstens 10 seitlich, Glied
  200 ms sichtbar, Funken 7 × 18 für 220 ms, Nachleuchten 30 für 650 ms; Blitz von oben aus 150
  Höhe. Welle in 300 ms bis zum Rand, Ring 24 breit, Brechung 14 Bildpunkte, Kern 46 für 180 ms,
  28 Glutteilchen à 450 ms, Brandspur 10 breit für 900 ms. Pools: 12 Blitze, 4 Wellen.
- **Brechung 14 Bildpunkte** (statt der zuerst gewählten 9): Mit 40 als Probe war klar zu sehen, dass
  der Shader das Bild am Ring verschiebt (Zahlen und Gegner doppelt am Ring); 9 war auf dem Standbild
  kaum zu erkennen, 14 ist sichtbar, ohne zu verwischen.
- Im Boss-Kampf zeigt ein **Wurf ohne Ziel** trotzdem etwas: Der Blitz zuckt zum Mauszeiger (man sieht
  das Verfehlen), die Welle läuft auch ohne Boss im Kreis (man sieht die Reichweite). Im Dungeon wird
  nur gewirkt, wenn ein Gegner da ist.
- Töne: siehe oben (Wiederverwendung, zwei Einträge still). Lautstärken −9 bis −12 dB, höchstens
  zwei Stimmen, Mindestabstand 60–150 ms.

**Leistung** (`benchmark_condition_render.tscn`, 150 Gegner mit Zuständen, Schadenszahlen,
1920×1080, ohne VSync, 600 Bilder, drei Runden abwechselnd; Editor und Spiel liefen im Hintergrund):
ohne Zauber 6,58 / 6,76 / 6,63 ms (Median 6,63), Kettenblitz-Ersatzlast 6,93 / 6,81 / 6,82 ms
(Median 6,82, **+2,9 %**), Pulsschlag-Ersatzlast 6,61 / 6,70 / 6,77 ms (Median 6,70, **+1,0 %**).
GPU 1,20–1,28 ms in allen Läufen (die Brechung über die Bildschirm-Textur kostet nichts
Messbares). Unter der Grenze von 10 %. Gemessen mit Brechung 9 und ohne Bodenbild; bei 150 Gegnern
sind die Glutteilchen aus (über `particle_enemy_limit` 100, wie im Spiel), sie gehen also nicht in
die Messung ein.

**Simulationswerte:** unverändert (nur Anzeige und Ton).

**Bilder** (selbst angesehen, aus der Messszene mit 60 Gegnern, kariertem Boden, ohne Figur):
`C:\Users\gathe\AppData\Local\Temp\theendboss_screenshots\etappe6_kettenblitz_pulsschlag\chain_1920.png`,
`…\pulse_1920.png`, `…\pulse_1920_ausschnitt.png` (Ring vergrößert), `…\chain_1280.png`,
`…\pulse_1280.png` (echte 1280×720; das Werkzeug setzt jetzt die Fenstergröße, `--resolution`
allein wirkte nicht). Urteil: Der Blitz ist als gelbe, gezackte Kette mit hellem Kern und
Einschlag-Blitzen klar zu erkennen, auch zwischen Schadenszahlen und auf 1280×720; die Welle ist ein
glutroter Ring mit hellem Kern, Glutteilchen um die Mitte und leichter Brechung am Ring. Schwächen:
Der Ring ist eher schmal, das Nachleuchten am Boden ist neben den Einschlag-Blitzen kaum zu sehen;
bei Bedarf `band_width_px`/`afterglow_alpha` erhöhen. Den Boss-Kampf habe ich nicht fotografiert
(dieselbe Klasse; die Ebene über dem Boss ist per Test geprüft). **Daniels Blick (Prüfschritt dieser Etappe, vor den Runen-Etappen)
steht aus.**

**Prüfpunkte im Spiel:**

1. Dungeon mit Kettenblitz im Stab: gelbe Blitze springen von der Stabspitze von Gegner zu Gegner,
   die Glieder erscheinen kurz nacheinander; an jedem Gegner Funken und ein heller Fleck, am Boden
   glimmt es kurz nach; bei Krits blitzt die Umgebung kurz auf. Ton: leichter Treffer je Wurf,
   kräftiger Knall bei Krit; der Wurf selbst ist still (absichtlich, siehe oben).
2. Dungeon mit Pulsschlag: Ein glutroter Ring läuft in 0,3 s von der Figur nach außen, das Bild
   dahinter verzieht sich leicht, an der Figur leuchtet ein Kern auf, Glut fliegt nach außen, ein
   glimmender Ring bleibt kurz am Boden. Innen kräftiger als am Rand. Ton: dumpfes „Wumm“ je Puls,
   Krit mit tiefem Knall. Mit „Weite Flammen“ wird der Ring größer.
3. Boss-Kampf mit Kettenblitz: ins Leere zielen → der Blitz zuckt zum Mauszeiger; nur der Boss
   allein → nach dem ersten Einschlag kommen die weiteren als Blitze von oben. Pulsschlag ohne Boss
   im Kreis: Der Ring ist trotzdem zu sehen (zeigt die Reichweite). Blitz und Welle liegen über dem
   Boss, beim Archivar unter seiner Dunkelheit.
4. Mit Frost- bzw. Blitzwechsel: Blitz und Welle in den Farben des Elements.
5. Einstellungen → „Blitzen verringern“: Die Zacken zucken nicht mehr, Licht und Kern deutlich
   schwächer.
6. Große Friedhof-Horde: Bildrate mit beiden Zaubern; Lautstärke und Häufigkeit der Töne.
7. Bilder oben ansehen; Farben/Breiten in `chain_lightning_config.tres`/`pulse_config.tres` (Gruppe
   „Optik“) lassen sich im Inspector ändern.

**Offen für die nächsten Etappen:** Daniels Blick auf beide Zauber; Neumessung mit den echten Runen
(Etappe 7/8); **Risiko:** Ist der Pool voll (12 Blitze, je etwa 0,85 s samt Nachleuchten), fällt
das Bild eines ganzen Wurfs weg (der Schaden nicht) – mit Gabelblitz und Salven in Etappe 7
`max_bolts` prüfen oder den ältesten Blitz wiederverwenden; Optik von Abpraller, Zielsuche, Strudel, Verweilen (Etappe 10); Regeln-Fenster und
Enzyklopädie (Etappe 10).

### Etappe 7: Runen für Kette und Geschosse (03.12.2026)

**Fertig:**

- **Fünf Unterstützungs-Runen** im `rune_catalog.tres`, je drei Stufen, Stärke-Faktor 1,0 (zählen
  nicht zur Spielerstärke), **noch nicht im Beute-Pool** (`rune_drop_config.tres` unverändert,
  Etappe 9); erreichbar nur über den Dev-Item-Geber, der alle Runen des Katalogs kennt:
  - **Verzweigung** (`branching`, Tag Kette): +1 / +2 / +3 Sprünge, Preis −10 / −15 / −20 % Schaden
    je Treffer (Schadens-Preis der Rune wie bei den alten Runen).
  - **Gabelblitz** (`fork_strike`, Kette): Der erste Einschlag trifft zusätzlich 1 / 1 / 2 Gegner
    daneben (die nächsten im Sprung-Umkreis) mit dem Schaden des ersten Treffers; jeder Zweig springt
    für sich weiter. Preis +20 / +15 / +25 % Abklingzeit.
  - **Überspannung** (`surge`, Kette): Sprünge +5 / +10 / +15 % stärker als der vorige statt 75 %,
    erster Treffer −30 %.
  - **Abpraller** (`ricochet`, Projektil): Geschosse prallen 1 / 2 / 3-mal vom Rand ab, je Abprall
    −10 % Schaden.
  - **Zielsuche** (`seeking`, Projektil): Geschosse lenken 60 / 90 / 120 Grad je Sekunde zum
    nächsten Ziel vor ihnen, −25 / −20 / −15 % Geschosstempo.
- Effekte (`src/config/runes/`): `ExtraJumpsEffect`, `ForkStrikeEffect`, `JumpGrowthEffect`,
  `RicochetEffect`, `SeekingEffect` (je `validate()`, `describe_strength`, `get_needed_tags` für
  „wirkt nicht mit …“). Die Summe (`AbilityEffectTally`) füllt zwei kleine Wertobjekte:
  `ChainShape` (Sprünge, Gabeln, Wachstum, Preis des ersten Treffers) und `ProjectileCourse`
  (Abpraller, Abzug je Abprall, Lenkung; dazu die statischen Rechnungen `bounce`, `seek_in_crowd`,
  `seek_in_arena`). Beide hängen an `EffectiveAbilityStats` (Dungeon, auch in
  `with_damage_factor` mitkopiert) und `BossFireballBoost` (Arena).
- **Kette:** `ChainLightningPath.link_chain` nimmt die `ChainShape`; Dungeon
  (`ChainLightningStartSpell`) und Arena (`ChainLightningArenaSpell`) rechnen dieselbe Kette. Die
  Fähigkeitenliste nennt die Sprünge mit Verzweigung.
- **Geschosse:** `FireballFlight` hat `bounces_remaining`, `bounce_damage_factor`,
  `seek_turn_deg_per_s` (gesetzt beim Abschuss: `FireballVolley` im Dungeon,
  `BossFireballBoost.apply_to_flight` in der Arena); `DungeonFireballShots` und
  `BossFireballVolley` lenken vor dem Flug und prallen am Rand ab, bevor ein Geschoss als
  „verlassen“ zählt.
- **Lesbarkeit der Gabeln:** `SpellImpact.from_first`; `ChainLightningFx.build_links` zeichnet eine
  Gabel vom ersten Einschlag aus statt vom vorigen Glied (sonst liefe der Blitz sichtbar vom Ende
  des einen Zweigs zum nächsten). Der Dungeon zeigt dafür die Glieder (`get_last_links`) statt des
  Wegs.
- Texte der Stärke je Stufe in `UpgradeStrengthTexts` (Gruppe „Runen der Zauber“, Vorgaben im
  Skript, `dungeon_ui_config.tres` unverändert), z. B. „+2 Sprünge“, „Prallt 2-mal vom Rand ab, je
  Abprall −10 % Schaden“.
- Bilder der 15 Runen-Items (`tools/item_art`: neue Glyphen Ast, Gabel, steigender Zickzack,
  Abprall an der Wand, Pfeil auf Ziel; gebacken mit `bake_item_icons.gd` in einen Temp-Ordner, nur die
  15 neuen PNGs übernommen) und in `item_art_icons.tres`. Akzentfarben (Regel 14): Limette, Orange,
  Magenta, Silber, Smaragd – Farbtöne, die keine andere Rune hat (Test: keine Farbe doppelt).
- Tests neu: `tests/domain/runes/test_chain_runes.gd` (12, davon einer für Siegel/Kristalle: je Stufe Dungeon und Arena für alle drei
  Ketten-Runen, Gabel zum nächsten Nachbarn mit eigenem Weitersprung, kein Gegner zweimal je Wurf,
  Abklingzeit-Preis, Arena mit Adds und mit Boss allein, Überspannung auch bei erneuten
  Einschlägen, Gabel vom ersten Einschlag gezeichnet, Texte), `test_projectile_runes.gd` (9, davon einer für den mitlaufenden Bereich des Friedhofs: je Stufe
  Abpraller im Dungeon und in der Arena samt Schaden je Abprall, kein Fehlschuss vor dem letzten
  Abprall, Treffer am Boss hinter der Figur nach dem Abprall, Zielsuche je Stufe mit Tempo-Preis und
  Lenkwinkel, kein Umkehren für Ziele dahinter, in der Arena je Stufe nie zu Siegeln/Kristallen), `tests/config/runes/test_spell_rune_catalog.gd`
  (3); angepasst `test_rune_catalog.gd` (14 Runen, neue Runen ohne Zielwert der Stärke und ohne
  Beute-Gewicht). Alle Runen kommen über `StaffLoadout` in den Stab (derselbe Weg wie im Spiel) und
  der Feuerball über `launch_shot` (der Weg mit `with_damage_factor`).
- **Reihenfolge Test/Code ehrlich:** Logik und Tests sind in einem Zug entstanden; rot gesehen habe
  ich die Tests über eine Gegenprobe (Kopie der Geschossbahn in `with_damage_factor` und die
  `ChainShape` im Dungeon-Kettenblitz entfernt: 6 von 19 Tests rot), danach wieder grün.
- Angepasste Zählungen: `test_item_art.gd` und `test_debug_item_giver.gd` (3 + 14 × 3 Runen-Items),
  `test_rune_info_builder.gd` (14 bzw. 12 verborgene Runen in der Enzyklopädie).
- Nebenbei: `DungeonSpellcaster._impacts_along` brauchte keinen Weg mehr (der Kettenblitz zeigt jetzt
  seine Glieder) und heißt `_impacts_of`.
- `check.ps1`: 10082 Tests, 10076 grün, 4 Risky/Pending, rot nur die zwei bekannten Budget-Tests
  (`test_reference_builds.gd`); gdformat und gdlint sauber. Der Logik-Commit allein läuft nicht
  (die Tests lesen die Runen aus dem `rune_catalog.tres` des folgenden Commits, Regel 7). Der volle
  Lauf war vor dem Nachtrag-Commit (Arena-Tiefe aus der Config, Anschluss-Tests); danach liefen die
  drei betroffenen Testdateien grün, gdformat und gdlint sauber.

**Bewusst anders als im PRD:**

- **Gabelblitz-Preis +20 / +15 / +25 % statt +15 / +20 / +25 %:** Mit 1 / 1 / 2 Gabeln wäre Stufe 2
  (eine Gabel, +20 %) schlechter als Stufe 1 (eine Gabel, +15 %) gewesen – Verschmelzen hätte die
  Rune verschlechtert. Jetzt ist jede Stufe besser als die vorige. Die Zahl der Gabeln bleibt wie im
  PRD (3 Gabeln je Wurf wären in Horden sehr stark gewesen).
- **Preise von Überspannung, Abpraller und Zielsuche stehen im Effekt**, nicht in
  `damage_cost_percent_by_level`: Der Schadens-Preis der Rune träfe jeden Treffer, Überspannung
  kostet aber nur den ersten; Abpraller kostet nur je Abprall; Zielsuche kostet Tempo. Die Oberfläche
  nennt sie über `describe_strength` in derselben Zeile.
- Effekt-Klassen in `src/config/runes/` (wie Wechsel-Runen); `JumpGrowthEffect` heißt wie im PRD,
  dazu kein eigener `CritOnlyEffect` usw. (Etappe 9).
- **Optik** der neuen Runen (Funke am Abprallpunkt, gebogener Schweif) kommt in Etappe 10; hier nur
  die Gabel am richtigen Ausgangspunkt. Das Geschoss dreht sich schon jetzt sichtbar mit seiner
  Flugrichtung.
- **Bildzeit nicht neu gemessen:** Die Ersatzlast aus Etappe 6 (alle 450 ms drei Ketten zu je sieben
  Gliedern) ist schwerer als die echte schwerste Kette: Verzweigung 3 und Gabelblitz 3 geben je Wurf
  3 Zweige zu 7 Gliedern = 21 Glieder, mit Gabelblitz-Preis aber erst alle 1125 ms (ohne
  Abklingzeit-Verringerung) – rund 19 Glieder je Sekunde statt 47. Die Messung (+2,9 %) deckt das
  ab. Der Pool zählt Würfe, nicht Glieder (ein Blitz je Wurf); ein Wurf mit 21 Gliedern läuft
  30 ms × 20 + 850 ms ≈ 1,45 s, bei der kleinsten Abklingzeit (25 % von 900 ms) sind das höchstens
  etwa 7 gleichzeitig, mit Salve etwas mehr – unter `max_bolts` 12. Nicht angehoben.

**Von Claude Code entschieden (bitte prüfen):**

- **Gabeln** nehmen die nächsten Gegner am ersten Ziel (im Sprung-Umkreis 200, Rand zu Rand) und
  werden vor den Sprüngen gewählt; kein Gegner wird von zwei Zweigen getroffen. Erst springt die
  Hauptkette, dann jede Gabel. Die Gabeln haben den Schaden des ersten Treffers (mit dem Preis der
  Überspannung, wenn sie steckt).
- **Boss allein (Arena):** Eine Gabel ohne Ziel daneben schlägt einmal erneut im ersten Ziel ein
  (30 % des ersten Treffers, wie jeder erneute Einschlag); so wirkt die Rune auch gegen einen Boss
  allein, ungefähr ohne Gewinn (Stufe 1: 2,2 Treffer-Anteile je Wurf bei +20 % Abklingzeit gegen 1,9
  ohne Rune). Mit Adds trifft die Gabel ein Add und springt/schlägt dort weiter ein.
- **Überspannung** im Boss-Kampf: Auch die erneuten Einschläge im selben Ziel wachsen je Sprung
  (sonst bliebe gegen einen Boss allein nur der Preis). Trotzdem verliert sie gegen einen Boss ohne
  Adds (Stufe 1: 1,40 statt 1,9 Anteile je Wurf, Stufe 3: 1,54) und gewinnt in Mengen stark
  (Dungeon, 3 Sprünge: 4,0 / 4,4 / 4,7 statt 2,7). Das ist die Entscheidung der Rune: Horde statt
  Boss.
- **Abpraller:** im Dungeon am Rand des Spielbereichs (Krypta: Rand der Karte; Friedhof: Rand des
  mitlaufenden Bereichs, also am Bild), in der Arena am Rand der Arena; Einfallswinkel = Ausfallswinkel;
  Abzug multiplikativ (nach 3 Abprallern 72,9 %). Mit Bumerang: Er kehrt wie bisher an seiner
  Reichweite um; erreicht er vorher den Rand, prallt er dort ab; auf dem Rückweg prallt er nicht ab.
  Abgeprallt wird nur, wenn das Geschoss nach außen fliegt (auf dem Friedhof kann der mitlaufende
  Bereich ein Geschoss überholen; das kostet keinen Abprall). Splitter prallen nicht ab; schon getroffene Gegner trifft er nach dem Abprall
  nicht noch einmal (sonst würde Durchbohren mit Abpraller dieselben Gegner mehrfach treffen). Kein
  Fehlschuss, solange er abprallen darf (der Warlock heilt sich erst nach dem letzten).
- **Zielsuche:** lenkt zum nächsten Ziel **vor** dem Geschoss (höchstens 90 Grad neben der
  Flugrichtung, kein Umkehren), jedes Bild neu gewählt, ohne schon getroffene. Im Boss-Kampf nie zur
  Käfigwand und nie zu Siegeln und Kristallen des Archivars (dort zählt die Reihenfolge; ein falsch
  gelenktes Geschoss würde den Spieler bestrafen) – wer sie treffen will, zielt. **Risiko:** Ein
  Geschoss, das auf ein Siegel zielt, kann zum Boss daneben abgelenkt werden. Nicht für Splitter und
  den Rückweg des Bumerangs.
- **Siegel und Kristalle des Archivars** sind kein Sprung- und kein Gabelziel mehr (seit Etappe 3
  sprang der Blitz auch zu ihnen und konnte so ein falsches Siegel treffen); getroffen werden sie nur
  als erstes Ziel, also durch Zielen. Wie Zielsuche und Pulsschlag (Etappe 4). Test.
- **Blutpakt und Runengeflecht** erlassen nur den Schadens- und Abklingzeit-Preis der Rune
  (`damage_cost_percent_by_level`/`cooldown_cost_percent_by_level`): Mit Blutpakt sind Verzweigung
  und Gabelblitz ohne Preis, Überspannung, Abpraller und Zielsuche behalten ihren (er steckt im
  Effekt). Gleiches Muster droht bei den Tausch-Runen (Etappe 9) – dort entscheiden, ob der Preis in
  die Rune oder in den Effekt gehört.
- Stapel (zwei gleiche Runen in einem Stab): Sprünge, Gabeln und Abpraller addieren sich;
  Überspannung und Zielsuche zählen nur einmal (größter Wert).
- Beschreibungen ohne Zahlen (die nennt die Stufe): z. B. „Der Blitz springt zu mehr Gegnern. Jeder
  Treffer macht dafür weniger Schaden.“

**Simulationswerte:** unverändert (keine Referenzfigur trägt die neuen Runen, Faktoren 1,0; die
Simulation würfelt keine Runen).

**Prüfpunkte im Spiel:**

1. Dev-Panel → Item-Geber: die neuen Runen „Verzweigung“, „Gabelblitz“, „Überspannung“ (Kettenblitz)
   und „Abpraller“, „Zielsuche“ (Feuerball) je Stufe; Bilder im Lager (Ast, Gabel, steigender Pfeil,
   Abprall, Pfeil auf Ziel) in eigener Farbe. Im Runen-Fenster passen die drei Ketten-Runen nur zum
   Kettenblitz, die zwei Geschoss-Runen nur zum Feuerball; Tooltip nennt je Stufe die Stärke.
2. Dungeon mit Kettenblitz + Verzweigung: mehr Sprünge (Fähigkeitenliste nennt die Zahl), kleinere
   Zahlen. Mit Gabelblitz: Der erste Einschlag verzweigt sich sichtbar zu Gegnern daneben, jeder
   Zweig springt weiter; die Abklingzeit ist länger. Mit Überspannung: Die Zahlen werden entlang der
   Kette größer, die erste ist kleiner.
3. Boss-Kampf mit Kettenblitz: Boss allein → mit Gabelblitz ein zusätzlicher Einschlag von oben; mit
   Adds (Warlock-Seelen, Schildträger) → die Gabel trifft ein Add.
4. Feuerball + Abpraller: im Dungeon prallen Feuerbälle am Rand ab und kommen zurück (Friedhof: am
   Bildrand); im Boss-Kampf daneben schießen → der Feuerball kommt zurück, der Warlock heilt sich
   erst, wenn er nach dem letzten Abprall die Arena verlässt.
5. Feuerball + Zielsuche: Feuerbälle biegen zu Gegnern, fliegen sichtbar langsamer; beim Archivar
   biegen sie nicht zu Siegeln/Kristallen (Daniel: ob sie zum Boss abgelenkt werden und das stört).
6. Regeln-Fenster → Runen: Die fünf Runen stehen schon mit Beschreibung dort (die eigenen
   Abschnitte zu „Was wirkt mit welchem Zauber“ kommen in Etappe 10).

**Risiken:** Mehr Glieder je Wurf heißt mehr Treffer: Seelenernte im Boss-Kampf (ein Stapel je
Treffer), Krit-Glut (je kritischem Treffer), Lebensraub (Koeffizient 1 je Treffer) und Schock wachsen
mit Verzweigung und Gabelblitz mit. Die Bildzeit ist nur für den Fall ohne Abklingzeit-Verringerung
abgeschätzt; mit Schnellfeuer und viel Abklingzeit-Verringerung kommen mehr Glieder je Sekunde (bis
zur Grenze 25 % der Abklingzeit, 225 ms: rund 90 Glieder je Sekunde, fast das Doppelte der
Ersatzlast) – im Spieltest auf
die Bildrate achten.

**Offen für die nächsten Etappen:** Beute-Pool und Händler (Etappe 9); Optik von Abpraller und
Zielsuche (Etappe 10); Regeln-Fenster und Enzyklopädie (Etappe 10); Balancing der Stärke
(Überspannung und Gabelblitz sind in Horden sehr stark).

### Etappe 8: Runen für Flächen und Auren (03.12.2026)

**Fertig:**

- **Fünf Unterstützungs-Runen** im `rune_catalog.tres`, je drei Stufen, Tag **Fläche** (passen
  heute nur zum Pulsschlag), Stärke-Faktor 1,0, **noch nicht im Beute-Pool** (Etappe 9; erreichbar
  über den Dev-Item-Geber):
  - **Sammellinse** (`lens`): +25 / +35 / +45 % Schaden (`DamageBonusEffect`), −25 % Radius
    (`AreaBonusEffect` mit Abzug), beides in einem `CombinedUpgradeEffect`.
  - **Ausdehnung** (`expansion`): +30 / +45 / +60 % Radius, Preis −15 / −20 / −25 % Schaden
    (Schadens-Preis der Rune).
  - **Verweilen** (`lingering`, `LingeringAreaEffect` mit `FirePuddleParams`): Jeder Puls bleibt
    2 / 3 / 4 s als brennender Boden liegen, so groß wie der Puls, Takt 500 ms mit 10 % des
    Schadens der Mitte (= 20 % je Sekunde), Lebensraub-Anteil 0,1, höchstens 4 Böden zugleich.
  - **Pulsieren** (`pulsing`): −25 / −35 / −45 % Abklingzeit (`CooldownReductionEffect`,
    multiplikativ, Grenze 25 % wie immer), −20 % Radius.
  - **Strudel** (`vortex`, `PullEffect`): zieht jeden getroffenen Gegner 30 / 45 / 60 px zur Mitte,
    Preis +10 % Abklingzeit (Abklingzeit-Preis der Rune).
- `AreaShape` (Boden, Zug) hängt wie `ChainShape` an `AbilityEffectTally`,
  `EffectiveAbilityStats` (auch in `with_damage_factor` kopiert) und `BossFireballBoost`.
- `AreaBonusEffect` kennt Abzüge (−90 bis 100, nicht 0; `is_price`, Text „−25 % AOE-Radius“).
  Neue Grenze `UpgradeLimits.min_area_factor` (0,4, Vorgabe im Skript, `dungeon_config.tres`
  unverändert): Radius-Abzüge zusammen höchstens −60 % (vier Plätze voller Sammellinsen würden den
  Kreis sonst auf 0 schrumpfen).
- **Dungeon:** `PulseStartSpell` legt den Boden (`EmberPuddleField.spawn_sized`, neu mit dem
  Element des Zaubers; `EmberPuddle.element`) und setzt den Zug als `AbilityHit.push` zur Mitte
  (nie über die Mitte hinaus; die Welt schiebt wie beim Rückstoß, feste Gegner bleiben stehen).
  `InstantStartSpell.advance_ground`/`get_ground`; der `DungeonSpellcaster` ruft sie neben
  `track_kills` und zeigt den Boden mit dem vorhandenen `EmberPuddlesView`.
- **Arena:** `PulseArenaSpell` legt denselben Boden; seine Takte kommen über
  `PlayerSpellcaster.advance` (gibt sie jetzt zurück) in `BossArenaConditions.advance` und laufen
  dort wie Brand-Takte (Faktor von Spröde, Abwehr/Immun, kleine gesammelte Zahl, kein Ton, kein
  Zustand, keine Kunstwerk-Effekte). `boss_arena.gd` hat dafür nur zwei geänderte Zeilen (961
  Zeilen wie vorher), `dungeon_world.gd` ist unverändert (960).
- **Zielsuche (Rest aus Etappe 7):** Fliegt ein Feuerball geradeaus auf ein noch nicht getroffenes
  Siegel oder einen Kristall des Archivars, lenkt die Zielsuche ihn nicht ab
  (`ProjectileCourse._flies_at_puzzle`); fliegt er daran vorbei, lenkt sie wie bisher. Test.
- Texte der Stärke je Stufe in `UpgradeStrengthTexts` (`area_penalty_format`, `lingering_format`
  „Boden brennt 4 s, 20 % des Treffers je s“, `pull_format` „Zieht Gegner 60 px zur Mitte“).
- Bilder der 15 Runen-Items (Glyphen Linse mit gebündelten Strahlen, Ring mit Pfeilen nach außen,
  Flammen auf dem Boden, Herzschlag, Spirale; gebacken in einen Temp-Ordner, nur die 15 neuen PNGs
  übernommen) in `item_art_icons.tres`. Akzentfarben (Regel 14): Sand, Bronze, Lachs, Karminrosa,
  Stahlblau (keine doppelt, Test).
- Tests neu: `tests/domain/runes/test_area_runes.gd` (13: je Rune und Stufe Dungeon und Arena aus
  den Configs nachgerechnet, Boden mit Element der Wechsel-Rune, Boden nie an Siegeln/Kristallen,
  kein Boden im Käfig, Untergrenze des Radius, Texte), `tests/config/runes/test_area_rune_effects.gd`
  (5), ein Test in `test_spell_rune_catalog.gd` (Werte der Tabelle) und einer in
  `test_projectile_runes.gd` (Zielsuche und Siegel); Anschluss-Tests in
  `test_player_spellcaster.gd` (Takte kommen zurück, Boden in Arena-Tiefe gezeigt),
  `test_boss_arena_conditions.gd` (Boden-Takte wie Brand-Takte, kein Zustand, verschwundenes Ziel)
  und `test_dungeon_world_start_spell.gd` (die Welt lässt den Boden brennen und zeigt ihn); Gegenprobe
  rot ohne die Aufrufe. Angepasste Zählungen (19 Runen):
  `test_rune_catalog.gd`, `test_item_art.gd`, `test_debug_item_giver.gd`,
  `test_rune_info_builder.gd`.
- **Reihenfolge Test/Code ehrlich:** Die Tests der Etappe sind zuerst geschrieben, der Code direkt
  danach, ohne Lauf dazwischen. Rot gesehen über eine Gegenprobe: Ohne Zug in der Arena, ohne
  Boden im Dungeon und ohne Untergrenze des Radius waren 4 von 13 Tests rot; die Zielsuche ohne die
  neue Prüfung 6 Fälle rot. Danach wieder grün.
- `check.ps1`: 10104 Tests, 10098 grün, 4 Risky/Pending, rot nur die zwei bekannten Budget-Tests
  (`test_reference_builds.gd`); gdformat und gdlint sauber. Der Logik-Commit allein läuft nicht
  (die Tests lesen die Runen aus dem `rune_catalog.tres` des folgenden Commits, Regel 7). Der volle
  Lauf war vor dem Nachtrag-Commit (Arena-Tiefe aus der Config, Anschluss-Tests); danach liefen die
  drei betroffenen Testdateien grün, gdformat und gdlint sauber.

**Bewusst anders als im PRD:**

- **Strudel im Boss-Kampf zieht niemanden:** In der Arena bewegt kein Code Bosse oder Diener von
  außen (Boss, Seelen, Schildträger, Anker, Siegel haben eigene Bahnen). Stattdessen zählt jedes
  Ziel für den Schaden des Pulses um den Zug näher an der Mitte (Boss 100 px vom Rand: mit Stufe 3
  wie 40 px). Erreichen tut der Puls dadurch niemanden zusätzlich. Im Dungeon wirkt der Zug erst
  nach dem Treffer (der nächste Puls trifft den Gegner näher an der Mitte), in der Arena schon beim
  selben Puls.
- **Radius-Preise stehen im Effekt** (Sammellinse, Pulsieren), weil die Rune nur Schadens- und
  Abklingzeit-Preise kennt. Blutpakt und Runengeflecht erlassen sie also nicht – wie die Preise im
  Effekt aus Etappe 7. Die Preise von Ausdehnung (Schaden) und Strudel (Abklingzeit) sind
  Runen-Preise (Regel aus Etappe 7: an keine Bedingung gebunden) und werden erlassen.
- **Optik** von Verweilen und Strudel (glühender Boden, eingezogene Partikel) kommt in Etappe 10;
  hier zeigt der vorhandene `EmberPuddlesView` den Boden als verblassende orange Scheibe, damit der
  Schaden nicht unsichtbar ist. Der Zug ist im Dungeon an den Gegnern selbst zu sehen.

**Von Claude Code entschieden (bitte prüfen):**

- **Boden-Schaden = 20 % des Schadens in der Mitte je Sekunde** (der Wurf des Pulses mit Krit), auch
  für Gegner, die der Puls nur am Rand traf. Er liegt da, wo der Puls war (unter der Figur), nicht
  bei den Gegnern.
- **Höchstens 4 Böden zugleich** (`max_puddles`): Wer stehen bleibt, stapelt die Böden. Ohne
  Grenze wären mit Stufe 3 (4 s) und Pulsieren 3 (605 ms) sechs bis sieben Böden übereinander
  (≈ 130 % des Mitte-Schadens je Sekunde). Mit 4 sind es höchstens 80 % je Sekunde; ohne Pulsieren
  bei 1100 ms: Stufe 1 ≈ 2 Böden (40 %/s), Stufe 3 ≈ 3,6 (≈ 73 %/s). Der Pulsschlag selbst macht in
  der Mitte ≈ 91 %/s – Verweilen 3 fast verdoppelt den Schaden an stehenden Gruppen, ohne Preis
  (PRD: „–“). Balancing-Kandidat.
- **Boden-Takte** tragen `is_burn` (keine Treffer: kein Blinkfeuer, keine Seelenernte-Stapel im
  Boss-Kampf, kein Zustand), aber das Element des Zaubers (mit Frostwechsel ein Frost-Boden) und im
  Dungeon den Elementfaktor (wie Feuerpfützen). Kills durch den Boden gehören dem Pulsschlag
  (Glutsprung). **Ausnahme im Dungeon:** `ArtworkActives.on_hits` (Aschenwirbel) prüft nur die
  Quelle, nicht `is_burn` – ein Takt startet den Aschenwirbel wie ein Treffer, genau wie die Takte
  der Glutsamen-Pfützen des Feuerballs schon bisher. Nicht geändert (bestehendes Verhalten, der
  Wirbel hat seine Wartezeit); für Etappe 9 merken: Blutmagie und Lebensquell „je Treffer“ dürfen
  `is_burn`-Takte nicht mitzählen.
- **Boss-Kampf:** Der Boden trifft nie Käfigwand, Siegel oder Kristalle; ein Puls im Käfig legt
  keinen Boden (durch die Wand brennt nichts). Lebensraub der Takte: Anteil 0,1 wie Glutsamen.
- **Verweilen doppelt:** Es gilt der längste Boden. **Strudel doppelt:** Die Züge addieren sich.
  **Sammellinse/Pulsieren mehrfach:** Radius-Abzüge addieren sich bis zur Grenze −60 %.
- **Tag Fläche statt „Fläche oder Aura“:** `required_tags` verlangt alle Bits; ein Aura-Zauber ohne
  Fläche gibt es noch nicht. Kommt einer (PRD 5), muss die Passt-Regel erweitert werden.
- Die Arena zeichnet den Boden in der Tiefe `FirePuddleParams.arena_z_index` (0, neu; der Boden der
  Arena liegt auch auf 0, der Zaubernde steht im Baum danach). Er liegt damit halbdurchsichtig auch
  über der Figur, die im Baum vor dem Zaubernden steht. **Im laufenden Spiel nicht angesehen.**
- **Bildzeit nicht neu gemessen:** Die Ersatzlast aus Etappe 6 (ein Puls alle 300 ms, +1,0 %) ist
  öfter als Pulsieren 3 ohne weitere Abklingzeit-Verringerung (605 ms) und fast so oft wie die
  Grenze (25 % von 1100 ms = 275 ms). Eine Welle lebt 300 ms (Ausdehnen) plus 900 ms Brandspur, bei
  275 ms also bis zu 4–5 zugleich; der Pool hat `max_waves` 4 und nimmt dann die älteste wieder
  (nicht angehoben). Der Boden von Verweilen sind höchstens 4 gezeichnete Kreise.

**Simulationswerte:** unverändert (keine Referenzfigur trägt die neuen Runen, Faktoren 1,0; die
Simulation würfelt keine Runen).

**Prüfpunkte im Spiel:**

1. Dev-Panel → Item-Geber: „Sammellinse“, „Ausdehnung“, „Verweilen“, „Pulsieren“, „Strudel“ je
   Stufe; Bilder im Lager (Linse, Ring mit Pfeilen, Flammen, Herzschlag, Spirale) in eigener Farbe.
   Im Runen-Fenster passen sie nur zum Pulsschlag; mit Feuerball/Kettenblitz abgeblendet. Tooltip
   je Stufe, z. B. „+25 % Schaden, −25 % AOE-Radius“.
2. Dungeon mit Pulsschlag: Sammellinse → kleinerer Ring, größere Zahlen; Ausdehnung → größerer Ring
   (Fähigkeitenliste nennt den Radius), kleinere Zahlen; Pulsieren → pulst sichtbar öfter, kleiner.
3. Dungeon mit Verweilen: Nach jedem Puls bleibt eine orange Scheibe 2–4 s liegen und verblasst;
   Gegner darin bekommen kleine gesammelte Brandzahlen. Stehen bleiben stapelt bis zu 4 Scheiben.
4. Dungeon mit Strudel: Gegner rücken nach jedem Puls zur Figur (Bosse und feste Gegner nicht);
   die Abklingzeit ist etwas länger.
5. Boss-Kampf mit Pulsschlag + Verweilen: Boden unter der Figur, der Boss nimmt Brandzahlen, solange
   er hineinragt; Archivar: keine Takte an Siegeln/Kristallen; Deathknight-Käfig: kein Boden.
   Bitte schauen, ob der Boden über der Figur stört.
6. Boss-Kampf mit Strudel: höhere Zahlen am Boss, wenn er am Rand des Rings steht.
7. Archivar mit Feuerball + Zielsuche: Direkt auf ein Siegel/einen Kristall zielen → der Feuerball
   fliegt geradeaus dorthin, nicht zum Boss.

**Risiken / offen für die nächsten Etappen:** Verweilen ist stark (siehe oben); Beute-Pool und
Händler (Etappe 9, dort auch Blutmagie/Lebensquell: Preis im Effekt oder in der Rune); Optik von
Verweilen/Strudel und Regeln-Fenster-Abschnitte (Etappe 10). Lebensquell soll nur zu „Fläche und
Aura“ passen – mit `required_tags` geht nur Fläche (siehe oben).

### Etappe 9: Tausch-Runen, Händler, Beute-Pool (03.12.2026)

**Fertig:**

- **Fünf Tausch-Runen** im `rune_catalog.tres`, je drei Stufen, Stärke-Faktor 1,0 (zählen nicht zur
  Spielerstärke), Effekte in `src/config/runes/` (je `validate()`, `describe_strength`):
  - **Blutmagie** (`blood_magic`, `LifeScalingDamageEffect`, passt zu allen): 2 / 3 / 4 % des
    maximalen Lebens zählen als Angriffsschaden, der eigene Angriffsschaden zählt −40 %.
  - **Sturmschritt** (`storm_step`, `SpeedScalingDamageEffect`, alle): +1 / +1,5 / +2 % Schaden je
    10 Bewegungstempo über dem Grundwert (`CharacterConfig.move_speed`, 400; anteilig, darunter
    nichts), ein Wurf im Stillstand −20 %.
  - **Kalte Präzision** (`cold_precision`, `NoCritEffect`, alle): +20 / +30 / +40 % Schaden, Krit-Chance 0,
    auch Blinkfeuer macht den Zauber nicht kritisch.
  - **Alles auf Krit** (`all_on_crit`, `CritOnlyEffect`, alle): +40 / +60 / +80 Punkte Krit-Schaden,
    Treffer ohne Krit −30 %.
  - **Lebensquell** (`life_spring`, `RegenScalingDamageEffect`, Tag Fläche): 100 / 150 / 200 % der
    Regeneration je Sekunde zählen als Angriffsschaden, die Regeneration heilt nur halb (Dungeon und
    Boss-Kampf).
  - Passende Runen je Zauber jetzt wie im PRD: Feuerball 15, Kettenblitz 11, Pulsschlag 14 (Test).
- **`TradeShape`** (`src/domain/combat/`) hängt wie `ChainShape`/`AreaShape` an
  `AbilityEffectTally`, `EffectiveAbilityStats` (in `with_damage_factor` mitkopiert) und
  `BossFireballBoost`. Leben und Regeneration kommen **zum Angriffsschaden dazu, bevor der Zauber
  rechnet** (Dungeon: `AbilityStats.compute`, Arena: `PlayerSpellcaster.refresh_stats` über
  `TradeShape.apply_to_combat_stats` aus den Endwerten). So nimmt jeder Treffer den Anteil mit
  seinem eigenen Schadensfaktor mit (Sprung 75 %, Rand des Pulses, zusätzliches Geschoss; PRD 4.3),
  ohne Sonderfall je Zauber. „Ohne Krit −30 %“ steckt als Faktor im Schaden und als Ausgleich im
  Krit-Schaden ((Krit-Schaden + Zuschlag) / 0,7): Jede Stelle, die würfelt, rechnet damit richtig.
  Sturmschritt ist ein Faktor aus dem Tempo; den Stillstand erkennen die Zaubernden selbst
  (`DungeonSpellcaster.cast`, `PlayerSpellcaster.advance`: Position wie im vorigen Bild).
- Blinkfeuer an drei Stellen gesperrt mit Kalter Präzision (`InstantStartSpell`, `FireballVolley`,
  `BossFireballBoost.apply_to_stats`). `AbilityCharacterStats.move_speed_baseline` neu (aus der
  `CharacterConfig`, in `with_run_bonuses` mitkopiert).
- Regeneration halb: je **eine geänderte Zeile** in `dungeon_world.gd` (960 Zeilen) und
  `boss_arena.gd` (961), über `get_regen_heal_factor()` der Zaubernden. Beide Dateien nicht länger.
- **Beute-Pool:** alle 15 neuen Runen der Etappen 7–9 mit Gewicht 0,6 (die neun älteren 1,0);
  Chancen ×1,4: Silber-Truhe 21 % (vorher 15), Gold-Truhe 70 % (50), Boss-Sieg 35 % (25).
- **Händler:** Verzweigung, Ausdehnung, Blutmagie auf Stufe 1 je 120 Gold (PRD), dazu die
  Fertigkeits-Runen Kettenblitz und Pulsschlag je 300 Gold (höchstens 1 in Taschen/Lager), **erst
  nach dem ersten Sieg über ihren Boss** (`ShopPurchase.find_locking_boss` liest
  `SkillRuneDef.first_victory_boss_id` und `highest_cleared_tier` wie `SkillRuneGrant`; neuer
  Fehlercode `SHOP_OFFER_LOCKED`, Knopf „Erst nach Sieg gegen Warlock“). Kein neues Feld in
  `ShopOfferDef`, kein Spielstand-Feld.
- Regeln-Fenster (Runen-Seite, „Woher Runen kommen“): die Händler-Zeile nennt die neuen Waren; die
  Chancen kommen schon aus der Config.
- Texte der Stärke in `UpgradeStrengthTexts` (z. B. „+4 % Leben als Schaden, −40 %
  Angriffsschaden“, „+1,5 % je 10 Tempo über Basis, im Stand −20 %“, „+20 % Schaden, keine Krits“).
- Bilder der 15 Runen-Items (Glyphen Blutstropfen, Pfeil mit Tempo-Strichen, Fadenkreuz, Stern,
  Quelle; gebacken in einen Temp-Ordner, nur die 15 neuen PNGs übernommen). Akzentfarben (Regel 14):
  Blutrot, Himmelscyan, Lavendel, Gold, Frühlingsgrün.
- Tests neu: `tests/domain/runes/test_trade_runes.gd` (11: je Rune und Stufe Dungeon und Arena aus der
  Config nachgerechnet, Blutmagie mit den Endwerten, Stillstand, Krit nach Blink gesperrt, die vordere
  Krit-Rune wirkt in beiden Reihenfolgen, Lebensquell mit dem Feuerball ohne Preis, ein Takt des
  Bodens bekommt nur seinen Anteil, Texte, Prüfungen); in `test_player_spellcaster.gd` (Endwerte,
  Stand/Bewegung, Heilfaktor), `test_shop_purchase.gd` (2), `test_rune_catalog.gd` (Gewichte);
  angepasst `test_rune_drop.gd` (Chancen, 24 Runen nach Gewicht, Feuerball-Anteil),
  `test_rune_info_builder.gd`, `test_item_art.gd`, `test_debug_item_giver.gd`,
  `test_shop_panel_layout.gd` (Gruppe Fähigkeiten 10 Karten).
- **Reihenfolge Test/Code ehrlich:** Tests und Code in einem Zug geschrieben; rot gesehen über eine
  Gegenprobe (ohne `TradeShape` in `AbilityStats.compute` und `PlayerSpellcaster.refresh_stats`:
  6 von 11 bzw. 1 von 17 Tests rot), danach wieder grün.
- `check.ps1`: 10121 Tests, 10115 grün, 4 Risky/Pending, rot nur die zwei bekannten Budget-Tests
  (`test_reference_builds.gd`); gdformat und gdlint sauber. Im ersten Lauf waren vier ältere Tests
  rot, die die alten Chancen, das alte Händler-Angebot und „fällt noch nicht“ festschrieben
  (`test_game_state_rune_sources`, `test_spell_rune_catalog`, `test_shop_config`,
  `test_boss_loot_info_builder`); angepasst. Der Logik-Commit allein läuft nicht (die Tests lesen
  die Runen, Gewichte und Waren aus den `.tres` des folgenden Commits, Regel 7).

**Bewusst anders als im PRD:**

- **Preise im Effekt, nicht in der Rune:** Alle fünf Preise stehen im Effekt (Blutmagie trifft nur den
  Anteil aus dem Angriffsschaden, Sturmschritt nur den Stillstand, Alles auf Krit nur Treffer ohne
  Krit, Lebensquell die Heilung). Blutpakt und Runengeflecht erlassen sie also nicht (Regel aus
  Etappe 7).
- **Lebensquell passt nur zu Fläche**, nicht „Fläche oder Aura“: Es gibt noch keinen Aura-Zauber im
  Stab (der Pulsschlag hat die Tags Fläche + Feuer). Die Passt-Regel um „eines von mehreren Tags“ zu
  erweitern (vier Text-Stellen plus `SpellFit`) lohnt erst mit einem Aura-Zauber (PRD 5).
- **„Je Treffer“ als Anteil am Angriffsschaden:** Das PRD sagt „jeder Treffer macht zusätzlich x %
  deines Lebens als Schaden, mal dem Schadensfaktor des Treffers“. Umgesetzt als Anteil am
  Angriffsschaden vor allen Faktoren: Damit wirken auch Schadens-Zuschläge (Karten, Runen) und Krit
  auf den Anteil, und Takte (Brand, liegender Boden) bekommen nur ihren Anteil am Treffer, nie einen
  festen Betrag je Takt (Test).

**Von Claude Code entschieden (bitte prüfen):**

- **Kalte Präzision sperrt auch Blinkfeuer** (PRD: „kann nicht kritisch treffen“). **Ausnahme:** Das
  Kunstwerk „Letzter Funke“ macht weiterhin jeden Treffer kritisch (es wirkt auf alle Fähigkeiten,
  nicht nur auf den Zauber); ebenso rechnet es im Dungeon mit dem Krit-Schaden der Endwerte, nicht mit
  dem von Alles auf Krit.
- **Krit-Anzeige mit Alles auf Krit:** Schaden je Treffer in Fähigkeitenliste und Schadenszeile ist
  der Schaden ohne Krit (−30 %), der Krit-Schaden ist relativ dazu angezeigt (z. B. 343 % statt
  240 %). Rechnerisch richtig, sieht aber ungewohnt aus – Etappe 10 kann es schöner zeigen.
- **Stapel:** Blutmagie, Sturmschritt, Lebensquell doppelt zählen einmal (größter Wert); zwei Alles
  auf Krit addieren ihren Zuschlag (Abzug einmal), zwei Kalte Präzision ihren Schaden.
- **Stillstand** = die Figur hat sich seit dem vorigen Bild nicht bewegt (auch: gegen die Wand
  gelaufen). Gilt für den Wurf (Zeitpunkt des Wurfbefehls im Dungeon, der Freigabe im Boss-Kampf).
- **Beute-Gewichte und Chancen:** 15 neue Runen mit Gewicht 1 hätten jede alte Rune von 1/9 auf 1/24
  gedrückt und den passenden Anteil eines Feuerball-Spielers von 100 % auf 62 %. Mit Gewicht 0,6 und
  Chancen ×1,4 findet ein Feuerball-Spieler genauso oft eine passende Rune wie vorher (Gold-Truhe:
  0,7 × 12,6/18 ≈ 0,49 statt 0,50, Test), jede ältere Rune fällt 30 % seltener (dafür 6 neue
  passende). Kettenblitz-Spieler: 46 % der Runen passen, Pulsschlag: 56 %. Mehr Runen gesamt
  (+40 %) helfen beim Verschmelzen (3 gleiche), das bei 24 Sorten länger dauert.
- **Fertigkeits-Runen beim Händler 300 Gold**, höchstens 1 im Lager/den Taschen (eine im Stab zählt
  nicht mit – wer zwei Stäbe mit Kettenblitz will, kann eine zweite kaufen). Vor dem ersten Sieg ist
  die Karte zu sehen, der Knopf gesperrt mit dem Boss im Text (Neugier statt Versteckspiel).
- Händler-Gruppe „Fähigkeiten“ hat jetzt 10 Karten (3 je Reihe, 4 Reihen); die Breite bei 130 % UI
  deckt der vorhandene Layout-Test ab (höchstens 3 Karten breit), **nicht im Spiel angesehen**.

**Simulationswerte:** unverändert (keine Referenzfigur trägt die neuen Runen, Faktoren 1,0; die
Simulation würfelt keine Runen und kennt die Tausch-Runen nicht).

**Prüfpunkte im Spiel:**

1. Shop → Kaufen → Gruppe „Fähigkeiten“: Verzweigung, Ausdehnung, Blutmagie (je 120 Gold), dazu
   Kettenblitz und Pulsschlag (300 Gold); ohne Warlock-Sieg zeigt der Knopf „Erst nach Sieg gegen
   Warlock“, mit Sieg ist er kaufbar (nur wenn die Rune nicht schon in Tasche/Lager liegt). Bitte bei
   130 % UI-Größe schauen, ob die Gruppe gut aussieht.
2. Dev-Panel → Item-Geber: „Blutmagie“, „Sturmschritt“, „Kalte Präzision“, „Alles auf Krit“,
   „Lebensquell“ je Stufe; Bilder (Tropfen, Pfeil, Fadenkreuz, Stern, Quelle) in eigener Farbe.
   Lebensquell ist mit Feuerball/Kettenblitz abgeblendet.
3. Dungeon mit Blutmagie: mit viel Leben (Ausrüstung) größere Zahlen; mit Sturmschritt: Zahlen im
   Laufen größer als im Stehen; mit Kalter Präzision: nie gelbe Krit-Zahlen, auch nach dem Blink; mit
   Alles auf Krit: kleine normale, sehr große Krit-Zahlen; beide Krit-Runen im Stab → die vordere wirkt.
4. Pulsschlag mit Lebensquell: Leben füllt sich sichtbar langsamer (Regeneration halb).
5. Boss-Kampf: dieselben Runen; Sturmschritt im Stehen schießen → kleinere Zahlen.
6. Silber-/Gold-Truhen: es fallen öfter Runen, auch die neuen.

**Risiken / offen für Etappe 10:** Regeln-Fenster und Enzyklopädie zu den Runen (Abschnitte „was wirkt
womit“, Begriffe), Optik der Runen, CHANGELOG-Zusammenfassung; Anzeige des Krit-Schadens mit Alles auf
Krit; die Seite „Elemente und Zustände“ sagt noch „alles ist Feuer“ (Etappe 10). Blutmagie ist mit viel
Leben sehr stark (4 % von 2000 Leben = 80 Angriffsschaden) – Balancing-Kandidat, sobald die Stärke-Faktoren
gemessen werden.

**Nachtrag nach der Prüfung (04.12.2026):**

- **Fehler behoben:** Lebensquell im Stab halbierte die Regeneration im Dungeon nicht –
  `DungeonSpellcaster.get_regen_heal_factor` las nur die Effekte des Laufs, die Runen im Stab kommen
  aber über `GameState.get_mastery_effects` (wie in `compute_stats`). Der neue Test war vorher rot.
- **Anschluss-Tests** neu, je mit Gegenprobe (Zeile entfernt → Test rot): Regeneration halb in
  `dungeon_world.gd` und `boss_arena.gd`, Stillstand in `DungeonSpellcaster.cast` (erster Wurf zählt
  als Bewegung, zweiter am selben Ort als Stillstand, dritter nach einem Schritt wieder voll),
  Blinkfeuer gesperrt in `FireballVolley`, `trade_shape` in `with_damage_factor`.
- **Kunstwerke im Boss-Kampf** (Glutorbit, Rachefeuer, Phönixfeder) rechnen mit dem Schaden des
  Zaubernden, jetzt also mit den Tausch-Runen (Blutmagie mehr, Alles auf Krit −30 %, sie würfeln
  keinen Krit). Im Dungeon rechneten sie schon immer mit dem Schaden des Zaubers; beide Kämpfe sind
  damit gleich. Funkenseelen nehmen Schaden und Krit-Werte des Zaubers zusammen: passt.
- Händler bei Standardgröße (1920×1080) per `tools/screenshot.gd` angesehen: Gruppe Fähigkeiten mit
  3 Karten je Reihe, sauber. **Nicht angesehen:** 130 % UI-Größe und der gesperrte Knopf der
  Fertigkeits-Runen (unter dem Bildrand).
- **Nicht geprüft:** ob es einen Moment gibt, in dem der erste Sieg gezählt, die Fertigkeits-Rune
  aber noch nicht geschenkt ist; dort ließe sie sich für 300 Gold kaufen (`owned_limit` zählt nur
  Taschen und Lager).
- Der volle `check.ps1` lief vor diesem Nachtrag; danach nur die betroffenen Testdateien
  (`test_dungeon_world_start_spell` 8, `test_player_spellcaster` 18, `test_fireball_volley` 7, alle
  grün), gdformat und gdlint sauber.

### Etappe 10: Optik der Runen, Regeln-Fenster, Enzyklopädie, Dev-Werkzeuge, Abschluss (03.12.2026)

**Fertig:**

- **Optik der Runen** (nur Darstellung, Werte in Configs, Regel 8): Abpraller – Funke aus 7 Strichen
  und kurzes Aufblitzen am Abprallpunkt (240 ms); Zielsuche – gebogener, spitz auslaufender Schweif
  aus höchstens 18 Punkten (`ProjectileCourseLook` in `FireballSpriteConfig.course_look`,
  `ProjectileCourseMarks` am `FireballProjectile`, also Dungeon und Arena, Farben vom Geschoss und
  damit auch in Frost/Blitz); Strudel – 16 Glutstriche wirbeln 420 ms vom Rand zur Mitte
  (`PulseLook`, Gruppe „Strudel“, `PulseWaveEffect`; `show_strike` bekommt `pull_px`); Verweilen –
  der Boden glüht und pulsiert (`FirePuddleParams.glow_*`, nur die drei Stufen von Verweilen,
  Glutsamen unverändert mit `glow_alpha` 0). „Blitzen verringern“ dämpft das Aufblitzen (Faktor 0,3).
- **Arena:** Der Boden von Verweilen hängt jetzt in der Welt direkt über dem Boden-Bild, unter Übungsziel,
  Boss und Figur (`PlayerSpellcaster._put_ground_below_bodies`, Test).
- **Regeln-Fenster / Enzyklopädie, Seite „Runen“:** je Fertigkeits-Rune ein eigener Abschnitt in ihrer
  Akzentfarbe: Art, Beschreibung, „Im Dungeon: …“, „Im Boss-Kampf: …“ (Texte mit Platzhaltern in
  `SkillRuneDef.dungeon_text`/`boss_text`, Zahlen aus den Zauber-Configs), Tags und Zahl der
  passenden Unterstützungs-Runen (Feuerball 15, Kettenblitz 11, Pulsschlag 14). Abschnitt „Was wirkt
  mit welchem Zauber“ (10 Zeilen in `RuneUiConfig.info_fit_lines`). Begriffe Start-Zauber, Kette,
  Sprung, Tausch-Rune als `StatTermDef`.
- **„Alles ist Feuer“ korrigiert:** Einleitung der Elemente-Seite und Begriff „Element“; Frost- und
  Blitzwechsel sagen „statt ihres eigenen Elements“ (nicht mehr „statt Feuer“).
- **Enzyklopädie:** `FoundItems.get_hidden_rune_names` verbirgt auch Fertigkeits-Runen (Kettenblitz,
  Pulsschlag), bis sie gefunden oder gesockelt sind; der Feuerball nie.
- **„Wirkt nicht mit …“:** Kunstwerke Zwillingsfeuer, Glutkern, Spiegelbild (`ArtworkEffectDef.needs_projectile`,
  `SpellFit.describe_artwork_limit`, Infokasten und Regeln-Fenster); Relikte Zwillingsdocht und
  Spiegelscherbe über das vorhandene `requires_ability` → „Benötigt: Feuerball“.
- **Händler-Lücke geschlossen:** Eine geschuldete Fertigkeits-Rune (Sieg gezählt, Lager voll) ist
  gesperrt mit „Kommt geschenkt, sobald Platz ist.“ (`ShopPurchase`, `SkillRuneGrant.find_owed`).
  Die Lücke bestand wirklich: Platz freiräumen → Rune für 300 Gold kaufbar, danach zusätzlich geschenkt.
- **Dev:** Dev-Panel im Lauf hat „Start-Zauber wechseln“ (Auswahl aus den Fertigkeits-Runen, nur im
  Debug-Build; `DungeonSpellcaster.switch_start_spell`). Der Item-Geber bot alle 15 Runen und beide
  Fertigkeits-Runen schon (er liest den Runen-Katalog), keine Änderung nötig.
- `docs/sprites.md`: keine neuen Dateien in dieser Etappe (alles im Code gezeichnet), unverändert.
  `docs/asset-lizenzen.md`: Zählung in `assets/items/equipment/` war seit Etappe 7–9 veraltet, jetzt
  34 Ausrüstungsteile, 8 Stäbe, 72 Runenbilder (24 Runen × 3 Stufen).

**Bewusst anders als im PRD:**

- Die Optik ist im Code gezeichnet (Linien, Glow, Shader des Pulses), keine Partikel-Assets.
- Die Enzyklopädie maskiert Namen seitenweit (`InfoMask`): Solange der Kettenblitz nicht gefunden ist,
  steht „???“ auch in anderen Texten der Enzyklopädie, die ihn nennen (Spoiler-Schutz). Im
  Regeln-Fenster steht alles offen.

**Von Claude Code entschieden (bitte prüfen):**

- Relikte über `requires_ability` statt eines neuen Felds: zeigt „Benötigt: Feuerball“;
  `ActiveRelic.is_waiting` wird nirgends genutzt, das Spiel ändert sich also nicht.
- Sperrtext der geschuldeten Rune: „Kommt geschenkt, sobald Platz ist.“
- Werte der Optik (nach Bild eingestellt): Funke 7 Striche × 36 px, Blitz 26 px; Schweif 18 Punkte
  × 9 px, 11 px breit; Strudel 16 Striche, 4 px, 80° Drehung; Glühen des Bodens 0,35 Deckkraft, 1,5
  Pulse je Sekunde, ±35 %.
- „Start-Zauber wechseln“ behält Stab-Runen und Karten des Laufs; das Bild in der Fähigkeitenleiste
  kann veralten (nur Dev-Werkzeug).
- Rohe Tag-Namen (Projektil, Kette, Fläche) stehen in den Abschnitten wie auf den Runen.

**Ehrlich zur Reihenfolge:** Der Code entstand meist vor den Tests; die Tests liefen danach auf Anhieb
grün (außer den in dieser Etappe behobenen Testfehlern selbst). Die Händler-Lücke ist durch Nachlesen
belegt (`owned_limit` zählt nur Taschen und Lager, `find_owed` schenkt danach trotzdem); der Test kam
mit der Korrektur.

**Simulationswerte:** unverändert (nur Optik, Texte, Sperre beim Händler).

**Akzeptanzkriterien (PRD 10):**

1. Kettenblitz ohne Feuerball, Sprünge sichtbar, Arena-Zielen/Mehrfacheinschlag – per Test (Etappen 3–6)
   und im Bild (Etappe 6); hier nicht erneut angesehen.
2. Pulsschlag-Ring, Mitte stärker als Rand – per Test (Etappe 4/6), im Bild (Etappe 6).
3. Mindestens acht passende Unterstützungs-Runen je Zauber (15 / 11 / 14), Rest ausgegraut mit Grund –
   per Test (`test_rune_info_builder`, `test_spell_fit`).
4. Jede neue Rune wirkt im Dungeon und in der Arena – per Test (Etappen 7–9).
5. Feuerball wie vorher – per Test (`check.ps1`, alle alten Tests grün außer den 2 bekannten roten
   Budget-Tests in `test_reference_builds.gd`).
6. `dungeon_world.gd` 997 → 960 Zeilen, `boss_arena.gd` 982 → 961 (vor Etappe 1 gemessen) – erfüllt.
7. Stärke der Referenzfiguren unverändert – per Test (Faktoren 1,0, Gewichte 0).
8. Beide Zauber und alle Runen in Regeln-Fenster und Enzyklopädie, eigene Akzentfarbe – per Test
   (Abschnitte, Begriffe, `???`); das Regeln-Fenster selbst **nicht im Bild** angesehen.

**Bilder** (`C:\Users\gathe\AppData\Local\Temp\theendboss_screenshots\`):
`etappe10_runen_optik.png` (Verweilen-Boden, Strudel, Zielsuche-Schweif, Abpraller-Funke, Hilfsszene),
`etappe10_shop_130_lang.png` (Händler bei 130 %: Fertigkeits-Runen mit „Erst nach Sieg gegen
Warlock/Deathknight“, Knopf bricht beim Deathknight in zwei Zeilen, passt).

**Prüfpunkte im Spiel:**

1. Esc → Dungeon-Regeln → „Runen“: Abschnitte Feuerball, Kettenblitz, Pulsschlag (Farbe, Zahlen,
   Texte), „Was wirkt mit welchem Zauber“; „i“ bei Start-Zauber, Kette, Sprung, Tausch-Rune.
2. Enzyklopädie ohne gefundene Fertigkeits-Rune: Kettenblitz/Pulsschlag als „???“.
3. Dungeon mit Abpraller/Zielsuche: Funke am Rand, Schweif hinter dem Geschoss (auch mit Frostwechsel).
4. Pulsschlag mit Strudel: Striche wirbeln nach innen; mit Verweilen: Boden glüht und pulsiert.
5. Boss-Kampf mit Pulsschlag + Verweilen: Boden unter Figur und Boss.
6. Infokasten von Zwillingsfeuer/Glutkern/Spiegelbild und Relikt Zwillingsdocht/Spiegelscherbe.
7. Dev-Panel im Lauf: „Start-Zauber wechseln“ auf Kettenblitz/Pulsschlag und zurück.
8. Lager voll, Warlock zum ersten Mal besiegt → Händler-Knopf „Kommt geschenkt, sobald Platz ist.“

**Tests:** `check.ps1` 10143 Tests, 10136 grün, 3 rot, 4 Risky/Pending; rot die 2 bekannten Budget-Tests
in `test_reference_builds.gd` und `test_dungeon_info_artwork` (erwartete die neue Zeile „Wirkt nicht mit
Kettenblitz, Pulsschlag“ beim Zwillingsfeuer noch nicht). Test angepasst und einzeln grün (5/5);
`check.ps1` danach nicht erneut gelaufen (höchstens zweimal je Etappe), gdformat und gdlint sauber.

**Risiken / offen:** Krit-Anzeige mit „Alles auf Krit“ weiter relativ (Etappe 9); Glow und Funke nach
Bild eingestellt, im echten Gewimmel nicht gesehen; Bild im Regeln-Fenster nicht angesehen; **Boden
in der Arena unter der Figur nur per Test, nicht im Bild** (Prüfpunkt 5). Im Händler bei 130 % sind
die beiden Fertigkeits-Runen-Karten breiter als die übrigen und stehen in einer eigenen Reihe (Prüfpunkt).
Nach dem zweiten `check.ps1`: Farbe der Strudel-Striche als `PulseLook.vortex_core_blend` in die
Config verschoben (Regel 8), dazu ein Prüftest; nur `test_pulse_config` (6/6) und `test_pulse_fx`
(12/12) einzeln gelaufen.


## Barriere, Schwarzglut und Verderben (PRD_Barriere_Schwarzglut_Verderben, Build-Vielfalt Teil 3, ab 03.12.2026)

### Etappe 0: Schaden an der Figur, Relikt-Einzelstücke, Vorher-Messung (03.12.2026)

**Stand:** nur gelesen und gemessen, kein Code geändert.

**Jede Stelle, die der Figur Schaden macht** (geht alles durch `PlayerVitals.take_damage`?):

| Stelle | Weg | Vor dem Leben greift |
|---|---|---|
| Dungeon: Treffer der Gegner (Nahkampf, Pfeile, Strahl) | `DungeonWorld._damage_player` aus `HordeStep.damage_to_player` × `player_damage_taken_factor` → `take_damage` | Unverwundbarkeit, Funkenschild (`_behaviors.absorb_hit`); danach Phönixfeder/Phönixasche |
| Arena: Schaden aus dem Frame des Bosses (Kugeln, Wand, Strahlen, Ansturm, Griff, Nova, Ernte …) | `BossArena._damage_player` mal Faktor der Stufe → `take_damage` | `player_debug_invulnerable`, Funkenschild (`_defense.absorb_hit`); danach Phönixfeder |
| Arena: Kontaktschaden | `_apply_contact_damage` → `_damage_player` | nur verwundbar, danach 1 s Unverwundbarkeit |
| Arena: Boss-Mechaniken mit Anteil des Lebens | `MechanicHit.apply_to` → `take_damage(max_hp × Anteil)` | Unverwundbarkeit (außer `ignores_invulnerability`) |
| Arena: tödliche Mechanik und Schadens-Check der Wut | `MechanicHit.apply_to` → **`take_damage(vitals.hp)`** | ein tödlicher Treffer ignoriert Unverwundbarkeit |
| Arena: Aufgeben | `BossArena.forfeit` → **`take_damage(_vitals.hp)`** | – |
| Simulationen | `DungeonRunSimulation._damage_player`, `BossFightSimulation._damage_player` und `MechanicHit.apply_to` | wie im Spiel |

Sonst ändert nichts das Leben nach unten: `set_max_hp` begrenzt es nur, Blutpakt senkt das maximale
Leben (Prozent-Bonus), Blutmagie und Lebensquell rechnen Leben nur in Schaden um, Geisterbrand
mindert nur Heilung. **Ja, alles geht durch `take_damage`** – aber die zwei fett markierten Stellen
meinen „tot“ und rufen `take_damage(hp)`. Mit Barriere davor würde die Figur überleben; Etappe 1
gibt ihnen einen eigenen Weg an der Barriere vorbei.

Für später: Aderlass (Etappe 8, „die Barriere zahlt nicht“, nie tödlich) braucht einen Abzug nur vom
Leben, nicht `take_damage`.

**Muster der Relikt-Einzelstücke** (Vorlage für die verderbten Runen, Etappe 5):

- Item im Lager: `RelicItemDef` steht in keiner `.tres`, sondern entsteht aus dem Katalog
  (`RelicCatalog.get_item`); die Item-ID ist die ID des Relikts, die **Instanz-ID** des Rasters
  (`relic-N`) unterscheidet die Exemplare.
- Die Daten je Exemplar stehen in `RelicHoldings` (Instanz-ID → Würfe, geprägte Relikte je Item,
  wartende Funde `pending` bei vollem Lager, Zähler `next_relic_number`), unveränderlich, mit
  `from_dict`/`to_dict`, im `MetaProgressionState` statt in `SaveData` (die ist an der
  gdlint-Grenze). Prüfung bekannter IDs in `SaveContentCheck`, Aufräumen in
  `RelicSocketCleanup`/`MetaProgressionReset`, Zerlegen über `ItemSalvage`.
- Spielstand heute Schema 27; Etappe 5 zählt hoch.

**Enzyklopädie der Boni (PRD 7, „Etappe 0 entscheidet“):** `found_item_ids` wird nicht gegen den
Inhalt geprüft. Ein gefundener Bonus kommt dort als eigene Kennung hinein
(`corruption_bonus_<id>`), kein neues Feld; beide Resets leeren sie mit den übrigen Funden.
**Von Claude Code entschieden**, umgesetzt in Etappe 6/10.

**Vorher-Messung** (`godot --headless --path . -s res://tools/measure_ladder.gd -- 100 0`, nur die
Stärke-Tabelle, ohne Simulation): Zeile für Zeile gleich der Tabelle aus Etappe 0 von PRD 1 (Kein Gear
100 / EHP 100, Normales Gear 177 / 180, Viel gegrindet 218 / 180, Mittleres Gear 384 / 327,
Deathknight-Gear 558 / 306, Endgear 850 / 1378 mit Talenten / 555).

**Prüfpunkte im Spiel:** keine – nichts geändert.

### Etappe 1: Wert Barriere, BarrierConfig, PlayerVitals, Rahmen-Typ „Schutz“ (03.12.2026)

**Fertig:**

- Neuer Charakterwert `BARRIER` „Barriere“ (◈, Zahl wie das Leben, „Fängt Schaden vor dem Leben ab
  und lädt sich nach kurzer Zeit ohne Treffer wieder auf.“) am Ende von `Stats.StatKey`; Felder in
  `StatBlock`, `FinalStats`, `CharacterConfig` (Start 0, Untergrenze 0, ohne Obergrenze) und
  `DungeonStatWeights`. Charakter-Screen und Item-Anzeigen zählen ihn von selbst auf.
- `BarrierConfig` (`src/config/combat/barrier_config.tres`): `recharge_delay_ms` 4000,
  `recharge_per_s_percent` 25, mit `validate()`. Sie hängt an der `PlayerCombatConfig`
  (`barrier`), die Dungeon, Arena und die Simulations-Annahmen schon haben.
- `PlayerVitals`: `max_barrier`, `barrier`; `take_damage` trifft zuerst die Barriere, der Rest das
  Leben, und startet die Wartezeit neu (auch wenn die Barriere alles schluckt); `tick` lädt nach der
  Wartezeit 25 % der vollen Barriere je Sekunde (ein Frame über das Ende lädt nur den Rest, eine tote
  Figur lädt nicht). `heal`, Regeneration, Lebensraub füllen nur das Leben; Heilungsreduktion
  betrifft die Barriere nicht. Neu `take_lethal_damage` (Leben auf 0 an der Barriere vorbei) und
  `set_maximums(max_hp, max_barrier)`.
- `MechanicHit`: „Anteil des Lebens“ trifft zuerst die Barriere, tödliche Treffer und der
  Schadens-Check der Wut gehen über `take_lethal_damage`; ebenso `BossArena.forfeit`.
- Angeschlossen in Dungeon und Arena (`_refresh_stats`, Barriere aus den Endwerten bzw. den
  gewichteten Dungeon-Endwerten) und in beiden Simulationen. `dungeon_world.gd` 960 → 959,
  `boss_arena.gd` 961 → 960 Zeilen.
- Rahmen-Typ „Schutz“ in `frame_types.tres`: Barriere +5 je belegtem Bonusfeld (`flat_bonus_per_cell`,
  volle Fläche mal 1,1), Gewicht 10, `in_fixed_roll = false` (alte Rahmen behalten ihren Typ),
  Farbe Arkan-Cyan `#00f0ff`. Texte für Typen mit Zahl statt Prozent:
  `FrameTypeConfig.info_type_flat_number_format` („Barriere +5 je belegtes Feld“),
  `FrameUiConfig.tooltip_type_number_format`, `tooltip_in_frame_number_format` und
  `…_complete_format` („Keilrahmen (Schutz): Barriere +20“), gewählt über
  `FrameTypeDef.is_flat_number()`.
- Tests: `test_player_vitals_barrier.gd` (16: erst Barriere, dann Leben; Wartezeit; Aufladen aus der
  Config nachgerechnet; jeder Treffer setzt neu; Heilung/Regeneration/Lebensraub füllen nicht;
  Heilungsreduktion stört das Aufladen nicht; tödlich ignoriert sie; Anteil am Leben zählt nur das
  Leben; Maximum steigt ohne Auffüllen/sinkt), `test_barrier_config.gd`, `test_boss_arena_barrier.gd`
  (Endwert → Arena, Treffer, Aufladen über Frames der Arena, Aufgeben tötet durch die Barriere), `test_dungeon_world_barrier.gd` (Endwert →
  Dungeon, Treffer, Aufladen mit der echten Config), Erweiterungen in `test_mechanic_hit.gd`,
  `test_player_combat_config.gd`, `test_stats.gd`, `test_character_config.gd`, `test_stat_list.gd`,
  `test_frame_type_config.gd`, `test_frame_tooltip_lines.gd`, `test_frame_info_builder.gd` und
  `test_quality_info_box.gd` (16 Typen, Leben 7,4 % statt 8 %), `test_character_stats_frame_flat.gd`
  (Schutz → Endwerte → Dungeon-Gewichtung), `test_player_power_new_stats.gd` (Stärke und EHP mit
  500 Barriere unverändert).
- Volle Testsuite (`tools/check.ps1`): 10180 Tests, 10174 grün, 4 Risky/Pending, 2 rot (die bekannten in
  `test_reference_builds.gd`); gdformat und gdlint sauber.

**Bewusst anders als im PRD:**

- `BarrierConfig` hängt an der `PlayerCombatConfig`, nicht am `GameContent` (der steht bei 986 von
  1000 Zeilen); Dungeon, Arena und Simulationen erreichen sie so ohne neue Wege.
- `DungeonStatWeights.barrier` = 1, nicht 0: Das Gewicht dort bestimmt, wie viel vom Rahmen im
  Dungeon ankommt (wie bei Weite/Nachwirkung). Zur Spielerstärke zählt die Barriere trotzdem nicht:
  `PlayerPower` liest sie nicht (Test).
- Die Simulationen kennen die Barriere schon (gleicher Code wie im Spiel); die Referenzfiguren haben
  keine, ihre Zahlen ändern sich nicht.
- Die Akzentfarbe der Barriere selbst (Leiste, Hülle, „helles Arkanblau“) kommt mit der Optik in
  Etappe 2. Für den Rahmen-Typ ist **Cyan `#00f0ff` statt „helles Arkanblau“** gewählt, weil das
  Blau zwischen Eile (`#4cc9f0`), Fluss (`#4d88ff`) und Tempo (`#9fb0ff`) voll ist: Kein helleres Blau
  hält den Abstand über 0,2 zu allen 15 Typen (Test). Kontrast auf dem Griff rund 12 : 1, klar
  anders als Frost (blasses Türkis `#9ff3ea`). Der Skill `ui-ux-pro-max` hatte keine passende
  Palette (Treffer nur für Brett-/Arcade-Spiele); angewandt sind seine Regeln Kontrast über 4,5 : 1 und
  „nicht nur über Farbe“ (der Typ steht im Infokasten mit Namen).

**Von Claude Code entschieden:**

- **Schutz = +5 Barriere je belegtem Bonusfeld** (Keilrahmen mit 4 belegten Feldern 20, voll
  9 × 5 × 1,1 = 49,5). Rund ein halbes Grund-Leben bei voller großer Fläche, das sich alle paar
  Sekunden erneuert; bewusst spürbar, damit sich der Typ lohnt.
- **Neue Figur beginnt mit voller Barriere.** Steigt die volle Barriere später (neue Endwerte, z. B.
  Ausrüstung bei offener Arena umgesteckt), füllt das nichts auf – das macht das Aufladen; so lässt
  sich die Barriere nicht durch Umstecken sofort nachfüllen. Sinkt sie, wird die Barriere darauf
  begrenzt.
- **Was die Wartezeit nicht neu startet:** Treffer, die Unverwundbarkeit oder Funkenschild abfangen
  (sie erreichen `take_damage` nicht), und tödliche Treffer.
- **Hitzestau, Letzter Funke, Rachefeuer** hören weiter auf jeden Treffer und bekommen den Anteil des
  Lebens: Ein Treffer, den die Barriere ganz schluckt, setzt Hitzestau also zurück, löst aber keine
  Lebens-Schwelle aus. Die Schadenszahl im Dungeon zeigt den ganzen Treffer.
- **Phönixfeder/Phönixasche** füllen nur das Leben; die Barriere bleibt, wie sie ist (meist leer), und
  lädt nach der Wartezeit wieder auf.
- Beim Tod lädt die Barriere nicht.

**Erwartete Simulationswerte:** unverändert. `measure_ladder.gd -- 100 0` nachher Zeile für Zeile
gleich der Vorher-Messung (Etappe 0).

**Prüfpunkte im Spiel:**

- Charakter-Screen: neue Zeile „Barriere ◈ 0“ unter „Zustandsstärke“, Beschreibung im Tooltip.
- Juwelier, „i“ und Regeln-Fenster Seite „Rahmen“: „Schutz (7,4 %) – Barriere +5 je belegtes Feld“;
  die übrigen Chancen sind etwas kleiner (Leben 7,4 % statt 8 %).
- Vorhandene Rahmen behalten Typ und Griff-Farbe.
- Rahmen herstellen, bis „Schutz“ kommt (rund 7 %; kein Dev-Schalter): Griff cyan, Infokasten
  „Barriere +5 je belegtes Feld der Fläche“, ein Item darin „… (Schutz): Barriere +20“; im aktiven
  Raster steigt „Barriere“ im Charakter-Screen je belegtem Feld.
- **Im Kampf ist die Barriere noch unsichtbar** (Leiste und Hülle kommen in Etappe 2). Spürbar ist
  sie so: Mit Schutz-Rahmen sinkt das Leben bei den ersten Treffern nicht (Dungeon: Schadenszahl
  erscheint, Lebensleiste bleibt voll), nach 4 s ohne Treffer ist sie wieder da. Im Boss-Kampf eine
  tödliche Mechanik (z. B. Archivar) tötet trotz Barriere; Aufgeben im Pause-Menü beendet den Kampf
  wie bisher.

Nachtrag nach dem zweiten `check.ps1`: Höhere volle Barriere füllt nicht mehr auf (nur der erste
Aufruf), Test für das Aufladen im Boss-Kampf über echte Frames; nur `test_player_vitals_barrier`
(16/16), `test_boss_arena_barrier` (4/4), `test_dungeon_world_barrier` (3/3),
`test_boss_arena_stats_life` (25/25) und `test_mechanic_hit` (7/7) einzeln gelaufen.

### Etappe 2: Barriere-Optik – Leiste und Figur, im Dungeon und in der Arena (03.12.2026)

**Fertig:**

- `BarrierDisplay` (`src/domain/combat/`, ohne Node): liest je Bild Barriere, Maximum und Leben und
  sagt, was passiert ist: `HIT` (Barriere gesunken, nicht leer), `BROKEN` (auf 0 gesunken), sonst
  `NONE`; danach „baut sich auf“, bis sie wieder voll ist. Ein niedrigeres Maximum, das sie nur
  begrenzt, ist kein Treffer; eine tote Figur zeigt keine Barriere (ein tödlicher Treffer geht an
  ihr vorbei, sie zerspringt dabei nicht).
- `BarrierConfig` bekommt die Gruppe „Aussehen“: `accent_color` (Regel 14, `#00f0ff` wie der
  Rahmen-Typ „Schutz“) und `look` (`BarrierLook`, neue Sub-Resource mit `validate()`: Balken,
  Schimmer, Hülle, Welle, Brechen, alles mit `##`-Kommentar).
- **Balken über der Figur:** `PlayerHealthBar` (`player_health_bar.tscn`, erbt von `EntityHealthBar`)
  ersetzt in Dungeon und Arena die Lebensleiste der Figur. `follow(player, vitals)` setzt Lage, Leben,
  den `BarrierStrip` darüber (so breit wie die Leiste, 85 % ihrer Höhe, Füllung mit Rauten-Spitze,
  Symbol ◈ aus der Stat-Definition und eigene Zahl, aufgerundet) und die Hülle. Die Zahl steht nur,
  wo auch die Lebensleiste ihre Zahl zeigt (`HealthBarConfig.shows_value`: Arena ja, Dungeon nein).
- **Schimmer:** `barrier_shimmer.gdshader` (canvas_item): ein weiches Lichtband wandert alle 2,4 s über
  den Balken und hellt nur helle Pixel auf (Füllung, Zahl), den dunklen Hintergrund kaum. Mit
  „Animationen reduzieren“ Stärke 0.
- **HUD im Dungeon:** neuer Balken `BarrierBar` direkt über „HP“ („◈ Barriere: 16 / 20“,
  `DungeonUiConfig.barrier_format`), Füllung in der Akzentfarbe mit schräger Kante (StyleBox-Skew) und
  demselben Schimmer; ohne Barriere unsichtbar. Er hört auf das neue Signal
  `PlayerHealthBar.barrier_changed` (Verbindung in `dungeon_world.tscn`, keine Code-Zeile in der Welt),
  das nur bei geänderter gezeigter Zahl kommt. `LabeledProgressBar` kann dafür `show_fill` und
  `set_bar_material`.
- **Hülle:** `BarrierShell` als Kind der `PlayerCharacter` (Tiefe wie die Figur, im Dungeon und in der
  Arena): Ring (Radius 44) mit weichem Schein, Dicke und Deckkraft folgen dem Füllstand; additiv,
  zeichnet nur bei Änderung neu. Treffer: Welle läuft 300 ms nach außen. Brechen: 12 Scherben fliegen
  550 ms drehend nach außen, Lichtblitz in der Hülle (160 ms) und `PointLight2D` (vorgebaut, nur in
  diesen 160 ms an); mit „Blitzen verringern“ beides mal 0,3. Ton `BARRIER_BROKEN` (neu am Ende von
  `SoundEvent.Id`, Datei `shatter.wav` des Frost-Zerspringens, höher gestimmt 1,2–1,32). Wiederaufladen
  nach dem Brechen: Die Hülle steht nur unten bis zur Höhe des Füllstands, oben eine helle Kante.
- `dungeon_world.gd` 959 → 958, `boss_arena.gd` 960 → 959 Zeilen (je ein Aufruf
  `_player_health_bar.follow(_player, _vitals)` statt zwei Zeilen); keine neue öffentliche Funktion in
  `BossArena`.
- Tests: `test_barrier_display.gd` (9), `test_player_health_bar_barrier.gd` (12: Lage, Balken über der
  Leiste, Zahl nur wo die Leiste eine hat, Rauten-Spitze, Shader, Hülle folgt dem Füllstand, Welle,
  Scherben und Aufbauen von unten aus der Config nachgerechnet, Ende der Scherben, „Blitzen
  verringern“, Signal nur bei Änderung, Tod), `test_barrier_config.gd` (+5: Farbe = Schutz, Abstand zu
  Frost und Deathknight-Eisblau, `look` gültig/fehlt/ungültig), `test_dungeon_hud.gd` (+4, auch: Lichtband über die Breite nach dem Layout),
  `test_dungeon_world_barrier.gd` und `test_boss_arena_barrier.gd` (je +1: Balken, Hülle, HUD im
  echten Lauf), `test_audio_config.gd` (Ton hat eine Datei).
- Volle Testsuite (`tools/check.ps1`, Lauf nach dem Nachtrag): 10213 Tests, 10207 grün, 4 Risky/Pending, 2 rot (die bekannten in
  `test_reference_builds.gd`); gdformat und gdlint sauber. (Der erste Lauf hatte 3 rote Tests in
  `test_player_combat_config.gd`: eine neue `BarrierConfig` hat jetzt ein Standard-Aussehen statt `null`.)

**Bewusst anders als im PRD:**

- **Farbe:** Cyan `#00f0ff` (wie „Schutz“) statt „helles Arkanblau“ – Begründung in Etappe 1; so ist
  die Barriere überall dieselbe Farbe wie der Rahmen-Typ, der sie gibt. Test: Abstand über 0,2 zu
  Frost (`#9ff3ea`) und zum Deathknight-Eisblau (`#73d9cc`, Stab).
- **Balken „über dem Leben“** heißt hier: eigener Balken direkt darüber (nicht über die Lebensleiste
  gelegt). In der Arena ist die Leiste über der Figur die einzige Lebensleiste (kein HUD-Leben); im
  Dungeon steht die Zahl im HUD, über der Figur nur der Balken (wie die Lebensleiste dort ohne Zahl).
- **Keine Partikel** (`GPUParticles2D`) beim Brechen: die gezeichneten Scherben, der Lichtblitz und das
  Licht reichen als Höhepunkt und kosten fast nichts.
- Die Rauten-Kante im HUD ist eine schräge Kante (StyleBox-Skew 1,0 mit eckigen Ecken), über der Figur
  eine echte Spitze.

**Von Claude Code entschieden:**

- Ton beim Brechen ist das vorhandene Eis-Zerspringen, höher gestimmt (kein neues Asset). Lauter als
  die Treffer-Töne (−6 dB), höchstens einmal je 300 ms.
- Die Hülle liegt über dem Bild der Figur (sie „umhüllt“ sie), Radius 44 – sichtbar um den ganzen
  Zauberer, im Dungeon (weiter herausgezoomt) ein kleiner Ring.
- Welle nur bei Treffern, die Barriere übrig lassen; der Treffer, der sie bricht, zeigt nur Scherben.
- Kein Ton bei Welle oder Wiederaufladen (nur das Brechen ist ein Höhepunkt; der Treffer-Ton der Figur
  bleibt wie bisher).
- Werte zum Nachjustieren in `barrier_config.tres` → `look`: Höhe des Balkens, Hülle (Radius, Dicke,
  Deckkraft), Welle, Scherben (Zahl, Tempo, Größe, Breite, Streuung), Lichtblitz, Licht, Schimmer.

**Erwartete Simulationswerte:** unverändert (nur Optik).

**Bilder** (`C:\Users\gathe\AppData\Local\Temp\theendboss_screenshots\barriere_etappe2\`, mit `tools/screenshot.gd` und einer danach gelöschten Hilfsszene, die die
Barriere direkt setzt; alle mit dem eingecheckten Stand): `arena_full_1920x1080.png` (40/40, Lichtband
im Balken), `arena_partial_1280x720.png` (14/40 kurz nach dem Treffer: Welle), `arena_broken_1920x1080.png`
und `arena_broken_1280x720.png` (Scherben, Lichtblitz, Licht), `arena_rebuild_1920x1080.png` (16/40 von
unten), `dungeon_full_1920x1080.png`, `dungeon_partial_1280x720.png` (HUD 15/40 mit schräger Kante),
`dungeon_broken_1280x720.png`; dazu jeweils `*_crop.png` (Ausschnitt vergrößert). Selbst beurteilt: Zahl
im Balken ab 1280×720 lesbar (nach Anheben auf 85 % Höhe und Schrift 13), Hülle klar erkennbar, aber
nicht deckend; die Kante beim Aufbauen lief zuerst zu kräftig durch die Figur und ist jetzt dünner und
blasser; die Schräge im HUD war mit runden Ecken nicht zu sehen und hat jetzt eckige Ecken. Der Shader
läuft ohne Fehlermeldung (nur im Fenster-Modus prüfbar). `dungeon_full_1920x1080.png` und
`dungeon_broken_1280x720.png` stammen vom Stand vor dem Nachtrag (HUD noch mit runden Ecken).

**Prüfpunkte im Spiel** (Rahmen „Schutz“ ins aktive Raster, Charakter-Screen zeigt „Barriere“ > 0):

- **Boss-Kampf** (z. B. Warlock): über der Lebensleiste der Figur ein cyanfarbener Balken mit „◈ 20“,
  ein Lichtband wandert darüber; um den Zauberer ein leuchtender Ring.
- Einen Treffer nehmen: Balken kürzer, Ring dünner und blasser, eine Welle läuft nach außen; das Leben
  bleibt voll, solange die Barriere reicht.
- Mehrere Treffer, bis sie bricht: Ring zerspringt in Scherben mit Klirren und kurzem Aufleuchten.
  4 s ohne Treffer: Ring baut sich von unten nach oben wieder auf (helle Kante), Balken füllt sich.
- **Dungeon:** oben links über „HP“ der Balken „◈ Barriere: 20 / 20“, über der Figur der schmale
  Balken ohne Zahl, Ring um die Figur; Verhalten wie oben.
- Einstellungen: „Blitzen verringern“ an → Aufleuchten beim Brechen deutlich schwächer;
  „Animationen reduzieren“ an → kein wanderndes Licht im Balken (Kampf neu starten).
- Ohne Barriere: nichts davon sichtbar, HUD unverändert.
- Gefühl prüfen: Ist der Ring zu groß/zu kräftig? Die Scherben zu klein? (Werte in
  `barrier_config.tres` → `look`.)

### Etappe 3: Schwarzglut – Item, Quellen, Rune zerlegen (03.12.2026)

**Fertig:**

- Item `black_ember` „Schwarzglut“ (`src/config/items/black_ember.tres`, `StackableItemDef`, Stapel 99,
  Kurzname „Glut“, Beschreibung „Glut, die nicht wärmt, sondern frisst.“, Hintergrund Dunkelkarmesin
  `#400a12`) mit eigenem Bild `assets/items/black_ember.png` (24 × 24 px, dunkler Klumpen mit
  karmesinroten Glutrissen, selbst gezeichnet mit `tools/material_art/black_ember_icon.py`), Eintrag in
  `item_icon_config.tres` und `game_content.tres`. Kategorie Material: landet wie Erz und Runen im
  Lager bzw. in der Erz-Tasche.
- `BlackEmberConfig` (`src/config/runes/black_ember_config.tres`, an `RuneCatalog.black_ember`, mit
  `validate()`): Item-ID, Akzentfarbe Dunkelkarmesin `#8c1021` (Regel 14), Boss-Sieg (ab Stufe 3: 1,
  ab Stufe 4: 2, Boss ohne Stufen: 1), Elite 1 %, Schatz-Goblin 10 %, Zerlegen ab Stufe 3 → 1.
  `RuneContentCheck` prüft, dass die Item-ID ein Material ist.
- `BlackEmberDrop` (`src/domain/runes/`, Muster `RuneDrop`): `for_boss` ohne Zufall, `roll_elite` und
  `roll_goblin` verbrauchen je genau einen Zufallswert.
- **Boss-Sieg:** `BossRunBooking._roll_material` legt die Schwarzglut nach der Rune zum Material; sie
  steht im Ergebnis-Bildschirm bei der Beute und liegt sofort im Lager. Ohne Wurf, die Auswahl, das
  Material und die Rune bleiben, wie sie waren. Ein Boss ohne Stufen (`encounter.tiers == null`, der
  Archivar) gibt bei jedem Sieg 1.
- **Dungeon:** `DungeonRunLoot.drop_from` würfelt je erlegtem Elite und für den erlegten Schatz-Goblin
  mit eigenem Zufall (Seed des Laufs + 8; die übrigen Würfe verschieben sich nicht, Test). Die
  Schwarzglut fällt wie ein Drop ins Feld, blitzt als seltener Fund auf (Klang `RARE_DROP`,
  „Schwarzglut!“ in der Seltenheitsfarbe) und zählt nach dem Einsammeln zur Beute des Laufs (am Ende
  gebucht wie alles andere). `dungeon_world.gd` und `boss_arena.gd` unverändert (958/959 Zeilen).
- **Rune zerlegen:** `RuneDismantle.plan_dismantle` → `RuneDismantlePlan` (Besitz danach,
  Schwarzglut), `GameState.check_rune_dismantle`/`dismantle_rune` (übernimmt und speichert). Codes
  `RUNE_DISMANTLE_NOT_POSSIBLE`, `RUNE_DISMANTLE_LEVEL_TOO_LOW`, `RUNE_DISMANTLE_NO_SPACE`.
- Kein neues Spielstand-Feld: Schwarzglut ist ein gewöhnlicher Stapel im Besitz (Schema bleibt 27).
- Tests: `test_black_ember_config.gd` (7: echte .tres gültig und am Katalog, Startwerte, Item mit Bild,
  Farbe, ungültige Werte, Reihenfolge der Boss-Stufen, Katalog ohne Config), `test_black_ember_drop.gd`
  (6: Boss je Stufe 1–6 (0, 0, 1, 2, 2, 2), ohne Stufen, fester Seed für Elite und Goblin, genau ein Zufallswert je Wurf,
  Verteilung über 20 000 Würfe, ohne Config), `test_rune_dismantle.gd` (5: Stufe 3 → 1, Stufe 1/2,
  keine Unterstützungs-Rune im Besitz, kein Platz, letzte Rune eines Stapels macht Platz),
  `test_game_state_rune_dismantle.gd` (2), `test_dungeon_world_black_ember.gd` (5: Elite im Feld mit
  Aufblitzen und Beute, normaler Gegner nie, Chance 0, Goblin, übrige Drops unverschoben),
  `test_boss_victory_loot.gd` (+2: Warlock-Stufen 1–4, Archivar; zwei alte Tests rechnen die Schwarzglut eines
  Bosses ohne Stufen mit), `test_item_defs.gd` (Item in der Liste der Materialien),
  `test_game_content.gd` (81 Items), `test_item_icon_config.gd` (Eintrag `material-black-ember`),
  `test_debug_item_giver.gd` (neuer Knopf „+10 Schwarzglut“, der Rahmen-Knopf rückt einen Platz).
- Der Debug-Item-Geber hat von selbst einen Knopf „+10 Schwarzglut“ (er zeigt jedes Material).
- Volle Testsuite (`tools/check.ps1`, zweiter Lauf): 10240 Tests, 10229 grün, 4 Risky/Pending, 7 rot –
  die 2 bekannten in `test_reference_builds.gd` und 5, die nur Listen zählten (Items, Symbole, Knöpfe
  des Debug-Item-Gebers); diese danach angepasst und einzeln grün (`test_game_content` 70/70,
  `test_item_icon_config` 14/14, `test_debug_item_giver` 17/17, `test_item_defs` 16/16). gdformat und
  gdlint sauber.

**Bewusst anders als im PRD:**

- `BlackEmberConfig` statt `BlackEmberDropConfig`: Sie trägt auch Item-ID, Akzentfarbe und das
  Zerlegen, damit alles zur Schwarzglut an einer Stelle steht. Sie hängt am `RuneCatalog` (neben
  `drops`), nicht am `GameContent` (986 von 1000 Zeilen).
- **Zwei Schwarzglut schon ab Boss-Stufe 4 statt 5** (`boss_higher_from_tier = 4` in der .tres): Warlock,
  Deathknight und Seelenhirte haben heute nur 4 Stufen, „ab Stufe 5“ wäre nie erreichbar. So lohnt
  sich die höchste Stufe wie gedacht; kommen mehr Stufen dazu, lässt sich der Wert dort hochsetzen.
- Zwei zusätzliche Fehlercodes: `RUNE_DISMANTLE_NOT_POSSIBLE` (keine Unterstützungs-Rune im Besitz,
  auch Fertigkeits-Runen) und `RUNE_DISMANTLE_NO_SPACE` (Muster des Verschmelzens).
- Zerlegt wird eine Rune aus dem Besitz (Lager und Taschen, wie beim Verschmelzen), nie aus einem Stab.
  Verderbte Runen gibt es erst ab Etappe 5; deren Zerlegen kommt mit ihnen.
- Noch nicht im Spiel bedienbar: Das Zerlegen bekommt sein Fenster im Juwelier in Etappe 9; Regeln-Fenster,
  Enzyklopädie und die übrigen Dev-Werkzeuge kommen in Etappe 10.

**Von Claude Code entschieden:**

- **Chancen wie im PRD** (Elite 1 %, Goblin 10 %). Begründung mit der Messung unten: Aus Funden kommen
  0,13 bis 0,22 Runen je Lauf, eine Rune der Stufe 3 (9 Runen der Stufe 1) also etwa alle 40 bis 70
  Läufe (mit Händler-Runen zu 120 Gold schneller). Schwarzglut aus dem Dungeon kommt etwa alle 3 bis 11
  Läufe – das Verderben wartet also nicht auf die Glut, sondern auf die Rune. Dazu kommt der feste
  Boss-Sieg ab Stufe 3. Die Elite-Zahlen sind eher eine Untergrenze, weil die Figuren der Messung die
  meisten Läufe verlieren (ein geschaffter Lauf hat mehr Elites).
- Jeder Sieg zählt, auch wiederholte; der Archivar gibt bei jedem Sieg 1.
- Schwarzglut fällt in jedem Dungeon und auf jeder Stufe, auch ohne Truhen-Tabellen; ein Fund im Dungeon
  ist immer „selten“ (Aufblitzen, Klang).
- Zerlegen gibt keine Juwelier-EP und kostet nichts außer der Rune.
- Stapel 99 (wie Runen), Bild selbst gezeichnet (kein Asset mit offener Lizenz).

**Erwartungswerte** (`tools/measure_rune_supply.gd -- 10 200`, Krypta, Elites je Lauf: Stufe 1 6,4,
Stufe 2 24,1, Stufe 3 11,1, Stufe 4 25,5):

| Quelle | Schwarzglut |
|---|---|
| Boss-Sieg Stufe 1–2 | 0 |
| Boss-Sieg Stufe 3 | 1 je Sieg |
| Boss-Sieg Stufe 4 (höchste) | 2 je Sieg |
| Archivar | 1 je Sieg |
| Elites im Dungeon | 0,06 bis 0,26 je Lauf (1 % × Elites) |
| Schatz-Goblin | rund 0,03 je Lauf (Krypta: erscheint in etwa 34 % der Läufe, dann 10 %) |
| Rune der Stufe 3 zerlegen | 1 (kostet 9 Runen der Stufe 1 und 4 Kupferbarren) |

Ein Dungeon-Lauf bringt also im Mittel 0,09 bis 0,29 (etwa alle 3 bis 11 Läufe eine), ein Boss-Sieg ab
Stufe 3 sicher 1 bis 2.

**Erwartete Simulationswerte:** unverändert (die Simulationen kennen keine Beute).

**Prüfpunkte im Spiel:**

- Einen Boss mit Stufen (Warlock, Deathknight, Seelenhirte) auf **Stufe 3** besiegen: Im
  Ergebnis-Bildschirm steht bei der Beute „Schwarzglut ×1“ (schwarzer Klumpen mit roten Rissen), auf
  **Stufe 4** ×2, auf Stufe 1–2 keine. Danach liegt sie im Lager (bzw. in der Erz-Tasche): Bild,
  dunkelroter Hintergrund, Kurzname „Glut“, im Infokasten „Glut, die nicht wärmt, sondern frisst.“
- **Archivar** besiegen: 1 Schwarzglut bei jedem Sieg.
- **Dungeon:** selten (1 % je Elite, 10 % beim erlegten Schatz-Goblin) fällt eine Schwarzglut: sie
  blitzt mit Klang auf, „Schwarzglut!“ steht darüber, nach dem Einsammeln steht sie in der Beuteliste
  am Ende. Gezielt prüfen lässt sich das nicht (Zufall).
- **Debug-Item-Geber** (Debug-Build): Knopf „+10 Schwarzglut“ legt 10 ins Lager – Bild, Stapel und
  Infokasten ansehen.
- **Zerlegen ist im Spiel noch nicht erreichbar** (Juwelier-Fenster in Etappe 9); nur die Logik und
  ihre Tests sind fertig.

Nachtrag nach dem zweiten `check.ps1`: Boss-Stufen geprüft (alle drei Bosse mit Stufen haben 4) – zwei
Schwarzglut jetzt ab Stufe 4; Begründung der Chancen mit der Messung statt mit dem Händler-freien
Weg; nur `test_black_ember_config` (7/7), `test_black_ember_drop` (6/6) und `test_boss_victory_loot`
(8/8) einzeln gelaufen. Nur der Archivar hat keine Stufen (geprüft: alle `BossEncounterConfig`), nur
`BossArena` ruft `book_victory_loot`.

### Etappe 4: Runenstufen 4 bis 6 – Config, Werte aller Runen, wirkende Stufe, Lehrmeister ohne Deckel, keine Geschoss-Grenze (04.12.2026)

**Fertig:**

- `RuneConfig`: `max_item_level` (4, höchste Stufe als Item, erst durch Überladen ab Etappe 6) und
  `max_effective_level` (6, höchste wirkende Stufe); `max_level` (3) bleibt die Grenze für
  Verschmelzen, Beute, Händler und die Items im Lager. `validate()` verlangt
  `max_level ≤ max_item_level ≤ max_effective_level`. `SupportRuneDef.validate` und der Katalog
  verlangen sechs Einträge in Wirkung, beiden Preis-Listen und den Faktoren der Spielerstärke.
- **Werte für Stufe 4 bis 6 aller 24 Unterstützungs-Runen** in `rune_catalog.tres` (Tabelle unten),
  Faktoren der Spielerstärke für Stufe 4 bis 6 = Stufe 3.
- **Wirkende Stufe mit Herleitung:** `RuneLevel` (Stufe des Items, Zuschläge, Summe ohne Deckel,
  wirkende Stufe, `is_capped()`) und `RuneLevelBonus` (Quelle, Stufen; heute nur
  `Source.STAFF_TRAIT` = Lehrmeister). `StaffLoadout.derive_level` baut sie; `get_effective_level`
  (Infokasten des Stabs, Runen-Fenster) und `StaffLoadout.build` gehen alle darüber.
  `LoadoutRune.level_derivation` trägt sie. Zuschläge stapeln frei, Deckel bei 6.
- **Lehrmeister ohne Deckel:** Eine Rune der Stufe 3 wirkt im Kupferstab des Lehrmeisters als Stufe 4.
  Text der Eigenschaft: „… wirken um 1 Stufe höher.“ (ohne „höchstens auf der höchsten Stufe“).
- **Grenze der Geschosszahl entfällt:** `UpgradeLimits.max_additional_projectiles` gestrichen (Feld,
  Prüfung, Kappung in `AbilityEffectTally.apply_limits`, Abbruch in
  `AbilityStats.build_projectile_plans`). Gilt überall: Runen, Karten, Stab der Resonanz,
  Kunstwerke. Die Grenzen für Abklingzeit (25 %), Schaden (10 %) und Fläche (40 %) bleiben (Test:
  Schnellfeuer 6 = 30 %, mit weiteren −20 % bei 25 % gehalten).
- **Leistung mit vielen Geschossen:** `ElementConfig.projectile_trail_limit` (24): Ab 24 Geschossen des
  Feuerballs in der Luft bekommen neue Geschosse keine Funkenspur und keine Element-Verzierung (Kern,
  Glühen und Bahn-Marken bleiben), im Dungeon und in der Arena (`ElementFireballLooks.is_simple_at`,
  `FireballProjectile.setup(..., is_simple)`, `FireballEffectView.create(..., with_trail)`). Die Zahl
  der Geschosse bleibt ungedeckelt. `tools/benchmark_condition_render.gd` hat dafür das Argument
  `hits` (Treffer gegen die ganze Horde) und misst die Zeit der Geschosse je Bild.
- `dungeon_world.gd` und `boss_arena.gd` unverändert.

**Werte für Stufe 4 bis 6** (Regel: jede Zahl setzt die Reihe mit dem Schritt von Stufe 2 auf 3 fort,
Wirkung und beide Preise; ein Schritt 0 hält den Wert):

| Rune | Stufe 3 | Stufe 4 | Stufe 5 | Stufe 6 |
|---|---|---|---|---|
| Mehrfachprojektile* | +4 (±20°, ±40°), −55 % Schaden | +6 (bis ±60°), −60 % | +8 (bis ±80°), −65 % | +10 (bis ±100°), −70 % |
| Durchbohren | +3 Gegner, −21 % | +4, −18 % | +5, −15 % | +6, −12 % |
| Feuerring* | +7 (8 Richtungen), −45 % | +11, −46 % | +15 (16 Richtungen), −47 % | +19, −48 % |
| Glutbersten | 90 px (50 %), −30 % | 105 px, −27 % | 120 px, −24 % | 135 px, −21 % |
| Schnelle Geschosse | +60 % Tempo, +20 % Schaden | +75 %, +26 % | +90 %, +32 % | **+100 %** (statt 105), +38 % |
| Schwere Glut | +60 %, +25 % Abklingzeit | +75 %, +30 % | +90 %, +35 % | +105 %, +40 % |
| Schnellfeuer | −40 % Abklingzeit, −16 % Schaden | −50 %, −22 % | −60 %, −28 % | −70 %, −34 % |
| Frost-/Blitzwechsel | +30 % Zustandsstärke | +45 % | +60 % | +75 % |
| Verzweigung | +3 Sprünge, −20 % | +4, −25 % | +5, −30 % | +6, −35 % |
| Gabelblitz | 2 Zweige, +25 % Abklingzeit | 3, +35 % | 4, +45 % | 5, +55 % |
| Überspannung | +15 % je Sprung (erster −30 %) | +20 % | +25 % | +30 % |
| Abpraller | 3 (−10 % je Abprall) | 4 | 5 | 6 |
| Zielsuche | 120°/s, −15 % Tempo | 150°/s, −10 % | 180°/s, −5 % | 210°/s, kein Preis |
| Sammellinse | +45 % Schaden, −25 % Radius | +55 % | +65 % | +75 % |
| Ausdehnung | +60 % Radius, −25 % Schaden | +75 %, −30 % | +90 %, −35 % | +105 %, −40 % |
| Verweilen | 4 s brennender Boden | 5 s | 6 s | 7 s |
| Pulsieren | −45 % Abklingzeit, −20 % Radius | −55 % | −65 % | −75 % |
| Strudel | 60 px Zug, +10 % Abklingzeit | 75 px | 90 px | 105 px |
| Blutmagie | 4 % Leben als Angriff (−40 %) | 5 % | 6 % | 7 % |
| Sturmschritt | +2 % je 10 Tempo (−20 % im Stehen) | +2,5 % | +3 % | +3,5 % |
| Kalte Präzision | +40 % | +50 % | +60 % | +70 % |
| Alles auf Krit | +80 % Krit-Schaden (−30 % ohne) | +100 % | +120 % | +140 % |
| Lebensquell | 200 % Regeneration als Schaden | 250 % | 300 % | 350 % |

\* eigene Regel, siehe unten. Ein Test (`test_rune_levels_above_three.gd`) prüft die Regel für jede
Zahl jeder Rune (auch in Unter-Resources wie dem Boden von Verweilen) und beide Preis-Listen.

**Bewusst anders als im PRD:**

- **Schnellfeuer kostet auf Stufe 4 bis 6 22/28/34 % Schaden** statt −25/−30/−35 %: Die Config hat auf
  Stufe 3 16 % (Etappe 9 der Stäbe), nicht 20 % wie im PRD; der Schritt ist 6 (Code gewinnt).
- **Die Grenzen von `DamageBonusEffect` und `AreaBonusEffect` steigen von +100 auf +200 %:** Das PRD
  verlangt Schwere Glut Stufe 6 mit +105 % (Ausdehnung kommt ebenfalls auf +105 %). Die Grenze war
  nur eine Plausibilitätsprüfung der Config, keine Spielregel.
- Die Herleitung der Stufe steht in der Domain; der Text im Spiel bleibt „Stufe 3, wirkt als Stufe 4“
  (eine Quelle, der Lehrmeister, steht ohnehin am Stab). Die Gründe je Platz zeigt das Runen-Fenster
  ab Etappe 8/9, wenn Aderlass, Leitrune und Einzelgängerin dazukommen.
- `StaffRuneCleanup` und `RuneContentCheck` prüfen gesteckte Runen weiter gegen `max_level`
  (Stufe 4 als Item gibt es erst mit den Einzelstücken, Etappe 5/6; dort auf `max_item_level`).
- Infokasten einer Rune im Lager und die Runen-Seite listen weiter Stufe 1 bis 3; Stufe 4 bis 6 erklärt
  das Regeln-Fenster in Etappe 10. Was eine Rune im Stab auf Stufe 4 tut, zeigt schon jetzt ihr
  Platz-Tooltip im Runen-Fenster (Wirkung der wirkenden Stufe).
- Statt „gebündelt zeichnen“ (PRD) nur weniger Optik je Geschoss ab 24 (siehe Messung): Gebündeltes
  Zeichnen hätte die Geschoss-Ansichten in Dungeon und Arena umgebaut.

**Von Claude Code entschieden (bitte prüfen):**

- **Mehrfachprojektile 4 bis 6:** je Stufe ein Paar mehr (+6/+8/+10 wie im PRD), im gleichen Abstand
  von 20° wie Stufe 3 weiter außen (±60°, ±80°, ±100°). Ein enger werdender Fächer hätte gegen Bosse
  mehr Geschosse ins selbe Ziel gebracht; so wird die Rune eher breiter als stärker auf einen Punkt.
  Preis −60/−65/−70 %. Kehrseite: Gegen Warlock und Deathknight fliegen mehr Geschosse vorbei und
  heilen sie (jedes Geschoss, das die Arena verlässt); ein enger Fächer (z. B. 10°-Abstand bis ±50°)
  wäre dort besser. Bitte im Spiel abwägen.
- **Feuerring 4 bis 6:** Stufe 3 deckt mit 4 Ring-Stufen schon alle 8 Richtungen ab, mehr Stapel der
  alten Tabelle bringen nichts. Neue Tabelle `ring_step_fine` mit 10 Ring-Stufen; Schritt wie von 2
  auf 3 (+2 Ring-Stufen): Stufe 4 füllt die Lücken vorn (±22,5°, ±67,5°), Stufe 5 den Rest
  (alle 16 Richtungen, 15 zusätzlich), Stufe 6 verdichtet vorn (±11,25°, ±33,75°): 11/15/19
  zusätzliche Geschosse, Preis −46/−47/−48 %. Stufe 1 bis 3 und Karten-Feuerringe unverändert.
- **Schnelle Geschosse Stufe 6: +100 % Tempo statt +105 %** (Grenze von `ProjectileSpeedBonusEffect`
  bleibt, sie gilt für alle Prozent-Effekte dieser Art): Ein Feuerball prüft Treffer nur an seiner
  Position je Schritt (Abstand zur Mitte, `fireball_flight.gd`), nicht entlang der Strecke; noch
  schnellere könnten kleine Gegner überspringen. Der Schaden folgt der Regel (+38 %).
- **Zielsuche Stufe 6 ohne Tempo-Preis** (die Reihe 25/20/15 läuft auf 0) – folgt der Regel.
- **Gabelblitz** folgt der Regel aus 1/1/2 Zweigen und 20/15/25 % Abklingzeit: 3/4/5 Zweige, +35/45/55 %.
- **Durchbohren, Glutbersten:** Preise sinken weiter (Reihe fällt schon von 2 auf 3): −18/−15/−12 % bzw.
  −27/−24/−21 %.
- Pulsieren Stufe 6 senkt die Abklingzeit um 75 % = genau die Grenze der Upgrades (25 %).
- Ab 24 Geschossen in der Luft ohne Funkenspur (Wert in `element_config.tres`).

**Leistung** (`benchmark_condition_render.tscn -- 150 600 shader N fire hl - none 1920x1080 hits`,
150 Gegner mit Zuständen, Feuer mit Höhepunkten, ohne VSync, je zwei Runden, vorher = vor der Spur-Grenze; Editor und Spiel waren
möglicherweise im Hintergrund offen):

| Geschosse in der Luft | ohne Treffer | mit Treffern gegen die Horde | davon Geschosse (Flug, Treffer, Einschläge) |
|---|---|---|---|
| 0 | 6,5–6,9 ms | – | 0,03 ms |
| 20 | – | 10,2 ms | 1,0 ms |
| 30 | 9,3–9,6 ms | 11,2–11,7 ms (vorher 11,4–11,7) | 1,3–1,4 ms |
| 60 | 11,2–11,4 ms (vorher 11,6–11,7) | 14,9–15,4 ms (vorher 15,6) | 2,5 ms |

Dazu kommt im Spiel die Rechnung der Horde (`benchmark_horde.gd`, 150 Gegner: 2,5 ms je Schritt).
30 Geschosse laufen also mit rund 14 ms (über 60 Bilder/s), 60 Geschosse mit Treffern in der größten
Horde mit rund 17,5 ms knapp darunter (auf diesem Rechner). Die Funkenspur macht nur 0,3–0,7 ms aus;
der Rest liegt in Treffern gegen 150 Gegner, im Erzeugen der Geschoss- und Einschlag-Szenen und im
Zeichnen je Geschoss. Nächster Schritt, falls es im Spiel ruckelt: Geschoss-Szenen wiederverwenden
(Pool) und alle Geschosse in einem Knoten zeichnen. Die Zahl wird nicht gedeckelt (Daniel).

**Erwartete Simulationswerte:** nicht neu gemessen (`measure_ladder.gd` nicht gelaufen); alle
festgeschriebenen Tests der Balancing-Leiter und Referenzfiguren unverändert (auch die zwei bekannt
roten mit denselben Werten). Die Referenzfiguren mit dem Lehrmeister-Stab tragen Schwere Glut 1 und 2
(wirken als 2 und 3, wie vorher); keine Figur trägt Mehrfachprojektile oder Feuerring. Stufe 4 bis 6
tragen den Faktor von Stufe 3 (Test: Schwere Glut 3 im Lehrmeister-Stab misst 1,24 wie vorher).
Möglich ist eine Abweichung in der Dungeon-Simulation, wenn sie Karten mit zusätzlichen Geschossen über
8 hinaus wählt (die Grenze fehlt jetzt auch dort).

Neue Tests zuerst rot (fehlende Felder und Klassen, drei Einträge statt sechs, Spur ohne Grenze), dann
grün: `test_rune_levels_above_three.gd` (9: Config, Reihenfolge der Stufen, sechs Stufen, Faktoren, Regel für jede Zahl und
jeden Preis, Beispiele des PRDs, Mehrfachprojektile, Feuerring), `test_rune_level.gd` (6: Stufe 3 +
Lehrmeister = 4 mit Herleitung, Zuschläge stapeln bis zum Deckel 6, ohne Zuschlag, Text ohne „höchstens“,
Stärke wie vorher, Grenze der Abklingzeit), `test_dungeon_fireball_many_projectiles.gd` (3). Angepasst:
Tests, die die Grenze von 8 Geschossen, den Deckel des Lehrmeisters bei 3 oder Listen mit drei Einträgen
erwarteten (`test_upgrade_limits`, `test_ability_stats_projectiles`, `test_staff_loadout`,
`test_staff_traits`, `test_rune_texts`, `test_rune_catalog`, `test_spell_rune_catalog`,
`test_trade_runes`, `test_damage_bonus_effect`, `test_area_rune_effects`). Volle Testsuite
(`tools/check.ps1`): 10258 Tests, 10252 grün, 4 Risky/Pending, 2 rot (die bekannten in
`test_reference_builds.gd`, Werte unverändert 1378/1490 und 0,171); gdformat und gdlint sauber.

**Prüfpunkte im Spiel:**

- **Lehrmeister:** Kupferstab des Lehrmeisters mit einer Rune der Stufe 3 (z. B. Schwere Glut 3; drei
  Runen der Stufe 2 beim Juwelier verschmelzen) ins aktive Raster legen. Infokasten des Stabs:
  „◆ Schwere Glut (Stufe 3, wirkt als Stufe 4)“; Tooltip des Platzes im Runen-Fenster: „+75 % Schaden ·
  Preis: +30 % Abklingzeit“. Text der Eigenschaft: „… wirken um 1 Stufe höher.“ (ohne „höchstens“).
  Im Dungeon trifft der Feuerball spürbar härter als mit derselben Rune in einem anderen Stab.
- **Keine Geschoss-Grenze:** Stab mit zwei Plätzen, Mehrfachprojektile 3 und Feuerring 3: Ein Wurf
  schießt 12 Feuerbälle (vorher 9: der Ring war hinten abgeschnitten, jetzt fliegen auch ±135° und 180°).
  Mit Doppelschuss-Karten im Lauf werden es mehr.
- **Leistung:** Friedhof mit großer Horde und vielen Geschossen (Mehrfachprojektile + Feuerring + Karten):
  läuft es flüssig? Ab 24 Feuerbällen in der Luft fliegen weitere ohne Funkenspur – fällt das auf?
  Bei Ruckeln bitte melden (dann Pool/gebündeltes Zeichnen, siehe oben). Offen: In einem der
  Messläufe (30 Geschosse mit Treffern) stand zweimal „Invalid polygon data, triangulation failed“
  (Godot-Fehler beim Zeichnen eines Polygons); nicht untersucht, nicht wiederholbar im zweiten Lauf.
  Die Spur-Grenze im Boss-Kampf (`fireball_weapon.gd`) hat keinen eigenen Test (gleiche Zeile wie
  im Dungeon).
- Stufe 5 und 6 und Runen der Stufe 4 als Item sind im Spiel noch nicht erreichbar (Überladen, Leitrune,
  Aderlass kommen in Etappe 6 und 8); nur die Werte und Tests sind fertig.

### Etappe 5: Einzelstücke – CorruptedRune, Lager, SocketedRune.instance_id, Spielstand 28 (04.12.2026)

**Fertig:**

- `CorruptedRune` (`src/domain/runes/`, unveränderlich, `create(...)` gibt bei leerer Instanz-ID,
  leerer Rune oder Stufe unter 1 `null`): Instanz-ID, Rune, Stufe, Zusatzbonus (`bonus_id`, leer bei
  Überladen, Umformung, „Nichts“) und das gewürfelte Element des Bonus (`bonus_element`, für
  „Elementgeprägt“; im Spielstand als Name `"fire"`/`"none"`).
- `CorruptedRunes` (Muster `RelicHoldings`): alle Stücke unter ihrer Instanz-ID
  (`corrupted-rune-N`) mit Zähler `next_rune_number`; die Daten bleiben gleich, egal ob das Stück im
  Lager oder in einem Runenplatz liegt, und verschwinden erst mit dem Stück. Steht in der
  `MetaProgressionState` (`corrupted_runes`, auch in `_copy`), beide Resets leeren sie mit dem
  Inventar.
- **Item im Lager:** `CorruptedRuneItemDef` (`src/config/runes/`, erbt von `ItemDef`, nicht
  stapelbar, ein Feld) je Unterstützungs-Rune und Stufe 1 bis `max_item_level` (4), Item-ID
  `corrupted_rune_<rune>_<stufe>`, Name aus `RuneConfig.corrupted_item_name_format`
  („Verderbte Rune: Durchbohren (Stufe 4)“), Bild der Rune (Stufe 4 zeigt das Bild der Stufe 3),
  Farbe der Rune. `RuneCatalog.get_corrupted_item`/`find_item`/`get_item_shapes`; `GameContent`
  findet sie über `runes.find_item` (`game_content.gd` 986 → 985 Zeilen). `get_item_ids()` bleibt
  ohne sie (Debug-Item-Geber, Runenwahl, Bilder-Test zählen nur die Stapel).
- `SocketedRune.instance_id` (leer = gewöhnliche Rune), `is_corrupted()`, `get_item_id()`;
  `StaffRuneSet` schreibt und verlangt `instance_id` je Platz. `LoadoutRune.corrupted` trägt das
  Stück samt Bonus; `StaffLoadout.build`/`from_active_grid` bekommen `CorruptedRunes` als letzten,
  freiwilligen Parameter (GameState und Runen-Fenster geben sie mit). Die Stufe eines Stücks läuft
  durch dieselbe Herleitung (Stufe 4 im Lehrmeister-Stab wirkt als 5, Test).
- **Einsetzen, Herausnehmen, Tauschen:** `RuneSocketing.plan_insert_corrupted` und
  `plan_swap_corrupted` (gemeinsame Prüfung der Plätze in `_plan_support`); `plan_remove` legt ein
  Stück mit seiner Instanz-ID ins Lager (`add_equipment_to_storage`), sonst wie bisher den Stapel.
  Dieselben Fehlercodes; verderbte und gewöhnliche Runen derselben Art zählen zusammen
  (`RUNE_DUPLICATE_SUPPORT`, im Stab der Resonanz zwei Exemplare erlaubt). `GameState`:
  `get_corrupted_runes`, `check_insert_corrupted_rune`/`insert_corrupted_rune`,
  `swap_corrupted_rune`; `remove_rune` unverändert.
- **Zerlegen verderbter Runen:** `RuneDismantle.plan_dismantle_corrupted` (Stück aus dem Besitz,
  dieselbe Mindeststufe 3, dieselben Codes), der Plan trägt `corrupted_runes_after`;
  `GameState.check_corrupted_rune_dismantle`/`dismantle_corrupted_rune`.
- **Zerstören:** `ItemDestruction` lässt ein Stück immer zu, `GameState.destroy_item` vergisst seine
  Daten.
- **Spielstand Schema 28:** `meta_progression.corrupted_runes` (`{"runes": {…}, "next_rune_number"}`)
  und `instance_id` in jedem Runenplatz. Migration 27 → 28: leerer Block, jeder Platz bekommt
  `instance_id: ""`; idempotent, sonst ändert sich nichts. Leser: `SAVE_INVALID_CORRUPTED_RUNES`
  (Form) bzw. `SAVE_INVALID_STAFF_RUNES` (Platz ohne Text-ID). Prüfung gegen den Inhalt
  (`SaveContentCheck._check_corrupted_runes`, `SAVE_CORRUPTED_RUNE_UNKNOWN_INSTANCE`): jedes Stück im
  Container und jede verderbte Rune im Platz hat Daten mit derselben Rune und Stufe, kein Stück liegt
  an zwei Stellen, die Nummer ist vergeben.
- **Aufräumen beim Laden (`StaffRuneCleanup`):** gesteckte Runen gelten als bekannt, wenn es ihr Item
  gibt – gewöhnliche bis `max_level` (3), verderbte bis `max_item_level` (4). Ein Stück aus einem
  verschwundenen Stab kommt mit seiner Instanz-ID ins Lager; Daten ohne Stück (nirgends im Besitz,
  in keinem Platz) werden entfernt, der Zähler bleibt. `RuneContentCheck`: Referenzfiguren dürfen
  Runen bis `max_item_level` tragen.
- `dungeon_world.gd` (958) und `boss_arena.gd` (959) unverändert; keine Szene, keine `.tres`
  geändert (der Name des Items steht als Standardwert im Skript wie die übrigen Namensformate).
- Tests: `test_corrupted_runes.gd` (7: Daten, ungültige Werte, Zähler, Entfernen, JSON-Rundweg,
  kaputte Dokumente), `test_corrupted_rune_items.gd` (9: Items je Rune und Stufe 1–4, Name, Bild auch
  auf Stufe 4, ein Feld/nicht stapelbar, Inhalt und Formen, `get_item_ids` ohne sie, Lager ja/aktives
  Raster nein, Namensformat, Referenzfigur bis Stufe 4), `test_corrupted_rune_socketing.gd` (8:
  Einsetzen mit Instanz-ID, Herausnehmen mit derselben ID, kein Platz, Tausch in beide Richtungen,
  unbekanntes Stück/Fertigkeits-Platz/unbekannter Stab, Resonanz, Aufbau mit Stück und Lehrmeister,
  **Stabwechsel**: das Stück bleibt in seinem Stab, der andere Stab hat es nicht),
  `test_save_corrupted_runes.gd` (15: Schema 28, **alter Spielstand der Version 27 lädt unverändert**
  (Rundweg über JSON, idempotent), Rundweg mit Stück im Lager und im Stab, Leser- und Inhaltsfehler,
  Stück aus verschwundenem Stab mit und ohne Platz, Daten ohne Stück, `_copy` behält die Stücke,
  Resets), `test_game_state_corrupted_runes.gd` (6: Einsetzen/Herausnehmen speichert, Tauschen,
  Zerlegen, zu niedrige Stufe, Zerlegen nur aus dem Besitz, Zerstören). Angepasst: Spielstand-Tests
  mit Schema 27 bzw. handgebauten Meta-Blöcken (`test_save_data`, `test_staff_starter`,
  `test_save_meta_progression`, `test_save_loot_pity`, `test_save_first_iron`) und das Dokument in
  `test_rune_socketing`.
- Nachtrag nach `check.ps1`: je ein Test für ein Stück im Erzbeutel (Einsetzen aus der Tasche mit
  derselben ID; Speichern und Laden); nur `test_corrupted_rune_socketing` (9/9) und
  `test_save_corrupted_runes` (16/16) einzeln gelaufen, gdformat/gdlint sauber.
- Tests vor dem Code geschrieben; einen eigenen roten Lauf vorher gab es nicht (die fehlenden Klassen
  hätten nur Parse-Fehler gebracht). Volle Testsuite (`tools/check.ps1`): 10303 Tests, 10297 grün,
  4 Risky/Pending, 2 rot (die bekannten in `test_reference_builds.gd`, Werte unverändert 1378/1490 und
  0,171); gdformat und gdlint sauber.

**Bewusst anders als im PRD:**

- `CorruptedRunes` statt eines Feldes direkt im `SaveData`: steht wie die Relikte in der
  Meta-Progression (`SaveData` ist an der gdlint-Grenze), Schlüssel `meta_progression.corrupted_runes`.
- `SocketedRune` behält neben `instance_id` auch Rune und Stufe (Kopie der Daten des Stücks): So
  bleiben Herleitung der Stufe, Kopien-Zählung (Resonanz) und alle Leser ohne Nachschlagen gleich;
  `SaveContentCheck` prüft, dass beides zusammenpasst.
- Der Bonus-Teil des Namens („… – <Bonus>“) und der eigene Rahmen kommen mit den Boni (Etappe 6/7)
  bzw. dem Fenster (Etappe 9); heute heißt ein Stück „Verderbte Rune: <Name> (Stufe X)“.
- `RUNE_MERGE_CORRUPTED`/`RUNE_ALREADY_CORRUPTED` bleiben in Etappe 6. Verschmelzen kann ein Stück
  schon heute nicht (es ist kein Stapel, `RUNE_MERGE_NOT_POSSIBLE`).

**Von Claude Code entschieden (bitte prüfen):**

- **Wo ein Stück liegen darf:** Kategorie Material wie die Runen-Stapel – Lager und Taschen, die
  Material annehmen (Erzbeutel, Lederrucksack; Test mit dem Erzbeutel), nie das aktive Raster und
  keine Stationsfächer (die nehmen nur bestimmte Items). Neue Stücke und herausgenommene kommen immer ins Lager
  (nicht in Taschen), wie Relikte.
- **Zerlegen eines verderbten Stücks** folgt derselben Regel wie ein Stapel: ab Stufe 3, gibt 1
  Schwarzglut. Ein Stück der Stufe 1 oder 2 lässt sich stattdessen **zerstören** (`ItemDestruction`
  lässt Stücke immer zu), damit es nicht ewig im Lager liegt.
- **Verkaufen** lässt sich ein Stück nicht (`ItemSale` nimmt nur Ausrüstung; unverändert gelassen) –
  ein verderbtes Stück wäre für den Händlerpreis zu schade.
- **Ein Stück aus einem verschwundenen Stab ohne Platz im Lager geht verloren** (wie gewöhnliche
  Runen bisher), mit seinen Daten; das passiert nur, wenn sich der Inhalt ändert.
- **Daten ohne Stück** lehnt das Laden nicht ab, sondern räumt sie still auf: Eine Lücke in der
  Buchhaltung soll nie einen Spielstand unladbar machen. Ein Stück **ohne** Daten (nur durch
  Bearbeiten der Datei möglich) lehnt das Laden ab.

**Erwartete Simulationswerte:** unverändert (Referenzfiguren und Simulationen kennen keine verderbten
Runen; `StaffLoadout.build` ohne `CorruptedRunes` rechnet wie vorher).

**Prüfpunkte im Spiel:**

- **Im Spiel ist nichts Neues zu sehen:** Verderbte Runen entstehen erst mit dem Verderben (Etappe 6),
  ihr Fenster und Rahmen kommen in Etappe 9, ein Dev-Knopf in Etappe 10.
- **Spielstand:** Das Spiel mit dem vorhandenen Spielstand starten. Es lädt ohne Fehler (Schema 27 →
  28), alle Stäbe tragen ihre Runen wie vorher, Runen einsetzen/herausnehmen/tauschen im
  Runen-Fenster geht wie bisher, Speichern und neu Laden ebenso.

**Risiken für die nächsten Etappen:**

- Noch erzeugt kein Code ein Stück (die Tests bauen sie von Hand); das Ablegen eines neuen Stücks im
  Lager (`next_instance_id` + `add_equipment_to_storage` + `with_new_rune`) gehört zu Etappe 6.
- `bonus_id` wird beim Laden noch nicht gegen einen Katalog geprüft (es gibt noch keine Boni).

- Die Runenwahl (`rune_picker.gd`, `_find_current_rune`) und das Runen-Fenster (`rune_panel.gd`,
  Plätze) suchen das Item einer gesteckten Rune noch über `RuneItemDef.support_item_id`: Ein Stück
  der Stufe 4 hätte dort kein Item (leerer Platz bzw. Fehler im Tooltip), eines der Stufe 1–3 zeigt
  das Bild des Stapels. Das Fenster sieht verderbte Runen im Lager auch noch nicht. Spätestens mit dem
  Überladen (Etappe 6) bzw. dem Fenster (Etappe 9) auf `SocketedRune.get_item_id()` und
  `RuneCatalog.find_item` umstellen.

### Etappe 6: Verderben – RuneCorruption, fünf Ausgänge, Fehlercodes; Boni noch ohne Wirkung (04.12.2026)

**Fertig:**

- **`RuneCorruptionConfig`** (`src/config/runes/corruption/`, `.tres` dort, am Katalog als
  `RuneCatalog.corruption`): Kosten 1 Schwarzglut (`black_ember_cost`), Gewichte der fünf Ausgänge
  (Zusatzbonus 40, Überladen 15, Umformung 10, Nichts 25, Zerbricht 10), Anteile der Bonus-Gruppen
  (gewöhnlich 60, zweischneidig 40, innerhalb der Gruppe gleich wahrscheinlich), die Liste der Boni,
  `bonus_name_format` („{name} – {bonus}“) und `bonus_line_format` („Zusatzbonus: {bonus}“).
  `validate(catalog)`: Kosten ≥ 1, Gewichte ≥ 0 und mindestens eines > 0, Umformung braucht zwei
  Unterstützungs-Runen, Zusatzbonus braucht einen würfelbaren Bonus, keine doppelte Kennung,
  Platzhalter.
- **`CorruptionBonusDef`** (Basis der späteren Unterklassen): Kennung, Name, Beschreibung,
  Akzentfarbe (Regel 14, je Bonus eine eigene), `is_double_edged`, `rolled_elements` (nur
  „Elementgeprägt“: Feuer, Frost, Blitz). Alle 15 Boni des PRD (9 gewöhnliche, 6 zweischneidige)
  stehen mit Kennung, Name, Text und Farbe in der `.tres`, **ohne Wirkung**.
- **`RuneCorruption`** (Domain, Regel 5): `check_corrupt` (ohne Zufall, für das Fenster in Etappe 9),
  `roll` (Ausgang, beim Zusatzbonus Bonus und Element, bei der Umformung die neue Rune) und
  `plan_corrupt` (Prüfung, Wurf, Besitz danach; `RuneCorruptionPlan` mit `RuneCorruptionRoll`).
  Überladen hebt die Stufe um 1 bis `max_item_level` (3 → 4), Umformung wählt gleich wahrscheinlich
  unter den übrigen Unterstützungs-Runen derselben Stufe, „Nichts“ gibt ein Stück ohne Bonus,
  „Zerbricht“ nimmt Rune und Schwarzglut ohne Stück. Jedes Stück kommt unter
  `CorruptedRunes.next_instance_id()` ins Lager.
- **Fehlercodes:** `RUNE_ALREADY_CORRUPTED` (eine verderbte Rune als Eingang),
  `RUNE_CORRUPT_NOT_SUPPORT` (Fertigkeits-Rune, kein Runen-Item), `RUNE_NOT_OWNED` (vorhandener
  Code), `RUNE_CORRUPT_NO_CURRENCY`, `RUNE_CORRUPT_NO_SPACE`; `RUNE_MERGE_CORRUPTED` als erste
  Prüfung in `RuneMerge.plan_merge`. Bei jedem Fehlschlag wird nicht gewürfelt (Test: Zustand des
  Zufallsgenerators unverändert).
- **`GameState`:** `corruption_rng` (wie `relic_rng`), `check_rune_corruption`, `corrupt_rune`
  (übernimmt Besitz und verderbte Runen, speichert einmal).
- **Laden:** `SaveContentCheck` prüft je Stück, dass der Bonus in der Liste steht und das Element
  dazu passt (ohne Bonus kein Element); sonst `SAVE_CORRUPTED_RUNE_UNKNOWN_BONUS` (neu).
- **Name mit Bonus:** `RuneTexts.describe_corrupted_name` („Verderbte Rune: Durchbohren (Stufe 4) –
  Entfesselt“), `find_bonus`, `build_corrupted_item_lines` (wozu sie passt, Wirkung auf ihrer
  Stufe).
- **Runen-Fenster (Übergabe aus Etappe 5):** `RunePicker` listet hinter den Stapeln jede verderbte
  Rune als eigene Zeile (Name mit Bonus, Wirkung ihrer Stufe, kein Verschmelzen, nicht im Platz der
  Fertigkeits-Rune); ein Klick setzt genau dieses Stück ein (`swap_corrupted_rune`). Platz und
  „Rune im Platz“ suchen das Item über `SocketedRune.get_item_id()`/`RuneCatalog.find_item`; ein
  Stück der Stufe 4 zeigt Bild (das der Stufe 3) und Tooltip. `RuneIcon`, `RuneSlotButton`,
  `RuneListRow` nehmen jedes `ItemDef` (Stapel oder Stück). Im Lager zeigt der Infokasten eines
  Stücks „Zusatzbonus: …“ in der Akzentfarbe des Bonus und die Wirkung seiner Stufe
  (`ItemGridBoard._set_corrupted_rune`, 962 → 980 Zeilen).
- `dungeon_world.gd` (958) und `boss_arena.gd` (959) unverändert, `game_content.gd` unverändert
  (985); kein Spielstand-Feld (die Art des Ausgangs trägt nur der Plan).
- Tests: `test_rune_corruption_config.gd` (9: `.tres` gültig und am Katalog, Startwerte, 9 + 6 Boni
  in der Reihenfolge des PRD, eigene Farben, nur Elementgeprägt würfelt ein Element, ungültige Werte,
  alle Gewichte 0, Zusatzbonus ohne würfelbaren Bonus, Katalog ohne Config),
  `test_rune_corruption.gd` (14: je Ausgang mit festem Seed – die Config lässt nur ihn zu –,
  Umformung über 40 Seeds, **Verteilung über 10 000 Würfe** je Ausgang ±1,5 Prozentpunkte und Anteil
  zweischneidig ±2,5 Prozentpunkte, jeder Bonus kommt vor, alle drei Elemente, jeder Fehlercode,
  kein Platz bei „Nichts“ und „Zerbricht“, die letzte Rune eines Stapels macht Platz,
  `RUNE_MERGE_CORRUPTED`), `test_game_state_rune_corruption.gd` (5: jeder Ausgang über den
  `GameState` mit Speichern, Prüfung beim Laden und JSON-Rundweg; überladenes Stück der Stufe 4 lässt
  sich einsetzen und wirkt als 4; ohne Schwarzglut keine Änderung; die Prüfung würfelt nicht),
  `test_save_corrupted_runes.gd` (+1: unbekannter Bonus, fehlendes/überzähliges/falsches Element),
  `test_rune_texts.gd` (+1: Name mit und ohne Bonus, Zeilen), `test_rune_picker.gd` (+1: Zeile des
  Stücks, Einsetzen mit derselben Instanz-ID, Tooltip und Name im Platz, nicht im Fertigkeits-Platz),
  `test_item_grid_board_corrupted_runes.gd` (2: Bonus-Zeile in der Farbe, ohne Bonus keine).
  Angepasst: `test_save_corrupted_runes.gd` nutzt statt der erfundenen Kennung `imbued` den echten
  Bonus `element_imprint`. `SaveFixture.with_corrupted_piece` als gemeinsame Hilfe.
- Reihenfolge ehrlich: Config, Domain, `GameState` und Fenster entstanden jeweils kurz vor ihren
  Tests, nicht nach einem roten Lauf. Nachgeholt: Ohne die Prüfung `RUNE_MERGE_CORRUPTED` in
  `RuneMerge` wird `test_rune_corruption.gd` rot (1 von 14), mit ihr grün. Volle Testsuite (`tools/check.ps1`): 10338 Tests, 10332 grün,
  4 Risky/Pending, 2 rot (die bekannten in `test_reference_builds.gd`, Werte unverändert 1378/1490
  und 0,171); gdformat und gdlint sauber.

**Bewusst anders als im PRD:**

- `RuneCorruption.Result` statt eines Ausgangs im Spielstand: Der Ausgang steht nur im Plan; das
  Stück selbst trägt Rune, Stufe und Bonus (Etappe 5), mehr braucht es nicht.
- „Rune nicht im Besitz“ meldet den vorhandenen Code `RUNE_NOT_OWNED` statt eines neuen.
- Die Beschreibungen der Boni stehen noch mit festen Zahlen (aus der PRD-Tabelle) in der `.tres`;
  Etappe 7/8 ersetzt sie durch Platzhalter aus den Werten der Unterklassen.
- Juwelier-EP gibt das Verderben nicht (das PRD nennt keine).

**Von Claude Code entschieden (bitte prüfen):**

- **Platz vor dem Wurf:** Ohne freies Feld im Lager für das Stück lehnt das Verderben ab
  (`RUNE_CORRUPT_NO_SPACE`), auch wenn der Wurf „Zerbricht“ ergeben hätte. So hängt die Antwort nie
  vom Zufall ab, und es wird nichts verbraucht. Das Stück kommt immer ins Lager (nicht in Taschen),
  wie herausgenommene Stücke.
- **Elementgeprägt würfelt aus allen drei Elementen** (Feuer, Frost, Blitz, gleich wahrscheinlich):
  Beim Verderben ist der Zauber noch unbekannt (die Rune liegt im Lager). Was passiert, wenn das
  Element gleich dem des Zaubers ist, entscheidet Etappe 7 (Vorschlag: dann wirken die 20 % als
  Schaden desselben Elements ohne zweiten Zustand).
- **Unbekannter Bonus beim Laden lehnt den Spielstand ab** (wie ein unbekanntes Relikt), statt ihn
  still zu entfernen. Folge: Eine Bonus-Kennung darf nie umbenannt oder gelöscht werden ohne
  Spielstand-Migration (steht am Feld `CorruptionBonusDef.id`).
- **Umformung** kann jede andere Unterstützungs-Rune ergeben, auch eine, die zur Fertigkeit des
  Stabs nicht passt (der Stab ist beim Verderben unbekannt).
- **Akzentfarben der 15 Boni** (Regel 14, Kontrastregel aus `ui-ux-pro-max`): z. B. Entfesselt
  Orange, Gnadenstoß Rot, Blutquell Rosa, Aderlass Magenta (bewusst nicht Dunkelrot wie die
  Schwarzglut), Elementgeprägt Türkis, Goldader Gold, Instabil Violett, Leitrune Grün. Jede hat
  mindestens 4,5 : 1 zum Hintergrund des Infokastens (kleinster Wert rund 6 : 1) und liegt deutlich
  von den anderen weg (Test wie bei den Rahmen-Typen).
- Ein Stück in einer Tasche (Erzbeutel) erscheint ebenfalls in „Rune wählen“:
  `ItemHoldings.get_all_entries()` liest aktives Raster, Lager und alle Taschen (im Code geprüft,
  kein eigener Fenster-Test).

**Erwartete Simulationswerte:** unverändert (Boni ohne Wirkung; Referenzfiguren und Simulationen
kennen keine verderbten Runen).

**Prüfpunkte im Spiel:**

- **Verderben selbst ist im Spiel noch nicht auslösbar:** Das Fenster „Verderben“ beim Juwelier kommt
  in Etappe 9, der Dev-Knopf in Etappe 10. Deshalb **keine CHANGELOG-Zeile**.
- Mit dem vorhandenen Spielstand: Spiel startet, Runen-Fenster („Rune wählen“) zeigt die Stapel wie
  bisher, Einsetzen, Tauschen, Herausnehmen und Verschmelzen gehen wie vorher.

**Risiken für die nächsten Etappen:**

- `item_grid_board.gd` hat jetzt 980/1000 Zeilen; der Rahmen der verderbten Runen (Etappe 9) gehört
  in `GridItemView` bzw. eine eigene Hilfsklasse.
- Die Boni haben noch die Basisklasse; Etappe 7/8 tauscht in der `.tres` das Skript je Bonus gegen
  die Unterklasse (Kennungen bleiben gleich, sonst lehnt das Laden Stücke ab).
- Der Stufen-Tooltip im Runen-Fenster rechnet weiter mit `StaffLoadout.get_effective_level` (nur
  Lehrmeister); die Zuschläge der zweischneidigen Boni (Etappe 8) müssen dort die Herleitung aus
  `LoadoutRune.level_derivation` zeigen.

### Etappe 7: Die neun gewöhnlichen Zusatzboni und die Gold-Kugeln, im Dungeon und in der Arena (04.12.2026)

**Fertig:**

- **Unterklassen je Bonus** (`src/config/runes/corruption/`): `UnleashedBonusDef` (Entfesselt),
  `ElementImprintBonusDef` (20 %), `AfterburnerBonusDef` (+50 % Dauer), `CoupDeGraceBonusDef`
  (Schwelle 10 %, gegen Bosse +30 %), `FirstStrikeBonusDef` (+40 %), `BigGameHunterBonusDef`
  (+25 % / −15 %), `ShieldSparkBonusDef` (2 % der Barriere, 5 je Sekunde), `BloodSpringBonusDef`
  (1 % Leben, 5 je Sekunde), `GoldVeinBonusDef` (5 %). Jede mit eigener `@export_group`,
  `##`-Kommentaren und `validate()`. In der `.tres` ist nur das Skript getauscht, **Kennungen
  unverändert**; die Beschreibungen nehmen ihre Zahlen über Platzhalter (`describe()`,
  `get_placeholder_values()`), `validate()` meldet fehlende oder unbekannte Platzhalter.
- **Weg in den Zauber:** `StaffLoadout` setzt `LoadoutRune.bonus` und hängt je wirkender Rune mit
  Bonus einen `CorruptionBonusEffect` an die Effekte (nach den Preisen). Er trägt den Bonus in
  `AbilityEffectTally.corruption_shape` (`CorruptionShape`, Domain) ein; daraus lesen
  `EffectiveAbilityStats.corruption_shape` (Dungeon) und `BossFireballBoost.corruption_shape`
  (Arena). Treffer tragen die Form als `AbilityHit.corruption` (Sofort-Zauber, Feuerball-Salve,
  Flug, Splitter), so wie `status_power_bonus`.
- **Dungeon** (`DungeonHitApplier`, 228 Zeilen): Erstschlag, Großwildjäger und Elementgeprägt
  (eigenes Element) als Faktor vor Mantel und Element; Gnadenstoß nach dem Treffer; Nachbrenner über
  `StatusParams.extend_duration` (Brand, Schock, Einfrieren); Elementgeprägt mit fremdem Element als
  eigener Treffer dieses Elements (legt seinen Zustand auf, dieselbe Quelle, derselbe
  Lebensraub-Anteil); Schildfunke und Blutquell über `CorruptionRewards` (gleitendes Fenster
  1000 ms) beim Kill, ausgezahlt mit dem Lebensraub; Goldader merkt jeden Krit für die Beute vor.
- **Gold-Kugeln:** `GoldOrbLootConfig` (erbt `ExpOrbLootConfig`; 3 Gold, +1 je Dungeon-Stufe über 1,
  Bild `gold_coin.png`, höchstens 30 sichtbar) an der `RuneCorruptionConfig` (`gold_orb`).
  `DungeonRun.queue_gold_roll`/`take_gold_rolls`/`add_orb_gold`, `DungeonRunResult.orb_gold`;
  `DungeonRunLoot` würfelt mit eigenem Zufall (Seed + 9), lässt die Kugel als `ExpOrbField` mit
  eigener Ansicht „GoldOrbs“ fallen, ein Magnet zieht sie mit. Am Ende bucht `DungeonRunBooking`
  Truhen-Gold und Kugel-Gold zusammen (`run_gold`).
- **Arena** (`BossArenaConditions`): Faktor der Boni in `boost_hit` (nicht bei Kunstwerken),
  Nachbrenner und fremde Prägung in `register_hit` (neuer Parameter `vitals`; `boss_arena.gd` gibt
  `_vitals` mit, Zeilenzahl gleich), Schildfunke und Blutquell bei jedem Krit, Heilung mit dem
  Heilfaktor des Bosses und seiner Stufe. Spröde (Frost) hält mit Nachbrenner länger, die Anzeige
  bleibt voll (`BossFrostGauge._brittle_full_ms`).
- **Entfesselt:** `AbilityUpgradeEffect.without_price()` (Basis: sich selbst) gibt eine Kopie ohne
  Abzug; überschrieben in `CombinedUpgradeEffect` (Preis-Teile fallen weg, z. B. Radius der
  Sammellinse) und in Zielsuche, Abprall, Sprungwachstum, Tempo-Schaden, Nur-Krit und
  Leben-Schaden. Schadens- und Abklingzeit-Preis der Rune entfallen. Die `.tres` wird nie verändert
  (Test).
- `dungeon_world.gd` (958), `boss_arena.gd` (959), `game_content.gd` (985) unverändert lang; kein
  Spielstand-Feld. Neue Trefferquelle `dungeon_hit_applier.gd` steht in `HIT_SOURCES`.
- Tests: `test_corruption_common_bonuses.gd` (6: Klassen und Kennungen, Startwerte, Texte aus den
  Feldern, ungültige Werte, Gold-Kugel), `test_corruption_bonus_loadout.gd` (11: Bonus nur bei
  wirkender Rune, zwei Prägungen, Entfesselt für Schaden, Radius, Tempo, Abklingzeit, Katalog
  unverändert, Arena liest dieselben Effekte, Obergrenze je Sekunde, Schildfunke ohne Barriere),
  `test_dungeon_hit_applier_corruption.gd` (12: je Bonus im Dungeon, Brand-Takte ohne Boni),
  `test_boss_arena_conditions_corruption.gd` (10: je Bonus in der Arena, Kunstwerke ohne Boni,
  Goldader wirkungslos), `test_dungeon_world_gold_orbs.gd` (3: Kugel fällt, wird eingesammelt und
  gebucht; ohne Glück keine; liegen gelassen verfällt). Angepasst: `register_hit` in
  `test_boss_arena_conditions.gd`/`test_boss_arena_highlights.gd` mit `DamageRoll`.
- Reihenfolge ehrlich: Die Umsetzung entstand vor den Tests (Kontextwechsel mitten in der Etappe).
  Nachgeholt: Gibt der Bonus-Faktor in `DungeonHitApplier` und `BossArenaConditions` immer 1 zurück,
  werden 3 von 12 bzw. 4 von 10 Tests rot; zurückgesetzt grün. Nachtrag: `test_corruption_hit_propagation.gd` (5: der Weg
  vom Effekt bis zum Treffer für Salve, Explosion, Splitter, Kettenblitz und Pulsschlag; ohne die
  Zeile in `InstantStartSpell._attribute` 2 von 5 rot). Volle Testsuite (`tools/check.ps1`):
  10385 Tests, 10379 grün, 4 Risky/Pending, 2 rot (die bekannten in
  `test_reference_builds.gd`, Werte unverändert 1378/1490 und 0,171); gdformat und gdlint sauber.

**Bewusst anders als im PRD:**

- Gnadenstoß gegen Bosse gibt es im Dungeon nicht (dort gibt es keine Bosse); Elite und
  Schatz-Goblin sterben wie normale Gegner sofort, auch an Schilden vorbei.
- Elementgeprägt mit demselben Element wie der Zauber: +20 % Schaden dieses Elements, kein zweiter
  Zustand (Vorschlag aus Etappe 6 umgesetzt).
- In der Arena ist der Anteil von Elementgeprägt Teil des Treffers (eine Zahl), nicht ein zweiter
  Treffer; der fremde Zustand kommt trotzdem auf das Ziel.
- Entfesselt erlässt Schaden, Abklingzeit, Radius und Tempo (bei „Alles auf Krit“ auch den Abzug von
  Treffern ohne Krit). Was eine Rune als Regel hat, bleibt: Kalte Präzision verbietet weiter Krits
  (`NoCritEffect`), die Rune mit Schaden aus der Regeneration heilt weiter nur halb
  (`regen_heal_factor`). Die Stärke-Faktoren der Rune bleiben unverändert.

**Von Claude Code entschieden (bitte prüfen):**

- Ein Bonus wirkt nur, wenn seine Rune wirkt (passt zur Fertigkeit, nicht überdeckt).
- Gleiche Boni zählen zusammen (zwei Erstschläge +80 %), Obergrenzen je Sekunde nehmen den größten
  Wert; verschiedene Schadens-Boni multiplizieren sich.
- Im Boss-Kampf zählt jedes Ziel als Boss (Großwildjäger +25 % auch gegen Diener). Erstschlag und
  Gnadenstoß richten sich nur beim Boss und beim Übungsziel nach dem Leben (bei Dienern ist es
  unbekannt, dort wirken sie nicht).
- Brand-Takte lösen keine Boni aus (kein Erstschlag, kein Kill für Schildfunke/Blutquell), der
  Treffer von Elementgeprägt auch nicht (sonst Kettenreaktion).
- Gold-Kugeln, die am Ende des Laufs noch liegen, verfallen wie EXP; ein Magnet zieht sie mit.
  Gold-Kugeln geben keine EXP.
- Blutquell in der Arena zeigt keine Heilzahl (der Lebensbalken folgt jeden Frame).

**Erwartete Simulationswerte:** unverändert. Referenzfiguren und Simulationen kennen keine verderbten
Runen; die Boni zählen in der Stärke mit Faktor 1,0 (Budget-Gewicht 0), wie vorgegeben.

**Prüfpunkte im Spiel:**

- **Noch nicht auslösbar:** Verderben kommt mit dem Fenster in Etappe 9, der Dev-Knopf in Etappe 10.
  Deshalb **keine CHANGELOG-Zeile**. Mit dem vorhandenen Spielstand: Dungeon und Boss-Kampf laufen
  wie vorher (Schaden, Zustände, Lebensraub, Truhen-Gold am Ende).
- Sobald Stücke erhältlich sind: Gold-Kugel (Münze) sichtbar und vom Magnet gezogen; Gold im
  Ergebnis; Schildfunke füllt die Barriere sichtbar; Nachbrenner verlängert die Zustands-Anzeigen;
  Elementgeprägt zeigt zwei Schadenszahlen im Dungeon.

**Risiken für die nächsten Etappen:**

- Die zweischneidigen Boni (Etappe 8) brauchen den Stufen-Zuschlag in `LoadoutRune`; die neuen
  Unterklassen haben `add_to` und `removes_rune_price` als Haken, mehr nicht.
- Das Gold der Kugeln wird gebucht, der Ergebnis-Bildschirm zeigt aber nur das Gold der Truhen
  (Truhen-Karten). Etappe 9/10 sollte eine Zeile „Gold-Kugeln: n“ ergänzen.
- Erstschlag und Gnadenstoß messen das Leben am Höchstwert des skalierten Gegners
  (`get_def().hp`, wie die Kälte). Abspaltungen (`split_spawn`) starten mit weniger Leben und
  bekommen deshalb nie Erstschlag.
- Die Stärke (`power_dps_factor`) kennt die Boni nicht; Etappe 10 muss entscheiden, ob sie zählen.
- `dungeon_hit_applier.gd` wächst mit jeder weiteren Trefferart; Etappe 8 sollte Neues in
  `CorruptionShape` oder eine eigene Hilfsklasse legen.

### Etappe 8: Die sechs zweischneidigen Zusatzboni – Stufen-Zuschläge, Leitrune, Gefräßig, Einzelgängerin, Aderlass, Instabil, Glaskern (04.12.2026)

**Fertig:**

- **Unterklassen** (`src/config/runes/corruption/`, je eigene `@export_group`, `##`-Kommentare,
  `validate()`): `BloodlettingBonusDef` (Aderlass: +1 Stufe, 1 % Leben je Wurf),
  `UnstableBonusDef` (Instabil: 15 % doppelt, 10 % Ausfall, zweite Kopie um 8° gedreht),
  `GlassCoreBonusDef` (Glaskern: 2 Kopien, +15 % Schaden an der Figur), `LonerBonusDef`
  (Einzelgängerin: +2 allein, −1 sonst), `GuideRuneBonusDef` (Leitrune: rechter Nachbar +1),
  `VoraciousBonusDef` (Gefräßig: 2 Kopien, 2 Plätze). In `rune_corruption_config.tres` ist nur das
  Skript getauscht, **Kennungen unverändert**, Texte mit Platzhaltern aus den Feldern.
- **Haken an `CorruptionBonusDef`:** `get_own_level_bonus(is_only_rune)`, `get_neighbor_level_bonus()`,
  `acts_itself()`, `get_copies()`, `get_slot_span()` (Basis: 0/0/ja/1/1).
- **Stufen-Zuschläge:** `RuneLevelBonus` hat die Quellen `CORRUPTION` (eigener Bonus) und
  `GUIDE_RUNE` und einen Namen (`source_name`, für die Herleitung); `amount` darf negativ sein.
  `RuneLevel` deckelt bei 6 und hält mindestens Stufe 1; neu `power_level` (nur Lehrmeister, für die
  Stärke). `StaffLoadout.derive_slot_levels` rechnet die wirkende Stufe je Platz ohne
  Fertigkeits-Rune (Aufbau, Runen-Fenster, Infokasten des Stabs), `StaffLoadout.find_bonus` findet den
  Bonus eines Platzes. `build` nimmt sie; eine Leitrune wirkt nicht (`LoadoutRune.is_guide`,
  `is_active` falsch, kein Elementwechsel, kein Preis, kein Blutpakt-Preis).
- **Zwei Kopien (Glaskern, Gefräßig):** `LoadoutRune.copies`; `_collect_effects` hängt Wirkung und
  Schadens-Preis je Kopie an, Abklingzeit-Preis und Blutpakt-Lebenspreis zählen je Kopie. Neu
  `AbilityUpgradeEffect.stacks_with_copies()` (Basis ja, `CombinedUpgradeEffect`: alle Teile):
  Effekte, die mehrfach nicht mehr bringen, sagen nein – dann bleibt es bei einer Kopie, auch beim
  Preis. Das sind die Runen Zielsuche, Verweilen, Überspannung, Blutmagie, Lebensquell, Sturmschritt,
  Glutbersten (eine Explosion) und Frost-/Blitzwechsel (es gilt die vordere). Ein Test geht alle
  Runen auf Stufe 1, 3 und 6 durch: Wo zwei Kopien gelten, ändert die zweite die Summe.
- **Gefräßig im Stab:** `VoraciousSlots` (Domain) leitet den zweiten Platz aus dem Stück ab (kein
  Spielstand-Feld). `RuneSocketing`: neu `RUNE_VORACIOUS_NO_SPACE` (rechter Platz fehlt oder ist
  belegt) und `RUNE_SLOT_BLOCKED` (Platz gehört zur gefräßigen Rune links); `plan_insert`/`plan_swap`
  bekommen `CorruptedRunes` als freiwilligen letzten Parameter (`GameState` gibt sie mit).
  Herausnehmen der gefräßigen Rune gibt beide Plätze frei.
- **Je Wurf (`CorruptionCast`, Domain):** `pay_life` (Aderlass, über neues
  `PlayerVitals.pay_life`: nur Leben, nie unter 1, Barriere und ihre Wartezeit unberührt),
  `roll_copies` (Instabil: 0/1/2, Zufall nur mit dem Bonus aus dem übergebenen RNG),
  `aim_of_copy` (zweite Kopie gedreht). Dungeon: `DungeonSpellcaster._release`, Arena:
  `PlayerSpellcaster.launch_at` (alter Inhalt jetzt `_launch_copy`). Glaskern:
  `PlayerVitals.damage_taken_factor` (in `take_damage`), gesetzt vom Zaubernden.
- **Zeilen der großen Dateien unverändert:** `dungeon_world.gd` 958 (statt `hp_fraction` gibt die
  Welt `_vitals` an `_caster.cast`, dafür eine Zeile `_caster.life_paid.connect(player_hp_changed.emit)`,
  damit die HP-Leiste im HUD den Aderlass zeigt), `boss_arena.gd` 959 (`attach` bekommt `_vitals`),
  keine neue öffentliche Funktion in `BossArena`.
- **Runen-Fenster (Übergabe aus Etappe 6):** Der Tooltip eines Platzes zeigt die Herleitung
  („Stufe 3 + 1 Lehrmeister + 1 Aderlass + 1 Leitrune = Stufe 6“, über 6 der Hinweis „Mehr als Stufe 6
  gibt es nicht: Sie wirkt als Stufe 6.“), an einer Leitrune „Wirkt selbst nicht: Sie hebt die Rune im
  Platz rechts daneben.“; der von Gefräßig mitbelegte Platz zeigt die Rune blass mit „Belegt von …
  (Gefräßig: zwei Plätze)“ und öffnet beim Klick den Platz der gefräßigen Rune. Der Infokasten des
  Stabs rechnet die Stufen mit allen Zuschlägen und zeigt „◆ belegt (Gefräßig)“. Texte in
  `RuneUiConfig` (Standardwerte im Skript, wie die übrigen Formate).
- Tests: `test_corruption_double_edged_bonuses.gd` (6), `test_corruption_rune_levels.gd` (15: Aderlass,
  **Leitrune hebt nur den rechten Nachbarn**, Leitrune im letzten Platz, Leitrune wechselt kein
  Element, Einzelgängerin allein/mit anderen/mindestens 1/mit Leitrune, **Rechenbeispiele Stufe 6**
  (3 + Aderlass + Leitrune + Lehrmeister, 4 + Leitrune + Lehrmeister, Einzelgängerin 3 + 2 +
  Lehrmeister), **7 wirkt als 6**, Stärke unverändert, doppelte Wirkung und Preis, Zielsuche nur
  einmal, Herleitung ohne Fertigkeits-Rune, Tooltip-Text, Infokasten), `test_voracious_socketing.gd`
  (5: **Gefräßig braucht zwei freie Plätze**, letzter Platz, belegter Nachbar, gesperrter Platz für
  gewöhnliche und verderbte Runen, Herausnehmen gibt frei), `test_corruption_cast.gd` (7),
  `test_dungeon_world_double_edged_bonuses.gd` (2: Aderlass im echten Lauf samt Signal an das HUD,
  Glaskern-Faktor), `test_player_spellcaster_corruption.gd` (3: Aderlass und Instabil in der Arena,
  die Arena gibt ihr Leben an den Zaubernden). Angepasst:
  `test_dungeon_world_start_spell.gd` (`cast` mit `PlayerVitals`).
- Reihenfolge: Tests vor dem Code geschrieben; der erste Lauf scheiterte an den fehlenden Klassen
  (Parse-Fehler), daher als roter Nachweis eine Gegenprobe: Leitrune ohne Zuschlag und Instabil ohne
  Wurf machen 9 von 58 Tests in `tests/domain/runes` (Auswahl „corruption“) rot, zurückgesetzt grün;
  ohne die Zeile `life_paid.connect` in der Welt wird der HUD-Test rot.
- Nachtrag nach `check.ps1`: Test über alle Runen (zwei Kopien ändern wirklich etwas) fand Glutbersten
  und die Wechsel-Runen; beide sagen jetzt `stacks_with_copies() = false`. Danach nur einzeln
  gelaufen: `tests/domain/runes` Auswahl „corruption“ (59/59), `test_dungeon_world_double_edged_bonuses`
  (2/2), `test_player_spellcaster_corruption` (3/3), Patchnotes-Tests (17/17); gdformat/gdlint sauber.
- **Ergebnis-Bildschirm (Übergabe aus Etappe 7, eigene Commits für Szene und Logik):** neue Zeile
  „Gold-Kugeln: +42 Gold“ (`DungeonUiConfig.result_orb_gold_format`, Label `OrbGoldLabel` unter der
  Goblin-Zeile, Akzentfarbe), nur wenn Kugel-Gold eingesammelt wurde; Test
  `test_dungeon_result_orb_gold.gd` (2, ohne eigenen roten Lauf).
- Volle Testsuite (`tools/check.ps1`): 10424 Tests, 10418 grün, 4 Risky/Pending, 2 rot (die bekannten in
  `test_reference_builds.gd`, Werte unverändert 1378/1490 und 0,171); gdformat und gdlint sauber (der
  erste Lauf brach an gdlint ab: Zeilenlängen und mehr als 20 öffentliche Funktionen in
  `test_player_spellcaster.gd` – die Arena-Tests stehen deshalb in
  `test_player_spellcaster_corruption.gd`).

**Bewusst anders als im PRD:**

- **Instabil, zweite Kopie:** um 8° gedreht (`double_angle_deg`), sonst lägen beide Feuerbälle genau
  übereinander und der Doppelwurf wäre unsichtbar. Beim Kettenblitz zielt sie im Boss-Kampf ebenfalls
  leicht gedreht, im Dungeon springt sie vom selben Ziel aus; der Puls pulst zweimal.
- **Glaskern wirkt in `PlayerVitals.take_damage`:** auf jeden Schaden an der Figur, auch auf Boss-
  Mechaniken mit Anteil des Lebens; tödliche Treffer bleiben tödlich. Die Schadenszahl im Dungeon
  zeigt weiter den Treffer **vor** dem Glaskern-Zuschlag.
- Die Simulationen (Dungeon, Boss-Kampf) kennen die Wurf-Boni nicht (Referenzfiguren tragen keine
  verderbten Runen); Stufen und Kopien laufen über denselben `StaffLoadout` wie im Spiel.

**Von Claude Code entschieden (bitte prüfen):**

- **Wer zahlt bei Instabil?** Aderlass kostet je Wurf einmal – auch, wenn Instabil ihn ausfallen lässt,
  und nur einmal, wenn er doppelt kommt. Ein ausgefallener Wurf verbraucht die Abklingzeit (die
  Animation läuft, es kommt nichts). Zwei Instabil-Runen addieren ihre Chancen.
- **Ein doppelter Wurf zählt als ein Wurf** (eine Abklingzeit, ein Blinkfeuer-Schuss); seine Kopie
  bringt die ganze Salve des Stabs (Schussrhythmus) noch einmal mit.
- **Aderlass** hält das Leben bei mindestens 1 (bei weniger als 1 Leben kostet er nichts), löst keine
  Treffer-Folgen aus (Hitzestau, Letzter Funke, Rachefeuer, Wartezeit der Barriere) und zeigt keine
  Schadenszahl.
- **Leitrune** wirkt auch, wenn ihre eigene Rune nicht zum Zauber passt (sie wirkt ja selbst nicht);
  eine Leitrune hebt auch eine Leitrune rechts daneben (die dann trotzdem nichts tut), es gibt keine
  Kette. Eine Wechsel-Rune als Leitrune wechselt kein Element.
- **Einzelgängerin:** „im Stab“ heißt in den Plätzen, die der Stab hat; Gefräßig zählt als eine Rune.
- **Glaskern/Gefräßig bei Runen, die nicht doppelt zählen** (Zielsuche, Verweilen, Überspannung,
  Blutmagie, Lebensquell, Sturmschritt, Glutbersten, Frost-/Blitzwechsel): eine Kopie, also auch nur ein Preis – sonst zahlte der
  Spieler doppelt für nichts. Bei Gefräßig bleibt dann nur der Nachteil, zwei Plätze zu belegen.
- **Blutpakt** nimmt seinen Lebenspreis je Kopie (Gefräßig/Glaskern zählen zweimal), eine Leitrune
  kostet nichts.
- **Spielerstärke:** Zuschläge aus Boni und Leitrune zählen nicht (`RuneLevel.power_level` nur mit
  Lehrmeister), doppelte Kopien auch nicht (Faktor einmal). Die Zeile „Schaden pro Sekunde“ im
  Runen-Fenster rechnet dagegen mit der wirkenden Stufe samt Zuschlägen.
- Ein Stab, der durch Bearbeiten der Datei eine Rune im von Gefräßig belegten Platz hat, wird nicht
  abgelehnt; dann wirken beide.

**Erwartete Simulationswerte:** unverändert (Referenzfiguren tragen keine verderbten Runen; die
Stärke einer Rune rechnet wie vorher mit Item-Stufe + Lehrmeister).

**Prüfpunkte im Spiel:**

- **Die Boni sind noch nicht erhältlich** (Verderben im Fenster: Etappe 9, Dev-Knopf: Etappe 10).
  Sichtbar ist jetzt nur: Im **Runen-Fenster** zeigt der Tooltip eines Platzes im **Kupferstab des
  Lehrmeisters** zusätzlich „Stufe 3 + 1 Lehrmeister = Stufe 4“ (bzw. „Stufe 1 + 1 Lehrmeister =
  Stufe 2“). Im Infokasten des Stabs im Lager unverändert „Stufe 3, wirkt als Stufe 4“.
- Mit dem vorhandenen Spielstand: Runen einsetzen, tauschen, herausnehmen wie bisher; Dungeon und
  Boss-Kampf wie vorher (Leben, Schaden, Abklingzeit).
- Sobald Stücke erhältlich sind: Aderlass – die HP sinken bei jedem Wurf um 1 %, nie unter 1;
  Instabil – etwa jeder siebte Wurf schießt zwei leicht gefächerte Feuerbälle, etwa jeder zehnte gar
  keinen; Glaskern – Treffer kosten sichtbar mehr Leben; Gefräßig – belegt zwei Plätze (der zweite
  blass mit Hinweis); Leitrune – der Tooltip der Rune rechts nennt „+ 1 Leitrune“.

**Risiken für die nächsten Etappen:**

- Glaskern in der Arena ist nur über die Domain (`PlayerVitals`) und die Übergabe des Lebens an den
  Zaubernden getestet (`attach`), nicht über einen ganzen Kampf mit Stück im Stab.
- Das Runen-Fenster (gesperrter Platz, Klick auf den Platz der gefräßigen Rune, Text der Leitrune)
  hat keinen eigenen Fenster-Test; ein misslungenes Einsetzen meldet „Rune wählen“ wie jeden anderen
  Fehlercode (im Code geprüft, nicht im Spiel).
- Etappe 9 (Fenster/Rahmen): Ein ausgefallener Instabil-Wurf hat noch kein eigenes Zeichen (kein
  „Verpuffen“); die Animation läuft, es kommt nichts. Ein kleiner Effekt würde helfen.
- Etappe 10 (Regeln-Fenster): Die sechs Boni, Herleitung und „Gefräßig belegt zwei Plätze“ erklären;
  die Schadenszahl unter Glaskern zeigt den Wert vor dem Zuschlag.
- `staff_loadout.gd` wächst (rund 300 Zeilen), `rune_socketing.gd` rund 320; beide weit unter der Grenze.

### Etappe 9: Juwelier-Fenster „Schwarzglut“ – Verderben und Zerlegen, Schauspiel je Ausgang, Rahmen der verderbten Runen, Töne, Verpuffen (04.12.2026)

Vorher `ui-ux-pro-max` befragt (Bestätigung vor unumkehrbaren Aktionen mit „Abbrechen“ im Fokus,
Animation mit Bedeutung und überspringbar, „Animationen reduzieren“ beachten, Kontrast 4,5 : 1).

**Fertig:**

- **`RuneCorruptionUiConfig`** (`src/config/runes/corruption/rune_corruption_ui_config.gd` + `.tres`,
  Gruppen Fenster, Ergebnis, Schauspiel, Rahmen, Verpuffen, `validate()` mit Platzhalter-, Dauer- und
  Anteil-Prüfung, Test): alle Texte, Zeiten, Farben und Maße des Fensters, des Schauspiels, des
  Rahmens und des Verpuffens. Akzentfarbe Glutrot `(0.95, 0.32, 0.36)` (rund 5,4 : 1 auf dem
  Fenstergrund; Regel 14).
- **Fenster „Schwarzglut“** (`src/features/rune_corruption/rune_corruption_panel.gd/.tscn`): öffnet
  aus dem Juwelier über die Nebenaktion „Schwarzglut…“ (links in der Knopfzeile) als `UiModal` wie das
  Prägen. Zwei Reiter (`UiTabs`) „Verderben“ und „Zerlegen“, oben rechts der Enzyklopädie-Knopf.
  Links die Runen im Lager (beim Zerlegen auch die verderbten mit Bonus im Namen, Runen unter Stufe 3
  gesperrt mit „(ab Stufe 3)“), rechts die Bühne, Schwarzglut-Stand, beim Verderben die fünf Ausgänge
  mit Chancen (aus den Gewichten, „Zerbricht“ in Gefahrenfarbe), die Warnung und die einzige
  Hauptaktion. Gesperrt nennt sie ihren Grund (Meldung aus `check_rune_corruption` bzw.
  `check_rune_dismantle`). Beides fragt nach („Abbrechen“ im Fokus, „Verderben“/„Zerlegen“ als
  DangerButton). Esc: erst Schauspiel überspringen, dann Rückfrage schließen, dann Fenster, dann Juwelier.
- **Schauspiel** (`RuneCorruptionShow`, rund 2,1 s, Klick oder Esc überspringt): Glut fließt ein,
  Risse laufen von der Mitte nach außen (Shader), die Rune pulsiert, dann je Ausgang:
  Zusatzbonus – Risse nehmen die Farbe des Bonus an, am Ende Rahmen mit Zeichen;
  Überladen – weißes Aufleuchten, die Stufenzahl springt auf die neue;
  Umformung – die alte Rune verblasst, die neue erscheint;
  Nichts – die Risse werden aschgrau und erlöschen fast;
  Zerbricht – die Rune zerspringt in Scherben, die fallen. Danach steht das Ergebnis als Text da
  (beim Bonus Name und Wirkung in seiner Akzentfarbe). Mit „Animationen reduzieren“ springt es sofort
  ans Ende, mit „Blitze reduzieren“ ist das Aufleuchten gedämpft.
- **Rahmen verderbter Runen** (`CorruptedRuneMark` + `corrupted_cracks.gdshader`): Rand in
  Dunkelkarmesin, glimmende Risse am Rand (Mitte mit dem Runenbild frei), unten rechts eine Raute in
  der Akzentfarbe des Bonus, bei zweischneidigen Boni zur Hälfte Glutrot. Ohne Bonus nur Rand und
  Risse. Zu sehen im Lager-Raster (`GridItemView`), in den Plätzen und der Auswahl des
  Runen-Fensters (`RuneIcon`, `RuneSlotButton`, `RuneListRow`, `RunePicker`) und auf der Bühne.
  Glimmen aus bei „Animationen reduzieren“.
- **Töne** (`SoundEvent.Id` angehängt, `audio_config.tres`): `RUNE_CORRUPTION_START`, je Ausgang
  `RUNE_CORRUPTION_BONUS/OVERLOAD/TRANSFORM/NOTHING/SHATTER`, `RUNE_DISMANTLED` (UI-Bus) und
  `CAST_FIZZLED` (SFX-Bus).
- **Verpuffen** (Nachtrag aus Etappe 8): Fällt ein Wurf durch Instabil aus, verpufft an der Stabspitze
  ein kleiner violetter Ring mit Rauch und Funken (`CastFizzle`, 0,5 s, Ton `CAST_FIZZLED`), im Dungeon
  (`DungeonSpellcaster`) und in der Arena (`PlayerSpellcaster`). `dungeon_world.gd` und
  `boss_arena.gd` unverändert.

**Bewusst anders als im PRD:**

- Das Fenster ist ein `UiModal` über dem Juwelier (wie „Prägen“), kein dritter Reiter im
  Juwelier-Fenster: Das Juwelier-Fenster ist bei 130 % schon voll, und Verderben braucht Platz für
  Bühne und Chancen.
- Der Enzyklopädie-Knopf zeigt bis Etappe 10 auf die Seite „Runen“ (eine eigene Seite
  „Schwarzglut“ kommt mit dem Regeln-Fenster).
- Das Zeichen des Bonus ist eine gezeichnete Raute in seiner Akzentfarbe (zweischneidig geteilt), kein
  Schriftsymbol: Ob die Schrift alle Symbole hat, ließ sich nicht prüfen.

**Von Claude Code entschieden:**

- Töne vorläufig aus vorhandenen Dateien: Start `a_rune_reverse`, Bonus `16_rare_drop`, Überladen der
  Level-Aufstieg, Umformung `a_rune_lit`, Nichts `e_chill`, Zerbricht `e_shatter`, Zerlegen
  `a_plate_crack`, Verpuffen `e_chill` – eigene Töne später nur in `audio_config.tres` eintragen.
- Auch Zerlegen fragt vorher nach (eine verderbte Rune mit gutem Bonus soll nicht aus Versehen weg sein).
- Nach dem Schauspiel bleibt das Ergebnis auf der Bühne stehen, bis der Spieler eine andere Rune
  wählt; die Liste aktualisiert sich trotzdem.
- Verpuffen in Violett (Farbe der Instabilität, deutlich anders als Feuer), klein, damit es im Kampf
  nicht stört.

**Prüfpunkte im Spiel:**

- Juwelier öffnen, „Schwarzglut…“: Reiter, Chancen-Zeilen, Warnung, gesperrte Hauptaktion ohne
  Schwarzglut mit Grund.
- Eine Rune verderben: Rückfrage („Abbrechen“ im Fokus), Schauspiel ansehen (Länge, Wirkung je
  Ausgang, Töne), einmal per Klick und einmal per Esc überspringen; danach den Rahmen der neuen Rune
  im Lager und im Runen-Fenster.
- Zerlegen: Runen unter Stufe 3 gesperrt, eine verderbte Rune zerlegen, „+1 Schwarzglut“.
- Einstellungen „Animationen reduzieren“ und „Blitze reduzieren“ mit dem Schauspiel.
- Instabil im Stab: ein ausgefallener Wurf verpufft sichtbar an der Stabspitze (Dungeon und Arena).
- Bei 130 % Oberfläche: Fenster passt, nichts abgeschnitten.

**Screenshots** (`%TEMP%\theendboss_screenshots\barriere_etappe9\`): `corrupt_*`, `confirm_*`,
`dismantle_*`, `show_bonus_*`, `show_overload_*`, `show_transform_1.85_*`, `show_nothing_2.0_*`,
`show_shatter_*`, `storage_1920x1080.png` (Rahmen im Lager), `mark_test.png` (Rahmen groß), je
1920×1080, teils 1280×720 und 130 %.

Hinweis zu den `show_*`-Bildern: Dort spielt ein Hilfsskript die Bühne mit „Durchbohren (Stufe 3)“,
während links Stufe 1 gewählt ist – daher „Stufe 3“ über „Durchbohren (Stufe 1)“ und am Ende kein
Name. Der echte Ablauf (Verderben → Rückfrage → Schauspiel → Ergebnis) steht in `real_bonus_*`
(1920×1080 bei 130 % und 1280×720) und `real_shatter_1920x1080.png`; `dismantle_1920x1080_ui130.png`
zeigt die längsten Zeilen beim Zerlegen. Nachtrag: Das Ergebnis „Zerbrochen“ steht in der
Gefahrenfarbe statt im grünen Akzent (Test).

**Risiken für die nächsten Etappen:**

- Der Rahmen ist im Lager bei 1×1-Feldern kräftig (viel Rot); ggf. `frame_width_share` oder
  `crack_clear_share` in der Config senken.
- Shader-Fehler zeigen sich nur in einem Lauf mit Fenster (headless nicht); im Screenshot-Lauf ohne
  Fehler.
- Etappe 10: Regeln-Fenster und eigene Enzyklopädie-Seite für Schwarzglut/Verderben.
- Töne vorläufig; bei schnellem Werfen mit Instabil kommt der Verpuff-Ton etwa bei jedem zehnten Wurf.
- Die Höhe des Fensters ist nur im Bild geprüft (130 % passt), nicht in einem Test.

### Etappe 10: Regeln-Fenster, Enzyklopädie, Dev-Werkzeuge, CHANGELOG, Abschluss (04.12.2026)

Vorher `check.ps1` voll laufen lassen (nach Etappe 9 fehlte ein ganzer Lauf): 10 464 Tests, 10 458 grün,
rot nur die zwei bekannten Budget-Tests in `test_reference_builds.gd`.

**Fertig:**

- **Neue Seite `InfoSection.Category.CORRUPTION` „Schwarzglut und Verderben“** (am Ende des Enums,
  Wert 36; Beschriftung in `DungeonInfoUiConfig.category_labels`; in `RULES_CATEGORIES`, also auch im
  Regeln-Fenster des Dungeons). `CorruptionInfoBuilder` (`src/domain/runes/`) baut: Schwarzglut
  (Beschreibung des Items, Boss-Sieg ab Stufe 3: 1, ab Stufe 4: 2, ohne Stufen 1; Elite 1 %, Goblin 10 %),
  Rune zerlegen (ab Stufe 3 → 1), Verderben (Regeln und die fünf Ausgänge mit Chance aus den Gewichten,
  „Zerbricht“ als Warnung), Zusatzboni (Anteil der Gruppen, Zahl der Boni und Chance eines bestimmten
  Bonus je Verderben: 40 % × 60 % ÷ 9 = 40 % × 40 % ÷ 6 ≈ 2,7 %), **je Bonus ein Abschnitt** unter seinem
  Namen in seiner Akzentfarbe („Gewöhnlich: …“/„Zweischneidig: …“ mit `describe()`, bei Elementgeprägt
  die Elemente), Runenstufen über 3 (Regeln und Rechenbeispiel aus `StaffLoadout.derive_level` und
  `RuneTexts.describe_level_derivation`: „Stufe 4 + 1 Lehrmeister + 1 Leitrune = Stufe 6“), Gold-Kugeln
  (3 Gold + 1 je Stufe).
- **Abschnitt „Barriere“** auf der Seite „Begriffe“ (Regeln-Fenster und Enzyklopädie-Kapitel
  „Begriffe“) und auf „Charakterwerte“ der Enzyklopädie: Schicht vor dem Leben, nach 4 s ohne Treffer
  25 % je Sekunde (in 4 s voll), Heilung füllt sie nicht, tödliche Mechaniken gehen vorbei, Quellen
  „Schutz“ (+5 je Feld, aus `frame_types.tres`) und Schildfunke.
- **Texte** in der neuen `CorruptionInfoConfig` (`src/config/runes/corruption/`, `.gd` + `.tres`,
  `validate()` mit Platzhalter-Prüfung, Akzentfarbe Glutrot wie das Fenster), angehängt an
  `RuneCorruptionConfig.info` (deren `validate()` meldet „info fehlt.“); sie verweist auf
  `barrier_config.tres` für Zahlen und Farbe der Barriere.
- **Sechs Begriffe** mit „i“ in `ability_list_ui_config.tres`: Barriere, Schwarzglut, Verderbt,
  Überladen, Wirkende Stufe, Leitrune.
- **Runen-Seite:** Jede Unterstützungs-Rune nennt auch Stufe 4 bis 6 („Stufe 4 (über Verderben und
  Zuschläge): …“, `RuneUiConfig.effective_level_line_format`), wie in Etappe 4 versprochen. Stufe 4
  gibt es durch Überladen als Item, 5 und 6 nur mit Zuschlägen.
- **Enzyklopädie:** Seite im Kapitel „Stäbe und Runen“ (`[34, 36]`). Ein Bonus gilt als gefunden,
  sobald ein Stück ihn trägt: `FoundItems.record` liest die Daten der verderbten Runen
  (`corruption_bonus_<id>` in `found_item_ids`, kein neues Feld) – so zählt auch ein Stück im Stab und
  ein vorhandener Spielstand beim Laden. Ungefundene Boni: nur ihr Abschnitt wird geschlossen
  (`FoundItems.get_hidden_corruption_bonus_names` als geschlossene Überschriften in
  `EncyclopediaScreen`), ihr Name wird **nicht** überall ersetzt.
- **Enzyklopädie-Knopf** im Fenster „Schwarzglut…“ zeigt auf die neue Seite.
- **Dev-Werkzeuge** im Debug-Item-Geber (Debug-Schublade, F2): Zeile „verderbte Rune“ mit Rune, Stufe 1–4
  und Bonus (Elementgeprägt je Element, auch „Kein Bonus“) → `GameState.add_debug_corrupted_rune` →
  `RuneCorruption.plan_debug_piece` (prüft Rune, Stufe bis `max_item_level`, Bonus und Element wie das
  Laden; `SAVE_INVALID_CORRUPTED_RUNES` sonst). Auswahl „Rahmen-Typ“ für die Rahmen-Knöpfe
  (`add_debug_equipment_to_storage(..., frame_type_id)`), z. B. „Schutz“ für die Barriere. „+10
  Schwarzglut“ gab es schon (Knopf je Stapel-Item).
- Tests: `test_corruption_info_builder.gd` (18), `test_game_state_corruption_dev.gd` (7), angepasst
  `test_dungeon_info_pages` (ARTWORK + 13), `test_rune_info_builder` (Stufe 4–6),
  `test_rune_corruption_window` (Knopf auf CORRUPTION). Rot gesehen nur für
  `test_corruption_info_builder` (Parse-Fehler: Seite, Config und `FoundItems`-Funktion fehlten), dann
  alle grün.

**Bewusst anders als im PRD:**

- **„Ausgang erzwingen“ nicht gebaut.** Der Geber legt jedes Ergebnis direkt ins Lager (Bonus,
  Überladen = Stufe 4, Nichts = ohne Bonus); nur das Schauspiel von Umformung und Zerbricht sieht man
  ausschließlich beim echten Verderben (10 Schwarzglut je Klick, Chancen 10 %). Ein erzwungener Wurf
  hätte `plan_corrupt` und das Fenster um einen Dev-Pfad erweitert.
- **„Barriere setzen“ als Rahmen-Typ-Auswahl** statt eines Schalters an der Figur: Die Barriere kommt
  aus den Endwerten (Regel 9); ein Schalter in Dungeon oder Arena hätte `dungeon_world.gd`/`boss_arena.gd`
  berührt. Mit „Schutz“-Rahmen läuft sie über den echten Weg.
- Der Abschnitt „Barriere“ steht auf „Begriffe“ (Regeln-Fenster) und „Charakterwerte“ (Enzyklopädie),
  nicht auf einer eigenen Seite „Figur“ (die es im Regeln-Fenster nicht gibt).
- Die Texte hängen an `RuneCorruptionConfig.info`, nicht am `GameContent` (985 von 1000 Zeilen).

**Von Claude Code entschieden (bitte prüfen):**

- **Die Zusatzboni zählen nicht zur Spielerstärke** (Faktor 1,0, Gewicht 0; offen aus Etappe 7). Wie
  vorgegeben: Neues zählt vorerst nicht; die Budget-Grenzen sind unberührt.
- Die Seite steht auch im **Regeln-Fenster des Dungeons** (Esc), weil verderbte Runen im Lauf wirken.
- Die Seite nennt die **Chance je Bonus** (rund 2,7 %), damit klar ist, wie selten ein bestimmter ist.
- Ungefundene Boni: **nur ihr Abschnitt ist „???“**; ihre Namen bleiben in Regeln und Begriffen lesbar
  (sonst würde z. B. der Begriff „Leitrune“ und das Rechenbeispiel unlesbar). Das Regeln-Fenster im
  Dungeon verdeckt wie bisher nichts.
- Farben der Begriffe: Barriere Arkan-Cyan, Schwarzglut/Verderbt/Überladen Glutrot, Wirkende Stufe und
  Leitrune Runen-Gold.

**Erwartete Simulationswerte:** unverändert (nur Texte, Enzyklopädie und Dev-Werkzeuge).

**Akzeptanzkriterien (PRD 9):**

1. Barriere mit „Schutz“, fängt vor dem Leben ab, bricht, lädt nach 4 s – per Test
   (`test_player_vitals_barrier`, Etappen 1/2, Dungeon und Arena); im Bild Etappe 2. **Daniels Blick.**
2. Schwarzglut aus vier Quellen, stapelbar – per Test (`test_black_ember_drop`, `test_rune_dismantle`,
   Etappe 3).
3. Verderben kostet 1 Schwarzglut, Chancen vorher, genau ein Ausgang – per Test (`test_rune_corruption`,
   `test_rune_corruption_window`, Etappen 6/9).
4. Einzelstück: einsetzen, herausnehmen, zerlegen, nicht verschmelzen/verderben – per Test
   (`test_corrupted_rune_socketing`, `test_rune_dismantle`, `test_rune_merge`, Etappen 5/6).
5. Stufe 4 neben Leitrune wirkt als 5, Herleitung im Runen-Fenster – per Test
   (`test_corruption_double_edged_bonuses`, `test_corruption_rune_levels`, Etappe 8). **Daniels Blick**
   auf den Tooltip.
6. Jeder der 15 Boni tut, was sein Text sagt – per Test je Bonus (Etappen 7/8); im Spiel nicht
   durchgespielt. **Daniels Spieltest** (jetzt mit dem Dev-Geber möglich).
7. Gold-Kugeln fallen, fliegen, werden am Ende gebucht – per Test (Etappen 7/8). **Daniels Blick.**
8. Alter Spielstand lädt ohne Verlust – per Test (Migration 27 → 28, Etappe 5).
9. Stärke der Referenzfiguren unverändert – `measure_ladder.gd -- 100 0` nach dieser Etappe Zeile für
   Zeile wie die Vorher-Messung aus Etappe 0 (Kein Gear 100 / EHP 100, Normales Gear 177 / 180, Viel
   gegrindet 218 / 180, Mittleres Gear 384 / 327, Deathknight-Gear 558 / 306, Endgear 850 / 1378 mit
   Talenten / 555); `dungeon_world.gd` 960 → 958, `boss_arena.gd` 961 → 959 Zeilen – erfüllt.
10. Alles Neue im Regeln-Fenster und in der Enzyklopädie – per Test (`test_corruption_info_builder`);
    die Seite selbst **nicht im Bild** angesehen. **Daniels Blick.**

`docs/sprites.md` und `docs/asset-lizenzen.md`: nichts nachzutragen – einziges neues Bild ist
`black_ember.png` (eingetragen in Etappe 3); Gold-Kugel nutzt `gold_coin.png` (Gold-PRD), Rahmen und
Barriere sind Shader, die Töne vorhandene Dateien (Etappe 9).

**Prüfpunkte im Spiel:**

- Dungeon, Esc → Regeln-Fenster: links die Seite „Schwarzglut und Verderben“ (ganz unten); Chancen,
  15 Boni in ihren Farben, Rechenbeispiel „Stufe 4 + 1 Lehrmeister + 1 Leitrune = Stufe 6“. Seite
  „Begriffe“: Abschnitt „Barriere“ und die sechs neuen Begriffe mit „i“. Seite „Stäbe und Runen“: je
  Rune die Zeilen „Stufe 4 bis 6 (über Verderben und Zuschläge)“. Bei 130 % Oberfläche: nichts
  abgeschnitten.
- Enzyklopädie → „Stäbe und Runen“: zweiter Reiter „Schwarzglut und Verderben“, alle Boni als „???“;
  dann mit dem Dev-Geber eine Rune mit „Leitrune“ geben → Abschnitt „Leitrune“ erscheint.
  „Charakter und Werte“: Abschnitt „Barriere“.
- Juwelier → „Schwarzglut…“ → Knopf „Enzyklopädie“ oben rechts öffnet die neue Seite.
- Debug-Schublade (F2), Debug-Item-Geber: Zeile mit drei Auswahlen und „[Verderbt] ins Lager“ (z. B.
  Schwere Glut, Stufe 4, Gefräßig) → Stück im Lager mit Rahmen, im Runen-Fenster einsetzen. Auswahl
  „Rahmen-Typ: Schutz“, dann einen Rahmen-Knopf → Rahmen im Lager mit Typ „Schutz“, ins aktive Raster
  um Items legen → Barriere im Charakter-Screen und als Balken im Kampf.

**Testlauf** (`check.ps1`): 10 489 Tests, 10 483 grün, rot nur die zwei bekannten Budget-Tests in
`test_reference_builds.gd`; gdformat und gdlint sauber.

**Risiken / offen:**

- Der Debug-Item-Geber hat für die neue Zeile keinen eigenen Fenster-Test (die Logik dahinter ist
  getestet); die Zeile steht über dem Knopf-Raster.
- Offen aus Etappe 8: Die Schadenszahl an der Figur unter Glaskern zeigt den Wert vor dem Zuschlag
  (+15 %); die Seite erklärt den Zuschlag, die Zahl nicht.
- Der Text des Begriffs „Wirkungsbereich“ (älter) nennt „Glutbersten“; in der Enzyklopädie wird das
  bei ungefundener Rune zu „???“ (nicht neu, nur bemerkt).
- PRD 4 (Berufung, Barriere im Baum) baut auf der Barriere und der Schwarzglut auf; die Texte der
  Barriere stehen in `CorruptionInfoConfig` und sollten dort ergänzt werden, wenn neue Quellen kommen.

## Berufungen, Schlüsselknoten und Meisterschaften (PRD_Berufungen_Passivbaum, Build-Vielfalt Teil 4, ab 03.12.2026)

### Etappe 0: Erstsiege, Themen der Cluster, Dopplungen der Meisterschaften, Vorher-Messung (04.12.2026)

**Stand:** nur gelesen und gemessen, kein Code geändert.

**Erstsiege je Boss und Stufe aus `boss_records`:**

- `BossRecord` speichert je Boss nur `highest_cleared_tier` (0 = keine), keine Liste der Stufen.
  Ein Sieg hebt den Wert auf `max(alt, Stufe)` (`BossRecord.add_result`).
- Stufen lassen sich im Spiel nicht überspringen: Wählbar ist höchstens `highest_cleared_tier + 1`
  (`BossTierCalc.get_highest_unlocked_tier`). Wer Stufe 3 geschafft hat, hat also auch 1 und 2
  geschafft. **Daraus folgt: Berufungspunkte = Summe von `highest_cleared_tier` über alle Bosse.**
  Einschränkung: `GameState.record_boss_result` selbst nimmt jede Stufe von 1 bis zur letzten an;
  nur die Auswahl im Spiel sorgt für die Reihenfolge. Geprüft: Einziger Aufrufer ist
  `BossRunBooking` mit der Stufe des Kampfs; kein Dev-Schalter schreibt `highest_cleared_tier`. Ein
  übersprungener Sieg (nur denkbar über Code/Tests) würde als alle Stufen darunter zählen.
- Der Archivar hat keine Stufen (`tiers` leer); `_get_boss_tier_count` gibt dann 1, ein Sieg bucht
  Stufe 1 → `highest_cleared_tier` 1 → **ein Punkt**, wie im PRD.
- Alte Spielstände: `SaveMigration` setzt `highest_cleared_tier = 1` für Bosse mit Sieg; sie
  bekommen also je besiegtem Boss einen Punkt.
- **Freischaltung:** „erster Sieg über den Deathknight“ = `boss_records["deathknight"].highest_cleared_tier > 0`
  (`boss_id` „deathknight“ laut `deathknight_encounter_config.tres`; wie `DungeonProgress` und
  `SkillRuneGrant`, nicht `wins`, siehe PRD 2 Etappe 0).
- **Zahl für F1:** Warlock, Deathknight und Seelenhirte haben je 4 Stufen (`*_tiers.tres`), dazu der
  Archivar: **höchstens 13 Punkte, 6 vergebbar**. Im Moment der Freischaltung hat der Spieler
  mindestens 2 (Warlock 1 + Deathknight 1; nach dem Fahrplan kommt der Warlock vorher), geschätzt
  3–4, wenn er vorher schon Warlock-Stufen 2/3 geschafft hat (Schätzung, nicht gemessen). 6 Punkte z. B. mit Warlock 1–4 und
  Deathknight 1–2, oder Warlock 1–3, Deathknight 1–2, Archivar. Das passt zum Tempo „Kernregel nach
  einigen Stufen“; F1 bleibt bei „je Boss und Stufe ein Punkt, höchstens 6 vergebbar“.
- **Für Etappe 2:** „Neustart (Statistiken behalten)“ setzt die Stufen auf 0
  (`BossRecord.without_cleared_tiers`) – die Punkte fallen dann unter die Vergabe. Die Vergabe muss
  beim Lesen auf die verfügbaren Punkte gekürzt werden (wie `PassiveAllocation.keep_connected` beim
  Baum), sonst wirkten Knoten ohne Punkte. Beide Resets sollten die Berufung mit zurücksetzen.

**Zuordnung der 24 vorhandenen Cluster zu den Themen (5.4), geprüft gegen `passive_tree.tres`:**

| Thema | Vorhandene Cluster (großer Knoten, Werte) | Neu (Etappe 5) |
|---|---|---|
| Angriff | glut (Glutkern: Angriff, Krit-Schaden), wucht (Wucht: Angriff, Krit-Schaden), inferno (Inferno: Angriff), opfer (Opfergabe: Angriff, Leben) | grosswild, schwarmbrecher |
| Krit | krit (Scharfes Auge), henker (Henkersblick) | – |
| Leben | leben (Zähes Blut), panzer (Dickes Fell), festung (Festung) | schutzwall |
| Erneuerung | erneuerung (Regeneration, Leben), raub (Blutdurst: Lebensraub), blutrausch (Lebensraub, Krit-Chance), ausdauer (Langer Atem: Regeneration, Tempo), quell (Regeneration), seele (Seelenhunger: Lebensraub, Krit-Chance) | – |
| Tempo | tempo (Leichtfuß), fokus (Abklingzeit), sammler (Aufsammelradius, Tempo), sturm (Sturmruf: Abklingzeit, Tempo), windlauf (Tempo, Geschosstempo) | – |
| Geschosse | geschosse (Zielwasser), meisterschuetze (Meisterschütze) | – |
| Flächen | flaechenglut (Flächenglut), feuersbrunst (Feuersbrunst) | weitblick |
| Elemente | **keiner** | raureif, gewitter, siechtum |

Alle 24 IDs kommen genau einmal vor (4 + 2 + 3 + 6 + 5 + 2 + 2 + 0 = 24), keiner
fehlt. Grenzfälle, bewusst wie im PRD gelassen: wucht (Krit-Schaden) bei Angriff, blutrausch
und seele (Krit-Chance) bei Erneuerung, ausdauer und windlauf (Tempo) bei Erneuerung bzw. Tempo – ihr
Hauptwert entscheidet. **„Elemente“ hat bis Etappe 5 keinen Cluster**, die drei Meisterschaften dort sind
vorher nicht wählbar. Krit und Geschosse haben nur je zwei Cluster (Krit innen und außen, Geschosse in der Mitte
und außen) – erreichbar, aber eine schmale Auswahl.

**Dopplungs-Prüfung der 24 Meisterschaften** gegen Talente (Feuerball-Baum), Kunstwerke (16), Karten
(Lauf-Upgrades, Wandlungen, Verschmelzungen), Runen (PRD 2, auch Tausch-Runen), Zusatzboni verderbter Runen
(PRD 3), Stab-Eigenschaften, Relikte, Schlüsselknoten, Rahmen-Typen, Zustände (PRD 1) und die
Berufungen/Schlüsselknoten dieses PRDs. Maßstab: **Dopplung** = gleiche Wirkung mit gleichem Auslöser
(→ ersetzen); **ähnlich** = gleiche Wirkung mit anderer Reichweite/Bedingung oder gleicher Auslöser mit
anderer Wirkung (→ bleibt, notiert).

| Thema | Meisterschaft | Urteil | Gegenstück |
|---|---|---|---|
| Angriff | A: jeder fünfte Wurf +50 % | ähnlich | Muster „jeder n-te“ wie Zwillingsfeuer/Glutkern/Zwillingsdocht, aber Schaden statt Zusatzschuss |
| Angriff | B: +15 % bei vollem Leben | keine | Gegenteil von Letzte Glut/Schmerzrausch; Erstschlag meint das Leben des **Gegners** |
| Angriff | C: +1 % je Gegner im Umkreis 200, ≤ 15 % | ähnlich | Flächen B (Gegner in der Fläche) – andere Zählung |
| Krit | A: nach Krit nächster Wurf 20 % schneller | **Dopplung** | Kunstwerk **Krit-Glut** (Krit verkürzt laufende Abklingzeiten) |
| Krit | B: Treffer ohne Krit +2 Punkte Krit-Chance bis zum Krit | keine | – |
| Krit | C: +15 % Krit-Schaden gegen Gegner mit Zustand | ähnlich | Schock (mehr Krit-Schaden gegen Geschockte), Sturmrufer A2 – C gilt für jeden Zustand und stapelt |
| Leben | A: unter 30 % Leben −20 % Schaden | ähnlich | Glutpanzer (−15 % immer), Letzter Funke (andere Wirkung unter Schwelle) |
| Leben | B: Level-up im Lauf heilt 20 % | keine | Glutherz/Verschnaufpause heilen über Karten; **wirkt nur im Dungeon** (im Boss-Kampf gibt es keine Level-ups) |
| Leben | C: 5 % des Lebens zusätzlich als Barriere | keine | Blutmagier B1, Rahmen Schutz geben flache Barriere |
| Erneuerung | A: doppelte Regeneration nach 3 s ohne Schaden | ähnlich | Trollblut (immer doppelt, ohne Lebensraub), Auslöser wie Hitzestau |
| Erneuerung | B: Brand-Takte mit vollem Lebensraub | keine | heute Faktor 0,1 (`StatusEffectConfig.burn_lifesteal_coefficient`) |
| Erneuerung | C: Kill heilt 0,5 %, ≤ 5×/s | **Dopplung** | Zusatzbonus **Blutquell** (Kill heilt %, höchstens n-mal je Sekunde), Glutherz |
| Tempo | A: nach Blink 2 s +20 % Tempo | keine | Blink-Effekte (Blinkfeuer, Spiegelbild, Phasenglut) wirken anders |
| Tempo | B: EP-Kugel −2 % laufende Abklingzeit, ≤ 5×/s | ähnlich | Funkenseelen (EP-Kugel → Funken), Krit-Glut (Wirkung); **wirkt nur im Dungeon** |
| Tempo | C: in Bewegung −5 % Abklingzeit, im Stand +5 % Schaden | **Dopplung** | Talente **Feuertanz** (in Bewegung −5 % Abklingzeit) und **Ruhige Hand** (im Stand mehr Schaden); dazu Rune Sturmschritt, Schlüsselknoten Ruhepol |
| Geschosse | A: +20 % gegen das erste Ziel | keine | – |
| Geschosse | B: nach 300 px Flug 30 % größer | ähnlich | Talent Sonnenwende (nur Sonnenfeuer, +10 % Größe), Weitschuss (Schaden je Flugstrecke) |
| Geschosse | C: Fehlschuss erstattet 30 % Abklingzeit | keine | im Dungeon (Zielautomatik) selten, im Boss-Kampf spürbar |
| Flächen | A: innere Hälfte +15 % | ähnlich | Pulsschlag (Mitte voll), Strudel/Sammellinse – passt dazu, keine Dopplung |
| Flächen | B: +3 % je Gegner über dem dritten, ≤ 30 % | ähnlich | Angriff C |
| Flächen | C: Auren ticken 10 % schneller | ähnlich | Rune Pulsieren (Fläche lädt schneller, kleiner), Karte Herzschlag |
| Elemente | A: Zustände halten 30 % länger | ähnlich | Zusatzbonus Nachbrenner (nur ein Zauber, Zufall beim Verderben), Pyromant A1, Sturmrufer A1 |
| Elemente | B: zwei verschiedene Zustände +15 % | ähnlich | Schlüsselknoten Gleichklang (gleiches Thema: Elemente mischen macht anfälliger), Talent Versengen |
| Elemente | C: erster Treffer auf Gegner ohne Zustand +25 % | **Dopplung (praktisch)** | Zusatzbonus **Erstschlag** (+% gegen Gegner mit vollem Leben): Jeder Feuer-Treffer legt Brand, „ohne Zustand“ heißt fast immer „noch nicht getroffen“ |

**Von Claude Code entschieden (Ersatz für die vier Dopplungen, umgesetzt in Etappe 7; das PRD bleibt
unverändert):**

- **Krit A** → „Kritische Treffer legen ihren Zustand mit +50 % Zustandsstärke auf.“ Verbindet Krit-Builds
  mit den Elementen, gibt es nirgends.
- **Erneuerung C** → „+20 % erhaltene Heilung (Regeneration, Lebensraub, Kill-Heilungen); Heilungsreduktion
  rechnet danach.“ Gilt in Dungeon und Boss-Kampf, gibt es nirgends.
- **Tempo C** → „Die Abklingzeit des Blinks ist 20 % kürzer.“ Reine Beweglichkeit, wirkt überall; bisher
  senkt nur die allgemeine Abklingzeit-Verringerung den Blink.
- **Elemente C** → „+25 % Zustandsstärke gegen Elite und Bosse.“ Andere Größe als Großwild (Schaden), macht
  Zustände dort stark, wo sie heute am wenigsten bringen.

**Weitere Punkte für Etappe 7:**

- Leben B und Tempo B wirken nur im Dungeon; die Wahl-Karte muss das sagen („Nur im Dungeon“), oder sie
  bekommen im Boss-Kampf einen Ersatz. Vorschlag: so lassen und kennzeichnen.
- Der Name **„Meisterschaft“ ist im Code schon vergeben**: `src/config/mastery/`, `MasteryNodeDef`,
  `get_mastery_effects` sind die Feuerball-**Talente**. Die neuen Klassen brauchen einen eigenen Namen
  (Vorschlag: `PassiveMasteryThemeDef` wie im PRD, Domain `PassiveMastery…`), und die Texte im Spiel
  dürfen „Talent“ und „Meisterschaft“ nicht vermischen.

**Vorher-Messung** (`godot --headless --path . -s res://tools/measure_ladder.gd -- 100 0`, nur die
Stärke-Tabelle): Zeile für Zeile gleich der Messung aus PRD 3 Etappe 0:

| Figur | Stärke | mit Talenten | DPS | EHP | Grundwerte | Ausrüstung | Passivbaum | Talente | Stab und Runen |
|---|---|---|---|---|---|---|---|---|---|
| Kein Gear | 100 | 100 | 2.10 | 100 | 100,0 % | 0,0 % | 0,0 % | 0,0 % | 0,0 % |
| Normales Gear | 177 | 186 | 4.02 | 180 | 53,9 % | 26,5 % | 10,5 % | 3,6 % | 5,5 % |
| Viel gegrindet | 218 | 229 | 6.12 | 180 | 43,7 % | 24,2 % | 21,6 % | 3,2 % | 7,3 % |
| Mittleres Gear | 384 | 467 | 13.99 | 327 | 21,4 % | 46,4 % | 15,0 % | 9,9 % | 7,3 % |
| Deathknight-Gear | 558 | 678 | 31.52 | 306 | 14,8 % | 51,9 % | 12,0 % | 8,7 % | 12,8 % |
| Endgear | 850 | 1378 | 71.76 | 555 | 7,3 % | 50,5 % | 11,8 % | 17,1 % | 13,3 % |

**Prüfpunkte im Spiel:** keine – nichts geändert.

### Etappe 1: PassiveRuleDef, CharacterRules, Weitergabe an Lauf und Arena (04.12.2026)

**Fertig:**

- `PassiveRuleDef` (`src/config/meta/passive_rule_def.gd`): Basisklasse einer Regel der Figur
  außerhalb von Fähigkeiten, ohne eigene Wirkung, mit `validate()`. Die Regeln selbst
  (`DamageOverTimeIntakeRule`, `LifeCapRule`, `LifeToBarrierRule`, `EmptySlotDamageRule`, die
  Kernregeln der Berufungen) kommen als Unterklassen in Etappe 3 und 6.
- `PassiveNodeBonus.rules: Array[PassiveRuleDef]` (Gruppe „Regeln“): zählt für `is_empty`,
  `validate` meldet leere Einträge und die Probleme jeder Regel, eine Beschreibung ist mit Regeln
  Pflicht (wie mit Effekten). `PassiveNode.rules` übernimmt sie in `apply_bonus` – für kleine,
  große, Schlüssel- und Wegknoten.
- `PassiveAllocation.collect_rules` sammelt die Regeln der vergebenen (mit dem Start verbundenen)
  Knoten; `CharacterRules` (`src/domain/meta/character_rules.gd`, unveränderlich: `create`,
  `create_empty`, `is_empty`, `get_rules`) hält sie. `GameState.get_character_rules()` baut es
  (leer ohne Spiel).
- Weitergabe: `DungeonWorld` und `BossArena` holen die Regeln einmal beim Anlegen
  (`_character_rules`, je Lauf bzw. Kampf eine neue Instanz: `Main` instanziiert die Vollbild-Szene
  beim Öffnen und ersetzt sie bei „Wiederholen“; zum Passivbaum wird sie geschlossen), nicht bei
  `stats_changed`. Noch liest sie niemand. Die Simulationen und `PlayerPower` bekommen vorerst keine
  Regeln (**von Claude Code entschieden**; PRD 5.7 nimmt nur Berufung, Schwellen und
  Meisterschaften aus der Messung – ob Schlüsselknoten mit Regeln in die Simulation gehören, klärt
  Etappe 6).
- Tests: `test_passive_node_bonus_rules.gd` (5), `test_character_rules.gd` (5, darunter: kein Knoten
  des echten Baums gibt eine Regel), `test_game_state_character_rules.gd` (4),
  `test_dungeon_world_character_rules.gd` (2) und `test_boss_arena_character_rules.gd` (2) – die
  beiden letzten tragen eine Test-Regel (`CharacterRulesFixture.MarkerRule` am großen Knoten von
  „glut“) über den echten `GameState` bis in Lauf und Arena. Rot gesehen hat nur
  `test_game_state_character_rules.gd` (`get_character_rules` fehlte); Bonus, Knoten und Sammeln waren
  vor ihren Tests geschrieben, die Tests für Lauf und Arena liefen erst nach dem Anschluss.
- Volle Testsuite (`tools/check.ps1`): 10507 Tests, 10501 grün, 4 Risky/Pending, 2 rot (die bekannten
  in `test_reference_builds.gd`); gdformat und gdlint sauber.

**Bewusst anders als im PRD:**

- `CharacterRules` sammelt heute nur den Passivbaum; die Berufung kommt mit ihrem Zustand in Etappe 2
  dazu (`create` nimmt eine einfache Liste, an die sie angehängt wird).
- Die Regeln liegen in Lauf und Arena als eigenes Feld, nicht an `PlayerVitals` oder dem
  Treffer-Rechner: Wer sie in Etappe 3/6 braucht (Leben, Treffer, Zustände, Zaubern), bekommt dieselbe
  Instanz von der Welt gereicht.
- Keine Abfragen je Regel-Art: Die kommen mit den Regeln, die sie brauchen.
- Zeilen: `dungeon_world.gd` bleibt bei 958 (Kopf-Kommentar mit verwaister Zeile „dünn:“ neu
  umbrochen), `boss_arena.gd` bei 959 (eine Leerzeile in `_update_life` entfernt);
  das neue Feld hat deshalb keinen eigenen `##`-Kommentar. `BossArena` hat keine neue öffentliche
  Funktion.

**Von Claude Code entschieden:** keine Spielentscheidung in dieser Etappe. Technisch: Regeln wirken nur
von vergebenen und mit dem Start verbundenen Knoten (wie Werte und Effekte), in der Reihenfolge der
Vergabe; gleiche Regeln zweier Knoten bleiben beide in der Liste.

**Erwartete Simulationswerte:** unverändert. `measure_ladder.gd -- 100 0` nachher Zeile für Zeile
gleich der Vorher-Messung (Etappe 0).

**Prüfpunkte im Spiel:** keine – im Spiel ist nichts sichtbar und nichts ändert sich (kein Knoten
gibt bisher eine Regel). Höchstens: Dungeon und Boss-Kampf starten wie bisher.

### Etappe 2: Berufungen Logik – Katalog, Stand, Punkte, Wählen, Vergeben, Wechseln, Spielstand (04.12.2026)

**Fertig:**

- Config (`src/config/meta/vocations/`): `VocationCatalog` (Berufungen, `unlock_boss_id` "deathknight",
  `max_allocatable_points` 6, `change_cost_black_ember` 3), `VocationDef` (ID, Name, Satz für die Karte,
  `accent_color`, `portrait` leer bis Etappe 4, Knoten) und `VocationNodeDef` (ID, Name, Text,
  `parent_id`, `is_core`, `bonus: PassiveNodeBonus`). `validate()` prüft Werte und den Baum (IDs
  eindeutig, genau ein Anfang, Vorgänger vorhanden, keine Schleife, mindestens eine Kernregel, an einer
  Kernregel hängt nichts). Der Katalog hängt an `MetaProgressionConfig.vocations` (nicht am `GameContent`,
  985 von 1000 Zeilen).
- `vocation_catalog.tres`: Pyromant, Sturmrufer, Blutmagier mit je 8 Knoten (Namen und Texte aus PRD 4.2–4.4,
  Stamm → Stamm → Gabel A/B → Kernregel). **Die Knoten wirken noch nicht** (`bonus` leer, kommt in Etappe 3).
- Domain: `VocationState` (gewählte Berufung + Knoten in Vergabe-Reihenfolge, `to_dict`/`from_dict`),
  `VocationAllocation` (`count_earned_points` = Summe `highest_cleared_tier`, `is_unlocked`,
  `get_allocated` = gekürzte Vergabe, `get_available_points`, `collect_rules`, `plan_choose`,
  `plan_allocate`, `plan_refund`, `plan_change`), `VocationPlan` (Stand danach, Schwarzglut-Kosten).
- Fehlercodes: die fünf aus dem PRD (`VOCATION_LOCKED`, `VOCATION_NO_POINTS`, `VOCATION_NODE_NOT_REACHABLE`,
  `VOCATION_CORE_EXCLUSIVE`, `VOCATION_CHANGE_NO_CURRENCY`) und sechs weitere: `VOCATION_UNKNOWN`,
  `VOCATION_NOT_CHOSEN`, `VOCATION_ALREADY_CHOSEN`, `VOCATION_NODE_ALREADY_ALLOCATED`,
  `VOCATION_NODE_NOT_ALLOCATED`, `VOCATION_REFUND_DISCONNECTS`. Reihenfolge der Prüfungen steht an jeder
  `plan_*`-Funktion.
- `GameState`: `is_vocation_unlocked`, `get_vocation`, `get_allocated_vocation_nodes`,
  `get_available_vocation_points`, `choose_vocation`, `allocate_vocation_node`, `refund_vocation_node`,
  `change_vocation` (nimmt 3 Schwarzglut aus Taschen und Lager, ein `_commit` mit Besitz und Berufung).
  Alles liest die gekürzte Vergabe. `get_character_rules()` hängt die Regeln der vergebenen Berufungsknoten
  hinter die des Passivbaums. Kein eigenes Signal: `meta_progression_changed` meldet die Änderung.
- Spielstand **Schema 29**: `meta_progression.vocation` = `{"vocation": "", "nodes": []}`, Migration 28 → 29
  (idempotent), falsche Form → `SAVE_INVALID_META_PROGRESSION`. `MetaProgressionState._copy` trägt die
  Berufung mit (sonst hätte jedes `with_kill_count` nach einem Lauf sie gelöscht; Test).
- Tests (alle rot gesehen – Klassen fehlten –, dann grün): `test_vocation_allocation.gd` (18),
  `test_vocation_change.gd` (10), `test_vocation_state.gd` (4), `test_vocation_catalog.gd` (7, lädt die
  .tres, 6 Punkte erreichen in jeder Berufung genau eine Kernregel, jede Kernregel 5 Knoten tief),
  `test_save_vocation.gd` (7), `test_game_state_vocations.gd` (12). Nachgezogen: Schema-Zahl in
  `test_save_data.gd` (der Schema-28-Test in `test_save_corrupted_runes.gd` ist entfallen, wie beim Schritt
  27 → 28), Feld `vocation` in den Dokument-Erwartungen von `test_save_meta_progression/_loot_pity/_first_iron`,
  `test_meta_progression_configs.gd` (meldet fehlende `vocations`).

**Bewusst anders als im PRD:**

- Mehr Fehlercodes als die fünf im PRD (siehe oben): sonst hätten z. B. „schon vergeben“ und „unbekannter
  Knoten“ keinen eigenen Code.
- `VocationNodeDef` hat eigenen Namen und Text; der `bonus` (`PassiveNodeBonus`) ist bis Etappe 3 leer
  erlaubt. Etappe 3 sollte ihn zur Pflicht machen.
- Neu ist `plan_refund` (das PRD nennt nur „Umverteilen kostet nichts“ und „Zurücknehmen wie im Passivbaum“).
- Der Katalog hängt an der `MetaProgressionConfig`, nicht direkt am `GameContent` (Zeilengrenze).

**Von Claude Code entschieden (bitte prüfen):**

- **Beide Resets im Profil leeren die Berufung ganz** (Wahl und Knoten), auch wenn die Config das Level
  behalten ließe: Die Boss-Stufen beginnen dort wieder bei 0, die Berufung ist danach wieder gesperrt und die
  erste Wahl wieder kostenlos. Das weicht von der Vorgabe „Wahl der Berufung bleibt“ für den Neustart ab und
  folgt der Notiz aus Etappe 0 („beide Resets sollten die Berufung mit zurücksetzen“). Grund: Der Neustart
  leert auch das Inventar samt Schwarzglut – eine behaltene Wahl säße fest, bis der Spieler wieder 3
  Schwarzglut findet; so ist die neue Wahl nach dem Deathknight kostenlos. „Wahl bleibt“ gilt nur fürs Kürzen
  (fehlende Punkte nehmen Knoten zurück, nicht die Wahl). „Charakter-Level zurücksetzen“ lässt die Berufung stehen (sie hängt nicht am
  Level).
- **Kürzen beim Lesen:** Fehlen Punkte, fallen die zuletzt vergebenen Knoten zuerst weg, die Wahl bleibt. Ohne
  Freischaltung (Deathknight-Stufe 0) gibt es 0 Punkte, also wirkt kein Knoten.
- **Eine Berufung, die es im Inhalt nicht mehr gibt,** zählt als keine (der Spielstand lädt trotzdem, keine
  Ablehnung in `SaveContentCheck`); die nächste Wahl ist dann kostenlos.
- **Wechsel auf dieselbe Berufung** wird abgelehnt (`VOCATION_ALREADY_CHOSEN`) und kostet nichts. Eine zweite
  „erste Wahl“ wird ebenso abgelehnt; der Wechsel geht nur über `change_vocation` (mit Preis).
- **Punkte über 6** (bis 13 möglich) bringen nichts mehr; der Spielstand speichert keine Punkte.
- **IDs** (stehen ab jetzt im Spielstand, nie umbenennen): Berufungen `pyromant`, `sturmrufer`, `blutmagier`;
  Knoten deutsch wie die Cluster, z. B. `zuendfunke`, `scheiterhaufen`, `feuertod`, `sturmfront`,
  `donnerschlag`, `schmerzrausch`, `ueberfluss`.
- **Akzentfarben** (Regel 14): Pyromant Zinnoberrot `(0.89, 0.26, 0.2)`, Sturmrufer Stahlblau
  `(0.33, 0.52, 0.78)` (dunkler als das Eisblau des Deathknight; das Gelb kommt im Fenster dazu), Blutmagier
  Dunkelrot `(0.62, 0.1, 0.16)`. Das Dunkelrot taugt auf dunklem Grund nicht als Textfarbe (Kontrast) – das
  Fenster (Etappe 4) nutzt es nur für Schein und Rahmen.
- Die Schwarzglut für den Wechsel kommt wie beim Verderben aus Taschen und Lager (`ItemHoldings.with_taken`).

**Erwartete Simulationswerte:** unverändert – kein Knoten gibt Werte, nichts fließt in die Endwerte oder
`PlayerPower` (nicht neu gemessen; die Referenzfiguren-Tests laufen unverändert).

**Prüfpunkte im Spiel:** nichts sichtbar (Fenster und Navigation kommen in Etappe 4). Einziger Punkt: Ein
vorhandener Spielstand lädt wie bisher (er wird beim nächsten Speichern als Schema 29 geschrieben).

**Testlauf** (`check.ps1`, zweiter Lauf nach allen Änderungen): 10 564 Tests, 10 558 grün, 4 Risky/Pending, rot nur die
zwei bekannten Budget-Tests in `test_reference_builds.gd`; gdformat und gdlint sauber. (Der erste Lauf fand noch
`test_game_content.gd`, das die neue Meldung „vocations fehlt.“ nicht kannte.)

**Hinweis:** Der Logik-Commit allein ist rot (Katalog-Tests und „vocations fehlt.“ brauchen die `.tres` aus dem
folgenden Config-Commit), wie bei Barriere Etappe 10.

**Risiken für die nächsten Etappen:**

- Etappe 3: Werte der Berufungsknoten müssen in die Endwerte „im Kampf“, aber nicht in die gemessene Stärke
  (PRD 5.7); `_final_stats_may_have_changed` kennt die Berufung noch nicht – ein Vergeben löst bisher kein
  `stats_changed` aus.
- Etappe 4: Das Fenster braucht noch „Nächster Punkt: <Boss> Stufe n“ (eine Abfrage über die Stufen-Configs)
  und den Sperrgrund mit Boss-Namen; die Fehlermeldung „Berufungen sind noch gesperrt.“ nennt ihn nicht.
- Etappe 9: Dev-Werkzeuge (freischalten, Punkte setzen) fehlen noch; Punkte kommen nur aus `boss_records`.

### Etappe 3: Die 24 Knoten wirken – Werte, Effekte, zehn Regeln, Kernregeln in Dungeon und Arena (04.12.2026)

**Fertig:**

- Jeder Knoten hat jetzt einen Pflicht-`bonus` (`VocationNodeDef.validate`: „bonus fehlt“) mit den Startwerten aus
  PRD 4.2–4.4. Werte: Zündfunke `status_power` +0,1, Funkenflug `area_of_effect` +0,15, Wolkenläufer
  `move_speed` +5, Wetterleuchten `crit_chance` +0,03, Schneller Schlag `cooldown_reduction` +0,05, Dickes Blut
  +8 % Leben (Prozent-Wert), Durst `lifesteal` +0,005, Blutschild `barrier` +10. Effekte: Heiße Hand +8 % Schaden
  für Feuer-Fähigkeiten, Aufgeladen +8 % für Blitz (`DamageBonusEffect` mit Tags).
- Zehn neue Regeln (`src/config/meta/rules/`, je `validate`): `ConditionBoostRule` (Trockenes Holz +1000 ms Brand,
  Glutnest +15 % Brandschaden, Dauerstrom +2000 ms Schock, Überspannt +10 Punkte Schock-Krit-Zuschlag),
  `BurnStackRule` (Scheiterhaufen), `BurningTargetDamageRule` (Brandbeschleuniger 10 %),
  `BurningDeathExplosionRule` (Feuertod 10 % / 110 px / Lebensraub-Faktor 0,5), `ShockSpreadRule` (Sturmfront
  2 Ziele / 180 px), `ThunderStrikeRule` (Donnerschlag jeder 10. Treffer / 150 % / 70 px / höchstens 2 je s),
  `LowLifeRule` (Wundfieber +10 % Schaden, Zähne zeigen +20 % Lebensraub, je unter 50 % Leben),
  `MissingLifeDamageRule` (Schmerzrausch +1 % je 2 % fehlendes Leben), `BarrierRechargeRule` (Gerinnung +20 %),
  `OverhealBarrierRule` (Überfluss bis 30 % des Lebens).
- `CharacterRules` fasst sie einmal zusammen (`boost_status`, `get_hit_damage_factor`, `get_lifesteal_factor`,
  Barriere, Kernregeln). Dieselbe Instanz geht an `PlayerVitals` und an die Treffer.
- Dungeon: `DungeonRuleEffects` (neu) hinter `DungeonHitApplier.attach_player`. Arena: `ArenaRuleEffects` (neu)
  hinter `BossArenaConditions.attach_player`; `BossConditions.use_rules`. Neu: `ThunderStrikeCounter`,
  `StatusParams.burn_stacks`/`shock_bonus_ms`, `EnemyBurn.mark_caught`/`get_remaining_damage`,
  `AbilityHit.is_thunder_strike`. `dungeon_world.gd` 958 Zeilen (vorher 959), `boss_arena.gd` 959 (vorher 960).
- `GameState`: Werte der Berufung gehen in `get_final_stats` (im Kampf), nicht in die neue
  `get_measured_final_stats` (PRD 5.7); diese nutzen Stufen-Einschätzung im Dungeon, Stufen-Ansicht der
  Boss-Auswahl und Debug-Balancing. Effekte gehen an die Fähigkeiten (auch tag-gefiltert), Regeln in
  `get_character_rules`. Vergeben/Zurücknehmen/Wechseln meldet `stats_changed`.
- Tests: `test_vocation_node_effects.gd` (6, lädt den Katalog), `test_character_rules_effects.gd` (7),
  `test_thunder_strike_counter.gd` (3), `test_player_vitals_vocation_rules.gd` (6),
  `test_dungeon_hit_applier_vocation_rules.gd` (15, je Kernregel; Scheiterhaufen mit 20 Treffern; Donnerschlag
  60 Treffer in einem Frame = 2 Schläge), `test_boss_arena_vocation_rules.gd` (8, je Kernregel, Donnerschlag 2/s, kein Schlag am abwehrenden
  Ziel), `test_game_state_vocation_effects.gd` (9, gemessene Stärke auch mit Feuer-Effekten unverändert;
  `stats_changed` bei Vergeben, Zurücknehmen und Wechsel), je ein Test in `test_dungeon_world_character_rules.gd` und
  `test_boss_arena_character_rules.gd` (dieselbe Instanz an Leben und Treffern), `dungeon_rule_effects.gd` in
  `HIT_SOURCES`. Ehrlich: Die Tests entstanden nach dem Code (Kontextwechsel mitten in der Etappe) und liefen
  beim ersten Lauf grün; rot gesehen habe ich sie nicht.

**Bewusst anders als im PRD:**

- Feuertod in der Arena: Das maximale Leben der Adds kennt die Arena nicht. Ein brennendes Ziel (nicht der Boss),
  das aus der Zielliste verschwindet (getötet oder geopfert/zurückgezogen), explodiert mit seinem **restlichen
  Brandschaden** statt mit 10 % seines Lebens. Im Dungeon wie im PRD: 10 % des Lebens des Toten.
- Sturmfront in der Arena springt nur zwischen Zielen des letzten Frames; mit dem Boss allein springt nichts.
- Neue Barriere-Quellen (Blutschild, Überfluss) stehen noch nicht im Regeln-Fenster/`CorruptionInfoConfig` –
  das gehört zur Fenster-Etappe (4) bzw. zur Regeln-Etappe (9).

**Von Claude Code entschieden (bitte prüfen):**

- **Scheiterhaufen:** Neuer Brand addiert seinen Schaden je Takt auf den laufenden; Quelle, Lebensraub und Farbe
  bleiben die des ersten Brands, die Dauer läuft nicht neu. Erlischt der Brand, beginnt der Stapel neu. Lauffeuer
  (Überspringen) bleibt „der stärkere gewinnt“.
- **Bedingte Schadensfaktoren** (Brandbeschleuniger, Wundfieber, Schmerzrausch) gelten für Treffer, nicht für
  Takte (Brand, Pfützen, Aschefelder) – sonst würden sie doppelt wirken. In der Arena auch für Kunstwerk-Treffer.
- **Trockenes Holz/Dauerstrom** kommen flach nach der Verlängerung durch Nachbrenner dazu.
- **Feuertod im Dungeon:** jeder Tod eines brennenden Gegners (auch durch Gnadenstoß), Ketten möglich; die
  Explosion ist Feuer (setzt in Brand), Lebensraub mit Faktor 0,5, Ansicht über die Flammenzunge vom Toten.
- **Donnerschlag:** zählt jeden Treffer mit Schaden außer Takten und Schlägen selbst (also auch Explosionen,
  Prägungen, Kunstwerke). Der Schlag trifft alle im Umkreis 70 um das Ziel (das Ziel eingeschlossen) mit 150 % des
  rohen Treffers als Blitz (schockt). Fenster: 2 Schläge in jeden 1000 ms; ein fälliger Schlag wartet auf den
  nächsten Treffer. Ansicht: Blitzeinschlag (Dungeon) bzw. Blitz-Höhepunkt (Arena).
- **Überfluss:** jede Heilung über `PlayerVitals.heal` (Lebensraub, Regeneration …) füllt über volles Leben die Barriere bis
  max(eigene Barriere, 30 % Leben); Regeneration läuft dafür bei vollem Leben weiter. Das Aufladen füllt nur bis
  zur eigenen Barriere. Der Überschuss geht nicht ans Lebensraub-Budget zurück.
- **Gerinnung:** nur schnelleres Aufladen (×1,2), die Wartezeit bleibt.
- **Wolkenläufer** +5 Tempo (Basis 400; passt zum kleinen Tempo-Knoten im Passivbaum).
- **Stärke-Anzeigen** (Stufen-Einschätzung, Boss-Stufen, Debug) nutzen die gemessenen Werte ohne Berufung.
- Kein CHANGELOG-Eintrag: Ohne Fenster (Etappe 4) kann kein Spieler eine Berufung wählen; der Eintrag kommt mit
  dem Fenster.

**Erwartete Simulationswerte:** unverändert – die Berufung zählt nicht in die gemessene Stärke (Test
`test_the_measured_power_is_the_same_with_and_without_vocation`); `PowerBudget` unberührt.

**Prüfpunkte im Spiel:** noch nichts sichtbar, weil das Fenster zum Wählen erst in Etappe 4 kommt. Nach Etappe 4:
Scheiterhaufen (Brandzahlen wachsen mit jedem Feuerball), Feuertod (Flammenzunge vom Toten zu den Nachbarn),
Sturmfront (Schock auf Nachbarn), Donnerschlag (Blitzeinschlag, höchstens 2 je Sekunde), Überfluss (Barriere-Balken
füllt sich bei vollem Leben), Stufen-Einschätzung ändert sich durch Knoten **nicht**.

**Testlauf** (`check.ps1`, zweiter und letzter Lauf): 10 615 Tests, 10 601 grün, 4 Risky/Pending, 10 rot – die
zwei bekannten Budget-Tests in `test_reference_builds.gd` und 8 neue Fehler, alle danach behoben und einzeln
nachgeprüft (grün): Der Pool der Höhepunkte in der Arena wurde jeden Frame angelegt und zählte als Kind der
Zahlen-Ebene (7 Asserts in `test_boss_arena_boss/_conditions/_hits/_stats_life/_targets`; jetzt nur, wenn
es Blitzschläge oder Explosionen gibt), und `test_vocation_catalog.gd` kannte „bonus fehlt“ noch nicht.
gdformat und gdlint (ganzer Baum) sauber. Nach diesem Lauf kamen 5 Tests dazu (einzeln grün); die ganze Suite lief danach nicht noch einmal. Der erste Lauf scheiterte nur an gdlint (Kommentarzeilen über 100
Zeichen, `max-returns` in `_final_stats_may_have_changed`).

**Hinweis:** Der Logik-Commit allein ist rot (die Katalog-Tests brauchen die Boni aus der `.tres` im
Config-Commit).

**Risiken für die nächsten Etappen:**

- Etappe 4: Das Fenster sollte die Regeltexte aus den Knoten zeigen (`bonus.description` = Knotentext, doppelt
  gepflegt) und einen CHANGELOG-Eintrag für alle drei Berufungen bekommen.
- Etappe 9: Regeln-Fenster/Enzyklopädie brauchen Einträge für alle 24 Knoten und die neuen Barriere-Quellen.
- Balancing: Scheiterhaufen ohne Obergrenze kann mit schnellen Feuer-Fähigkeiten sehr hoch stapeln; Donnerschlag
  ist durch 2/s gedeckelt. Spieltest nötig.

### Etappe 4: Berufungs-Fenster, Navigation, Wahl-Moment (04.12.2026)

**Fertig:**

- **Navigation:** neues Feature `FeatureFlags.Feature.VOCATIONS` (am Ende des Enums, Flag `vocations`), Eintrag
  „Berufung“ in `feature_registry.tres` (Gruppe Figur, nach dem Passivbaum, Lucide-Symbol `crown.svg`), öffnet ein
  Vollbild wie der Passivbaum. `FeatureLock` (`src/features/main/feature_lock.gd`) sagt, ob ein Eintrag gesperrt ist
  und warum; `Main._refresh_nav_locks` (bei Laden, `boss_records_changed`, `meta_progression_changed`): gesperrt =
  blass (`NavigationUiConfig.locked_alpha`), Schloss-Symbol (`lock.svg`), Grund als Tooltip; der Knopf bleibt
  anklickbar und das Fenster zeigt den Grund groß. Frei, aber noch keine Berufung gewählt: ein Punkt rechts im
  Eintrag (`SideNavigation.set_attention`). Der Grund steht in `VocationCatalog.locked_format` und nennt den Boss
  über dessen Config („Schaltet sich mit dem ersten Sieg über den Boss Deathknight frei.“).
- **Fenster** (`src/features/vocations/`): `VocationScreen` (Vollbild, Hintergrund-Shader
  `vocation_backdrop.gdshader`, Schicht des Wahl-Moments), `VocationPage` (Kopfzeile: Zurück + Titel mit Akzentlinie
  der Berufung, in der Mitte freie Punkte, „n von höchstens 6 verdient“ und „Nächster Punkt: <Boss> Stufe n“,
  rechts Enzyklopädie-Knopf; Fußzeile: Hinweis links, Hauptaktion rechts). Zustände: gesperrt / Auswahl / Baum /
  Wechsel.
- **Auswahl:** drei Karten (`VocationCard`, eine `UiTile`) mit gezeichnetem Zeichen (`VocationEmblem`: Flamme, Blitz,
  Blutstropfen in Akzent- und Zweitfarbe; ein `portrait` ersetzt es), Name, Satz der Berufung und beiden Kernregeln in
  je einem Satz (`VocationNodeDef.get_summary`: Text bis zum ersten Doppelpunkt/Punkt, kein zweiter Text in der Config).
  Klick/Pfeiltasten/Enter wählt, die Hauptaktion (oder ein zweiter Klick auf die gewählte Karte) bestätigt; eine
  gewählte Karte färbt den Hintergrund leicht in ihrer Akzentfarbe.
- **Wahl-Moment** (`VocationChoiceShow`, nach dem Muster von `RuneCorruptionShow`: `advance`, `skip`, `finished`):
  gewählte Karte wächst (×1,12), die anderen verblassen (auf 12 %), Licht hinter der Karte, 90 Funken in Akzent- und
  Zweitfarbe, der Hintergrund nimmt die Akzentfarbe an, Ton. 2,2 s, Klick oder Esc überspringt, „Animationen
  reduzieren“ springt ans Ende (Hintergrund steht still), „Blitzen verringern“ dämpft das Licht. Gespeichert wird
  sofort beim Bestätigen; das Neuzeichnen wartet, bis der Moment vorbei ist, dann blendet der Baum ein.
- **Baum** (`VocationTreeView` + `VocationNodeButton`): Stamm unten, Gabel nach oben, die zwei Kernregeln groß oben links
  und rechts, Beschriftung (Name, Wirkung) neben den Knoten, über den Kernregeln. Vergeben (Klick/Enter) und
  Zurücknehmen (Rechtsklick/Entf) sofort ohne Rückfrage wie im Passivbaum; Linien zwischen vergebenen Knoten leuchten.
  Ob ein Knoten vergebbar ist und warum nicht, fragt das Fenster `VocationAllocation.plan_allocate` (Tooltip). Ist eine
  Kernregel vergeben, ist die andere durchgestrichen mit „Gesperrt: Du hast schon die Kernregel „…“. Nur eine
  Kernregel ist möglich.“
- **Wechsel:** Hauptaktion im Baum „Berufung wechseln (3 Schwarzglut)“ → dieselben Karten mit Marke „Aktuell“; der
  Knopf nennt „<Name> wählen · 3 Schwarzglut“, gesperrt mit Grund („Du hast 1 von 3 Schwarzglut.“ als Tooltip und im
  Hinweis) oder „Das ist deine Berufung“; danach Rückfrage (`UiModal` mit Akzentlinie), dann wieder der Wahl-Moment.
  Esc: erst Moment überspringen, dann Wechsel verlassen, dann Fenster schließen (die Rückfrage schließt sich selbst).
- `VocationNextPoint` (Domain): niedrigste offene Stufe über alle Bosse, bei Gleichstand der Boss, der in den Inhalten
  zuerst steht; Archivar ohne Stufen = „<Boss> besiegen“; keiner, wenn 6 Punkte verdient oder alles geschafft ist
  („Alle Berufungspunkte verdient.“).
- Config: `VocationUiConfig` (`vocation_ui_config.tres`, alle Texte, Maße, Farben, Zeiten, Ton, `validate`);
  `VocationDef.glow_color` (Zweitfarbe) und `VocationDef.emblem` (Zeichen); `NavigationUiConfig.locked_icon`,
  `locked_alpha`, `attention_color`, `attention_dot_radius_px`.
- **Nebenbei behoben:** Der Enzyklopädie-Knopf in einer Vollbild-Szene tat nichts (`Main._on_node_added` verdrahtete
  nur Knöpfe unter den Panels) – betraf auch den Passivbaum. Jetzt schließt er das Vollbild und öffnet die Seite.
- Tests: `test_vocation_next_point.gd` (6), `test_vocation_ui_config.gd` (5, auch: jede Kernregel passt in einen Satz,
  Akzent und Zeichen je Berufung verschieden), `test_vocation_page.gd` (11: Eintrag, gesperrt nennt den Boss, Karten mit
  Kernregeln, Kopfzeile, Wahl mit Moment, zweiter Klick, Vergeben/Zurücknehmen, durchgestrichene Kernregel, Wechsel
  ohne Schwarzglut mit Grund, Wechsel mit Rückfrage und Kosten, Esc-Reihenfolge), `test_main_vocations.gd` (3: gesperrt
  mit Grund und Schloss, Punkt bis zur Wahl, Vollbild und Enzyklopädie-Knopf); nachgezogen (ein Feature und ein
  Navigationseintrag mehr): `test_feature_flags.gd`, `test_feature_registry.gd`, `test_feature_entry.gd`,
  `test_game_content.gd`, `test_main.gd`, `test_main_sidebar.gd` (gesperrter Eintrag zeigt das Schloss). Ehrlich: Die Tests entstanden zusammen mit dem Code und liefen beim ersten Lauf grün; rot
  gesehen habe ich sie nicht.

**Bewusst anders als im PRD:**

- **Keine gezeichnete Figur:** Es gibt keine Bilder; die Karten zeigen ein im Code gezeichnetes Zeichen (Flamme, Blitz,
  Blutstropfen). `VocationDef.portrait` ersetzt es, sobald es Bilder gibt.
- **Enzyklopädie-Knopf** führt vorerst auf die Seite „Passivbaum“: Die Seite „Berufungen“ (`InfoSection.Category.VOCATIONS`)
  kommt mit Etappe 9.
- **Ton:** vorläufig `LEGENDARY_CARD` (`VocationUiConfig.chosen_sound`), kein eigener Ton (keine Datei).
- **Gesperrter Eintrag** bleibt anklickbar (statt deaktiviert): So behält er den Tastaturfokus, und das Fenster nennt
  den Grund groß; die Navigation zeigt ihn blass mit Schloss und Tooltip.
- Die Fehlermeldung der Domain „Berufungen sind noch gesperrt.“ blieb; sichtbar wird sie nicht mehr (das Fenster zeigt
  im gesperrten Zustand keine Aktion), der sichtbare Grund nennt den Boss.
- Keine Aufnahme (Video) möglich; Bilder statt dessen (unten).

**Von Claude Code entschieden (bitte prüfen):**

- Eintrag heißt **„Berufung“** (Einzahl), Gruppe Figur nach dem Passivbaum, Symbol Krone.
- **Hinweis-Punkt** in der Navigation, solange die Berufung frei, aber keine gewählt ist (Farbe Bernstein) – damit der
  Spieler nach dem ersten Deathknight-Sieg merkt, dass etwas wartet. Kein Hinweis im Siegbildschirm der Arena
  (`boss_arena.gd` an der Grenze).
- **Zweitfarben** (Regel 14, nur Schein): Pyromant Bernstein `(1, 0.72, 0.28)`, Sturmrufer Gelb `(1, 0.86, 0.3)` (das
  „mit Gelb“ aus dem PRD), Blutmagier helles Rot `(0.95, 0.38, 0.42)`. Text bleibt in der Textfarbe (Kontrast), die
  Akzentfarbe nur in Rand, Schein, Linien, Hintergrund und Titel-Linie.
- **Bestätigen:** erst Karte wählen, dann Hauptaktion unten rechts – oder die gewählte Karte ein zweites Mal anklicken.
  Die erste Wahl hat keine Rückfrage (kostenlos, und ein Wechsel ist möglich), der Wechsel schon (kostet).
- **„Nächster Punkt“:** die niedrigste offene Stufe über alle Bosse (das ist meist der leichteste Weg), bei Gleichstand
  die Reihenfolge der Boss-Auswahl. Ob der Boss schon freigespielt ist, prüft die Anzeige nicht.
- **„n von höchstens 6 verdient“** zeigt höchstens 6, auch wenn mehr Stufen geschafft sind.
- Im Wechsel zeigt der Kopf weiter die Punkte; der Wechsel lässt sie (nur die Vergabe wird frei).
- Wahl-Moment: 2,2 s, Funken mit festem Startwert (immer gleich, nur Optik).

**Erwartete Simulationswerte:** unverändert (nur Oberfläche; keine Werte, keine Messung berührt).

**Bilder** (`tools/screenshot.gd` mit einer danach gelöschten Hilfsszene; selbst angesehen), Ordner
`C:\Users\gathe\AppData\Local\Temp\theendboss_screenshots\berufung_e4\`: `choose_1920x1080.png`,
`choose_1280x720.png`, `choose_1920x1080_130.png` (Auswahl, Pyromant gewählt), `moment_1920x1080.png` (Wahl-Moment bei
0,75 s), `tree_1920x1080.png`, `tree_1920x1080_130.png` (Blutmagier mit Schmerzrausch, Überfluss durchgestrichen),
`change_1920x1080.png` (Wechsel ohne Schwarzglut), `locked_1920x1080.png` (Fenster gesperrt),
`locked_nav_1920x1080.png` und `unlocked_nav_1920x1080.png` (Navigation: Schloss bzw. Punkt). Befund: bei 130 % passen
Karten und Baum; erster Entwurf hatte überlappende Beschriftungen im Baum (behoben: Kernregeln mit Beschriftung oben,
Abstand aus der Höhe).

**Prüfpunkte im Spiel:**

1. Vor dem ersten Deathknight-Sieg: Navigation → „Berufung“ ist blass mit Schloss, Tooltip nennt den Deathknight; ein
   Klick zeigt „Noch gesperrt“ mit Grund.
2. Deathknight einmal besiegen: Der Eintrag wird hell und hat einen Punkt. Öffnen: Kopf „n Berufungspunkte frei“ und
   „Nächster Punkt: …“ – stimmt der Boss für dich?
3. Karten ansehen (Zeichen, Texte, Kernregeln in einem Satz), eine Karte anklicken (Hintergrund färbt sich leicht),
   unten rechts bestätigen: Wirkt der Wahl-Moment (Karte, Licht, Funken, Ton, Hintergrund)? Ist der Ton (vorläufig der
   der legendären Karte) passend? Klick während des Moments überspringt.
4. Im Baum Knoten vergeben (Klick) und zurücknehmen (Rechtsklick); eine Kernregel nehmen und prüfen, dass die andere
   durchgestrichen ist und im Tooltip den Grund nennt. Tastatur: Tab/Pfeile, Enter, Entf.
5. „Berufung wechseln (3 Schwarzglut)“: ohne Schwarzglut gesperrt mit Grund; mit 3 Schwarzglut (Dev-Item-Geber F2)
   Rückfrage, dann Moment, Vergabe leer, Punkte da.
6. Einstellungen „UI-Größe 130 %“, „Animationen reduzieren“ und „Blitzen verringern“ einmal durchprobieren; Esc in jedem
   Zustand.
7. Enzyklopädie-Knopf oben rechts (auch im Passivbaum): schließt das Vollbild und öffnet die Seite.

**Testlauf** (`check.ps1`, zweiter und letzter Lauf; der erste scheiterte nur an gdlint, zwei Kommentarzeilen über
100 Zeichen): 10 645 Tests, 10 629 grün, 4 Risky/Pending, 12 rot – die zwei bekannten Budget-Tests in
`test_reference_builds.gd` und 10 alte Tests, die die Zahl und Reihenfolge der Features/Navigationseinträge fest
erwarteten (`test_feature_flags`, `test_feature_registry`, `test_feature_entry`, `test_game_content`, `test_main`,
`test_main_sidebar`). Danach nachgezogen und die zehn betroffenen Dateien einzeln geprüft: 110 von 110 grün; gdformat
und gdlint sauber. Die ganze Suite lief danach nicht noch einmal.

**Hinweis:** Der Logik-Commit allein ist rot (Registry-, Flag- und Fenster-Tests brauchen `.tres`/`.tscn` aus dem
Szenen-Commit).

**Risiken für die nächsten Etappen:**

- Knotentexte stehen weiter doppelt (`VocationNodeDef.description` und `bonus.description`); das Fenster liest nur
  `VocationNodeDef.description`. Etappe 9 (Regeln-Fenster) sollte dieselbe Quelle nehmen.
- Etappe 9: Seite `VOCATIONS` anlegen und den Enzyklopädie-Knopf des Fensters darauf umstellen (`page` im
  `vocation_page.tscn`); Barriere-Quellen Blutschild/Überfluss in `CorruptionInfoConfig`; Dev-Werkzeuge.
- `main.gd` verdrahtet jetzt Enzyklopädie-Knöpfe auch in Vollbildern und schließt dabei das Vollbild – bekommt eine
  Kampf-Szene (Arena, Dungeon) je so einen Knopf, würde er den Kampf beenden.

### Etappe 5: Baum – sieben neue Cluster, TargetKindDamageRule, große Fassung, Generator-Tests, Migration (04.12.2026)

**Fertig:**

- **Sieben neue Cluster** im äußeren Ring (`passive_tree.tres`), je 6 kleine Knoten (Varianten reihum) und ein großer
  Knoten mit den Startwerten aus PRD 5.1: Raureif (+1 % Frostschaden / +1 % Zustandsstärke; groß +5 % / +5 %),
  Gewitter (+1 % Blitzschaden / Schock hält 2 % länger; groß +5 % / 10 %), Siechtum (+1,5 % Zustandsstärke; groß +8 %),
  Weitblick (+1 % Wirkungsbereich; groß +6 %), Großwild (+1 % gegen Elite und Bosse; groß +6 %), Schwarmbrecher (+1 %
  gegen normale Gegner; groß +6 %), Schutzwall (+1 Barriere; groß +6 Barriere und Barriere lädt 10 % schneller).
  Elementschaden über `DamageBonusEffect` mit Tag Frost/Blitz, Zustandsstärke, Wirkungsbereich und Barriere als Werte,
  Schutzwall-Aufladen über die vorhandene `BarrierRechargeRule`. Sektoren wie im PRD: Zerstörung 2, Gewandtheit 1,
  Beständigkeit 1, Mischzonen 3. Stärke-Faktoren aller neuen Knoten 1.
- **`TargetKindDamageRule`** (`src/config/meta/rules/`): Zuschlag in Prozent je Art des Ziels (normal, Elite, Boss),
  zusammengefasst in `CharacterRules` und dort zu den anderen Schadens-Regeln addiert
  (`get_hit_damage_factor(life, burning, target_kind)`). Dungeon (`DungeonRuleEffects`): Elite = Gegner mit
  Elite-Affixen, sonst normal. Arena (`ArenaRuleEffects`): der Boss = Boss, Diener, Anker und Käfig = normal.
- **Schock in Prozent:** `ConditionBoostRule.shock_duration_bonus_percent`; `CharacterRules.boost_status` multipliziert
  `StatusParams.duration_factor` des Schocks (wie der Nachbrenner, auf die Grunddauer), die Millisekunden von Dauerstrom
  kommen danach dazu. Wirkt im Dungeon und in der Arena (beide lesen `duration_factor`).
- **Große Fassung** `festung_schutzwall` (`PassiveSocketDef.accepts_large`): auf dem Weg zwischen Festung und Schutzwall
  im äußeren Ring, Sektor Beständigkeit, 16 Punkte vom Start. Name „Große Fassung“, eigener Text
  (`PassiveTreeConfig.large_socket_name/description`, auch in der Liste des Juweliers: „Große Fassung: Festung –
  Schutzwall“). `TreeSockets`: Sockelzahl je Fassung (`socket_count_of`: 2 für die große, sonst 1),
  `check_target` kennt jetzt die Config (`RELIC_TOO_LARGE_FOR_TREE_SOCKET` nur, wenn das Relikt größer ist als die
  Fassung). `ItemSockets.max_relics`: Jede Fassung trägt höchstens ein Relikt – auch die große nimmt nie zwei
  1×1-Relikte; ein 1×1 darin lässt sich mit einem 1×2 überprägen.
- **Generator:** `PassiveTree._connect` bekommt die `PassiveSocketDef` statt nur der ID. Baum jetzt 310 Knoten
  (vorher 253): 31 große Knoten, 182 kleine, 81 Wegknoten, 5 Fassungen, 10 Schlüsselknoten. Keine Überlappung, alles
  erreichbar, Schlüsselknoten 18–19 Punkte vom Start (unverändert), neue große Knoten 17–18.
- **Spielstand Schema 30:** Migration 29 → 30 leert `meta_progression.passive_nodes` (alle Punkte frei). Relikte in den
  Fassungen bleiben in `RelicHoldings.item_sockets` (die vier alten Fassungen gibt es weiter) und wirken wieder,
  sobald die Fassung vergeben ist; Berufung, Level, Kills bleiben. Den Hinweis gibt der CHANGELOG (das Spiel zeigt
  die Patchnotes bei einer neuen Version, `last_seen_version`); einen eigenen Hinweis-Mechanismus gibt es nicht.
- Texte im Regeln-Fenster, die sonst falsch wären: Begriff „Cluster“ (31 statt 24), „Fassung“ (die große auch 1×2),
  Fassungs-Regeln mit einer Zeile zur großen Fassung (`PassiveTreeConfig`). Die neuen Cluster selbst kommen mit
  Etappe 9 ins Regeln-Fenster und die Enzyklopädie.
- Tests: `test_passive_tree_real.gd` nachgezogen (31 Cluster, 17 im äußeren Ring, 5 Fassungen, 280–320 Knoten, neue
  IDs, alte Cluster auf ihrem Winkel, Reihenfolge im Ring, große Fassung zwischen Festung und Schutzwall in
  Beständigkeit), `test_passive_tree_new_clusters.gd` (9, Werte gegen das PRD), `test_target_kind_damage_rule.gd` (6,
  auch Schock in Prozent), `test_dungeon_hit_applier_tree_rules.gd` (3), `test_boss_arena_tree_rules.gd` (2),
  `test_tree_socket_large.gd` (8: 1×2 passt in die große und in keine andere, nie zwei Relikte, Überprägen, Umprägen,
  nur vergeben, lädt), `test_save_wider_passive_tree.gd` (4: Schema 30, Punkte frei, Relikte und Berufung bleiben);
  nachgezogen: `test_character_rules.gd` (nur die neuen Cluster geben Regeln), `test_save_data.gd`,
  `test_save_vocation.gd` (Schema 30). Ehrlich: Die Tests entstanden nach dem Code derselben Etappe und liefen beim
  ersten Lauf grün; rot gesehen habe ich nur die Layout-Probe (ein Hilfsskript vor dem Umbau, das die Knotenzahl,
  Abstände und die Wege der Referenzfiguren am geplanten Baum prüfte).

**Bewusst anders als im PRD:**

- **`TargetKindDamageRule` statt `TargetKindDamageEffect`:** eine Regel der Figur (`PassiveRuleDef`), kein
  Fähigkeits-Effekt. So wirkt sie auf jeden Treffer (alle Zauber, im Boss-Kampf auch Kunstwerke) an einer Stelle, die es
  in Dungeon und Arena schon gibt, und bleibt wie alle Regeln aus Simulation und gemessener Stärke. Wie die anderen
  bedingten Schadens-Regeln (Etappe 3) gilt sie für Treffer, nicht für Takte (Brand, Pfützen, Felder).
- **Neue Cluster nicht gleichmäßig verteilt:** Die zehn alten Cluster des äußeren Rings bleiben auf ihren Winkeln
  (18°, 54° … 342°), die sieben neuen liegen je in der Mitte zwischen zwei alten (36°, 72°, 144°, 216°, 252°, 288°, 324°).
  Grund: Bei gleichmäßigen 21,2° hätten sich die Wege der Referenzfiguren (`way:fokus:meisterschuetze:*`,
  `way:wucht:inferno:0`) und damit die gemessene Stärke geändert. Folge: drei Lücken bleiben 36° breit (Meisterschütze
  – Sturmruf, Quell – Festung, Seelenhunger – Opfergabe, je ein Wegknoten), die übrigen 18° ohne Wegknoten.
- Die Schlüsselknoten der neuen Cluster kommen mit Etappe 6; bis dahin hat der äußere Ring 17 Cluster, aber 10
  Schlüsselknoten.
- Die Optik der großen Fassung (größer, länglich, eigener Präge-Effekt) und Element-Schimmer der Cluster kommen mit
  Etappe 8 (Baum-Ansicht); bis dahin sieht sie aus wie eine normale Fassung, nur mit eigenem Namen und Text.

**Von Claude Code entschieden (bitte prüfen):**

- **Lage der neuen Cluster:** Raureif zwischen Sturmruf und Windlauf, Schwarmbrecher zwischen Windlauf und Quell,
  Schutzwall zwischen Festung und Seelenhunger, Siechtum zwischen Opfergabe und Feuersbrunst, Weitblick zwischen
  Feuersbrunst und Inferno (Flächen neben Flächen), Großwild zwischen Inferno und Henkersblick, Gewitter zwischen
  Henkersblick und Meisterschütze.
- **Farben** (Kern des großen Knotens): Raureif Eisblau, Gewitter Blitzgelb, Siechtum fahles Grün, Weitblick
  Orange, Großwild Rostrot, Schwarmbrecher Grün, Schutzwall helles Blausilber.
- **Was ist „normal“, „Elite“, „Boss“:** Im Dungeon zählt jeder Gegner mit Elite-Affixen als Elite (auch Kopien des
  Affixes „Teilend“, die den Elite-Look tragen), alle anderen als normal. Im Boss-Kampf ist nur der Boss ein Boss;
  seine Diener, Seelenanker und die Käfigwand gelten als normale Gegner (Schwarmbrecher wirkt dort). Abweichend vom
  Zusatzbonus Großwildjäger, der in der Arena alles als „stark“ zählt.
- **Schock in Prozent** rechnet auf die Grunddauer (mit dem Nachbrenner multipliziert), Dauerstrom (+2 s) kommt danach
  flach dazu: Gewitter macht Dauerstrom also nicht länger.
- **Große Fassung trägt genau ein Relikt** (auch nur ein 1×1, wenn eines drin ist); ein 1×1 darin lässt sich direkt mit
  einem 1×2 überprägen. Die Liste des Juweliers zeigt sie mit zwei Sockel-Punkten.
- **Kein eigener Hinweis im Spiel** für das Zurücksetzen: Der CHANGELOG-Eintrag (Patchnotes beim Versionswechsel)
  erklärt es, wie beim Stäbe-PRD (Schema 27).
- Etappe 6 wird mit den sieben Schlüsselknoten (je Knoten + ein Wegknoten) bei rund 324 Knoten landen, knapp über der
  PRD-Spanne 280–320; der Test müsste dann auf 330 erweitert werden (oder Wege werden kürzer).

**Erwartete Simulationswerte:** unverändert. `measure_ladder.gd -- 100 0` nachher Zeile für Zeile gleich der
Vorher-Messung aus Etappe 0 (Kein Gear 100 … Endgear 850 / 1378). Die Wege der Referenzfiguren gibt es alle noch
(`keep_connected` behält 0/14/28/35/35/50), die Build-Suche in `test_reference_builds.gd` findet nichts Stärkeres.

**Prüfpunkte im Spiel:**

1. Spiel mit vorhandenem Spielstand starten: Die Patchnotes nennen das Zurücksetzen; im Passivbaum sind alle Punkte
   frei, Relikte in den Fassungen sind noch da (im Juwelier unter „Fassung … (nicht
   vergeben, wirkt nicht)“).
2. Passivbaum öffnen, zum äußeren Ring scrollen: sieben neue Cluster zwischen den alten (Raureif, Schwarmbrecher,
   Schutzwall, Siechtum, Weitblick, Großwild, Gewitter). Sehen die Abstände gut aus (manche Lücken 18°, drei 36°)?
   Tooltips der Knoten lesen (z. B. „+1 % Schaden gegen Elite und Bosse“, „Schock hält 2 % länger“).
3. Die große Fassung zwischen Festung und Schutzwall vergeben (Tooltip „Große Fassung“), beim Juwelier ein
   legendäres oder verfluchtes 1×2-Relikt hineinprägen; in eine normale Fassung geht es nicht („passt nicht in eine
   Fassung“). Ein zweites Relikt geht nicht hinein.
4. Charakter-Screen: Schutzwall-Knoten geben Barriere, Weitblick Wirkungsbereich, Siechtum/Raureif Zustandsstärke.
5. Großwild/Schwarmbrecher und Gewitter wirken nur im Kampf (keine Anzeige außer dem Tooltip); die Stufen-Einschätzung
   ändert sich durch die neuen Cluster nicht.

**Hinweis:** Der Logik-Commit allein ist rot (die Tests der neuen Cluster und der großen Fassung brauchen die
`passive_tree.tres` aus dem folgenden Config-Commit).

**Gesamtlauf `check.ps1` nach beiden Commits:** 1184 Skripte, 10679 Tests, 10670 grün, 5 rot: die zwei bekannten in
`test_reference_builds.gd` (Endgear 1378 statt 1490, Talent-Anteil 0,171 > 0,15) und drei ältere Tests, die noch
24 Cluster und vier Fassungen erwarteten (`test_passive_tree_config.gd` zweimal, `test_passive_tree_info_builder.gd`).
Die drei sind im Nachtrag-Commit auf 31 Cluster und fünf Fassungen gebracht (die Socket-Zeilen zählen jetzt die
Fassungen der Config statt fest 4).

### Nachbesserung 4: Nächster Punkt, Wahl-Moment, Knotentext an einer Stelle (04.12.2026)

**Fertig:**
- **„Nächster Punkt“** zählt nur Bosse, die der Spieler betreten darf (`VocationNextPoint.find(…, open_boss_ids)`); hat
  keiner von ihnen eine offene Stufe, nennt er den ersten gesperrten Boss mit `is_locked` und dem Text
  `next_point_locked_format` („Nächster Punkt: <Boss> (noch gesperrt, erst freischalten)“). Die Liste kommt aus
  `GameState.get_open_boss_ids()`.
- **Wahl-Moment:** Die gewählte Karte wächst von der Mitte ihrer Oberkante aus (`GROW_PIVOT_RATIO`), deckt die Unterzeile
  über ihr also nicht mehr zu; danach bekommt sie ihren alten Drehpunkt zurück (Hover-Wachsen der `UiTile`). Funken
  starten am Rand der Karte in ihrer Richtung (ganzer Kreis statt nur nach oben) und fliegen nach außen; ein Funke über
  der Karte wird nicht gezeichnet (`get_spark_places`). `chosen_card_scale` 1,12 → 1,08: Bei UI-Größe 130 % stieß
  die nach unten wachsende Karte sonst an die Hinweiszeile unten (Bilder 1920×1080 bei 100 % und 130 %, 1280×720 geprüft).
- **Knotentext an einer Stelle:** `VocationNodeDef.description` ist weg; `get_description()` liest den Text des Bonus
  (`PassiveNodeBonus.description`, wie die Knoten des Passivbaums). Vorher standen alle 24 Texte doppelt und gleich im
  Katalog (vor dem Löschen geprüft). `validate()` meldet einen Bonus ohne Text („bonus.description fehlt“).
- Tests: `test_vocation_choice_show.gd` (3, neu), `test_vocation_next_point.gd` (8, zwei neu),
  `test_vocation_catalog.gd` (9, zwei neu), `test_vocation_ui_config.gd` (der gesperrte Text ist Pflicht).

**Bewusst anders / offen:** Eine Boss-Sperre gibt es noch nicht (PRD Freischaltungen 6.1: alle Bosse ab Start offen),
`get_open_boss_ids()` liefert deshalb alle Bosse, und im Spiel ändert sich an „Nächster Punkt“ heute nichts. Kommt die
Boss-Sperre, gehört ihre Prüfung in diese eine Funktion; die gesperrte Zeile ist getestet. Die Kette
Warlock → Deathknight → … steht bewusst nicht im Berufungs-Code. Das Licht hinter der Karte liegt weiter über ihr (wie
vorher, schwach); nur die Funken sind von der Karte genommen.

**Prüfpunkte im Spiel:** Berufung wählen: Die Karte wächst nach unten, die Zeile „Die erste Wahl ist kostenlos…“ bleibt
lesbar, keine Funken auf Name und Text; bei UI-Größe 130 % bleibt die Hinweiszeile unten frei.

**Hinweis:** Der Logik-Commit allein lädt den Katalog noch mit den alten `description`-Zeilen der Knoten (Godot
übergeht sie); der Config-Commit entfernt sie und setzt `chosen_card_scale`.

### Etappe 6: Sieben neue Schlüsselknoten (04.12.2026)

**Fertig:**

- **Sieben Regeln** (`src/config/meta/rules/`, je `validate`, Startwerte aus PRD 5.2) an sieben neuen Schlüsselknoten
  in `passive_tree.tres`, je hinter einem neuen Cluster: Kaltes Blut (`DamageOverTimeIntakeRule`, Raureif), Zauberecho
  (`SpellEchoRule`, Gewitter), Gleichklang (`ElementResonanceRule`, Siechtum), Ruhepol (`StandstillAreaRule`,
  Weitblick), Reine Lehre (`EmptySlotDamageRule`, Großwild), Am Abgrund (`LifeCapRule`, Schwarmbrecher), Geisterhaut
  (`LifeToBarrierRule`, Schutzwall). Keine Werte, keine Effekte, Stärke-Faktoren 1.
- `CharacterRules`: je eine Abfrage für Kaltes Blut, Zauberecho, Gleichklang, Ruhepol, Am Abgrund, Geisterhaut (je die
  erste Regel ihrer Art); Am Abgrund (+40 %) und Reine Lehre (+12 % je freiem Platz) zählen in
  `get_hit_damage_factor` zu den anderen Schadens-Regeln. `create(rules, empty_support_slots)`; `GameState` zählt die
  freien Plätze des Stabs im aktiven Raster (`StaffLoadout.support_slot_count`/`get_empty_support_slot_count`).
- `PlayerVitals`: Am Abgrund deckelt Start, Heilung, Regeneration, Wiederbelebung und `set_max_hp` (Überheilung darüber
  füllt mit Überfluss die Barriere); Geisterhaut (`unconverted_max_hp`, `max_hp` = 1, eigene Barriere + 60 % des
  Lebens aus den Endwerten); Kaltes Blut (`SpreadDamage`: Treffer werden zu Posten über 4 s, `tick` zieht das Fällige
  zuerst von der Barriere ab, ohne die Wartezeit neu zu setzen; Heilung × 0,7 außer Belohnungen; `revive` vergisst den
  Rest). `pay_life` → `pay_cast_cost(share) -> bool` (`CorruptionCast.pay_cost`): mit Geisterhaut zahlt die Barriere
  den ganzen Aderlass-Betrag (Anteil des Lebens **vor** der Umwandlung), sonst fällt der Wurf aus (verpufft).
- Zaubernde: `SpellEchoQueue` (Dungeon und Arena, je Bild weitergezählt, beim Zauberwechsel geleert); Abklingzeit ×1,8
  (`EffectiveAbilityStats.with_cooldown_factor` bzw. `AbilityCooldown.start_ms` und `get_cooldown_duration_ms`);
  Ruhepol über `EffectiveAbilityStats.with_area_scale` (Dungeon: `area_factor` und Explosion) bzw.
  `SpellCombatStats.area_scale` (Arena: Explosionen der Feuerbälle in `BossFireballVolley.launch`, Radius des
  Pulsschlags).
- Gleichklang: `ElementResonance` (Zeichen je Ziel: Element des letzten Treffers mit Element, Ablaufzeit) in
  `DungeonRuleEffects` und `ArenaRuleEffects`; `get_damage_factor` bekommt dafür Element und Zeit.
- Tod durch die Takte von Kaltem Blut: Dungeon – `_damage_player` prüft den Tod jetzt in jedem Bild (auch ohne neuen
  Treffer), `_update_life` (vorher `_regenerate`) tickt das Leben und meldet die Änderung; Arena – `_update_life` ruft
  die Phönixfeder, `_decide_encounter` merkt den Tod wie bisher. `dungeon_world.gd` 956 Zeilen (vorher 958),
  `boss_arena.gd` 959 (unverändert; ein Doc-Kommentar kürzer), keine neue öffentliche Funktion in `BossArena`.
- **Marke für Am Abgrund (F4):** `EntityHealthBar.show_life_cap`: senkrechte helle Marke an der Grenze und
  abgedunkelter Rest dahinter (Form statt nur Farbe), Werte in `HealthBarConfig` (Gruppe „Grenze des Lebens“, Standard
  im Skript, keine `.tres` geändert). `PlayerHealthBar.follow` setzt sie aus den Regeln – Leiste über der Figur in
  Dungeon und Arena.
- Baum: 324 Knoten (17 Schlüsselknoten, je mit einem Wegknoten), alle erreichbar, keine Überlappung.
- Tests: `test_player_vitals_keystones.gd` (12; Kaltes Blut gegen `take_lethal_damage`, Geisterhaut mit Glaskanone und
  Blutpakt aus der Config, Aderlass mit Barriere), `test_keystone_helpers.gd` (6), `test_passive_keystones_new.gd` (5),
  `test_staff_loadout_empty_slots.gd` (2), `test_dungeon_hit_applier_keystones.gd` (3), `test_boss_arena_keystones.gd`
  (4; Gleichklang, Zauberecho, Ruhepol, Geisterhaut + Aderlass in der Arena), `test_dungeon_world_keystones.gd` (1; Tod
  über die Takte), `test_dungeon_spellcaster_keystones.gd` (3), `test_player_health_bar_life_cap.gd` (2); nachgezogen:
  `test_corruption_cast.gd` (`pay_cost`), `test_passive_tree_real.gd` (17 Schlüsselknoten, 280–330 Knoten),
  `test_passive_tree_config.gd`, `test_dungeon_info_passive_tree.gd` (17), `test_character_rules.gd` (Cluster mit
  Regeln, als Strings sortiert). Ehrlich: Die Tests entstanden nach dem Code und liefen beim ersten Lauf grün; rot gesehen
  habe ich nur die drei alten Zähl-Tests (324 Knoten, 10 Schlüsselknoten, Cluster mit Regeln).

**Bewusst anders als im PRD:**

- **Alle sieben sind Regeln** (`PassiveRuleDef`), auch Zauberecho, Gleichklang und Ruhepol, die PRD 5.3 als
  Fähigkeits-Effekte sah. Grund: Regeln stehen nie in Simulation und gemessener Stärke (Vorgabe „zählen vorerst nicht“) –
  ein Effekt-Vorteil mit einem Regel-Preis hätte der Build-Suche freie Stärke gegeben.
- **Ruhepol wirkt auf die Flächen des Start-Zaubers** (Explosionen der Feuerbälle samt Glutkern, Radius und Boden des
  Pulsschlags), nicht auf Lauf-Fähigkeiten aus Karten (Feuerwelle, Feuersturm, Flammenmantel, Meteorregen) und
  Kunstwerke. Die bekommen ihre Werte nur bei `stats_changed` aus der Welt, und `dungeon_world.gd` darf nicht wachsen.
  Der Knotentext sagt deshalb „Flächen deines Start-Zaubers“.
- **Knotenzahl 324 statt höchstens 320:** Die Spanne im Test ist auf 280–330 erweitert. Wege kürzen hätte die Abstände
  der Schlüsselknoten (18–19 Punkte) und die Wege der Referenzfiguren verändert; 50 Punkte bleiben, mehr Knoten heißt nur
  mehr Auswahl.
- Die Marke von Am Abgrund steht in der Lebensleiste über der Figur, nicht im Lebensbalken des Dungeon-HUDs.
- Geisterhaut als Barriere-Quelle in `CorruptionInfoConfig`/Begriffen und eigene Texte der Knoten im Regeln-Fenster kommen
  mit Etappe 9 (wie Blutschild und Überfluss). Die Seite „Passivbaum“ listet die sieben schon jetzt automatisch mit Name
  und Text.

**Von Claude Code entschieden (bitte prüfen):**

- **Kaltes Blut:** „Tödliche Boss-Treffer“ = die Boss-Mechaniken, die sofort töten (`take_lethal_damage`: Schadens-Check
  der Wut, Sofort-Tod-Mechaniken, Aufgeben). Normale Treffer – auch sehr große vom Boss – werden verteilt. Die Takte
  laufen auch während der Unverwundbarkeit (Blink) weiter, der Treffer ist ja schon passiert. Glaskern rechnet beim
  Treffer. Die Heilungsminderung gilt für alles außer der Ersatzkarte „Heilung“. Eine Wiederbelebung (Phönixasche,
  Phönixfeder) lässt den noch ausstehenden Schaden verfallen.
- **Zauberecho:** Das Echo wiederholt die Kopien des Wurfs (Instabil wird nicht neu gewürfelt), kostet nichts (kein
  zweiter Aderlass) und kommt nicht, wenn der Wurf ausfiel. Es zielt auf denselben Punkt bzw. dasselbe Ziel, startet aber
  an der aktuellen Stabspitze. Sonst geht es den Weg eines normalen Wurfs. ×1,8 kommt nach
  allen Verringerungen; die Untergrenzen der `UpgradeLimits` gelten weiter, das Echo macht nie kürzer.
- **Gleichklang:** Es zählt das Element des letzten Treffers mit Element (auch Explosionen, Donnerschlag, Kunstwerke =
  Feuer); Takte und Treffer ohne Element zeichnen nicht und werden nicht verändert. Der Faktor kommt multiplikativ zu
  den anderen Regeln. Folge: Reine Ein-Element-Builds verlieren 10 % auf jeden Treffer nach dem ersten (das ist der
  Preis), auch Kettenblitz-Sprünge zurück aufs selbe Ziel.
- **Ruhepol:** „Stillstand“ wie bei der Rune Sturmschritt – die Figur hat sich seit dem letzten Bild nicht bewegt,
  entschieden beim Wurf. Die −25 % gehen auch unter `min_area_factor`.
- **Reine Lehre:** zählt die freien Plätze des Stabs zu Beginn des Laufs bzw. Kampfs; ohne Stab 0. Wie die anderen
  Schadens-Regeln für Treffer, nicht für Takte; additiv mit Am Abgrund, Großwild usw.
- **Am Abgrund:** Das Leben beginnt bei 35 %; Wiederbelebungen enden höchstens dort. +40 % additiv zu den anderen
  Treffer-Regeln (mit Schmerzrausch: 65 % fehlendes Leben zählen voll).
- **Geisterhaut:** Maximales Leben 1 (Config `remaining_max_hp`); die Barriere aus Geisterhaut ist „eigene“ Barriere und
  lädt sich nach der Wartezeit wie jede andere auf (25 % je Sekunde). Das ist stark – **Balancing im Spiel prüfen.**
  Überfluss bezieht sich auf das Leben vor der Umwandlung. Aderlass zahlt den vollen Betrag aus der Barriere; reicht sie
  nicht, fällt der Wurf aus (kein Teilzahlen).
- **Marke:** hell-cremefarbene Linie (1,5 breit) plus 50 % Abdunklung hinter der Grenze.

**Erwartete Simulationswerte:** unverändert – Regeln stehen nicht in Simulation und `PlayerPower`; die neuen
Schlüsselknoten haben keine Werte, keine Effekte und Faktoren 1. Belegt durch den Gesamtlauf: Die zwei bekannten Budget-Tests zeigen dieselben Zahlen
wie vorher (Endgear 1378, Talent-Anteil 0,171); `measure_ladder.gd` nicht eigens neu gelaufen.

**Prüfpunkte im Spiel:**

1. Passivbaum, äußerer Ring: hinter Raureif, Gewitter, Siechtum, Weitblick, Großwild, Schwarmbrecher und Schutzwall je
   ein neuer Schlüsselknoten (Tooltip mit Text). Rund 19 Punkte vom Start.
2. **Am Abgrund** vergeben, Dungeon starten: Leben steht bei 35 %, über der Figur eine helle Marke mit abgedunkeltem Rest;
   Lebensraub füllt nur bis zur Marke. Mehr Schaden sichtbar an den Zahlen.
3. **Geisterhaut:** Lebensleiste zeigt „1 / 1“, großer Barriere-Balken; nach Treffern lädt die Barriere wieder. Mit einer
   Aderlass-Rune: jeder Wurf kostet Barriere; ist sie leer, verpufft der Wurf an der Stabspitze. Ist das zu stark?
4. **Kaltes Blut:** ein Treffer senkt das Leben langsam über 4 s statt sofort; im Boss-Kampf tötet der Wut-Check
   trotzdem sofort; Tod durch nachlaufenden Schaden beendet den Lauf normal (Dungeon) bzw. die Phönixfeder fängt ihn ab
   (Arena).
5. **Zauberecho:** jeder Wurf kommt kurz danach ein zweites Mal; die Abklingzeit in der Leiste ist deutlich länger.
6. **Ruhepol:** Pulsschlag oder Feuerball mit Explosion – stehen bleiben (größere Kreise) und laufen (kleinere).
7. **Gleichklang:** mit Elementgeprägt/Wechsel-Rune Feuer und Blitz mischen – die Zahlen nach einem Elementwechsel sind
   größer; nur ein Element: leicht kleiner.
8. **Reine Lehre:** Stab mit leeren Plätzen – mehr Schaden je leerem Platz (nur im Kampf, keine Anzeige im
   Charakterfenster).
9. **Geisterhaut gegen den Archivar:** seine Prozent-Treffer ziehen einen Anteil des Lebens vor der Umwandlung von der
   Barriere ab. Heilungs-Karten heilen mit Geisterhaut praktisch nichts (gewollt?).
10. **Am Abgrund im Dungeon-HUD:** reicht die Marke über der Figur, oder soll auch der HUD-Balken sie zeigen?

**Testlauf** (`check.ps1`, einmal nach allen Änderungen): 1194 Skripte, 10 724 Tests, 10 718 grün, 4 Risky/Pending,
2 rot – nur die zwei bekannten in `test_reference_builds.gd` mit denselben Zahlen wie vorher (Endgear 1378 statt 1490,
Talent-Anteil 0,171 > 0,15). gdformat und gdlint sauber.

**Hinweis:** Der Logik-Commit allein ist rot (die Tests der neuen Schlüsselknoten laden sie aus der
`passive_tree.tres` im folgenden Config-Commit).

**Nachtrag (Prüfung nach den Commits):**

- **Fehler behoben:** Prozent-Treffer des Archivars (`MechanicHit.apply_to`) rechneten vom `max_hp` – mit Geisterhaut
  (`max_hp` = 1) wären sie fast wirkungslos gewesen. Sie rechnen jetzt vom Leben vor der Umwandlung
  (`unconverted_max_hp`, ohne Geisterhaut gleich `max_hp`). Test `test_mechanic_hit.gd` (vorher rot gesehen).
- Neue Tests in `test_dungeon_world_keystones.gd`: Zauberecho im Dungeon (dieselbe Salve nach 0,2 s noch einmal, ohne
  Kosten) und Reine Lehre über `GameState.get_character_rules` (ohne Stab 0, Lehrlingsstab mit einer Rune: Plätze − 1).
  Dungeon und Boss-Kampf holen die Regeln zu Beginn; Runen lassen sich im Lauf nicht tauschen.
- Geprüft, bewusst so gelassen: Mit Geisterhaut heilen Heilungs-Karte, Blutquell und Lebensraub vom `max_hp` (= 1) –
  Heilen des Lebens ist der Preis des Knotens (mit Überfluss füllt die Überheilung die Barriere). Gleichklang: Jeder
  Treffer fragt `get_damage_factor` genau einmal (Dungeon `DungeonHitApplier`, Arena `BossArenaConditions.boost_hit`).
- Die Marke von Am Abgrund steht nur in der Leiste über der Figur; der Lebensbalken im HUD des Dungeons zeigt 35 / 100
  ohne Marke (Prüfpunkt).
- Zweiter Gesamtlauf (`check.ps1`): 10 727 Tests, 10 721 grün, 2 rot – wieder nur die zwei bekannten Budget-Tests.

**Risiken für die nächsten Etappen:**

- Etappe 7 (Meisterschaften): `CharacterRules` hat jetzt 18 öffentliche Funktionen (Grenze 20); neue Abfragen besser
  als Methoden an den Regel-Objekten oder in einer Hilfsklasse. `PlayerVitals` steht bei 19, `PlayerSpellcaster` bei 19.
- Etappe 9: Regeln-Fenster/Enzyklopädie brauchen Begriffe für Kaltes Blut, Geisterhaut (Barriere-Quelle) usw.
- Balancing: Geisterhaut (große, sich aufladende Barriere) und Zauberecho (doppelter Wurf bei ×1,8 Abklingzeit, also
  netto rund +11 % Würfe) im Spieltest prüfen.


### Etappe 7: Meisterschaften und Sektor-Schwellen (04.12.2026)

**Fertig:**

- **Sektor-Schwellen** (PRD 5.5, `PassiveZoneThresholdDef`, `PassiveTreeConfig.zone_thresholds`, `PassiveZoneThresholds`):
  Zerstörung +3/6/10 % Schaden, Beständigkeit +5/10/15 % Leben (beide als Prozent-Werte), Gewandtheit +2/4/6
  Punkte Abklingzeitverringerung (flach), ab 10/20/30 Punkten. Gezählt wird in halben Punkten: Knoten eines
  Hauptsektors 2, einer Mischzone 1 für beide Seiten; der Start zählt nicht. Je Sektor gilt nur die höchste Stufe
  (die Werte der Tabelle sind Summen, keine Zuschläge). Sie wirken sofort.
- **Meisterschaften** (PRD 5.4): `PassiveSpecializationThemeDef` (Thema mit Akzentfarbe und genau drei Wahlen),
  `PassiveSpecializationDef` (Wahl mit `PassiveNodeBonus`, Text = `bonus.description`, `dungeon_only`),
  `PassiveClusterDef.specialization_theme` (alle 31 Cluster nach der Zuordnung aus Etappe 0). Im Code
  „Specialization“, weil „Mastery“ die Feuerball-Talente sind. `PassiveSpecializations`: offen mit einem großen
  Knoten (`<cluster>:notable`) des Themas unter den verbundenen Knoten, `plan_choose` mit vier Fehlercodes
  (`PASSIVE_SPECIALIZATION_UNKNOWN_THEME`, `_UNKNOWN_OPTION`, `_LOCKED`, `_ALREADY_CHOSEN`), Wahl kostenlos und
  jederzeit neu; ohne großen Knoten ruht sie (bleibt gespeichert), eine unbekannte Wahl zählt als keine.
- Sieben neue Regeln in `src/config/meta/rules/` (`HitConditionDamageRule`, `ConditionSpecializationRule`,
  `LifeSpecializationRule`, `CastSpecializationRule`, `BlinkSpecializationRule`, `ProjectileSpecializationRule`,
  `AreaSpecializationRule`) und ein Effekt (`AuraTickSpeedEffect`, Tag Aura). `CharacterRules` zählt sie je Art in
  `SpecializationRules` (`get_specialization`, eine neue öffentliche Funktion, jetzt 19).
- **GameState:** `choose_passive_specialization`, `get_passive_specialization_choices`,
  `get_open_specialization_theme_ids`. `_get_combat_only_bonuses` = Berufung + wirkende Meisterschaften +
  erreichte Schwellen: zählen in `get_final_stats`, den Effekten und `get_character_rules`, nicht in
  `get_measured_final_stats`/`_measure_power` (PRD 5.7). Eine andere Wahl meldet `stats_changed`.
- **Spielstand Schema 31:** `meta_progression.passive_specializations` (Thema → Wahl), Migration 30 → 31 ohne Wahl
  (idempotent). `reset_character_level` und andere Änderungen behalten die Wahl; wird der Baum leer, ruht sie.
- **Wo die 24 wirken:**

| Thema | A | B | C |
|---|---|---|---|
| Angriff | Wuchtwurf: jeder 5. Wurf +50 % (D+A) | Unversehrt: +15 % bei vollem Leben (D+A) | Mitten im Getümmel: +1 %/Gegner in 200, max. +15 % (D+A) |
| Krit | Offene Wunde: Krit-Zustand +50 % Zustandsstärke (D+A) | Geduld: +2 Punkte Krit-Chance je Treffer ohne Krit (D+A) | Tiefer Schnitt: Krit gegen Ziel mit Zustand +15 % (D+A) |
| Leben | Letzte Bastion: unter 30 % −20 % Schaden (D+A) | Zweiter Atem: Level-up heilt 20 % (nur D) | Schutzschicht: 5 % Leben als Barriere (D+A) |
| Erneuerung | Ruhige Heilung: Regeneration ×2 nach 3 s ohne Schaden (D+A) | Glutdurst: Brand-Takte voller Lebensraub (D+A) | Heilkraft: +20 % erhaltene Heilung (D+A) |
| Tempo | Leichter Fuß: nach Blink 2 s +20 % Tempo (D+A) | Erfahrungsfluss: EP-Kugel −2 % Abklingzeit, max. 5/s (nur D) | Leichter Sprung: Blink-Abklingzeit −20 % (D+A) |
| Geschosse | Volltreffer: erstes Ziel +20 % (D+A, Feuerball) | Anlauf: nach 300 Flug +30 % Größe (D+A, Feuerball) | Zweite Chance: Fehlschuss erstattet 30 %, einmal je Wurf (D+A, Feuerball) |
| Flächen | Brennpunkt: innere Hälfte +15 % (D+A: Explosion, Puls) | Gedränge: +3 %/Gegner über dem 3., max. +30 % (D+A) | Taktgeber: Auren 10 % schneller (nur D) |
| Elemente | Nachhall: Zustände 30 % länger (D+A) | Wechselwirkung: zwei Zustände +15 % (D+A) | Bezwinger: Elite/Boss +25 % Zustandsstärke (D+A) |

**Bewusst anders:**

- Vier Ersatz-Texte aus Etappe 0 statt der PRD-Tabelle: Krit A (Zustandsstärke statt „nächster Wurf schneller“),
  Erneuerung C (+20 % erhaltene Heilung statt Kill-Heilung), Tempo C (Blink-Abklingzeit statt Bewegung/Stand),
  Elemente C (Zustandsstärke gegen Elite und Bosse statt „erster Treffer ohne Zustand“).
- Krit C ist „Krits gegen Gegner mit Zustand machen 15 % mehr Schaden“ (ein Faktor auf den Treffer, wie Schock),
  nicht +15 Punkte Krit-Schaden.
- Geschosse und Flächen wirken nur an Geschossen und Flächen des Start-Zaubers (wie Ruhepol): Feuerball (Haupttreffer
  und Explosion) und Pulsschlag; der Kettenblitz hat keine. Volltreffer trifft nur den Haupttreffer, die Explosion
  bekommt Brennpunkt/Gedränge (Abstand zur Mitte, alle Gegner in ihr zählen).
- Nur im Dungeon (`dungeon_only`, Anzeige folgt in Etappe 8): Zweiter Atem (keine Level-ups im Boss-Kampf),
  Erfahrungsfluss (keine EP-Kugeln), Taktgeber (Auren sind Dungeon-Karten).
- PRD 5.4 nennt `PassiveMasteryThemeDef`/`mastery_theme`; die Namen heißen `PassiveSpecialization…` (siehe oben).
- Die Meisterschaften sind noch nicht im Spiel wählbar: Leiste und Zeichen am großen Knoten kommen mit Etappe 8,
  Regeln-Fenster und Enzyklopädie mit Etappe 9. Bis dahin wählt nur `GameState.choose_passive_specialization`
  (Tests). Die Schwellen wirken schon.

**Von Claude Code entschieden:**

- Namen der 24 Wahlen und die acht Akzentfarben (Angriff Glutrot, Krit Gold, Leben Karmin, Erneuerung Grün, Tempo
  Cyan, Geschosse Rosa, Flächen Bernstein, Elemente Indigo).
- „Volles Leben“ = Leben an seiner Grenze (mit Am Abgrund bei 35 %; mit Geisterhaut das kleine feste Leben).
- „Gegner im Umkreis“ zählt den Rand des Gegners (wie Sturmfront); im Dungeon einmal je Anwendung der Treffer, in
  der Arena je Bild aus den Zielen (Boss und Diener).
- Die Meisterschaften rechnen als eigener Faktor mal den übrigen Schadens-Regeln (nicht in deren Prozent-Summe).
- Zustände: Bei Krit A zählt der Krit des Treffers, der den Zustand auflegt; Elemente C im Dungeon Elite, im
  Boss-Kampf der Boss (nicht seine Diener). „Zwei Zustände“: Brand, Kälte/Einfrieren (Arena: Frost/Spröde), Schock.
- Geduld: In der Arena zählt jeder Treffer des Zaubers einzeln; im Dungeon zählen alle Treffer eines Bildes
  zusammen als einer (Explosion und Kette würfeln keinen eigenen Krit, sonst wüchse die Chance mit jeder Explosion).
  Der Bonus endet beim nächsten Krit und geht nie über 100 %. Mit einer Tausch-Rune ohne Krit bleibt Krit verboten.
- Wuchtwurf zählt freigegebene Würfe (Kopien von Instabil und das Zauberecho zählen nicht extra).
- Zweite Chance: einmal je Wurf (sonst wäre ein Fächer aus Geschossen ein fast freier Neuwurf); Zwillinge,
  Splitter und Geschosse mit Treffer zählen nicht.
- Erfahrungsfluss: 2 % der vollen Abklingzeit des letzten Wurfs je Kugel, höchstens fünf Kugeln je Sekunde.
- Zweiter Atem heilt 20 % des maximalen Lebens als Heilung (mit Heilkraft stärker, mit Heilungsminderung schwächer).
- Schutzschicht: 5 % des Lebens vor Geisterhaut kommen zur eigenen Barriere (lädt sich mit der Barriere-Config auf).
- Heilkraft wirkt auf jede Heilung außer Belohnungen, vor Heilungsminderung und Kaltem Blut.
- Taktgeber als Abklingzeit-Verkürzung nur für Auren: 10 % schneller = Abstand / 1,1.
- Glutdurst setzt den Lebensraub-Anteil des Brands auf 1 (Dungeon und Boss-Kampf).

**Simulationswerte:** Meisterschaften und Schwellen zählen nicht in die gemessene Stärke (Test
`test_game_state_passive_specializations.gd`), deshalb ändern sich die Budget-Tests nicht: weiter nur die zwei
bekannten roten in `test_reference_builds.gd` mit denselben Zahlen (1378 statt 1490, 0,171 > 0,15). Keine neue
Simulation gelaufen; die Stärke im Kampf steigt mit Schwellen um bis zu +10 % Schaden, +15 % Leben und +6 Punkte
Abklingzeitverringerung.

**Prüfpunkte im Spiel:**

1. **Schwellen sofort:** Wer 10+ Punkte in Zerstörung hat, sieht im Charakterfenster mehr Schaden; Beständigkeit
   mehr Leben, Gewandtheit mehr Abklingzeitverringerung. Die Wert-Vorschau des Baums zeigt sie nicht (gemessene
   Stärke) – passt das, oder soll der Baum sie anzeigen (Etappe 8 bringt den Zähler)?
2. Ein Spielstand der Version 30 lädt ohne Wahl, Baum und Berufung bleiben.
3. Nach Etappe 8 (Wahl im Spiel): je Thema die drei Wahlen in Dungeon und Boss-Kampf; besonders Leichter Fuß (Tempo
   nach Blink), Anlauf (größere Feuerbälle nach 300), Zweite Chance (Abklingzeit springt bei Fehlschuss),
   Erfahrungsfluss, Zweiter Atem (Heilzahl beim Level-up), Schutzschicht (Barriere zu Kampfbeginn).
4. Balancing: Bezwinger und Offene Wunde (Zustandsstärke) gegen die Bosse, Mitten im Getümmel in großen Horden.

**Testlauf** (`check.ps1`): 1202 Skripte, 10 788 Tests, 10 782 grün, 4 Risky/Pending, 2 rot – nur die zwei
bekannten in `test_reference_builds.gd` mit denselben Zahlen. gdformat und gdlint sauber. Der erste Lauf fand elf
alte Spielstand-Tests mit von Hand geschriebenem `meta_progression`-Block ohne das neue Feld (nachgezogen). Die
Tests entstanden zusammen mit dem Code, nicht vorher rot gesehen. Der Logik-Commit allein ist rot (die Tests der
Meisterschaften laden sie aus der `passive_tree.tres` im folgenden Config-Commit).

**Nachtrag (Prüfung nach den Commits):** Leben und Barriere geprüft: `set_maximums` setzt die eigene Barriere jedes
Mal neu, Schutzschicht stapelt sich also nicht. Neuer Test `test_dungeon_spellcaster_specializations.gd` für
Zweiter Atem über `DungeonSpellcaster.on_loot_collected` (die Welt ruft es jedes Bild auf). Nur auf Ebene der Regeln
getestet, nicht über Szene/Spellcaster: Geduld, Zweite Chance, Erfahrungsfluss (`_note_specialization`,
`PlayerSpellcaster._on_own_hit/_on_own_miss`) und Leichter Fuß (`PlayerCharacter.boost_speed_after_blink`) – im
Spieltest nach Etappe 8 prüfen.

**Risiken:** `PlayerVitals` hat jetzt 20 öffentliche Funktionen (`is_life_full`, Grenze erreicht),
`FireballFlight` ebenfalls 20, `CharacterRules` 19. `dungeon_world.gd` (956) und `boss_arena.gd` (959) sind
nicht gewachsen.

### Etappe 8: Baum-Ansicht – Zeichen, Meisterschafts-Leiste, Sektor-Zähler, Effekte (04.12.2026)

**Fertig:**

- **Leiste der Meisterschaften** (`passive_specialization_bar.tscn/.gd`, `PassiveSpecializationBar`) rechts neben dem Baum
  (`TreeRow` in `passive_tree_page.tscn`, Mindestbreite 340): je Thema eine Karte mit Streifen in der Akzentfarbe des
  Themas, Zustand (gesperrt mit Grund und den großen Knoten des Themas im Infokasten / offen / „Gewählt: …“ / „Ruht: …“)
  und den drei Meisterschaften als Knöpfe mit Name, Text und „Nur im Dungeon“. Die gewählte hat einen Rahmen in der
  Akzentfarbe; ein Klick auf die gewählte tut nichts. Die Kopfzeile klappt eine Karte auf und zu (Lucide chevron);
  offene Themen und solche mit Wahl stehen offen, gesperrte zu. Die Seite wählt über `GameState.choose_passive_specialization`
  (Meldung bei Fehlschlag wie beim Vergeben). Die neu gewählte Karte leuchtet kurz auf (nicht mit „Animationen
  reduzieren“ oder „Blitzen verringern“).
- **Zeichen „Wahl offen“:** vergebene große Knoten, deren Thema noch keine (gültige) Wahl hat
  (`PassiveSpecializations.get_pending_notable_ids`), tragen oben rechts eine Raute in der Akzentfarbe des Themas mit
  hellem Punkt (pulsiert, steht mit „Animationen reduzieren“). Der Infokasten eines großen Knotens nennt sein Thema und,
  ob eine Wahl wartet.
- **Sektor-Zähler** (`PassiveSectorCounter`, `PassiveZoneThresholds.get_next`): unter jedem Sektornamen (beim oberen
  Sektor darüber, immer vom Baum weg) drei Rauten (gefüllt = Schwelle erreicht), „12,5 Punkte · +3 % Angriffsschaden“ und
  „Ab 20: +6 % Angriffsschaden“ bzw. „Alle Schwellen erreicht“. Das Einpassen beim Öffnen rechnet den Zähler mit (zwei
  Durchgänge, weil seine Schrift eine Mindestgröße in Pixeln hat).
- **Wert-Vorschau mit Schwellen** (Wunsch aus Etappe 7): Erreicht der Weg zum überfahrenen Knoten eine neue Schwelle,
  steht sie grün im Infokasten („Sektor-Schwelle Zerstörung ab 10: +3 % Angriffsschaden“) mit dem Hinweis „Wirkt im
  Kampf, zählt aber nicht zur Stärke.“ (`PassiveZoneThresholds.get_newly_reached`). Stärke/DPS/EHP der Vorschau bleiben
  die gemessene Stärke (PRD 5.7, Akzeptanzkriterium 8).
- **Zeichen der Schlüsselknoten:** `PassiveKeystoneDef.glyph` (Pflicht, `validate`), über `PassiveTree` an
  `PassiveNode.glyph`; `PassiveGlyphPainter` zeichnet 17 Linien-Zeichen mit dunklem Rand: Glaskanone Kristall mit Riss,
  Blinkfeuer Pfeil mit Strichen, Scharfschütze Fadenkreuz, Aschenmeer Wellen, Schnellzauber Doppelwinkel, Windglut
  Wirbel, Trollblut Tropfen mit Plus, Bollwerk Schild, Blutzoll Tropfen mit Minus, Seelenfeuer Flamme, Kaltes Blut
  Schneeflocke, Zauberecho Bögen, Gleichklang drei verbundene Punkte, Ruhepol Punkt in zwei Ringen, Reine Lehre drei
  leere Plätze, Am Abgrund Kante mit Pfeil, Geisterhaut Geist. Unter 9 px Radius bleibt das Zeichen weg.
- **Vergabe-Effekt der Schlüsselknoten:** zusätzlich zum Lichtring aller Knoten zwei Wellen in der Farbe des Knotens bis
  zum 4-fachen Radius, das Zeichen wächst auf das 2,6-fache und verblasst. „Animationen reduzieren“: nichts (wie bisher
  der Lichtring); „Blitzen verringern“: nur der normale Ring.
- **Aus Etappe 5 nachgeholt:** Raureif, Gewitter und Siechtum (Thema „Elemente“, `shimmer_theme_ids`) schimmern: zwei
  Bögen in der Kernfarbe laufen langsam um die Scheibe (stehen mit „Animationen reduzieren“). Die große Fassung ist
  länglich (1,7-fach, ihr Stein ebenso).
- Neue Hilfsklassen, damit `passive_tree_view.gd` unter 1000 Zeilen bleibt: `PassiveTreeMarks` (Zeichnen der Zeichen,
  Effekte, Zähler), `PassiveSectorCounter`, `PassiveGlyphPainter`. Die Ansicht hat jetzt 923 Zeilen und 20 öffentliche
  Funktionen (`show_open_choices`, `get_open_choice_ids`; Grenze erreicht). Alle Werte und Texte in
  `PassiveTreeUiConfig` (Gruppen „Meisterschaften“, „Sektor-Zähler“, dazu Größen/Farben/Rückmeldung).
- Tests: `test_passive_tree_view_rules.gd` (7: wartende große Knoten, nächste/neu erreichte Schwelle, Mischzonen),
  `test_passive_keystone_glyphs.gd` (3), `test_passive_tree_specializations.gd` (10: acht Karten, gesperrt mit Grund,
  offen, Wahl per Klick kostenlos, ruhend, „Nur im Dungeon“, Raute bis zur Wahl, Infokasten, Schwelle in der Vorschau,
  Zähler mit halben Punkten); `passive_tree_fixture.gd` mit Zeichen. Ehrlich: Die Domain-Tests habe ich rot gesehen (Parse-
  Fehler, Funktionen fehlten), die Feature-Tests liefen erst nach dem Code und waren gleich grün.

**Bildzeit** (`tools/benchmark_passive_tree.tscn`, eigener Commit vor der Etappe; 1920×1080 mit Fenster, echter Baum mit
324 Knoten, jeder zweite vergeben, 10 freie Punkte, 600 Bilder nach 60 Anlauf, ohne Bildsynchronisierung, RTX 5060 Ti):

| Fall | vorher | nachher |
|---|---|---|
| Ganzer Baum im Bild | 53,2 / 53,4 / 54,4 ms (Zeichnen CPU 11,5 ms) | 56,5 / 56,8 / 56,4 / 56,4 ms (CPU 12,4–12,6 ms), ein Ausreißer 62,4 |
| Hineingezoomt (×4) | 14,7 ms bei 61 Knoten im Bild | 15,7 ms bei 79 Knoten im Bild |

Achtung, beide Fälle nicht ganz gleich: Die Zähler vergrößern die eingepasste Fläche, der Zoom ist nachher 0,273 statt
0,306 (ganzer Baum) bzw. 1,09 statt 1,22 (hineingezoomt, deshalb mehr Knoten im Bild).

Nachher mit Zeichen, Schimmer, Zählern und der Raute an **allen** vergebenen großen Knoten (schlimmster Fall): **rund +6 %**,
unter der 10-%-Grenze früherer PRDs. Der Baum zeichnet weiter nur, was im Fenster liegt; neue Zeichnungen hängen an den
vorhandenen Prüfungen. **Auffällig schon vorher:** Der ganze Baum braucht rund 53 ms je Bild (rund 18 Bilder/s), zum
größten Teil im Skript (`_draw` rund 40 ms, Zeichnen 11,5 ms). Ein Versuch, die Listen-Suchen (`is_allocated`/
`is_reachable`) je Bild durch einen Nachschlag zu ersetzen, brachte nichts messbares und ist wieder raus; die Zeit steckt
in den vielen Zeichenbefehlen (Scheine aus sechs Kreisen, Ringe mit 48 Punkten). Mögliche spätere Verbesserung: Hintergrund und
ruhende Knoten in eine Textur zwischenspeichern und nur Bewegtes je Bild zeichnen. Im Spiel sind meist weniger Knoten
vergeben als im Benchmark (162).

**Bewusst anders als im PRD:**

- **Geisterhaut:** PRD 5.9 wünscht, dass sich „die Lebensleiste im Kopf des Fensters“ in Barriere verwandelt. Die Seite
  des Passivbaums hat keine Lebensleiste; dafür eine eigene einzubauen wäre ein neues Element nur für einen Knoten.
  Geisterhaut bekommt wie alle Schlüsselknoten den Vergabe-Effekt mit ihrem Zeichen (Geist) in ihrer Farbe.
- „Eigener Effekt je Schlüsselknoten“: Der Effekt ist für alle derselbe Ablauf, eigen sind Zeichen und Farbe.
- Die große Fassung hat noch keinen eigenen Präge-Effekt beim Juwelier (Etappe 5 nannte ihn); nur die längliche Form im Baum.
- Die Wahl steht nicht als „kleine Karte mit drei Optionen“ über dem Baum, sondern in der Leiste am Rand (PRD 5.4 nennt
  die Leiste): kein Fenster über dem Baum, also kein Konflikt mit Esc und mit Ziehen/Zoomen.

**Von Claude Code entschieden (bitte prüfen):**

- Leiste immer sichtbar rechts (340 px), der Baum wird dadurch schmaler und beim Öffnen etwas kleiner eingepasst (Zoom
  0,27 statt 0,31 bei 1920×1080). Gesperrte Themen zugeklappt, aufklappbar zum Nachlesen.
- Akzentfarben der Themen nur als Streifen, Rahmen und Raute, nie als Text (Kontrast der acht Farben auf Navy nicht
  gemessen, deshalb nie als Text); Zustand steht als Text da, nicht nur als Farbe.
- Die Raute „Wahl offen“ sitzt an jedem vergebenen großen Knoten eines Themas ohne Wahl (nicht nur am ersten).
- Sektor-Zähler: Schrift mindestens 15 px (darunter kaum lesbar), Bonus der erreichten Stufe in der ersten Zeile.
- Element-Schimmer am Thema „Elemente“ festgemacht (`shimmer_theme_ids`), nicht an einem neuen Feld am Cluster.
- Ein Klick auf die schon gewählte Meisterschaft tut nichts (statt der Meldung „schon gewählt“).

**Simulationswerte:** keine Änderung (nur Anzeige); die gemessene Stärke und die Budget-Tests bleiben wie in Etappe 7.

**Bilder** (`tools/screenshot.gd` mit einer danach gelöschten Hilfsszene, Level 51, Wege zu Glutkern, Raureif, Kaltes Blut und
Zähes Blut, Angriff = Wuchtwurf; selbst angesehen), Ordner `C:\Users\gathe\AppData\Local\Temp\theendboss_screenshots\berufung_e8\`:
`tree_1920x1080.png`, `tree_1280x720.png`, `tree_130_1920x1080.png` (UI-Größe 130 %), `tree_zoom_1920x1080.png` (×3,2 um
Raureif: Zeichen, Raute, Schimmer). Befund: Leiste und Kopfzeile stoßen nicht zusammen, auch bei 130 % nicht; bei 130 %
und am Rand liegt der Zähler von Gewandtheit teils hinter einem großen Knoten des äußeren Rings (Knoten zeichnen über dem
Hintergrund).

**Prüfpunkte im Spiel:**

1. Passivbaum öffnen (Figur → Passivbaum): Rechts die Leiste „Meisterschaften“ mit acht Themen; ohne großen Knoten alle
   „Gesperrt“, Infokasten über einer gesperrten Karte nennt die großen Knoten.
2. Einen großen Knoten vergeben (z. B. Glutkern): Raute am Knoten, Thema „Angriff“ in der Leiste „Offen“; eine
   Meisterschaft anklicken → „Gewählt: …“, Rahmen, Karte leuchtet kurz, Raute weg, Punkte unverändert. Andere wählen geht
   sofort. Großen Knoten zurücknehmen → „Ruht: …“.
3. Zweiter Atem / Erfahrungsfluss / Taktgeber zeigen „Nur im Dungeon“.
4. Sektor-Zähler an den drei Sektornamen: Punkte (halbe bei Mischzonen), Rauten, nächste Schwelle. Einen Knoten
   überfahren, dessen Weg 10 Punkte in einem Sektor erreicht: grüne Zeile „Sektor-Schwelle …“ und der Hinweis.
5. Hineinzoomen: Zeichen in allen 17 Schlüsselknoten lesbar? Einen Schlüsselknoten vergeben: Welle und großes Zeichen;
   mit „Blitzen verringern“ nur der Ring, mit „Animationen reduzieren“ nichts.
6. Raureif/Gewitter/Siechtum schimmern; große Fassung zwischen Festung und Schutzwall länglich.
7. Flüssigkeit beim Ziehen und Zoomen im ganzen Baum (vorher schon rund 18 Bilder/s in der Messung).

**Testlauf:** `check.ps1`: 1206 Skripte, 10 809 Tests, 10 803 grün, 4 Risky/Pending, 2 rot – nur die zwei bekannten in `test_reference_builds.gd` mit denselben Zahlen (1378 statt 1490, 0,171 > 0,15). gdformat und gdlint sauber. Der Logik-Commit allein ist rot (die Seite braucht die Leiste aus `passive_tree_page.tscn`, die Zeichen stehen in `passive_tree.tres`, die Icons in `passive_tree_ui_config.tres`; alles im folgenden Szenen-/Config-Commit).

**Nachtrag (Prüfung nach den Commits):**

- **Fehler behoben:** Das Aufleuchten der gewählten Karte kam nie an. Eine Wahl baut die Leiste im selben Aufruf zweimal neu
  (`meta_progression_changed` und die Meldung der Seite); die erste leuchtete und vergaß das Thema, die zweite baute eine
  Karte ohne Leuchten. Das Thema wird jetzt erst nach dem Bild vergessen (`call_deferred`). Test
  `test_the_chosen_card_lights_up_unless_motion_or_flashing_is_reduced` (vorher rot gesehen) prüft auch, dass mit
  „Animationen reduzieren“ und „Blitzen verringern“ nichts leuchtet.
- Der Infokasten einer gesperrten Karte steht auch an ihrer Kopfzeile (ein Knopf fängt die Maus); Test dazu.
- Nicht getestet: dass der Vergabe-Effekt der Schlüsselknoten mit „Blitzen verringern“ entfällt (nur im Code geprüft).
- Bei UI-Größe 130 % ist der Zoom der Übersicht so klein, dass die Schlüsselknoten unter 9 Einheiten Radius fallen: dort
  stehen die Zeichen erst nach etwas Hineinzoomen (Absicht, kleiner sind sie nicht lesbar).

**Risiken für Etappe 9:** `PassiveTreeView` hat 20 öffentliche Funktionen (Grenze); Neues dort über Hilfsklassen. Regeln-
Fenster/Enzyklopädie sollen die Meisterschaften und Sektor-Schwellen erklären; die Texte der Leiste stehen in
`PassiveTreeUiConfig`, die der Meisterschaften in `passive_tree.tres`.

### Etappe 9: Regeln-Fenster, Enzyklopädie, Dev-Werkzeuge, Abschluss (04.12.2026)

**Fertig:**

- **Neue Seite `InfoSection.Category.VOCATIONS` „Berufungen“** (am Ende des Enums, Wert 37; Beschriftung in
  `DungeonInfoUiConfig.category_labels`). `VocationInfoBuilder` (`src/domain/meta/`) baut: Abschnitt „Regeln der
  Berufung“ (wo, Freischaltung mit dem Boss aus `unlock_boss_id`, ein Punkt je erstmals geschaffter Stufe, höchstens
  `max_allocatable_points` = 6, Stamm/zwei Äste/eine Kernregel, Wechsel `change_cost_black_ember` = 3 Schwarzglut,
  „zählt noch nicht zur angezeigten Stärke“), dann je Berufung ein Abschnitt in ihrer Akzentfarbe mit ihrem Satz und
  allen acht Knoten, jeder als „Stamm · …“ (führt zu beiden Kernregeln), „Ast zu <Kernregel> · …“ oder
  „Kernregel · …“ mit dem Text des Bonus. Texte im `VocationCatalog` (Gruppe „Regeln-Fenster“, `validate()` prüft
  die Platzhalter).
- **Seite „Passivbaum“** (`PassiveTreeInfoBuilder`, Texte in `PassiveTreeConfig`, Gruppe „Regeln-Fenster“):
  neuer Abschnitt **„Sektor-Schwellen“** (Regeln: halbe Punkte der Mischzonen, Ursprung zählt nicht, nur die höchste
  Schwelle, nicht in der Stärke; je Hauptsektor eine Zeile „Zerstörung: ab 10 Punkten +3 % Angriffsschaden · ab 20
  … · ab 30 …“ aus `zone_thresholds`) und **„Meisterschaften“** (Regeln) mit je Thema einem Abschnitt
  „Meisterschaft: <Thema>“ in seiner Akzentfarbe: „Geöffnet von: <große Knoten der Cluster des Themas>“ und die drei
  Meisterschaften mit Text, „Nur im Dungeon.“ bei Zweiter Atem, Erfahrungsfluss und Taktgeber. Die 31 Cluster (Seite
  „Passivbaum-Knoten“), 17 Schlüsselknoten und die große Fassung standen schon da (aus der Config gebaut); dafür jetzt
  Tests.
- **Vier Begriffe** mit „i“ in `ability_list_ui_config.tres`: Berufung, Kernregel, Meisterschaft, Sektor-Schwelle.
- **Barriere:** Die Quellen-Zeile (`CorruptionInfoConfig.barrier_lines`) und der Begriff „Barriere“ nennen die neuen
  Quellen Schutzwall, Schutzschicht, Geisterhaut, Blutschild und Überfluss.
- **Enzyklopädie:** neues Kapitel „Berufungen“ (`[37]`, Akzent Magenta `(0.86, 0.42, 0.78)`, nach „Talente und
  Passivbaum“). **Vor der Freischaltung** sind die drei Berufungen „???“: ihre Abschnitte geschlossen, ihre Namen
  überall verdeckt (`VocationInfoBuilder.get_hidden_names` in `EncyclopediaScreen`); die Regeln bleiben lesbar.
- **`InfoMask.apply(..., kept_names)`:** Namen, die lesbar bleiben sollen, auch wenn ein verdeckter Name in ihnen
  steckt. Gefunden beim Testen: Die Rune „Blutmagie“ ist bis zum Fund verdeckt, das Verdecken ersetzt Text ohne
  Wortgrenzen – aus „Blutmagier“ wurde „???r“. Nach der Freischaltung sind die Namen der Berufungen `kept_names`;
  vorher werden sie vor den Runen verdeckt. Texte für den Spieler außerhalb der Seite „Berufungen“ nennen keine
  Berufung (geprüft: `rg` über `src/config` außerhalb von `vocation_catalog.tres` findet nur Code-Kommentare).
- **Enzyklopädie-Knopf** im Berufungs-Fenster zeigt auf „Berufungen“ (vorher „Passivbaum“).
- **Dev-Werkzeuge** im Berufungs-Fenster (Knopf „Debug-Werkzeuge“ unter der Kopfzeile, nur im Debug-Build, auch im
  gesperrten Fenster): „Dev: Berufung freischalten“ (`GameState.debug_unlock_vocation`), „Dev: +1 Berufungspunkt“
  (`debug_add_vocation_point`, die Stufe aus `VocationNextPoint`; bei 6 Punkten Fehler
  `VOCATION_DEBUG_NO_POINT_LEFT`), „Dev: +3 Schwarzglut“ (so viel wie ein Wechsel, über `collect_dungeon_loot`).
  Die Punkte stehen nicht im Spielstand, deshalb schreiben die ersten beiden **echte Siege in die Boss-Rekorde**
  (`VocationDebug.with_cleared_tier`: ein Versuch und ein Sieg mehr, Bestzeit bleibt, Stufe steigt nie sinkend).
- Tests: neu `test_vocation_info_builder.gd` (8), `test_vocation_debug.gd` (2), `test_game_state_vocation_dev.gd`
  (6); erweitert `test_passive_tree_info_builder` (Schwellen, Themen, 17 Schlüsselknoten, große Fassung),
  `test_dungeon_info_pages` (ARTWORK + 14, Berufungen nicht im Regeln-Fenster des Dungeons, 17 Schlüsselknoten),
  `test_info_mask` (`kept_names`), `test_corruption_info_builder` (Barriere-Quellen), `test_encyclopedia_screen`
  (gesperrt „???“, frei mit Namen, auch „Blutmagier“ neben ungefundener „Blutmagie“), `test_vocation_page` (Knopf,
  Dev-Werkzeuge). **Ehrlich:** Die Tests habe ich diesmal nach dem Code geschrieben, nicht rot gesehen; rot waren nur
  ein Parse-Fehler im Test und der Barriere-Test mit „???r“ (daraus die Korrektur oben).

**Bewusst anders als im PRD:**

- **„Berufungen“ steht nicht im Regeln-Fenster des Dungeons (Esc), nur in der Enzyklopädie**, wie schon die Seite
  „Passivbaum“. Das Regeln-Fenster zeigt seit dem 24.11. nur Seiten des Laufs und verdeckt nichts; die Berufungen
  stünden dort vor dem Deathknight offen da. Gebaut wird die Seite mit den übrigen (`DungeonInfoBuilder`).
- **Kein eigenes „Schwarzglut geben“:** Das gibt es schon im Debug-Item-Geber (+10 je Klick); im Berufungs-Fenster
  kommt dazu der Knopf „+3 Schwarzglut“.
- „Berufungspunkte setzen“ als **„+1 Punkt“** (der nächste echte Punkt), nicht als freie Zahl: Punkte sind die Summe
  der Boss-Stufen; eine Zahl zu setzen hieße Stufen auszudenken oder zu senken.
- Die neuen Cluster stehen wie die alten auf der Seite „Passivbaum-Knoten“ (eine Karte je Cluster), nicht noch einmal
  auf „Passivbaum“.

**Von Claude Code entschieden (bitte prüfen):**

- Die Dev-Knöpfe schreiben echte Boss-Siege (`highest_cleared_tier`, `wins`). Im Code nachgesehen, was daran hängt:
  die nächste Boss-Stufe wird frei (`BossTierCalc`), Dungeons mit Boss-Bedingung (`DungeonProgress`), das aktive
  Raster wächst mit Boss-Stufen (`ActiveGridGrowth`), Fertigkeits-Runen aus dem ersten Sieg kommen beim nächsten Start
  bzw. stehen beim Händler (`SkillRuneGrant`, `ShopPurchase`), die Siege zählen in der Profil-Statistik
  (`AccountSummary`). Umgekehrt gibt ein Dev-Sieg **keine** Beute und keine Schwarzglut (er geht nicht über
  `record_boss_result`). Für Tests eines frischen Spielstands also einen Test-Spielstand nehmen.
- Kapitel-Farbe Magenta (unterscheidet sich von allen anderen Kapiteln); Begriffe Berufung/Kernregel in derselben
  Farbe, Meisterschaft/Sektor-Schwelle im Gold des Kapitels „Talente und Passivbaum“. Ohne den Skill `ui-ux-pro-max`
  gewählt (nur Farbpunkte und Reiter-Marker, nie Text in der Farbe) – bitte ansehen.
- Knoten der Berufung als „Stamm“/„Ast zu …“/„Kernregel“ beschriftet (nicht als Baum gezeichnet).

**Erwartete Simulationswerte:** unverändert (nur Texte, Enzyklopädie, Dev-Werkzeuge).

**Akzeptanzkriterien (PRD 8):**

1. Wahl nach dem ersten Deathknight-Sieg, vorher gesperrt mit Grund – per Test (`test_vocation_page`,
   `test_game_state_vocations`, `test_main_vocations`, Etappen 2/4). **Daniels Blick.**
2. Punkte aus Erstsiegen je Stufe, mit 6 genau eine Kernregel – per Test (`test_vocation_allocation`,
   `test_vocation_catalog` „six points reach exactly one core rule“, Etappe 2).
3. Jede der sechs Kernregeln ändert das Spiel im Dungeon und im Boss-Kampf – per Test
   (`test_dungeon_hit_applier_vocation_rules`, `test_dungeon_world_character_rules`, `test_boss_arena_vocation_rules`,
   `test_player_vitals_vocation_rules`, Etappe 3). „Sichtbar anders spielen“: **Daniels Spieltest.**
4. Wechsel kostet Schwarzglut, behält die Punkte – per Test (`test_vocation_change`, `test_game_state_vocations`,
   `test_vocation_page`).
5. 31 Cluster, 17 Schlüsselknoten, große Fassung mit 1×2-Relikt, Generator-Tests grün – per Test
   (`test_passive_tree_config`, `test_tree_socket_large`, Generator-Tests, Etappe 5).
6. Alter Spielstand: Punkte frei, Hinweis, Relikte bleiben – per Test (`test_save_wider_passive_tree`, Etappe 5).
7. Je Thema genau eine Meisterschaft, sobald ein großer Knoten vergeben ist – per Test
   (`test_passive_specializations`, `test_game_state_passive_specializations`, `test_passive_tree_specializations`,
   Etappen 7/8). **Daniels Blick** auf die Leiste.
8. Gemessene Stärke unverändert – `measure_ladder.gd -- 100 0` nach dieser Etappe **Zeile für Zeile gleich** der
   Vorher-Messung aus Etappe 0 (Kein Gear 100/100, Normales Gear 177/186, Viel gegrindet 218/229, Mittleres Gear
   384/467, Deathknight-Gear 558/678, Endgear 850/1378); dazu `test_game_state_passive_specializations` (gemessen ohne
   Meisterschaften/Schwellen). Budget-Tests: weiter nur die zwei bekannten roten.
9. Alles Neue im Regeln-Fenster/in der Enzyklopädie, jede Berufung mit eigener Akzentfarbe – per Test
   (`test_vocation_info_builder`, `test_passive_tree_info_builder`, `test_vocation_catalog` Akzentfarben); die
   Seiten selbst **nicht im Bild** angesehen. **Daniels Blick.**

`docs/asset-lizenzen.md`: Lucide `crown` und `lock` (Etappe 4) in die Lucide-Zeile nachgetragen. Sonst keine neuen
Bilder oder Töne in diesem PRD (Emblem, Zeichen, Effekte sind gezeichnet; der Wahl-Moment nutzt den vorhandenen Ton
LEGENDARY_CARD). `docs/sprites.md`: nichts nachzutragen.

**Prüfpunkte im Spiel:**

1. Enzyklopädie → Kapitel „Berufungen“ (nach „Talente und Passivbaum“): mit einem Spielstand ohne Deathknight-Sieg
   „Regeln der Berufung“ lesbar, die drei Berufungen als „???“. Nach dem Sieg: Pyromant, Sturmrufer, Blutmagier in
   ihren Farben, je acht Zeilen „Stamm · …“, „Ast zu … · …“, „Kernregel · …“. Bei 130 % Oberfläche: nichts
   abgeschnitten?
2. Enzyklopädie → „Talente und Passivbaum“ → „Passivbaum“: Abschnitte „Sektor-Schwellen“ (drei Zeilen mit Farbpunkt)
   und „Meisterschaften“ mit acht Themen in ihren Farben, je „Geöffnet von: …“ und drei Meisterschaften.
3. Seite „Begriffe“ (auch im Esc-Fenster des Dungeons): Berufung, Kernregel, Meisterschaft, Sektor-Schwelle mit „i“;
   Abschnitt „Barriere“ nennt die neuen Quellen.
4. Berufungs-Fenster → Knopf „Enzyklopädie“ oben rechts öffnet „Berufungen“.
5. Berufungs-Fenster (Debug-Build) → „Debug-Werkzeuge“ aufklappen: „Berufung freischalten“ (Fenster wechselt zur
   Auswahl), „+1 Berufungspunkt“ (Kopfzeile zählt hoch, „Nächster Punkt“ springt weiter), „+3 Schwarzglut“ (Wechsel
   wird möglich). Achtung: schreibt echte Boss-Siege (siehe oben). Die Zeile „Debug-Werkzeuge“ steht im Debug-Build
  zwischen Kopfzeile und Karten (rund 44 px): Passt bei UI-Größe 130 % die vergrößerte gewählte Karte noch über die
  Hinweiszeile (Nachbesserung 4)? Nicht im Bild geprüft.

**Testlauf** (`check.ps1`): 1209 Skripte, 10 837 Tests, 10 831 grün, 4 Risky/Pending, 2 rot – nur die zwei
bekannten in `test_reference_builds.gd` mit denselben Zahlen (1378 statt 1490, 0,171 > 0,15). gdformat und gdlint
sauber; danach im Nachtrag ein Test mehr (Dev-Knöpfe ohne Spiel, `test_vocation_page` einzeln 14/14 grün). Der
Logik-Commit allein ist rot (Dev-Zeile und Knopf in `vocation_page.tscn`, Kapitel in
`encyclopedia_config.tres`, Begriffe in `ability_list_ui_config.tres` kommen im folgenden Szenen-/Config-Commit).

**Risiken / offen:**

- `VocationPage` hat jetzt die Dev-Zeile im Code (wie der Passivbaum); Fenster-Tests prüfen sie mit und ohne Spiel.
- Das Verdecken der Enzyklopädie ersetzt weiter ohne Wortgrenzen; `kept_names` behebt nur den bekannten Fall. Neue
  Namen, in denen ein verdeckbarer Name steckt, brauchen dasselbe.
- Offen aus früheren Etappen: Spieltest der Kernregeln, Meisterschaften und Schwellen; Bildzeit des ganzen Baums
  (rund 18 Bilder/s schon vorher).


## Zauber, Auslöser und Runenwörter (PRD_Zauber2_Ausloeser_Runenwoerter, Build-Vielfalt Teil 5, ab 03.12.2026)

### Etappe 0: Stand nach PRD 4, Warlock-Heilung je Geschoss, Vorher-Messung (04.12.2026)

**Stand:** nur gelesen und gemessen, kein Code geändert.

**Stand nach PRD 4 (für Block A wichtig):**
- Start-Zauber: Im Dungeon `StartSpell` (Feuerball über `DungeonFireballShots`, Kettenblitz und Pulsschlag als `InstantStartSpell`), im Boss-Kampf `ArenaSpell` (`FireballArenaSpell` über die Salve der `FireballWeapon`, Kettenblitz und Pulsschlag als `InstantArenaSpell`). Neue Zauber hängen sich an `DungeonAbility.START_SPELL_SOURCES`, `DungeonSpellcaster._create_start_spell` und `PlayerSpellcaster._create_start_spell`.
- Fertigkeits-Runen: Feuerball, Kettenblitz (Warlock), Pulsschlag (Deathknight); die Sperre im Händler bis zum ersten Sieg (`SkillRuneDef.first_victory_boss_id`) und das Nachreichen an alte Spielstände (`SkillRuneGrant`) sind allgemein, ein neuer Eintrag im Katalog genügt.
- Fähigkeitsleiste wie im PRD beschrieben: `ability_secondary` und `ability_1` bis `ability_3` sind leer.
- Große Dateien: `dungeon_world.gd` 956, `boss_arena.gd` 959 Zeilen (Grenze 1000).
- Spielstand Schema 31.

**Warlock-Heilung je Geschoss (PRD 2, Vorgabe: ja):** stimmt schon. Jedes Geschoss der Salve, das die Arena verlässt, ohne etwas getroffen zu haben, ist ein eigener Fehlschuss (`_resolve_miss` → `fireball_missed` → `heal_on_player_miss(1)`); mehrere Geschosse (Mehrfachschuss, Feuerring) heilen also je Geschoss. Zwillinge (Zwillingsfeuer) zählen nicht, Geschosse von Spiegelbild (`launch_echo`) sind gewöhnliche Flüge und zählen. Der Deathknight heilt auf demselben Weg. Was über diese Salve fliegt, erbt das ohne eigenen Code (die Frostlanze in Etappe 1).

**Vorher-Messung** (`measure_ladder.gd -- 100 0`), gleich der von PRD 4 Etappe 0:

| Figur | Stärke | mit Talenten | DPS | EHP | Grundwerte | Ausrüstung | Passivbaum | Talente | Stab und Runen |
|---|---|---|---|---|---|---|---|---|---|
| Kein Gear | 100 | 100 | 2.10 | 100 | 100,0 % | 0,0 % | 0,0 % | 0,0 % | 0,0 % |
| Normales Gear | 177 | 186 | 4.02 | 180 | 53,9 % | 26,5 % | 10,5 % | 3,6 % | 5,5 % |
| Viel gegrindet | 218 | 229 | 6.12 | 180 | 43,7 % | 24,2 % | 21,6 % | 3,2 % | 7,3 % |
| Mittleres Gear | 384 | 467 | 13.99 | 327 | 21,4 % | 46,4 % | 15,0 % | 9,9 % | 7,3 % |
| Deathknight-Gear | 558 | 678 | 31.52 | 306 | 14,8 % | 51,9 % | 12,0 % | 8,7 % | 12,8 % |
| Endgear | 850 | 1378 | 71.76 | 555 | 7,3 % | 50,5 % | 11,8 % | 17,1 % | 13,3 % |

**Prüfpunkte im Spiel:** keine.

### Etappe 1: Frostlanze in Dungeon und Boss-Kampf, Fertigkeits-Rune, Quelle (04.12.2026)

**Fertig:**
- `FrostLanceConfig` (`src/config/dungeon/frost_lance_config.tres`, an `DungeonAbilitiesConfig.frost_lance`): Schaden 2,2 × Angriffsschaden, Abklingzeit 1400 ms, Reichweite 750, Tempo 420, Durchschlag 2, Kälte × 2, Zersplittern 60 % im Umkreis 120; Tags Projektil und Frost; `validate()` mit Test.
- `DungeonAbility.Id.FROST_LANCE` (Quelle `frost_lance`), `AbilityHit.chill_factor`/`shatter_share`/`shatter_radius_px`.
- Dungeon: `FrostLanceStartSpell` fliegt mit `DungeonFireballShots` (Quelle und Marken je Flug, `_mark`), `StatusParams.for_hit` vervielfacht die Kälte, `EnemyChill.shatter()` und `FrostShatter.shards_in_crowd` in `DungeonHitApplier`.
- Boss-Kampf: `FrostLanceArenaSpell` baut eine eigene `BossFireballVolley` (Tempo, Abklingzeit aus der Config) und setzt sie in die `FireballWeapon` (`use_volley`); `BossFireballBoost` trägt Kälte-Faktor und Zersplittern, `BossConditions.apply` den Faktor, `BossArenaConditions.note_direct_hit` (am `hit_registered` des Zaubernden) und `FrostShatter.ticks_in_arena` das Zersplittern.
- Fertigkeits-Rune „Frostlanze“ (Akzent Gletscherweiß `Color(0.86, 0.95, 1)`) im Katalog, erster Sieg über den Seelenhirten, danach beim Händler für 300 Gold; alte Spielstände mit Seelenhirte-Sieg bekommen sie nachgereicht. Item-Bild (Eislanze mit zwei Splittern), Symbol in der Fähigkeitsleiste und im Lauf, Name für Relikte („Benötigt: Frostlanze“), Platzhalter `{speed}`, `{pierce}`, `{chill_factor}`, `{shatter_percent}`, `{shatter_radius}` für die Runen-Texte.
- `dungeon_world.gd` (956) und `boss_arena.gd` (959) nicht länger; in `boss_arena.gd` nur der Aufruf `BossArenaConditions.for_arena(_caster, …)` geändert.

**Bewusst anders als im PRD:**
- Zersplittern im Dungeon trifft auch den getroffenen Gegner selbst (das PRD sagt „im Umkreis“; so lohnt es auch gegen einzelne Gegner).
- Im Boss-Kampf kommen die Scherben im nächsten Bild als Takte (wie Brand: kein Trefferton, gesammelte Zahl), nicht als eigener Treffer. Der Treffer, der den Boss erst spröde macht, zersplittert noch nicht.
- Die Optik ist vorläufig: die Frostlanze sieht aus wie ein Frost-Feuerball, nutzt dessen Ton, beim Zersplittern im Boss-Kampf nur ein Frost-Aufleuchten, im Dungeon keins. Echte Optik in Etappe 5.

**Von Claude Code entschieden:**
- Die Lanze fliegt mit den Geschossen des Feuerballs. Dadurch wirken alle Projektil-Runen, Kunstwerke der Geschosse (Zwillingsfeuer, Glutkern, Spiegelbild), Relikte und Schlüsselknoten für Geschosse auch mit ihr; das weicht von der Regel aus PRD 2 („Geschoss-Kunstwerke nur Feuerball“) bewusst ab, weil der Spieler sonst sein Geschoss-Gear verliert. Die Talente des Feuerballs wirken nicht.
- „Durchschlägt 2“ = fliegt durch zwei Gegner und trifft bis zu drei; Durchbohren-Runen kommen dazu.
- Doppelte Kälte bei allen Treffern der Lanze (auch Explosion, Zwilling), Zersplittern nur beim direkten Treffer, nicht bei Zwillingen und Explosionen.
- Scherben im Dungeon: 60 % des Treffers vor den Faktoren des Gegners, Frost, ohne Krit und ohne Zusatzboni verderbter Runen, mit Lebensraub-Anteil und Zustandsstärke des Treffers; sie zersplittern nicht weiter. Das Einfrieren endet wie beim Auftauen (Kälte 0, danach Immunität). Ob eingefroren, zählt vor dem Treffer; auch ein tödlicher Treffer zersplittert.
- Scherben im Boss-Kampf: Anteil vom Schaden des Treffers nach den Angriffs-Regeln der Figur (erzwungener Krit, Verstärkung) und vor Spröde, an jedem Ziel mal dessen Faktor (Spröde am Boss), voller Lebensraub-Anteil. Ein Test lässt eine echte Lanze auf das spröde Übungsziel fliegen und prüft die Scherbe (60 % des Treffers).
- Die Beschreibung der Rune nennt „die Frostlanze“, nicht „Frostlanzen“, damit die Enzyklopädie den Namen vor dem Fund sauber als „???“ zeigt.
- Reichweite 750 wie der Feuerball.

**Simulation:** `measure_ladder.gd -- 100 0` unverändert (Tabelle wie in Etappe 0); die Frostlanze zählt wie vorgegeben nicht zur Spielerstärke.

**Prüfpunkte im Spiel:**
1. Nach dem ersten Sieg über den Seelenhirten liegt die Rune „Frostlanze“ im Lager (ältere Spielstände mit Sieg bekommen sie beim Laden); danach ist sie beim Händler für 300 Gold.
2. Dungeon: Die Lanze fliegt sichtbar langsamer als der Feuerball, durchschlägt zwei Gegner, Gegner frieren schneller ein; trifft sie einen eingefrorenen Gegner, nehmen er und Gegner im Umkreis Schaden, und er taut auf.
3. Boss-Kampf: Die Frostleiste füllt sich schnell; ist der Boss spröde, kommt zu jedem Lanzentreffer eine zweite Zahl dazu, nahe Diener nehmen mit Schaden. Lanzen, die beim Warlock danebengehen, heilen ihn.
4. Fühlt sich 2,2 × Schaden bei 1,4 s Abklingzeit gut an (Abstand zum Feuerball)?
5. Bild der Rune im Lager und Symbol in der Fähigkeitsleiste.

### Etappe 2: Glutstrahl samt Tag Kanal, Bündelung, Streulicht (04.12.2026)

**Fertig:**
- Tag `AbilityTag.Tag.CHANNEL` (256, „Kanal“) in allen fünf `@export_flags`-Listen und in `RuneUiConfig.tag_names`.
- `EmberBeamConfig` (`src/config/dungeon/ember_beam_config.tres`, an `DungeonAbilitiesConfig.ember_beam`): 0,22 × Angriffsschaden je Takt, Takt = `base_cooldown_ms` 150, Reichweite 380, Aufheizen +10 % je 500 ms bis +100 %, 20 % langsamer, Strahl im Boss-Kampf 600 lang und 24 breit, vorläufige Optik (Breite, Grundfarbe, Weißglut, Breite der Nebenstrahlen); Tags Feuer und Kanal; `validate()` mit Test.
- `EmberBeamChannel` (Domain, Dungeon und Arena gleich): erster Takt sofort beim Anbrennen, danach je Takt mit Restzeit (der Takt bleibt bei 16-ms-Bildern genau); ein Wurf beim Anbrennen und je volle Sekunde; Aufheizen in Stufen, neues Ziel = 0, Ausgehen setzt alles zurück.
- Dungeon: `EmberBeamStartSpell` (ein `InstantStartSpell`, der nie wirft) brennt über `DungeonSpellcaster._channel_beam` in `cast`, die Takte kommen mit `advance` zurück (Lebensraub-Anteil, Meisterschaften wie bisher). Er bleibt am Ziel, solange es lebt und in Reichweite ist; der Takt ist `stats.cooldown_ms` (Abklingzeitverringerung, Schnellfeuer, Runen-Preise).
- Boss-Kampf: `EmberBeamArenaSpell` (ein `InstantArenaSpell`) brennt über `PlayerSpellcaster._channel_beam` in `advance`; `try_cast_at` merkt sich nur „gehalten“ und das Ziel; wer im nächsten Frame nicht mehr hält, lässt los. Takt = `get_cooldown_duration_ms` (Verringerung aus den Endwerten mal Runen).
- Langsamer: `PlayerCharacter.channel_speed_factor`, von beiden Zaubernden je Bild gesetzt (Dungeon und Arena laufen über `advance_in`).
- Runen Bündelung (`focus_beam`, `BeamFocusEffect`) und Streulicht (`split_beam`, `SplitBeamEffect`) mit `BeamShape` an `AbilityEffectTally`, `EffectiveAbilityStats` und `BossFireballBoost`; Stärke-Texte; Item-Bilder (je 3 Stufen) und Glyphen; Beute-Pool mit Gewicht 0,3.
- Fertigkeits-Rune „Glutstrahl“ (Akzent Weißglut `Color(1, 0.88, 0.6)`), erster Sieg über den Archivar, danach beim Händler für 300 Gold; alte Spielstände mit Archivar-Sieg bekommen sie nachgereicht (`SkillRuneGrant`, ohne neuen Code). Platzhalter `{tick}`, `{heat_step}`, `{heat_percent}`, `{heat_max}`, `{slow_percent}`, `{beam_length}` für die Runen-Texte; Symbol in Fähigkeitsleiste und Lauf; Name für Relikte.
- Vorläufige Optik `EmberBeamView`: Linie von der Stabspitze zum Ziel, mit dem Aufheizen von Orange zu Weiß und doppelt so dick; Nebenstrahlen dünner vom Ziel aus.
- `dungeon_world.gd` und `boss_arena.gd` nicht angefasst. `PlayerSpellcaster` bleibt bei 19 öffentlichen Funktionen (nur private dazu; Stabspitze im Käfig und Werte eines Wurfs als `_clamp_to_cage`/`_adapt_stats` herausgezogen, vom Feuerball mitbenutzt).

**Bewusst anders als im PRD:**
- Tests und Umsetzung sind in diesem Durchgang zusammen entstanden (nicht erst rot gesehen); die Tests rechnen ihre Werte aus der Config nach.
- Die Optik ist vorläufig (Linie statt Shader, Funken, Licht, Hitzeflimmern) und ohne eigenen Ton; die echte kommt in Etappe 5.

**Von Claude Code entschieden:**
- **Wurf** = beim Anbrennen und danach je volle Sekunde (nicht erst am Ende der Sekunde): Auch kurzes Antippen kostet Aderlass einmal. Aderlass zahlt je Wurf; kann er nicht zahlen (Geisterhaut ohne Barriere), geht der Strahl aus. Meisterschaften „jeder n-te Wurf“ zählen Würfe, der stärkere n-te Wurf gilt die ganze Sekunde. Blinkfeuer macht ganze Würfe kritisch.
- **Instabil** (doppelt/ausfallen) und **Zauberecho** wirken auf den Strahl nicht; das Zauberecho verlängert dafür auch seinen Takt nicht (sonst nur ein Nachteil).
- **Aufheizen** in Stufen (+10 % erst nach vollen 0,5 s), Bündelung beschleunigt die Zeit des Aufheizens (30 % schneller = Stufe nach 0,385 s).
- **Ziel im Dungeon** bleibt, solange es lebt und seine Mitte in Reichweite ist (sonst würde das Aufheizen in der Horde dauernd neu beginnen). Ohne Gegner in Reichweite ist der Strahl aus, die Figur schnell.
- **Boss-Kampf:** Länge des Strahls 600 (das PRD nennt keine; die Arena ist breiter, der Strahl soll Nähe verlangen, aber nicht in den Nahkampf zwingen), Breite der Ziel-Linie 24 wie der Kettenblitz. Hält man `fire` ohne Ziel auf der Strecke, ist der Strahl bis zu seinem Ende sichtbar, macht aber nichts und verlangsamt nicht. Im Käfig trifft er die Wand.
- **Boss-Mechaniken je Treffer:** Nur der erste Takt je Wurf ist ein Treffer (`hit_registered`: Spiegelschild des Archivars, Laternen, Siegel, Kristalle, Meisterschaft „Geduld“), die übrigen Takte und alle Nebenstrahlen sind Effekt-Treffer mit vollem Lebensraub (wie die erneuten Einschläge des Kettenblitzes). Sonst würfe der Spiegelschild sieben Treffer je Sekunde zurück. Schilde (deflect) wirken auf jeden Takt.
- **Streulicht:** Nebenziele sind die Gegner, die dem Ziel am nächsten sind (Dungeon: in Reichweite der Figur; Arena: höchstens eine Strahllänge vom Ziel, nie Käfig, Siegel, Kristalle); je Nebenziel ein eigener Krit-Wurf, Schaden vom Takt ohne Aufheizen. Zwei Streulicht-Runen zählen nicht doppelt (es gelten die meisten Ziele und der höchste Anteil); zwei Bündelungen addieren das Aufheizen, die Reichweiten-Abzüge multiplizieren sich. Bündelung kürzt auch den Strahl im Boss-Kampf.
- **Stufen 4–6** nach der Regel „Schritt von Stufe 2 auf 3 fortsetzen“ (`test_rune_levels_above_three`): Bündelung 75 / 90 / 105 % schneller (immer −20 % Reichweite), Streulicht 2 Ziele mit 70 / 85 / 100 %.
- **Herkunft:** Beide Runen fallen mit Gewicht 0,3 (halb so oft wie die übrigen Runen der Zauber): Mit 0,6 fände ein Feuerball-Spieler aus der Gold-Truhe nur noch zu 46 % eine passende Rune statt der festgelegten 50 % ± 3 (`test_rune_drop`), mit 0,3 zu gut 47 %. Die Truhen-Chancen bleiben; beim Händler gibt es nur die Fertigkeits-Rune (300 Gold wie die Frostlanze, nicht 600 wie die Runenmine).
- **Farben:** Glutstrahl Weißglut `(1, 0.88, 0.6)` (warm, deutlich vom kalten Gletscherweiß der Frostlanze getrennt), Bündelung Glutgold `(1, 0.78, 0.35)`, Streulicht Rosa `(0.98, 0.55, 0.75)`; Strahlfarbe Orange `(1, 0.55, 0.15)` bis Weiß `(1, 0.97, 0.85)`. Ohne `ui-ux-pro-max` (vorläufige Optik, Etappe 5 macht sie neu).
- Lebensraub-Anteil 1 (der Lebensraub folgt ohnehin dem Schaden). Feuerball-Talente und Geschoss-Kunstwerke wirken nicht; Kunstwerke, die auf Treffer und Kills des Start-Zaubers hören, hören auf ihn.
- Grobe Stärke: kalt 0,22 / 0,15 s ≈ 1,47 × Angriffsschaden je Sekunde, voll aufgeheizt (nach 5 s auf einem Ziel) ≈ 2,93 × gegen den Feuerball mit 2 × je Sekunde – ein Einzelziel-Zauber, der Geduld belohnt.

**Simulation:** keine geänderten Werte; der Glutstrahl und die zwei Runen zählen wie vorgegeben nicht zur Spielerstärke (Faktoren 1, kein Gewicht).

**Risiken für spätere Etappen:**
- Alles, was je Treffer auslöst (Kunstwerke wie Glutsprung, Zusatzboni verderbter Runen wie Schildfunke, Donnerschlag, Krit-Glut), bekommt beim Strahl rund sieben Treffer je Sekunde. Wo es keine Obergrenze je Sekunde gibt, sollte Etappe 5 oder 6 sie nachziehen (PRD 4.2 verlangt sie).
- Die Meisterschaft „Geduld“ sieht im Boss-Kampf nur den ersten Takt je Wurf, im Dungeon jeden Takt.
- Etappe 10 (ausgelöstes Wirken „1 s Strahl auf das Ziel“) kann `EmberBeamChannel` wiederverwenden; `strike` des Strahls ist heute leer.

**Prüfpunkte im Spiel:**
1. Dungeon, Dev-Leiste „Start-Zauber wechseln“ → Glutstrahl (oder Rune per Debug-Item-Geber in den Stab): Der Strahl haftet am nächsten Gegner, wird in etwa 5 s von Orange zu Weiß und dicker, bleibt am Gegner, auch wenn ein anderer näher kommt; die Figur läuft spürbar langsamer, solange er brennt, und wieder normal, wenn kein Gegner in Reichweite (380) ist.
2. Boss-Kampf mit der Rune im Stab: linke Maustaste halten → Strahl zur Maus (bis 600 weit), Boss nimmt viele kleine Zahlen; Loslassen und neu drücken beginnt wieder kalt. Beim Archivar mit aktivem Spiegelschild darf nur ungefähr ein Rückwurf je Sekunde kommen, nicht sieben.
3. Runen „Bündelung“ und „Streulicht“ (Debug-Item-Geber, Stufen 1–3) in den Stab: Bündelung heizt schneller, der Strahl reicht kürzer; Streulicht zeigt dünnere Linien vom Ziel zu den nächsten Gegnern, im Boss-Kampf zu Dienern, nie zu Siegeln oder Kristallen.
4. Nach dem ersten Sieg über den Archivar liegt die Rune „Glutstrahl“ im Lager (ältere Spielstände mit Sieg bekommen sie beim Laden), danach beim Händler für 300 Gold. Bild der Rune und Symbol in der Fähigkeitsleiste ansehen.
5. Gefühl: 20 % langsamer gegen bis zu doppelten Schaden – lohnt sich das Stehenbleiben auf einem Ziel? Ist 600 als Strahllänge im Boss-Kampf gut?

### Nachbesserung 2: Glutstrahl – Auslöser je Treffer einmal je Sekunde (04.12.2026)

**Fertig:** Beim Glutstrahl zählt für alles, was je Treffer auslöst, nur ein Takt je Wurf (der erste Takt am Ziel nach dem Beginn jeder vollen Sekunde); die übrigen Takte und alle Nebenstrahlen (Streulicht) tragen das Merkmal `AbilityHit.is_minor_tick` (Dungeon) bzw. `DamageRoll.is_minor_tick` (Boss-Kampf, gesetzt in `EmberBeamArenaSpell` an jedem Effekt-Treffer). Der Schaden, der Lebensraub und die Zustände der Takte bleiben unverändert.
- Übersprungen werden: Goldader (Krit, Zusatzbonus verderbter Runen, `DungeonHitApplier`), Schildfunke/Blutquell aus Krits im Boss-Kampf (`BossArenaConditions.register_hit`), Krit-Glut und die Stapel des Schmelzpunkts (`ArtworkOffense.amplify` mit `counts_as_hit`, im Boss-Kampf `amplify_roll`), die Meisterschaft „Geduld“ im Dungeon (`DungeonSpellcaster._note_specialization`), die Seelenernte im Boss-Kampf (nur gezählte Takte geben Stapel). Im Boss-Kampf zählten Boss-Mechaniken je Treffer und „Geduld“ schon seit Etappe 2 nur den ersten Takt.
- Dungeon und Arena gleich. `boss_arena.gd` nicht länger (zwei Zeilen geändert: `amplify_roll`, `with_damage`).

**Von Claude Code entschieden:**
- Weiter je Takt wirken: der Zuschlag des Schmelzpunkts (nur kein neuer Stapel), der Letzte Funke (macht jeden Takt kritisch), Gnadenstoß, Erstschlag, Großwildjäger und Elementgeprägt (Schadensfaktoren bzw. Anteil, keine Auslöser), Schildfunke/Blutquell aus Kills (je Kill, schon je Sekunde gedeckelt), Donnerschlag (je Sekunde gedeckelt, PRD 4.5 „zählt Takte“), Aschenwirbel (eigene Wartezeit).
- Tests sind zusammen mit dem Code entstanden (nicht erst rot gesehen).

**Prüfpunkte im Spiel:**
1. Dungeon mit Glutstrahl und einer verderbten Rune „Goldader“ im Stab: Goldwürfe kommen höchstens etwa einmal je Sekunde, nicht bei jedem kritischen Takt.
2. Boss-Kampf mit Kunstwerk „Schmelzpunkt“: Die Stapel am Boss wachsen beim Strahl um etwa einen je Sekunde.

### Etappe 3: Glutgeister samt Tag Begleiter, Rudel, Opferglut (04.12.2026)

**Fertig:**
- Tag `AbilityTag.Tag.COMPANION` (512, „Begleiter“) in allen fünf `@export_flags`-Listen und in `RuneUiConfig.tag_names`.
- `EmberSpiritsConfig` (`src/config/dungeon/ember_spirits_config.tres`, an `DungeonAbilitiesConfig.ember_spirits`): 2 Geister (höchstens 8), 0,6 × Angriffsschaden je Stoß, Angriffstakt 1200 ms, Umkreis 320, Lebensdauer 12 s, Neubildung 3 s, im Boss-Kampf Umkreis 600, Befehl +25 % mit 60 Spielraum am Mauszeiger, vorläufige Optik; Tags Feuer und Begleiter; `validate()` mit Test.
- `EmberSpiritPack` (Domain, Dungeon und Arena gleich): Lebensdauer, Erlöschen, Neubildung und der gemeinsame Angriffstakt; beim ersten Bild sind die Lebenszeiten versetzt (Geist i von n hat i/n seiner Zeit hinter sich). Ohne Ziel bleibt der Takt bereit.
- Dungeon: `EmberSpiritsStartSpell` (ein `InstantStartSpell`, der nie wirft) führt die Geister über `DungeonSpellcaster._lead_spirits`; die Stöße kommen mit `advance` zurück (Lebensraub, Meisterschaften, Element und Zusatzboni wie jeder Treffer). Geist k stößt auf den k-nächsten Gegner im Umkreis.
- Boss-Kampf: `EmberSpiritsArenaSpell` über `PlayerSpellcaster._lead_spirits`: von selbst Boss und Diener im Umkreis 600, im Käfig die Käfigwand; `fire` gehalten = Befehl auf das Ziel am Mauszeiger (jede Art außer Käfigwand, jede Entfernung) mit +25 %. Stöße sind Treffer (`hit_registered`), Explosionen der Opferglut Effekt-Treffer.
- Runen Rudel (`pack`, `PackEffect`) und Opferglut (`burnout`, `BurnoutEffect`) über `CompanionShape` an `AbilityEffectTally`, `EffectiveAbilityStats` und `BossFireballBoost`; Stärke-Texte; Item-Bilder (je 3 Stufen) und Glyphen.
- Fertigkeits-Rune „Glutgeister“ (Akzent Geisterorange `Color(1, 0.6, 0.3)`): neue Quelle `SkillRuneDef.first_clear_dungeon_id`/`first_clear_dungeon_tier` („graveyard“, Stufe 5). `SkillRuneGrant.is_source_reached` prüft Boss-Sieg oder Dungeon-Stufe; `DungeonRunBooking` ruft nach jedem Lauf `GameState.grant_owed_skill_runes()` und zeigt den Hinweis mit den Freischaltungen. Händler sperrt sie bis dahin („Erst nach Stufe 5 in Friedhof.“, `ShopPurchase.find_lock_text` statt `find_locking_boss`), danach 300 Gold. Enzyklopädie und Runen-Seite nennen die Quelle (`RuneUiConfig.skill_rune_dungeon_source_format`), `FoundItems` verdeckt sie bis zum Fund. Kein neues Spielstand-Feld (Schema 31).
- Vorläufige Optik `EmberSpiritsView`: Glutkugeln kreisen um die Figur (erloschene fehlen), kurze Spur zu jedem Stoß, Ring bei einer Explosion; Symbol in Fähigkeitsleiste und Lauf; Name für Relikte.
- `dungeon_world.gd` und `boss_arena.gd` nicht angefasst; `PlayerSpellcaster` ohne neue öffentliche Funktion (`_beam_aim`/`_is_beam_held` heißen jetzt `_held_aim`/`_is_fire_held`, Glutstrahl und Glutgeister teilen sie). `DungeonAbilitiesConfig.get_start_spell_def` als Tabelle (gdlint: höchstens 6 `return`).

**Bewusst anders als im PRD:**
- Rudel und Opferglut fallen **nicht aus Truhen und Bossen**, sondern liegen beim Händler (je Stufe 1 für 120 Gold wie die übrigen Runen). Die Chance eines Feuerball-Spielers auf eine passende Rune aus der Gold-Truhe liegt heute bei 47,4 %, knapp über der festgelegten Untergrenze von 47 % (50 % ± 3, `test_rune_drop`). Ein Gewicht, das sich lohnt, bricht sie (0,3 für beide: 45,9 %, 0,1: 46,9 %); nur winzige Gewichte unter etwa 0,08 je Rune blieben knapp darüber, ohne Spielraum für weitere Runen. Die Toleranz bleibt; höhere Stufen entstehen durch Verschmelzen.
- Tests und Umsetzung sind zusammen entstanden (nicht erst rot gesehen); die Tests rechnen ihre Werte aus der Config nach.
- Optik vorläufig (Kreise und Linien), ohne Ton; die echte (Flammengestalten, Anlauf, Aufstieben, Neubildung aus Funken) kommt in Etappe 5.

**Von Claude Code entschieden:**
- **Verteilung:** Geist 1 auf den nächsten Gegner, Geist 2 auf den zweitnächsten usw.; bei weniger Gegnern teilen sie sich (alle auf einen Einzelgegner). Jeder Stoß hat einen eigenen Krit-Wurf; Blinkfeuer macht einen ganzen Angriffstakt kritisch.
- **Wurf** = ein Angriffstakt aller lebenden Geister (PRD 4.5): Aderlass zahlt je Takt (reicht es nicht, fällt der Angriff dieses Bildes aus), Meisterschaften zählen Takte. Instabil und Zauberecho wirken nicht (wie beim Glutstrahl).
- **Lebensdauer versetzt**, damit nicht alle Geister zugleich erlöschen und die Figur 3 s ohne Schaden dasteht. Neue Geister aus Rudel (Runenwechsel) kommen sofort lebend dazu. Feste Obergrenze 8 Geister (Übersicht und Takt).
- **Opferglut:** Lebensdauer 6 s für alle Stufen, Explosion an dem Gegner im Umkreis, der der Figur am nächsten ist (ohne Gegner an der Figur), trifft alle Gegner im Umkreis 90 (Rand zählt) mit eigenem Krit; Schaden = Anteil eines Stoßes (mit Rudel-Preis und Seelenernte). Zwei Opferglut-Runen zählen nicht doppelt (stärkste Explosion, kürzeste Lebensdauer); Glaskern/Gefräßig verdoppeln sie nicht.
- **Rudel:** mehrere addieren sich; Preis „jeder Geist −x % Schaden“ über den Schadens-Preis der Rune. **Stufen 4–6** nach „Schritt von Stufe 2 auf 3 fortsetzen“: Rudel +3/+4/+5 Geister für −20/−25/−30 %, Opferglut 300/350/400 %.
- **Boss-Kampf:** Umkreis 600 (das PRD nennt keinen; 320 wäre in der großen Arena fast Nahkampf). Der Befehl wählt das Ziel, dessen Rand dem Mauszeiger höchstens 60 nah ist; so erreichen die Geister Siegel, Kristalle, Anker und Ketten nur auf Befehl. Zeigt der gehaltene Befehl auf kein Ziel, **halten die Geister inne** (so hat der Spieler sie in der Hand, etwa vor dem Spiegelschild). Im Käfig greifen sie die Wand an, auch gegen den Befehl. Geister verfehlen nie (kein Heilen des Warlocks durch Fehlschüsse); ist die Figur tot, greifen sie nicht mehr an.
- **Boss-Mechaniken je Treffer** (Spiegelschild des Archivars, Laternen, Siegel, Kristalle): wie beim Glutstrahl zählt nur der erste Stoß je Angriffstakt (`hit_registered`), die übrigen sind Effekt-Treffer mit vollem Schaden und Lebensraub. Sonst würfe der Spiegelschild (10 % des Lebens je Rückwurf) mit Rudel bis zu acht Treffer je Takt zurück. Weicht für Boss-Mechaniken von PRD 4.5 „jeder Stoß ist ein Treffer“ ab; Schaden, Krit und Lebensraub gelten je Stoß.
- **Takt:** Der Rest eines Angriffstakts bleibt erhalten (wie beim Glutstrahl), damit kurze Takte bei 16-ms-Bildern nicht langsamer werden.
- **Quelle:** sicher beim ersten Abschluss der Friedhof-Stufe 5 (`highest_cleared_tier >= 5`; ältere Spielstände bekommen sie beim Laden). Ein Neustart setzt den Dungeon-Fortschritt zurück, die Rune kommt dann erneut mit Stufe 5.
- **Farben:** Glutgeister Geisterorange `(1, 0.6, 0.3)` (zwischen Feuerball-Rot und Glutstrahl-Weißglut, weit vom Geistergrün des Seelenhirten), Rudel Rost `(0.9, 0.5, 0.42)`, Opferglut Rot `(1, 0.32, 0.18)`. Ohne `ui-ux-pro-max` (vorläufige Optik).
- Lebensraub-Anteil 1, Feuerball-Talente und Geschoss-Kunstwerke wirken nicht; Kunstwerke auf Treffer und Kills des Start-Zaubers hören auf die Geister.
- Grobe Stärke: 2 × 0,6 / 1,2 s = 1 × Angriffsschaden je Sekunde (Feuerball 2 ×); dafür läuft die Figur frei und zielt nicht. Mit Rudel Stufe 3 (4 Geister, −15 %) 1,7 ×.

**Simulation:** keine geänderten Werte; Glutgeister, Rudel und Opferglut zählen wie vorgegeben nicht zur Spielerstärke (Faktoren 1, kein Gewicht). Die zwei bekannten roten Budget-Tests sind unverändert rot (1378 statt 1490, 17,1 % statt höchstens 15 %).

**Risiken für spätere Etappen:**
- Etappe 6 (Seelenrufer, „Erbe“, „Wiederkehr“) kann `CompanionShape` und `EmberSpiritPack` erweitern (Wiederkehr = Neubildung 0 plus Explosion); „Erbe“ braucht Geschoss- und Flächen-Runen an Geistern, heute passen sie nicht.
- Etappe 10 („ein zusätzlicher Geist für 6 s“) braucht befristete Geister im `EmberSpiritPack`.
- Die Seelenernte im Boss-Kampf zählt jeden Stoß (bis 8 je Takt mit Rudel).

**Prüfpunkte im Spiel:**
1. Dungeon, Dev-Leiste „Start-Zauber wechseln“ → Glutgeister (oder Rune per Debug-Item-Geber in den Stab): zwei Glutkugeln kreisen um die Figur, alle 1,2 s Linien zu den zwei nächsten Gegnern im Umkreis; die Figur wirft keinen Feuerball und läuft normal schnell. Nach 6 s erlischt eine Kugel und ist 3 s später wieder da, nach 12 s die andere.
2. Boss-Kampf mit der Rune: Die Geister greifen den Boss von selbst an, sobald er nah genug ist (600); linke Maustaste halten → sie greifen das Ziel am Mauszeiger an (auch Siegel/Kristalle des Archivars), mit höheren Zahlen.
3. Runen „Rudel“ und „Opferglut“ beim Händler kaufen (120 Gold) und in den Stab: mehr Kugeln; mit Opferglut erlöschen sie nach 6 s mit einem roten Ring am nächsten Gegner. Beide sind schon vor den Glutgeistern kaufbar (wirkungslos ohne sie) – stört das? Die Seite „Woher Runen kommen“ erwähnt noch nicht, dass sie nur beim Händler liegen (Regeln-Fenster ist Etappe 8).
6. Archivar mit Glutgeistern: Beim Spiegelschild höchstens ein Rückwurf je Angriffstakt; linke Maustaste auf eine leere Stelle halten lässt die Geister innehalten.
4. Friedhof Stufe 5 erstmals schaffen → Hinweis „Glutgeister“ am Ende des Laufs, Rune im Lager; vorher beim Händler gesperrt („Erst nach Stufe 5 in Friedhof.“).
5. Gefühl: Reicht 1 × Angriffsschaden je Sekunde ohne Zielen? Ist 600 als Umkreis im Boss-Kampf gut? Bild der Rune und Symbol in der Fähigkeitsleiste ansehen.

### Etappe 4: Runenmine samt Tag Falle, Kettenzündung; Sog und Zeitzünder (05.12.2026)

**Fertig:**
- Vorab (eigener Commit): Glutgeister im Boss-Kampf geben einen Stapel der Seelenernte je Angriffstakt statt je Stoß (der Risikopunkt aus Etappe 3).
- Tag `AbilityTag.Tag.TRAP` (1024, „Falle“) in allen fünf `@export_flags`-Listen und in `RuneUiConfig.tag_names`.
- `RuneMineConfig` (`src/config/dungeon/rune_mine_config.tres`, an `DungeonAbilitiesConfig.rune_mine`, `DungeonAbility.Id.RUNE_MINE` = 12): Legen alle 1600 ms, höchstens 6 Minen, scharf nach 400 ms, Kontaktkreis 22, Explosion 2,5 × Angriffsschaden im Umkreis 110, Wurfweite 350 und Zündschnur 4 s im Boss-Kampf, vorläufige Optik; Tags Feuer, Fläche, Falle; `validate()` mit Test.
- `RuneMine` und `RuneMineField` (Domain, Dungeon und Arena gleich): Höchstzahl, Scharfwerden, Berührung, Zündschnur, Kettenzündung (Breitensuche über alle liegenden Minen, scharf oder nicht). Schaden und Krit werden beim Legen gewürfelt.
- Dungeon: `RuneMineStartSpell` (ein `InstantStartSpell`): legt im Takt an die Figur, solange es Gegner gibt; `advance_ground` lässt Minen altern und zünden. Explosion trifft jeden Gegner, dessen Kreis in den Umkreis ragt; Strudel zieht zur Mitte, Verweilen legt Boden, Meisterschaften „Flächen“ wirken.
- Boss-Kampf: `RuneMineArenaSpell` (ein `InstantArenaSpell`), `fire` wirft zum Mauszeiger (höchstens 350, im Käfig bleibt die Mine darin); `PlayerSpellcaster._tend_mines` lässt sie jedes Bild altern und meldet die Einschläge. Ziele wie beim Pulsschlag (`PulseArenaSpell.find_reached`/`gap_to`/`rim_towards`/`tick_ground` sind dafür statisch und öffentlich geworden).
- Runen Kettenzündung (`chain_fuse`, `ChainFuseEffect` → `TrapShape`), Sog (`pull`, `ProjectilePullEffect`; `PullEffect` heißt schon die Rune Strudel) und Zeitzünder (`delayed_blast`, `DelayedBlastEffect` → `DelayedBlastCharges`) über `AbilityEffectTally`, `EffectiveAbilityStats`, `BossFireballBoost` und `ProjectileCourse` (an `FireballFlight.rune_course`, neue Variable statt neuer Funktion). Stärke-Texte, Item-Bilder (je 3 Stufen) und Glyphen.
- Fertigkeits-Rune „Runenmine“ (Akzent Bernsteinrot `Color(0.85, 0.3, 0.15)`), keine Quelle, beim Händler für 600 Gold (PRD 4.7). Kettenzündung beim Händler für 120 Gold; Sog und Zeitzünder fallen aus Truhen (Gewicht 0,6 wie die übrigen Zauber-Runen).
- Vorläufige Optik `RuneMineView` (Dungeon und Boss-Kampf): Runenzeichen je Mine, blass bis scharf, Ring je Explosion; Symbol in Fähigkeitsleiste und Lauf; Name für Relikte.
- `dungeon_world.gd` (956) und `boss_arena.gd` (959) nicht angefasst; `PlayerSpellcaster` ohne neue öffentliche Funktion, `FireballFlight` nur eine neue Variable.

**Bewusst anders als im PRD:**
- Tests und Umsetzung sind zusammen entstanden (nicht erst rot gesehen); die Tests rechnen ihre Werte aus der Config nach.
- Kettenzündung fällt **nicht aus Truhen**, sondern liegt beim Händler (wie Rudel und Opferglut, Grund siehe Etappe 3: `test_rune_drop`). Sog und Zeitzünder passen zum Feuerball und heben die Chance eines Feuerball-Spielers auf eine passende Rune deshalb an, statt sie zu senken.
- **Boss-Mechaniken je Treffer** (Spiegelschild, Laternen, Siegel, Kristalle): je Bild zählt nur der erste Einschlag der Minen, auch wenn eine Kette mehrere Minen zündet; die übrigen sind Effekt-Treffer mit vollem Schaden und Lebensraub (wie Glutstrahl und Glutgeister). PRD 4.5 sagt „jeder Gegner in der Explosion ist ein Treffer“; Schaden, Krit und Lebensraub gelten weiter je Gegner.
- **Sog im Boss-Kampf:** Boss und Diener stehen fest (keine Verschiebung in der Arena); das Geschoss trifft sie stattdessen, wenn es seitlich an ihnen vorbeifliegt, höchstens um den Umkreis des Sogs weiter als sonst. Das gilt erst auf Höhe des Ziels (der Einschlag liegt neben ihm, nicht davor in der Luft) und nie, solange das Geschoss in einem Käfig fliegt (kein Treffer durch die Wand). Käfigwand, Siegel und Kristalle zieht der Sog nicht heran.
- Optik vorläufig (Kreise und Linien), ohne Ton; die echte (einrastendes Runenzeichen, Aufblitzen, Bodenriss) kommt in Etappe 5. Steckende Zeitzünder-Ladungen haben noch kein eigenes Bild (nur Einschlag beim Stecken und beim Explodieren).

**Von Claude Code entschieden:**
- **Quelle der Runenmine:** 600 Gold beim Händler laut PRD 4.7 (die Aufgabe nannte 300 wie bei den übrigen Fertigkeits-Runen); `owned_limit` 1.
- **Legen im Dungeon:** im Takt, sobald irgendwo ein Gegner lebt, gleich wie weit (die Figur ist die Falle); ein Legen ist ein Wurf (Aderlass, Instabil, Zauberecho, „jeder n-te Wurf“, Salve). Ohne Gegner legt sie nicht.
- **Höchstzahl:** Wäre die neue Mine die siebte, zündet vorher die älteste (samt Kette unter den liegenden); die neue zündet sie nicht mit, sonst ginge beim Stehenbleiben mit Kettenzündung der ganze Haufen samt der neuen hoch.
- **Kettenzündung** zündet auch Minen, die noch nicht scharf sind; der Zuschlag gilt für jede gezündete Mine (nicht für die erste); zwei Runen zählen nicht doppelt (größter Umkreis, größter Zuschlag). Stufen 4–6: Umkreis 300/350/400, Zuschlag 25/30/35 %.
- **Minen im Boss-Kampf:** zünden bei Berührung durch Boss oder Diener (Kontaktkreis 22 plus deren Kreis); Käfigwand, Siegel und Kristalle zünden sie nicht. Liegt die Mine in einem Käfig, trifft sie nur dessen Wand. Minen verlassen die Arena nie (kein Heilen des Warlocks durch Fehlschüsse). Seelenernte: ein Stapel je gezähltem Treffer.
- **Sog im Dungeon:** Gegner, deren Kreis in den Umkreis um das Geschoss ragt und die nicht hinter ihm liegen, rücken quer zur Flugrichtung auf die Bahn zu, höchstens 700 je Sekunde und nie über die Bahn hinaus; zieht mehr als ein Geschoss, gilt der stärkere Zug. Der Zug ist ein Treffer ohne Schaden (ohne Element, ohne Lebensraub, für Auslöser wie ein kleiner Takt), wie der Zug von Aschenwirbel. Splitter ziehen nicht. Preis −15 % Geschosstempo auf allen Stufen; Stufen 4–6: Umkreis 120/140/160.
- **Zeitzünder:** Das Geschoss steckt im ersten Ziel (wandert mit ihm, bleibt nach dessen Tod liegen) und explodiert nach 1 s mit Anteil × Schaden des Treffers im Umkreis 70 (Rand zählt). Dafür kein sofortiger Treffer, kein Durchschlag, keine Explosion von Glutbersten, kein Zerfallen in Splitter, keine Feuerpfütze, kein Bumerang. Der Treffer am steckenden Ziel zählt wie der direkte Treffer (Lebensraub, Zersplittern der Frostlanze), die übrigen wie eine Explosion. Im Boss-Kampf ist der am steckenden Ziel ein Treffer (Boss-Mechaniken, Seelenernte), die an Boss oder Dienern im Umkreis Effekt-Treffer; der zweite Feuerball des Zwillingsfeuers meldet nur Effekt-Treffer. Ohne Sog und Zeitzünder bleibt jede Bahn genau wie vorher (keine zusätzlichen Zufallswürfe). Stufen 4–6: 230/260/290 %.
- **Farben:** Runenmine Bernsteinrot `(0.85, 0.3, 0.15)`, Kettenzündung Lunten-Gelb `(1, 0.72, 0.25)`, Sog Türkis `(0.4, 0.78, 0.85)`, Zeitzünder Kupfer `(0.88, 0.5, 0.28)`. Ohne `ui-ux-pro-max` (vorläufige Optik).
- Die Beschreibung von Weltenbrand sagt „Der Puls zieht …“ statt „Der Sog des Pulses …“, weil die Enzyklopädie den Namen der noch nicht gefundenen Rune „Sog“ sonst darin verdeckte.
- Grobe Stärke: 2,5 × Angriffsschaden je 1,6 s an jedem Gegner in der Explosion = 1,56 × je Sekunde und Gegner (Feuerball 2 × an einem); dafür muss der Gegner auf die Mine laufen.

**Simulation:** keine geänderten Werte; Runenmine, Kettenzündung, Sog und Zeitzünder zählen wie vorgegeben nicht zur Spielerstärke (Faktoren 1). Die zwei bekannten roten Budget-Tests sind unverändert rot (1378 statt 1490, 17,1 % statt höchstens 15 %). Gold-Truhe: Die Chance eines Feuerball-Spielers auf eine passende Rune steigt durch Sog und Zeitzünder von 47,4 % auf 48,8 % (0,7 × 13,8 / 19,8; Ziel 50 % ± 3, `test_rune_drop`).

**Risiken für spätere Etappen:**
- Etappe 10 („Runenmine eine Mine am Ziel“ als Auslöser) braucht ein Legen an einer fremden Stelle; `RuneMine.create` und `RuneMineField.lay` taugen dafür.
- Fernkämpfer laufen selten auf Minen; im Dungeon zündet dann nur die Höchstzahl.
- Eine Mine im Käfig des Bosses zündet meist erst nach ihrer Zündschnur (4 s), weil Käfigwände sie nicht auslösen; ob das gegen die Zeit des Käfigs reicht, zeigt erst das Spiel.
- Die Runenmine hat keine Quelle und ist deshalb in der Enzyklopädie nie verdeckt; die Seite „Woher Runen kommen“ nennt sie nicht (sie liegt offen beim Händler).
- Sog im Dungeon erzeugt je Bild einen Treffer ohne Schaden je gezogenem Gegner; `DungeonHitApplier` wendet ihn nur als Verschiebung an (keine Zahl, kein Auslöser), aber er läuft durch dieselben Listen wie echte Treffer.

**Prüfpunkte im Spiel:**
1. Dungeon, Dev-Leiste „Start-Zauber wechseln“ → Runenmine: Alle 1,6 s erscheint ein blasses Runenzeichen unter der Figur, nach 0,4 s kräftig mit Kreuz; ein Gegner, der darüber läuft, löst einen Ring aus und nimmt Schaden. Beim siebten Legen explodiert die älteste.
2. Boss-Kampf: Linke Maustaste wirft eine Mine zum Mauszeiger (höchstens 350 weit); sie explodiert, wenn der Boss sie berührt, sonst nach 4 s von selbst. Im Käfig bleibt sie darin und trifft die Wand.
3. Kettenzündung beim Händler (120 Gold) in den Stab der Runenmine: Mehrere Minen nebeneinander gehen zusammen hoch, die gezündeten mit höheren Zahlen.
4. Sog und Zeitzünder (Debug-Item-Geber) in einen Feuerball-Stab: Sog zieht Gegner neben der Bahn heran (Feuerball etwas langsamer); im Boss-Kampf trifft er den Boss knapp daneben. Zeitzünder: kein Treffer beim Einschlag, 1 s später eine Explosion mit größeren Zahlen.
5. Archivar mit Runenmine und Kettenzündung: Beim Spiegelschild höchstens ein Rückwurf je Kette.
6. Gefühl: Lohnt die Runenmine 600 Gold? Zünden die Minen im Dungeon oft genug (Fernkämpfer)? Bild der Rune und Symbol ansehen.

### Etappe 5: Optik und Töne der vier Zauber, Bildzeit (05.12.2026)

**Fertig:**
- Vorab (eigener Commit 28a084a1): Im Boss-Kampf zündet die Käfigwand eine scharfe Runenmine (`RuneMineArenaSpell.TRIGGER_KINDS` mit `CAGE`), die Mine im Käfig wartet nicht mehr 4 s. Werkzeug (Commit 15f437d6): `tools/benchmark_spell_load.gd` für `benchmark_condition_render` mit den Argumenten `lance`, `beam`, `spirits`, `mines`.
- Eigene Look-Resources je Zauber (Regel 8, alle Werte mit `##`, `validate()`, Test `tests/config/combat/test_spell_looks_zauber2.gd`): `FrostLanceLook`, `EmberBeamLook`, `EmberSpiritsLook`, `RuneMineLook` an `look` der vier Configs (die vorläufigen Optik-Felder von Etappe 2–4 sind entfernt); `ProjectileCourseLook` hat neu die Gruppen Sog und Zeitzünder.
- **Frostlanze:** `FrostLanceShape` statt Feuerball (Kristall-Polygon mit Shader `frost_lance_crystal.gdshader`: Facetten, wandernder Glanz, Lichtbrechung des Hintergrunds; Schein; Nebelschleppe). Markiert über `FireballFlight.is_lance` (Dungeon `DungeonFireballShots._mark`, Boss-Kampf `BossFireballBoost.is_lance`); der zweite Feuerball des Zwillingsfeuers bleibt ein Feuerball. **Zersplittern** `FrostShatterFx`: Scherbenkranz bis zum Umkreis, Frostring, Aufblitzen, Licht, kurze Zeitlupe des Bildes (50 ms nach Beginn 220 ms lang ¼ Tempo; „Animationen reduzieren“ lässt sie weg), höchstens 6 gleichzeitig. Im Dungeon über `EnemyChill.shatter_count` → `ConditionSnapshot.Change.SHATTERED` → `DungeonEnemies` (statt des gewöhnlichen Auftau-Höhepunkts), im Boss-Kampf in `BossArenaConditions` am getroffenen Ziel.
- **Glutstrahl:** `EmberBeamView` neu: Kern, Schein und Hitzeflimmern (Shader `ember_beam.gdshader` mit fließender Glut und Flackern, `ember_beam_haze.gdshader` verzerrt den Hintergrund), wird mit der Hitze von Orange zu Weiß und doppelt so breit; dünnere Nebenstrahlen (Streulicht); drei Lichter entlang des Strahls; Funken am Ziel (höchstens 60).
- **Glutgeister:** `EmberSpiritsView` neu: Flammengestalten mit Augen und Schweif, schweben und wippen; vor dem Angriffstakt Anlauf (`EmberSpiritPack.get_ms_until_attack`), dann Sturz aufs Ziel (90 ms) und Rückkehr (240 ms); Erlöschen stiebt Funken, Neubildung sammelt sie; Opferglut als Glutring mit Funken und Licht (höchstens 2 Lichter).
- **Runenmine:** `RuneMineView` neu: Runenzeichen (Kreis, Dreieck, Kerben) am Boden, dreht sich vergrößert bis zum Scharfwerden und rastet dann mit Aufblitzen ein, atmet danach; im Boss-Kampf blinkt es 0,7 s vor dem Ende der Zündschnur. Explosion mit Feuerschein, Ring, Glut und Licht (höchstens 3), Bodenriss (1,4 s); zünden Minen im selben Bild, läuft eine Zündschnur zwischen ihnen (Kette). Im Dungeon liegen Zeichen und Risse unter den Gegnern (`put_ground_at`), im Boss-Kampf über den Zielen.
- **Sog:** Wirbel aus drei Bögen um das Geschoss (`ProjectileCourseMarks`, Umkreis = Sog-Umkreis). **Zeitzünder:** `DelayedChargeMarks` zeigt jede steckende Ladung als blinkende Kupferglut mit einem Ring, der sich bis zur Explosion schließt (kurz davor schneller).
- Töne: zehn neue Ereignisse (`SoundEvent.Id` 84–93). Mit vorhandenen Dateien belegt: Zersplittern (`elements/shatter.wav`, tiefer), Anbrennen und Weißglut des Strahls und Opferglut (`elements/burn_spread.wav`, je anders gestimmt), Explosion der Mine (`hits/cage_blast.wav`). Still: Wurf der Lanze, Stoß und Neubildung der Geister, Legen und Scharfwerden der Mine.
- Alles beachtet „Blitzen verringern“ (Lichter, Aufblitzen, Blinken gedämpft bzw. halbiert) und „Animationen reduzieren“ (Zeitlupe); mit Test belegt sind das gedämpfte Licht des Strahls und die Zeitlupe, der Rest ist im Spiel zu prüfen. Hilfsklasse `FxSparks` (Funken ohne Nodes, feste Obergrenze).
- `dungeon_world.gd` (956) und `boss_arena.gd` (959) nicht angefasst; `PlayerSpellcaster` ohne neue öffentliche Funktion, `FireballFlight` nur die Variable `is_lance`.

**Bildzeit** (`tools/benchmark_condition_render.tscn`, 150 Gegner, 600 Bilder, 1920×1080, Median aus 3 Läufen):

| Last | vorher | nachher |
|---|---|---|
| ohne Zauber | 6,27 ms | 6,29 ms |
| Frostlanze | 7,34 ms | 7,01 ms |
| Glutstrahl | 7,00 ms | 7,37 ms (+5 %) |
| Glutgeister | 7,01 ms | 7,18 ms (+2 %) |
| Runenmine | 6,65 ms | 6,86 ms (+3 %) |

Die Runenmine lag zuerst bei 7,53 ms (+13 %): Die Bodenrisse waren 14 kantengeglättete Linienzüge je Riss. Jetzt ein `draw_multiline` je Riss und Farbe ohne Kantenglättung. Die Lichter kosten kaum etwas (ohne: 7,49 ms). Die Frostlanze ist nicht genau vergleichbar: Das Werkzeug fror vorher Gegner ohne Regeln ein, `shatter()` brach mit Fehler ab; jetzt friert es über `EnemyConditions.apply` richtig ein.

Bildschirmfotos (selbst angesehen): `C:/Users/gathe/AppData/Local/Temp/claude/s/089404678718/scratchpad/after_lance.png` (Lanzen als Eiskristalle mit Nebel, zwei Zersplittern mit Ring und Scherben), `…/after_beam.png` (weißglühender Strahl mit zwei Nebenstrahlen und Schein), `…/after_spirits.png` (acht Flammengeister im Kreis, eine Opferglut), `…/after_mines_chain.png` (Kettenzündung dreier Minen: Feuerschein, Ringe, glühende Bodenrisse, Zündschnüre; für das Bild zündete die Kette vorübergehend vor dem Ende des Aufwärmens), `…/after_lance_runes.png` (Lanzen mit Sog: schwacher Wirbel um die Geschosse). Vorher-Bilder: `…/before_*.png`. Shader ohne Fehler (Ausgabe der Läufe nach `ERROR`/`SHADER` durchsucht).

**Nicht auf dem Bildschirm gesehen** (nur Tests): die Ladung des Zeitzünders (das Werkzeug erzeugt keine), alles im Boss-Kampf (Lanze, Zersplittern am Boss, Strahl, Geister und Minen über den Zielen, Blinken der Mine vor der Zündschnur). Das gehört in Daniels Prüfung (Prüfpunkte 2–6).

**Bewusst anders als im PRD:**
- Tests und Umsetzung sind zusammen entstanden (nicht erst rot gesehen); die Tests rechnen ihre Werte aus den Configs nach.
- Keine Reifspur am Boden hinter der Frostlanze, nur die Nebelschleppe in der Luft (eine Spur am Boden je Lanze kostet bei 12 Lanzen spürbar Bildzeit und verdeckt die Gegner).
- Der Wurf der Lanze und vier weitere Ereignisse bleiben still (keine passende Datei; auch der Wurf des Feuerballs hat keinen Ton).

**Von Claude Code entschieden:**
- Eine Wechsel-Rune färbt die neuen Ansichten **nicht** um: Strahl, Geister und Minen behalten ihre Glut-Farben, die Lanze ihr Eis. Die Treffer selbst (Zahlen, Zustände) zeigen das gewechselte Element wie bisher.
- Keine gemeinsame Funken-Obergrenze über alle Zauber, nur feste Obergrenzen je Ansicht (Strahl 60, Geister 160, Minen über `max_blasts`).
- Im Dungeon ersetzt das Zersplittern den gewöhnlichen Auftau-Höhepunkt desselben Gegners (sonst zwei Effekte und zwei Töne übereinander), auch wenn die Lanze ihn im selben Bild tötet (dann statt des zerspringenden Eisblocks).
- Im Boss-Kampf sitzt das Zersplittern auf der Mitte des getroffenen Ziels und reicht bis an den Umkreis samt Trefferkreis (wie die Regel).
- Die Ladungen des Zeitzünders werden im Dungeon über allen Gegnern gezeichnet (sie stecken im Gegner, sonst verdeckt ihn sein Bild).
- Die Zeitlupe des Zersplitterns gilt nur für das Bild des Effekts, nie für das Spiel.
- Bodenrisse ohne Kantenglättung (Bildzeit, siehe oben).

**Simulationswerte:** keine geändert. Nur Bild und Ton; Schaden, Takte und Budget unverändert, `balancing_ladder.tres` nicht angefasst. Die zwei bekannten roten Budget-Tests bleiben rot.

**Prüfpunkte im Spiel:**
1. Dungeon, Frostlanze: Das Geschoss ist ein blauer Eiskristall mit Nebelschleppe, kein Feuerball. Trifft es einen eingefrorenen Gegner, zerspringt er mit Scherbenkranz, Frostring, kurzem Licht und Ton (kurz in Zeitlupe). Mit „Animationen reduzieren“ ohne Zeitlupe.
2. Boss-Kampf, Frostlanze gegen einen spröden Boss: Das Zersplittern erscheint am Boss. Mit Zwillingsfeuer ist der zweite Schuss weiter ein Feuerball (gewollt?).
3. Glutstrahl: Beim Anbrennen ein leiser Ton; auf demselben Ziel wird der Strahl in ca. 5 s von Orange zu Weiß und breiter, dann ein heller Ton. Hitzeflimmern um den Strahl, Funken am Ziel. Mit Streulicht dünnere Nebenstrahlen. Mit „Blitzen verringern“ schwächeres Licht.
4. Glutgeister: Flammen mit Augen kreisen um die Figur, holen kurz vor dem Angriff Schwung und stürzen sich auf den Gegner. Erlöschen und Neubildung mit Funken; Opferglut als Glutring mit Ton.
5. Runenmine: Das Zeichen dreht sich groß, rastet nach 0,4 s mit Aufblitzen ein und atmet dann. Explosion mit Feuer, Ring, Licht, Ton und Riss im Boden, der langsam verblasst. Mit Kettenzündung Zündschnüre zwischen den Minen. Im Boss-Kampf blinkt die Mine 0,7 s vor dem Ende der Zündschnur.
6. Sog: Wirbel um den Feuerball. Zeitzünder: Kupferglut im Ziel, die immer schneller blinkt, bis sie explodiert.
7. Gefühl: Passen die vorläufigen Töne (Zersplittern, Strahl, Opferglut, Mine)? Sind Lanze und Minenzeichen groß genug? Fehlende Töne: Wurf der Lanze, Stoß und Neubildung der Geister, Legen und Scharfwerden der Mine.

**Risiken:**
- Lanze und Hitzeflimmern lesen den Bildschirm (`hint_screen_texture`) wie der Pulsschlag; auf schwacher Grafik im Spiel prüfen.
- Die Bildzeit wurde nur mit je einem Zauber gemessen, nicht mit allen vier zugleich.
- Der Sog-Wirbel ist eher schwach (`vortex_alpha` 0,45); bei Bedarf in `fireball_sprite_config`/`course_look` anheben.

### Etappe 6: Drei Berufungen – Frostweber, Runenmeister, Seelenrufer (05.12.2026)

**Fertig:**
- Drei neue Berufungen mit je acht Knoten in `vocation_catalog.tres` (PRD 4.8), Zeichen `VocationDef.Emblem` FROST, RUNE, SOUL (`VocationEmblem`: Eiskristall, Rune, Seelenflamme), Akzentfarben Gletschertürkis `(0.2, 0.8, 0.72)`, Bernsteingold `(0.85, 0.6, 0.17)`, Nebelviolett `(0.66, 0.5, 0.86)` (Regel 14; nur Schein, Text bleibt in der Textfarbe).
- **Frostweber:** Raureif (+8 % Frostschaden) → Zäher Frost (Kälte verfällt 30 % langsamer, `EnemyChill._decay_factor`) → Langer Winter (Einfrieren +0,5 s) → Eisbrecher (+15 % gegen eingefrorene Gegner, im Boss-Kampf gegen den spröden Boss) → Kern **Scherbenregen** (`ShatterRainRule`, `ShatterRain.hits_around`: stirbt oder taut ein eingefrorener Gegner, 15 % seines maximalen Lebens als Frostschaden im Umkreis 120; im Boss-Kampf endet „spröde“ → 300 % des letzten Treffers als Frostschaden). Zäher Frost → Frostmantel (+10 Barriere) → Klamme Glieder (unterkühlte Gegner machen 8 % weniger Schaden, auch Pfeile und Schleim) → Kern **Eispanzer** (`IceArmor`: jedes Einfrieren 5 % der vollen Barriere, höchstens 4 je Sekunde; ein Boss, der spröde wird, 30 %).
- **Runenmeister** (`StaffRuneRule` → `StaffRuneRules`, durchgereicht an `StaffLoadout`, `StaffRules`, `VoraciousSlots`, `RuneSocketing`, `RuneMerge`, `RuneCorruption`, `StaffRuneCleanup`): Schmelztiegel (Verschmelzen kostet kein Material) → Runenchor (+5 % Schaden je wirkender Unterstützungs-Rune, `CharacterRules.create(..., active_support_runes)`) → Leichte Last / Fairer Handel (Runen-Preise auf Abklingzeit bzw. Schaden um ein Fünftel kleiner) → Kern **Fünfter Platz** (+1 Platz in jedem Stab, auch über 4). Runenchor → Ruhige Hand (Verderben zerbricht keine Rune, „Zerbrechen“ wird „Nichts“) → Wortgewalt (Runenwörter eine Stufe höher) → Kern **Gebändigte Glut** (`CorruptionBonusDef.tamed()`: Aderlass ohne Lebenskosten, Instabil fällt nie aus, Glaskern ohne Mehrschaden, Einzelgängerin nie schwächer, Leitrune wirkt auch selbst, Gefräßig belegt einen Platz; je Bonus ein Test).
- **Seelenrufer** (`CompanionShape` mit neuen Feldern, `CompanionBoostEffect`, `CompanionReturnEffect`, `CompanionInheritEffect`): Seelenband (+10 % Schaden der Begleiter) → Rastlose Geister (10 % schnellerer Angriff) → Geisterschar (+1 Geist) → Weiter Ruf (+20 % Reichweite) → Kern **Erbe**. Rastlose Geister → Rascher Atem (Neubildung 1 s schneller) → Weite Seele (+15 % Wirkungsbereich) → Kern **Wiederkehr** (erlöschende Geister explodieren mit 200 % eines Stoßes im Umkreis 100 und kehren sofort zurück).
- Alles wirkt im Dungeon und im Boss-Kampf; Tests je Kernregel in beiden (`test_dungeon_hit_applier_frostweber.gd`, `test_boss_arena_frostweber.gd`, `test_seelenrufer_spirits.gd`, `test_staff_rune_rules.gd`, `test_game_state_staff_rune_rules.gd`, `test_vocation_node_effects_zauber2.gd`). Boss-Mechaniken zählen weiter nur den ersten Stoß je Takt (Erbe-Treffer und Explosionen sind Effekt-Treffer).
- Gemessene Stärke (PRD Berufungen 5.7): ohne Berufung, auch am Stab (`GameState.get_staff_loadout(false)` für `_measure_power`, Wert-Vorschau, Dungeon- und Boss-Auswahl). Wird ein Knoten mit Platz zurückgenommen oder die Berufung gewechselt, räumt `StaffRuneCleanup` die Runen aus nicht mehr vorhandenen Plätzen ins Lager.
- Regeln-Fenster und Enzyklopädie (Seite „Berufungen“) zeigen die drei neuen Abschnitte von selbst (`VocationInfoBuilder` aus dem Katalog); die Barriere-Quellen nennen Frostmantel und Eispanzer (`CorruptionInfoConfig.barrier_lines`). Kein neuer verdeckbarer Name steckt in einem anderen (geprüft gegen alle `display_name`; „Frost“, „Zäh“ und „Weite“ sind Element, Boss-Affix und Rahmen-Typ, nie verdeckt), deshalb keine neuen `kept_names`.
- Auswahlfenster mit sechs Karten: Karten teilen sich die Breite (`VocationCard` mit `SIZE_EXPAND_FILL`, `card_min_size.x` 380 → 270), die Auswahl liegt in einem `ScrollContainer` (`vocation_page.tscn`). Bildschirmfotos selbst angesehen: 1280×720 bei 100 % wie vorher in einer Reihe, bei 130 % passt die Reihe in die Breite, die Karten scrollen senkrecht (Kopf und Hinweiszeile bleiben stehen): `C:/Users/gathe/AppData/Local/Temp/claude/s/089404678718/scratchpad/voc_100d.png`, `…/voc_130d.png` (vorher bei 130 % ragte die Reihe links und rechts hinaus: `…/voc_130.png`).
- `dungeon_world.gd` (956) und `boss_arena.gd` (959) nicht länger; in `boss_arena.gd` nur eine Zeile geändert (`_conditions.weaken_player_damage(boss_damage)` für Klamme Glieder). Kein neues Spielstand-Feld (Schema 31).

**Bewusst anders als im PRD:**
- Tests und Umsetzung sind zusammen entstanden (nicht erst rot gesehen); die Tests rechnen ihre Werte aus den Configs nach.
- Erbe übernimmt nur Sammellinse und Ausdehnung als Flächen-Runen (Größe und Schaden der Explosionen). Verweilen, Pulsieren, Strudel und Lebensquell legen Bodenflächen des Feuerballs und passen weiter nicht zu Glutgeistern; Sog und Zeitzünder (PRD 4.4, nicht in der Erbe-Liste) auch nicht. Abpraller und Zielsuche passen mit Erbe nicht (statt „passen, tun nichts“: sonst belegt eine wirkungslose Rune einen Platz).
- „Runenwörter zählen eine Stufe höher“ (Wortgewalt) ist eingetragen (`StaffRuneRule.rune_word_level_bonus`), wirkt aber erst mit den Runenwörtern (Etappe 13).

**Von Claude Code entschieden:**
- Scherbenregen: Das Zersplittern der Frostlanze zählt als Auftauen. Stirbt ein Gegner an dem Treffer, der ihn auftaut, regnet es trotzdem (er war eingefroren). Der Regen trifft nie den Gegner selbst. Tötet er weitere eingefrorene Gegner, regnet es auch um sie (Kette; jeder Tote regnet einmal).
- Boss-Kampf: Scherbenregen und Eispanzer gelten nur für Bosse (Diener haben keine Frostleiste). Der Regen ist 300 % des letzten Treffers vor Faktoren, ein Effekt-Treffer; „spröde“ wird ein Bild später über die Zähler der Frostleiste erkannt. Ein spröder Boss zählt für Eisbrecher als eingefroren.
- Klamme Glieder im Boss-Kampf: Der Boss macht 8 % weniger Schaden, solange er Kälte trägt oder spröde ist.
- Opferglut und Wiederkehr wachsen mit dem Wirkungsbereich (`area_factor`), sonst täte „+15 % Wirkungsbereich“ den Geistern nichts. Das ändert Opferglut aus Etappe 3 (vorher fester Umkreis).
- Erbe mit Mehrfachprojektilen/Feuerring: je 2 zusätzliche Geschosse ein Geist, höchstens `max_spirits`; der Schadens-Preis kommt über den gewöhnlichen Preis der Rune.
- Runenchor zählt die wirkenden Unterstützungs-Runen des aktiven Stabs (nicht die Fertigkeits-Rune).
- Auswahlfenster: Bei großer UI scrollt die Kartenreihe senkrecht statt zwei Reihen (zwei Reihen à drei Karten wären noch höher).

**Simulationswerte:** keine erwarteten Werte geändert. Die gemessene Stärke zählt keine Berufung (auch nicht den Fünften Platz); `balancing_ladder.tres` nicht angefasst. Die zwei bekannten roten Budget-Tests bleiben rot.

**Prüfpunkte im Spiel:**
1. Berufungs-Fenster: sechs Karten in einer Reihe, Zeichen und Akzentfarben der neuen drei (Türkis, Bernstein, Violett) gut unterscheidbar; bei 130 % UI scrollen die Karten, nichts ragt hinaus. Der Wahl-Moment bei 130 %: wächst die Karte unten leicht ins Abgeschnittene?
2. Frostweber im Dungeon: Eingefrorene Gegner, die auftauen oder sterben, lassen Frostschaden um sich regnen (Zahlen in Frost-Farbe). Mit Eispanzer füllt Einfrieren die Barriere sichtbar. Unterkühlte Gegner treffen schwächer (schwer zu sehen).
3. Frostweber im Boss-Kampf: Endet „spröde“, ein großer Frost-Treffer am Boss; wird er spröde, füllt sich die Barriere um 30 %.
4. Runenmeister: ein fünfter Platz im Runen-Fenster des Stabs; Verschmelzen ohne Barren; Verderben zerbricht nichts. Fünften Platz zurücknehmen → die Rune darin liegt im Lager. Gebändigte Glut: Aderlass kostet kein Leben mehr (Lebensbalken).
5. Seelenrufer: Geister greifen schneller und weiter an, mit Wiederkehr explodieren erlöschende Geister und sind sofort wieder da (kein Loch in der Geisterzahl). Mit Erbe passen Durchbohren, Glutbersten, Schnelle Geschosse, Mehrfachprojektile und Feuerring in den Stab der Glutgeister.
6. Nicht sichtbar: Runenchor, Leichte Last, Fairer Handel und Wortgewalt (Wortgewalt wirkt erst mit Etappe 13).

**Risiken:**
- Die Texte gebändigter Zusatzboni (`describe()` der gezähmten Kopie) sind nicht angepasst; die Runen-Ansicht zeigt weiter den Nachteil an, auch wenn er nicht mehr wirkt.
- Erbe macht die Glutgeister mit vielen Runen deutlich stärker; die Stärke ist ungemessen, weil Berufungen nicht in die gemessene Stärke zählen.
- Der Wahl-Moment kann bei 130 % UI und 720 Pixeln Höhe den unteren Rand der wachsenden Karte abschneiden (`ScrollContainer` schneidet ab); bei 100 % ist Platz.

### Etappe 7: Cluster Gefolge, Herdenführer, zweites Zurücksetzen des Baums (05.12.2026)

**Fertig:**
- **Cluster „Gefolge“** im äußeren Ring (`passive_tree.tres`): 180°, Sektor Beständigkeit und Zerstörung (Zone 5),
  Thema Angriff, 6 kleine Knoten „+1 % Schaden der Begleiter“ (`DamageBonusEffect` mit Tag Begleiter 512, wie Seelenband),
  großer Knoten „Gefolge“ +6 % Schaden der Begleiter und 10 % schnellerer Angriff (`CompanionBoostEffect`). Farbe
  Geisterorange-Gold `(1, 0.74, 0.4)` (Regel 14; Nachbarn Seelenhunger violett, Opfergabe magenta, Blutrausch rot).
- **Schlüsselknoten Herdenführer** (`CompanionLeaderRule`, `src/config/meta/rules/`, mit `validate`): Treffer der
  Begleiter ×2, alle anderen Treffer ×0,3. Der Faktor multipliziert die übrigen Schadens-Regeln
  (`CharacterRules.get_hit_damage_factor(..., is_companion_hit)`, neuer Parameter statt neuer öffentlicher Funktion –
  `CharacterRules` steht an der gdlint-Grenze). Dungeon: Begleiter = `AbilityHit.SOURCE_EMBER_SPIRITS` (Stöße, Erbe,
  Opferglut, Wiederkehr). Boss-Kampf: `BossArenaConditions._is_companion_spell` (aus den Tags des Zaubers in
  `for_arena`), Kunstwerke zählen nie als Begleiter. Zeichen `PassiveKeystoneDef.Glyph.HERD` (großer Punkt mit Winkel,
  drei kleine dahinter), am Ende der Liste angehängt (die `.tres` speichert Zahlen).
- **Baum:** 32 Cluster, 18 im äußeren Ring, 18 Schlüsselknoten, 333 Knoten (vorher 324). Gefolge hängt nach innen an
  Blutrausch (gleicher Winkel), der Wegknoten `way:seele:opfer:0` entfällt (Seelenhunger und Opfergabe sind jetzt je 18°
  vom Gefolge entfernt, ohne Wegknoten). Herdenführer 18 Punkte vom Start, der große Knoten 17. Keine Überlappung, alles
  erreichbar.
- **Spielstand Schema 32:** Migration 31 → 32 leert `meta_progression.passive_nodes` (wie 29 → 30). Relikte in Fassungen,
  Meisterschaften (ruhen bis zum nächsten großen Knoten ihres Themas), Berufung, Level und Kills bleiben. Hinweis über
  den CHANGELOG (Patchnotes beim Versionswechsel), kein eigener Hinweis-Mechanismus (wie Schema 30).
- Text „Cluster“ im Regeln-Fenster: 32 statt 31 (`PassiveTreeConfig.info_terms`). Die Liste der Schlüsselknoten und der
  Themen im Regeln-Fenster und in der Enzyklopädie baut sich aus der Config und zeigt Herdenführer/Gefolge von selbst;
  ein eigener Eintrag zu Begleiter-Knoten kommt mit Etappe 8. „Gefolge“ und „Herdenführer“ stecken in keinem anderen
  Namen und umgekehrt (geprüft gegen alle `display_name`/`notable_name`), keine `kept_names`.
- Tests: `test_companion_leader_rule.gd` (6, vorher rot gesehen: Klasse und Parameter fehlten), `test_passive_tree_gefolge.gd`
  (6: Lage, Werte, Farbe gegen die Nachbarn, Zeichen, Effekte erreichen die Glutgeister in Dungeon und Arena und ändern
  am Feuerball nichts), `test_save_follower_tree.gd` (5), je ein Test in `test_dungeon_hit_applier_keystones.gd` und
  `test_boss_arena_keystones.gd`; nachgezogen: `test_passive_tree_real.gd` (32/18/18, 280–340 Knoten, Ring-Reihenfolge,
  IDs), `test_passive_tree_config.gd`, `test_passive_specialization_config.gd` (Angriff 7 Cluster),
  `test_passive_keystone_glyphs.gd`, `test_passive_tree_info_builder.gd`, `test_dungeon_info_passive_tree.gd`,
  `test_character_rules.gd`, `test_save_data.gd`, `test_save_passive_specializations.gd` (ein Dokument der Version 30
  läuft jetzt auch durch die Stufe 32, der Baum ist danach leer; geprüft wird stattdessen, dass die Berufung bleibt).

**Bewusst anders als im PRD:**
- **Knotenzahl 333:** Die Spanne im Test ist auf 280–340 erweitert (vorher 330). Gefolge braucht 7 Knoten, den
  Schlüsselknoten samt Weg und einen Wegknoten nach innen; ein Wegknoten entfällt.
- **Herdenführer gilt für Treffer, nicht für Takte** (Brand, Pfützen, Felder, Explosionen aus Regeln im Boss-Kampf), wie
  alle Schadens-Regeln (Am Abgrund, Reine Lehre). Im Dungeon rechnet der Brand vom schon veränderten Treffer, im
  Boss-Kampf vom Wurf davor – das gilt für alle Schadens-Regeln gleich und bleibt so.
- Herdenführer ist eine Regel (`PassiveRuleDef`), kein Effekt: Regeln zählen nie zur gemessenen Stärke.

**Von Claude Code entschieden (bitte prüfen):**
- **Lage 180°** in der 36°-Lücke zwischen Seelenhunger und Opfergabe (die einzige freie Lücke im Sektor
  Beständigkeit/Zerstörung); Zone 5 wie Opfergabe und Blutrausch.
- **Farbe** Geisterorange-Gold, passend zu den Glutgeistern, deutlich anders als die violetten/roten Nachbarn.
- **Herdenführer ×2 / ×0,3 multiplikativ** nach den anderen Schadens-Regeln (additiv hätten −70 % und +40 % Am Abgrund
  sich fast aufgehoben). Text: „Begleiter machen doppelten Schaden. Dafür machen alle deine anderen Zauber und
  Fähigkeiten 70 % weniger.“
- **Was „Begleiter“ ist:** Dungeon – jeder Treffer der Glutgeister, auch Erbe, Opferglut und Wiederkehr; nicht: Karten
  (Feuerwelle …), Kunstwerke, Donnerschlag, Feuertod, Scherbenregen (je ×0,3). Boss-Kampf – jeder Treffer des Zaubers,
  wenn er das Tag Begleiter hat; Kunstwerke (Glutorbit, Rachefeuer, Phönixfeder) ×0,3. Randfall: Treffer, die über die
  Feuerball-Waffe kommen (zweiter Feuerball, Glutkern-Explosion), unterscheidet die Arena nicht vom Zauber – mit
  Glutgeistern würden sie als Begleiter zählen (selten, die Figur zaubert mit Glutgeistern keinen Feuerball).
- **Meisterschaften bleiben** beim Zurücksetzen (sie ruhen, bis wieder ein großer Knoten ihres Themas vergeben ist).
- Die kleinen Knoten haben nur eine Variante (+1 % Schaden der Begleiter), wie im PRD.

**Erwartete Simulationswerte:** unverändert. `measure_ladder.gd -- 100 0` vorher und nachher Zeile für Zeile gleich
(Kein Gear 100 … Endgear 850 / 1378). Die Effekte des Gefolges passen nur zu Begleitern (am Feuerball kommt nur die Form
der Begleiter an, die er nicht nutzt), Herdenführer ist eine Regel.

**Prüfpunkte im Spiel:**
1. Spiel mit vorhandenem Spielstand starten: Die Patchnotes nennen das Zurücksetzen; im Passivbaum sind alle Punkte frei,
   Relikte in den Fassungen sind noch da, gewählte Meisterschaften erscheinen wieder, sobald ein großer Knoten ihres
   Themas vergeben ist.
2. Passivbaum, äußerer Ring ganz links (zwischen Seelenhunger und Opfergabe): Cluster „Gefolge“ in Orange-Gold, dahinter
   Herdenführer mit dem neuen Zeichen (großer Punkt mit Winkel, drei kleine Punkte). Passen Abstände und Wege
   (Gefolge hängt direkt an Blutrausch)? Tooltips lesen.
3. Mit Glutgeistern und Herdenführer in den Friedhof: Die Zahlen der Geister sind doppelt so groß; Kartenfähigkeiten
   (Feuerwelle, Meteorschauer) und Kunstwerke treffen deutlich schwächer. Im Boss-Kampf ebenso.
4. Mit einem anderen Zauber (Feuerball) und Herdenführer: alles trifft mit 30 % – der Knoten soll sich nur für Begleiter
   lohnen.
5. Charakterfenster und Stufen-Einschätzung ändern sich durch Gefolge/Herdenführer nicht (zählen nicht zur Stärke).

**Gesamtlauf `check.ps1`** (nach Etappe 7 und Nachbesserung 6): 1256 Skripte, 11 124 Tests, 11 117 grün, 4 Risky/Pending,
3 rot: die zwei bekannten in `test_reference_builds.gd` (Endgear 1378 statt 1490, Talent-Anteil 0,171 > 0,15) und ein
übersehener Zähl-Test (`test_dungeon_info_pages.gd`: 17 Schlüsselknoten), im Nachtrag-Commit auf 18 gebracht und
einzeln grün. gdformat und gdlint sauber.

**Hinweis:** Der Logik-Commit `c0c985d3` allein ist rot (die Tests des Gefolges und von Herdenführer laden beide aus der
`passive_tree.tres` im folgenden Config-Commit). Ein Test prüft seit dem Nachtrag, dass `BossArenaConditions.for_arena`
den Begleiter-Zauber an seinen Tags erkennt (Glutgeister ja, Kettenblitz nein); im Dungeon prüft
`test_ember_spirits_start_spell.gd` schon, dass alle Treffer der Geister `SOURCE_EMBER_SPIRITS` tragen.

**Risiken für die nächsten Etappen:** Herdenführer gilt nur für Treffer, nicht für Takte. Etappe 8 (Regeln-Fenster/Enzyklopädie) sollte Gefolge/Herdenführer und den Begriff
„Begleiter“ erklären; `CharacterRules` hat weiter 20 öffentliche Funktionen (neue Abfragen als Parameter oder an den
Regel-Objekten). Die Arena unterscheidet Treffer der Feuerball-Waffe (Kunstwerk zweiter Feuerball, Glutkern) nicht vom
Zauber; kommt in Block B ein gebundener Zweitzauber dazu, braucht Herdenführer dort eine Quelle je Treffer.

### Nachbesserung 6: Hinweis bei Gebändigter Glut, kompaktere Berufungs-Karten (05.12.2026)

**Fertig:**
- **Gebändigte Glut im Runen-Fenster:** Der Tooltip eines Runenplatzes mit einer verderbten Rune, deren Zusatzbonus
  zweischneidig ist, nennt jetzt „Gebändigte Glut: Der Nachteil von „<Bonus>“ wirkt nicht.“, sobald der Runenmeister die
  Kernregel hat (`RuneTexts.describe_tamed_hint`, Text `RuneUiConfig.tamed_bonus_hint_format`). Was wirkt, rechnete
  der Stab schon gebändigt (Etappe 6); nur der Hinweis fehlte. Das Zeichen der Rune (Raute mit Markierung
  „zweischneidig“) bleibt, weil es die Art des Bonus zeigt. Test `test_rune_texts_tamed_hint.gd` (3; mit der Umsetzung
  geschrieben, nicht vorher rot gesehen).
- **Berufungs-Karten kompakter:** Zeichen 170 → 90 Pixel, Mindesthöhe der Karte 560 → 440 (`VocationUiConfig`,
  Standard im Skript, keine `.tres` geändert). Bilder 1280×720 selbst angesehen:
  `C:/Users/gathe/AppData/Local/Temp/claude/s/089404678718/scratchpad/voc_130f.png` (130 %) und
  `…/voc_100f.png` (100 %).

**Bewusst so gelassen:** Bei 1280×720 und 130 % UI sind jetzt bei vier Karten beide Kernregeln ganz zu sehen; bei
Runenmeister (Gebändigte Glut, der längste Text) und Seelenrufer (Wiederkehr) fehlen die letzten zwei bis drei Zeilen
ohne Scrollen (vorher fehlte bei allen die zweite Regel fast ganz). In der Debug-Version kostet die Zeile
„Debug-Werkzeuge“ dort rund 45 Pixel. Mehr ginge nur mit kürzeren Kernregel-Texten oder zwei Reihen (noch höher);
beides nicht gemacht.

**Von Claude Code entschieden:** Zeichen 90 Pixel auch bei 100 % (kleiner als vorher, die Karte wirkt ruhiger; bei
Bedarf in `VocationUiConfig.emblem_size_px` wieder größer stellen).

**Prüfpunkte im Spiel:** Runenmeister mit Gebändigter Glut, verderbte Rune mit Aderlass (oder Glaskern, Gefräßig …) in
den Stab: Tooltip des Platzes zeigt den Hinweis; ohne die Kernregel nicht. Berufungs-Fenster bei 100 % und 130 %:
Gefallen die kleineren Zeichen?

### Etappe 8: Regeln-Fenster und Enzyklopädie für Block A (05.12.2026)

**Fertig:**
- **Zauber auf der Seite „Stäbe und Runen“:** Die vier Zauber standen schon mit Dungeon, Boss-Kampf, Tags und passenden
  Runen da (`RuneInfoBuilder._build_skill` aus dem Katalog, seit Etappe 1–4). Neu geprüft: Jeder der sieben Zauber hat
  mindestens acht passende Unterstützungs-Runen (Akzeptanz 2: Feuerball 17, Kettenblitz 11, Pulsschlag 14, Frostlanze
  17, Glutstrahl 10, Glutgeister 10, Runenmine 15), Zahlen aus den Configs, Überschrift in der Akzentfarbe.
- **„Woher Runen kommen“** baut die Händler-Zeilen jetzt aus `ShopConfig.offers` (`RuneInfoBuilder._add_shop_lines`,
  `_describe_skill_source`) statt aus einer festen Zeile: alle Unterstützungs-Runen des Händlers in seiner Reihenfolge,
  dazu „Nur beim Händler, nie aus Truhen oder von Bossen: Rudel, Opferglut, Kettenzündung.“ (= nicht in
  `RuneDropConfig.weights`). Jede Fertigkeits-Rune mit Quelle bekommt „Danach liegt sie beim Händler für 300 Gold.“,
  die Runenmine „von Anfang an beim Händler für 600 Gold“. Neue Texte `RuneUiConfig.info_shop_runes_format`,
  `info_shop_only_format`, `skill_rune_shop_after_format`, `skill_rune_shop_only_format` (mit Platzhalter-Prüfung).
- **„Was wirkt mit welchem Zauber“** gilt für alle sieben Zauber: Brennglas, Windglut, Geschoss-Kunstwerke und die
  Relikte Zwillingsdocht/Spiegelscherbe mit Feuerball und Frostlanze; Scharfschütze/Aschenmeer mit Frostlanze und
  Runenmine (Bonus bzw. Preis), mit Kettenblitz, Glutstrahl oder Glutgeister nichts; Flächen-Knoten mit der Runenmine;
  Heilung von Warlock/Deathknight nur durch Feuerball und Frostlanze. Neu: Salve gibt Glutstrahl und Glutgeistern nur
  ihren Schadensbonus; Zauberecho und Instabil wirken auf beide nicht; Gefolge, Herdenführer und die Knoten des
  Seelenrufers stärken nur Begleiter, Herdenführer schwächt alles andere, Takte ändert er nicht.
- **Begriffe** (`ability_list_ui_config.tres`, Seite „Begriffe“ mit „i“): Kanal, Aufheizen, Begleiter, Falle. Nachgezogen:
  Element (Frostlanze Frost, die anderen neuen Zauber Feuer), Start-Zauber (ohne feste Liste, verweist auf „Stäbe und
  Runen“), Berufung und Kernregel (Frost und Kälte, Stab und Runen, Begleiter).
- **Passivbaum-Seite:** Begriff „Begleiter-Knoten“ (Gefolge, Herdenführer; `PassiveTreeConfig.info_terms`), der in
  Etappe 7 angekündigte Eintrag. Cluster Gefolge und Herdenführer standen seit Etappe 7 von selbst in Themen und
  Schlüsselknoten, die drei Berufungen seit Etappe 6 auf der Seite „Berufungen“.
- **Enzyklopädie:** Die Kapitel „Stäbe und Runen“ und „Berufungen“ zeigen dieselben Abschnitte; Ungefundenes bleibt
  „???“ (Abschnitt „Glutstrahl“ zu, die Runenmine ohne Quelle offen). Ein Test verdeckt die Seiten Runen, Begriffe,
  Berufungen und Passivbaum mit den Namen eines neuen Spielstands und verlangt, dass kein „???“ an einem Buchstaben
  klebt. Er fand einen Fehler aus Etappe 6: „Eispanzer des Frostwebers“ (Barriere-Quellen) wurde vor der Freischaltung
  zu „des ???s“; jetzt „Eispanzer (Frostweber: …)“ (`CorruptionInfoConfig`).
- Tests: `test_rune_info_block_a.gd` (7; 5 vorher rot: Quellen, Tabelle, Tabelle gegen `SpellFit`, Begleiter-Knoten,
  verdeckte Namen), `test_ability_list_ui_config.gd` (+1, vorher rot), `test_rune_info_builder.gd` (Händler-Zeile).

**Bewusst anders als im PRD:**
- Die Tabelle „Was wirkt mit welchem Zauber“ bleibt eine Liste von Sätzen (wie seit PRD 2), keine Tabelle mit einer
  Spalte je Zauber: `InfoSection` kennt nur Zeilen, eine echte Tabelle wäre ein neues Bauteil für Regeln-Fenster und
  Enzyklopädie. Jeder Satz nennt die Zauber, für die er gilt; ein Test hält die Sätze zu Scharfschütze, Aschenmeer, Windglut und Brennglas mit `SpellFit` übereinander.
- Die Begriffe Bindungsplatz, Auslöser, Sperrzeit, Runenwort, Runentafel und die Seiten „Zweitzauber und Auslöser“ /
  „Runenwörter“ gehören zu Block B und C (Etappen 12 und 15), nicht hierher.
- Keine neue Akzentfarbe: Kanal, Begleiter und Falle tragen die Farbe ihres Zaubers (wie Kette die des Kettenblitzes),
  Aufheizen ein helles Orange `(1, 0.74, 0.42)`.

**Von Claude Code entschieden (bitte prüfen):**
- **Salve mit Glutstrahl und Glutgeistern:** Sie werfen nicht, darum fehlt der Rhythmus (mehrere Würfe schnell, dann
  längeres Laden); den Schadensbonus der Salve (heute +15 %, `trait_volley.tres`) bekommen sie trotzdem; im Boss-Kampf ebenso (der Rhythmus
  steckt in `InstantArenaSpell.start_cooldown`, Strahl und Geister nehmen ihren Takt aus `get_cooldown_duration_ms`), also ein Vorteil ohne Preis. So steht es
  jetzt im Regeln-Fenster; die Logik ist unverändert. `SpellFit` meldet die Salve mit ihnen als „wirkt ganz“, das
  Runen-Fenster zeigt also keinen Hinweis. Soll die Salve ihnen den Bonus lassen?
- Boss-Quelle heißt jetzt „sicher beim ersten Sieg im Boss-Kampf „Der Seelenhirte““ statt „über Der Seelenhirte“ (die
  Namen der neuen Bosse haben einen Artikel).
- „Start-Zauber“ zählt keine Zauber mehr auf: fünf noch ungefundene Namen würden in der Enzyklopädie eine Reihe „???“.
- „auf Stufe 1“ steht fest im Text der Händler-Zeile (alle Waren sind Stufe 1).
- Berufungs-Karten bei 1280×720 und 130 % UI (zwei bis drei Zeilen bei Runenmeister und Seelenrufer nur mit Scrollen)
  bleiben wie nach Nachbesserung 6: Kürzer ginge nur mit gekürzten Kernregel-Texten, ohne Bild nicht sauber prüfbar.

**Erwartete Simulationswerte:** unverändert (nur Texte und Begriffe).

**Prüfpunkte im Spiel:**
1. Esc im Dungeon → Dungeon-Regeln → Seite „Stäbe und Runen“: Abschnitte Frostlanze, Glutstrahl, Glutgeister und
   Runenmine; „Woher Runen kommen“ mit den zwei Händler-Zeilen und „Danach liegt sie beim Händler …“; „Was wirkt mit
   welchem Zauber“ mit den neuen Sätzen (Salve, Zauberecho/Instabil, Begleiter). Stimmt alles mit dem Spielgefühl?
2. Seite „Begriffe“: Kanal, Aufheizen, Begleiter, Falle; Maus auf das „i“ zeigt, was sie betreffen und womit man sie
   verbessert. Seite „Passivbaum“: Begriff „Begleiter-Knoten“.
3. Enzyklopädie, Kapitel „Stäbe und Runen“, mit einem Spielstand ohne Glutstrahl: Abschnitt „???“, die Runenmine ist
   lesbar. Vor dem Sieg über den Deathknight: Barriere-Quellen zeigen „Eispanzer (???: …)“ ohne Wortreste.

**Nachtrag (eigene Commits):** Weitere veraltete Texte nachgezogen: Einleitung der Seite „Elemente und Zustände“ (die
Frostlanze macht Frostschaden), Begriffe Projektile und Durchschlag (Geschosse, auch die Frostlanze), Unterkühlung,
Einfrieren und Frostleiste (die Frostlanze füllt doppelte Kälte). Tests in `test_element_info_spells.gd` und
`test_ability_list_ui_config.gd` (vorher rot), betroffene Testdateien einzeln grün.

**Gesamtlauf `check.ps1`** (vor dem Nachtrag): 1257 Skripte, 11 133 Tests, 11 127 grün, 4 Risky/Pending, 2 rot (die zwei bekannten in
`test_reference_builds.gd`: Endgear 1378 statt 1490, Anteil Stab und Runen 0,171 > 0,15). gdformat und gdlint sauber.

**Hinweise:** Die Kommentare in `twin_fire_effect_def.gd`, `ember_core_effect_def.gd` und `mirror_image_effect_def.gd`
sagen noch „wirkt nur mit dem Feuerball“; die Logik (`needs_projectile`) lässt sie richtig auch mit der Frostlanze
wirken. Nicht angefasst (nur Kommentare).

### Etappe 9: Bindungsplatz und Auslöser-Platz – Config, Einsetzen, Spielstand, Runen-Fenster (03.12.2026)

**Fertig:**
- **Config:** `StaffItemDef.has_bound_spell_slots` (Gruppe „Runenplätze“); `true` nur in den vier Boss-Stäben
  (Stab des Hexers, Knochenzepter, Runenzepter, Hirtenstab der Seelen; Annahme A3/F2). Neue Runen-Art
  `TriggerRuneDef` (Kennung, Name, Beschreibung, Akzentfarbe, `kind` CRIT/KILL/BLINK/CADENCE/PAIN,
  `lockout_ms_by_level`, `count_by_level`, `level_format`, `validate`) mit eigenem Item `TriggerRuneItemDef`
  (stapelbar je Stufe, Item-ID `rune_<id>_<stufe>` wie Unterstützungs-Runen; `RuneCatalog` prüft, dass Kennungen über
  alle Runen-Arten eindeutig sind). Die fünf Auslöser-Runen mit den Werten aus PRD 5.3 stehen in `rune_catalog.tres`
  (`trigger_runes`): Krit- und Todes-Auslöser 1,5/1,2/1,0 s, Blink-Auslöser 2/3/4-mal, Takt-Auslöser jeder 6./5./4.
  Wurf, Schmerz-Auslöser 3/2,5/2 s.
- **Einsetzen** (`RuneSocketing`): neue Plätze `BOUND_SLOT = -2` und `TRIGGER_SLOT = -3` über dieselben Wege wie bisher
  (`GameState.insert_rune`/`swap_rune`/`remove_rune`). Fehlercodes `RUNE_NO_BOUND_SLOT` (Stab ohne die Plätze, vor allem
  anderen geprüft), `RUNE_BOUND_SAME_SPELL` (dieselbe Fertigkeits-Rune in Haupt- und Bindungsplatz, in beide Richtungen
  und beim Tauschen), `RUNE_WRONG_TRIGGER_SLOT` (Auslöser-Rune außerhalb des Auslöser-Platzes oder andere Rune darin);
  Unterstützungs-Rune im Bindungsplatz bleibt `RUNE_WRONG_KIND`. Herausnehmen gibt die Rune zurück.
- **Spielstand Schema 33:** `StaffRuneSet` hat `bound_skill_rune_id`, `trigger_rune_id` und `trigger_level` (im Dokument
  `bound_skill` und `trigger`, `{}` = frei; der Leser verlangt beide). Migration 32 → 33 ergänzt beide leer, alle Runen
  bleiben. Alle `with_*` tragen die neuen Felder weiter. Ein Stab mit nur gebundenem Zauber oder nur Auslöser hat
  Runen (`STAFF_HAS_RUNES` beim Verkaufen/Zerstören). Die gebundene Fertigkeits-Rune zählt als Besitz
  (`RUNE_LAST_SKILL`, Nachreichen `SkillRuneGrant`, gefunden in `FoundItems`); Auslöser-Runen im Besitz gelten als
  gefunden. `StaffRuneCleanup` gibt beim Laden Bindungs- und Auslöser-Rune zurück, wenn der Stab die Plätze nicht hat,
  die Rune unbekannt ist oder (gebunden) dieselbe wie der Hauptzauber.
- **Runen-Fenster:** neuer Baustein `BoundSpellRow` (im Code gebaut, keine Szenen-Änderung) unter den Plätzen, nur bei
  Boss-Stäben (im Verbessern-Fenster bricht die Reihe um wie die übrigen Plätze, `test_rune_window_layout` hält das): Überschrift „Zweitzauber“, Auslöser-Platz ⟶ Bindungsplatz (Beschriftungen „Auslöser“, „Gebunden“, gleich
  groß wie die anderen Plätze), darunter ein Satz: leer erklärt er den Bindungsplatz, mit gebundenem Zauber ohne
  Auslöser rot „Pulsschlag ist gebunden, tut aber nichts: Es fehlt eine Auslöser-Rune.“, mit beiden „Krit-Auslöser
  wirkt Pulsschlag.“ „Rune wählen“ zeigt für den Bindungsplatz die Fertigkeits-Runen außer dem Hauptzauber, für den
  Auslöser-Platz nur Auslöser-Runen (Wirkung der Stufe, eigener Leertext). Auslöser-Runen sind als Raute gezeichnet
  (Fertigkeit rund, Unterstützung eckig), damit man sie auch ohne Farbe unterscheidet. Texte in `RuneUiConfig`.
- **Dev-Werkzeug:** Knöpfe „[Auslöser] +n …“ je Auslöser-Rune und Stufe im Item-Geber; `GameState.add_debug_runes` nimmt
  sie an.
- Tests: `test_bound_spell_slots.gd` (17: je Fehlercode, Herausnehmen, Weitertragen, Dokument, Aufräumen, Zählung),
  `test_trigger_runes.gd` (7: Boss-Stäbe, Katalog, Werte, Farben, Validierung), `test_save_bound_spell_slots.gd` (5,
  Migration), `test_rune_panel_bound_slots.gd` (8, Fenster und „Rune wählen“); alle vorher rot.

**Bewusst anders als im PRD:**
- Die Auslöser-Runen sind schon als Config da (Name, Art, Sperrzeiten/Zahlen), weil der Auslöser-Platz sonst nicht zu
  füllen und `RUNE_WRONG_TRIGGER_SLOT` nicht zu prüfen wäre. Was sie auslösen, ihre Quelle und das Verschmelzen kommen in
  Etappe 11; bis dahin gibt es sie **nur über das Dev-Werkzeug**. Sie fallen nirgends, der Händler hat sie nicht, die
  Enzyklopädie nennt sie noch nicht.
- Die Auslöser-Rune im Stab ist kein `SocketedRune` (dessen Item-ID wäre die einer Unterstützungs-Rune), sondern Kennung
  und Stufe im `StaffRuneSet`.
- Linie zwischen den Plätzen (5.5) vorerst als Pfeil „⟶“ in der Akzentfarbe des Fensters; der leuchtende Faden und das
  Mitblitzen in der Fähigkeitsleiste gehören zu Etappe 12, ebenso Fähigkeitsleiste, Regeln-Fenster und der Infokasten
  des Stabs (der nennt den gebundenen Zauber noch nicht).
- Ein Test in `test_rune_socketing.gd` erwartete `RUNE_UNKNOWN_SLOT` für Platz -2; der ist jetzt der Bindungsplatz, der
  Test prüft -4. Angepasst: das erwartete Dokument dort (neue Felder), `test_debug_item_giver.gd` (überspringt die
  Auslöser-Knöpfe wie die Runen-Knöpfe), `test_save_data.gd`/`test_save_follower_tree.gd` (Schema 33).

**Von Claude Code entschieden (bitte prüfen):**
- Reihenfolge im Fenster: links der Auslöser, Pfeil, rechts der gebundene Zauber („der Auslöser zündet den Zauber“).
- Akzentfarben der Auslöser-Runen: Krit Goldgelb, Tod Dunkelrot, Blink Blauviolett, Takt Türkis, Schmerz Orangerot.
- Eine verderbte Rune passt in keinen der beiden Plätze (`RUNE_WRONG_KIND` bzw. `RUNE_WRONG_TRIGGER_SLOT`).
- Auslöser-Runen lassen sich wegwerfen (wie Unterstützungs-Runen).
- Hat ein Stab beim Laden denselben Zauber in beiden Plätzen (nur durch eine kaputte Datei möglich), kommt der
  gebundene zurück ins Lager.

**Erwartete Simulationswerte:** unverändert. `StaffLoadout` und der Kampf kennen den gebundenen Zauber noch nicht
(Etappe 10); er zählt nicht zur Spielerstärke.

**Bilder** (`tools/screenshot.gd` mit einer danach gelöschten Hilfsszene, Runenzepter mit Feuerball, Durchbohren,
Glutbersten, Pulsschlag gebunden; selbst angesehen), Ordner `C:\Users\gathe\AppData\Local\Temp\theendboss_screenshots\zauber2_e9\`:
`rune_missing_1280x720_130.png` (ohne Auslöser, roter Hinweis), `rune_ready_1280x720_130.png` (mit Krit-Auslöser),
`rune_ready_1920x1080_100.png`, `rune_embedded_1280x720_130.png` (im Verbessern-Fenster). Alles passt ohne Scrollen.

**Prüfpunkte im Spiel:**
1. Dev-Werkzeug (Item-Geber): einen Boss-Stab (z. B. „[Stab] Runenzepter“), eine zweite Fertigkeits-Rune und eine
   Auslöser-Rune („[Auslöser] +n Krit-Auslöser (Stufe 1)“) geben, den Stab ins aktive Raster legen.
2. Charakter-Screen → „Runen im Stab“: Unter den Plätzen steht „ZWEITZAUBER“ mit „Auslöser ⟶ Gebunden“. Beim
   Lehrlingsstab und den Eisenstäben fehlt die Reihe.
3. Klick auf „Gebunden“: Liste ohne den Hauptzauber; Pulsschlag einsetzen → roter Satz „… tut aber nichts …“. Klick auf
   „Auslöser“: nur Auslöser-Runen; einsetzen → „Krit-Auslöser wirkt Pulsschlag.“ Herausnehmen legt beide zurück.
4. Im Kampf ändert sich noch nichts: Der gebundene Zauber wirkt erst ab Etappe 10/11.
5. Ein alter Spielstand lädt ohne Verlust (alle Runen in den Stäben bleiben).

**Gesamtlauf `check.ps1`** (vor dem Nachtrag): 1261 Skripte, 11 171 Tests, 11 165 grün, 4 Risky/Pending, 2 rot (die zwei bekannten in
`test_reference_builds.gd`). gdformat und gdlint sauber. Der Logik-Commit allein ist rot (die Tests brauchen die
`.tres` aus dem Config-Commit; Regel 7).

**Nachtrag (eigener Commit):** Tests für den echten Ladeweg (Schema-33-Dokument mit Boss-Stab, gebundenem Zauber,
Auslöser und einem Stapel Auslöser-Runen durch JSON und `SaveData.from_dict` samt Inhaltsprüfung), einen Stapel
Auslöser-Runen im Lager-Raster (`test_item_grid_board_trigger_runes.gd`), eine echte verderbte Rune gegen beide Plätze
(`RUNE_WRONG_KIND`/`RUNE_WRONG_TRIGGER_SLOT`), das Nachreichen bei erreichter Quelle und das Wegwerfen eines
Auslöser-Stapels. Alle grün (betroffene Testdateien einzeln), kein Code geändert.

**Hinweise für die nächsten Etappen:** `StaffLoadout.build` sieht den gebundenen Zauber nicht; Etappe 10 braucht einen
eigenen Aufbau für ihn (ohne Unterstützungs-Runen, A4). Für Etappe 11: Verschmelzen von Auslöser-Runen (`RuneMerge`
kennt nur `RuneItemDef`), Quelle festlegen, Enzyklopädie/`FoundItems.get_hidden_rune_names` um Auslöser-Runen erweitern,
Tooltip im Raster (`item_grid_board` zeigt für sie bisher nur die allgemeinen Zeilen).

### Etappe 10: Ausgelöstes Wirken je Zauber (03.12.2026)

**Fertig:**
- **Config:** `BoundSpellConfig` (`src/config/runes/bound_spell_config.gd/.tres`, im `RuneCatalog` als `bound_spell`):
  `triggered_damage_percent` 60, `beam_duration_ms` 1000, `spirit_lifetime_ms` 6000, `max_extra_spirits` 2, mit
  `validate()` und Test.
- **Domain:** `StaffLoadout` liest den Bindungs- und den Auslöser-Platz (`bound_skill_rune`, `trigger_rune`,
  `trigger_level`, `has_bound_spell()`: nur Boss-Stab, beide Runen, nicht derselbe Zauber wie der Hauptzauber).
  `BoundSpell` (Fähigkeit, Auslöser, Stufe, passende Effekte, Config) baut `GameState.get_bound_spell()`.
  `TriggeredSpirits` führt die zusätzlichen Glutgeister auf Zeit (höchstens 2).
- **Dungeon:** `DungeonBoundCaster` neben dem Start-Zauber im `DungeonSpellcaster` (eigene Instanz des Zaubers, eigene
  Geschosse/Minen/Geister/Optik). `fire(at, target_id)` / `fire_at_figure()`; Treffer laufen über
  `DungeonSpellcaster.advance` mit eigener Quelle (`AbilityHit.source_ability_id`), eigenem Element und eigenem
  Lebensraub-Anteil. `dungeon_world.gd` unverändert.
- **Boss-Kampf:** `ArenaBoundCaster` als Kind des `PlayerSpellcaster`; eigene `FireballWeapon` für Feuerball und
  Frostlanze. Treffer gehen über die Signale des `PlayerSpellcaster` (Boss-Mechaniken je Treffer bleiben: je Wurf nur
  der erste Einschlag ein Treffer, die weiteren Effekt-Treffer). `BossArenaConditions` schaltet für seine Treffer Element,
  Zuschlag, Verderbnis, Frostlanze und Begleiter um (`use_bound_spell`). Ein ausgelöstes Geschoss, das die Arena
  verlässt, heilt den Warlock wie ein Fehlschuss. `boss_arena.gd` unverändert.
- **Dev-Werkzeug:** Knopf „Zweitzauber auslösen“ im Dev-Panel des Dungeons (Text in `DungeonDevConfig`), nur mit
  gebundenem Zauber und Auslöser-Rune zu sehen; löst an der Figur aus.
- **Tests:** je Zauber ein Test im Dungeon und in der Arena (Quelle, Ziel, Element; Strahl 1 s, Geister bis 2 und
  Ablauf, Mine am Ziel), „wirkt nie von selbst“, „ohne Auslöser kein gebundener Zauber“, 60 % ohne Runen des Stabs
  (Schwere Glut Stufe 3 im Stab wirkt nur auf den Hauptzauber), Dev-Knopf.

**Bewusst anders als im PRD:**
- Ohne Ziel (Dev-Knopf, später Schmerz-Auslöser) fliegen Feuerball und Frostlanze auf den nächsten Gegner (das PRD
  sagt nur „an der Figur“).
- Arena: Die ausgelöste Mine liegt am Ziel ohne die Reichweiten-Grenze des Hauptzaubers.

**Von Claude Code entschieden (bitte prüfen):**
- Für den gebundenen Zauber gelten Knoten des Passivbaums und Berufung nach seinen Tags, aber keine Talente, keine
  Stabeigenschaft, keine Meisterschaften/Spezialisierung, kein Blinkfeuer, kein Zauberecho und keine Kunstwerke.
  Schlüsselknoten, die als Regel wirken: Zauberecho (Abklingzeit, Echo) und Ruhepol (Flächen im Stillstand) gelten
  nicht für ihn, weil er keine Abklingzeit hat und einmal wirkt; Herdenführer wirkt über die Quelle seiner Treffer.
- Der ausgelöste Glutstrahl bremst die Figur nicht.
- Ein dritter Auslöser bei zwei zusätzlichen Geistern erneuert den, der am kürzesten lebt.
- Ausgelöste Geschosse starten an der Stabspitze (im Käfig auf seinem Rand) und fliegen zum Ziel.
- Treffer und Kills tragen die Quelle des gebundenen Zaubers (Statistik; ausgelöste Glutgeister zählen für
  Herdenführer als Begleiter).
- Treffer des gebundenen Zaubers zählen nicht für die Meisterschaften des Hauptzaubers („Geduld“, „Zweite Chance“).

**Erwartete Simulationswerte:** unverändert. Keine Referenzfigur und keine Simulation hat einen gebundenen Zauber; er
wirkt nur über Auslöser (Etappe 11). Die zwei bekannten roten Budget-Tests in `test_reference_builds.gd` bleiben rot.

**Prüfpunkte im Spiel:**
1. Boss-Stab mit Fertigkeits-Rune im Bindungsplatz und Auslöser-Rune (Dev-Knöpfe) anlegen, Dungeon starten: Der
   gebundene Zauber wirkt nie von selbst.
2. Dev-Panel, „Zweitzauber auslösen“: Der Zauber wirkt einmal an der Figur, mit seiner eigenen Optik und Farbe
   (z. B. Frostlanze blau, während der Hauptzauber Feuerball ist). Strahl 1 s, Geist 6 s, höchstens 2 zusätzliche.
3. Ohne Auslöser-Rune ist der Knopf nicht zu sehen.
4. Im Boss-Kampf ist noch nichts zu sehen: Es gibt dort keinen Dev-Knopf, die Auslöser kommen in Etappe 11 (dort nur
   per Test geprüft).

**Gesamtlauf `check.ps1`:** 1267 Skripte, 11 208 Tests, 11 202 grün, 4 Risky/Pending, 2 rot (die zwei bekannten in
`test_reference_builds.gd`). gdformat und gdlint sauber. Der Logik-Commit allein ist rot (die Tests brauchen die
`.tres` aus dem Config-Commit; Regel 7).

**Hinweise für die nächsten Etappen:** Etappe 11 ruft `DungeonSpellcaster.get_bound().fire(...)` /
`PlayerSpellcaster.get_bound().fire(...)` aus den Auslösern; Sperrzeit und Stufe stehen in `BoundSpell.trigger` /
`trigger_level`. `PlayerSpellcaster` hat jetzt 20 öffentliche Funktionen (gdlint-Grenze erreicht). Ein Kill des
gebundenen Zaubers selbst sollte den Tod-Auslöser nicht erneut zünden (Schleife).

**Nachtrag (eigener Commit):** Tests für den gebundenen Feuerball mit 60 % und genau einem Geschoss (Dungeon und
Arena, Schwere Glut im Stab wirkt nicht), genau ein Treffer je Wurf beim gebundenen Kettenblitz in der Arena (die
weiteren Sprünge sind Effekt-Treffer), Fehlschuss eines ausgelösten Geschosses in der Arena (Signal `missed`, an dem
der Warlock heilt) und Passivbaum-Knoten nach Tags (Gefolge stärkt gebundene Glutgeister, keinen gebundenen
Pulsschlag). Kein Code geändert.

### Etappe 11: Fünf Auslöser-Runen und drei auslösende Unterstützungs-Runen (03.12.2026)

**Fertig:**
- **Domain:** `TriggerRuneState` (Sperrzeit je Stufe, Takt-Zähler, Blink-Folge mit Abstand), `TriggerRuneDef.get_lockout_ms`/
  `get_count`. Unterstützungs-Runen Widerhall, Todesfunke, Überladung (`ReverbEffect`, `DeathSparkEffect`,
  `OverchargeEffect` → `SupportTriggerShape` in Tally, `EffectiveAbilityStats` und `BossFireballBoost`),
  `SupportTriggerState` (gleitendes Fenster je Sekunde wie `CorruptionRewards`, jeder n-te Wurf wie
  `SpecializationCasting`), `SupportTriggerHits` (Widerhall mit Element des Treffers, Nova mit Element des Zaubers;
  neue Quellen `AbilityHit.SOURCE_REVERB`/`SOURCE_DEATH_SPARK`, in `HIT_SOURCES`). `PlayerVitals.damage_taken_count`
  für den Schmerz-Auslöser, `SpellCombatStats.with_damage_factor`.
- **Dungeon:** `DungeonTriggers` im `DungeonSpellcaster` (Krit und Widerhall an den Treffern, Kill und Funke über das neue
  Signal `UpgradeBehaviors.enemies_died`, Takt und Überladung je Wurf, Blink über `DungeonSpellcaster.on_blink()`,
  Schmerz je Bild). `dungeon_world.gd` bleibt bei 956 Zeilen (eine Zeile geändert).
- **Boss-Kampf:** `ArenaTriggers` im `PlayerSpellcaster` (Signale `hit_registered`/`effect_hit_registered`; ein Kill ist
  ein getroffenes Ziel außer dem Boss, das im nächsten Bild fehlt). Keine neue öffentliche Funktion im
  `PlayerSpellcaster`, `boss_arena.gd` unverändert (959).
- **Quellen, Verschmelzen, Enzyklopädie:** Auslöser-Runen beim Händler (Stufe 1, 250 Gold, Gruppe „Fähigkeiten“ mit
  Stufen-Plakette), `RuneMerge` verschmilzt auch `TriggerRuneItemDef` (Knopf im Fenster „Rune wählen“), verdeckt in der
  Enzyklopädie bis gefunden oder eingesetzt (`FoundItems.get_hidden_rune_names`), vollständiger Infokasten im Lager
  (`RuneTexts.build_trigger_item_lines`: Art, Beschreibung, alle Stufen, eigene markiert, Verschmelzen). Die drei
  neuen Runen im Katalog (6 Stufen, Akzentfarben Flieder/Gelbgrün/Magenta), aus Truhen und vom Boss mit Gewicht 0,6,
  Item-Bilder (9 PNG). `BoundSpellConfig.blink_repeat_interval_ms` 150.
- **Tests:** `test_trigger_rune_state`, `test_support_trigger_state`, `test_dungeon_triggers` (20 Krits zünden einmal,
  Sperrzeit je Stufe, Krits/Kills des gebundenen Zaubers, des Widerhalls und der Nova zünden nichts, Blink zweimal,
  Takt, Schmerz, Widerhall 2/s, Nova nur im Umkreis und 4/s, Überladung, Kill-Auslöser in der echten Welt mit Obergrenze
  300 Bilder), `test_arena_triggers` (dieselben Fälle in der Arena, Ende zu Ende: Krit des Kettenblitzes zündet den
  gebundenen Puls, der trifft; Obergrenze 400 Bilder), `test_trigger_support_runes`, `test_trigger_rune_sources`,
  Verschmelzen im Fenster; Zähl-Tests nachgezogen.

**Bewusst anders als im PRD:**
- Überladung „doppelt so groß“ gilt für Flächen (`area_scale`), nicht für die Größe der Geschosse.
- Widerhall ist ein einzelner Treffer am selben Ziel, kein zweiter Wurf (keine Runen-Formen, kein Sprung).
- Arena: Widerhall und Nova treffen ein Bild später als Effekt-Treffer (Boss-Mechaniken zählen sie nicht als Treffer).
  Nur Krits aus `hit_registered` zählen für Krit-Auslöser und Widerhall.

**Von Claude Code entschieden (bitte prüfen):**
- Auslöser-Runen gibt es nur beim Händler, Stufe 1 für 250 Gold; höhere Stufen nur durch Verschmelzen (3 → 1, Kupferbarren).
- Widerhall, Todesfunke und Überladung fallen aus Truhen und vom Boss (Gewicht 0,6 wie die Runen der Zauber); passender
  Anteil für einen Feuerball-Spieler im Gold-Truhen-Test 0,7 × 15,6 / 21,6 ≈ 50,6 % (Ziel 50 ± 3).
- Stufen 4 bis 6 im Schritt der Tabelle weiter: Widerhall 70/80/90 %, Todesfunke 95/110/125 %, Überladung 400/450/500 %.
- Ohne Ziel (Blink, Takt, Schmerz) zielt der ausgelöste Zauber auf den nächsten Gegner; Runenmine und Pulsschlag wirken
  an der Stelle selbst (Tod: am toten Gegner, Blink: am Startpunkt, Schmerz/Takt: an der Figur).
- Blink-Auslöser: die zusätzlichen Würfe im Abstand von 150 ms (`blink_repeat_interval_ms`).
- Kills durch Widerhall und Nova zählen nicht für die Kill-Zuordnung der Talente und lösen nichts aus.
- Überladung beim Glutstrahl zählt je volle Sekunde Kanal (wie die Meisterschaften).
- Schmerz zählt jeden Schaden über `PlayerVitals.take_damage` (Berührung, Boss-Angriffe, Mechaniken, auch auf die
  Barriere); die Lebenskosten von Aderlass/Blutmagie (`pay_cast_cost`) lösen ihn nicht aus.
- Boss-Kampf: Ein Kill ist ein vom Hauptzauber getroffenes Ziel außer dem Boss, das im nächsten Bild fehlt. Das gilt auch
  für zerstörte Käfige, Siegel, Kristalle und Laternen (Risiko: vielleicht soll dort nur ein Diener zählen).

**Erwartete Simulationswerte:** unverändert. Die drei neuen Runen zählen mit Faktor 1,0 (Gewicht 0) zur Spielerstärke,
keine Referenzfigur hat einen gebundenen Zauber. Die zwei bekannten roten Tests in `test_reference_builds.gd` (Endgear
1378 statt 1490, Anteil Stab und Runen 0,171 > 0,15) bleiben rot.

**Prüfpunkte im Spiel:**
1. Händler, „Fähigkeiten“: fünf Auslöser-Runen mit Plakette „Stufe 1“ für 250 Gold; drei gleiche im Fenster „Rune wählen“
   des Auslöser-Platzes verschmelzen.
2. Boss-Stab mit gebundenem Zauber und Krit-Auslöser: Im Dungeon und im Boss-Kampf zündet ein Krit des Hauptzaubers den
   gebundenen Zauber am Treffer, höchstens alle 1,5 s; Tod am toten Gegner, Blink zweimal, Takt jeder 6. Wurf, Schmerz
   bei Schaden (3 s Sperrzeit).
3. Widerhall: Krits treffen dasselbe Ziel ein zweites Mal (kleinere Zahl). Todesfunke: Kills lösen eine Nova aus (noch
   ohne eigene Optik, Etappe 12). Überladung: jeder 10. Wurf mit großer Zahl und doppelter Fläche.
4. Enzyklopädie, „Stäbe und Runen“: Auslöser-Runen und die drei neuen Runen als „???“, bis man eine hatte.
5. Infokasten einer Auslöser-Rune im Lager: alle drei Stufen, die eigene markiert.

**Gesamtlauf `check.ps1`:** 1273 Skripte, 11 256 Tests, 16 rot: die zwei bekannten und 14 Zähl-Tests (neue Runen und
Waren). Diese sind danach nachgezogen und einzeln grün (Runen-, Händler-, Item-Bild-, Dev-Werkzeug-Tests; alle Tests unter
`tests/domain/runes`, `tests/config/runes`, `tests/features/runes`); einen vollen grünen Lauf auf dem letzten Stand gibt
es nicht (höchstens zwei `check.ps1`-Läufe). gdformat und gdlint sauber. Der Logik-Commit allein ist
rot (die Tests brauchen die `.tres` aus dem Config-Commit; Regel 7).

**Hinweise für Etappe 12:** Optik für Widerhall, Nova und Überladung fehlt noch (Zahlen sind zu sehen); Regeln-Fenster und
Enzyklopädie-Abschnitte für die Auslöser und die drei Runen; die Fähigkeitsleiste kennt die Sperrzeit nicht
(`TriggerRuneState._lockout_left_ms`).

**Nachtrag (eigener Commit):** Tests über die echte Schleife: im Boss-Kampf Takt nach sechs echten Würfen
(`PlayerSpellcaster.launch_at`), Schmerz nach Schaden an der Figur und einem echten Bild, Überladung des 10. Feuerballs
(250 %); im Dungeon Widerhall am ersten Krit (140 % statt 100 % des Wurfs) und eine Nova, die den Nachbarn eines
Feuerball-Kills tötet (Quelle `death_spark`); Kauf einer Auslöser-Rune beim Händler über `GameState.buy_offer`. Kein Code
geändert. CHANGELOG auf eine Zeile gekürzt.

### Etappe 12: Optik, Fähigkeitsleiste, Regeln-Fenster und Enzyklopädie für Block B (03.12.2026)

**Fertig:**
- **Vorab (eigener Commit a04f2cc3):** Im Boss-Kampf zählen für Todes-Auslöser und Todesfunken nur Diener (Adds),
  keine Käfige, Siegel, Kristalle oder Anker (`ArenaTriggers._note_kills`; Entscheidung des Koordinators). Der Text des
  Todes-Auslösers im Katalog sagt das jetzt.
- **Optik (`TriggerFxView`, Werte in `TriggerFxLook` = `RuneCatalog.trigger_look`):** Ein Lichtfaden läuft in einem
  leichten Bogen vom Auslöser (Krit-Treffer, Ort des Kills, Blink-Startpunkt, Figur) zur Stabspitze, in der
  Akzentfarbe des gebundenen Zaubers (Schein + heller Kern + Kopf, additiv), und lässt die Stabspitze aufleuchten
  (Ring, Funken, kurzes `PointLight2D`). Widerhall: zwei Echo-Ringe am Ziel; Todesfunke: Nova bis an ihren Umkreis
  mit Funken; Überladung: Entladung mit gezackten Blitzen an der Stabspitze beim überladenen Wurf. Farben aus den
  Akzentfarben der drei Runen. Höchstens 24 Effekte und 120 Funken zugleich. Dungeon über den Gegnern
  (`EnemyView.MAX_Z_INDEX`), Arena am `PlayerSpellcaster` (z 10). `DungeonBoundCaster.fire` und
  `ArenaBoundCaster.fire(at, source)` zeigen den Faden; der Ursprung (Leiche, Blink-Start, Figur) wird in der Arena
  getrennt vom Ziel übergeben.
- **Fähigkeitsleiste:** Platz `ability_secondary` (Rechtsklick) ist `AbilityBarSlotDef.Ability.BOUND_SPELL`: Bild des
  gebundenen Zaubers (`AbilityBarConfig.get_spell_icon`), Sperrzeit der Auslöser-Rune wie eine Abklingzeit
  (`TriggerRuneState.get_lockout_progress`/`get_lockout_left_ms`), Aufblitzen bei jeder Auslösung (`get_fire_count`
  steigt; `AbilitySlot.flash`, Farbe/Dauer in der Config, bei „Blitzen verringern“ ×0,3). Ohne gebundenen Zauber im
  Boss-Kampf ein freier Platz, im Dungeon ausgeblendet (`hide_unused_bound_slot`); die Dungeon-Leiste hat dafür jetzt
  die Bilder aller sieben Zauber. Beide Spellcaster tragen `trigger_state` als Feld (`PlayerSpellcaster` steht bei 20
  öffentlichen Funktionen). `boss_arena.gd` bleibt bei 959, `dungeon_world.gd` bei 956 Zeilen.
- **Regeln-Fenster und Enzyklopädie:** neue Seite `InfoSection.Category.TRIGGERS` „Zweitzauber und Auslöser“
  (`TriggerInfoBuilder`, Texte in `TriggerInfoConfig` an `BoundSpellConfig.info`): Regeln mit den vier Boss-Stäben aus
  den Items und 60 % aus der Config, „Was ein ausgelöster Zauber tut“ für alle sieben Zauber (1 s, 6 s, höchstens 2 aus
  der Config), je Auslöser-Rune ein Abschnitt mit allen Stufen und 250 Gold aus dem Händler, „Auslösende
  Unterstützungs-Runen“ mit Widerhall, Todesfunke, Überladung. Auch im Regeln-Fenster des Dungeons
  (`RULES_CATEGORIES`) und im Enzyklopädie-Kapitel „Stäbe und Runen“ (zwischen Runen und Verderben); ungefundene
  Auslöser-Runen bleiben dort „???“. Begriffe mit „i“: Bindungsplatz, Auslöser, Sperrzeit.
- **Tests:** `test_trigger_fx_look`, `test_trigger_fx_view`, `test_trigger_info_builder`, `test_ability_bar_bound_spell`,
  `test_dungeon_trigger_fx` (Faden ab dem Krit-Ziel, Dev-Knopf, Widerhall/Nova/Überladung, Leiste mit Sperrzeit und
  Blitz in der echten Welt), `test_arena_triggers` (Faden ab dem Ort des Kills, Leiste der Arena), Zähl-Tests (Seiten,
  Leiste, `BoundSpellConfig.validate`) nachgezogen.

**Bewusst anders als im PRD:**
- „Zum Ursprung des Zaubers“ heißt immer zur Stabspitze, auch bei Pulsschlag und Runenmine, die am Ziel wirken.
- Takt- und Blink-Auslöser haben keine Sperrzeit; ihr Platz zeigt nur das Bild und blitzt (kein Zähler bis zum n-ten Wurf).
- Runen-Fenster: Die Verbindung von Bindungs- und Auslöser-Platz bleibt der Pfeil „⟶“ aus Etappe 9, keine gezeichnete Linie.

**Von Claude Code entschieden (bitte prüfen):**
- Im Dungeon steht der Platz nur da, wenn ein gebundener Zauber im Stab steckt; im Boss-Kampf immer (wie die freien
  Plätze 1–3).
- Der Dev-Knopf „Zweitzauber auslösen“ zeigt den Faden ab der Figur, lässt den Platz aber nicht blitzen (er ist kein
  Auslöser).
- Akzentfarbe der Seite: helles Türkis (0,56; 0,9; 0,84), anders als Zauber und Auslöser-Runen. Abschnitte der
  Auslöser-Runen in deren eigener Farbe.
- „Blitzen verringern“: Licht und helle Flächen der Optik ×0,35, Aufblitzen des Platzes ×0,3; Bewegung bleibt.
- Faden 150 ms Lauf + 170 ms Nachlauf, Aufleuchten 240 ms, Echo 300 ms, Nova 320 ms, Entladung 300 ms.

**Erwartete Simulationswerte:** unverändert (nur Darstellung und Texte). Die zwei bekannten roten Tests in
`test_reference_builds.gd` (Endgear 1378 statt 1490, Anteil Stab und Runen 0,171 > 0,15) bleiben rot.

**Bildzeit (grob):** Hilfsszene mit `tools/screenshot.gd`, eine `TriggerFxView` dauerhaft an der Obergrenze (24 Effekte,
jedes Bild nachgefüllt): Bildabstand 1,9 ms statt 0,24 ms ohne Effekte; vier Ansichten zugleich 6,8 ms. Im Spiel gibt es
eine Ansicht je Kampf.

**Bilder** (`tools/screenshot.gd` mit danach gelöschten Hilfsszenen; selbst angesehen), Ordner
`C:\Users\gathe\AppData\Local\Temp\theendboss_screenshots\zauber2_e12\`: `fx_1920x1080.png` (Frostlanzen-Faden im Lauf,
Feuerball-Faden angekommen, Widerhall, Nova, Überladung; Leiste der Arena mit Pulsschlag in der Sperrzeit, Leiste des
Dungeons mit Blitz), `fx_1280x720.png`, `fx_1920x1080_blitzen_verringern.png`, `regeln_1920x1080.png`,
`regeln_1280x720_130.png` (Seite „Zweitzauber und Auslöser“), `begriffe_1920x1080_unten.png` (die drei neuen Begriffe).
In der Hilfsszene ist das Bild der Figur nicht skaliert (ohne `place_at`, das `config.scale` setzt), die Stabspitze aber schon,
deshalb liegt sie dort ein Stück neben dem Stab. In der echten Arena und Welt per Einmal-Test geprüft: Die Optik ist
sichtbar und liegt im Koordinatenraum der Figur.

**Prüfpunkte im Spiel (Daniels Blick):**
1. Boss-Stab mit gebundenem Zauber und Krit-Auslöser im Boss-Kampf: Bei einem Krit läuft ein Faden in der Farbe des
   gebundenen Zaubers vom Ziel zur Stabspitze, die Stabspitze leuchtet auf, der Rechtsklick-Platz zeigt den Zauber,
   blitzt und läuft 1,5 s wie eine Abklingzeit ab.
2. Todes-Auslöser in der Arena: Nur getötete Diener zünden, keine Käfige oder Siegel.
3. Im Dungeon erscheint der Platz links neben Blink nur mit gebundenem Zauber.
4. Widerhall (Ringe am Ziel), Todesfunke (Nova), Überladung (Entladung am Stab) gut zu erkennen, aber nicht zu grell;
   mit „Blitzen verringern“ deutlich ruhiger. Der Faden endet an der Stabspitze.
5. Rechtsklick-Platz: Im Bild wirkt er neben den runden Nachbarn eckig (Sperrzeit-Abdeckung); bei 130 % UI wurden nur die
   Regeln-Seiten fotografiert, nicht Leiste und Effekte.
6. Regeln-Fenster (Esc) und Enzyklopädie: Seite „Zweitzauber und Auslöser“, Begriffe Bindungsplatz, Auslöser, Sperrzeit;
   ungefundene Auslöser-Runen in der Enzyklopädie „???“.

**Gesamtlauf `check.ps1`:** 1278 Skripte, 11 301 Tests, 11 295 grün, 2 rot (die bekannten), 4 riskant/ausstehend.
gdformat und gdlint sauber. Der Logik-Commit allein ist rot (die Tests brauchen die `.tres` aus dem Config-Commit;
Regel 7).

### Etappe 13: Runenwörter – Katalog, Erkennen im Stab, zehn Zusatzregeln (03.12.2026)

**Fertig:**
- **Katalog:** `RuneWordDef` (Kennung, Name, Beschreibung ohne Runenfolge, Akzentfarbe, Tags, Runenfolge, Zusatzregel je
  Stufe) und `RuneWordCatalog` (`max_word_level` 3, `level_count` 4 wegen Wortgewalt, `validate` gegen die Runen: Rune
  fehlt, unter zwei Runen, doppelte Kennung oder Folge) in `src/config/runes/words/`, `rune_word_catalog.tres` am
  Runen-Katalog (`RuneCatalog.words`, in `RuneCatalog.validate`). Die zehn Wörter mit den Folgen und Stufe-1-Werten aus
  PRD 6.3, Stufen 2–4 selbst gesetzt (siehe unten). Jede Zusatzregel ist eine eigene Klasse (`RuneWordEffect` +
  zehn Unterklassen, `strength_format` für den Text, `validate`).
- **Erkennen:** `RuneWords.find` beim Bauen des Stabs (`StaffLoadout.rune_words`, Effekte nach den Zusatzboni):
  benachbarte Platznummern, genau die Reihenfolge, nur wirkende Runen (Leitrune, unpassende und überstimmte
  Wechsel-Runen unterbrechen wie ein leerer Platz), verderbte zählen als ihre Rune, Stufe = niedrigste wirkende Stufe
  gedeckelt auf 3, plus Wortgewalt (`StaffRuneRules.rune_word_level_bonus`, jetzt verdrahtet). Jede Rune in höchstens
  einem Wort, links gewinnt; dasselbe Wort zählt einmal. Funktioniert mit fünf Plätzen (Weltenherz + Mahlstrom).
  Hinter einer gefräßigen Rune ist der Platz nach dem mitbelegten ihr Nachbar (`VoraciousSlots`).
- **Zusatzregeln** (`RuneWordShape` in `AbilityEffectTally`, `EffectiveAbilityStats`, `BossFireballBoost`), je Dungeon
  und Boss-Kampf: Sperrfeuer (`RuneWordCasting` zählt Würfe, `multiply_plans`; Arena über
  `SpellCombatStats.projectile_factor`), Sonnenrad (Ring-Pläne tragen `is_ring`, `RuneWordShots.steer` hält 55° zur
  Richtung weg vom Abschussort, +2 Durchschlag), Jägerinstinkt (`hunt_in_crowd`/`hunt_in_arena` nach jedem
  Durchschlag), Querschläger (`split_on_bounce`, Kopie mit allen Werten), Wintergrab (`chill_fill` an Explosions-
  treffern → `StatusParams.chill_flat` → `EnemyChill`/`BossFrostGauge`; `DamageRoll.chill_fill` in der Arena),
  Gewitterzelle (`EnemyDeath.was_shocked`/`last_hit_damage`, Blitz im nächsten Bild, Quelle `SOURCE_STORM_CELL`,
  höchstens 4/s), Kugelblitz (`RuneWordHits` am Ende jedes Zweigs, Arena als erneute Einschläge), Herzfeuer (Zuschlag in
  `DungeonTriggers`/`ArenaTriggers.adapt_stats`, Kosten über `CorruptionShape.cast_life_cost_share`), Mahlstrom (Faktor
  in Pulsschlag und Runenmine, beide Modi), Weltenherz (`EmberPuddle.growth_px_per_s`, alle vier `spawn_sized`).
- **Tests:** `test_rune_word_catalog`, `test_rune_words` (Erkennen), `test_rune_word_projectiles` und
  `test_rune_word_areas` (jede Regel im Dungeon und im Boss-Kampf, Vergleich mit der umgekehrten Folge),
  `test_arena_rune_words` (Sperrfeuer über den echten Wurf im Boss-Kampf);
  `HIT_SOURCES` um `rune_word_hits.gd` ergänzt. `dungeon_world.gd` (956) und `boss_arena.gd` (959) unverändert.

**Bewusst anders als im PRD:**
- Gewitterzelle im Boss-Kampf prüft keinen Schock: Die Blitzwechsel-Rune im Wort macht jeden Treffer zum Blitz, jeder
  getroffene Diener gilt als geschockt. Wie bei Todes-Auslöser und Todesfunke zählen nur Diener.
- Gewitterzelle zündet nur bei Kills des Hauptzaubers (wie die anderen Todes-Regeln), sonst entstünde eine Kette.
  Im Dungeon zählt auch ein Gegner, den ein Blitz-Treffer tötet (der tödliche Treffer schockt nicht mehr,
  `DungeonEnemy.killed_by_lightning`); sonst täte das Wort gegen schwache Gegner nichts.
- Wintergrab im Boss-Kampf: Bosse frieren nicht ein (PRD Elemente 6.6), die Explosion füllt die Frostleiste um 6
  (statt 30 Kälte).
- Herzfeuer misst das Leben im Dungeon vor den Kosten des Wurfs, im Boss-Kampf danach (1 % Unterschied an der Schwelle).
- Sonnenrad: Die Zielsuche lenkt Ring-Geschosse nicht mehr, die Spirale hat Vorrang. Die Spirale endet auf dem
  Rückweg (Bumerang), nach einem Abprallen und wenn Jägerinstinkt ein neues Ziel wählt. „Trifft mehrfach“ ist hier
  zusätzlicher Durchschlag: Gegen einen einzelnen Boss bringt das Wort nichts.

**Von Claude Code entschieden (bitte prüfen):**
- Stufen 2/3/4: Sperrfeuer jeder 4./3./2. Wurf; Sonnenrad +3/+4/+5 Durchschlag; Jägerinstinkt 15/20/25 %; Querschläger
  3/3/4 Teile; Wintergrab 40/50/60 Kälte (Boss 8/10/12); Gewitterzelle 65/80/95 %; Kugelblitz 65/80/95 % mit Umkreis
  90/100/110 (Stufe 1: 50 %, 80); Herzfeuer +30/40/50 %; Mahlstrom +40/50/60 %; Weltenherz 25/30/35 % je Sekunde.
- Werte ohne Zahl im PRD: Spirale 55°, Sonnenrad +2 Durchschlag auf Stufe 1, Querschläger-Fächer 30°, Sperrfeuer-Versatz
  7°, Sprungweite der Gewitterzelle 250, Kugelblitz 50 % des letzten Treffers, nie kritisch.
- Wörter mit Tags: Sperrfeuer, Sonnenrad, Jägerinstinkt, Querschläger, Wintergrab nur mit Geschossen; Kugelblitz mit
  Kette; Mahlstrom, Weltenherz mit Fläche (sonst täte die Regel nichts).
- Herzfeuer-Kosten erlässt Gebändigte Glut nicht (sie gilt nur für verderbte Boni).
- Akzentfarben je Wort (für Etappe 14/15 schon in der Config).

**Erwartete Simulationswerte:** unverändert. Kein Referenz-Aufbau in `balancing_ladder.tres` bildet ein Wort, und die
Wörter ändern keine Summe der Spielerstärke (Faktor 1, Gewicht 0). Die zwei bekannten roten Tests in
`test_reference_builds.gd` (Endgear 1378 statt 1490, Anteil Stab und Runen 0,171 > 0,15) bleiben rot.

**Prüfpunkte im Spiel:** Außer den Wirkungen im Kampf ist nichts zu sehen: kein Name im Runen-Fenster, keine eigene
Optik, keine Regeln-Seite (Etappen 14 und 15). Prüfen: Feuerball mit Mehrfachprojektile → Schnellfeuer (jeder 5. Wurf
doppelt), Feuerring → Schnelle Geschosse (Ring dreht ein), Zielsuche → Durchbohren (springt von Gegner zu Gegner),
Abpraller → Mehrfachprojektile (teilt sich am Rand), Frostwechsel → Glutbersten (friert Gruppen schneller ein),
Blitzwechsel → Durchbohren (Blitze bei Kills), Blutmagie → Schwere Glut (mehr Schaden bei vollem Leben, Leben sinkt je
Wurf); Kettenblitz mit Überspannung → Gabelblitz (Explosion am Ende); Pulsschlag mit Strudel → Sammellinse (innen
mehr) und Ausdehnung → Verweilen → Pulsieren (Boden wächst). Umgekehrte Reihenfolge: nichts davon.

**Gesamtlauf:** `tools/check.ps1` (gdformat, gdlint, Tests): 11359 Tests, 11353 grün, 2 rot (die bekannten), 4 riskant/ausstehend wie zuvor;
gdformat und gdlint sauber.

### Etappe 14: Entdecken, Runentafel, Spielstand (03.12.2026)

**Vorab (eigener Commit):** Querschläger-Teile sind keine eigenen Fehlschüsse mehr
(`FireballFlight.is_split_part`, gesetzt in `RuneWordShots.split_on_bounce`). Im Boss-Kampf heilt nur das
ursprüngliche Geschoss den Hexer, wenn es verfehlt. Über den Auftrag hinaus auch im Dungeon: Der
Fehlschuss-Zähler (`DungeonFireballShots.take_miss_count`; er speist die Erstattung der Abklingzeit je Fehlschuss
in `DungeonSpellcaster._note_specialization`) zählt die Teile ebenfalls nicht mehr, sonst gäbe jedes Teil eine
Erstattung. Tests in `test_rune_word_projectiles.gd` (Arena und Dungeon).

**Fertig:**
- **Entdecken:** `RuneWordDiscovery.record_formed` baut jeden Stab mit Runen im Besitz (aktives Raster, Lager,
  Taschen; mit den Regeln der Berufung, also auch dem fünften Platz des Runenmeisters) und merkt jedes Wort, das
  noch unbekannt ist. Der `GameState` prüft das beim Laden und bei jedem Ersetzen des Stands, in dem sich Runen in
  Stäben, der Besitz oder die Berufung geändert haben (`_may_form_rune_words`), und meldet neue Wörter mit dem
  Signal `rune_words_discovered(word_ids)` (daran hängen in Etappe 15 Effekt und Ton). Wirken tut ein Wort weiter
  auch unentdeckt.
- **Runentafel:** `RuneTabletConfig` am Wort-Katalog (`RuneWordCatalog.tablet`, in `validate`): Item-ID,
  Akzentfarbe (altes Messing), 5 % je Gold-Truhe, sichere Tafel beim ersten Sieg über die Bosse in
  `first_victory_boss_ids` (Archivar), Wortlaute. Das Item `rune_tablet` (`StackableItemDef`, „Runentafel“,
  Stapel 20) in `GameContent.items`.
  - Lesen: `RuneTabletRead.plan/apply` wählt gleichverteilt ein unbekanntes Wort (Zufall `GameState.tablet_rng`),
    verbraucht die Tafel und macht das Wort bekannt; der Hinweis nennt Name und Runenfolge. Ohne Tafel
    RUNE_NOT_OWNED, ohne unbekanntes Wort RUNE_TABLET_NOTHING_TO_REVEAL (neuer Fehlercode, die Tafel bleibt).
  - Truhen: `RuneTabletDrop.rolls_chest` in `DungeonRunLoot._drop_chest`, nur Gold-Truhen, eigener Zufall
    (Seed + 10, genau ein Wurf je Truhe): Die übrigen Würfe der Truhen (Stufe, Inhalt, Relikt, Rune, Gold) bleiben
    gleich, der Truhen-Test für Feuerball-Spieler ist unberührt.
  - Archivar: `RuneTabletGrant` wie `SkillRuneGrant` (nach dem Laden und nach jedem Boss-Kampf, Hinweis im
    Ergebnis; ohne Platz wartet sie). Dass die Tafel gegeben wurde, steht als `rune_tablet_from_archivist` in
    `found_item_ids` (kein eigenes Feld); eine Tafel aus einer Truhe zählt dafür nicht.
- **Spielstand Schema 34:** `meta_progression.known_rune_words` (`MetaProgressionState.known_rune_word_ids`),
  Migration 33 → 34 legt eine leere Liste an; Wörter, die schon im Stab stehen, entdeckt das Laden. Beide Resets
  leeren die Liste mit den Funden (`MetaProgressionReset._without_finds`).
- **Runen-Fenster** (nur Funktion, Optik in Etappe 15): eine Zeile je Wort des Stabs („Runenwort: Sperrfeuer
  (Stufe 1)“), ein Hinweis „Neues Runenwort entdeckt: …“ beim ersten Bilden, der Knopf „Runentafel lesen (N)“ (nur mit
  Tafel im Besitz) und darunter das Ergebnis. Texte in `RuneUiConfig` und `RuneTabletConfig`.
- **Tests:** `test_rune_word_discovery`, `test_rune_tablets` (fester Seed, 20.000 Truhen-Würfe, Archivar, kein
  Platz), `test_rune_tablet_config`, `test_save_rune_words` (Schema, Migration, Datei, Resets),
  `test_game_state_rune_words` (auch echter Sieg über den Archivar über `record_boss_result` und der Weg durch
  JSON und `SaveData.from_dict`), `test_rune_panel_words` (Knopf mindestens 44 Pixel hoch),
  `test_dungeon_world_rune_tablets` (Gold-Truhe in der echten Welt, Tafel in der Beute des Laufs; keine, wenn alle
  Wörter bekannt sind); Schema-Erwartungen in den älteren Save-Tests auf 34.
  `dungeon_world.gd` (956) und `boss_arena.gd` (959) unverändert.

**Bewusst anders als im PRD:**
- Kein eigener „Benutzen“-Befehl im Inventar: Gelesen wird die Tafel im Runen-Fenster (dort steht auch, was
  ein Wort ist). Ein allgemeines Benutzen von Items gibt es im Spiel noch nicht.
- Gold-Truhen haben nur dann eine Tafel, wenn beim Start des Laufs noch ein Wort unbekannt war; sonst wäre sie
  nutzlos. Der Archivar gibt seine Tafel trotzdem immer (PRD: „sicher“).
- „???“ mit Runenzahl in Regeln-Fenster und Enzyklopädie, eigener Entdeckungs-Effekt und Ton, Dev-Knöpfe sowie
  Tafel-Zeilen in den Infos von Truhen und Archivar folgen in Etappe 15.

**Von Claude Code entschieden (bitte prüfen):**
- Lesen wählt gleichverteilt unter allen unbekannten Wörtern (keine Gewichte, keine Rücksicht auf die Runen im
  Besitz).
- Bekannte Wörter gehen bei beiden Resets verloren wie die Funde der Enzyklopädie (dasselbe Wissen).
- Spielstände, die den Archivar schon besiegt haben, bekommen die Tafel beim nächsten Laden.
- Tafel: Stapel 20, Akzentfarbe Messing (in der Config, genutzt erst von der Optik in Etappe 15), Name „Runentafel“, kein Bild (farbiger Platzhalter `material-rune-tablet` in
  `item_icon_config.tres`, Bild in Etappe 15).
- Entdeckt wird in jedem Stab im Besitz, nicht nur im aktiven (das Verbessern-Fenster bearbeitet auch Stäbe im
  Lager).

**Erwartete Simulationswerte:** unverändert. Die Tafel hat keine Kampfwirkung und taucht in `LootSimulation`
nicht auf; die zwei bekannten roten Tests in `test_reference_builds.gd` bleiben rot.

**Prüfpunkte im Spiel:**
- Runen-Fenster eines Stabs mit Feuerball: Mehrfachprojektile in Platz 1, dann Schnellfeuer in Platz 2 → unter
  dem Satz „Neues Runenwort entdeckt: Sperrfeuer!“ und „Runenwort: Sperrfeuer (Stufe 1)“. Umgekehrte Reihenfolge:
  nichts.
- Dev-Fenster „Items geben“: „+10 Runentafel“ (der Knopf entsteht von selbst für jedes Material) → im
  Runen-Fenster Knopf „Runentafel lesen (10)“ → jeder Klick nennt ein neues Wort mit Runenfolge; nach zehn Klicks
  „Du kennst schon alle Runenwörter …“, die Tafel bleibt.
- Archivar zum ersten Mal besiegen (oder einen Spielstand mit Sieg laden) → Hinweis im Ergebnis, eine Tafel im
  Lager; ein zweiter Sieg gibt keine weitere.
- Dungeon mit Truhen: Gold-Truhen bringen gelegentlich (5 %) eine Runentafel.
- Boss-Kampf gegen den Hexer mit Querschläger (Abpraller → Mehrfachprojektile) und Fehlschüssen: Er heilt sich
  je verfehltem Geschoss nur einmal, nicht je Teil.

**Gesamtlauf:** `tools/check.ps1` (gdformat, gdlint, Tests): 11394 Tests; im Lauf waren außer den zwei bekannten roten
Tests in `test_reference_builds.gd` noch fünf Erwartungen an die Item-Liste rot (Zahl der Items, Platzhalter-Bild,
Dev-Knöpfe); danach angepasst und die betroffenen Dateien einzeln grün (`test_game_content`, `test_item_icon_config`,
`test_debug_item_giver`), ebenso die Nachtrags-Tests einzeln. Nicht als ein Lauf gemessen, sondern hergeleitet:
11398 Tests, davon 11396 grün und 2 rot (die bekannten), 4 riskant/ausstehend wie zuvor; gdformat und gdlint sauber.

**Für Etappe 15 offen:** Wortnamen und „Runentafel“ brauchen beim Verdecken ggf. `kept_names` (`InfoMask`); Bild der
Tafel; Tafel-Zeilen in den Infos der Gold-Truhen und des Archivars; der Hinweis im Runen-Fenster bleibt stehen, bis
ein neuer kommt; ohne Stab ist der Knopf „Runentafel lesen“ nicht zu sehen (er steht im Teil des Fensters, der einen
Stab zeigt); das Entdecken rechnet bei jeder Änderung des Besitzes alle Stäbe neu (bisher unauffällig).

### Etappe 15: Optik, Regeln-Fenster, Enzyklopädie, Dev-Werkzeuge (03.12.2026)

**Fertig:**
- **Runen-Fenster:** Die Wortzeilen, der Entdeckungs-Hinweis und der Knopf „Runentafel lesen“ stehen jetzt in einem eigenen
  Baustein `RuneWordBox` (`src/features/runes/rune_word_box.gd`; `RunePanel` war an der Grenze von 20 öffentlichen
  Funktionen, jetzt 455 Zeilen). Unter den Plätzen verbindet eine leuchtende Linie die Runen jedes Worts (Halo um die
  Plätze, Linie mit Schein), der Name steht in der Farbe des Worts darunter. Beim Entdecken: Ton
  (`SoundEvent.RUNE_WORD_DISCOVERED`), Puls der Linie und Funken (`CPUParticles2D`) am Hinweis und an den Plätzen des
  Worts; „Animationen reduzieren“ schaltet die Funken ab und verkürzt den Puls. Der Hinweis verschwindet nach 8 s.
  „Runentafel lesen“ steht auch ohne Stab da, in Messing (Akzent der Tafel) und mit dem Bild der Tafel.
- **Raster:** `RuneWordPips` verbindet die Punkte eines Worts am Stab in seiner Farbe (`SocketPips.draw_at` mit
  `link_colors`, `ItemGridBoard` 997 Zeilen).
- **Seite „Runenwörter“** (`InfoSection.Category.RUNE_WORDS` = 39, hinten angehängt) im Regeln-Fenster und in der
  Enzyklopädie (Kapitel der Runen: `[34, 38, 39, 36]`): `RuneWordInfoBuilder` mit Texten aus `RuneWordInfoConfig`
  (`RuneWordCatalog.info`): Regeln, Entdecken (Tafel, 5 %, Archivar aus den Configs), je Wort ein Abschnitt; bekannte
  mit Beschreibung, Runenfolge, Tags und Stufe 1–4, unbekannte als „???“ mit der Zahl der Runen (F4). Die bekannten
  Wörter kommen über `DungeonInfoSource` (`GameState.get_known_rune_word_ids()`). Begriffe „Runenwort“ und
  „Runentafel“ mit „i“.
- **Enzyklopädie:** Name der Tafel sowie Name und Runen jedes bekannten Worts bleiben beim Verdecken lesbar
  (`kept_names`); ein Name, der in einem längeren verdeckten Namen steckt, bleibt verdeckt.
- **Infos:** Gold-Truhen nennen die Tafel (5 %, nur solange ein Wort unbekannt ist), das „i“ des Archivars einen
  Abschnitt „Runentafel“ (erster Sieg) in Messing.
- **Kugelblitz:** Die Explosionen tragen Umkreis und Mitte (`SpellImpact.blast_radius_px`, `blast_center`); im
  Dungeon als eigene Marken (`RuneWordHits.ball_lightning_marks`, `ChainLightningStartSpell.get_last_strike_impacts`),
  im Boss-Kampf an den Getroffenen. `ChainLightningFx` zeichnet je Explosion eine wachsende Blitzkugel (Schein, Ring,
  sieben Arme, 340 ms, höchstens 12 zugleich; Config-Gruppe „Kugelblitz“ in `ChainLightningLook`) statt eines Blitzes
  von oben.
- **Bild der Runentafel** `assets/items/rune_tablet.png` (24×24, `tools/material_art/rune_tablet_icon.py`), in
  `docs/sprites.md` und `docs/asset-lizenzen.md`.
- **Dev:** im Fenster „Items geben“ „[Runenwort] Alle aufdecken“ und „[Runenwort] Alle vergessen“
  (`GameState.set_debug_known_rune_words`); das Aufdecken meldet die neuen Wörter wie ein echtes Entdecken.
- `ColorContrast` (`src/domain/color_contrast.gd`): WCAG-Kontrast und Aufhellen bis 4,5 : 1.
- Neue Tests: `test_rune_word_info_builder` (11), `test_color_contrast` (3), `test_rune_word_pips` (3),
  `test_ball_lightning_blasts` (4); erweitert `test_rune_panel_words`, `test_debug_item_giver`, `test_item_icon_config`.

**Bewusst anders als im PRD:**
- 6.4 „Im Kampf hat jede Zusatzregel ein sichtbares Merkmal“: Ein eigenes neues Merkmal bekommt nur Kugelblitz. Durch
  ihre Wirkung selbst zu sehen sind Sperrfeuer (mehr Geschosse), Sonnenrad (Spirale), Querschläger (Teilung),
  Jägerinstinkt (Zielwechsel) und Weltenherz (wachsende Fläche). **Ohne eigenes Merkmal:** Wintergrab (Kälte nur über
  die üblichen Kälte-Anzeigen), Gewitterzelle (der Sprung nutzt den gewöhnlichen Blitz), Herzfeuer (kein Zeichen für
  den Bonus oder die Lebenskosten) und Mahlstrom (keine Markierung der inneren Hälfte). Das wäre eine eigene Etappe.
- Wortfarben werden für Text aufgehellt (`ColorContrast.readable`), weil Sperrfeuer (4,34), Mahlstrom (4,03) und
  Herzfeuer (3,58) auf dem Fenster unter 4,5 : 1 liegen. Linien und Punkte nutzen die Originalfarbe.
- Der Name der Runentafel bleibt in der Enzyklopädie immer lesbar (sie ist eine Regel, kein Fund).
- Die Wortzeilen stehen unter dem Inhalt des Stabs (eigener Baustein), nicht zwischen den Plätzen.

**Von Claude Code entschieden:**
- Hinweis sichtbar 8 s (`RuneUiConfig.word_note_visible_s`); Puls 1,4 s; 36 Funken, 0,9 s.
- Akzentfarbe der Seite helles Runenblau `Color(0.7, 0.76, 1)` (anders als das Türkis der Auslöser und das Messing der
  Tafel); Begriff „Runentafel“ in Messing.
- Ton des Entdeckens: vorhandene `archivist/rune_lit.wav` (selbst erzeugt), höher gestimmt (Tonhöhe 1,2, −4 dB,
  höchstens alle 400 ms). Eigener Ton später nur in `audio_config.tres`.
- In der Enzyklopädie bleiben auch die Namen der Runen eines bekannten Worts lesbar.
- Dev-Knopf „Alle vergessen“ zusätzlich zu „Alle aufdecken“, damit sich das Entdecken mehrfach prüfen lässt.

**Simulationswerte:** unverändert. `measure_ladder.gd -- 100 0` am 05.12. **Zeile für Zeile gleich** der
Vorher-Messung aus Etappe 0 (Kein Gear 100/100, Normales Gear 177/186, Viel gegrindet 218/229, Mittleres Gear 384/467,
Deathknight-Gear 558/678, Endgear 850/1378). `balancing_ladder.tres` nicht angefasst; nur Optik, Texte und Dev.

**Bildschirmfotos (selbst angesehen):**
`C:/Users/gathe/AppData/Local/Temp/claude/s/089404678718/scratchpad/rune_panel.png` (Runen-Fenster mit Sperrfeuer:
Linie, Name, Hinweis, Tafel-Knopf), `…/rune_panel3.png` (dasselbe während der Funken, nur über dem Text und den
Plätzen des Worts), `…/rune_words_page.png` (Seite „Runenwörter“ mit drei bekannten und sieben unbekannten Wörtern),
`…/tablet_big2.png` (Bild der Tafel vergrößert), `…/ball_lightning.png` (Hilfsszene: `ChainLightningFx` mit den Marken
aus `RuneWordHits.ball_lightning_marks`, Zeit angehalten nach 80 ms: an beiden Zweig-Enden eine Blitzkugel mit
Schein, Ring und Armen, deutlich anders als die Glieder des Blitzes; keine Fehler in der Ausgabe). **Nicht auf dem
Bildschirm gesehen** (nur Tests): Kugelblitz in einem echten Lauf und Boss-Kampf, verbundene Punkte im Raster, Puls bei
„Animationen reduzieren“.

**Prüfpunkte im Spiel:**
1. Runen-Fenster eines Feuerball-Stabs: Mehrfachprojektile in Platz 1, Schnellfeuer in Platz 2 → Ton, Funken, Linie
   zwischen den Plätzen, „Runenwort: Sperrfeuer (Stufe 1)“ in Orange; der Hinweis verschwindet nach 8 s.
2. Inventar: Am Stab sind die zwei Punkte des Worts in Orange verbunden.
3. Dev „Items geben“: „[Runenwort] Alle vergessen“, dann „+10 Runentafel“ → Runen-Fenster ohne Stab: Knopf
   „Runentafel lesen (10)“ mit Bild; Klick nennt ein Wort, die Seite „Runenwörter“ (Esc → Dungeon-Regeln) zeigt es mit
   Runenfolge und Stufen, die übrigen als „???“.
4. „[Runenwort] Alle aufdecken“ → alle zehn Wörter auf der Seite und in der Enzyklopädie (Kapitel der Runen) lesbar.
5. Infos einer Gold-Truhe und „i“ des Archivars: Zeile bzw. Abschnitt „Runentafel“.
6. Kettenblitz mit Kugelblitz-Wort im Dungeon und im Boss-Kampf: Am Ende jedes Zweigs eine wachsende Blitzkugel.
7. Ton des Entdeckens: passt rune_lit (höher) oder braucht es einen eigenen?

**Akzeptanzkriterien (Ende des PRD):**
- [x] 1. Vier neue Zauber mit eigenem Verhalten in Lauf und Boss-Kampf – per Test (`test_dungeon_world_ember_beam`,
  `test_dungeon_world_ember_spirits`, `test_dungeon_world_rune_mine`, `test_dungeon_hit_applier_frost_lance`,
  `test_ember_beam_arena_spell`, `test_ember_spirits_arena_spell`, `test_boss_arena_conditions_frost_lance` u. a.,
  Etappen 1–5). **Daniels Blick** auf „sichtbar anders“.
- [x] 2. Jeder Zauber mindestens acht passende Unterstützungs-Runen (Feuerball 17, Kettenblitz 11, Pulsschlag 14,
  Frostlanze 17, Glutstrahl 10, Glutgeister 10, Runenmine 15; Etappe 8).
- [x] 3. Gebundener Zauber nur über Auslöser und Sperrzeit – per Test (`test_dungeon_triggers`, `test_arena_triggers`,
  `test_dungeon_bound_spell`, `test_arena_bound_spell`, Etappen 10–11).
- [x] 4. Wort nur in richtiger Reihenfolge und Nachbarschaft, Entdecken beim ersten Bilden – per Test
  (`test_rune_words`, `test_rune_word_discovery`, `test_game_state_rune_words`, Etappen 13–14).
- [x] 5. Sechs Berufungen wählbar, je zwei Kernregeln, eine erreichbar – per Test (`test_vocation_catalog`,
  `test_vocation_node_effects_zauber2`, `test_game_state_vocations`, Etappe 6).
- [x] 6. Alte Spielstände ohne Verlust, Baum zurückgesetzt, Relikte bleiben – per Test (`test_save_wider_passive_tree`,
  `test_save_migration`, `test_save_rune_words`; Zurücksetzen Etappe 7, Schema 34).
- [ ] 7. Bildzeit höchstens 10 % schlechter – **teilweise gemessen**: Etappe 5 (Frostlanze −4 %, Glutstrahl +5 %,
  Glutgeister +2 %, Runenmine +3 %); Kettenblitz, Pulsschlag, Auslöser-Effekte (nur grob, Etappe 11) und die
  Kugelblitz-Kugeln dieser Etappe **nicht gemessen** (höchstens 12 Kugeln, je ein Kreis, ein Ring, sieben Linien).
- [x] 8. Stärke unverändert (siehe Simulationswerte); `dungeon_world.gd` 956 und `boss_arena.gd` 959 Zeilen, gleich
  wie beim Commit von Etappe 0 (5616b5fa).
- [x] 9. Alles Neue im Regeln-Fenster und in der Enzyklopädie mit Akzentfarbe (Zauber, Runen, Auslöser, Berufungen bis
  Etappe 14, Runenwörter und Tafel jetzt); Einschränkung siehe „Bewusst anders“ (Kampf-Merkmale je Wort).

**Gesamtlauf:** `tools/check.ps1` (gdformat, gdlint sauber): 11429 Tests, 11418 grün, 7 rot, 4 riskant/ausstehend.
Rot außer den zwei bekannten in `test_reference_builds.gd` waren fünf Erwartungen, die die neue Seite und Texte
betreffen: Zahl der Seiten (`test_dungeon_info_pages`), Gold-Truhe mit Tafel-Zeile (`test_dungeon_info_chests`),
Ton-Liste (`test_audio_config`), „???“ und „Runenmeisters“ im neuen Begriff (`test_element_info_builder`,
`test_rune_info_block_a`; der Begriff und die Regel-Zeile nennen jetzt „Wortgewalt (Berufung Runenmeister)“ und
„ohne Namen“). Danach angepasst und diese fünf Dateien sowie `test_rune_word_info_builder` und
`test_rune_panel_words` einzeln grün. Nicht als ein Lauf gemessen, sondern hergeleitet: 11429 Tests, 11427 grün,
2 rot (die bekannten), 4 riskant/ausstehend.


## Talentbäume der neuen Zauber (PRD_Talentbaeume_Zauber, Build-Vielfalt Teil 6, ab 03.12.2026)

### Etappe 0: Feuerball-Baum, Zählung, Talente-Screen, Dopplungs-Prüfung (03.12.2026)

**Stand:** nur gelesen, kein Code geändert. Voller `tools/check.ps1` mit dem Endstand von PRD 5 vorab: 11429 Tests,
11423 grün, 2 rot (die bekannten in `test_reference_builds.gd`), 4 riskant/ausstehend; gdformat und gdlint sauber.

**Feuerball-Baum und Pool:** `MasteryPoolConfig.trees` ist schon eine Liste, `get_tree`/`find_node` suchen über
alle Bäume, `AbilityMasteryTreeDef` ist generisch (neuer Baum = neue .tres). Acht Ränge 200 bis 15.000 Kills,
Optionen mit `required_node_ids` im Rang davor (Rückstoß verlangt Windfeuer), Rang 7 Meisterkarte mit einer Option
(gilt als gewählt). `find_node` liefert den ersten Treffer: Knoten-IDs müssen im ganzen Pool einmalig sein (bisher
nur je Baum geprüft, Etappe 1).

**Zählung:** Jeder Treffer trägt `AbilityHit.source_ability_id`, der Gegner merkt sich die Quelle des tödlichen
Treffers (`DungeonHitApplier`), `DungeonRun.record_deaths` zählt je Quelle, `GameState.record_combat_totals` bucht
über `MasteryCalc.add_kills` auch für Zauber ohne Baum (Annahme A5 ist also seit PRD 2 erfüllt; ein späterer Baum
hat ihre Geschichte). Brand-Takte tragen die Quelle des Brandes (`EnemyHorde._create_burn_hit`), Zersplittern,
Aufprall, Funkenkette und Folgetreffer übernehmen die Quelle des auslösenden Treffers. Der gebundene Zauber hat seine
eigene Quelle (`BoundSpell.get_source_id`). Eigene Quellen ohne Baum: `reverb`, `death_spark`, `storm_cell`,
Relikte (Aschefelder, Vulkanherz); ihre Kills zählen für keinen Zauber. Im Boss-Kampf bucht `BossRunBooking` alle
besiegten Ziele auf den Start-Zauber; die Arena merkt sich nicht, wessen Treffer getötet hat.

**Wirkung:** `GameState.get_mastery_effects` gibt für den Start-Zauber Runen, Schlüsselknoten, Talente; für jeden
anderen Zauber nur die Talente. Der gebundene Zauber bekam bisher keine Talente (`DungeonBoundCaster` nur
`BoundSpell.effects`), Etappe 1. Die Ruhige Hand gilt nur am Haupt-Feuerball.

**Talente-Screen:** zeigt die Liste der Bäume links schon, sobald es mehr als einen gibt (`_ability_list`), aber
alle Bäume, nicht nur die mit besessener Fertigkeits-Rune; Dev-Knöpfe (+Kills, Zurücksetzen, alle Ränge) je
gewähltem Baum. Ergebnis-Bildschirm: nur ein `MasteryRunReport` (Start-Zauber). Regeln-Seite `TALENTS` baut je
Baum einen Abschnitt (`DungeonInfoBuilder`).

**Dopplungs-Prüfung (Abschnitte 5 und 6 gegen Runen, Runenwörter, Verderbnis-Boni, Kunstwerke, Karten,
Schlüsselknoten, Meisterschaften, Berufungen, Stabeigenschaften, Feuerball-Talente, Relikte):** Die meisten Treffer
sind dieselbe Idee auf einem anderen Zauber (z. B. Brandung nutzt bewusst den Aufprall des Feuerballs) und bleiben.
Echte Dopplungen und was ich daraus mache (umgesetzt in Etappe 3 bis 6). **Die Etappen 3 bis 6 nehmen die vier
geänderten Talente (Überlast, Kernhitze, Implosion, Schwerpunkt) aus dieser Tabelle, nicht aus dem PRD.** Die
Ersatz-Talente sind Vorschläge, die vor Etappe 3/5 noch einmal gegen alle Inhalte und gegen die Formen des eigenen
Baums zu prüfen sind. Zeilen mit „(*)“ beruhen nur auf der Suche eines Hilfs-Agenten, die Werte habe ich nicht selbst
gelesen:

| Talent | Dopplung mit | Entscheidung |
|---|---|---|
| Überlast (K, Rang 6) | Verderbnis-Bonus Erstschlag (+% gegen volles Leben) | **ersetzt:** „+20 % Schaden, solange ein Wurf höchstens zwei Gegner trifft“ (Gegenstück zu Gedränge) |
| Kernhitze (P, Rang 2) | Meisterschaft Brennpunkt (+15 % innere Hälfte), Runenwort Mahlstrom | **ersetzt:** „Brand aus der inneren Hälfte ist 50 % stärker“ (Weg Kern bleibt) |
| Implosion (P, Form) | Rune Strudel (Zug zur Mitte), Brennpunkt/Mahlstrom (innen mehr) | **angepasst:** läuft von außen nach innen, zieht 50 px zur Mitte (mit Strudel gilt der stärkere Zug, keine Summe), danach ein Mittelschlag (40 % des Radius) mit 50 % Schaden; kein Innen-Zuschlag |
| Schwerpunkt (P, Rang 5) | Meisterschaft Gedränge (+3 % je Gegner über dem dritten) | **ersetzt:** „Der Mittelschlag der Implosion hat 25 Punkte mehr Krit-Chance“ |
| Dornenschlag (P, Rang 3) | Schmerz-Auslöser mit gebundenem Pulsschlag (*) | **bleibt:** Der Pulsschlag kann nicht zugleich Haupt- und gebundener Zauber sein (RUNE_BOUND_SAME_SPELL); der Dornenschlag-Puls zählt nicht als Wurf und löst nichts aus |
| Zwillingspuls (P, Form) | Schlüsselknoten Zauberecho (Wurf zweimal, +80 % Abklingzeit) | **bleibt:** Form ohne Abklingzeit-Preis, dafür je Puls 60 %; mit Zauberecho vier Pulse, erlaubt |
| Rollende Glut (P, Rang 5) | Rune Verweilen (brennender Boden), Glutsamen | **bleibt** (Spur statt Fläche am Ort); Zusammenspiel mit Verweilen in Etappe 6 festlegen |
| Erdung (K, Rang 2) | Rune Überspannung (Gegenrichtung) (*) | **bleibt;** beide Faktoren multiplizieren sich |
| Restladung (K, Rang 6) | Runen ohne Krit (Kalte Präzision) (*) | **bleibt;** in Etappe 4 prüfen, ob es dann zu stark ist |
| Kettenreaktion (K, Rang 6) | Runenwort Gewitterzelle (*) | **bleibt;** ein Kill gibt höchstens eins von beiden (Etappe 4) |

Teilweise ähnlich, bleibt unverändert: Leitfähig, Statik (Sturmschritt zählt Tempo, nicht Strecke), Rückschlag
(Bumerang), Nachzucken (Widerhall braucht Krit, Nachzucken nicht; löst selbst nichts aus), Entladung, Donnerkeil
(Arena-Wiederholung des Kettenblitzes; Talente gibt es dort nicht), Gewitterwand, Hammerschlag, Breite Front,
Weltendonner (Kugelblitz zündet am Kettenende), Auge des Sturms (gemeinsame Regel „im Stand“ nutzen), Sturmlauf,
Weiter Atem, Schubwelle, Taktgefühl, Dreiklang, Nachdruck, Glutstau, Zähes Feuer, Schwarzes Loch, Lawine, Standhaft,
Letzter Schlag (mit „Am Abgrund“ immer aktiv, beim Wert beachten). Ohne Überschneidung: Hochspannung, Weitsprung,
Wanderfunke, Dauerläufer, Endlosfunke, Sturmwand, Glutdruck, Randglut, Feuerwalze, Vielklang.

**Für spätere Etappen:**
- Meisterkarten der neuen Bäume: `AbilityUpgradeOption._scope_of` kennt keinen Scope für Kettenblitz/Pulsschlag;
  `START_SPELL` gälte für jeden Start-Zauber. Die Karten brauchen einen Scope je Zauber (Etappe 4).
- Je Baum eine eigene Talent-Sammlung im Tally (heute nur `fireball_talents`).
- Ergebnis-Bildschirm: Bericht je Zauber mit Kills (Etappe 2/7); heute nur der Start-Zauber.

### Etappe 1: Kill-Zählung je Zauber, mehrere Bäume, Talente auf Start- und Zweitzauber (03.12.2026)

**Fertig:**
- `MasteryPoolConfig.validate`: jeder Baum gehört einem Zauber (`DungeonAbility.START_SPELL_SOURCES`), Knoten-IDs
  sind im ganzen Pool einmalig.
- `GameState.get_talent_effects(ability_id)`: nur die Talente eines Baums (auch `get_mastery_effects` nutzt sie).
- Der gebundene Zauber bekommt im Dungeon nach Schlüsselknoten und Berufung die Talente seines eigenen Baums
  (`DungeonBoundCaster.create_for`, `DungeonSpellcaster`); `BoundSpell` (auch für die Arena) bleibt ohne Talente.
- Texte: Seite „Zweitzauber und Auslöser“ und Begriff „Bindungsplatz“ nennen die Talente im Dungeon.
- Tests: `test_mastery_pool_trees` (Pool mit zwei Bäumen, IDs, Zauber; eigene Datei, weil `test_mastery_configs` an
  der Grenze von 20 öffentlichen Funktionen steht), `test_mastery_spell_trees` (Kills je Zauber
  schalten nur den eigenen Baum frei, Wahl und Bericht je Baum, Knoten aller Bäume für die Meisterkarten),
  `test_dungeon_spell_trees` (Brand-Kill beim entzündenden Pulsschlag, Kill des gebundenen Kettenblitzes bei ihm,
  gebundener Feuerball mit Glutkraft-Schaden und Rückstoß, Arena ohne Talente). Rot vorher: Pool-Prüfungen und die
  Talente des gebundenen Feuerballs. Sofort grün (die Zählung gab es seit PRD 2): Brand-Kill, Kill des gebundenen
  Zaubers, Kills und Bericht je Baum.

**Bewusst anders als im PRD:**
- Boss-Kills: alle besiegten Ziele zählen weiter für den Start-Zauber, auch wenn der gebundene Zauber den letzten
  Treffer setzt. Die Arena merkt sich die Quelle des tödlichen Treffers nicht, und `boss_arena.gd` darf nicht
  wachsen; es geht um wenige Kills je Kampf (ein Boss, beim Seelenhirten ein paar Ziele).
- Keine Bäume für Kettenblitz und Pulsschlag in dieser Etappe: Ein gültiger Baum braucht Knoten mit Bild und
  Wirkung (Etappe 3/4). Mehrere Bäume sind mit Test-Bäumen geprüft.

**Von Claude Code entschieden:**
- Reihenfolge am gebundenen Zauber: Schlüsselknoten und Berufung, dann Talente (wie beim Start-Zauber Runen,
  Schlüsselknoten, Talente). Die 60 % des ausgelösten Wurfs gelten danach.
- Die Ruhige Hand bleibt beim Haupt-Feuerball: Sie lädt im Rhythmus der eigenen Würfe, der gebundene Feuerball wirft
  nur auf Auslöser (die eigenen Geschosse des gebundenen Zaubers schalten sie wie bisher ab, `end_steady_hand`).
  Die übrigen Feuerball-Talente gehen über dieselben Werte (`EffectiveAbilityStats.talents`) mit; geprüft sind
  Glutkraft und Rückstoß, die Formen des vierten Rangs nicht eigens.
- Der Hinweis „Wirkt nicht mit …: nur mit … im Stab“ im Talente-Screen entfällt, wenn der Zauber des Baums als
  gebundener Zauber mit Auslöser im Stab steckt (`TalentElementHint.describe_other_start_spell`, Nachtrag).
- Kills der Quellen `reverb`, `death_spark`, `storm_cell` und der Relikte zählen für keinen Zauber; ihre Quellen
  bleiben, weil Auslöser und Kunstwerke danach unterscheiden.

**Simulationswerte:** unverändert (die Simulation hat keinen gebundenen Zauber; Talente des Feuerballs wie bisher).

**Prüfpunkte im Spiel:**
1. Boss-Stab mit Pulsschlag als Hauptzauber, Feuerball im Bindungsplatz, Krit-Auslöser. Im Talente-Screen (Dev
   „+Kills“) beim Feuerball Windfeuer und Rückstoß wählen. Im Dungeon: Ausgelöste Feuerbälle stoßen Gegner zurück.
2. Talente-Screen, Feuerball, mit dem Stab aus Punkt 1: kein Hinweis „Wirkt nicht mit Pulsschlag“ mehr; nimmt man
   die Auslöser-Rune heraus, ist er wieder da.
3. Esc → Dungeon-Regeln → „Zweitzauber und Auslöser“: Der Satz zu Schlüsselknoten und Berufung nennt die Talente im
   Dungeon; ebenso das „i“ des Begriffs „Bindungsplatz“.
4. Sonst nichts Sichtbares: Kills je Zauber werden wie bisher gezählt, die Talente-Liste je Zauber kommt in Etappe 2.

**Gesamtlauf:** `tools/check.ps1` (gdformat, gdlint sauber): 11441 Tests, 11435 grün, 2 rot (die bekannten in
`test_reference_builds.gd`), 4 riskant/ausstehend. `dungeon_world.gd` und `boss_arena.gd` unverändert.
Nachtrag (Hinweis im Talente-Screen, ein Test in `test_talents_selection`) nur mit den betroffenen Testdateien
geprüft (`test_talents_selection`, `test_dungeon_world_talents`, `test_upgrade_roller_start_spell` grün), kein
voller Lauf.

### Etappe 2: Talente-Screen mit Leiste je Zauber (03.12.2026)

**Fertig:**
- Links im Talente-Screen steht immer die Zauber-Leiste (Überschrift „Zauber“), ein Eintrag je Fertigkeits-Rune in
  der Reihenfolge des Runen-Katalogs (Feuerball, Kettenblitz, Pulsschlag, Frostlanze, Glutstrahl, Glutgeister,
  Runenmine). Ein Eintrag zeigt Name, Kills und den nächsten Rang („Rang 4 ab 3.500“, „Alle Ränge frei“, ohne Baum
  „Talente folgen“), links einen Streifen in der Akzentfarbe der Fertigkeits-Rune (gewählt doppelt so breit),
  mindestens 60 px hoch, Texte brechen um. Neue Klassen `TalentSpellEntry` (Domain: welche Zauber, bekannt, Baum,
  nächster Rang) und `TalentSpellButton` (Eintrag); Texte und Maße in `MasteryUiConfig` (Gruppe „Zauber-Leiste“,
  mit `validate()`).
- Unbekannte Zauber: gesperrter Eintrag mit Schloss, „???“ und „Rune noch nicht gefunden“, grauer Streifen statt der
  Akzentfarbe, Tooltip ohne Namen.
- Ein Zauber ohne Baum (heute alle außer dem Feuerball): Überschrift „Kettenblitz-Talente“, Kills im Infokasten und
  „Die Talente für Kettenblitz folgen. Deine Kills zählen schon jetzt für seinen Baum.“; Baum, Balken, Umskill-Regel
  und Bestätigen sind ausgeblendet, der Infokasten bleibt an seinem Platz. Dev „+200 Kills“ und „zurücksetzen“ gehen
  auch dort (für die Prüfung der Bäume in Etappe 3 bis 6).
- Der Infokasten hat einen Rahmen in der Akzentfarbe des gezeigten Zaubers (Regel 14; beim Feuerball orange statt
  bisher braun).
- Die Leiste wird bei jedem `refresh()` neu beschriftet (neue Kills, gefundene Runen).
- Tests: `test_talent_spell_entry` (8, Domain), `test_talents_spell_list` (11, Screen). Rot vorher (Klassen fehlten).
  `test_talents_screen`: „eine einzige Liste braucht keine Leiste“ ersetzt durch „die Leiste zeigt jeden Zauber“.

**Bewusst anders als im PRD:**
- „Besitzt“ heißt: hatte die Rune schon einmal (in `found_item_ids` oder in einem Stab als Fertigkeit oder gebunden),
  dazu die Start-Rune jedes Spielstands und jeder Zauber mit Kills. Wer eine Rune wieder abgibt, behält den Eintrag,
  weil Kills und Talente bleiben. `FoundItems.get_hidden_rune_names` taugt nicht, weil es Runen ohne Quelle (Runenmine
  beim Händler) nie verdeckt.
- Verdeckte Einträge nennen ihre Quelle nicht: Die Quellen-Texte der Runen (`skill_rune_source_format`) enthalten den
  Namen und würden „???“ verraten.
- Der Ergebnis-Bildschirm zeigt weiter nur den Bericht des Start-Zaubers; den Hinweis „neuer Rang“ je Zauber
  (PRD 8, letzter Punkt) lasse ich für Etappe 7, wie die übrige Optik der Bäume (Hintergrund, Zeichen, Vorschau).

**Von Claude Code entschieden:**
- Platz: Die Leiste ist 170 px breit, der Infokasten 300 statt 380 px, Abstände 12/16 statt 24 (`talents_screen.tscn`).
  Mit der alten Breite ragte die Seite bei 130 % UI-Größe links und rechts aus dem Fenster (Navigation abgeschnitten).
  Der Baum selbst (`glyph_min_size` 960) ist unverändert.
- Beim Öffnen ist der erste bekannte Zauber mit Baum gewählt (Feuerball), nicht der Zauber im Stab: So bleibt der
  Screen wie bisher, solange nur der Feuerball einen Baum hat.
- Verdeckte Zauber stehen an ihrem festen Platz in der Leiste (nicht ans Ende sortiert), damit sich die Reihenfolge
  beim Finden nicht verschiebt.
- Ein Klick auf den schon gezeigten Zauber verwirft eine unbestätigte Auswahl nicht (Nachtrag, Test).

**Für spätere Etappen:** Die Farben der Glyphe (`chosen_color`, Linien) sind feste Feuerfarben in `MasteryUiConfig`;
ein Kettenblitz-Baum sähe bis Etappe 7 orange aus. Die Tests für „Zauber ohne Baum“ nutzen die Runenmine (Baum erst in
Etappe 12).

**Simulationswerte:** unverändert (nur Oberfläche).

**Bilder** (`tools/screenshot.gd` mit einer danach gelöschten Hilfsszene: Hauptszene, Feuerball 2.500, Kettenblitz
1.234, Pulsschlag 87 Kills, Frostlanze-Rune im Lager; selbst angesehen), Ordner
`C:\Users\gathe\AppData\Local\Temp\theendboss_screenshots\talente_e2\`: `fb_1920x1080.png`, `fb_1280x720.png`,
`fb_1920x1080_130.png` (UI 130 %, passt jetzt wieder ohne Abschneiden), `respec_1920x1080_130.png` (130 %, Talent
gewählt, Umwählen kostet 1 Gold: die Kostenzeile neben dem Knopf bricht im schmaleren Infokasten auf vier Zeilen um,
lesbar, aber eng), `chain_1280x720.png` (Kettenblitz ohne Baum;
noch mit 180 px Leiste), `before_1920x1080_130.png` (vorher, ohne Leiste).

**Prüfpunkte im Spiel:**
1. Talente öffnen: Links die Leiste „Zauber“ mit sieben Einträgen. Feuerball gewählt (breiter oranger Streifen),
   darunter Kills und „Rang n ab …“; der Infokasten rechts hat einen orangen Rahmen.
2. Zauber, deren Rune du nie hattest: Schloss, „???“, nicht anklickbar, Tooltip ohne Namen. Runenmine erst nach dem
   Kauf beim Händler sichtbar.
3. Kettenblitz/Pulsschlag (Rune vorhanden) anklicken: „Kettenblitz-Talente“, Kills, „Die Talente für … folgen“, kein
   Baum; Infokasten bleibt an derselben Stelle, Rahmen gelb bzw. rot. Debug-Werkzeuge → „+200 Kills“ zählt beim
   gewählten Zauber hoch, Leiste und Kasten zeigen es sofort.
4. Einstellungen → UI-Größe 130 %: Navigation, Leiste, Baum und Infokasten passen nebeneinander.
5. Zurück zum Feuerball: Baum, Bestätigen und Umskillen wie bisher.

**Gesamtlauf:** `tools/check.ps1` (gdformat, gdlint sauber): 11461 Tests, 11455 grün, 2 rot (die bekannten in
`test_reference_builds.gd`), 4 riskant/ausstehend. `dungeon_world.gd` und `boss_arena.gd` unverändert.

### Etappe 3: Kettenblitz Ränge 1 bis 3 (03.12.2026)

**Fertig:**
- Baum `chain_lightning_mastery.tres` (im Pool nach dem Feuerball) mit drei Rängen und den Schwellen des Feuerballs
  (200 / 1.000 / 2.000 Kills): Rang 1 Hochspannung (+10 % Schaden, `DamageBonusEffect`), Weitsprung (+25 %
  Sprungradius); Rang 2 Leitfähig, Erdung (+25 % erster Einschlag, Sprünge −10 %), Statik (eckig; je 100 px +4 %,
  höchstens +20 %); Rang 3 Rückschlag (nach Leitfähig, 50 %), Nachzucken (nach Erdung, 1 s, 20 %), Entladung (nach
  Statik). Eigene Glyphe `chain_lightning_glyph_layout.tres` mit 2/3/3 Plätzen, den Plätzen der Ränge 4 bis 8 als
  leere Kreise und dem Glut-Hintergrund in Blau/Gelb.
- Eigene Talent-Sammlung je Baum: `ChainLightningTalents` (`AbilityEffectTally.chain_talents`,
  `EffectiveAbilityStats.chain_talents`, geht in `with_damage_factor` und damit in jeder Abwandlung mit). Sieben
  neue Effekte in `src/config/mastery/effects/` (`ChainJumpRadiusEffect`, `ConductiveEffect`, `GroundingEffect`,
  `StaticChargeEffect`, `ReturnStrikeEffect`, `TwitchEffect`, `DischargeEffect`); ihre Texte in einer eigenen
  Resource `ChainLightningTalentTexts` an `UpgradeStrengthTexts.chain_lightning_talents` (der Katalog stand bei
  951/1000 Zeilen).
- Kette: `ChainShape.with_talents` gibt die Talente und die geschockten Ziele eines Wurfs in den Weg
  (`get_jump_radius` für Sprünge und Gabeln, `get_jump_factor_onto` je Ziel, Erdung im Faktor des ersten Treffers
  und des Sprungs). Im Boss-Kampf ist `talents` leer, dort ändert sich nichts.
- `TargetCandidate.is_shocked` (aus `EnemyHorde.get_targets`), `StartSpell.note_figure_position` (einmal je
  Bild vom `DungeonSpellcaster` und vom `DungeonBoundCaster`), `ChainLightningPath.add_return_strike` und
  `force_first_crit`, `ChainTwitches` (wartende Takte, über `advance_ground` ausgegeben, auch beim gebundenen
  Kettenblitz).
- Tests: `test_chain_lightning_talents` (11, je Talent einer aus den Feldern der Effekte und der echten Config
  nachgerechnet, dazu Erdung mit Überspannung, Talente in `with_damage_factor`, Schock in den Zielen der Horde),
  `test_chain_lightning_tree` (6, Baum, Schwellen, Voraussetzungen, Startwerte des PRD, Power-Faktoren 1, Texte),
  `test_dungeon_spell_trees` (+1: der gebundene Kettenblitz bekommt Hochspannung, Erdung und zuckt nach),
  `test_dungeon_info_talents` (die Seite Talente hat jetzt drei Abschnitte). Die Tests standen vor dem Code; einen
  eigenen roten Lauf habe ich nicht gemacht (die Klassen fehlten).

**Bewusst anders als im PRD:**
- Leitfähig: „Geschockt“ heißt geschockt **vor** dem Wurf. Der Schock eines Treffers wirkt erst nach dessen Schaden
  (PRD Elemente 6.4), also schockt der erste Wurf die Gruppe, ab dem zweiten verlieren Sprünge in einer stehenden
  Gruppe praktisch keinen Schaden. Ist der normale Sprung stärker (Überspannung), gilt er.
- Nachzucken ist ein Takt (`AbilityHit.is_burn` und `is_minor_tick`): Elementfaktor ja, aber kein Schock, kein
  Krit, zählt nicht als Treffer für Auslöser je Treffer (Widerhall, Donnerschlag, Krit-Auslöser, Meisterschaften,
  Stapel der Kunstwerke), gesammelte Schadenszahl, keine Zuschläge der Berufung (wie Feuerpfützen). „Löst nichts aus“
  (Etappe 0) gilt also für Treffer, nicht für Kills: Ein Kill durch Zucken ist ein Kettenblitz-Kill und kann wie
  jeder andere den Tod-Auslöser, den Todesfunken, die Gewitterzelle und den Glutsprung zünden; wie ein Brand-Takt
  kann es den Aschenwirbel starten (Nachtrag).

**Von Claude Code entschieden:**
- Rückschlag: einmal je Wurf, nur am Ende der Hauptkette (nicht je Gabel), nur wenn sie mindestens einmal gesprungen
  ist; 50 % des ersten Einschlags vor Krit (mit Statik und Erdung), mit eigenem Krit-Wurf. Der Kugelblitz zündet
  weiter am echten Kettenende (vor dem Rückschlag berechnet), die Optik zieht den Blitz sichtbar zurück.
- Nachzucken: je Treffer der Kette (auch der Rückschlag zuckt), 20 % des Treffers **nach** Krit, nicht noch einmal.
  Lebt der Gegner nach 1 s nicht mehr, entfällt es. Kugelblitz-Explosionen zucken nicht.
- Statik: Es zählt die Strecke seit dem letzten Wurf, der ein Ziel fand (in vollen Stufen, wie Weitschuss); ein Blink
  zählt als Strecke. Die Ladung gilt beim Einschlag (ein Bild nach der Cast-Animation), Zauberecho und die Kopie von
  Instabil haben dann keine mehr. Der gebundene Kettenblitz lädt sich selbst über dieselbe Strecke auf und verbraucht
  seine Ladung bei jedem ausgelösten Wurf.
- Entladung: volle Ladung = Höchstwert der Statik (+20 %, 500 px); nur der erste Einschlag ist sicher kritisch, nicht
  mit Kalter Präzision (wie Blinkfeuer).
- Erdung mit Überspannung (Zeile mit „(*)“ aus Etappe 0, jetzt selbst geprüft und getestet): beide Faktoren
  multiplizieren sich, am ersten Einschlag (×0,7 × 1,25) und an jedem Sprung (×1,05 × 0,9).
- Mehrere gleiche Effekte (nur über Dev-Werkzeuge denkbar): Weitsprung addiert, sonst gilt der größte Wert.
- Talente zählen nicht zur Spielerstärke (Power-Faktoren 1). Bilder je Talent fehlen noch (Zeichen als Emoji), die
  Farben der Glyphe sind die Feuerfarben aus `MasteryUiConfig`: beides Etappe 7.

**Simulationswerte:** unverändert (die Balancing-Simulation rechnet nur Feuerball-Talente; die Referenzfiguren haben
keine Kettenblitz-Talente).

**Prüfpunkte im Spiel:**
1. Talente → Kettenblitz: Baum mit Rang 1 bis 3 und leeren Kreisen darunter, blau-gelber Hintergrund; Debug „+200
   Kills“ bis 2.000, dann „Alle Ränge frei“ in der Leiste (bis Etappe 4 nur drei Ränge). Tooltips nennen die Werte
   („+4 % je 100 px gelaufen, höchstens +20 %“).
2. Stab mit Kettenblitz, Hochspannung + Leitfähig + Rückschlag: Im Dungeon springt der Blitz am Ende sichtbar zum
   ersten Ziel zurück; in einer Gruppe schrumpfen die Zahlen ab dem zweiten Wurf kaum noch.
3. Erdung + Nachzucken: erster Einschlag sichtbar größer, 1 s nach jedem Wurf kleine Sammelzahlen (wie Brand-Takte) an den Getroffenen.
4. Statik + Entladung: Eine Weile laufen ohne Gegner in Reichweite, dann trifft der erste Einschlag kritisch; im Stand
   werfen bringt keinen Zuschlag.
5. Esc → Dungeon-Regeln → Talente: neuer Abschnitt „Kettenblitz-Talente“ mit drei Rängen (kommt von selbst aus dem
   Baum). Im Boss-Kampf ändert sich nichts.

**Gesamtlauf:** `tools/check.ps1` (gdformat, gdlint sauber): 11480 Tests, 11474 grün, 2 rot (die bekannten in
`test_reference_builds.gd`), 4 riskant/ausstehend. `dungeon_world.gd` und `boss_arena.gd` unverändert,
`upgrade_strength_texts.gd` 955/1000 Zeilen.

**Nachtrag (nach dem Gesamtlauf):**
- Bild `C:\Users\gathe\AppData\Local\Temp\theendboss_screenshots\talente_e3_chain.png` (1920×1080, mit einer
  danach gelöschten Hilfsszene: Kettenblitz 2.500 Kills, Hochspannung, Statik, Entladung gewählt, Statik angeklickt),
  selbst angesehen: Die Emoji-Zeichen der acht Talente erscheinen in den Knoten, die leeren Plätze der Ränge 4 bis 8
  stehen darunter, der Hintergrund ist blau, Leiste „Alle Ränge frei“, Tooltip mit Beschreibung und grüner
  Stärkezeile. Die Glyphe selbst (Kreise, gewählte Knoten, Pfeile) ist noch orange (Etappe 7).
- Spielerstärke geprüft: `PlayerPower` und die Vorschau der Stufen lesen nur die Talente des Feuerballs
  (`GameState.get_mastery_nodes(SOURCE_FIREBALL)`), Kettenblitz-Talente zählen also nicht. Das Schadens-Fenster der
  Fertigkeit (`SkillDamagePanel`) zeigt mit Kettenblitz im Stab dessen Talente (Hochspannung), wie beim Feuerball.
- Nachzucken: `is_minor_tick` dazu (Kunstwerke zählen es nicht als Treffer); Text im Baum genauer.
- Noch nicht verdeckt: Die Regeln-Seite „Talente“ (und die Enzyklopädie) zeigt den Abschnitt „Kettenblitz-Talente“
  auch Spielern, die die Rune nie hatten. Das Verdecken je Zauber ist Teil von Etappe 7 (PRD 9).

### Etappe 4: Kettenblitz Ränge 4 bis 8, drei Formen, Vertiefungen, Meisterkarten (03.12.2026)

**Fertig:**
- Baum `chain_lightning_mastery.tres` mit allen acht Rängen (3.500 / 5.500 / 8.000 / 11.500 / 15.000 Kills für Rang
  4 bis 8), Glyphe ohne leere Plätze (3/3/3/1/2 Knoten). Rang 4 Formwahl Wanderfunke, Donnerkeil, Gewitterwand
  (eckig, Pfeile von allen drei Talenten aus Rang 3); Rang 5 Dauerläufer, Hammerschlag, Breite Front (je nur mit ihrer
  Form); Rang 6 Kettenreaktion, Überlast, Restladung; Rang 7 Meisterkarte (einzige Option, gilt als gewählt); Rang 8
  Sturmlauf, Auge des Sturms. Startwerte aus dem PRD, Power-Faktoren 1.
- 14 neue Effekte in `src/config/mastery/effects/` (11 Talente, 3 Meisterkarten), ihre Texte in
  `ChainLightningTalentTexts` (Gruppen „Ränge 4 bis 8“, „Meisterkarten“), Felder in `ChainLightningTalents`
  (`Form`-Enum).
- Wanderfunke: `ChainShape.get_jump_factor` nimmt statt des Sprung-Anteils der Config den Verlust (Überspannung und
  Erdung multiplizieren darauf), `ChainLightningPath.JumpRun` springt bis unter das Ende, danach noch die Sprünge von
  Verzweigung und Auge des Sturms, höchstens `max_jumps` (30); Endlosfunke über `_find_struck`. Die Sprünge landen
  je Schritt (0,15 s) später: Sie warten als fertige Treffer in einer zweiten `ChainTwitches`-Warteschlange und
  kommen über `advance_ground` (Nachzucken wartet ab der Landung).
- Donnerkeil, Gewitterwand, Weltendonner, Überlast: neue reine Klasse `ChainLightningForms` (Kreis-Mathematik).
  Breite Front: neues Feld `AbilityHit.status_duration_factor`, das `DungeonHitApplier` auf die Dauer des Zustands
  legt. Kettenreaktion: neue Klasse `ChainReaction` (wartet, bis der letzte Treffer gelandet ist, zählt im nächsten
  Bild die Toten unter den Getroffenen). Restladung, Sturmlauf (`plan_cast`), Auge des Sturms (Stillstand aus
  `note_figure_position`) im `ChainLightningStartSpell`.
- Meisterkarten Endlosfunke, Weltendonner, Sturmwand in `dungeon_abilities.tres` (selten, zwei Stufen, verlangen Form +
  `chain_meisterkarte`), mit neuer Geltung `AbilityUpgradeOption.Scope.CHAIN_LIGHTNING` (als Zahl 10 ans Ende des
  Enums, `START_SPELL` bleibt 9). Im Regeln-Fenster stehen sie von selbst auf der Seite der Upgrades mit „Nur mit den
  Talenten Wanderfunke, Meisterkarte“ (getestet), damit auch in der Enzyklopädie.
- Tests: `test_chain_lightning_forms` (12: je Form, Vertiefung und Karte, Wanderfunke endet unter 20 % und an der
  Obergrenze, Rückschlag je Form), `test_chain_lightning_late_talents` (8: Kettenreaktion samt Grenze, Überlast auch mit
  Weltendonner, Restladung einmal je Wurf, Sturmlauf, Auge des Sturms), `test_chain_lightning_master_cards` (4:
  Bedingungen, nur die Karte der gewählten Form, nur mit dem Kettenblitz als Start-Zauber, Rang 7 auf dem echten Weg über
  `MasteryCalc`), `test_dungeon_hit_applier_conditions` (+1: längerer Schock durch den `DungeonHitApplier`), `test_chain_lightning_tree` (8 Ränge, Startwerte), `test_dungeon_info_talents` (+1),
  `test_ability_upgrade_option` (Nummern der Geltungen). Rot vorher: die Klassen fehlten (Parse-Fehler), danach
  „Auge des Sturms“ rot, weil die Hilfsfunktion des Tests die Figur bewegte (Test korrigiert).

**Bewusst anders als im PRD:**
- **Dauerläufer** neu gefasst: „Sprünge auf geschockte Gegner zählen nicht als Sprung“ ist mit dem Wanderfunken genau
  Leitfähig (kein Verlust). Jetzt: „Der Wanderfunke endet erst unter 10 % statt unter 20 %“ (21 statt 15 Sprünge).
- **Überlast** wie in Etappe 0 ersetzt (+20 %, wenn ein Wurf höchstens zwei verschiedene Gegner trifft), noch einmal
  gegen die Formen geprüft: Mit dem Donnerkeil gilt es fast immer (ein Ziel), das ist gewollt (Weg „Einschlag“,
  Gegenstück zu Gedränge); mit Wanderfunke und Gewitterwand selten.
- **Kettenreaktion und Gewitterzelle** (Etappe 0: „höchstens eins von beiden“): Beide wirken. Jeder Kill des
  Kettenblitzes zählt für die Gewitterzelle als geschockt (`killed_by_lightning`), die Regel hätte Kettenreaktion mit
  diesem Runenwort also ganz abgeschaltet. Beide haben eigene Grenzen (+3 je Wurf, 4 Blitze je Sekunde).
- **Restladung mit Kalter Präzision**: bleibt; ohne Krits gilt sie bei jedem Wurf, das sind 15 % kürzere Abklingzeit
  (gut +17 % Schaden je Sekunde), so viel wie die anderen Talente des Rangs (Überlast +20 %). Nicht zu stark.
- Kettenreaktion „springt“ vom Ende der Hauptkette aus, auch bei Donnerkeil und Gewitterwand (dort ist es der einzige
  Sprung); die Sprünge kommen ein Bild nach der Landung des Wurfs, ohne eigene Optik (Etappe 7).

**Von Claude Code entschieden:**
- Wanderfunke: Das Ende rechnet vom Schaden vor dem Zuschlag des ersten Einschlags (Erdung verkürzt ihn nicht);
  Obergrenze 30 Sprünge (Leitfähig in einer geschockten Gruppe oder Endlosfunke verlieren sonst nie). Verzweigung und
  Auge des Sturms geben Sprünge **nach** dem Ende (sonst wären sie mit dem Wanderfunken wertlos). Überspannung
  multipliziert ihr Wachstum auf den Verlust (×1,05 × 0,9). Ist ein Ziel tot, bevor sein Sprung landet, fällt der
  Sprung weg. Kugelblitz-Explosionen landen mit dem letzten Sprung. Die Optik zeigt die ganze Kette noch sofort
  (Etappe 7). Zählt die Meisterschaft „Krit-Chance bis zum nächsten Krit“ je Bild, zählen die Sprünge in mehreren
  Bildern; Widerhall und Krit-Auslöser haben eigene Sperrzeiten.
- Endlosfunke springt nur auf schon Getroffene, wenn kein neues Ziel in Reichweite ist, nie auf das Ziel, auf dem er ist.
- Donnerkeil: so viele Einschläge, wie die Kette Sprünge hätte (Config 3 + Verzweigung + Auge des Sturms), je 50 % des
  ersten Einschlags, als erneuter Einschlag gezeichnet. Gabeln (Gabelblitz) treffen weiter, springen aber nicht.
  Weitsprung und Leitfähig wirken mit Donnerkeil und Gewitterwand nicht (keine Sprünge).
- Hammerschlag zählt den ersten Einschlag als nullten (der erste weitere hat +10, der zweite +20 Punkte); nicht mit
  Kalter Präzision.
- Weltendonner: Jeder Einschlag des Donnerkeils (auch der erste) trifft alle anderen im Umkreis mit seinem Schaden vor
  Krit (eigener Krit-Wurf); die Optik zeigt eine Blitzkugel wie beim Kugelblitz.
- Gewitterwand: Linie von der Figur (beim gebundenen Kettenblitz von ihr, nicht vom Auslöser) durch das Ziel, 40 px
  breit (ein Gegner zählt, wenn sein Kreis sie berührt), bis zur Reichweite des Zaubers (520). Jeder nimmt 70 % des
  ersten Einschlags. Verzweigung und Auge des Sturms wirken mit ihr nicht. Sturmwand: die ganze Linie von 520 hinter
  bis 520 vor der Figur (auch zwischen Figur und Ziel). Breite Front verlängert jeden Zustand der Treffer der Wand
  (beim Blitz den Schock), auch des ersten Einschlags.
- Rückschlag: nur, wenn die Kette das erste Ziel verlassen hat, also nicht beim Donnerkeil, wohl bei der Gewitterwand
  (vom Ende der Linie zurück).
- Restladung: verkürzt die gerade laufende Abklingzeit (die beim Planen des Wurfs begann) um 15 % der vollen, wenn kein
  Treffer des Wurfs (auch Weltendonner, Kugelblitz) kritisch war. Sturmlauf: Der Blink beendet die Abklingzeit beim
  nächsten Planen. Beide wirken beim gebundenen Kettenblitz nicht (er hat keine eigene Abklingzeit).
- Auge des Sturms: „im Stand“ = Figur seit dem letzten Bild nicht bewegt (dieselbe Regel wie Ruhepol und Sturmschritt).
- Meisterkarten nur mit dem Kettenblitz als Start-Zauber (`Scope.CHAIN_LIGHTNING`): Die Karten des Laufs gelten für den
  gebundenen Zauber ohnehin nicht. Die Beschreibung der Meisterkarte im Baum sagt das.

- Nachtrag nach dem Gesamtlauf (nur mit den betroffenen Testdateien geprüft): Überlast zählt alle Gegner des Wurfs,
  auch die im Umkreis von Weltendonner und Kugelblitz (sonst gäbe ein Donnerkeil mit Weltendonner +20 % auf eine ganze
  Gruppe). Restladung zählt einmal je geplantem Wurf (Kopien von Instabil und Zauberecho verkürzen nicht noch einmal).
- Die Meisterkarte (Rang 7) braucht wie beim Feuerball eine Wahl in Rang 6, und Rang 6 eine in Rang 5 (die Pfeile);
  auf dem echten Weg geprüft.
- Die Obergrenze von 30 Sprüngen schneidet Dauerläufer mit Endlosfunke Stufe 2 (31 Sprünge bis unter 10 %) und
  Dauerläufer mit Überspannung (×0,945 je Sprung, 40) ab; mit der Grenze bleibt die Zahl der Treffer je Wurf begrenzt.
- Kugelblitz beim Donnerkeil: Die Kette endet im ersten Ziel (letzter Einschlag), dort explodiert er.
- Nicht eigens getestet: der gebundene Kettenblitz mit einer Form (die Linie der Gewitterwand geht dann von der Figur
  aus; Sturmlauf und Restladung wirken dort nicht).

**Simulationswerte:** unverändert (die Simulation rechnet nur Feuerball-Talente; Kettenblitz-Talente zählen nicht
zur Spielerstärke).

**Prüfpunkte im Spiel:**
1. Talente → Kettenblitz, Debug „+200 Kills“ bis 15.000: Baum mit acht Rängen, keine leeren Kreise mehr; Rang 7
   „Meisterkarte“ ist mit der Freischaltung gewählt. Tooltips nennen die Werte. Bilder je Talent und die Farbe der
   Glyphe folgen in Etappe 7.
2. Wanderfunke (Stab mit Kettenblitz, große Gruppe): Die Zahlen erscheinen nacheinander (alle 0,15 s eine), bis zu 15
   Sprünge; mit Dauerläufer länger. Die Linie des Blitzes erscheint noch auf einmal.
3. Donnerkeil: Nur das erste Ziel wird getroffen, viermal (mit Verzweigung öfter); mit Hammerschlag mehr gelbe
   Krit-Zahlen bei den späteren Einschlägen. Mit Weltendonner (Karte nach Meisterkarte) eine Blitzkugel um das Ziel.
4. Gewitterwand: Alle Gegner hinter dem Ziel in Blickrichtung werden getroffen; mit Breite Front auch etwas seitlich,
   Schock hält länger. Mit Sturmwand auch Gegner hinter der Figur.
5. Kettenreaktion: In einer Gruppe, die stirbt, springt der Blitz danach zu weiteren Gegnern (Zahlen ohne Blitzlinie).
6. Sturmlauf: nach einem Blink sofort ein Wurf. Auge des Sturms: stehen bleiben, ein Sprung mehr.
7. Level-ups im Dungeon: Die Meisterkarte der gewählten Form erscheint als seltene Karte, nur mit dem Kettenblitz als
   Hauptzauber; Esc → Dungeon-Regeln → Upgrades: die drei Karten mit „Nur mit den Talenten …“.

**Gesamtlauf:** `tools/check.ps1` (gdformat, gdlint sauber): 11505 Tests, 11499 grün, 2 rot (die bekannten in
`test_reference_builds.gd`), 4 riskant/ausstehend. Der erste Lauf fand zwei Listen mit allen Karten
(`test_dungeon_abilities_config`, `test_upgrade_strength_texts`), die die drei Meisterkarten noch nicht kannten;
ergänzt. `dungeon_world.gd` (956) und `boss_arena.gd` (959) unverändert.

### Etappe 5: Pulsschlag Ränge 1 bis 3 (03.12.2026)

**Fertig:**
- Baum `pulse_mastery.tres` (im Pool nach dem Kettenblitz) mit drei Rängen und den Schwellen des Feuerballs
  (200 / 1.000 / 2.000 Kills): Rang 1 Glutdruck (+10 % Schaden, `DamageBonusEffect`), Weiter Atem (+12 % Radius,
  `AreaBonusEffect`); Rang 2 Schubwelle (eckig, 40 px weg), Kernhitze (Ersatz aus Etappe 0, Zustand aus der inneren
  Hälfte +50 %), Taktgefühl (eckig, jeder dritte Puls +50 % Radius); Rang 3 Brandung (nach Schubwelle, 30 %, eckig),
  Randglut (nach Kernhitze, Rand 75 % statt 50 %), Dornenschlag (nach Taktgefühl, 50 %, höchstens einmal je Sekunde,
  eckig). Eigene Glyphe `pulse_glyph_layout.tres` mit 2/3/3 Plätzen, den Plätzen der Ränge 4 bis 8 als leere Kreise
  und dem Glut-Hintergrund in Dunkelrot/Rosa (Akzent der Pulsschlag-Rune).
- Eigene Talent-Sammlung `PulseTalents` (`AbilityEffectTally.pulse_talents`, `EffectiveAbilityStats.pulse_talents`,
  geht in `with_damage_factor` und damit in jeder Abwandlung mit). Fünf neue Effekte in `src/config/mastery/effects/`
  (`PulsePushEffect`, `CoreHeatEffect`, `PulseBeatEffect`, `EdgeGlowEffect`, `ThornPulseEffect`) und
  `SurfImpactEffect` (erbt von `ImpactEffect`, dem Aufprall des Feuerballs); Texte in `PulseTalentTexts` an
  `UpgradeStrengthTexts.pulse_talents` (Katalog jetzt 958/1000 Zeilen).
- `AbilityHit.impact` und `get_impact()` (Brandung oder der Aufprall der Feuerball-Talente; `EnemyImpact` und
  `DungeonHitApplier` lesen nur noch `get_impact()`), `AbilityHit.status_power_factor` (wirkt in
  `StatusParams.for_hit` auf die ganze Zustandsstärke). `PulseStartSpell`: gemeinsamer `_pulse` für Wurf und
  Dornenschlag, `take_thorn_pulse`/`strike_thorns`; `DungeonSpellcaster` reiht den Puls des Dornenschlags als
  `PendingStrike.is_thorn` ein (Optik wie jeder Puls). Im Boss-Kampf ändert sich nichts.
- Tests: `test_pulse_talents` (12, je Talent einer aus den Feldern der Effekte und der echten Config, dazu Schubwelle
  mit Strudel, Brandung über den `DungeonHitApplier` einzeln und in einer dichten Gruppe, Dornenschlag mit Sperrzeit
  und ohne Wurf, Talente in jeder Abwandlung), `test_pulse_tree` (6: Baum, Schwellen, Voraussetzungen, Formen,
  Startwerte, Power-Faktoren 1, Texte), `test_dungeon_spell_trees` (+2: gebundener Pulsschlag mit Weiter Atem und
  Schubwelle; Dornenschlag in der Welt nach Schaden an der Figur), `test_dungeon_info_talents` (vierter Abschnitt
  „Pulsschlag-Talente“). Rot vorher: `test_pulse_talents` (Klassen fehlten).

**Bewusst anders als im PRD:**
- **Kernhitze** wie in Etappe 0 ersetzt und noch einmal am Code geprüft: „+20 % Schaden in der inneren Hälfte“ wäre
  weiter die Meisterschaft Brennpunkt (+15 %) und der Mahlstrom des Runenworts. Jetzt: Was der Puls in der inneren
  Hälfte auflegt, ist 50 % stärker. Statt nur „Brand“ gilt es für den Zustand des Treffers (mit einer Wechsel-Rune
  Kälte oder Schock), damit das Talent mit einem anderen Element nicht wertlos wird. Es ist ein Faktor auf die ganze
  Zustandsstärke ((1 + Zustandsstärke) × 1,5), kein Zuschlag, damit „50 % stärker“ auch mit hoher Zustandsstärke
  stimmt. Feuerball-Talent „Brand“ (nur Feuerball) und Wechsel-Rune (Zuschlag auf alle Treffer) doppeln es nicht.
- **Weiter Atem** ist ein Zuschlag auf Flächen (`AreaBonusEffect`), also additiv mit Wirkungsbereich, Weite Flammen
  und den Flächen-Runen, nicht ein eigener Faktor; so wirkt es wie jede andere Vergrößerung (auch auf den Boden von
  Verweilen).
- **Dornenschlag** wirkt nur am Pulsschlag als Hauptzauber: Der gebundene Zauber bekommt kein Leben der Figur, und für
  „getroffen werden“ hat er den Schmerz-Auslöser. Die Etappe-0-Zeile „(*)“ selbst geprüft: Haupt- und Bindungsplatz
  können nicht dieselbe Rune tragen (`RuneSocketing`, RUNE_BOUND_SAME_SPELL). Die übrigen Talente des Baums wirken
  am gebundenen Pulsschlag (getestet mit Weiter Atem und Schubwelle).
- Die Prüfung „Dornenschlag höchstens einmal je Sekunde“ (PRD-Etappe 6) steht schon hier, weil das Talent in Rang 3
  liegt.

**Von Claude Code entschieden:**
- Schubwelle und Strudel zählen zusammen (Stoß 40 px nach außen minus Zug zur Mitte, der Zug höchstens der Abstand zur
  Mitte); wer genau in der Mitte steht, wird nicht gestoßen; feste Gegner bleiben stehen (`push_by`). Strudel zieht
  je Stufe 30/45/60/75/90/105 px: Mit Stufe 1 bleibt für entfernte Gegner ein Stoß von 10 px, ab Stufe 2 überwiegt
  der Zug (Schubwelle schwächt ihn nur ab). Brandung wirkt trotzdem, weil auch gezogene Gegner bewegt werden. Bitte
  prüfen, ob „der Stoß gewinnt“ besser wäre.
- Brandung nutzt den Aufprall des Feuerballs: 30 % des stoßenden Treffers (vor den Faktoren des Gegners) für beide,
  jeder Gegner höchstens einmal je Sekunde, Lebensraub-Anteil 0,5 wie beim Aufprall, ohne Element (Entscheidung zu
  `EnemyImpact`). Es zählt jeder Gegner, den der Puls bewegt hat, mit Strudel also auch ein gezogener. Kills durch den
  Aufprall sind Pulsschlag-Kills. In einer dichten Gruppe nimmt jeder höchstens einen Aufprall (getestet).
- Taktgefühl zählt Pulse mit Treffern (auch Kopien von Instabil und Zauberecho); leere Pulse und der Dornenschlag zählen
  nicht. Den großen Puls löst schon ein Gegner im großen Kreis aus. Die Fähigkeitsleiste zeigt den normalen Radius.
  Der gebundene Pulsschlag zählt für sich.
- Kernhitze: „innere Hälfte“ wie bei Brennpunkt (nächster Punkt des Gegners höchstens den halben Radius von der
  Mitte), am Radius des jeweiligen Pulses (mit Taktgefühl der große).
- Randglut: Es gilt der größere Rand aus Config und Talent.
- Dornenschlag: Es zählt jeder Schaden, der das Leben oder die Barriere der Figur trifft (`PlayerVitals.take_damage`,
  auch Geschosse und Flächen der Gegner); nicht Aderlass, nicht unverwundbar, nicht der vom Kunstwerk-Schild
  geschluckte. Der Puls kommt im nächsten Bild an der Figur: Radius ohne Taktgefühl, 50 % des Schadens eines Wurfs
  (mit allen Zuschlägen des Bildes und der Seelenernte), eigener Krit-Wurf ohne Blinkfeuer. Er kostet keine
  Abklingzeit und kein Aderlass, wird nicht von Instabil oder Zauberecho kopiert, und seine Treffer zählen nicht als
  Treffer für Auslöser (`is_minor_tick`: kein Krit-Auslöser, kein Widerhall, keine Meisterschaften, keine Stapel der
  Kunstwerke, kein Goldader-Krit). Wie die Nebentakte des Glutstrahls zählt er für Donnerschlag (Berufung) als
  Treffer. Schaden, Zustände, Stoß, Aufprall und Kills (auch für Tod-Auslöser) zählen wie bei jedem Puls; mit
  Verweilen bleibt auch er als Boden liegen. Ohne Gegner im Kreis zeigt er nur den Ring (die Sperrzeit läuft trotzdem).
- Mehrere gleiche Effekte (nur über Dev-Werkzeuge denkbar): der größte Wert gilt.
- Talente zählen nicht zur Spielerstärke (Power-Faktoren 1). Bilder je Talent fehlen noch (Zeichen als Emoji), die
  Farben der Glyphe sind die Feuerfarben aus `MasteryUiConfig`, Schubwelle und Dornenschlag haben keine eigene Optik:
  alles Etappe 7.

**Simulationswerte:** unverändert (die Balancing-Simulation rechnet nur Feuerball-Talente; die Referenzfiguren haben
keine Pulsschlag-Talente).

**Prüfpunkte im Spiel:**
1. Talente → Pulsschlag: Baum mit Rang 1 bis 3 und leeren Kreisen darunter, dunkelroter Hintergrund; in der Leiste
   „Rang 1 ab 200“ statt „Talente folgen“. Debug „+200 Kills“ bis 2.000, dann „Alle Ränge frei“. Tooltips nennen die
   Werte („Jeder 3. Puls: +50 % Radius“).
2. Stab mit Pulsschlag, Schubwelle + Brandung: Getroffene fliegen ein Stück weg; prallen sie in einer Gruppe auf
   andere, erscheinen kleine graue Zahlen (Aufprall) an beiden.
3. Kernhitze: Brand-Zahlen an Gegnern nahe der Figur sind sichtbar größer als am Rand.
4. Taktgefühl: Jeder dritte Ring ist deutlich größer und trifft auch etwas weiter entfernte Gegner.
5. Randglut: Zahlen am Rand des Rings kaum kleiner als in der Mitte.
6. Dornenschlag: Lass dich von Gegnern treffen: Ein Ring um die Figur, auch wenn mehrere gleichzeitig treffen höchstens
   einer je Sekunde; ohne Gegner in Reichweite nur der Ring.
7. Boss-Stab mit Feuerball als Hauptzauber und Pulsschlag im Bindungsplatz: Ausgelöste Pulse stoßen mit Schubwelle.
8. Esc → Dungeon-Regeln → Talente: neuer Abschnitt „Pulsschlag-Talente“ mit drei Rängen. Im Boss-Kampf ändert sich
   nichts.

**Gesamtlauf:** `tools/check.ps1` (gdformat, gdlint sauber): 11528 Tests, 11522 grün, 2 rot (die bekannten in
`test_reference_builds.gd`), 4 riskant/ausstehend. `dungeon_world.gd` und `boss_arena.gd` unverändert,
`dungeon_spellcaster.gd` 595/1000 Zeilen, `upgrade_strength_texts.gd` 958/1000.

**Nachtrag (nach dem Gesamtlauf, nur mit den betroffenen Testdateien geprüft):**
- Leistung Brandung: Ein Puls stößt die ganze Gruppe, und `EnemyImpact._find_partner` baute je gestoßenem Gegner
  `horde.get_targets()` neu. Gemessen (headless, Debug, mit einer danach gelöschten Hilfsdatei): 150 Gegner im Kreis,
  ein `DungeonHitApplier.apply` 78 ms mit Brandung gegen 4,5 ms ohne. Jetzt läuft die Suche direkt über
  `horde.get_enemies()` (dieselben Regeln: nicht sterbend, anvisierbar, ohne Sperre): 17 ms. Für realistische
  Gruppen im Radius 150 (20 bis 40 Gegner) unkritisch; in Etappe 7 mit der Bildzeit noch einmal messen. Der Aufprall
  des Feuerballs nutzt dieselbe Suche (Tests unverändert grün).
- Test der dichten Gruppe prüft jetzt auch, dass überhaupt ein Aufprall geschieht.
- Den Baum im Talente-Screen habe ich nicht als Bild angesehen (Hintergrund, Zeichen); Prüfpunkt 1 ist ungeprüft.

### Etappe 6: Pulsschlag Ränge 4 bis 8, drei Formen, Vertiefungen, Meisterkarten (03.12.2026)

**Fertig:**
- Baum `pulse_mastery.tres` mit allen acht Rängen (3.500 / 5.500 / 8.000 / 11.500 / 15.000 Kills für Rang 4 bis 8),
  Glyphe ohne leere Plätze (Positionen wie beim Kettenblitz). Rang 4 Formwahl Feuerwalze, Implosion, Zwillingspuls
  (eckig, Pfeile von allen drei Talenten aus Rang 3); Rang 5 Rollende Glut, Schwerpunkt, Dreiklang (je nur mit ihrer
  Form); Rang 6 Nachdruck, Glutstau, Zähes Feuer; Rang 7 Meisterkarte (einzige Option, gilt als gewählt); Rang 8
  Standhaft, Letzter Schlag. Startwerte aus dem PRD bzw. der Tabelle aus Etappe 0, Power-Faktoren 1.
- 14 neue Effekte in `src/config/mastery/effects/` (11 Talente, 3 Meisterkarten), Felder und Rechenregeln in
  `PulseTalents` (`Form`-Enum). Ihre Texte in der neuen Resource `PulseFormTexts` an `PulseTalentTexts.forms`
  (`PulseTalentTexts` wäre sonst über die Grenze von 20 öffentlichen Funktionen gewachsen).
- `PulseStartSpell`: Halbkreis der Walze in `_find_reached` (gleich für Planen, Wurf und Standhaft), Laufrichtung aus
  `note_figure_position`; wartende Pulse (`WaitingPulse`: weitere Pulse des Zwillingspulses, Mittelschlag der
  Implosion), beim Wurf gewürfelt und über `advance_pulses` ausgegeben (Haupt- und gebundener Zauber zeigen je einen
  Ring); Glutstau, Zähes Feuer (`take_heal_percent`, der `DungeonSpellcaster` heilt und meldet `life_paid`),
  Standhaft (`get_damage_taken_factor`, im selben Faktor wie Glaskern), Letzter Schlag (`adapt`).
- Gegner: `AbilityHit.slow_percent/slow_ms/hold_ms/held_damage_bonus_percent`, `EnemyTalentMarks.on_pulse_hit`
  (Verlangsamung im Feld von Gegenwind, die stärkere bleibt; Festhalten), `DungeonEnemy.move` steht festgehalten
  still, `DungeonHitApplier` legt den Zuschlag an Festgehaltenen an.
- Meisterkarten Lawine, Schwarzes Loch, Vielklang in `dungeon_abilities.tres` (selten, zwei Stufen, verlangen Form +
  `pulse_meisterkarte`), neue Geltung `AbilityUpgradeOption.Scope.PULSE` (Zahl 11 am Ende). Im Regeln-Fenster
  stehen sie von selbst auf der Seite der Upgrades mit „Nur mit den Talenten …“ (getestet), damit auch in der
  Enzyklopädie.
- Tests: `test_pulse_forms` (12: je Form, Vertiefung und Karte, Walze beim Planen, Dornenschlag ohne Form),
  `test_pulse_late_talents` (7: Nachdruck auch gegen stärkere Verlangsamung, Glutstau mit Obergrenze, Zähes Feuer,
  Standhaft, Letzter Schlag, festgehaltener Gegner über den `DungeonHitApplier`), `test_pulse_master_cards` (4),
  `test_pulse_tree` (8 Ränge, Pfeile, Startwerte), `test_dungeon_info_talents` (+1), `test_ability_upgrade_option`
  (Geltung PULSE), Kartenlisten in `test_dungeon_abilities_config` und `test_upgrade_strength_texts`. Rot vorher:
  Parse-Fehler (Klassen und `Scope.PULSE` fehlten). Prüfschritt „Dornenschlag höchstens einmal je Sekunde“ steht seit
  Etappe 5 (`test_thorn_strike_answers_damage_at_most_once_per_second`); neu: der Dornenschlag nimmt keine Form an.

**Bewusst anders als im PRD:**
- **Implosion** wie in Etappe 0 angepasst: Zug 50 px zur Mitte (höchstens bis dorthin; mit Strudel der stärkere Zug,
  keine Summe), danach ein **Mittelschlag** (Radius 40 % des Pulses, 50 % Schaden) statt „+50 % in der inneren Hälfte“
  (das wären Brennpunkt und Mahlstrom). Der Mittelschlag kommt 150 ms nach dem Puls (Config `center_delay_ms`), damit er
  die Gegner dort trifft, wo der Zug sie hingebracht hat (auch feste Gegner, die nicht gezogen werden, bleiben außen).
  „Läuft von außen nach innen“ ist nur Optik (Etappe 7); die Schadensverteilung des Pulses bleibt.
- **Schwerpunkt** wie in Etappe 0 ersetzt: +25 Punkte Krit-Chance für den Mittelschlag (nicht mit Kalter Präzision).
- **Schwarzes Loch** hält die Gegner fest, die der **Mittelschlag** trifft („in der Mitte“), nicht jeden Getroffenen
  des Pulses. Stufe 2 (+25 %) gilt für jeden Treffer des Pulsschlags (Puls, Mittelschlag, weitere Pulse) an einem gerade
  Festgehaltenen.
- „Nachdruck und Unterkühlung multiplizieren sich nicht“: Die Welt nimmt wie bisher die stärkere aus Kälte und dem
  Feld von Gegenwind (Feuerball-Talent), das Nachdruck mitnutzt. Nachdruck überschreibt dort keine stärkere noch
  laufende Verlangsamung; eine stärkere neue übernimmt die längere Restzeit. Gegenwind überschreibt (unverändert)
  immer, auch einen stärkeren Nachdruck (nur mit einem gebundenen Feuerball denkbar).

**Von Claude Code entschieden:**
- Feuerwalze: „Laufrichtung“ = die Richtung des letzten Schritts der Figur; im Stand bleibt sie, vor dem ersten Schritt
  zeigt sie nach rechts. Ein Gegner zählt, wenn sein Kreis in den Radius und vor die Figur reicht. Das Planen nutzt
  denselben Halbkreis: Wer wegläuft, pulst nicht nach hinten (das ist die Form; dafür reicht sie 60 % weiter). Kernhitze
  und Brennpunkt („innere Hälfte“) und Randglut rechnen am Radius der Walze (1,6-fach, mit Lawine 3,2-fach). Die
  Fähigkeitsleiste zeigt weiter den Kreis-Radius.
- Rollende Glut: eine Feuerpfütze je Wurf mit Treffern, in der Mitte des Halbkreises (halbe Reichweite vor der Figur),
  Radius 50 % der Reichweite, 2 s, Takt 0,5 s mit 10 % des Treffers (= 20 % je Sekunde), Element des Zaubers, eigene
  Farben (Rosa-Rot). Aus vielen Würfen wird eine Spur. Mit Verweilen liegen beide Böden (keine Verrechnung).
- Lawine: Reichweite ×2 auf die Walze (also 3,2-fach des Kreises); Stufe 2 stößt jeden Getroffenen bis an den Rand der
  Walze (mit Schubwelle gilt der weitere Stoß, Strudel zieht wie bisher dagegen). Mit Brandung prallen dann ganze
  Gruppen: Leistung in Etappe 7 mit der Bildzeit messen.
- Zwillingspuls: Der zweite (mit Dreiklang dritte) Puls kommt 0,25 s (0,5 s) nach dem Wurf um die Figur, wo sie dann
  steht, als voller Kreis; gewürfelt beim Wurf (Blinkfeuer gilt für alle Pulse des Wurfs, wird aber nur einmal
  verbraucht). Jeder Puls mit Treffern zählt für Taktgefühl (der große Puls kommt also öfter, mit je 60 %), Vielklang
  multipliziert mit Taktgefühl. Dreiklang zählt Würfe mit Treffern (wie Taktgefühl). Instabil und Zauberecho kopieren
  den ganzen Wurf samt seiner weiteren Pulse.
- Glutstau zählt leere Pulse eines Wurfs, auch leere weitere Pulse des Zwillingspulses; der Dornenschlag zählt nicht und
  verbraucht nichts. Der Zuschlag gilt für den nächsten Puls mit Treffern, danach beginnt die Zählung neu. Im Dungeon
  selten (der Zauber pulst nur mit Gegnern im Radius), mit dem Zwillingspuls häufiger. Bitte prüfen, ob es sich lohnt.
- Zähes Feuer: je Puls mit Treffern (auch weitere Pulse und Dornenschlag; nicht der Mittelschlag) 0,2 % des Lebens je
  Gegner, höchstens 2 % je Puls. Mit dem Zwillingspuls also bis 4 % je Wurf. Nur am Hauptzauber (der gebundene Zauber
  kennt das Leben der Figur nicht), Quelle wie die Heilung der Upgrades.
- Standhaft zählt Gegner im Kreis-Radius des Pulses (ohne Walze, Taktgefühl), jedes Bild neu, nur am Hauptzauber;
  multipliziert mit dem Faktor von Glaskern.
- Letzter Schlag: unter 35 % Leben Abklingzeit ÷ 1,25 (25 % mehr Pulse je Sekunde). Mit dem Schlüsselknoten Am Abgrund
  (Leben höchstens 35 %) gilt es, sobald ein Punkt Leben fehlt. Nur am Hauptzauber (der gebundene hat keine Abklingzeit).
- Der Dornenschlag nimmt keine Form an: voller Kreis, kein weiterer Puls, kein Mittelschlag, keine Rollende Glut;
  Schubwelle, Strudel und der Zug der Implosion wirken wie bei jedem Puls, ebenso Nachdruck und Zähes Feuer.
- Schwarzes Loch: Festgehaltene laufen nicht, greifen aber an und lassen sich stoßen; auch Elite-Gegner. Festhalten
  und Verlangsamung legt nur ein Treffer an einen überlebenden Gegner.
- Gebundener Pulsschlag: Formen, weitere Pulse und Mittelschlag wirken (eigener Ring). Rollende Glut und Verweilen legen
  dort keinen Boden, der wirkt (der gebundene Zauber lässt Böden wie bisher nicht laufen); Zähes Feuer, Standhaft,
  Letzter Schlag und Dornenschlag nur am Hauptzauber.
- Mehrere gleiche Effekte (Stufe 1 und 2 der Karten zählen beide): der größte Wert gilt.

**Simulationswerte:** unverändert (die Balancing-Simulation rechnet nur Feuerball-Talente; Pulsschlag-Talente zählen
nicht zur Spielerstärke).

**Prüfpunkte im Spiel** (Stab mit Pulsschlag als Hauptzauber, Talente → Pulsschlag, Debug „+200 Kills“ bis 15.000):
1. Baum mit acht Rängen, keine leeren Kreise mehr; Rang 7 „Meisterkarte“ ist mit der Freischaltung gewählt. Tooltips
   nennen die Werte. Bilder je Talent und eigene Farben der Glyphe folgen in Etappe 7.
2. Feuerwalze: Lauf auf eine Gruppe zu: Gegner vor dir werden weiter weg getroffen, hinter dir nicht. Die Optik zeigt
   noch einen **vollen Ring** (größer), obwohl nur der Halbkreis trifft (Etappe 7). Mit Rollende Glut: rosa
   Feuerflecken vor dir, die eine Spur bilden.
3. Implosion: Gegner rücken zur Figur, kurz darauf ein kleiner Ring und Zahlen an den Gegnern ganz nah (Mittelschlag);
   mit Schwerpunkt dort öfter gelbe Krit-Zahlen. Mit Schwarzes Loch (Karte im Level-up) bleiben sie kurz stehen.
4. Zwillingspuls: zwei Ringe kurz nacheinander, jeder mit kleineren Zahlen; jeder vierte Wurf drei (Dreiklang). Mit
   Vielklang wird jeder Ring größer.
5. Nachdruck: getroffene Gegner langsamer. Zähes Feuer: Leben steigt in großen Gruppen sichtbar. Standhaft: in der
   Gruppe weniger Schaden. Letzter Schlag: unter einem Drittel Leben pulst es merklich schneller.
6. Level-ups: die Meisterkarte der gewählten Form erscheint als seltene Karte, nur mit dem Pulsschlag als Hauptzauber;
   Esc → Dungeon-Regeln → Upgrades: Lawine, Schwarzes Loch, Vielklang mit „Nur mit den Talenten …“.
7. Im Boss-Kampf ändert sich nichts.

**Gesamtlauf:** `tools/check.ps1` (gdformat, gdlint sauber): 11554 Tests, 11548 grün, 2 rot (die bekannten in
`test_reference_builds.gd`), 4 riskant/ausstehend. `dungeon_world.gd` (956) und `boss_arena.gd` (959) unverändert,
`dungeon_spellcaster.gd` 637/1000, `pulse_start_spell.gd` 450/1000 (18 öffentliche Funktionen).

**Nachtrag (nach dem Gesamtlauf, nur mit den betroffenen Testdateien geprüft):**
- Wartende Pulse laufen jetzt **vor** den neuen Würfen des Bildes (Haupt- und gebundener Zauber): Sonst lief ein eben
  gelegter Puls schon im Bild des Wurfs ab, und bei einem langen Bild (Deckel `max_frame_delta_ms` 1000) käme der
  Mittelschlag vor dem Zug. Zähes Feuer heilt nach den Würfen des Bildes.
- Weg durch die Welt getestet (`test_dungeon_pulse_forms`, 4): zweiter Puls des Zwillingspulses am Hauptzauber erst nach
  0,25 s, Zähes Feuer heilt die Figur, Standhaft im Schadensfaktor der Figur, Mittelschlag des gebundenen Pulsschlags.
- Festgehaltene Elite-Gegner teleportieren nicht (wie eingefroren, `TeleportRuntime`); der Magier hält über
  `super.move` mit. Andere Bewegungen außerhalb von `DungeonEnemy.move` gibt es nicht.
- Von Claude Code entschieden: Weitere Pulse des Zwillingspulses und der Mittelschlag sind **volle Treffer** (nicht
  `is_minor_tick` wie der Dornenschlag): Sie zählen für Krit-Auslöser, Widerhall, Meisterschaften und Kunstwerke.
  Zwillingspuls und Implosion geben also mehr Gelegenheiten je Wurf. Bitte prüfen.
- Für Etappe 7: Leistung von Lawine Stufe 2 mit Brandung (die Walze deckt gut das Fünffache der Kreisfläche, Etappe 5
  maß 17 ms für 150 gestoßene Gegner) mit der Bildzeit messen; Optik der Walze (noch voller Ring) und des Zugs der
  Implosion.

### Etappe 7: Optik der Formen, Vorschau, Farben je Baum, Regeln-Fenster, Enzyklopädie, Ergebnis je Zauber (03.12.2026)

**Fertig:**
- **Optik der sechs Formen** (Dungeon, Haupt- und gebundener Zauber):
  - Wanderfunke und Kettenreaktion: Jeder verzögerte Sprung wird erst gezeichnet, wenn er landet, vom vorigen
    Einschlag zum Gegner, wo er *dann* steht (`ChainLateStrikes`, Kanal über `get_late_strikes()` und
    `ChainLightningFx.show_late_strikes`); tote Ziele fallen weg. Explosionen am Ende des Wanderfunkens kommen mit dem
    letzten Sprung. `SpellImpact.delay_ms` trägt die Verzögerung.
  - Donnerkeil: mehrere Einschläge im Ziel (wie in Etappe 4 gebaut, unverändert).
  - Gewitterwand: leuchtende Bahn (Halo-Band, zwei Kanten, gezackter Kernblitz, wächst in der ersten Viertelzeit zur
    vollen Länge, verblasst über `ball_blast_ms`; `SpellImpact.wall_from/wall_width_px`).
  - Feuerwalze: Halbkreis in Laufrichtung – Shader-Maske (`instance uniform vec2 facing`), halbe Brandspur und Glut,
    Partikel nur nach vorn (`AreaPulse.facing`).
  - Implosion: Welle läuft von außen zur Mitte, Glutstriche zeigen nach innen, keine Partikel nach außen
    (`AreaPulse.runs_inward`, `PulseFx.show_pulse`).
  - Zwillingspuls: zwei volle Ringe (wartende Pulse aus Etappe 6), Optik wie der Grundpuls.
  - Mit „Blitzen verringern“ gelten die bestehenden Dämpfungen (Flash-Faktor auch für die Bahn der Gewitterwand).
- **Vorschau im Talente-Screen** (`TalentFormPreview`, `TalentFormPreviewConfig` mit `validate()`,
  `MasteryUiConfig.form_preview`): über der Beschreibung eines Form-Talents wirkt der echte Zauber mit diesem Talent
  in einem `SubViewport` alle 1,8 s auf stille Übungsziele, mit seiner echten Optik, stumm (`StartSpellFx.is_muted`),
  Bildzeit je Bild auf 50 ms gedeckelt; mit „Animationen reduzieren“ ein stehendes Bild 120 ms nach dem Wurf. Die
  Feuerwalze pendelt dabei langsam hin und her (sie braucht eine Laufrichtung). Andere Talente: keine Vorschau. Die
  Zeit der Optik gibt nur die Vorschau vor (`_fx.set_process(false)` erst nach dem Einhängen – vorher schaltet Godot
  `_process` beim Eintreten wieder ein, die Optik lief dann doppelt so schnell und das stehende Bild verblasste;
  in den Bildern gefunden, mit Test).
- **Farben je Baum** (Regel 14): `MasteryGlyphLayout` hat eine Gruppe „Farben“ (gewählt, wählbar, Pfeil offen/aktiv),
  `MasteryUiConfig.with_tree_colors` setzt sie für die Glyphe ein. Feuerball unverändert (Standardwerte = bisherige
  Farben).
- **Regeln-Fenster und Enzyklopädie:** Die Talente stehen weiter auf der Seite `TALENTS`, jetzt aus dem neuen
  `TalentInfoBuilder` (aus dem `DungeonInfoBuilder` ausgelagert, der damit kleiner wird). Ein Zauber, dessen Rune
  der Spieler nie hatte (`TalentSpellEntry.list_hidden_tree_ids`), zeigt nur „???-Talente“ und einen Satz; seine
  Meisterkarten stehen auf der Seite der Upgrades als „??? – Meisterkarte eines unbekannten Zaubers“. Da die
  Enzyklopädie dieselbe Quelle (`DungeonInfoSource`) nutzt, verdeckt sie gleich.
- **Ergebnis je Zauber:** `MasteryRunReport.kills_by_tree/list_others`, `CombatRunReports.other_masteries`; der
  Ergebnis-Bildschirm des Dungeons zeigt unter dem Fortschritt des Hauptzaubers je weiterem Zauber mit Kills eine
  Zeile (Kills dieses Laufs, bei neuem Rang „Pulsschlag: neuer Rang 4 verfügbar!“ in der Akzentfarbe).
- Pools der Optik größer: Kettenblitz `max_bolts` 12 → 24, Pulsschlag `max_waves` 4 → 8.
- Tests: `test_mastery_run_report_spells`, `test_mastery_result_row` (+3), `test_dungeon_info_talents_hidden`,
  `test_mastery_glyph_colors`, `test_chain_lightning_form_views`, `test_pulse_form_views`,
  `test_chain_lightning_wall_fx`, `test_talent_form_preview` (7).

**Bewusst anders als im PRD:**
- Enzyklopädie: keine eigene Seite je Zauber, sondern die eine Seite `TALENTS` mit einem Abschnitt je Zauber (wie
  im Regeln-Fenster). Grund: `InfoSection.Category` ist ein festes Enum; sieben Zauber-Seiten bräuchten sieben neue
  Kategorien und Kapitel-Einträge, die mit Block B wieder wachsen. Ein Abschnitt je Zauber ist für den Spieler
  gleich gut auffindbar.
- „Eigene gezeichnete Zeichen je Talent“ (Abschnitt 8) sind **nicht** gemacht; die Talente nutzen weiter die
  bisherigen Symbole. Grund: Zeit; 40 eigene Zeichen sind eine eigene Aufgabe (offen, siehe unten).
- Die Vorschau zeigt den Zauber nicht „wie `steady_hand_view`“ als Zeichen, sondern als echte, verkleinerte Szene
  mit der Kampf-Optik – der Spieler sieht genau, was er im Kampf bekommt.
- Der Ergebnis-Bildschirm des Boss-Kampfs bleibt, wie er ist (Talente wirken dort nicht, Boss-Kills gehen an den
  Feuerball).

**Von Claude Code entschieden:**
- Farben: Kettenblitz gelb (gewählt `(1, 0.84, 0.28)`) mit hellblauen wählbaren Talenten und Pfeilen
  `(0.62, 0.84, 1)` (Gewitter), Pulsschlag rosenrot (gewählt `(1, 0.28, 0.46)`) – klar getrennt vom orangen Feuerball.
- Wanderfunke wird beim Landen gezeichnet statt beim Wurf vorausgezeichnet (sonst zeigte der Blitz auf Stellen, an
  denen der Gegner längst nicht mehr steht).
- Implosion als nach innen laufende Welle statt eines eigenen Shaders; Zwillingspuls behält die Optik des Grundpulses
  (zwei Ringe sind die Form).
- Ein Zauber gilt als „bekannt“, sobald der Spieler seine Rune einmal hatte (wie die Leiste im Talente-Screen).
- Vorschau-Werte: 272 × 150 px (passt in den Infokasten auch bei 130 % UI-Größe), Maßstab 0,5.

**Simulationswerte:** keine geändert (nur Optik, Texte, Anzeige). Budget-Grenzen unberührt.

**Bildzeit** (`benchmark_condition_render`, 150 Gegner, 600 Bilder, 1920×1080): Kettenblitz vorher 6,71 ms, nachher
7,26 und 7,02 ms (zwei Läufe); Pulsschlag vorher 7,02 ms, nachher 7,40 und 7,36 ms. Der Zuwachs (bis +0,5 ms) liegt im
Abgleich, weit unter 16,6 ms. Der Benchmark wirkt den Grundzauber, nicht die Formen; Lawine und Brandung nicht eigens
gemessen.

**Bilder** (selbst angesehen, Temp-Ordner `%TEMP%/theendboss_screenshots/`): Talente-Screen mit Farben je Baum und
laufender Vorschau `e7_final_donnerkeil.png`, `e7_final_wanderfunke.png` (zwei einzeln gelandete Sprünge),
`e7_final_feuerwalze.png` (Halbkreis), `e7_final_implosion.png`, `e7_final_zwillingspuls.png`, stehendes Bild mit
„Animationen reduzieren“ `e7_still_gewitterwand.png` (Bahn); Ausschnitte der Vorschau je `crop_*.png`.
Regeln-Seite (verdeckt/offen) und Ergebnis-Bildschirm nur über Tests geprüft, nicht als Bild.

**Prüfpunkte im Spiel:**
1. Talente-Screen, Kettenblitz → Rang 4 anklicken: Über der Beschreibung läuft die Vorschau (Wanderfunke springt
   einzeln, Donnerkeil schlägt mehrmals ein, Gewitterwand zieht eine Bahn); kein Ton. Dasselbe beim Pulsschlag
   (Feuerwalze als Halbkreis, Implosion nach innen, Zwillingspuls zwei Ringe).
2. Einstellungen „Animationen reduzieren“: Die Vorschau steht still.
3. Glyphen: Kettenblitz gelb/hellblau, Pulsschlag rosenrot, Feuerball wie bisher.
4. Dungeon mit Kettenblitz + Wanderfunke gegen laufende Gegner: Die Sprünge treffen sichtbar dort, wo der Gegner
   gerade steht. Gewitterwand: leuchtende Bahn. Pulsschlag + Feuerwalze beim Laufen: Halbkreis zeigt nach vorn.
5. Regeln-Fenster (Esc) → Talente: Ein Zauber ohne je gefundene Rune zeigt „???-Talente“; seine Meisterkarten auf der
   Upgrade-Seite als „??? – Meisterkarte …“. Enzyklopädie gleich.
6. Lauf mit Feuerball als Hauptzauber und Kettenblitz/Pulsschlag im Stab: Am Ende stehen deren Kills, bei neuem Rang
   „…: neuer Rang N verfügbar!“.

**Akzeptanzkriterien Block A (PRD Abschnitt 11):**
- [x] 1. Kills mit Kettenblitz und Pulsschlag schalten Ränge im eigenen Baum frei, Feuerball unverändert
  (Etappe 1, Tests `test_mastery_*`).
- [x] 2. Beide Bäume haben acht Ränge, drei sichtbar verschiedene Formen (diese Etappe: eigene Optik je Form) und je
  Form Vertiefung und Meisterkarte (Etappen 4 und 6).
- [x] 3. Je Rang genau eine Option, Umskillen kostet Gold (Etappe 1, `MasteryCalc`).
- [x] 4. Der Talente-Screen zeigt je besessenem Zauber einen Baum mit eigener Akzentfarbe (Etappe 2 + Farben je Baum
  hier).
- [x] 5. Gemessene Stärke der Referenzfiguren unverändert (Power-Faktoren 1); der Budget-Test ist so grün wie vor
  Block A – rot sind nur die zwei bekannten Stab-Tests aus `test_reference_builds.gd` (Stab-Schaden, vor diesem PRD).

**Offen / Risiken für die nächsten Etappen:**
- Eigene Zeichen je Talent (40 + 2 Wurzeln) fehlen noch.
- `dungeon_world.gd`/`boss_arena.gd` unverändert; `dungeon_info_builder.gd` 901 Zeilen (vorher größer).
- Block B (Etappe 13) kann `TalentFormPreview` übernehmen, braucht aber je Zauber einen Zweig in `_build` und
  `_find_ability`.

### Etappe 8: Version 2 – Block B ausgeschrieben, Dopplungs-Prüfung, Etappen 9 bis 13 (05.12.2026)

**Stand:** reine Dokument-Etappe, kein Code. `docs/PRD_Talentbaeume_Zauber.md` ist auf **Version 2** gehoben und als
**„vorläufig freigegeben durch Claude Code im Auftrag, Daniels Prüfung steht aus“** markiert (Daniel hat die
Spielentscheidungen für die Nacht übertragen).

**Fertig:**
- Abschnitt 7 schreibt die vier Bäume aus: Frostlanze (Wege Kälte, Scherben, Wucht), Glutstrahl (Hitze, Schwenk,
  Standfest), Glutgeister (Meute, Opfer, Wächter), Runenmine (Sprengkraft, Minenfeld, Köder). Je Baum 20 Talente mit ID,
  Form, Voraussetzung, Startwerten und der Angabe, ob sie am gebundenen Zweitzauber wirken; Schwellen wie Block A
  (200 bis 15.000 Kills); je Form eine Meisterkarte mit zwei Stufen und eine neue Geltung (`Scope` 12 bis 15).
  Je Baum ein Abschnitt „Zusammenspiel“ mit den PRD-5-Runen, Runenwörtern, Berufungen (Frostweber, Seelenrufer,
  Runenmeister, Pyromant, Sturmrufer), Herdenführer und dem Zweitzauber.
- 7.0 gemeinsame Regeln: Rang 1 als Werte-Rang, IDs, eine Talent-Sammlung und eine Text-Resource je Baum, „nur Haupt“
  für Talente mit Abklingzeit, Leben, Blink, Stand oder Bewegung der Figur, „Nebentakt“ = `is_minor_tick` (neben dem Takt des Glutstrahls), Obergrenzen,
  Wechsel-Runen, Glyphen-Farben je Baum (Vorschlag).
- Mechaniken, die vor der Umsetzung am Code zu prüfen sind, tragen „(*)“ (Kälte ohne Schaden, Festhalten ohne
  Dungeon-Bosse, Laufziel der Lockrune, Erbe für Irrlicht-Kugeln, Beute für Sammelgeister). 7.5 ist an Namen und Texten
  der Configs geprüft, nicht am Code.
- 7.5 Dopplungs-Prüfung gegen Runen, Runenwörter, Verderbnis-Boni, Kunstwerke, Karten (`label`), Schlüsselknoten,
  Meisterschaften, Berufungen, Stabeigenschaften, Relikte, Feuerball- und Block-A-Talente.
- Namen per Skript gegen alle `display_name`, `notable_name`, `label`, `name`, `title` und `term` der Configs geprüft (88 neue Namen, keine
  Gleichheit, keine Überschneidung außer nie verdeckten Elementen, Tags und Begriffen und „Schwarm“/„Quell“, siehe Risiken;
  dabei „Kühlung“ in „Kühler Kopf“ umbenannt, weil es in „Unterkühlung“ steckt). Je Baum per
  Skript gezählt: 2/3/3/3/3/3/1/2 Optionen.
- Abschnitt 10: Etappen 9 bis 12 (je Zauber ein Baum, je in zwei Teilen: Ränge 1–3, dann 4–8 mit Karten) und 13 (Optik,
  Vorschau, Farben, Regeln-Fenster/Enzyklopädie) mit Klassen, Dateien, Grenzen und Prüfschritten. Abschnitte 0, 3,
  11 (neues Kriterium 7), 12 (A4 erledigt), 13 (Prüfliste für Daniel) angepasst; Abschnitt 5 hat einen Hinweis, dass
  die Block-A-Tabellen der Text von Version 1 sind und NOTES gilt.

**Bewusst anders als im PRD (Version 1):**
- **Fünf Formen geschärft**, weil sie Runen aus PRD 5 doppelten (Abschnitt 0 verbietet das): Eisspeer-Fächer läuft im
  Ziel zusammen statt auseinander (Mehrfachprojektile), Frostkern platzt in Kälte ohne Schaden (Glutbersten,
  Wintergrab), Prisma heizt je Nebenstrahl auf (Streulicht heizt nicht), Schweißbrenner ist ein Kegel (Bündelung macht
  nur schneller), Schwarm wächst mit Kills auf Zeit (Rudel, Geisterschar geben fest mehr Geister).
- **„Schwarm“ heißt „Geisterschwarm“:** „Schwarm“ ist schon ein Dungeon-Modifikator (`modifiers/swarm.tres`).
- **Leuchtfeuer** trifft je Runde einmal mit 5 Takten statt mit Dauer-Takten: Ein kreisender Strahl streift jeden
  Gegner nur etwa eine Zehntelsekunde, mit gewöhnlichen Takten käme kaum Schaden an.
- Zwei Talente beim Schreiben verworfen: „Fluchtspeer“ (Lanze beim Blink) und „Fluchtmine“ (Mine am Blink-Startpunkt)
  täten, was der Blink-Auslöser mit gebundenem Zauber schon tut; ersetzt durch Eisgeburt und Letzte Reserve. Vier reine
  Zahlen-Talente des Entwurfs (Scherben 90 %, Umkreis des Zersplitterns +50 %, Wand länger, Kegel breiter) ersetzt durch
  Glaseis, Frostsaat, Bruchkante und Vorgewärmt (Vorgabe: keine Talente, die nur Zahlen sind).
- Neuer Begriff **Nebentakt** (`is_minor_tick`) neben dem Takt des Glutstrahls; je Quelle steht, ob er kritisch sein
  kann und einen Zustand auflegt. Die Eiswand legt als einzige Fläche Kälte auf (Feuerpfützen legen keinen Brand).
- **Kälte ohne Schaden** (Reifbahn, Frostkern, Frostkaskade) trägt Frost statt NONE (Ausnahme zur Entscheidung „0 Schaden
  ist NONE“); die Kälte-Formel ist dafür noch nicht gelesen ((*), Etappe 9 prüft zuerst).

**Von Claude Code entschieden (bitte prüfen):**
- Rang 1 behält je Baum ein „+10 % Schaden“ (wie Glutkraft, Hochspannung, Glutdruck); alle anderen Talente ändern
  Verhalten. Glutkrallen (+10 %) steht damit neben Seelenband (+10 % Begleiter), wie Hochspannung neben Aufgeladen.
- Frostlanze: Wucht-Weg über das erste Ziel (Eisnagel hält 0,8 s, Nachsetzen gibt die halbe Abklingzeit bei schnellem
  Tod); Kälte-Talente tun mit Blitzwechsel nichts (Hinweis im Talente-Screen); Dampfstoß löscht Brand in einem Schlag
  (+50 %, zählt für die Frostlanze); Gletscher hält auch Elite fest, Dungeon-Bosse nie.
- Glutstrahl: Überhitzen bis +150 %, Plasmaflamme bis +200 % (+250 % mit Überhitzen); Kühler Kopf halbiert die
  Verlangsamung (Antwort auf „20 % langsamer“ aus PRD 5); Spektrum gibt den Nebenstrahlen die beiden fehlenden
  Elemente.
- Glutgeister: Koloss rechnet den Schaden aller Geister (Rudel macht ihn stärker statt zahlreicher); Irrlichter
  schießen mit +25 % Umkreis; Sammelgeister sammeln EP und Gold am Ort der Geister; Feuertaufe 200 % für den ersten
  Stoß jedes neuen Geists.
- Runenmine: Drei Antworten auf „Fernkämpfer laufen nicht auf Minen“ (Minenwurf, Lockrune, Fernzünder), je eine in
  einem Weg; Lockrune ist ein Laufziel, kein Zug (Strudel gewinnt); Dungeon-Bosse folgen ihr nicht.
- Unter-35-%-Talente (Notfrost, Letztes Geleit, Letzte Reserve) nutzen dieselbe Schwelle wie Letzter Schlag; mit „Am
  Abgrund“ gelten sie immer (gewollt, beim Balancing beachten).
- „Im Stand“ heißt wie bei der Ruhigen Hand „seit 0,5 s nicht bewegt“ (Verankert, Festbrennen, Eingegraben).
- Glyphen-Farben (Vorschlag, Etappe 13 mit `ui-ux-pro-max`): Frostlanze Eisweiß/Eisblau, Glutstrahl Weißglut/Orangerot,
  Glutgeister Geisterorange/Nebelviolett, Runenmine Bernsteinrot/Patina – jeweils mit einer zweiten Farbe weg vom
  Orange des Feuerballs.

**Simulationswerte:** keine geändert (kein Code; neue Talente zählen später mit Power-Faktoren 1 nicht zur Stärke).

**Prüfpunkte im Spiel:** keine – im Spiel ist nichts sichtbar. Zu prüfen ist das Dokument: `docs/PRD_Talentbaeume_Zauber.md`,
Abschnitt 7 (Tabellen 7.1 bis 7.4, Dopplungen 7.5) und Abschnitt 13 (Prüfliste). Die Zauber kann Daniel vorab über
die Dev-Leiste „Start-Zauber wechseln“ anspielen, um die Richtung der Wege zu beurteilen.

**Gesamtlauf:** kein `tools/check.ps1` (nur Dokumente geändert, kein Skript, keine `.tres`).

**Risiken für die nächsten Etappen:**
- Gdlint-Grenzen: `FireballFlight` (die Lanze fliegt mit ihm) und `PlayerVitals` stehen an der Grenze von 20 öffentlichen
  Funktionen und bekommen keine neue; Frostlanzen-Formen und Eiswand als eigene Klassen. `DungeonSpellcaster` 639 Zeilen,
  `UpgradeStrengthTexts` 958 (je Baum eine eigene Text-Resource), `dungeon_world.gd` 956 – Sammelgeister braucht die
  EP-/Gold-Kugeln über eine Hilfsklasse.
- Lockrune und Gletscher/Eiskerker greifen in die Bewegung der Gegner (`DungeonEnemy.move`, wie das Festhalten).
- Viele Treffer: Schweißbrenner (bis 8 je Takt), Geisterschwarm (bis 12 Geister), Lichterbrut, Kernsplitter – Grenzen
  stehen im PRD; Bildzeit in Etappe 13 mit den Formen messen.
- Enzyklopädie: „Schwarm“ (Modifikator) steckt in Geisterschwarm, „Quell“ (Knoten des Passivbaums) in Wärmequelle;
  in Etappe 13 gegen `kept_names` prüfen.
- Die Tests „Zauber ohne Baum“ laufen auf der Runenmine; ab Etappe 12 hat jeder Zauber einen Baum (Test-Pool nötig).
- Die Werte sind Startwerte ohne Spieltest der vier Zauber; Stärke ungemessen (zählen nicht zum Budget).

### Etappe 9: Frostlanze Ränge 1 bis 8, drei Formen, Vertiefungen, Meisterkarten (03.12.2026)

In zwei Teilen mit eigenen Commits (Teil 1: Ränge 1–3, Baum mit leeren Plätzen; Teil 2: Ränge 4–8 und Karten).

**Fertig:**
- Baum `frost_lance_mastery.tres` mit acht Rängen (200 / 1.000 / 2.000 / 3.500 / 5.500 / 8.000 / 11.500 / 15.000
  Kills), Startwerte aus PRD 7.1, Power-Faktoren 1, im `MasteryPoolConfig` nach dem Pulsschlag; Glyphe
  `frost_lance_glyph_layout.tres` in Eisweiß/Eisblau auf Nachtblau (Regel 14), ohne leere Plätze.
- Rang 1–3 (Teil 1): Eisdorn, Klirrkälte; Reifbahn, Glaseis, Eisnagel; Schockfrost, Splitterkette, Nachsetzen.
  `FrostLanceTalents` am Tally und an `EffectiveAbilityStats`; jede Lanze trägt eine `FrostLanceMark` an Geschoss
  und Treffern (`AbilityHit.lance`), `FrostLanceShots` (aus `DungeonFireballShots` herausgelöst) und
  `FrostLanceHitRules` (aus dem `DungeonHitApplier`) werten sie aus. Kälte ohne Schaden über
  `AbilityHit.cold_only_amount` (eigener Weg im Applier), Einfrieren ohne Kälte über `EnemyChill.freeze_now`,
  `freeze_count` erkennt ein neues Einfrieren, Eisnagel über `EnemyTalentMarks.nail` (mit Sperre), Nachsetzen über
  `FrostLanceFollowUp` im `FrostLanceStartSpell`.
- Rang 4–8 (Teil 2): Formen Eisspeer-Fächer (`FrostLanceForms.fan_plans` im `adapt` des Start-Zaubers), Gletscher
  und Frostkern; Sternfächer, Bruchkante, Kernsplitter; Ewiges Eis (`EnemyChill.immunity_override_ms`), Dampfstoß,
  Frostsaat; Meisterkarte; Eisgeburt, Notfrost. Wände, Ringe, Kristalle, Frostkaskaden und Lanzen der Eisgeburt liegen
  in `FrostLanceGround` (Feld neben `EmberPuddleField`, öffentliche Variable `DungeonFireballShots.lance_ground`);
  der Wurf mit seinen Grenzen ist `FrostLanceMark.Cast`. `TargetCandidate.is_frozen`, `AbilityHit.is_core_cold`
  und `freezes_now` sind neu.
- Meisterkarten Polarwind, Eiskerker, Frostkaskade in `dungeon_abilities.tres` (selten, zwei Stufen, verlangen Form +
  `lance_meisterkarte`), Geltung `AbilityUpgradeOption.Scope.FROST_LANCE` (12, am Ende).
- 21 neue Effekte in `src/config/mastery/effects/` (je mit `validate()`, Frost-Talente mit
  `get_required_element` → Talente-Screen „Wirkt nicht mit …“). Texte in `FrostLanceTalentTexts` (Ränge 1–3) und
  `FrostLanceFormTexts` an `FrostLanceTalentTexts.forms` (Grenze von 20 öffentlichen Funktionen).
- Regeln-Fenster und Enzyklopädie: fünfter Abschnitt „Frostlanze-Talente“ kommt aus dem `TalentInfoBuilder`, die
  Karten stehen von selbst bei den Upgrades; verdeckt ohne Rune wie die anderen Bäume.
- Tests: `test_frost_lance_talents` (14), `test_frost_lance_forms` (18: je Form, Grenzen Fächer 15/25, Wände 3,
  Kernsplitter 6, Kaskade 4, Eisgeburt 2/s, Frostsaat 3, Blitzwechsel), `test_frost_lance_tree` (13),
  `test_frost_lance_master_cards` (5), gebundene Lanze in `test_dungeon_spell_trees` (+2: Klirrkälte ohne
  Nachsetzen; Form ohne Notfrost), `test_dungeon_info_talents*` (fünf Abschnitte), `test_ability_upgrade_option`
  (Geltung 12), Kartenlisten in `test_dungeon_abilities_config` und `test_upgrade_strength_texts`, `HIT_SOURCES`
  (`frost_lance_ground.gd`, `frost_lance_hit_rules.gd`). Teil 1 rot vorher (fehlende Klassen); in Teil 2 entstanden
  die Tests neben der Logik und liefen beim ersten Lauf grün, rot war nur das Festhalten nach einem langen Bild
  (Nachtrag, siehe unten). Geprüft ist Teil 2 an `DungeonFireballShots` und `DungeonHitApplier`; einen Test durch die
  Welt gibt es nur für die gebundene Lanze.

**Bewusst anders als im PRD:**
- Eisspeer-Fächer fliegt nicht „im Bogen“: Die Lanzen fliegen nacheinander (0,1 s) auf derselben Bahn und treffen so
  dasselbe Ziel; der Bogen ist Optik für Etappe 13.
- Zeitzünder mit Form: Die steckende Lanze wirkt beim Explodieren ohne Form (keine Wand am Ort, kein Frostkern mit der
  Explosion). Grund: Die Ladung kennt die Form nicht; ein eigener Weg hätte `DungeonFireballShots` vergrößert. Offen.
- „Dungeon-Bosse nie“ (Eisnagel, Gletscher): Der Dungeon hat keine Bosse (`EnemyDef` kennt keine), also keine Ausnahme.
- Geteilte Teile (Querschläger, Splitter des Feuerballs) tragen keine Lanzen-Talente (`split_on_bounce` kopiert die
  Marke nicht).
- Frostweber, Eispanzer: Er füllt sich, wenn ein Treffer mit Schaden sein Ziel einfriert (`on_landed`). Notfrost tut
  das (es friert am Lanzentreffer ein); Schockfrost (Mitgefrorene), Frostkern und Frostkaskade (Kälte ohne Schaden) und
  die Kristalle der Frostsaat füllen ihn **nicht** (PRD: sie sollen). Grund: Der Weg ohne Schaden läuft nicht durch die
  Regeln der Figur; anbinden in einer späteren Etappe.
- Bruchkante: Die Festgehaltenen sind nicht eingefroren; ihr Zersplittern ist kein Auftauen und löst daher keinen
  Scherbenregen aus (PRD: soll). Die Scherben selbst, Splitterkette und Frostsaat wirken.

**Von Claude Code entschieden:**
- Kälte ohne Schaden (Reifbahn, Frostkern, Frostkaskade) rechnet vom Schaden des Lanzentreffers vor den Faktoren des
  Gegners, danach Versengen und Elementfaktor, ohne Krit und Zuschläge; Frost, `is_minor_tick`, kein Lebensraub.
- Reifbahn zählt nur Gegner seitlich der schon geflogenen Strecke (wer vor der Lanze steht, noch nicht), einmal je Lanze.
- Glaseis nur an vollen Treffern ohne Lanzen-Marke und nur für dieselbe Einfrierung (`freeze_count`); Mitgefrorene des
  Schockfrosts zählen als von der Lanze eingefroren. Glaseis-Scherben gehören der Frostlanze und teilen das Budget der
  Splitterkette der einfrierenden Lanze. Eisnagel ist kein Frost-Talent (wirkt auch mit Blitzwechsel).
- Nachsetzen kürzt die halbe **restliche** Abklingzeit, einmal je Wurf, nur am Hauptzauber; Zeitzünder-Explosionen
  setzen kein erstes Ziel.
- Fächer: 45 % je Lanze (ein Fächer 135 %), kein Durchschlag auch mit Durchbohren; mit Mehrfachprojektilen/Feuerring
  je Geschoss ein Fächer, die Obergrenze schneidet hinten ab. Jede Lanze hat ihr eigenes erstes Ziel (Eisnagel mit
  Sperre, Notfrost). Zwillingsfeuer und Relikte schießen ebenfalls Fächer, aber ohne Polarwind-Verbund.
- Gletscher: Mit der Form endet die Lanze an ihrer Reichweite (750; sonst fliegt sie bis zum Rand der Welt), am letzten
  Durchschlag oder am Rand. Festhalten über `EnemyTalentMarks.hold_remaining_ms` (laufen nicht, greifen an, Elite auch)
  bis die Wand schmilzt, jedes Bild neu für alle, deren Kreis sie berührt (die Horde lässt das Festhalten vor den
  Treffern des Bildes ablaufen; ein kürzeres Halten ließ sie nach einem langen Bild einen Schritt gehen). Wer
  weggestoßen wird, bleibt bis zum Schmelzen stehen. Der erste Nebentakt kommt im ersten Bild, dann alle 0,5 s; 15 % des
  gewürfelten Lanzentreffers (ein Krit der Lanze steckt also drin, der Takt würfelt keinen), Element der Lanze.
- Eiskerker: Ring um das Ende der Bahn (beim letzten Durchschlag das Ziel), hält jeden im Ring oder am Rand.
- Bruchkante: Anteil des Zersplitterns der Config (60 %) vom Lanzentreffer, Scherben im Umkreis 120.
- Frostkern: nur am ersten Treffer, nur als Frost. Kernsplitter nur an Gegnern, die **vor** der Kälte schon eingefroren
  waren (Schaden = Treffer am Ziel × 60 %); Frostkaskade-Kerne zählen auch als Frostkern (Kernsplitter, weitere
  Kaskaden), beides innerhalb der Grenzen je Wurf.
- Ewiges Eis gilt für jede Einfrierung durch die Lanze (auch Schockfrost, Notfrost, Kristall); friert eine andere Quelle
  ihn ein, gilt wieder der Schutz der Regeln.
- Dampfstoß nur an vollen Treffern der Lanze (nicht Scherben, Takte, Kälte ohne Schaden), als Brand-Takt mit Element
  Frost, Lebensraub-Anteil des Brandes.
- Frostsaat: Umkreis des Kristalls 16 (PRD nennt keinen); jedes Zersplittern mit Marke der Lanze legt einen (auch Glaseis,
  Splitterkette, Kernsplitter, Bruchkante); der Zersplitterte selbst und Eingefrorene lösen ihn nicht aus.
- Eisgeburt: erkannt an den Toten, die die Horde meldet (`EnemyDeath.enemy_id`, `FrostLanceGround.note_deaths`; ein
  fliehender Schatz-Goblin zählt nicht, Nachtrag vom 05.12.), wenn er im letzten Bild eingefroren war. Lanze mit 50 %
  von `damage_per_hit` des letzten Wurfs, eigener Krit-Wurf, ohne Form, ohne Projektil-Runen, Durchschlag der Config,
  ohne Reichweitengrenze zum nächsten Gegner; ihre Kills zählen für die Frostlanze.
- Notfrost: die Schwelle gilt beim Wurf; Elite halb so lang über die Regeln der Zustände.
- Polarwind: Drehrate 720 °/s (PRD nennt keine); die übrigen Lanzen suchen nur Gegner vor sich, das zersplitterte Ziel
  gilt für sie als getroffen (kein „Fehlschuss“, keine Meisterschaft „Volltreffer“).
- Stufe 1 und 2 der Karten zählen beide; der größere Wert gilt.

**Simulationswerte:** unverändert (die Balancing-Simulation rechnet nur Feuerball-Talente; Frostlanzen-Talente zählen
nicht zur Spielerstärke). Budget-Grenzen unberührt.

**Prüfpunkte im Spiel** (Stab mit Frostlanze als Hauptzauber, Talente → Frostlanze, Debug „+200 Kills“ bis 15.000):
1. Baum mit acht Rängen in Eisweiß/Eisblau, keine leeren Kreise; Rang 7 „Meisterkarte“ ist mit der Freischaltung
   gewählt. Tooltips nennen die Werte; mit Blitzwechsel zeigen die Frost-Talente „Wirkt nicht mit …“.
2. Klirrkälte/Reifbahn: Gegner frieren schneller ein, auch neben der Bahn. Glaseis: von der Lanze Eingefrorene
   zersplittern an Karten-Treffern. Eisnagel: das erste Ziel bleibt kurz stehen. Schockfrost: Gruppen frieren mit ein.
3. Eisspeer-Fächer: drei Lanzen kurz nacheinander auf dasselbe Ziel; die zweite zersplittert es oft.
4. Gletscher und Eiskerker: Gegner bleiben am Ende der Bahn stehen und nehmen Takte – **die Wand und der Ring sind noch
   unsichtbar** (Optik in Etappe 13), ebenso die Kristalle der Frostsaat. Die Lanze fliegt mit Gletscher nur 750 weit.
5. Frostkern: um das Ziel werden Gegner blau (Kälte), ohne Zahlen. Kernsplitter/Frostkaskade: Ketten aus Splittern.
6. Dampfstoß: mit einem brennenden Gegner (Feuer-Karte) eine große Brandzahl, das Feuer erlischt.
7. Eisgeburt: aus sterbenden Eingefrorenen fliegen Lanzen. Notfrost: unter einem Drittel Leben friert jede Lanze ein.
8. Level-ups: die Meisterkarte der Form (Polarwind, Eiskerker, Frostkaskade) nur mit der Frostlanze als Hauptzauber.
9. Im Boss-Kampf ändert sich nichts.

**Gesamtlauf:** `tools/check.ps1` (gdformat, gdlint sauber): 11652 Tests, 11646 grün, 2 rot (die bekannten in
`test_reference_builds.gd`), 4 riskant/ausstehend. `dungeon_world.gd` (956) und `boss_arena.gd` (959) unverändert,
`dungeon_fireball_shots.gd` 486 → 506 Zeilen (nur Aufrufe der Hilfsklassen), `FireballFlight` und `PlayerVitals` ohne
neue Funktion, kein neues Spielstand-Feld.

**Nachtrag (nach dem Gesamtlauf, nur mit den betroffenen Testdateien geprüft):** Die Wand hält bis zu ihrem Schmelzen
statt zwei Bilder (Test: Festhalten übersteht ein dreifach langes Bild). Der gebundene Zauber lässt seine Geschosse
jedes Bild laufen (`DungeonBoundCaster.advance`), seine Wände, Kristalle und Eisgeburt wirken also auch.

### Etappe 10: Glutstrahl Ränge 1 bis 8, drei Formen, Vertiefungen, Meisterkarten (03.12.2026)

In zwei Teilen mit eigenen Commits (Teil 1: Ränge 1–3, Baum mit leeren Plätzen; Teil 2: Ränge 4–8 und Karten).

**Fertig:**
- Baum `ember_beam_mastery.tres` mit acht Rängen (200 / 1.000 / 2.000 / 3.500 / 5.500 / 8.000 / 11.500 / 15.000
  Kills), Startwerte aus PRD 7.2, Power-Faktoren 1, im `MasteryPoolConfig` nach der Frostlanze; Glyphe
  `ember_beam_glyph_layout.tres` in Weißglut/Orangerot auf dunkler Glut (Regel 14), ohne leere Plätze.
- Rang 1–3 (Teil 1): Glutfaden, Fernglut; Überhitzen, Übersprung, Verankert; Glutausbruch, Streifglut, Festbrennen.
  `EmberBeamTalents` am Tally und an `EffectiveAbilityStats` (auch in `with_damage_factor`). Die Hitze des
  `EmberBeamChannel` zählt jetzt Stufen mit Grenzen für die Talente (`max_heat_percent`, `overheat_percent`,
  `overheat_rate`, `switch_keep_share`, `is_heat_full`, `add_heat_step`, `fill_heat`); ohne Talent wie vorher, der
  Boss-Kampf ist unverändert. Geometrie in `EmberBeamForms` (Linie, Umkreis, Kegel, kreisender Strahl).
- Rang 4–8 (Teil 2): Formen Prisma, Schweißbrenner, Leuchtfeuer (`EmberBeamBeacon`); Brechung, Vorgewärmt, Gegenlicht;
  Hitzeschild, Kühler Kopf, Funkenhitze; Meisterkarte; Funkenschritt, Wärmequelle. Talente der Figur wirken nur am
  Hauptzauber (`EmberBeamStartSpell.is_main`, setzt der `DungeonSpellcaster`). Hitzeschild geht in den Schadensfaktor
  der Figur (`_get_guard_factor`), die Wärmequelle heilt über den `DungeonSpellcaster` (`take_heal_percent`).
- Meisterkarten Spektrum, Plasmaflamme, Feuermühle in `dungeon_abilities.tres` (selten, zwei Stufen, verlangen Form +
  `beam_meisterkarte`), Geltung `AbilityUpgradeOption.Scope.EMBER_BEAM` (13, am Ende).
- 21 neue Effekte in `src/config/mastery/effects/` (je mit `validate()`). Texte in `EmberBeamTalentTexts` (Ränge 1–3) und
  `EmberBeamFormTexts` an `EmberBeamTalentTexts.forms`; `upgrade_strength_texts.gd` 962 → 966 Zeilen.
- Der gebundene Strahl bekommt alle Gegner (Prisma, Brenner, Streifglut, Glutausbruch und Leuchtfeuer brauchen sie) und
  hält sein Ziel über `EmberBeamStartSpell.focus_id` (vorher: Liste nur mit dem Ziel); das Verhalten ohne Talente ist
  dasselbe.
- Regeln-Fenster und Enzyklopädie: sechster Abschnitt „Glutstrahl-Talente“ aus dem `TalentInfoBuilder`, die Karten stehen
  von selbst bei den Upgrades; verdeckt ohne Rune wie die anderen Bäume.
- Tests: `test_ember_beam_talents` (8), `test_ember_beam_forms` (13: Prisma mit eigener Hitze, Grenzen 4/5 mit
  Streulicht, Spektrum, Kegel und Grenze 8, Vorgewärmt, Plasmaflamme, Leuchtfeuer einmal je Runde, Gegenlicht,
  Feuermühle, Hitzeschild, Kühler Kopf, Funkenhitze 2/s, Funkenschritt, Wärmequelle), `test_ember_beam_tree` (13),
  `test_ember_beam_master_cards` (5), `test_dungeon_ember_beam_forms` (2, durch Spellcaster und gebundenen Caster),
  `test_dungeon_spell_trees` (+2: gebundener Strahl mit Glutfaden ohne Verankert; Fernglut durch die Welt),
  `test_dungeon_info_talents*` (sechs Abschnitte), `test_ability_upgrade_option` (Geltung 13), Kartenlisten. Rot vorher
  waren `test_ember_beam_talents` und `test_ember_beam_forms` (fehlende Klassen) und `test_dungeon_ember_beam_forms`
  (Ränge 4–8 fehlten in der `.tres`); die Config-Tests (Baum, Karten, Regeln-Seite) entstanden nach den `.tres` und
  liefen beim ersten Lauf grün.

**Bewusst anders als im PRD:**
- Der Hinweis im Talente-Screen „mit Leuchtfeuer kürzt Bündelung nur die Reichweite“ fehlt noch (Etappe 13, mit der
  Vorschau der Formen). Bündelung wirkt mit Leuchtfeuer wie beschrieben (nur Reichweite).
- Kegel und Leuchtfeuer haben keine eigene Optik: Die Anzeige zieht je Gegner im Kegel bzw. je kreisendem Strahl eine
  Linie wie bisher (Shader und Partikel in Etappe 13).
- Mit Leuchtfeuer wirken die Talente, die ein Ziel oder Hitze brauchen, nicht (Überhitzen, Übersprung, Verankert,
  Glutausbruch, Streifglut, Festbrennen, Hitzeschild, Funkenhitze, Funkenschritt); der Talente-Screen sagt das nicht.
  Folge aus dem PRD: Mit Leuchtfeuer hat Rang 6 keine wirksame Wahl (Hitzeschild und Funkenhitze brauchen Hitze,
  Kühler Kopf ist ohne Verlangsamung leer), in Rang 8 wirkt nur die Wärmequelle. Vorschlag für Daniel: Verankert
  verkürzt mit Leuchtfeuer die Runde, Hitzeschild/Funkenhitze bekommen eine Leuchtfeuer-Fassung.
- Schweißbrenner mit Streulicht: Die Nebenstrahlen der Rune nehmen die Gegner am Ziel, die fast immer auch im Kegel
  stehen; sie nehmen dann einen Nebentakt der Rune und einen des Kegels (Dopplung mit der Rune, nicht abgefangen).

**Von Claude Code entschieden:**
- „Volle Hitze“ (Glutausbruch, Hitzeschild, Wärmequelle) heißt +100 % der Config, auch mit Überhitzen und Plasmaflamme.
  Funkenschritt füllt bis dorthin; mehr bleibt.
- Überhitzen: über der vollen Hitze eine Stufe je 1 s (Tempo × 500/1000, mit Bündelung und Brenner multipliziert).
  Übersprung halbiert die Stufen (gedeckelt, also halbe Hitze). Vorgewärmt behält 100 % und wählt beim Wechsel zuerst
  den nächsten Gegner aus dem Kegel des letzten Bilds.
- Stand (Verankert, Festbrennen): die Figur stand im letzten Bild an derselben Stelle, seit 0,5 s. Festbrennen setzt
  an jedem Takt im Stand 40 % für 300 ms (`AbilityHit.slow_percent`, die stärkere Verlangsamung gilt).
- Glutausbruch: Umkreis 90 plus Radius des Gegners, das Ziel mit, Schaden = Takt mit Hitze × 5, eigener Krit-Wurf, voller
  Treffer, einmal je Ziel und Lauf.
- Streifglut: Gegner, deren Kreis die 24 px breite Linie berührt (ohne Ziel), die nächsten zuerst, höchstens 6; Takt
  ohne Hitze × 30 %, Nebentakt ohne Krit; wirkt auch mit Prisma und Brenner.
- Prisma: Die Nebenstrahlen des Prismas nehmen die nächsten Gegner am Ziel, danach die der Rune Streulicht (ohne
  Hitze, eigener Anteil). Hitze je Nebenziel bis +100 % (kein Überhitzen, keine Plasmaflamme); ein neues Nebenziel
  beginnt bei 0. Spektrum färbt nur die Nebenstrahlen des Prismas (Reihenfolge: die beiden fremden Elemente, dann das
  eigene), Stufe 2 hebt sie auf 50 %.
- Schweißbrenner: Kegel nach dem Winkel zum Ziel plus dem halben Winkel des Gegnerkreises, in Reichweite plus Radius,
  die nächsten zuerst, höchstens 7 neben dem Ziel. Bündelung und Fernglut gelten auch für ihn.
- Leuchtfeuer: Ein Strahl trifft denselben Gegner frühestens nach ¾ Runde wieder (`EmberBeamBeacon.LOCKOUT_SHARE`, kein
  Spielwert). Die Runde wird mit `cooldown_ms / base_cooldown_ms` kürzer, Feuermühle Stufe 2 nimmt die kürzere. Er
  brennt, solange ein Gegnermittelpunkt in Reichweite ist; Würfe (jede volle Sekunde) laufen weiter (Aderlass,
  Auslöser), jeder Treffer ist voll. Feuermühle stößt quer zum Strahl in Drehrichtung.
- Funkenhitze: nach einer Stufe 500 ms Sperre (2 je Sekunde). Wärmequelle zählt ab dem zweiten Bild auf demselben Ziel;
  mit Leuchtfeuer jede Sekunde, in der mindestens ein Treffer fiel.
- Stufe 1 und 2 der Karten zählen beide; der größere Wert gilt (wie bei der Frostlanze).

**Simulationswerte:** unverändert (die Balancing-Simulation rechnet nur Feuerball-Talente; Glutstrahl-Talente zählen
nicht zur Spielerstärke). Budget-Grenzen unberührt.

**Prüfpunkte im Spiel** (Stab mit Glutstrahl als Hauptzauber, Talente → Glutstrahl, Debug „+200 Kills“ bis 15.000):
1. Baum mit acht Rängen in Weißglut/Orangerot, keine leeren Kreise; Rang 7 „Meisterkarte“ ist mit der Freischaltung
   gewählt; Tooltips nennen die Werte.
2. Fernglut: der Strahl greift weiter. Überhitzen: die Zahlen steigen nach voller Hitze langsam weiter. Übersprung: nach
   einem Kill beginnt der nächste Gegner nicht kalt. Verankert/Festbrennen: still stehen → schnellere Zahlen, das Ziel
   wird langsam.
3. Glutausbruch: bei voller Hitze einmal eine große Zahl um das Ziel. Streifglut: kleine Zahlen an Gegnern zwischen dir
   und dem Ziel.
4. Prisma: zwei (Brechung drei) weitere Strahlen, deren Zahlen eigenständig steigen; Spektrum färbt deren Zustände
   (Kälte, Schock).
5. Schweißbrenner: kurze Reichweite, Gegner im Kegel nehmen Zahlen wie das Ziel; die Hitze steigt doppelt so schnell;
   Plasmaflamme bis +200 %.
6. Leuchtfeuer: Strahlen kreisen um die Figur, die Figur ist nicht langsamer; Gegenlicht zwei Strahlen; Feuermühle
   schiebt Gegner im Kreis. **Optik ist nur die bisherige Linie.**
7. Hitzeschild (weniger Schaden bei voller Hitze), Kühler Kopf (schneller beim Strahlen), Funkenschritt (nach Blink sofort
   heiß), Wärmequelle (Lebensbalken steigt beim Halten).
8. Level-ups: die Meisterkarte der Form (Spektrum, Plasmaflamme, Feuermühle) nur mit dem Glutstrahl als Hauptzauber.
9. Im Boss-Kampf ändert sich nichts.

**Gesamtlauf:** `tools/check.ps1` (gdformat, gdlint sauber): 11695 Tests, 11689 grün, 2 rot (die bekannten in
`test_reference_builds.gd`), 4 riskant/ausstehend. `dungeon_world.gd` (956) und `boss_arena.gd` (959) unverändert,
`ember_beam_start_spell.gd` 212 → 598 Zeilen, `dungeon_spellcaster.gd` 645 → 652, kein neues Spielstand-Feld. Der
erste Lauf brach an gdlint ab (Testdatei der Frostlanze mit 21 öffentlichen Funktionen nach dem Nachtrag zur
Eisgeburt); behoben im Commit „Etappe 9: Nachtrag – Test der Eisgeburt … zusammengelegt“.


### Etappe 11: Glutgeister Ränge 1 bis 8, drei Formen, Vertiefungen, Meisterkarten (03.12.2026)

Vorweg ein eigener kleiner Commit **Nachbesserung 10** (Glutstrahl, Logik und Config getrennt):
- (a) Schweißbrenner mit Streulicht: Ein Gegner im Kegel nimmt je Takt nur noch einen Treffer (der Nebenstrahl der Rune
  überspringt Gegner im Kegel; der Kegel-Nebentakt mit der Hitze des Ziels bleibt).
- (b) Teilweise: Hitzeschild wirkt mit Leuchtfeuer, solange es kreist (Leuchtfeuer kennt keine Hitze); die Beschreibung
  nennt das. Damit hat Rang 6 mit jeder Form eine wirksame Wahl. **Offen (Prüfpunkt für Daniel):** Kühler Kopf,
  Funkenhitze und Funkenschritt bleiben mit Leuchtfeuer wirkungslos, Rang 8 hat mit Leuchtfeuer weiter nur die
  Wärmequelle; der Vorschlag „Verankert verkürzt mit Leuchtfeuer die Runde“ ist nicht umgesetzt (eigene Mechanik, nicht
  klein).

**Fertig:**
- Baum `ember_spirits_mastery.tres` mit acht Rängen (200 / 1.000 / 2.000 / 3.500 / 5.500 / 8.000 / 11.500 / 15.000
  Kills), Startwerte, Formen (rund/eckig) und Voraussetzungen aus PRD 7.3, Power-Faktoren 1, im `MasteryPoolConfig` nach
  dem Glutstrahl; Glyphe `ember_spirits_glyph_layout.tres` in Geisterorange (gewählt) / Nebelviolett (wählbar) auf
  dunklem Violett (Regel 14), ohne leere Plätze.
- Ränge 1–3: Glutkrallen (`DamageBonusEffect`), Langlebig; Jagdfieber, Brandopfer, Schutzgeist; Weiterjagen, Trauerglut,
  Geisterwacht. `EmberSpiritsTalents` am Tally und an `EffectiveAbilityStats` (auch in `with_damage_factor`).
- Ränge 4–8: Formen Geisterschwarm, Koloss, Irrlichter; Übermacht, Stampfen, Zwielicht; Sammelgeister, Feuertaufe,
  Glutfährte; Meisterkarte; Geistersprung, Letztes Geleit. Meisterkarten Funkenmeer, Titan, Lichterbrut in
  `dungeon_abilities.tres` (selten, zwei Stufen, verlangen Form + `spirits_meisterkarte`), Geltung
  `AbilityUpgradeOption.Scope.EMBER_SPIRITS` (14, am Ende).
- `EmberSpiritPack` (geteilt mit dem Boss-Kampf, neue Teile ohne Talent aus): Geister auf Zeit für den Schwarm, „frisch“
  für die Feuertaufe, `shorten` (Brandopfer), `bring_forward` (Jagdfieber), `ready_now` (Geistersprung).
  `EmberSpiritOrbs` (neu): Glutkugeln der Irrlichter mit Zielsuche, Irrlichter der Lichterbrut.
  `EmberSpiritsStartSpell` 218 → 663 Zeilen; ohne Talente verhält er sich wie vorher (alte Tests grün).
- Kills kommen über `note_deaths` an (Spellcaster und gebundener Caster reichen `_on_enemies_died` weiter).
  Geisterwacht im Schadensfaktor der Figur (`_get_guard_factor`), Letztes Geleit heilt über `take_heal_percent`.
  Sammelgeister: `ExpOrbField.pull_near` für EP- und Gold-Kugeln; `dungeon_world.gd` gibt nur die Beute mit (eine
  Zeile an Ort und Stelle geändert, 956 Zeilen bleiben).
- 21 neue Effekte in `src/config/mastery/effects/` (je mit `validate()`), Texte in `EmberSpiritsTalentTexts` und
  `EmberSpiritsFormTexts`; `upgrade_strength_texts.gd` 966 → 970 Zeilen.
- Regeln-Fenster und Enzyklopädie: siebter Abschnitt „Glutgeister-Talente“ aus dem `TalentInfoBuilder`, Karten bei den
  Upgrades, verdeckt ohne Rune wie die anderen Bäume. Die neuen Namen kommen in den übrigen Texten der Configs nicht
  vor (per Suche). Nicht geprüft: ob ein verdeckbarer Name (z. B. der Dungeon-Modifikator „Schwarm“) in
  „Geisterschwarm“ verdeckt würde; die Prüfung von „Schwarm“/„Quell“ (`kept_names`) bleibt wie im PRD bei Etappe 13.
- Tests: `test_ember_spirits_talents` (9), `test_ember_spirits_forms` (14), `test_ember_spirits_tree` (10),
  `test_ember_spirits_master_cards` (5), `test_dungeon_world_ember_spirits_forms` (3: echter Kill ruft einen Geist
  des Schwarms, Koloss kreist allein, Kugeln treffen), `test_dungeon_spell_trees` (+2: gebundener Geist mit Langlebig
  6 → 8 s; gebundener Geist als Koloss trifft im Umkreis), `test_dungeon_info_talents*` (sieben Abschnitte, Glutgeister verdeckt), `test_ability_upgrade_option`
  (Geltung 14), Kartenlisten. **Reihenfolge ehrlich:** Die Domain-Tests der Etappe 11 entstanden nach der Logik (nicht
  rot vorher gesehen); die Config-Tests nach den `.tres`. Rot vorher waren nur die Tests der Nachbesserung 10.

**Bewusst anders als im PRD:**
- Weiterjagen: einmal je Kill eines Stoßes (PRD: einmal je Geist und Takt); praktisch gleich, weil ein Geist je Takt
  einmal stößt, nur der Koloss kann mit einem Stoß mehrere töten und dann mehrfach weiterjagen.
- Glutfährte: Linie von der Figur zum Ziel (PRD: Geist → Ziel); die Bahn der Geister ist nur Anzeige.
- Sammelgeister: Kugeln im Umkreis 80 um den **Ort jedes Stoßes**, 0,6 s lang (neuer Wert `hold_ms`), statt um die
  kreisenden Geister (die kreisen eng um die Figur, das wäre fast der Magnet).
- Irrlichter: Die Kugeln starten an der Figur, nicht aus der Bahn, und sind **unsichtbar** (nur Schadenszahlen; Optik
  in Etappe 13). Die Lichterbrut-Irrlichter sind ebenfalls unsichtbar.
- Gebundener Koloss: Schaden mal Zahl der ausgelösten Geister (bis 2), nicht „kleiner Koloss mit 1 Geist“.
- Commits: die Logik der Ränge 1–8 in einem Commit, nicht in Teil 1 und Teil 2 getrennt (die Formen hängen am selben
  Umbau des Start-Zaubers).

**Von Claude Code entschieden:**
- Kill-Reaktionen (Jagdfieber, Weiterjagen, Schwarm, Zwielicht) kommen ein Bild später: Ein Kill zählt, wenn diese
  Geister den Gegner zuletzt getroffen haben und der Tod den Glutgeistern gehört (Brand-Kills eingeschlossen).
- Geisterschwarm: Jeder Kill irgendeines Treffers aus dem Baum ruft einen Geist auf Zeit; er stößt mit dem Takt der
  übrigen, lebt 6 s × Langlebig (Opferglut kürzt diese eigenen 6 s nicht), Brandopfer kostet auch ihn je Stoß Zeit; beim
  Erlöschen gelten Explosionen, Trauerglut, Funkenmeer.
- Koloss: Schaden = Zahl der Geister × Stoß (der Preis von Rudel steckt schon im Stoß); Umkreis mit dem AOE-Faktor; Erbe
  wirkt weiter um das Ziel. Titan = Neubildung ohne Wartezeit.
- Irrlichter: Kugeln suchen ihr Ziel, treffen den ersten Gegner auf dem Weg; Erbe (Durchbohren, Glutbersten) wirkt am
  Aufschlag, Schnelle Geschosse erhöhen das Tempo; nach dem Doppelten der Startstrecke verlöschen sie (kein Spielwert).
  Zwielicht-Kugeln fliegen im Umkreis der Geister weiter. Lichterbrut-Kugeln sind volle Treffer mit eigenem
  Krit-Wurf, lösen aber nichts aus (kein Erbe, kein Zwielicht, keine weitere Brut).
- Glutfährte: Nebentakte ohne Krit. Die Faktoren Brandopfer, Trauerglut, Feuertaufe (×2) und Übermacht
  multiplizieren sich alle.
- Sammelgeister gilt auch für gebundene Geister. Brandopfer kostet gebundene Geister keine Zeit (die verwaltet
  `TriggeredSpirits`), Trauerglut zählt ihr Erlöschen nicht.
- Funkenmeer Stufe 2 und Titan Stufe 2: beide Stufen zählen, der größere Wert gilt (wie bei den anderen Bäumen).
- Geisterwacht zählt die Geister im Pack plus die ausgelösten des gebundenen Zaubers.

**Simulationswerte:** unverändert (die Balancing-Simulation rechnet nur Feuerball-Talente; Glutgeister-Talente zählen
nicht zur Spielerstärke). Budget-Grenzen unberührt.

**Prüfpunkte im Spiel** (Stab mit Glutgeistern als Hauptzauber, Talente → Glutgeister, Debug „+200 Kills“ bis 15.000):
1. Baum mit acht Rängen in Geisterorange/Nebelviolett, keine leeren Kreise; Tooltips nennen die Werte.
2. Langlebig: Geister bleiben länger; Brandopfer: größere Zahlen, Geister verschwinden früher; Trauerglut: danach
   größere Zahlen; Schutzgeist: nahe Gegner werden weggestoßen; Geisterwacht: weniger Schaden an der Figur.
3. Jagdfieber/Weiterjagen: nach einem Kill schneller bzw. eine zweite kleinere Zahl beim nächsten Gegner.
4. Geisterschwarm: im Gedränge mehr Geister (sichtbar), die nach 6 s verschwinden; Übermacht: steigende Zahlen am Ziel.
5. Koloss: nur ein Geist, große Zahl, Treffer im Umkreis; Stampfen schiebt weg; Titan: kein Verschwinden.
6. Irrlichter: **Kugeln sind nicht zu sehen**, nur die Zahlen; Zwielicht, Lichterbrut ebenso.
7. Sammelgeister: Kugeln am Ort der Stöße fliegen zur Figur. Feuertaufe: erster Stoß groß. Glutfährte: kleine Zahlen
   zwischen Figur und Ziel.
8. Geistersprung: nach dem Blink sofort Stöße; Letztes Geleit: unter 35 % Leben steigt der Balken beim Stoßen.
9. Level-ups: die Meisterkarte der Form nur mit den Glutgeistern als Hauptzauber. Boss-Kampf unverändert.
10. Glutstrahl mit Leuchtfeuer: Hitzeschild wirkt jetzt; Kühler Kopf, Funkenhitze, Funkenschritt weiter wirkungslos.

**Zeilen:** `dungeon_world.gd` 956 und `boss_arena.gd` 959 unverändert, `dungeon_spellcaster.gd` 652 → 680,
`dungeon_bound_caster.gd` 351 → 363, `ember_spirit_pack.gd` 122 → 206; kein neues Spielstand-Feld.

**Gesamtlauf:** `tools/check.ps1` (gdformat, gdlint sauber): 11737 Tests, 11731 grün, 2 rot (die bekannten in
`test_reference_builds.gd`), 4 riskant/ausstehend. Danach nur noch NOTES korrigiert und der Test „gebundener
Geist als Koloss“ ergänzt (einzeln grün, 14/14 in `test_dungeon_spell_trees`, gdformat/gdlint sauber).
