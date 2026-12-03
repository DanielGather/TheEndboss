# PRD – Weitere Zauber, Auslöser und Runenwörter (Build-Vielfalt, Teil 5 von 6)

**Projekt:** TheEndboss – Godot 4.7.2 (GDScript)
**Bereich:** Vier weitere Fertigkeits-Runen, zweiter Zauberplatz im Stab mit Auslöser-Runen, Runenwörter, drei weitere Berufungen, Passivbaum
**Stand:** 03.12.2026 · Version 1.0 · Entwurf von Claude Code nach dem Gespräch mit Daniel
**Setzt voraus:** PRD 1 bis 4 sind umgesetzt.
**Gilt zusammen mit:** `CLAUDE.md` im Spielordner (Regeln 1–14), `PRD_Staebe_Runen_Passivbaum.md`, `PRD_Elemente_Zustaende.md`. Bei Abweichungen gilt der Code.

> **Pfade:** Code liegt unter `res://src/...`. Namen und Pfade hier sind Vorschläge. Bestehende Strukturen erweitern, Abweichungen im Etappen-Bericht nennen. Alle Zahlen sind Startwerte; das Balancing kommt später.
> **Budget (Daniel, 03.12.2026):** Neues zählt vorerst nicht zur gemessenen Spielerstärke (Faktoren 1, Gewichte 0). Die vier Grenzen in `balancing_ladder.tres` werden nicht angefasst, der Budget-Test bleibt nach jeder Etappe grün.

---

## 0. Entscheidungen (Daniel, 03.12.2026)

| Thema | Entscheidung |
|---|---|
| Zauber | Die Ideenliste ist angenommen: Frostlanze, Glutstrahl, Glutgeister und Runenmine kommen. |
| Zweiter Zauberplatz | Angenommen: ein Zweitzauber im Stab, der nicht selbst feuert, sondern ausgelöst wird. |
| Runenwörter | Angenommen: bestimmte Runen in bestimmter Reihenfolge ergeben eine Zusatzregel. |
| Berufungen | Frostweber, Runenmeister und Seelenrufer mit den vorgeschlagenen Kernregeln („bleiben genau so“). |
| Sets | **Keine Sets** aktuell. |
| Bindungsplatz | **Nur in den Boss-Stäben.** |
| Frost gegen Bosse | Frostleiste mit „spröde“ (PRD 1, 6.6); Frostlanze und Frostweber nutzen sie. |

**Von mir festgelegt:** Dieses PRD ist das größte der fünf. Es hat drei Blöcke, die sich einzeln umsetzen lassen: **A** Zauber und Berufungen (Etappen 1–8), **B** Zweitzauber und Auslöser (9–12), **C** Runenwörter (13–15). Die Barriere stand ursprünglich hier und steht jetzt in PRD 3.

---

## 1. Ziel

1. **Sieben Zauber, sieben Spielweisen.** Zu Feuerball, Kettenblitz und Pulsschlag kommen ein schweres Kontroll-Geschoss, ein Dauerstrahl, Begleiter und Fallen.
2. **Zwei Zauber in einem Stab.** Mit Auslösern entstehen Builds, in denen ein Zauber den anderen zündet, auch über Elemente hinweg.
3. **Die Reihenfolge der Runen zählt.** Runenwörter geben den Plätzen im Stab eine Ordnung und dem Spieler etwas zu entdecken.

---

## 2. Ist-Stand

Dieses PRD baut auf dem auf, was PRD 2 bis 4 hinterlassen: `StartSpell` (Dungeon) und `ArenaSpell` (Arena) als Schnittstellen je Zauber, Tags bis Kette (128), Einzelstück-Runen, `CharacterRules`, das Berufungs-System, der Baum mit 31 Clustern. Etappe 0 liest den dann aktuellen Stand und nennt Abweichungen. Bekannt von heute:

| Bereich | Heute | Datei |
|---|---|---|
| Fähigkeitsleiste | Plätze `fire`, `ability_secondary`, `blink`, `ability_1` bis `ability_3`; `ability_secondary` und `ability_1`–`3` sind leer. | `ability_bar_config.tres`, `project.godot` |
| Stab | Ein fester Platz für die Fertigkeits-Rune, `support_slot_count` Plätze für Unterstützung, höchstens `max_support_slots` (4). | `staff_item_def.gd`, `staff_config.tres` |
| Warlock | Feuerbälle, die die Arena verlassen, heilen ihn. Ob das für jedes Geschoss gilt, prüft Etappe 0; Vorgabe: ja. | `warlock_boss.gd` |

---

## 3. Scope

**In Scope:** vier Fertigkeits-Runen mit Verhalten in Dungeon und Arena; sieben Unterstützungs-Runen dazu; drei Berufungen; ein Cluster mit Schlüsselknoten Herdenführer; Bindungsplatz, fünf Auslöser-Runen und drei auslösende Unterstützungs-Runen; zehn Runenwörter mit Entdecken; Optik, Töne, Regeln-Fenster, Enzyklopädie; Spielstand.

