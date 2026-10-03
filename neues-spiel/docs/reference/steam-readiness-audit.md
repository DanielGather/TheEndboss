# Steam-Bereitschaft – Audit-Bericht (Phase A)

**Bezug:** `PRD_Steam_Bereitschaft.md` v1.2
**Erstellt:** 29.09.2026
**Methode:** Reiner Lese-Zugriff (Grep/Glob/Read über den gesamten `src/`-, `supabase/`- und Root-Baum). Keine Code-Änderungen in dieser Phase.

---

## 0. Wichtigster Befund zuerst

Das Projekt hat seit der letzten größeren Iteration (`PRD-auth-account-stats-v1.md`, Milestones M1–M4, vollständig umgesetzt) die Speicherarchitektur **grundlegend geändert**. Das beeinflusst mehrere Annahmen im Steam-PRD direkt:

1. **Es gibt keinen client-seitigen Spielstand mehr.** `localStorage` wird im Spielcode nirgends mehr verwendet (0 Treffer für `localStorage.getItem/setItem/removeItem` in `src/`). Der alte `LocalCharacterSaveAdapter` wurde gelöscht. Der Server (Supabase/Postgres) ist bereits heute die alleinige Quelle der Wahrheit – nicht nur "geplant" wie in E7 des Steam-PRDs angenommen.
2. **Der Spielstand ist bewusst NICHT ein JSON-Block.** `PRD-auth-account-stats-v1.md` Abschnitt 5.2 trifft explizit die Gegenentscheidung: normalisierte Tabellen statt JSONB, begründet mit Regel 4 aus `CLAUDE.md` ("ungültige Zustände unmöglich machen" – ein JSONB-Blob könnte z. B. einen Stat-Wert vergessen). Das steht im **direkten Widerspruch** zum Datenmodell-Entwurf in Abschnitt 5a des Steam-PRDs (`game_saves(data jsonb)`). Siehe Abschnitt 6 dieses Berichts – das ist eine Entscheidung, keine Korrektur, die ich selbst treffen sollte.
3. **"Kein Offline-Fortschritt" (E2) ist aktuell nicht erfüllt – und zwar nicht am Rande, sondern im Kern.** Die gesamte Ressourcen-/XP-Progression (Sammeln, Schmiede, Sägewerk, Schmelzen) wird serverseitig aus der verstrichenen Realzeit seit `last_calculated_at` berechnet (`resolve-actions` Edge Function). Das ist kein Bug, sondern ein bewusst gebautes System mit eigener DB-Spalte (`banked_progress_ms`), eigenem Config-Wert (`maxActiveGapMs = 15_000`) und eigenen Tests. Das Entfernen ist ein **großer, riskanter Umbau der Kern-Spielschleife**, kein "Phase B, klein/risikoarm"-Punkt. Details in Abschnitt 4.

Diese drei Punkte sollten vor Phase B mit dir geklärt werden (siehe Abschnitt 7).

---

## 1. Tabelle S1–S18

