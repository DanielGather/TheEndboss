# PRD – Berufungen, Schlüsselknoten und Meisterschaften (Build-Vielfalt, Teil 4 von 6)

**Projekt:** TheEndboss – Godot 4.7.2 (GDScript)
**Bereich:** Meta-Progression: Berufungen (neu), Passivbaum (neue Cluster, Schlüsselknoten, Meisterschaften, Sektor-Schwellen), Spielstand
**Stand:** 03.12.2026 · Version 1.0 · Entwurf von Claude Code nach dem Gespräch mit Daniel
**Setzt voraus:** PRD 1 (Elemente), PRD 2 (Zauber) und PRD 3 (Barriere, Schwarzglut) sind umgesetzt.
**Gilt zusammen mit:** `CLAUDE.md` im Spielordner (Regeln 1–14), `PRD_Staebe_Runen_Passivbaum.md`, `PRD_Elemente_Zustaende.md`. Bei Abweichungen gilt der Code.

> **Pfade:** Code liegt unter `res://src/...`. Namen und Pfade hier sind Vorschläge. Bestehende Strukturen erweitern, Abweichungen im Etappen-Bericht nennen. Alle Zahlen sind Startwerte; das Balancing kommt später.
> **Budget (Daniel, 03.12.2026):** Neues zählt vorerst nicht zur gemessenen Spielerstärke (Faktoren 1, Gewichte 0). Die vier Grenzen in `balancing_ladder.tres` werden nicht angefasst, der Budget-Test bleibt nach jeder Etappe grün.

---

## 0. Entscheidungen (Daniel, 03.12.2026)

| Thema | Entscheidung |
|---|---|
| Berufungen | **Aszendenzen kommen**, unter dem Namen Berufungen. Das kehrt die Streichung im Stäbe-PRD um („Aszendenzen: nicht übernommen“). |
| Regeln der Berufung | „Bleiben genau so wie vorgeschlagen“: Freischaltung mit dem ersten Sieg über den Deathknight; eigener kleiner Baum mit 8 Knoten, davon 6 vergebbar; Punkte aus Boss-Erstsiegen (je Boss und Stufe einer), nicht aus Leveln; Wechsel kostet Schwarzglut, die Punkte bleiben; zwei Äste mit je einer Kernregel, von denen man nur eine erreicht. |
| Erste Berufungen | Pyromant, Sturmrufer, Blutmagier. Frostweber, Runenmeister und Seelenrufer folgen mit ihren Zaubern (PRD 5). |
| Passivbaum | Neue Schlüsselknoten als Tausch, neue Cluster, Meisterschaften: mit der Ideenliste angenommen. |
| Attribute | Keine Stärke, Intelligenz, Geschick. Stattdessen **Sektor-Schwellen** (mein Vorschlag aus der Ideenliste, nicht einzeln bestätigt, siehe F3). |
| Große Fassung | Der Baum bekommt **einen Punkt, an dem sich ein 1×2-Relikt einbauen lässt** (Daniel, 03.12.2026). |
| Baum zurücksetzen | Das Zurücksetzen für die neuen Cluster ist in Ordnung. |
| Budget | Vorerst ignoriert; die Berufung hat keinen eigenen Budget-Anteil und zählt nicht zur gemessenen Stärke. |

---

## 1. Ziel

1. **Eine Identität für die Figur.** Die Berufung ist die eine große Entscheidung über allem anderen: Sie sagt, was für ein Magier man ist.
2. **Boss-Stufen bekommen einen dauerhaften Lohn.** Jeder erste Sieg auf einer neuen Stufe gibt einen Berufungspunkt.
3. **Der Passivbaum kennt die neuen Systeme.** Elemente, Zustände, Wirkungsbereich und Barriere bekommen Cluster, und sieben neue Schlüsselknoten bauen ganze Spielweisen um.
4. **Mehr Entscheidungen, die sich ausschließen.** Meisterschaften: je Thema eine Wahl aus drei.

---

## 2. Ist-Stand (gelesen am 03.12.2026)

