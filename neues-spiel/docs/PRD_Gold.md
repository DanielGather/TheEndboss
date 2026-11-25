# PRD: Gold und Shop

Stand 24.11.2026, Entwurf von Claude Code nach Daniels Wünschen. Liegt wie die anderen PRDs ungetrackt
in `docs/`. Dritter Teil nach Einschmelzen und Essenzen.

## 1. Anlass

Daniel (22.11.2026): Items für Gold verkaufen und Taschen mit Gold vergrößern.
Daniel (24.11.2026): „Wir brauchen dann in der Navigationsleiste auch einen Button Shop, wo wir Sachen
zum Kaufen anbieten.“

Gold ist neu: Weder TheEndboss noch TheIdle haben eine Währung, es gibt also keine Referenzwerte. Alle
Zahlen unten sind Vorschläge.

## 2. Entscheidungen

| Frage | Entscheidung |
| --- | --- |
| Verkaufen | Ja, Items für Gold (Daniel, 22.11.) |
| Taschen | Mit Gold vergrößern (Daniel, 22.11.) |
| Shop | Eigener Knopf in der Navigationsleiste, von Anfang an da (Daniel, 24.11.) |
| Gold-Quellen | Verkaufen, dazu ab und zu 100 Gold in Truhen (Daniel, 24.11.) |
| Taschen | +1 Zeile je Stufe, Wirkung prüft Daniel im Spiel (24.11.) |
| Lager | Wächst auch, 5 Stufen (Daniel, 24.11.) |
| Aktives Raster | +1 Zeile, wenn alle Bosse auf der kleinsten Stufe geschafft sind, +1 weitere, wenn alle auf Stufe 4 geschafft sind (Daniel, 24.11.) |
| Massen-Fenster | Alle Qualitäten wählbar, dort auch alles verkaufen (Daniel, 24.11.) |

Verkäuflich (Ausrüstung, Schmuck, Rahmen), Warenliste und Preise: Daniel hat den Vorschlägen nicht
widersprochen, sie gelten bis zum Spieltest.

## 3. Regeln

### 3.1 Gold
- Gold ist eine ganze Zahl im Spielstand (nie negativ), kein Item: Es belegt kein Feld und hat keine
  Obergrenze. Im Code heißt es überall `gold_amount`, weil `GOLD` schon die Truhen-Stufe ist.
- Quellen: **Verkaufen** und **Truhen**: ab und zu 100 Gold (Vorschlag: Bronze 5 %, Silber 10 %, Gold
  20 %, in der Config).
- Beide Resets setzen Gold und Taschen-Ausbauten zurück wie das Inventar.

### 3.2 Verkaufen
- Ausrüstung, Schmuck und Rahmen aus **Lager und Taschen**. Nie aus dem aktiven Raster, nie Taschen und
  Stationen, nie Stücke mit geprägtem Relikt. Material und Essenzen nicht.
- Wert eines Stücks = Grundwert × Faktor der Qualität, abgerundet, mindestens 1:
  - Grundwert: je Barren im Rezept der Goldwert des Barrens. Beute ohne Rezept hat einen eigenen Wert.
  - Barrenwert: Kupfer 2, Eisen 10, Mithril 50. Boss-Beute ohne Rezept: Warlock 40, Deathknight 120
    (der Seelenhirte hat keine Ausrüstungs-Beute).
  - Faktor: Normal 1, Gut 1,25, Erlesen 1,75, Meisterwerk 3, Kunstwerk 8.
  - Upgrade-Stufen, Veredelung, Extra-Sockel und Rahmen-Typ ändern den Wert nicht.
- Beispiele: Kupferstiefel (2 Barren) Normal 4, Meisterwerk 12; Riegel (20 Barren)
  Normal 40.
- Verkaufen steht neben Einschmelzen: **Gold oder Essenz**, beides geht nicht. Deshalb sollen beide
  Wege lohnen; der Vergleich steht in der Rückfrage.
- Kein Rückkauf (nicht umkehrbar, deshalb immer mit Rückfrage).

### 3.3 Shop
- Ein festes Angebot, immer alles da. Kein Auffüllen nach Echtzeit und kein Tick (Regel 10).
- Vorschlag für Version 1 (bis zum Spieltest):