| # | Titel | Status | Fundstellen | Aufwand | Anmerkung |
|---|---|---|---|---|---|
| S1 | Save-Abstraktion | **ok, aber anders als erwartet** | Kein direkter `localStorage`-Zugriff mehr vorhanden. Speichern läuft über `src/core/api/*.ts` + `src/features/character/api/characterLoadout.ts` gegen Supabase/Edge Functions. | – | Die Frage "läuft alles über Adapter?" ist im ursprünglichen Sinn (lokaler Save-Adapter) obsolet. Der funktionale Ersatz ist die API-Schicht unter `src/core/api/` – die ist konsistent verwendet (ein Ausnahme-Import, siehe S8). |
| S2 | Ein Spielstand-Objekt | **fehlt (bewusst so entschieden)** | Zustand ist auf ~12 normalisierte Postgres-Tabellen verteilt (`characters`, `character_skills`, `character_talents`, `inventory_items`, `active_actions`, `character_loadout`, `character_equipment`, `account_stats`, `account_resource_totals`, `boss_encounter_results`, `gathering_yield_progress`, `recipe_yield_progress`). `PRD-auth-account-stats-v1.md:162-167` begründet das explizit gegen JSONB. | groß, falls gewollt | Ein "Export/Import als ein JSON" (S2/AK8) ist auf dieser Architektur nicht "vorbereiten", sondern zusätzliche Bauarbeit (Aggregation aller Tabellen zu einem Snapshot). Vor Umsetzung klären, ob das trotz der normalisierten Architektur gewünscht ist. |
| S3 | Versionierung | **fehlt (clientseitig), vorhanden (serverseitig anders)** | Kein `schemaVersion`-Feld. Schema-Evolution läuft ausschließlich über geordnete SQL-Migrationsdateien (`supabase/migrations/*.sql`, 10 Dateien). Ein alter Verweis auf `store/migrations.ts` in `src/features/character/model/computeStats.ts:41` zeigt auf eine Datei, die nicht mehr existiert (toter Kommentar). | klein (Kommentar fixen) / mittel (falls clientseitige Versionierung gewünscht) | Für Cloud-Save (5a) wird zusätzlich ein `revision`-Zähler pro Speicherstand benötigt, der aktuell nirgends existiert. |
| S4 | Speicherzeitpunkte | ok für aktuelle Architektur | Zentral in `src/core/state/gameStore.ts`: 5s-Poll-Intervall (`RESOLVE_INTERVAL_MS`), `visibilitychange`-Trigger, Sync vor jedem Start/Stop einer Aktion, Deduplizierung über `inFlightSync`. Ausrüstung/Talente/Boss-Ergebnisse schreiben sofort pro Aktion. Kein `beforeunload`-Handler (auch nicht nötig, da nichts gepuffert wird). | – | Passt gut zum Adapter-Gedanken aus S1 – nur eben serverseitig statt lokal. |
| S5 | Robustheit | ok, kein Blob zum Beschädigen | try/catch in `gameStore.initialize()`/`sync()`, `characterStore.initialize()`/`equip()`/`unequip()` (mit Rollback), zentrale `ApiError`/`toApiError` (`src/core/api/errors.ts:21-37`). Kein React `ErrorBoundary` in `src/App.tsx`. | klein (ErrorBoundary ergänzen) | "Beschädigter Spielstand" im klassischen Sinn (korrupte localStorage-JSON) kann nicht mehr auftreten, da kein Blob mehr existiert. |
| S6 | Login nicht Pflicht | **anpassen (verstößt gegen E4)** | `src/App.tsx:46-50` blockiert die gesamte App, solange `authStatus !== "signed-in"`. Kein Gast-/Lokal-Modus. Kein `PlayerIdentity`-Typ – `AuthState.user`/`session` sind rohe Supabase-`User`/`Session`-Typen (`src/core/auth/authStore.ts:9,15-16`), direkt im Spielcode verwendet (`src/App.tsx:35-37`). | groß | Das ist ein Kernkonflikt: E4 ("Login ist nie Pflicht") passt nicht zur aktuellen server-authoritativen Architektur (die Idle-Progression läuft ja über den Server, nicht ohne Konto). Muss vor Umsetzung geklärt werden – siehe Abschnitt 7. |
| S7 | `PlatformServices`-Interface | **fehlt vollständig** | 0 Treffer für `PlatformServices`, `saveGame`, `unlockAchievement`, `setFullscreen`, `quit` im gesamten `src/`. | mittel | Muss neu angelegt werden (Phase C). |
| S8 | Kein Browser-only ohne Abstraktion | anpassen | `window.`/`document.` direkt verwendet für: `devicePixelRatio` (3 Stellen: `PlayerDevScene.ts:35`, `BossGame.ts:117`, `DungeonWorld.ts:180`), Keyboard/Blur-Listener (`playerInput.ts`, `BossGame.ts`), Fullscreen-API + `fullscreenchange` (`BossArenaScreen.tsx`, `DungeonScreen.tsx`), `visibilitychange` (`gameStore.ts:107-109`). Kein `navigator.`/`alert(`/`confirm(`/`window.open(` gefunden. Ein Supabase-Client-Import außerhalb `core/`: `src/features/character/api/characterLoadout.ts:9` (bewusst kommentiert begründet: `core/` importiert nie aus `features/`). | mittel | Fullscreen-API verhält sich in Electron anders (Fenstermanager-Ebene statt Element-Ebene) – als Risiko vermerken, nicht jetzt lösen. `visibilitychange` triggert aktuell den Server-Sync, nicht eine Pause – siehe S14. |
| S9 | Asset-Lizenzen | **fehlt** | `public/assets/bosses/Warlock_*.png` (Namensmuster typisch für ein gekauftes/heruntergeladenes Sprite-Pack), `public/assets/sprites/fireball/*` (eigene PRD `PRD_Feuerball_Animation.md`, aber ohne Lizenz-/Quellenangabe), `public/assets/sprites/player_sheet.png`, `Arrow01(32x32).png`. Referenziert von `warlock.config.ts:1-17`, das auf eine nicht existierende `PRD_Boss_Warlock_Sprites.md` verweist. Kein `docs/asset-lizenzen.md` vorhanden (0 Treffer für "lizenz"/"license" im ganzen Repo). Keine Audio-/Font-Dateien im Repo. | mittel (Recherche der tatsächlichen Quelle nötig, nicht nur Dokument anlegen) | Ohne die ursprüngliche Kaufquelle/Lizenz der Warlock- und Fireball-Sprites zu kennen, kann ich den Lizenzstatus nicht seriös eintragen – das brauche ich von dir (wo gekauft/heruntergeladen?). |
| S10 | Texte zentral | nicht vertieft geprüft | Sichtbare Spieltexte liegen überwiegend in Config-/Definitionsdateien (`*.config.ts`) und JSX-Strings gemischt; keine systematische i18n-Struktur gefunden. | – | Nur bewerten laut PRD, nicht umbauen – für eine belastbare Aussage wäre ein eigener Grep-Pass über alle JSX-Textliterale nötig; hier nicht durchgeführt, da nicht Kernfrage dieses Audits. |
| S11 | Auflösung/Skalierung | ok, aber `devicePixelRatio` nicht dynamisch | Drei eigenständige PixiJS-`Application`s (`DungeonWorld.ts`, `BossGame.ts`, `PlayerDevScene.ts`), jede mit fixer logischer Spielfläche (`ARENA_CONFIG` 1800×1013, `DUNGEON_CONFIG.world` 3000×1688) und gemeinsamer Letterbox/Fit-Funktion `arenaViewport.ts:computeArenaViewport()`. Resize über `ResizeObserver` + rAF-Debounce. `devicePixelRatio` wird nur beim Mount gelesen, nie bei Monitorwechsel neu geprüft. Kein globales Skalierungs-Config-Dokument. | klein (DPR-Fix) / – (Rest ok) | Fullscreen ist laut Code-Kommentar bewusst manuell gehalten (zwei frühere Auto-Fullscreen-Versuche verursachten Rendering-Glitches). |
| S12 | Vollbild | anpassen | Vorhanden, aber nur als Button pro Minigame-Screen (`BossArenaScreen.tsx:142-148`, `DungeonScreen.tsx:124-130`). Kein F11/Alt+Enter-Tastenkürzel, kein App-weites Vollbild. | klein | – |
| S13 | Eingabe-Abstraktion | **anpassen (teilweise vorhanden)** | Bewegung läuft über `PlayerInputController` (`playerInput.ts`) mit konfigurierbarer Taste-zu-Richtung-Zuordnung (`PLAYER_CONFIG.keys`), aber das ist eine Compile-Time-Konstante, keine spielerseitig änderbare Belegung. Blink, Debug-Toggle, Fire, Fullscreen sind rohe `event.code`/`PointerEvent`-Checks direkt in `BossGame.ts`. Keine `moveUp`/`interact`/`pause`-Aktionsebene, kein Rebind-UI. | mittel/groß | Laut PRD nur umsetzen, wenn Aufwand klein – hier mittel/groß, also nur vorbereiten/als Folgeticket vermerken, nicht in Phase B/C erledigen. |
| S14 | Pause/Fokus | **fehlt (kein echtes Pause-Menü)** | Kein Esc-Pause irgendwo im Code. Einziges "Pause"-Konzept: `DungeonWorld.isPaused`, nur gesetzt bei Level-Up-Overlay (`DUNGEON_CONFIG.leveling.pauseOnLevelUp`), nicht spielerseitig auslösbar. `BossGame` hat gar kein Pause-Konzept – der Fight-Ticker läuft bei Fokusverlust weiter. Fokus/Blur wird nur genutzt, um "hängende" Tasten/Mausklicks zu lösen (`playerInput.ts:60-62`, `BossGame.ts:257-259`), nicht um zu pausieren. `gameStore.ts`'s `visibilitychange`-Listener löst einen Server-Sync aus, keine Pause. Kein Audiosystem im Repo (nichts zu stummschalten). | groß | `game.runWhenUnfocused`-Config aus dem PRD existiert nicht – aktuell läuft im Boss-Kampf/Dungeon bei Fokusverlust einfach alles ungebremst weiter, das ist keine bewusste Entscheidung, sondern schlicht nicht behandelt. |
| S15 | Loop-Qualität | ok (dank PixiJS-Default) | Drei getrennte `app.ticker`-Instanzen (kein gemeinsamer Loop), aber überall konsequent `ticker.deltaMS`-basiert, nichts an Framezahl gekoppelt. Kein eigener `maxTickDeltaMs`-Clamp im Anwendungscode – es greift nur PixiJS' interner Default (`Ticker._maxElapsedMS = 100`, faktisch ein 10-FPS-Floor). | klein | Für AK4 (expliziter, konfigurierbarer `game.maxTickDeltaMs`) fehlt noch ein eigener, dokumentierter Wert – aktuell verlässt man sich implizit auf ein Framework-Default. |
| S16 | Speicherlecks | ok, ein Fund | Durchgängig disziplinierte `.destroy()`-Aufrufe in allen Controllern, `DungeonWorld.destroy()`/`BossGame.destroy()` räumen korrekt auf, React-`useEffect`s sind überall mit Cleanup gepaart. **Ein Leck gefunden:** `src/core/state/gameStore.ts:107-109` registriert den `visibilitychange`-Listener mit einer anonymen Inline-Funktion (nie einer Variable zugewiesen) → kann nie wieder entfernt werden. Bei erneutem `initialize()`-Aufruf (z. B. Nutzerwechsel ohne Reload) stapeln sich Listener. | klein | Einfacher Fix: Referenz speichern und in einem Cleanup-Pfad entfernen. |
| S17 | Build-Ausgabe | **anpassen** | `vite.config.ts` setzt kein `base` → Default `/`. 5 Stellen mit hartkodierten `/assets/...`-Pfaden (`arrowProjectile.visuals.ts:6`, `playerConfig.ts:9`, `fireball.visualConfig.ts:6`, `warlock.config.ts:8`) plus `index.html` (`/favicon.svg`). Keine Nutzung von `import.meta.env.BASE_URL` im ganzen Repo. | klein/mittel | Bricht unter `file://`/Electron ohne Custom-Protocol. Fix ist mechanisch (Pfade über `BASE_URL` oder relative Imports), aber an 5+ Stellen. |
| S18 | Nur E2-Zeitmanipulation | **nicht erfüllt** | Siehe Abschnitt 4 – Zeitmanipulation (Systemuhr vor/zurückstellen) beeinflusst aktuell direkt den serverseitig berechneten Fortschritt, da `resolve-actions` mit `Date.now()` auf dem Client-Request-Zeitpunkt arbeitet (grob; die Clock liegt serverseitig, aber der Trigger/die Häufigkeit kommt vom Client). Nicht im Detail auf Manipulierbarkeit geprüft (kein Security-Audit-Scope hier), aber die Architektur selbst basiert auf Zeitstempel-Differenzen, was E9 direkt widerspricht. | groß | Siehe Abschnitt 4.1 – das ist der zentrale Change-Bedarf des ganzen PRDs. |