| Bereich | Heute | Datei |
|---|---|---|
| Passivbaum | 24 Cluster in drei Ringen (6 / 8 / 10), 10 Schlüsselknoten (einer je Cluster des äußeren Rings), 4 Fassungen, rund 240 Knoten, 50 Punkte (Level 51). Aus der Config erzeugt; Knoten-IDs `<cluster>:small:<n>`, `<cluster>:notable`, `way:<a>:<b>:<n>`, `keystone:<id>`, `socket:<id>`. | `meta/passive_tree.tres`, `domain/meta/passive_tree.gd` |
| Was ein Knoten gibt | `PassiveNodeBonus`: `stats`, `percent_stats`, `effects: Array[AbilityUpgradeEffect]`, Stärke-Faktoren. Regeln außerhalb von Fähigkeiten (z. B. „Schaden verteilt sich über Zeit“) kennt er nicht. | `passive_node_bonus.gd` |
| Sektoren | Zerstörung, Beständigkeit, Gewandtheit und drei Mischzonen (`PassiveZoneDef`). | `passive_zone_def.gd` |
| Boss-Siege | `boss_records` im Spielstand (`boss_record.gd`), Stufen je Boss in `boss_tiers/*.tres`; der Archivar hat keine Stufen. Wie ein Erstsieg je Stufe abzulesen ist, prüft Etappe 0. | `save_data.gd`, `boss_tier_calc.gd` |
| Fassungen | Relikte in Fassungen liegen in `RelicHoldings.item_sockets` unter `tree:<socket_id>` und bleiben beim Zurücknehmen liegen. | Stäbe-PRD 7.7 |

---

## 3. Scope

**In Scope:** Berufungs-System mit drei Berufungen; sieben neue Cluster mit je einem Schlüsselknoten; 24 Meisterschaften in acht Themen; Sektor-Schwellen; Fenster, Regeln-Fenster, Enzyklopädie; Spielstand mit Migration.

**Out of Scope:** Frostweber, Runenmeister, Seelenrufer und der Schlüsselknoten Herdenführer (PRD 5). Mehr als 50 Passivpunkte. Anforderungen von Runen oder Stäben an Sektor-Punkte.

**Gestrichen:** der Schlüsselknoten „Gesättigt“ aus der Ideenliste. Er wäre dasselbe wie die Kernregel B des Blutmagiers.

---

## 4. Berufungen

### 4.1 Regeln

- **Freischaltung:** erster Sieg über den Deathknight. Vorher zeigt die Navigation den Eintrag gesperrt mit dem Grund.
- **Wahl:** eine Berufung aus den verfügbaren. Die erste Wahl ist kostenlos.
- **Punkte:** einer je Boss und Stufe beim **ersten** Sieg; der Archivar gibt einen. Die Punkte werden aus `boss_records` berechnet, nicht gespeichert (wie die Passivpunkte aus den Kills). Vergeben lassen sich höchstens 6.
- **Baum:** 8 Knoten: 2 gemeinsame (Stamm), dann eine Gabel in Ast A und Ast B mit je 2 kleinen Knoten und der Kernregel am Ende. Mit 6 Punkten erreicht man den Stamm, einen ganzen Ast und einen kleinen Knoten des anderen. **Nur eine Kernregel** ist vergebbar; die andere wird gesperrt angezeigt, sobald die erste vergeben ist.
- **Umverteilen** innerhalb der Berufung kostet nichts.
- **Wechsel** der Berufung kostet `change_cost_black_ember` (3 Schwarzglut). Die Punkte bleiben, die Vergabe ist leer.
- Berufungen wirken im Dungeon **und** im Boss-Kampf.
- Config: `VocationCatalog` (`src/config/meta/vocations/`) mit `VocationDef` (ID, Name, Beschreibung, Akzentfarbe, Bild, Knoten) und `VocationNodeDef` (Bonus wie `PassiveNodeBonus`, dazu `rules`, siehe 5.3). Domain: `VocationState`, `plan_choose`, `plan_allocate`, `plan_change` mit `Outcome`.
- Fehlercodes: `VOCATION_LOCKED`, `VOCATION_NO_POINTS`, `VOCATION_NODE_NOT_REACHABLE`, `VOCATION_CORE_EXCLUSIVE`, `VOCATION_CHANGE_NO_CURRENCY`.
- Stärke-Faktoren aller Knoten bleiben 1 (Budget vertagt).

### 4.2 Pyromant (Feuer und Brand) – Akzent Zinnoberrot