**Out of Scope:** Sets; Talentbäume für neue Zauber (Frage F1 in PRD 2); Verderben von Stäben und Relikten; Elementschaden gegen den Spieler.

---

## 4. Block A: Vier Zauber

Alle lesen ihre Zahlen aus den Endwerten (Regel 9). Neue Tags: Kanal 256, Begleiter 512, Falle 1024 (alle `@export_flags`-Listen ergänzen; der Test aus PRD 1 prüft sie).

### 4.1 Frostlanze – Frost, Projektil – Akzent Gletscherweiß

| | Dungeon | Boss-Arena |
|---|---|---|
| Zielen | von selbst auf den nächsten Gegner | Maus |
| Geschoss | langsam (`projectile_speed_px` 420), durchschlägt 2 Gegner, `base_damage_factor` 2,2, Abklingzeit 1400 ms | dasselbe |
| Kälte | füllt doppelt so viel Kälte wie ein gewöhnlicher Frost-Treffer | füllt die Frostleiste des Bosses doppelt so schnell (PRD 1, 6.6) |
| Zersplittern | Trifft die Lanze einen **eingefrorenen** Gegner, zerspringt das Eis: 60 % des Treffers als Frostschaden im Umkreis 120, das Einfrieren endet | Trifft die Lanze einen **spröden** Boss, zerspringt Eis: 60 % des Treffers zusätzlich als Frostschaden am Boss und an Adds im Umkreis 120. „Spröde“ endet dadurch nicht. |

Alle Projektil-Runen passen. Verlässt die Lanze die Arena des Warlocks, heilt sie ihn wie ein Feuerball.

### 4.2 Glutstrahl – Feuer, Kanal – Akzent Weißglut

| | Dungeon | Boss-Arena |
|---|---|---|
| Zielen | haftet am nächsten Gegner in Reichweite 380 | Strahl zur Maus, solange `fire` gehalten wird; trifft das erste Ziel |
| Schaden | ein Treffer alle `tick_ms` (150), jeder mit eigenem Krit-Wurf; `base_damage_factor` 0,22 je Treffer | dasselbe |
| Aufheizen | +10 % Schaden je 0,5 s auf demselben Ziel, höchstens +100 %; ein neues Ziel beginnt bei 0 | dasselbe; Loslassen setzt zurück |
| Preis | solange der Strahl brennt, bist du 20 % langsamer | dasselbe |

Abklingzeitverringerung verkürzt den Takt. Der Strahl verlässt nie die Arena. Mit seinen vielen kleinen Treffern ist er der Zauber für Zustände und „bei Treffer“-Effekte; alles, was je Treffer auslöst, braucht deshalb seine Obergrenze je Sekunde.

### 4.3 Glutgeister – Feuer, Begleiter – Akzent Geisterorange (deutlich anders als das Geistergrün des Seelenhirten)

| | Dungeon | Boss-Arena |
|---|---|---|
| Begleiter | `spirit_count` (2) Geister schweben um die Figur und stürzen sich einzeln auf den nächsten Gegner im Umkreis 320 | dieselben; sie greifen Boss und Adds von selbst an |
| Schaden | ein Treffer je Geist alle 1200 ms, `base_damage_factor` 0,6, Krit und Lebensraub aus deinen Endwerten | dasselbe |
| Lebensdauer | Ein Geist erlischt nach 12 s und bildet sich nach 3 s neu | dasselbe |
| Befehl | – | `fire` gehalten: Die Geister greifen das Ziel am Mauszeiger an und machen dort 25 % mehr Schaden |

Geister können nicht getroffen werden. Du selbst zauberst mit diesem Stab nicht; deine Abklingzeitverringerung verkürzt den Angriffstakt der Geister.

### 4.4 Runenmine – Feuer, Fläche, Falle – Akzent Bernsteinrot

| | Dungeon | Boss-Arena |
|---|---|---|
| Legen | alle 1600 ms eine Mine an deine Position, höchstens 6 zugleich (die älteste zündet) | `fire` wirft eine Mine zum Mauszeiger, Reichweite 350 |
| Zünden | scharf nach 400 ms; explodiert bei Berührung durch einen Gegner | bei Berührung durch Boss oder Add, sonst von selbst nach 4 s |
| Schaden | `base_damage_factor` 2,5 im Umkreis 110 | dasselbe |

Alle Flächen-Runen passen (Linse, Ausdehnung, Verweilen, Strudel; Pulsieren verkürzt das Legen).

### 4.5 Wurf und Treffer bei diesen vier Zaubern

Ergänzung zur Tabelle in PRD 2, Abschnitt 4.3.

| Zauber | Ein Wurf ist | Ein Treffer ist |
|---|---|---|
| Frostlanze | ein Schuss | die Lanze an jedem Gegner; die Scherben des Zersplitterns an jedem Gegner |
| Glutstrahl | **jede volle Sekunde**, die der Strahl brennt (nicht jeder Takt) | jeder Takt, mit seinem kleinen Schadensfaktor 0,22 |
| Glutgeister | ein Angriffstakt aller Geister zusammen (alle 1200 ms) | jeder Stoß eines Geists |
| Runenmine | das Legen einer Mine | jeder Gegner in der Explosion |