---

## 2. Abschnitt 4 – Detailbefunde

### 4.1 Offline-Fortschritt (größter Befund, siehe auch Abschnitt 0)

Das ist **kein** vereinzelter `Date.now() - lastSaveTimestamp`-Fleck, sondern ein vollständig durchgezogenes System über drei Schichten:

- **Client:** `src/shared/game-rules/offlineProgress.ts` – `clampElapsedSinceLastCalculated()`, gedeckelt durch `offlineProgress.config.ts: maxActiveGapMs = 15_000`. `src/core/state/gameStore.ts:25-33,97-109,130` – 5s-Poll + Visibility-Sync + `ACTIVE_SYNC_GAP_MS`-Schwelle, ab der `resetActiveActionsClock()` aufgerufen wird.
- **API-Schicht:** `src/core/api/actions.ts:54-84` – `resetActiveActionsClock()` (RPC) und `resolveActions()` (Edge-Function-Aufruf).
- **Server:** `supabase/functions/resolve-actions/index.ts` – für jede aktive Aktion wird `elapsedMs` seit `last_calculated_at` berechnet und `resolveGathering`/`resolveProcessing` (`src/shared/game-rules/gathering.ts`, `processing.ts`) füttert damit Ressourcen/XP/Cycles.
- **DB:** `supabase/migrations/20260927130000_active_actions_banked_progress.sql` – Spalte `banked_progress_ms`, Funktion `reset_active_actions_clock()`.