| Knoten | Wirkung (Startwerte) |
|---|---|
| Stamm 1 „Zündfunke“ | +10 % Zustandsstärke |
| Stamm 2 „Heiße Hand“ | +8 % Feuerschaden |
| A1 „Trockenes Holz“ | Brand hält 1 s länger |
| A2 „Glutnest“ | +15 % Brandschaden |
| **Kern A „Scheiterhaufen“** | **Brand stapelt ohne Obergrenze:** Jeder Feuer-Treffer addiert seinen Brandschaden zum laufenden Brand, statt nur den stärkeren zu behalten. Erlischt der Brand, ist alles weg. |
| B1 „Brandbeschleuniger“ | +10 % Schaden gegen brennende Gegner |
| B2 „Funkenflug“ | +15 % Wirkungsbereich |
| **Kern B „Feuertod“** | **Brennende Gegner explodieren beim Tod:** 10 % ihres maximalen Lebens als Feuerschaden im Umkreis 110; die Explosion setzt Getroffene in Brand. |

- Scheiterhaufen ändert die Regel „Brand stapelt nicht“ aus PRD 1. Technisch bleibt es **eine** Zahl je Gegner (der Schaden je Takt wächst), keine Liste von Bränden; 20 Feuerbälle kosten damit keine Leistung. Wie stark das wird, zeigt das Feintuning (Daniel: ohne Obergrenze).
- Feuertod verträgt sich mit der Karte Leichenzünder und dem Relikt Herz des Vulkans: Jede Leiche explodiert je Quelle einmal.

### 4.3 Sturmrufer (Blitz, Krit, Tempo) – Akzent Stahlblau mit Gelb

| Knoten | Wirkung (Startwerte) |
|---|---|
| Stamm 1 „Aufgeladen“ | +8 % Blitzschaden |
| Stamm 2 „Wolkenläufer“ | +5 Bewegungstempo |
| A1 „Dauerstrom“ | Schock hält 2 s länger |
| A2 „Überspannt“ | +10 % Krit-Schaden gegen geschockte Gegner |
| **Kern A „Sturmfront“** | **Schock springt über:** Wird ein Gegner geschockt, werden auch die 2 nächsten im Umkreis 180 geschockt. Übergesprungener Schock springt nicht weiter. |
| B1 „Wetterleuchten“ | +3 % Krit-Chance |
| B2 „Schneller Schlag“ | −5 % Abklingzeit |
| **Kern B „Donnerschlag“** | **Jeder zehnte Treffer ruft einen Blitzschlag** auf das Ziel: 150 % des Treffers als Blitzschaden im Umkreis 70. Höchstens 2 je Sekunde. Ein Blitzschlag zählt nicht als Treffer. |

### 4.4 Blutmagier (Leben als Waffe) – Akzent Dunkelrot

| Knoten | Wirkung (Startwerte) |
|---|---|
| Stamm 1 „Dickes Blut“ | +8 % Leben |
| Stamm 2 „Durst“ | +0,5 % Lebensraub |
| A1 „Wundfieber“ | +10 % Schaden unter 50 % Leben |
| A2 „Zähne zeigen“ | Lebensraub wirkt unter 50 % Leben um ein Fünftel stärker |
| **Kern A „Schmerzrausch“** | **Schaden steigt mit fehlendem Leben:** +1 % Schaden je 2 % fehlendes Leben. |
| B1 „Blutschild“ | +10 Barriere |
| B2 „Gerinnung“ | Die Barriere lädt 20 % schneller |
| **Kern B „Überfluss“** | **Überheilung wird zu Barriere:** Heilung über das volle Leben hinaus füllt die Barriere, bis zu einer Barriere von 30 % deines maximalen Lebens, auch ohne eigenen Barriere-Wert. |

Überfluss ist die eine Ausnahme von der Regel aus PRD 3, dass Heilung die Barriere nicht füllt.

### 4.5 Fenster

Vor der Etappe den Skill `ui-ux-pro-max` verwenden.
- Eigener Eintrag in der Navigation, Vollbild wie der Passivbaum, mit `EncyclopediaButton`.
- **Auswahl:** drei große Bildkarten (gezeichnete Figur der Berufung, Name, zwei Kernregeln in je einem Satz), Akzentfarbe je Karte. Die Wahl ist ein Moment: Die gewählte Karte tritt vor, die anderen verblassen, der Hintergrund nimmt die Akzentfarbe an (Partikel, Licht, Ton).
- **Baum:** Stamm unten, Gabel nach oben, die zwei Kernregeln als große, gegenüberliegende Knoten. Vergeben und Zurücknehmen wie im Passivbaum; die gesperrte Kernregel ist sichtbar durchgestrichen und sagt warum.
- Oben: verfügbare Punkte und woher der nächste kommt („Nächster Punkt: Warlock Stufe 4“).
- Wechsel-Knopf mit Preis und Rückfrage.

