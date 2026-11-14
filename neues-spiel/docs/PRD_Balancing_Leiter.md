# PRD – Balancing-Leiter: Stärke messen, Bosse und Dungeons darauf auslegen (Godot 4)

**Projekt:** TheEndboss – Godot 4.7 (GDScript)
**Bereich:** Ein gemeinsames Prinzip, mit dem neue Bosse und Dungeon-Stufen schwerer werden, während alter Inhalt sich leichter anfühlt, je stärker die Figur wird. Dazu gehören die Messung der Spielerstärke über alle Quellen, ein Budget je Quelle, 4 Stufen je Dungeon mit mehr Beute, Boss-Stufen mit Affixen und eine Dev-Tabelle, mit der Daniel das alles prüft, ohne jeden Kampf zu spielen.
**Grundlage:** `PRD_Dungeon_Skalierung.md` (Power, empfohlene Stärke, Kurven, Elite-Affixe, Balancing-Vorschau), `PRD_Boss3_Seelenhirte.md` (Abschnitt 4, Anpassung an die Figur), `PRD_Feuerball_Talentbaum.md`, `PRD_Account_Meilensteine.md`.
**Stand:** 14.11.2026 · Version 1.2

**Entscheidungen mit Daniel (14.11.2026, gelten vor dem Text unten):**
- **Leiter:** Krypta → Warlock → Dungeon 2 → Deathknight → Dungeon 3 → Seelenhirte. Dungeon 2 und 3 entstehen später (Dungeon 2 bringt Eisen für neue Rüstung).
- **Nur Dungeons sind Tore:** Krypta Stufe 1 geschafft schaltet Dungeon 2 frei, Dungeon 2 Stufe 1 schaltet Dungeon 3 frei. Bosse sind immer spielbar; die Bewertung zeigt, ob man bereit ist.
- **Jeder Dungeon hat 4 Stufen**, jede stärker als die vorige. Jede Stufe erhöht **jede Drop-Chance um 10 Prozentpunkte** (Skelett 15 % → 25 → 35 → 45 %).
- **Bosse bekommen Stufen mit Affixen**, die den Boss schwerer machen und mit besserer Beute belohnen (mehr Auswahl am Ende, bessere Qualität …).
- **Meilensteine:** Schwellen und Punkte bleiben, **jeder Punkt gibt weniger**. Die Zahlen schlägt die Dev-Tabelle vor.
- **Seelenhirte:** Anteil der Anpassung an die Figur auf 0. Er bekommt Stufen und Affixe wie die anderen und behält die Heilbremse. Danach testen und anpassen.
- **Boss-Affixe sind je Stufe fest vorgegeben** (in der Config des Bosses), nicht gewählt und nicht gewürfelt.
- **Budget:** Start Ausrüstung 60 %, Talente 20 %, Meilensteine 15 %. Alles so bauen, dass flexibel nachjustiert werden kann: Jede Zahl steht in einer `.tres`.
- **Später, eigenes PRD:** Beute für Deathknight und Seelenhirte, der Check des Ausrüstungssystems (passen die Werte der Items?), Dungeon 2 und 3.

---

## 1. Ziel

1. **Es gibt eine Zahl für die Stärke der Figur:** die bestehende Spielerstärke (`PlayerPower`). Sie zählt jede dauerhafte Quelle mit: Grundwerte, Ausrüstung samt Qualität und Aufwertung, Meilensteine und Talente.
2. **Jeder Inhalt hat eine Zielstärke:** jede Dungeon-Stufe (gibt es schon) und neu jede Boss-Stufe. Mit dieser Stärke soll der Kampf „angemessen“ sein.
3. **Die Leiter:** Neuer Inhalt hat eine höhere Zielstärke als der vorige. Wer darüber liegt, gewinnt leichter. **Das ist gewollt:** So spürt man den Fortschritt. Wer es schwer will, wählt eine höhere Stufe und bekommt dafür mehr Beute.
4. **Jede Quelle hat ein Budget:** Keine Quelle darf allein so viel Stärke geben, dass die Leiter kippt. Ein Test schlägt fehl, wenn eine Quelle ihr Budget überschreitet.
5. **Bosse bleiben fordernd durch Mechanik und Affixe,** nicht nur durch Lebenspunkte (Checkliste in Abschnitt 9).
6. **Daniel sieht alles in einer Dev-Tabelle:** Referenzfiguren × Inhalte, mit Bewertung, Kampfdauer und Treffern bis zum Tod.