| Ware | Preis | Grenze |
| --- | --- | --- |
| Erzbeutel (weiterer) | 400 | insgesamt 2 |
| Schmuckschatulle (weitere) | 300 | insgesamt 2 |
| Lederrucksack (weiterer) | 1500 | insgesamt 2 |
| Startfunke | 60 | – |
| Würfelmarke | 80 | – |
| Bannsiegel | 80 | – |
| Knochen × 5 | 25 | – |

- **Nicht** im Shop: Ausrüstung, Relikte, Essenzen, Erz und Barren. Sie sind der Ertrag von Dungeon und
  Boss; käuflich würden sie den Fortschritt (Kupfer → Eisen → Mithril) abkürzen.
- Kauf schlägt fehl, wenn das Gold nicht reicht oder kein Platz ist; dann ändert sich nichts.

### 3.4 Taschen vergrößern
- Je Tasche (Instanz) Ausbaustufen: **+1 Zeile je Stufe, höchstens 3 Stufen**.
- Preise: 200 / 600 / 1800 Gold (Essenz-Tasche und Schatulle die Hälfte).
- Es ändert sich nur das Innere, nie die Außengröße. Vergrößert wird nie verkleinert, deshalb kann
  nichts herausfallen.
- **Lager:** 5 Stufen: 12 × 13 (300), 12 × 14 (700), 12 × 15 (1500), 13 × 16 (3000), 15 × 20 (50000).
  Stufe 4 und 5 von Daniel (24.11.).

### 3.4b Aktives Raster wächst durch Bosse
- Nicht käuflich. +1 Zeile (6 → 7), wenn jeder Boss mindestens auf Stufe 1 geschafft ist; +1 weitere
  (7 → 8), wenn jeder Boss mindestens auf Stufe 4 geschafft ist. Wird aus `BossRecord.highest_cleared_tier`
  berechnet, nicht gespeichert; gilt damit sofort auch für bestehende Spielstände.
- Hinweis beim Freischalten; das Raster und das Regeln-Fenster nennen den Fortschritt („Bosse Stufe 4:
  1 / 3“).
- „Alle Bosse“ sind fest Warlock, Deathknight und Seelenhirte (Etappe 1, Liste in der Config). Das bleibt
  so, auch wenn neue Bosse dazukommen (Daniel, 24.11.).
- Voll umrahmtes Raster heißt dann alle 56 bzw. 64 Felder.
- **Neuer Reset:** Verliert ein Reset die Boss-Siege, kommen Items aus den weggefallenen Zeilen ins Lager.

### 3.5 Keine Geldmaschine
Ein Test rechnet über alle Rezepte und Waren:
- Keine Ware lässt sich für mindestens ihren Kaufpreis verkaufen.
- Kein Rezept, dessen Zutaten alle käuflich sind, bringt beim Verkauf (Erwartungswert über die
  Qualitätschancen, höchstes Level, bester Zusatz) mindestens so viel Gold, wie die Zutaten kosten.

## 4. Bedienung

Grundlage: Skill `ui-ux-pro-max`. Verbindlich daraus: Rückfrage vor nicht umkehrbaren Aktionen, kurze
Erfolgsmeldung danach, nie nur über Farbe informieren, Text mit 4,5 : 1 Kontrast.

- **Navigation:** Knopf „Shop“ in einer neuen Gruppe „Handel“ (Handwerk ist leer, seit die Stationen im
  Lager liegen), Lucide-Symbol `store`. Akzentfarbe Bernstein `f2b84b` (Regel 14).
- **Goldstand:** im Kopf der Shop-Seite und im Lager-Kopf, Lucide-Symbol `coins` und Zahl.
- **Shop-Seite:** drei Reiter **Kaufen**, **Verkaufen**, **Platz** (Taschen und Lager).
  - Kaufen: Kacheln mit Symbol, Name, Wirkung, Preis, Grenze („1 / 2“). Nicht bezahlbar: Knopf gesperrt
    mit Text „Es fehlen 120 Gold“.
  - Verkaufen: wie Massen-Einschmelzen (höchste Qualität, verbesserte ja/nein, Vorschau mit Anzahl und
    Gold, Rückfrage), alle Qualitäten; Warnung bei Meisterwerken und Kunstwerken.
  - Das Fenster „Einschmelzen…“ unter dem Lager bekommt daneben „Verkaufen“ mit derselben Auswahl.
  - Taschen: je Tasche „5 × 4 → 5 × 5, 200 Gold“.