---

## 5. Passivbaum

### 5.1 Sieben neue Cluster im äußeren Ring

Der äußere Ring wächst von 10 auf 17 Cluster. Jeder neue trägt einen Schlüsselknoten.

| ID | Großer Knoten | Sektor | Kleine Knoten (reihum) | Großer Knoten gibt | Thema (5.4) |
|---|---|---|---|---|---|
| `raureif` | Raureif | Gewandtheit | +1 % Frostschaden / +1 % Zustandsstärke | +5 % Frostschaden, +5 % Zustandsstärke | Elemente |
| `gewitter` | Gewitter | Zerst./Gewandt. | +1 % Blitzschaden / Schock hält 2 % länger | +5 % Blitzschaden, Schock hält 10 % länger | Elemente |
| `siechtum` | Siechtum | Beständ./Zerst. | +1,5 % Zustandsstärke | +8 % Zustandsstärke | Elemente |
| `weitblick` | Weitblick | Zerstörung | +1 % Wirkungsbereich | +6 % Wirkungsbereich | Flächen |
| `grosswild` | Großwild | Zerstörung | +1 % Schaden gegen Elite und Bosse | +6 % Schaden gegen Elite und Bosse | Angriff |
| `schwarmbrecher` | Schwarmbrecher | Gewandt./Beständ. | +1 % Schaden gegen normale Gegner | +6 % Schaden gegen normale Gegner | Angriff |
| `schutzwall` | Schutzwall | Beständigkeit | +1 Barriere | +6 Barriere, Barriere lädt 10 % schneller | Leben |

- Elementschaden läuft über `DamageBonusEffect` mit Tag-Filter (Frost, Blitz). Neu ist `TargetKindDamageEffect` (normal, Elite, Boss).
- Die sieben verteilen sich auf alle Sektoren (Zerstörung 2, Gewandtheit 1, Beständigkeit 1, Mischzonen 3), damit die Sektor-Schwellen nicht einseitig werden.
- Einen Feuer-Cluster gibt es bewusst nicht: Feuerschaden steckt im Pyromanten und in den vorhandenen Clustern.

### 5.2 Sieben neue Schlüsselknoten

Alle sind ein Tausch, keiner ein reiner Bonus.

| Schlüsselknoten | Cluster | Wirkung (Startwerte) |
|---|---|---|
| **Kaltes Blut** | raureif | Erlittener Schaden trifft dich nicht sofort, sondern verteilt über 4 s. Du heilst 30 % weniger. Tödliche Boss-Treffer bleiben sofort tödlich. |
| **Zauberecho** | gewitter | Jeder Wurf deines Start-Zaubers kommt nach 0,2 s ein zweites Mal. Seine Abklingzeit ist 80 % länger. |
| **Gleichklang** | siechtum | Ein Treffer mit einem Element macht den Gegner 4 s lang um 20 % anfälliger für die beiden anderen Elemente und um 10 % widerstandsfähiger gegen das eigene. |
| **Ruhepol** | weitblick | Stehst du still, sind Flächen und Auren 50 % größer. In Bewegung sind sie 25 % kleiner. |
| **Reine Lehre** | grosswild | Jeder freie Platz für Unterstützungs-Runen im Stab gibt +12 % Schaden. |
| **Am Abgrund** | schwarmbrecher | Dein Leben füllt sich nie über 35 %. Du machst 40 % mehr Schaden. |
| **Geisterhaut** | schutzwall | Dein maximales Leben ist 1. 60 % des Lebens, das du sonst hättest, werden zu Barriere. |

**Geisterhaut und Kosten in Leben:**
- Abzüge vom maximalen Leben (Stab Blutpakt, Glaskanone, Schnellzauber) rechnen **vor** der Umwandlung und verkleinern damit die Barriere.
- Kosten je Wurf (Verderbnis-Bonus Aderlass) zahlt mit Geisterhaut die **Barriere**; ohne Barriere fällt der Wurf aus. Das ist die eine Ausnahme von „die Barriere zahlt nicht“ aus PRD 3.
- Mit Am Abgrund beginnt Überheilung an der 35-%-Grenze: Heilung darüber füllt mit Überfluss die Barriere.
- Kaltes Blut: Nur der ursprüngliche Treffer setzt die Wartezeit der Barriere neu, die verteilten Takte nicht; die Takte treffen die Barriere zuerst.
- Regeneration und Lebensraub sind mit Geisterhaut wertlos; das ist ihr Preis. Die Kernregel Überfluss füllt die Barriere weiter.
- Alles, was auf fehlendes Leben schaut (Schmerzrausch, Letzte Glut), sieht volles Leben.