**Grundprinzip (wie in allen PRDs):** Keine Magic Numbers im Code. Jeder Wert steht in einer `.tres`-Resource, ist im Inspector bearbeitbar und hat einen deutschen `##`-Kommentar (Einheit + Beispiel).

---

## 2. Ausgangslage (Ist-Stand 14.11.2026)

| Bereich | Heute | Problem |
|---|---|---|
| Krypta | Stufen ohne Obergrenze (`max_tier` = 0), Gegnerkurven, Power, empfohlene Stärke, Balancing-Vorschau | Mehr Stufen bringen keine bessere Beute; Power kennt keine Talente |
| Warlock, Deathknight | Feste Werte (`max_hp` 100) | Keine Stufen; mit besserer Ausrüstung nur noch leichter |
| Seelenhirte | Passt sich an die Figur an (`EncounterScaling`, Anteil 0,7) und bremst Heilung | Hebt 70 % jeder Verbesserung auf: doppelter Schaden bringt netto nur etwa +18 % |
| Boss-Beute | Nur der Warlock hat eine Beutetabelle | Deathknight und Seelenhirte geben nichts (später, eigenes PRD) |
| Talente | Wirken (Versengen, Brand, Splitter, Pfützen …) | Stehen weder in der Power noch im Kampfprofil |
| Meilensteine | 39 Punkte, je Punkt z. B. +0,1 Angriff oder +50 Leben | **Weit über dem Maß der Ausrüstung** (2.1) |

### 2.1 Meilensteine gegen Ausrüstung (nachgerechnet aus den `.tres`)

| Wert | Grundwert | Alle Ausrüstungsteile zusammen (ohne Qualität) | Ein Meilenstein-Punkt | Alle 39 Punkte in diesen Wert |
|---|---|---|---|---|
| Angriffsschaden | 1,0 | ≈ +0,55 | +0,1 | +3,9 |
| Leben | 100 | ≈ +230 | +50 | +1.950 |

Ein Punkt gibt so viel Leben wie die ganze Warlock-Brustplatte. Voll ausgebaut sind die Meilensteine etwa das 7- bis 8-Fache der gesamten Ausrüstung.

---

## 3. Begriffe

| Begriff | Bedeutung |
|---|---|
| **Power** | Spielerstärke aus `PlayerPower` (normiert: frische Figur = 100), neu mit Talenten. |
| **Zielstärke** | Die Power, mit der ein Inhalt (Dungeon-Stufe, Boss-Stufe) „angemessen“ ist. Im Code weiter `recommended_power`. |
| **Verhältnis** | Power ÷ Zielstärke. Bewertung wie heute: unter 0,8 „Sehr schwer“, unter 1,0 „Schwer“, unter 1,3 „Angemessen“, darüber „Leicht“. |
| **Quelle** | Woher Power kommt: Grundwerte, Ausrüstung, Meilensteine, Talente. Lauf-Upgrades (Level-ups im Dungeon) zählen **nicht**: Sie sind für alle gleich und gehören zum Inhalt. |
| **Budget** | Der größte Anteil an der Power, den eine Quelle voll ausgebaut geben darf. |
| **Boss-Affix** | Eine Verschärfung eines Boss-Kampfs (z. B. „Gepanzert“: mehr Leben). Ab Boss-Stufe 2 aktiv. |
| **Referenzfigur** | Fest beschriebene Beispielfigur (Ausrüstung, Meilenstein-Punkte, Talente) für die Dev-Tabelle. |
| **Kampfdauer (TTK)** | Leben des Bosses ÷ Schaden pro Sekunde der Figur, in Sekunden. |
| **Treffer bis Tod (HTD)** | Effektives Leben der Figur ÷ Schaden des stärksten normalen Boss-Angriffs. |

---

## 4. Die Leiter

```
Power →   Krypta 1–4      Warlock     Dungeon 2 1–4   Deathknight   Dungeon 3 1–4   Seelenhirte
          ├──┬──┬──┤      ├ St. 1–4 ┤ ├──┬──┬──┤       ├ St. 1–4 ┤   ├──┬──┬──┤      ├ St. 1–4 ┤
Tor:      Krypta Stufe 1 → Dungeon 2;  Dungeon 2 Stufe 1 → Dungeon 3.  Bosse: immer spielbar.
```