Damit kostet Aderlass beim Glutstrahl 1 % Leben je Sekunde, nicht je Takt, und „jeder n-te Wurf“ (Überladung, Takt-Auslöser, Sperrfeuer) zählt Sekunden des Strahls. „Jeder n-te Treffer“ (Donnerschlag) zählt Takte und ist durch seine Obergrenze je Sekunde gedeckelt.

### 4.6 Sieben weitere Unterstützungs-Runen

Je drei Stufen als Item, Werte bis zur wirkenden Stufe 6 (PRD 3). Stufe 1 / 2 / 3.

| ID | Name | Passt zu | Wirkung | Preis |
|---|---|---|---|---|
| `pull` | Sog | Projektil | Das Geschoss zieht Gegner im Umkreis 60 / 80 / 100 in seine Bahn | −15 % Geschosstempo |
| `delayed_blast` | Zeitzünder | Projektil | Das Geschoss bleibt im ersten Ziel stecken und explodiert nach 1 s mit 140 / 170 / 200 % Schaden im Umkreis 70 | kein Durchschlag, kein sofortiger Treffer |
| `focus_beam` | Bündelung | Kanal | Aufheizen geht 30 / 45 / 60 % schneller | Reichweite −20 % |
| `split_beam` | Streulicht | Kanal | Der Strahl spaltet sich auf 1 / 2 / 2 weitere Ziele mit 40 / 40 / 55 % Schaden | kein Aufheizen auf den Nebenzielen |
| `pack` | Rudel | Begleiter | +1 / +1 / +2 Geister | jeder Geist −15 / −10 / −15 % Schaden |
| `burnout` | Opferglut | Begleiter | Geister erlöschen nach 6 s und explodieren dabei mit 150 / 200 / 250 % eines Treffers im Umkreis 90 | – |
| `chain_fuse` | Kettenzündung | Falle | Eine explodierende Mine zündet Minen im Umkreis 150 / 200 / 250; jede so gezündete macht 10 / 15 / 20 % mehr Schaden | – |

### 4.7 Woher die Fertigkeits-Runen kommen

| Rune | Quelle |
|---|---|
| Frostlanze | erster Sieg über den Seelenhirten |
| Glutstrahl | erster Sieg über den Archivar |
| Glutgeister | erster Abschluss des Friedhofs auf Stufe 5 |
| Runenmine | Händler, 600 Gold |

Danach alle beim Händler. Alte Spielstände bekommen nachgereicht, was sie schon verdient haben (wie in PRD 2).

### 4.8 Drei Berufungen

Regeln, Aufbau (Stamm, zwei Äste, je eine Kernregel) und Fenster wie in PRD 4.

**Frostweber** (Kontrolle) – Akzent Gletschertürkis

| Knoten | Wirkung |
|---|---|
| Stamm | +8 % Frostschaden · Kälte verfällt 30 % langsamer |
| Ast A | Einfrieren hält 0,5 s länger · +15 % Schaden gegen eingefrorene Gegner |
| **Kern A „Scherbenregen“** | **Eingefrorene Gegner zersplittern in der Fläche:** Stirbt oder taut ein eingefrorener Gegner, macht er 15 % seines maximalen Lebens als Frostschaden im Umkreis 120. Im Boss-Kampf: Endet „spröde“, nimmt der Boss 300 % eines Treffers als Frostschaden. |
| Ast B | +10 Barriere · unterkühlte Gegner machen 8 % weniger Schaden |
| **Kern B „Eispanzer“** | **Einfrieren gibt dir Barriere:** Jeder Gegner, den du einfrierst, füllt 5 % deiner vollen Barriere, höchstens viermal je Sekunde. Im Boss-Kampf: Wird ein Boss spröde, füllt das 30 %. |

**Runenmeister** (Stab und Runen) – Akzent Bernsteingold

| Knoten | Wirkung |
|---|---|
| Stamm | Verschmelzen kostet kein Material · +5 % Schaden je wirkender Unterstützungs-Rune |
| Ast A | Runen-Preise auf Abklingzeit sind um ein Fünftel kleiner · Runen-Preise auf Schaden sind um ein Fünftel kleiner |
| **Kern A „Fünfter Platz“** | **+1 Platz für Unterstützungs-Runen in jedem Stab**, auch über die Höchstzahl hinaus. |
| Ast B | Verderben zerbricht keine Rune mehr (der Ausgang wird zu „Nichts“) · Runenwörter zählen eine Stufe höher |
| **Kern B „Gebändigte Glut“** | **Zweischneidige Verderbnis-Boni verlieren ihren Nachteil:** Aderlass kostet kein Leben, Instabil fällt nie aus, Glaskern lässt dich nicht mehr Schaden nehmen, Einzelgängerin wird nie schwächer, die Leitrune wirkt auch selbst, Gefräßig belegt nur einen Platz. |

**Seelenrufer** (Begleiter) – Akzent Nebelviolett