**Weitere Hinweise:**
- Zauberecho gilt für jeden Start-Zauber. `UpgradeLimits` gilt weiter.
- Am Abgrund und Schmerzrausch ergänzen sich; Am Abgrund und Geisterhaut schließen sich praktisch aus (die Config verbietet es nicht).
- Reine Lehre zählt Plätze, die der Stab hat und in denen nichts steckt; eine Rune, die nicht passt, belegt ihren Platz.

### 5.3 Erweiterung von `PassiveNodeBonus`

Vier der sieben Schlüsselknoten sind keine Fähigkeits-Effekte (Kaltes Blut, Am Abgrund, Geisterhaut, Reine Lehre). `PassiveNodeBonus` bekommt deshalb `rules: Array[PassiveRuleDef]`: je Regel eine Unterklasse mit eigenen Werten (`DamageOverTimeIntakeRule`, `LifeCapRule`, `LifeToBarrierRule`, `EmptySlotDamageRule`). `GameState` sammelt die Regeln der vergebenen Knoten und der Berufung in einem typisierten `CharacterRules`-Objekt, das Lauf und Arena beim Start bekommen (Regel 5: als Parameter, nicht als Autoload-Zugriff aus der Domain).

### 5.4 Meisterschaften

- Jeder Cluster gehört zu einem von **acht Themen**. Wer mindestens einen großen Knoten eines Themas vergeben hat, wählt in diesem Thema **eine von drei** Meisterschaften. Die Wahl kostet keinen Punkt und lässt sich jederzeit ändern. Verliert man den letzten großen Knoten des Themas, ruht die Wahl.
- Umfang: 8 Themen × 3 = **24 Meisterschaften**. Config: `PassiveMasteryThemeDef` mit drei `PassiveNodeBonus`; `PassiveClusterDef` bekommt `mastery_theme`.
- Im Baum zeigt der große Knoten ein kleines Zeichen, wenn sein Thema eine offene Wahl hat; die Wahl selbst steht in einer Leiste am Rand der Ansicht.

| Thema (Cluster) | A | B | C |
|---|---|---|---|
| **Angriff** (glut, wucht, inferno, opfer, grosswild, schwarmbrecher) | Jeder fünfte Wurf macht 50 % mehr Schaden | +15 % Schaden bei vollem Leben | +1 % Schaden je Gegner im Umkreis 200, höchstens +15 % |
| **Krit** (krit, henker) | Nach einem Krit ist der nächste Wurf 20 % schneller bereit | Jeder Treffer ohne Krit gibt +2 Punkte Krit-Chance bis zum nächsten Krit | +15 % Krit-Schaden gegen Gegner mit einem Zustand |
| **Leben** (leben, panzer, festung, schutzwall) | Unter 30 % Leben nimmst du 20 % weniger Schaden | Ein Level-up im Lauf heilt 20 % | 5 % deines Lebens zählen zusätzlich als Barriere |
| **Erneuerung** (erneuerung, raub, blutrausch, ausdauer, quell, seele) | Doppelte Regeneration nach 3 s ohne erlittenen Schaden | Brand-Takte lösen vollen Lebensraub aus | Ein Kill heilt 0,5 % Leben, höchstens fünfmal je Sekunde |
| **Tempo** (tempo, fokus, sammler, sturm, windlauf) | Nach einem Blink 2 s lang +20 % Tempo | Eine EP-Kugel senkt die laufende Abklingzeit um 2 %, höchstens fünfmal je Sekunde | In Bewegung −5 % Abklingzeit, im Stand +5 % Schaden |
| **Geschosse** (geschosse, meisterschuetze) | +20 % Schaden gegen das erste Ziel eines Geschosses | Geschosse sind nach 300 px Flug 30 % größer | Ein Geschoss, das nichts trifft, erstattet 30 % der Abklingzeit |
| **Flächen** (flaechenglut, feuersbrunst, weitblick) | Gegner in der inneren Hälfte einer Fläche nehmen 15 % mehr Schaden | +3 % Schaden je Gegner in der Fläche über dem dritten, höchstens +30 % | Auren ticken 10 % schneller |
| **Elemente** (raureif, gewitter, siechtum) | Zustände halten 30 % länger | Gegner mit zwei verschiedenen Zuständen nehmen 15 % mehr Schaden | Der erste Treffer auf einen Gegner ohne Zustand macht 25 % mehr Schaden |