- Jeder Inhalt hat eine Zielstärke. Die Zielstärke von Stufe 1 des nächsten Inhalts liegt über der des vorigen. Alle Zielstärken stehen in Configs.
- **Beute treibt die Leiter:** Die Beute der Krypta und des Warlocks bringt die Figur ungefähr auf die Zielstärke von Dungeon 2, und so weiter. Ob das stimmt, zeigt die Dev-Tabelle (Referenzfigur „mit Beute bis hier“).
- **Alter Inhalt wird leicht:** Ein Verhältnis von 2 ist ausdrücklich erlaubt. Es gibt **keine** automatische Anpassung, die das aufhebt.
- Bosse sind immer spielbar. Die Boss-Auswahl zeigt Power, Zielstärke und Bewertung, damit man sieht, ob man bereit ist.

---

## 5. Power über alle Quellen

### 5.1 Was neu einfließt
- **Meilensteine:** Fließen schon über die Endwerte ein. Prüfen und mit einem Test absichern.
- **Talente:** Jede Talent-Wirkung schätzt ihren Beitrag als **DPS-Faktor**.
  - Wo es geht, wird er aus den Parametern gerechnet. Beispiel Brand: zusätzlicher Schaden über die Brenndauer ÷ Treffer-Schaden, mal angenommene Trefferquote.
  - Wo nicht (Splitter, Pfützen, Bumerang), steht ein geschätzter Faktor in der Config der Wirkung (`estimated_dps_factor`, `##`-Kommentar mit Herleitung).
  - `PlayerPower` multipliziert den DPS mit dem Produkt der Faktoren der gewählten Talente.
  - Annahmen (Trefferquote, Gegner in Reichweite) stehen in der `PowerConfig`, Gruppe „Talente“.

### 5.2 Aufteilung nach Quelle
`PlayerPowerResult` bekommt eine Aufteilung nach Grundwerten, Ausrüstung, Meilensteinen und Talenten. Gerechnet wird die Power ohne die Quelle gegen die Power mit ihr, in fester Reihenfolge, damit die Anteile zusammen 100 % ergeben.

---

## 6. Dungeon-Stufen

- **4 Stufen je Dungeon:** Die Krypta bekommt `max_tier = 4`. Die Gegnerkurven bleiben, wie sie sind (Leben ×1,18, Schaden ×1,10 je Stufe). Auf Stufe 4 ist die Krypta also etwa 1,64-mal so zäh und 1,33-mal so stark wie auf Stufe 1.
- **Mehr Beute:**
  - Neuer Wert `drop_chance_bonus_points_per_tier` (global in der `DungeonConfig`, je Dungeon und je Stufe überschreibbar), Startwert 10. Drop-Chance auf Stufe N = eingestellte Chance + (N − 1) × 10 Prozentpunkte, höchstens 100 %.
  - Das gilt für jeden Item-Drop der Gegner.
  - Erfahrungskugeln bleiben, wie sie sind (sonst levelt man auf hohen Stufen zusätzlich schneller, siehe PRD_Dungeon_Skalierung 6.2).
- **Tore:** Dungeon 2 bekommt `unlock_requirement` Krypta Stufe 1, Dungeon 3 bekommt Dungeon 2 Stufe 1. Das ist schon gebaut (`DungeonUnlockRequirement`) und muss nur eingetragen werden, sobald es die Dungeons gibt.
- **„Endlos weiterspielen“** nach einer geschafften Stufe bleibt, wie es ist.
- **Stufenwahl und Regeln-Fenster** zeigen die Drop-Chance je Stufe („+20 Prozentpunkte Beute“).

---

## 7. Boss-Stufen mit Affixen

### 7.1 Ablauf
- Jeder Boss hat **4 Stufen**. Stufe 1 entspricht den heutigen Werten, für bestehende Kämpfe ändert sich nichts.
- **Ab Stufe 2 kommt je Stufe ein Affix dazu:** Stufe 2 hat 1 Affix, Stufe 3 hat 2, Stufe 4 hat 3. Zusätzlich wachsen Leben und Schaden des Bosses leicht über Kurven (`ScalingCurve` aus dem Dungeon). Tempo-Werte wachsen nur linear und gedeckelt.
- Ein Sieg schaltet die nächste Stufe dieses Bosses frei. Gespeichert wird die höchste geschaffte Stufe je Boss (neues Schema, die Migration setzt alle Bosse auf „nichts geschafft“).