Das System hat bereits eine bewusste Deckelung (15s-Cap, explizit als "User-Entscheidung" kommentiert), ist also nicht naiv – aber es ist immer noch **zeitstempel-basierte Nachberechnung**, nicht Loop-Delta. Die Kern-HP-Regeneration/Kampf-Logik nutzt dagegen bereits `ticker.deltaMS` (siehe S15) – der Widerspruch existiert also **zwischen** den beiden Spiel-Hälften (Kampf-Minigames = Loop-basiert, ok; Idle-Progression = Zeitstempel-basiert, nicht ok laut E2/E9).

**Umbau-Umfang, falls E2 wörtlich umgesetzt wird:** komplette Neukonzeption, wie Sammeln/Schmiede/Sägewerk/Schmelzen Fortschritt machen, während kein aktiver Loop im Server läuft (ein Server hat schließlich keinen "Frame-Tick" wie ein Client). Das ist der mit Abstand größte Einzelposten dieses gesamten PRDs und sprengt "Phase B, klein/risikoarm".

### 4.2 Mobile-Reste (klein)

Deutlich kleiner als angenommen:

- **Kein** Touch-Event-Code, kein `isMobile`, kein virtueller Joystick, kein "Tap"-Text – alles mit zwei unabhängigen Suchmethoden verifiziert, 0 Treffer.
- **Kein** PWA-Manifest, kein Service Worker, kein `vite-plugin-pwa` – nichts zu entfernen, die "Service Worker behalten?"-Frage aus dem PRD stellt sich nicht, es gibt keinen.
- Einziger Fund: zwei `@media (max-width: 640px)`-Blöcke in `src/index.css:188` (App-Layout) und `:663` (Charakter-Screen), die auf schmalen Fenstern auf Spaltenlayout umschalten.
- Pointer-Events in `BossGame.ts` sind Maus-Eingabe (Linksklick-Feuer), nicht mobil-spezifisch, aber technisch auch touch-empfänglich – keine eigene Mobile-Behandlung nötig, nur zur Vollständigkeit erwähnt.