| Knoten | Wirkung |
|---|---|
| Stamm | +10 % Schaden der Begleiter · Begleiter greifen 10 % schneller an |
| Ast A | +1 Geist · Begleiter haben 20 % mehr Reichweite |
| **Kern A „Erbe“** | **Begleiter erben deine Unterstützungs-Runen:** Der Stoß eines Geists zählt als Geschoss, seine Explosionen als Fläche. Runen, die sonst nicht zu Glutgeistern passen, wirken damit auf sie (Einzelheiten unter der Tabelle). |
| Ast B | Geister bilden sich 1 s schneller neu · +15 % Wirkungsbereich |
| **Kern B „Wiederkehr“** | **Erlischt ein Begleiter, explodiert er** (200 % eines Treffers, Umkreis 100) **und kehrt sofort zurück.** |

**Erbe im Einzelnen:** Durchbohren lässt einen Geist durch so viele weitere Gegner stürzen. Glutbersten lässt jeden Stoß explodieren. Schnelle Geschosse macht den Sturz schneller. Mehrfachprojektile und Feuerring geben je 2 zusätzliche Geschosse einen weiteren Geist, mit dem Schadens-Preis der Rune. Abpraller und Zielsuche tun nichts (Geister suchen ihr Ziel ohnehin). Flächen-Runen wirken auf die Explosionen aus Opferglut, Glutbersten und Wiederkehr. Runen, die zu allen Zaubern passen, wirken auch ohne Erbe.

Die Regeln zur Messung der Spielerstärke aus PRD 4, Abschnitt 5.7, gelten für diese drei Berufungen genauso.

### 4.9 Cluster „Gefolge“ und Schlüsselknoten Herdenführer

- Neuer Cluster `gefolge` im äußeren Ring (Sektor Beständigkeit/Zerstörung, Thema Angriff): kleine Knoten +1 % Schaden der Begleiter, großer Knoten +6 % und 10 % schnellerer Angriff.
- **Herdenführer:** Begleiter machen doppelten Schaden. Alle deine anderen Zauber und Fähigkeiten machen 70 % weniger.
- Der Baum hat danach 32 Cluster und 18 Schlüsselknoten. Weil sich Nachbarn im äußeren Ring wieder ändern, wird der Baum **noch einmal zurückgesetzt** (Regeln wie PRD 4, Abschnitt 5.8).

### 4.10 Optik der Zauber („Highend“)

Vor diesen Etappen den Skill `ui-ux-pro-max` verwenden. Werte in Look-Resources.
- **Frostlanze:** langer Eiskristall mit Lichtbrechung (Shader), Nebelschleppe, Reifspur am Boden; Zersplittern als Scherbenwolke mit kurzem Zeitdehnen des Effekts (nicht des Spiels).
- **Glutstrahl:** Strahl mit fließender Textur, der mit dem Aufheizen von Orange zu Weiß wird und dicker flimmert; Hitzeflimmern (Verzerrungs-Shader) um den Strahl; Funkenregen am Trefferpunkt; `PointLight2D` entlang des Strahls.
- **Glutgeister:** kleine Flammengestalten mit eigenem Gesicht und Schweif, sichtbares Anlaufnehmen vor dem Sturz, Erlöschen als Aufstieben, Neubildung aus Funken.
- **Runenmine:** leuchtendes Runenzeichen am Boden, das beim Scharfwerden einrastet und vor der Explosion aufblitzt; Explosion mit Bodenriss, der verblasst.
- **Leistung:** größte Friedhof-Horde; je Zauber mit seinen stärksten Runen höchstens 10 % schlechtere Bildzeit. Geister und Minen haben feste Obergrenzen.
- Töne je Zauber (Wurf, Treffer, Höhepunkt) als Einträge in `audio_config.tres`. Daniel schaut sich jeden Zauber an, bevor der nächste beginnt.

---

## 5. Block B: Zweitzauber und Auslöser

### 5.1 Bindungsplatz

- `StaffItemDef` bekommt `has_bound_spell_slots: bool`. Ein solcher Stab hat zusätzlich einen **Bindungsplatz** (zweite Fertigkeits-Rune) und einen **Auslöser-Platz** (eine Auslöser-Rune). Beide zählen nicht als Plätze für Unterstützungs-Runen.
- Startwert: Die vier Boss-Stäbe haben sie (Stab des Hexers, Knochenzepter, Runenzepter, Hirtenstab der Seelen), die Schmiede-Stäbe und der Lehrlingsstab nicht (Annahme A3).
- Der gebundene Zauber wird **nie von selbst gewirkt**. Fehlt die Auslöser-Rune, tut er nichts; das Runen-Fenster sagt es.
- Der Platz `ability_secondary` der Fähigkeitsleiste zeigt den gebundenen Zauber und die Sperrzeit seines Auslösers.
- Dieselbe Fertigkeits-Rune darf nicht in beiden Plätzen stecken (`RUNE_BOUND_SAME_SPELL`).

### 5.2 Was ein ausgelöster Zauber tut