### 7.2 Affixe
- `BossAffixDef` (`.tres` je Affix): ID, Name, Symbol, Beschreibung, Wirkung, Gewicht für die Zielstärke. Sie stehen in einem gemeinsamen Pool. Ein Boss kann einzelne Affixe ausschließen, wenn sie nicht zu ihm passen.
- **Allgemeine Affixe** wirken bei jedem Boss über gemeinsame Schalter. Startvorschlag:

| Affix | Wirkung (Werte in der Config) |
|---|---|
| Gepanzert | Boss und Ziele +40 % Leben |
| Wütend | Mechaniken +25 % Schaden |
| Hastig | Angriffe und Bewegung des Bosses +15 % schneller |
| Seelenkälte | Regeneration und Lebensraub der Figur ×0,5 |
| Ungeduldig | Wut-Timer: nach X Sekunden steigt der Schaden des Bosses stetig |
| Zäh | Boss heilt sich bei jedem verfehlten Feuerball um mehr Leben (wie heute `miss_heal_percent_of_max_hp`, verdoppelt) |

- **Eigene Affixe je Boss** (z. B. beim Warlock „Doppelwand“: zwei Feuerwände gleichzeitig) kommen später, Boss für Boss.
- Welche Affixe auf welcher Stufe aktiv sind, ist je Boss fest eingestellt (`BossTierDef.affix_ids`).

### 7.3 Belohnung je Stufe
`BossTierRewardDef` je Stufe in der Config des Bosses. Startvorschlag:

| Stufe | Belohnung |
|---|---|
| 1 | wie heute |
| 2 | +1 Karte in der Beute-Auswahl |
| 3 | +1 Karte und eine Qualitätsstufe besser |
| 4 | +2 Karten und eine Qualitätsstufe besser |

Die Beute-Auswahl gibt es (`BossLootChoice`), ebenso die Qualitätsstufen (`quality_config.tres`). Beides wird nur angebunden.

### 7.4 Zielstärke und Anzeige
- Die Zielstärke je Boss-Stufe ist die Zielstärke von Stufe 1 × Kurven-Multiplikator × Produkt der Affix-Gewichte (jedes Affix hat ein `power_weight`, z. B. 1,15).
- Die Boss-Auswahl bekommt eine Stufenwahl, die aktiven Affixe mit Symbol und Tooltip, die Belohnung der Stufe sowie Power, Zielstärke und Bewertung.

### 7.5 Anpassung an die Figur
`EncounterScaling` bleibt eine Option je Boss, Standard ist aus (Anteil 0). Auch der Seelenhirte bekommt Anteil 0 (Entscheidung 14.11.); die Heilbremse bleibt.

---

## 8. Budget je Quelle

- `PowerBudgetConfig` (`.tres`): Je Quelle steht der größte Anteil an der Power einer voll ausgebauten Figur. Start: Ausrüstung 60 %, Talente 20 %, Meilensteine 15 %.
- Gemessen wird an der Referenzfigur „Endgame“. Die Meilenstein-Punkte werden dafür so verteilt, wie es am stärksten ist: Die Rechnung probiert jede Verteilung auf Angriff und Leben und nimmt die beste.
- **Ein Test** prüft das Budget und meldet einen Ausreißer verständlich, z. B. „Meilensteine geben 71 % der Power, Budget 15 %“.
- **Meilensteine:** Die Werte je Punkt werden gesenkt, bis der Test grün ist. Die Dev-Tabelle schlägt die Zahlen vor, Daniel entscheidet.

---

## 9. Checkliste für neue Bosse und Dungeons

Sie steht in `docs/LEITFADEN_Neuer_Boss.md` und verweist auf diese PRD.

**Boss**
1. Die Zielstärke von Stufe 1 liegt über der des Dungeons davor (Leiter).
2. **Kampfdauer mit Zielstärke:** 60–120 s. Das prüft die Dev-Tabelle.
3. **Treffer bis Tod mit Zielstärke:** 4–8 Treffer durch normale Angriffe.
4. **Mindestens eine Mechanik, gegen die Werte wenig helfen:** Schaden in Prozent des maximalen Lebens, eine Heilbremse oder eine Fläche, die man verlassen muss.
5. **Ein Schadens-Check** (Wut-Timer oder Ziele, die rechtzeitig fallen müssen).
6. Affix-Pool geprüft: Welche allgemeinen Affixe passen nicht? Gibt es eigene Affixe?
7. **Beute-Tabelle** vorhanden und für alle 4 Stufen sinnvoll.
8. **Regeln-Fenster:** Zielstärke, Mechaniken und Affixe erklärt (Regel 12).