---

## 3. PRDs in `claude/` bereinigen

Es gibt **keinen `claude/`-Ordner** in diesem Repo. Gefundene PRD-Dateien insgesamt:

- `PRD-auth-account-stats-v1.md` (Repo-Root) – keine Mobile-/Offline-/Handy-Erwähnung, nichts zu bereinigen. Enthält aber die S2-relevante Architekturentscheidung gegen JSONB (siehe Abschnitt 0/6).
- `public/assets/sprites/fireball/PRD_Feuerball_Animation.md` – rein technische Sprite-Sheet-Doku, keine Mobile-/Offline-Erwähnung.

Es gibt nichts, das laut Abschnitt 4 des Steam-PRDs "bereinigt" werden müsste – dieser Punkt ist für dieses Projekt in der Praxis erledigt, ohne dass etwas zu tun war.

---

## 4. Abschnitt „Cloud/Rangliste" (Akzeptanzkriterium 17)

- **Aktuelle Spielstandgröße:** nicht als eine Zahl messbar, da kein Blob existiert – Zustand ist über ~12 Tabellen verteilt. Für eine Größenabschätzung müsste man alle Zeilen eines Testcharakters aufsummieren; nicht in diesem Audit durchgeführt.
- **Vorhandene Statistik-Stellen (Wiederverwendbar für `StatsService`):**
  - `characters.level` / `totalCharacterLevel()` (`src/shared/game-rules/skillLookup.ts:11-12`) → `character.highestLevel`
  - `account_stats.equipment_crafted_count` (Migration `20260927120000_account_stats.sql`) → `craft.totalCrafted`
  - `boss_encounter_results` (Rohdaten, append-only, mit `completed_at`) → Basis für `bossKills.*`, `bossAttempts.*`
  - `account_resource_totals` (lifetime, pro Item) → Basis für weitere Sammel-Statistiken
  - Alles bereits über `AccountStatsPanel.tsx` sichtbar (lokale Anzeige existiert teilweise schon, siehe AK14)
- **Fehlende Ereignisse für 5b (das eigentliche Bau-Delta):**
  - **Kampfstart-Zeitstempel fehlt komplett.** `boss_encounter_results` speichert nur `completed_at`, kein `started_at` – ohne Kampfstart-Ereignis lässt sich `bossBestTimeMs` nicht berechnen. Das ist der wichtigste fehlende Baustein für die gesamte Rangliste.
  - `bossDeaths.<bossId>` fehlt als eigener Zähler (nur `result`-Spalte in `boss_encounter_results`, nicht aggregiert).
  - **Dungeon-Statistiken sind komplett flüchtig.** `dungeonRunSlice.ts` verwirft `kills`/`waveNumber`/`elapsedSeconds` bewusst am Laufende ("verfallen mit Laufende") – `dungeon.bestWave`/`dungeon.totalKills` existieren nirgends persistent.
  - `playTimeMs` (aktive Spielzeit) wird nirgends getrackt.