- Er wirkt **einmal**, mit `triggered_damage_percent` (60 %) seines Schadens, am Ziel des Auslösers (oder an der Figur, wenn es keins gibt).
- Die Unterstützungs-Runen des Stabs gelten **nur für den Hauptzauber**. Der gebundene Zauber hat sein eigenes Element und legt dessen Zustand auf.
- Karten des Laufs für den Start-Zauber gelten nicht für ihn. Schlüsselknoten und Berufung gelten, wo sie zu seinen Tags passen.
- Einmal wirken heißt je Zauber: Feuerball ein Geschoss auf das Ziel · Kettenblitz eine Kette ab dem Ziel · Pulsschlag ein Puls um die Figur · Frostlanze eine Lanze · Glutstrahl 1 s Strahl auf das Ziel · Glutgeister ein zusätzlicher Geist für 6 s (höchstens 2 zusätzliche) · Runenmine eine Mine am Ziel.
- Gilt im Dungeon und im Boss-Kampf. Ausgelöste Geschosse können den Warlock heilen, wenn sie die Arena verlassen.

### 5.3 Auslöser-Runen

Eigene Runen-Art `TriggerRuneDef` (drei Stufen, verschmelzbar, verderben lässt sie sich nicht). Jede hat eine **Sperrzeit**, in der sie nicht erneut auslöst; das ist die Obergrenze gegen 10 bis 20 gleichzeitige Geschosse und den Glutstrahl.

| ID | Name | Löst aus | Sperrzeit Stufe 1 / 2 / 3 |
|---|---|---|---|
| `trigger_crit` | Krit-Auslöser | bei einem Krit des Hauptzaubers, am getroffenen Gegner | 1,5 / 1,2 / 1,0 s |
| `trigger_kill` | Todes-Auslöser | bei einem Kill durch den Hauptzauber, am Ort des Todes | 1,5 / 1,2 / 1,0 s |
| `trigger_blink` | Blink-Auslöser | bei jedem Blink, am Startpunkt; wirkt 2 / 3 / 4-mal hintereinander | an den Blink gebunden |
| `trigger_cadence` | Takt-Auslöser | bei jedem 6. / 5. / 4. Wurf des Hauptzaubers | – |
| `trigger_pain` | Schmerz-Auslöser | wenn du Schaden nimmst (auch auf die Barriere), um die Figur | 3 / 2,5 / 2 s |

Im Boss-Kampf gibt es selten Kills; der Todes-Auslöser zählt dort Adds und Ziele. Das steht im Text der Rune.

### 5.4 Drei auslösende Unterstützungs-Runen (ohne Zweitzauber)

Für Stäbe ohne Bindungsplatz. Sie passen zu allen Zaubern.

| ID | Name | Wirkung Stufe 1 / 2 / 3 | Obergrenze |
|---|---|---|---|
| `reverb` | Widerhall | Ein Krit wirkt den Hauptzauber mit 40 / 50 / 60 % Schaden noch einmal auf dasselbe Ziel | 2 je Sekunde; ein Widerhall löst keinen Widerhall aus |
| `death_spark` | Todesfunke | Ein Kill löst eine Nova aus: 50 / 65 / 80 % eines Treffers im Umkreis 80 | 4 je Sekunde; eine Nova löst keine Nova aus |
| `overcharge` | Überladung | Jeder zehnte Wurf macht 250 / 300 / 350 % Schaden und ist doppelt so groß | – |

„Widerhall“ heißt bewusst nicht „Echo“: Der Schlüsselknoten Zauberecho und die Karte Nachhall heißen schon ähnlich.

### 5.5 Optik

Ein ausgelöster Zauber ist als solcher zu erkennen: Ein kurzer Lichtfaden läuft vom Auslöser (Krit-Treffer, Leiche, Blink-Startpunkt, Figur) zum Ursprung des Zaubers, in der Akzentfarbe des gebundenen Zaubers; der Platz in der Fähigkeitsleiste blitzt mit. Runen-Fenster: Bindungsplatz und Auslöser-Platz sind sichtbar mit einer Linie verbunden.

---

## 6. Block C: Runenwörter

### 6.1 Regeln

- Ein Runenwort ist eine **Folge bestimmter Unterstützungs-Runen in benachbarten Plätzen, in genau dieser Reihenfolge** von links nach rechts.
- Steht das Wort im Stab, wirkt zusätzlich zu den Runen seine **Zusatzregel**. Die Runen behalten Wirkung und Preis.
- Die **Stufe des Worts** ist die niedrigste wirkende Stufe seiner Runen, höchstens 3. Der Runenmeister-Knoten hebt sie um eins, deshalb stehen in der Config Werte für die Stufen 1 bis 4.
- Verderbte Runen zählen als ihre Rune. Eine **Leitrune** bildet kein Wort (sie wirkt nicht selbst) und unterbricht die Nachbarschaft. Eine Rune, die nicht zum Zauber passt, zählt nicht.
- Jede Rune gehört zu höchstens einem Wort; bei Überschneidung gilt das Wort weiter links.
- Runenwörter wirken, wo ihre Runen wirken: im Dungeon und im Boss-Kampf.
- Config: `RuneWordCatalog` mit `RuneWordDef` (ID, Name, Runenfolge, Zusatzregel je Stufe als Effekt oder `PassiveRuleDef`, Akzentfarbe). `StaffLoadout` erkennt Wörter beim Bauen.