Etappe 0 prüft die Zuordnung der 24 vorhandenen Cluster gegen `passive_tree.tres` und jede Meisterschaft gegen Talente, Kunstwerke und Karten (Daniel will keine Dopplungen).

### 5.5 Sektor-Schwellen

Ersatz für Attribute: Wer viele Punkte in einem Sektor hat, bekommt einen Bonus dieses Sektors. Gezählt werden vergebene Knoten nach ihrer Zone; ein Knoten einer Mischzone zählt für beide Sektoren halb.

| Sektor | ab 10 Punkten | ab 20 | ab 30 |
|---|---|---|---|
| Zerstörung | +3 % Schaden | +6 % | +10 % |
| Beständigkeit | +5 % Leben | +10 % | +15 % |
| Gewandtheit | +2 % Abklingzeitverringerung | +4 % | +6 % |

Die Ansicht zeigt je Sektor einen Zähler am Außenrand. Werte in `PassiveTreeConfig` (`zone_thresholds`).

### 5.6 Große Fassung

- Der Baum bekommt eine fünfte Fassung, die **große Fassung**. Sie nimmt ein **1×2-Relikt** auf (oder ein 1×1-Relikt). Die vier vorhandenen Fassungen nehmen weiter nur 1×1.
- `PassiveSocketDef` bekommt `accepts_large: bool`. `RELIC_TOO_LARGE_FOR_TREE_SOCKET` gilt nur noch für Fassungen ohne dieses Feld.
- **Lage:** im äußeren Ring auf dem Weg zwischen `festung` und `schutzwall` (Sektor Beständigkeit), also weit vom Start und gegenüber den Schadens-Clustern. Wer sie will, gibt dafür Punkte in Zerstörung auf.
- Sie kostet einen Punkt wie jeder Knoten und gibt selbst nichts. Prägen, Umprägen und Leeren wie bei den anderen Fassungen (Stäbe-PRD 7.7): beim Juwelier, nur wenn sie vergeben ist; zurückgenommen bleibt das Relikt liegen und wirkt nicht.
- 1×2-Relikte sind die legendären und die verfluchten. „Gleiche Relikte wirken einmal“ gilt weiter über Items und Fassungen hinweg. Relikte wirken wie bisher nur im Dungeon.
- Anzeige: größer und länglich statt eckig, mit dem Stein des Relikts; eigener Effekt beim Prägen.

### 5.7 Messung der Spielerstärke (Budget vertagt)

Stamm-Knoten der Berufungen, Sektor-Schwellen und einige Meisterschaften geben **vorhandene** Werte (Leben, Krit, Schaden). Die fließen in die Endwerte und würden damit die gemessene Stärke heben; ein Faktor 1 allein hilft da nicht. Deshalb:

- `PlayerPower`, `PowerBreakdown`, die Referenzfiguren und die Build-Suche (`test_passive_build_search.gd`) rechnen **ohne** Berufung, **ohne** Sektor-Schwellen und **ohne** Meisterschaften. Die Domain bekommt die Endwerte dafür in zwei Fassungen: „gemessen“ (wie heute) und „im Kampf“ (mit allem).
- Die Stärke-Anzeige des Spielers nutzt bis zum Feintuning die gemessene Fassung und sagt das im Tooltip („Berufung, Schwellen und Meisterschaften sind noch nicht eingerechnet“).
- Die sieben neuen Cluster geben nur neue Werte und Effekte (Elementschaden, Zustandsstärke, Wirkungsbereich, Barriere, Schaden nach Gegnerart), die `PlayerPower` nicht liest; ihre Faktoren stehen auf 1.
- Ein Test hält fest: Die Stärke jeder Referenzfigur ist mit und ohne Berufung gleich. Wird ein Budget-Test trotzdem rot, wird die Quelle aus der Messung genommen oder gedrosselt, nie die Grenze angehoben (Regel 13).

### 5.8 Umbau des Baums und Migration