- **Boss-Leben/Schaden für die Mindestzeit-Config:** `maxHp` liegt pro Boss in eigener Config, z. B. `src/game/bosses/warlock/warlock.gameplay.config.ts:8` (`maxHp: 100`). Schaden ist (laut Regel 9 aus `CLAUDE.md`) über `getFinalStats().attackDamage`/`critChance`/`critDamage` an die Charakterwerte gekoppelt, nicht hartkodiert – für eine "theoretische Mindestzeit" bräuchte man also die Obergrenze aller Charakterwerte (max. Ausrüstung/Talente), nicht nur einen einzelnen Config-Wert. Das ist rechenbar, aber nicht "eine Zahl ablesen".
- **Aufwandsschätzung Stufe 2 (grob, nicht verbindlich):** neue Tabellen + RLS (klein/mittel), Edge Function für Kampfstart/-ende-Meldung (mittel, weil `started_at` als neues Konzept eingeführt werden muss), Rangliste-Vorberechnung + Anzeige-UI (mittel/groß), Konto-Verknüpfung Web⇄Steam (groß, abhängig vom noch nicht existierenden Electron-Build).

---

## 5. Prüfung Akzeptanzkriterien-Fähigkeit (Kurzstatus)

| AK | Aktuell erfüllbar? |
|---|---|
| 2 (kein Fortschritt aus Vergangenheit) | **Nein** – siehe 4.1, das ist der Kernkonflikt |
| 6 (keine direkten `localStorage`-Zugriffe) | **Ja, bereits erfüllt** |
| 12 (StatsService Teil des Spielstands, überlebt Migration) | Noch nicht vorhanden, aber Grundbausteine (S. Abschnitt 4 oben) liegen bereit |
| 15 (`schemaVersion`/`revision`/`savedAt`/`clientId`) | **Nein**, existiert nirgends – und passt nicht direkt auf die normalisierte Architektur (siehe Abschnitt 6) |
| 16 (`PlayerIdentity` statt Supabase-IDs) | **Nein**, Supabase-`User`/`Session` direkt im Spielcode |

---

## 6. Offene Architektur-Konflikte (bewusst nicht selbst entschieden)

1. **JSONB-Blob (Steam-PRD 5a) vs. normalisierte Tabellen (bestehende, dokumentierte Entscheidung in `PRD-auth-account-stats-v1.md`).** Beides kann nicht gleichzeitig "die Architektur" sein. Eine `revision`/`schemaVersion` müsste bei normalisierten Tabellen anders gelöst werden (z. B. eine schlanke `game_saves`-Metazeile *neben* den bestehenden Tabellen statt eines Datenblobs).
2. **E4 ("Login nie Pflicht") vs. bereits server-authoritative Idle-Progression.** Aktuell hängt das Spiel von Tag 1 an vollständig an einem Supabase-Konto – ein reiner "Lokal ohne Konto"-Modus existiert nicht und würde eine zweite, parallele Progressions-Engine bedeuten (Zustand-Store statt Server), nicht nur einen Adapter-Tausch.
3. **E2/E9 (kein Offline-Fortschritt) vs. die serverseitige `elapsedMs`-Architektur, die *jeden* Fortschritt so berechnet**, nicht nur Offline-Lücken. Das ist keine Ausnahme zu entfernen, sondern eine grundsätzliche Neukonzeption der Idle-Mechanik.

---

## 7. Empfehlung vor Phase B

Die drei Punkte in Abschnitt 6 sind groß und risikoreich im Sinne des PRDs ("vor Phase B Rückfrage, wenn Änderungen groß oder riskant sind"). Ich würde vorschlagen, **nur** die unstrittigen, tatsächlich kleinen Punkte in Phase B zu übernehmen (S12 Vollbild-Taste, S16-Leak-Fix, S17-Pfade, S3-Kommentar-Leiche, ErrorBoundary, `docs/asset-lizenzen.md`-Grundgerüst) und die drei großen Konflikte separat zu besprechen, bevor daran etwas gebaut wird.