### 6.2 Entdecken

- Ein unbekanntes Wort steht in Regeln-Fenster und Enzyklopädie als „???“ mit der Zahl seiner Runen.
- Es wird bekannt, wenn man es **zum ersten Mal im Stab bildet** (mit einem kleinen Moment im Runen-Fenster) oder eine **Runentafel** findet: ein Item aus Gold-Truhen (5 %) und vom Archivar (sicher beim ersten Sieg), das beim Benutzen ein zufälliges unbekanntes Wort verrät.
- Bekannte Wörter stehen im Spielstand (nächste Schema-Version). Wirken tut ein Wort auch unentdeckt.

### 6.3 Die ersten zehn Wörter

| Wort | Runenfolge | Zusatzregel (Stufe 1; höhere Stufen stärker) |
|---|---|---|
| **Sperrfeuer** | Mehrfachprojektile → Schnellfeuer | Jeder fünfte Wurf schießt die doppelte Zahl Geschosse |
| **Sonnenrad** | Feuerring → Schnelle Geschosse | Die Geschosse des Rings fliegen in einer Spirale nach außen und treffen auf dem Weg mehrfach |
| **Jägerinstinkt** | Zielsuche → Durchbohren | Nach jedem Durchschlag sucht das Geschoss ein neues Ziel und macht 10 % mehr Schaden |
| **Querschläger** | Abpraller → Mehrfachprojektile | Beim ersten Abprallen teilt sich das Geschoss in zwei |
| **Wintergrab** | Frostwechsel → Glutbersten | Die Explosion füllt bei allen Getroffenen 30 % Kälte |
| **Gewitterzelle** | Blitzwechsel → Durchbohren | Stirbt ein geschockter Gegner, springt ein Blitz mit 50 % des letzten Treffers zum nächsten Gegner (höchstens 4 je Sekunde) |
| **Kugelblitz** | Überspannung → Gabelblitz | Der letzte Sprung jeder Kette explodiert im Umkreis 80 |
| **Herzfeuer** | Blutmagie → Schwere Glut | Über 90 % Leben +20 % Schaden; jeder Wurf kostet 1 % Leben |
| **Mahlstrom** | Strudel → Sammellinse | Gegner in der inneren Hälfte der Fläche nehmen 30 % mehr Schaden von ihr |
| **Weltenherz** | Ausdehnung → Verweilen → Pulsieren | Liegengebliebene Flächen wachsen jede Sekunde um 20 % |

Neun Wörter brauchen zwei Plätze und passen in die Eisenstäbe; Weltenherz braucht drei. Mit dem Stab der Resonanz sind Wörter aus zwei gleichen Runen möglich, hier aber nicht vorgesehen.

### 6.4 Optik

Bildet sich ein Wort, verbinden sich die Runen im Fenster mit einer leuchtenden Linie, der Name erscheint in der Akzentfarbe, beim ersten Mal mit einem eigenen Entdeckungs-Effekt und Ton. Im Raster zeigen die Punkte am Stab (`SocketPips`) ein verbundenes Paar. Im Kampf hat jede Zusatzregel ein sichtbares Merkmal.

---

## 7. Regeln-Fenster, Enzyklopädie, Dev-Werkzeuge

- **Regeln-Fenster (Regel 12):** je Zauber ein Abschnitt (Dungeon und Boss-Kampf, passende Runen); die Tabelle „Was wirkt mit welchem Zauber“ aus PRD 2 wächst um vier Spalten; neue Seiten `TRIGGERS` „Zweitzauber und Auslöser“ und `RUNE_WORDS` „Runenwörter“; die drei Berufungen auf der Seite der Berufungen.
- **Begriffe** als `StatTermDef`: Kanal, Aufheizen, Begleiter, Falle, Bindungsplatz, Auslöser, Sperrzeit, Runenwort, Runentafel.
- **Enzyklopädie:** alles Neue in den Kapiteln der Runen und Berufungen, Unentdecktes als „???“. 
- **Dev-Werkzeuge:** alle Runen und Runentafeln geben, Start-Zauber wechseln, Auslöser von Hand feuern, alle Wörter aufdecken.
- **Fehlercodes:** `RUNE_BOUND_SAME_SPELL`, `RUNE_NO_BOUND_SLOT`, `RUNE_WRONG_TRIGGER_SLOT`, `RUNE_TABLET_NOTHING_TO_REVEAL`.
- **CHANGELOG** je spielersichtbarer Änderung.

---

## 8. Etappen

Jede Etappe: Tests zuerst (rot sehen), dann umsetzen, `powershell -File tools/check.ps1` grün, ein Commit je Zweck (Logik und Szenen getrennt), Bericht (fertig / bewusst anders / offene Fragen), Stopp bis „weiter“.