- Mit 17 statt 10 Clustern im äußeren Ring ändern sich Winkel und Nachbarn. Die IDs der Cluster-Knoten bleiben, aber Wegknoten zwischen alten Nachbarn (`way:<a>:<b>:<n>`) entfallen oder entstehen neu.
- **Migration (nächste Schema-Version):** Der ganze Baum wird einmal zurückgesetzt, alle Punkte sind frei, ein Hinweis erklärt es (wie beim Stäbe-PRD). Relikte in Fassungen bleiben liegen und wirken wieder, sobald die Fassung vergeben ist. Die vier Fassungen liegen im mittleren Ring und ändern sich nicht; die große Fassung ist neu und leer.
- Die Generator-Tests werden nachgezogen: zusammenhängend, alles erreichbar, keine Überlappung, eindeutige IDs, zweimal bauen ergibt dasselbe; die Knotenzahl liegt neu zwischen 280 und 320.
- Es bleibt bei 50 Punkten: Der größere Baum heißt mehr Auswahl, nicht mehr Stärke.
- Die Balancing-Suche nach der stärksten Knotenliste (`test_passive_build_search.gd`) läuft auf dem neuen Baum mit Faktoren 1 für alles Neue; der Budget-Test bleibt grün.

### 5.9 Optik

- Neue Cluster in den Farben ihrer Sektoren; Element-Cluster mit einem Schimmer in der Element-Farbe.
- Jeder Schlüsselknoten bekommt ein eigenes gezeichnetes Zeichen und beim Vergeben einen eigenen Effekt (Geisterhaut: die Lebensleiste im Kopf des Fensters verwandelt sich sichtbar in Barriere).
- Meisterschafts-Wahl als kleine Karte mit drei Optionen, Akzent des Themas.
- Leistung: Der Baum zeichnet weiter nur, was im Fenster liegt; Bildzeit mit rund 300 Knoten vorher und nachher messen.

---

## 6. Regeln-Fenster, Enzyklopädie, Dev-Werkzeuge

- **Regeln-Fenster (Regel 12):** neue Seite `InfoSection.Category.VOCATIONS` „Berufungen“ (Regeln, je Berufung alle acht Knoten). Die Seite `PASSIVE_TREE` bekommt die neuen Cluster, Schlüsselknoten, Meisterschaften und Sektor-Schwellen.
- **Begriffe** als `StatTermDef`: Berufung, Kernregel, Meisterschaft, Sektor-Schwelle.
- **Enzyklopädie:** eigenes Kapitel „Berufungen“; vor der Freischaltung „???“. 
- **Dev-Werkzeuge:** Berufung freischalten, Berufungspunkte setzen, Schwarzglut geben.
- **CHANGELOG** je spielersichtbarer Änderung.

---

## 7. Etappen

Jede Etappe: Tests zuerst (rot sehen), dann umsetzen, `powershell -File tools/check.ps1` grün, ein Commit je Zweck (Logik und Szenen getrennt), Bericht (fertig / bewusst anders / offene Fragen), Stopp bis „weiter“.

| Nr. | Inhalt | Prüfschritt |
|---|---|---|
| 0 | Lesen: Erstsiege je Stufe in `boss_records`; Zuordnung der Cluster zu Themen; Dopplungs-Prüfung der Meisterschaften; Vorher-Messung | Listen im Bericht |
| 1 | `PassiveRuleDef`, `CharacterRules`, Weitergabe an Lauf und Arena (noch ohne Inhalt) | Tests: leere Regeln ändern nichts; alle alten Tests grün |
| 2 | Berufungen Logik: Catalog, State, Punkte aus Erstsiegen, Wählen, Vergeben, Wechseln, Spielstand | Tests je Fehlercode; nur eine Kernregel; Wechsel kostet 3 Schwarzglut und lässt die Punkte |
| 3 | Pyromant, Sturmrufer, Blutmagier: alle 24 Knoten wirken | Je Kernregel Tests für Dungeon und Arena; Scheiterhaufen mit 20 Treffern; Donnerschlag höchstens 2 je Sekunde |
| 4 | Berufungs-Fenster, Navigation, Wahl-Moment | Bilder und Aufnahme; **Daniels Blick** |
| 5 | Baum: sieben Cluster, `TargetKindDamageEffect`, große Fassung, Generator-Tests, Migration mit Zurücksetzen | Generator-Tests grün; Migrationstest: Punkte frei, Relikte in Fassungen noch da; 1×2-Relikt passt in die große Fassung und in keine andere |
| 6 | Sieben Schlüsselknoten | Je Knoten Tests; Geisterhaut mit Blutpakt, Glaskanone und Aderlass; Kaltes Blut gegen tödlichen Treffer |
| 7 | Meisterschaften (24) und Sektor-Schwellen | Tests: Wahl nur mit großem Knoten des Themas; ruht ohne; Schwellen zählen Mischzonen halb |
| 8 | Baum-Ansicht: Zeichen, Meisterschafts-Leiste, Sektor-Zähler, Effekte | Bilder; Bildzeit-Messung |
| 9 | Regeln-Fenster, Enzyklopädie, Dev-Werkzeuge, CHANGELOG | Builder-Tests |