**Dungeon**
1. 4 Stufen, das Tor zum Dungeon davor eingetragen.
2. Die Zielstärke von Stufe 1 liegt über der des Bosses davor.
3. Die Drops passen zur Leiter (z. B. Dungeon 2: Eisen).

---

## 10. Dev-Tabelle „Balancing-Leiter“

Sie erweitert die bestehende Balancing-Vorschau und ist nur im Debug-Build sichtbar.
- **Zeilen:** Referenzfiguren aus `ReferenceCharacterDef`-Resources (Ausrüstung als Item-Liste mit Qualität, Meilenstein-Punkte je Wert, Talent-Rang und gewählte Optionen). Start: „Frisch“, „Krypta-Beute“, „Warlock-Set“, „Warlock-Set + Meilensteine halb“, „Endgame“.
- **Spalten:** Krypta Stufe 1–4 und jeder Boss auf Stufe 1–4.
- **Zellen:**
  - Bewertung (farbig wie im Dungeon) und Verhältnis.
  - Bei Bossen zusätzlich Kampfdauer und Treffer bis Tod.
- **Unter der Tabelle:**
  - die Power-Aufteilung jeder Referenzfigur nach Quelle,
  - die Budget-Prüfung (Ampel).

---

## 11. Etappen

| # | Inhalt | Prüfung |
|---|---|---|
| 1 | Power zählt Talente (DPS-Faktoren, `PowerConfig`-Gruppe „Talente“), Aufteilung nach Quelle, Test: Meilensteine stecken in der Power | Tests mit nachgerechneten Werten |
| 2 | `ReferenceCharacterDef` + `.tres` der Start-Figuren; Rechnung Figur → Endwerte → Power | Tests: jede Referenzfigur gültig, Power wie nachgerechnet |
| 3 | `PowerBudgetConfig` + Budget-Prüfung + Test. Er ist rot, bis die Meilenstein-Werte gesenkt sind (Etappe 10); bis dahin als „bekannt rot“ markiert. | Test meldet den Ausreißer verständlich |
| 4 | Dungeon-Stufen: Krypta `max_tier` 4, Drop-Bonus je Stufe (Config + Rechnung + Anzeige in Stufenwahl und Regeln-Fenster) | Tests: 15 % → 25/35/45 %, Deckel 100 % |
| 5 | Boss-Stufen, Domain und Spielstand: Stufe je Boss, Kurven, `BossAffixDef` + Pool, Zielstärke je Stufe, neues Schema + Migration | Tests: Stufe 1 = heutige Werte, Migration |
| 6 | Affixe wirken in Warlock, Deathknight und Seelenhirte (allgemeine Schalter) | Tests je Affix und Boss |
| 7 | Belohnung je Stufe: Karten in der Beute-Auswahl, Qualitätsstufe | Tests |
| 8 | Boss-Auswahl mit Stufenwahl, Affixen, Belohnung und Bewertung (UI zuerst mit `ui-ux-pro-max`) | UI-Tests |
| 9 | Dev-Tabelle „Balancing-Leiter“ | UI-Test mit Referenzfiguren |
| 10 | **Einstellen mit Daniel:** Meilenstein-Werte senken, Zielstärken, Affix-Werte, Seelenhirte-Anteil. Nur `.tres`, kein Code. | Budget-Test grün, Tabelle plausibel |
| 11 | Regeln-Seite „Stärke und Stufen“ (inkl. Affixe), `LEITFADEN_Neuer_Boss.md`, CHANGELOG, NOTES, PLAN | Regeln-Test |

**Nicht in diesem PRD (später):** Beute für Deathknight und Seelenhirte, Check des Ausrüstungssystems, Dungeon 2 (Eisen) und Dungeon 3, eigene Affixe je Boss.

---

## 12. Offene Fragen an Daniel

Keine. Alle Fragen sind oben unter „Entscheidungen“ beantwortet.