| Nr. | Block | Inhalt | Prüfschritt |
|---|---|---|---|
| 0 | – | Lesen des Stands nach PRD 4; Warlock-Heilung je Geschoss; Vorher-Messung | Bericht |
| 1 | A | Frostlanze (Dungeon, Arena, Rune, Quelle) | Tests: doppelte Kälte, Zersplittern nur bei eingefrorenem Ziel, Boss-Zuschlag |
| 2 | A | Glutstrahl samt Tag Kanal, Bündelung, Streulicht | Tests: Aufheizen und Zurücksetzen, Takt mit Abklingzeitverringerung, langsamer beim Strahlen |
| 3 | A | Glutgeister samt Tag Begleiter, Rudel, Opferglut | Tests: Schaden aus den Endwerten, Lebensdauer und Neubildung, Befehl in der Arena |
| 4 | A | Runenmine samt Tag Falle, Kettenzündung; Sog und Zeitzünder | Tests: Höchstzahl, Scharfwerden, Selbstzündung in der Arena, Ketten |
| 5 | A | Optik und Töne der vier Zauber, je Zauber **Daniels Blick** | Bilder, Aufnahmen, Bildzeit |
| 6 | A | Frostweber, Runenmeister, Seelenrufer | Je Kernregel Tests für Dungeon und Arena; Gebändigte Glut je Bonus |
| 7 | A | Cluster Gefolge, Herdenführer, zweites Zurücksetzen des Baums | Generator-Tests; Migrationstest |
| 8 | A | Regeln-Fenster und Enzyklopädie für Block A | Builder-Tests |
| 9 | B | Bindungsplatz und Auslöser-Platz: Config, Einsetzen, Spielstand, Runen-Fenster | Tests je Fehlercode; Migration |
| 10 | B | Ausgelöstes Wirken je Zauber (sieben), Dungeon und Arena | Je Zauber ein Test; 60 % Schaden; Runen des Stabs gelten nicht |
| 11 | B | Fünf Auslöser-Runen, drei auslösende Unterstützungs-Runen | Tests: Sperrzeiten mit 20 gleichzeitigen Krits; keine Kette aus Auslösern |
| 12 | B | Optik, Fähigkeitsleiste, Regeln-Fenster für Block B | Bilder; **Daniels Blick** |
| 13 | C | Runenwörter: Katalog, Erkennen im `StaffLoadout`, zehn Zusatzregeln | Tests: Reihenfolge zählt, Leitrune unterbricht, Stufe des Worts, Überschneidung |
| 14 | C | Entdecken, Runentafel, Spielstand | Tests mit festem Seed; Migration |
| 15 | C | Optik, Regeln-Fenster, Enzyklopädie, Dev-Werkzeuge, CHANGELOG | Bilder; Builder-Tests |

---

## 9. Akzeptanzkriterien

1. Jede der vier neuen Fertigkeits-Runen startet einen Lauf und einen Boss-Kampf mit eigenem, sichtbar anderem Verhalten.
2. Jeder der sieben Zauber hat mindestens acht passende Unterstützungs-Runen.
3. In einem Boss-Stab feuert ein gebundener Zauber nur über seinen Auslöser, nie öfter als die Sperrzeit erlaubt, im Dungeon und im Boss-Kampf.
4. Ein Runenwort wirkt nur in der richtigen Reihenfolge in benachbarten Plätzen; ein unbekanntes Wort wird beim ersten Bilden entdeckt.
5. Alle sechs Berufungen sind wählbar, jede mit zwei Kernregeln, von denen eine erreichbar ist.
6. Alte Spielstände laden ohne Verlust; der Baum ist einmal mehr zurückgesetzt, Relikte in Fassungen sind noch da.
7. Die Bildzeit mit der größten Horde ist je Zauber höchstens 10 % schlechter als vorher.
8. Die gemessene Stärke aller Referenzfiguren ist unverändert; `dungeon_world.gd` und `boss_arena.gd` sind nicht länger.
9. Alles Neue steht im Regeln-Fenster und in der Enzyklopädie und hat eine eigene Akzentfarbe.

---

## 10. Annahmen (von Claude Code getroffen, bitte widersprechen, wenn etwas nicht passt)

| Nr. | Annahme | Warum |
|---|---|---|
| A1 | Glutgeister können nicht getroffen werden; sie „sterben“, indem sie nach 12 s erlöschen. | Gegner, die Begleiter angreifen, wären ein eigenes Zielsystem. Die Kernregel „stirbt ein Begleiter“ hängt am Erlöschen. |
| A2 | Mit Glutgeistern zaubert die Figur selbst nicht. | Sonst wären sie nur ein Zusatz zum Feuerball. |
| A3 | Den Bindungsplatz haben nur die vier Boss-Stäbe. | So bleibt Boss-Beute begehrt, und frühe Stäbe bleiben einfach. |
| A4 | Unterstützungs-Runen gelten nicht für den gebundenen Zauber. | Sonst müsste jede Rune für zwei Zauber zugleich gerechnet und erklärt werden. |
| A5 | Auslöser-Runen lassen sich nicht verderben. | Sie haben keine Wirkung, auf die ein Bonus greifen könnte. |
| A6 | Zehn Runenwörter zum Start, alle aus Runen der PRDs 1 bis 3. | Genug zum Entdecken; weitere sind reine Config. |
| A7 | Ein zweites Zurücksetzen des Baums für den Cluster Gefolge. | Der Cluster wäre in PRD 4 ohne Begleiter wirkungslos gewesen (Regel 9). Zurücknehmen kostet den Spieler ohnehin nichts. |
| A8 | Die Quellen der vier Fertigkeits-Runen wie in 4.7. | Jeder Boss gibt einen Zauber; einer ist käuflich, damit niemand festhängt. |