---

## 8. Akzeptanzkriterien

1. Nach dem ersten Sieg über den Deathknight lässt sich eine von drei Berufungen wählen; vorher ist der Eintrag gesperrt und sagt warum.
2. Berufungspunkte kommen aus Boss-Erstsiegen je Stufe; mit 6 Punkten ist genau eine Kernregel erreichbar.
3. Jede der sechs Kernregeln ändert sichtbar, wie man spielt, im Dungeon und im Boss-Kampf.
4. Ein Wechsel kostet Schwarzglut und behält die Punkte.
5. Der Baum hat 31 Cluster, 17 Schlüsselknoten und eine große Fassung, in die sich ein 1×2-Relikt prägen lässt; alle Generator-Tests sind grün.
6. Ein alter Spielstand lädt, hat alle Passivpunkte frei, einen Hinweis und seine Relikte in den Fassungen.
7. In jedem der acht Themen lässt sich genau eine Meisterschaft wählen, sobald ein großer Knoten des Themas vergeben ist.
8. Die gemessene Stärke aller Referenzfiguren ist unverändert, der Budget-Test grün.
9. Alles Neue steht im Regeln-Fenster und in der Enzyklopädie; jede Berufung hat eine eigene Akzentfarbe.

---

## 9. Annahmen (von Claude Code getroffen, bitte widersprechen, wenn etwas nicht passt)

| Nr. | Annahme | Warum |
|---|---|---|
| A1 | Die neuen Cluster kommen in den äußeren Ring, der Baum wird einmal zurückgesetzt. | Ein vierter Ring wäre mit 50 Punkten kaum erreichbar. |
| A2 | Es bleibt bei 50 Passivpunkten. | Mehr Punkte wären mehr Stärke. |
| A3 | Meisterschaften hängen an acht Themen, nicht an jedem der 31 Cluster. | 31 × 3 wären 93 Regeln; 24 lassen sich gut machen und testen. |
| A4 | Eine Meisterschaft kostet keinen Punkt. | Sie ist die Belohnung für den großen Knoten. |
| A5 | Berufungspunkte werden aus den Boss-Rekorden berechnet. | Kein neues Feld, das mit den Rekorden auseinanderlaufen kann. |
| A6 | „Gesättigt“ entfällt. | Dopplung mit Überfluss. |
| A7 | Der Wechsel kostet 3 Schwarzglut. | Startwert; teurer als einmal Verderben. |
| A8 | Scheiterhaufen ist eine wachsende Zahl je Gegner, keine Liste einzelner Brände. | Leistung bei 10 bis 20 Geschossen. |

---

## 10. Offene Fragen an Daniel

> **Daniel, 03.12.2026:** „Rest passt erstmal.“ Alle Vorgaben in der rechten Spalte gelten als entschieden, soweit unten nichts anderes steht.

| Nr. | Frage | Was gilt, bis du antwortest |
|---|---|---|
| F1 | Die Berufungspunkte hängen an den Boss-Stufen. Reichen die heutigen Stufen von Warlock, Deathknight und Seelenhirte plus Archivar für 6 Punkte in einem Tempo, das dir passt? Etappe 0 legt die Zahl vor. | Je Boss und Stufe ein Punkt, höchstens 6 vergebbar. |
| F2 | Baum einmal zurücksetzen (A1): in Ordnung? | Ja. |
| F3 | Sektor-Schwellen als Ersatz für Attribute: umsetzen, oder weglassen? | Umsetzen. |
| F4 | Am Abgrund deckelt das Leben bei 35 %. Soll die Lebensleiste das als eigene Marke zeigen, oder das maximale Leben sichtbar kürzen? | Eigene Marke. |