- **Einzeln verkaufen** im Verbessern-Fenster (Rechtsklick): „Verkaufen (12 Gold)“ neben „Einschmelzen“
  und „Zerstören“, mit Rückfrage.
- **Infokasten** eines Items: Zeile „Verkaufswert: 12 Gold“.
- **Töne:** `GOLD_EARNED` und `GOLD_SPENT` (zunächst ohne Datei).
- **Regeln-Fenster (Regel 12):** neue Seite „Gold und Shop“ mit Werten, Faktoren, Waren und Taschenstufen.

## 5. Config und Spielstand

- `GoldConfig`: Barrenwerte, Faktoren je Qualität, Werte der Beute ohne Rezept.
- `ShopConfig` mit `ShopOfferDef` (Item oder Verbrauchsgut, Menge, Preis, Grenze), `BagUpgradeConfig`
  (Zeilen je Stufe, Preise), `ShopUiConfig` (Texte, Farbe, Symbole).
- `FeatureFlags.Feature.SHOP` am **Ende** des Enums (gespeicherte Nummern bleiben), dazu ein Flag und
  ein Eintrag in der `FeatureRegistry`.
- Spielstand **Schema 23** mit Migration: `meta_progression.economy` mit `gold_amount`
  (0), `bag_upgrades: Dictionary[instance_id, stufe]` (leer) und `storage_upgrade_level` (0). Alle Stellen, die die Größe einer
  Tasche lesen, gehen über eine Funktion, die den Ausbau einrechnet.
- Domain nach Regel 5: `ItemSale`, `ShopPurchase`, `BagUpgrade` mit `plan_*`/`apply_*`.
- Fehlercodes: `SALE_NOTHING_SELECTED`, `SALE_NOT_SELLABLE`, `SALE_HAS_RELIC`, `SHOP_NOT_ENOUGH_GOLD`,
  `SHOP_LIMIT_REACHED`, `SHOP_NO_SPACE`, `BAG_UPGRADE_MAX_LEVEL`.

## 6. Balancing (Regel 13)

Der Shop verkauft keine Werte (keine Ausrüstung, Relikte, Essenzen). **Das größere aktive Raster ist
aber eine neue Power-Quelle** (48 → 56 → 64 Felder, bis +33 % Platz). Die Grenzen bleiben unverändert;
Grenzen und Referenzfiguren passt Daniel nach dem Spieltest an (24.11.). Verbrauchsgüter wirken nur im Lauf; ob ihr Preis passt, zeigt der
Spieltest.

## 7. Nicht enthalten

Rückkauf, wechselndes Angebot, Verkauf aus dem aktiven Raster, Gold für Upgrades oder Prägen,
Gold-Drops außer in Truhen.

## 8. Etappen

Jede Etappe: Tests zuerst, `tools/check.ps1` grün, Commit (Logik und Szenen getrennt), Bericht, Stopp.

1. ✔ **Config und Verkaufswert (Domain):** `GoldConfig`, Wert eines Stücks, Test gegen Geldmaschinen.
2. ✔ **Spielstand:** Schema 23 mit Migration und Resets.
3. ✔ **Verkaufen:** Domain, GameState, Massen-Fenster, Infokasten, Verbessern-Fenster, Goldstand.
4. ✔ **Shop-Seite:** Navigation, Reiter Verkaufen (Masse) und Kaufen.
5. ✔ **Taschen und Lager vergrößern:** Domain und Reiter Platz.
6. ✔ **Aktives Raster durch Bosse.**
7. ✔ **Gold in Truhen.**
8. ✔ **Abschluss:** Regeln-Seite, Töne, Changelog, Bericht.

## 9. Offene Fragen an Daniel

1. bis 5. beantwortet (24.11., Kapitel 2).
6. und 7. beantwortet (24.11.): Boss-Liste fest (3.4b), Grenzen und Referenzfiguren nach dem Spieltest (6).