---

## 11. Offene Fragen an Daniel

> **Daniel, 03.12.2026:** „Rest passt erstmal.“ Alle Vorgaben in der rechten Spalte gelten als entschieden, soweit unten nichts anderes steht.

| Nr. | Frage | Was gilt, bis du antwortest |
|---|---|---|
| F1 | Sollen Glutgeister angreifbar sein und wirklich sterben können (mehr Aufwand, dafür echtes Beschwörer-Gefühl)? | Nein (A1). |
| F2 | Bindungsplatz nur in Boss-Stäben (A3), oder in jedem Stab? | Nur Boss-Stäbe. |
| F3 | Runenmeister Kern A gibt einen Platz über die Höchstzahl 4 hinaus, also bis zu 5. In Ordnung? | Ja. |
| F4 | Runentafeln: Soll man Wörter nur durch Ausprobieren und Tafeln finden, oder soll das Regeln-Fenster die Runenfolgen von Anfang an zeigen? | Nur durch Ausprobieren und Tafeln. |

---

## 12. Aus der Ideenliste umbenannt, verschoben oder nicht übernommen

Damit nichts stillschweigend verschwindet (gilt für alle fünf PRDs):

| Idee vom 03.12.2026 | Was daraus wurde |
|---|---|
| Talentbäume für neue Zauber | auf Daniels Entscheidung: eigenes **PRD 6** |
| Höchstens 8 zusätzliche Geschosse | auf Daniels Entscheidung: **Grenze entfällt** (PRD 3) |
| Frost gegen Bosse wirkungslos | auf Daniels Entscheidung: **Frostleiste**, voller Balken macht den Boss 5 s spröde (+20 % Schaden) |
| Nur 1×1-Relikte im Baum | auf Daniels Entscheidung: eine **große Fassung** für 1×2 (PRD 4) |
| Frostwandlung, Blitzwandlung | heißen **Frostwechsel, Blitzwechsel** („Wandlung“ ist der Umbau einer Fähigkeit auf Stufe 5) |
| Verderbnis-Ausgang „Wandlung“ | heißt **Umformung** |
| Seelenfunke, Blutpreis, Henker, Brennpunkt-Linse | heißen **Schildfunke, Aderlass, Gnadenstoß, Sammellinse** (zu nah an Funkenseelen, Blutpakt und Blutzoll, Henkersblick, Brennpunkt) |
| Schlüsselknoten Zeitschuld, Leerer Stab | heißen **Kaltes Blut, Reine Lehre** |
| Rune Echo | heißt **Widerhall** |
| Schock als Überschlag | auf Daniels Wunsch: Krits auf geschockte Gegner machen mehr Schaden |
| Verderbnis-Bonus Zustandsträger | ersetzt durch **Nachbrenner** (Zustände kommen seit PRD 1 von selbst) |
| Schlüsselknoten Gesättigt | gestrichen: dasselbe wie die Kernregel Überfluss des Blutmagiers |
| Barriere | von PRD 5 nach PRD 3 vorgezogen |
| Frostlanze, Glutstrahl, Glutgeister, Runenmine; Frostweber, Runenmeister, Seelenrufer; Herdenführer | in PRD 5 |
| Geschoss-Rune „Kette“ (springt nach dem Treffer weiter) | **nicht übernommen:** Das leisten Zielsuche mit Durchbohren und das Runenwort Jägerinstinkt; „Kette“ ist jetzt das Tag des Kettenblitzes |
| Rune „Ansteckung“ (Zustände springen beim Tod über) | **nicht übernommen:** Dopplung mit Lauffeuer, Sturmfront und Gewitterzelle |
| Boss-Runen (je Boss eine einzigartige Rune) | **zurückgestellt:** Die Bosse geben in PRD 2 und 5 schon je eine Fertigkeits-Rune; einzigartige Unterstützungs-Runen wären ein eigenes kleines PRD |
| Cluster „Auslöser“ im Passivbaum | **zurückgestellt**, bis Block B gespielt ist und klar ist, was ein Knoten dort verbessern soll |
| Stärke, Intelligenz, Geschick; Mana; Sets | nicht übernommen (Sets: Daniels Entscheidung; Attribute und Mana: mein Vorschlag, als Ersatz die Sektor-Schwellen in PRD 4) |
