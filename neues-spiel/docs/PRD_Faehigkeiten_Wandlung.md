# PRD: Wandlungen auf Stufe 5 und neue Verschmelzungen

Stand 22.11.2026, Entwurf von Claude Code nach Daniels Entscheidungen. Liegt wie die anderen PRDs
ungetrackt in `docs/`.

## 1. Anlass

Daniel (22.11.2026): Hat man eine Fähigkeit 5× gewählt, soll das nächste Level-up 3 Upgrades
anbieten, die die Fähigkeit noch einmal umbauen. Beispiele für den Meteor: „Die ganze Fläche wird
einmal mit Meteoren bedeckt, macht dafür aber nur 50 % Schaden“ und „Alle Meteore werden zu einem
großen zusammengefasst, dafür +30 % Abklingzeit“. Dazu die Frage, welche Verschmelzungen noch
fehlen. Heute gibt es genau eine (Feuersturm = Feuerwelle 5 + Flammenmantel 5); der Meteorschauer
hat keinen Partner.

## 2. Entscheidungen (Daniel, 22.11.2026)

| Frage | Entscheidung |
| --- | --- |
| Was passiert auf Stufe 5? | Das nächste Level-up bietet 3 **Wandlungen** dieser Fähigkeit an. |
| Wandlung und Verschmelzung | **Entweder-oder (Weg A):** Eine Wandlung schließt jede Verschmelzung mit dieser Fähigkeit aus. Wer verschmelzen will, lehnt die Wandlung ab. |
| Abgelehnt | Die Wandlung ist für den Rest des Laufs weg. |
| Reihenfolge | Eins pro Level-up, Verschmelzung zuerst (umgesetzt als gemeinsames Angebot, 3.3 und offener Punkt B). |
| Meteorschauer | Wird eine Karte mit 5 Stufen wie Feuerwelle und Flammenmantel. Bis Stufe 5: 8 Meteore, dazu AOE-Radius und Schaden. |
| Feuerball | Bleibt, wie er ist (keine Wandlung; seine Spezialisierung ist der Talentbaum). |
| Umfang | Alles in einem PRD: 9 Wandlungen und 3 neue Verschmelzungen. |
| Nach dem Ablehnen | Dasselbe Level-up wird normal gezogen. |
| Gemeinsames Angebot | Ja: eine bereite Verschmelzung steht links neben den Wandlungen. |
| Mehrere bereite Verschmelzungen | Alle zeigen. |
| Meteor-Stufen | Bis Stufe 5: 8 Meteore, **+80 % Radius, +80 % Schaden**. |
| Sternenregen | −60 % Schaden **und** Abklingzeit ×2,4 (22.11.: −10 % Schaden, +1 s). |
| Kartenbilder | Erst die vorhandenen nutzen. |
| Ewige Glut nach verbrauchter Phönixasche | Ja, anbieten und sofort aufladen. |
| DungeonWorld voll | Auslagern erlaubt. |
| Farben | Wie vorgeschlagen. |
| Optik | Mit Godot-Effekten (Partikel, Shader, Tweens), „mega gut aussehen“. Der Meteor bekommt dabei gleich eine neue Optik. |
| Ablauf | Alle Etappen ohne Stopp durchbauen; am Ende eine Liste mit Prüfpunkten für Daniel. |

## 3. Regeln

### 3.1 Wandlung

- Gilt für jede Option, zu der Wandlungen in der Config stehen: Feuerwelle (`fire_wave`),
  Flammenmantel (`flame_cloak`), Meteorschauer (`unlock_meteor_shower`). Feuerball und Feuersturm
  haben keine.
- Erreicht eine dieser Optionen ihre Maximalstufe (5), ist ihre Wandlung **fällig**. Das nächste
  Level-up ist das **Wandlungs-Angebot**: die Wandlungen dieser Fähigkeit (3), keine normalen Karten.
- Wählt man eine Wandlung, bleibt die Fähigkeit auf Stufe 5 mit allen Stufen-Boni. Die Wandlung
  setzt Faktoren auf diese effektiven Werte (Regel 9). Allgemeine Karten (Glühende Macht, Weite
  Flammen, Schnellzauber, Scharfes Auge, Tödliche Wucht) wirken weiter.
- Je Fähigkeit höchstens eine Wandlung je Lauf.
- Eine Wandlung belegt keinen Fähigkeitsplatz und zählt nicht als legendär.

### 3.2 Ablehnen

- Das Wandlungs-Angebot hat statt „Neu würfeln“ einen Knopf **„Wandlung ablehnen“**
  (InputMap-Action).
- Abgelehnt = für den Rest des Laufs weg. Die Fähigkeit bleibt auf Stufe 5 und kann weiter
  verschmolzen werden.
- Nach dem Ablehnen wird dasselbe Level-up normal gezogen, damit das Ablehnen kein Level-up kostet.
- Im Wandlungs-Angebot gibt es weder Verbannen noch Neu würfeln. Der Mitleids-Zähler (Pity) bleibt
  beim Wandlungs-Angebot unverändert.

### 3.3 Wandlung und Verschmelzung (Weg A)

- Eine Verschmelzung ist nur ziehbar, wenn alle Voraussetzungen auf Maximalstufe sind **und keine
  davon gewandelt oder schon von einer anderen Verschmelzung ersetzt ist**. Heute prüft
  `UpgradeRoller._is_fusion_ready` nur die Maximalstufe; mit dem Glutbeben (braucht ebenfalls die
  Feuerwelle) muss „ersetzt“ dazukommen.
- Wandlungs-Karten zeigen sichtbar auf der Karte (nicht nur im Tooltip), welche Verschmelzungen
  danach nicht mehr möglich sind, z. B. „Feuersturm, Glutbeben ist danach nicht mehr möglich“. Genannt
  werden nur Verschmelzungen, die bis dahin noch möglich waren. Vorlage wie
  `banish_fusion_warning_format`.
- Wird eine Wandlung fällig, während eine Verschmelzung mit dieser Fähigkeit schon ziehbar ist
  (Beispiel: Feuerwellen-Wandlung abgelehnt, jetzt erreicht der Flammenmantel Stufe 5), zeigt das
  Wandlungs-Angebot die Verschmelzung **links daneben**: [Feuersturm | W1 | W2 | W3]. Die ganze
  Entscheidung steht so auf einer Seite. Grund: Würde erst die Verschmelzung allein angeboten und
  nicht gewählt, käme sie wegen `fusion_guaranteed` bei jedem Level-up wieder, und die Wandlung käme
  nie. „Ablehnen“ lehnt dann nur die Wandlung ab; die Verschmelzung bleibt garantiert.
- Sind mehrere Verschmelzungen zugleich ziehbar (Feuersturm und Glutbeben teilen sich die
  Feuerwelle), erscheinen alle, im normalen Level-up wie im Wandlungs-Angebot. Heute wird nur eine
  gezogen.
- Nach der Wahl einer Verschmelzung sind die anderen mit derselben Voraussetzung nicht mehr möglich.

### 3.4 Meteorschauer mit 5 Stufen

- Aus „Meteorschauer freischalten“, Meteorschwarm (3×), Radius (5×) und Schaden (5×) wird **eine**
  Karte „Meteorschauer“ mit 5 Stufen. Die ID `unlock_meteor_shower` bleibt (das Relikt
  `vorbestimmung_meteorschauer` verweist darauf); die drei Einzelkarten
  (`meteor_shower_extra_meteors`, `meteor_shower_radius_boost`, `meteor_shower_damage_boost`)
  entfallen.
- Stufen (Daniel: bis Stufe 5 8 Meteore, +80 % Radius, +80 % Schaden):

| Stufe | Wirkung | Stand danach |
| --- | --- | --- |
| 1 | freischalten | 2 Meteore |
| 2 | +2 Meteore, +20 % AOE-Radius, +20 % Schaden | 4 Meteore, +20 % Radius, +20 % Schaden |
| 3 | +2 Meteore, +20 % AOE-Radius, +20 % Schaden | 6 Meteore, +40 % Radius, +40 % Schaden |
| 4 | +2 Meteore, +20 % AOE-Radius, +20 % Schaden | 8 Meteore, +60 % Radius, +60 % Schaden |
| 5 | +20 % AOE-Radius, +20 % Schaden | 8 Meteore, +80 % Radius, +80 % Schaden |

- Heute braucht man bis zu 14 Wahlen für 8 Meteore, +100 % Radius und +100 % Schaden; neu sind es
  5 Wahlen.
- Die Karte gilt nur noch für den Meteorschauer (`Scope.METEOR_SHOWER` wie Feuerwelle und Mantel).
- Technik: Eine Stufe trägt heute genau einen Effekt (`later_stack_effects`). Neu ein Sammel-Effekt
  (Vorschlag `CombinedUpgradeEffect`) mit `effects: Array[AbilityUpgradeEffect]`: Er trägt alle in
  die Summe ein, die Stärke-Zeile verbindet ihre Texte („+2 Meteore je Schauer, +20 % Schaden“). Die
  vorhandenen Meteor-Effekte bleiben die Bausteine.

## 4. Die 9 Wandlungen

Alle Zahlen sind Startwerte für den Spieltest und stehen in der Config der Wandlung (Regel 8, jedes
Feld mit `##`-Kommentar). Ausgangswerte auf Stufe 5 ohne weitere Karten:

- Meteorschauer: 8 Meteore, Radius 216, alle 2,5 s.
- Feuerwelle: Radius 275, alle 3,4 s, zweiter Puls nach 0,4 s.
- Flammenmantel: Radius 240, Tick alle 0,4 s, Gegner darin +10 % anfälliger.

### 4.1 Meteorschauer

**Sternenregen** (`meteor_starfall`)
- Wirkung: Statt einzelner Meteore fällt je Schauer ein Raster aus Meteoren über den ganzen
  sichtbaren Bereich, als Welle von einer Seite zur anderen. Die Richtung wird je Schauer aus vier
  gewürfelt (RNG des Laufs).
- Preis: 40 % Schaden je Meteor und 2,4-fache Abklingzeit (alle 6 s statt 2,5 s; Daniel, 22.11.:
  zuerst 50 % und ×2, dann 10 % weniger Schaden und 1 s mehr Abklingzeit).
- Werte: `damage_multiplier` 0,4 · `grid_spacing_factor` 1,4 (Abstand der Rastermitten als
  Vielfaches des Radius; bis etwa 1,41 ohne Lücken) · `sweep_duration_ms` 1000 ·
  `max_strikes_per_shower` 80 (Obergrenze für die Leistung) · `warning_alpha_multiplier` 0,5
  (blassere Warnkreise, damit Gegner-Geschosse lesbar bleiben) · `interval_multiplier` 2,4.
- Upgrades davor: Der Radius macht das Raster gröber (weniger, größere Meteore), der Schaden zählt
  voll; die Anzahl der Meteore wirkt nicht mehr.
- Technik: Der sichtbare Bereich kommt als Parameter (wie bei `MeteorSpawnPosition`).

**Weltenbrecher** (`meteor_worldbreaker`)
- Wirkung: Alle Meteore eines Schauers verschmelzen zu einem Riesenmeteor. Er zielt auf die
  dichteste Gegnergruppe im Spawn-Bereich und stößt beim Einschlag alle Getroffenen zurück. Ohne
  Gegner fällt er zufällig wie bisher.
- Preis: +30 % Abklingzeit und längere Vorwarnung.
- Werte: Schaden = Meteor-Schaden × Anzahl Meteore × `damage_factor` 1,0 · `radius_multiplier` 2,0
  (216 → 432) · `interval_multiplier` 1,3 · `warning_multiplier` 1,5 (1,5 s → 2,25 s) ·
  `knockback_px` 140.
- Upgrades davor: Alle zählen, die Anzahl wird zu Schaden.
- Ziel: Unter den Gegnern im Spawn-Bereich (`spawn_radius_around_player_px`) der, in dessen
  Riesenradius die meisten Gegner stehen; bei Gleichstand der nächste zur Figur. Reine
  Kreis-Mathematik in `domain/` (Regel 10).

**Glutkrater** (`meteor_ember_crater`)
- Wirkung: Jeder Einschlag hinterlässt ein Lavafeld, das Gegner darin verbrennt.
- Preis: −30 % Einschlagschaden.
- Werte: `impact_damage_multiplier` 0,7 · Lavafeld `radius_factor` 0,6 (des Meteor-Radius) ·
  `duration_ms` 3000 · `tick_ms` 500 · `tick_damage_percent` 20 (des Meteor-Schadens vor dem Preis)
  · `max_fields` 40 · `lifesteal_coefficient` 0,3 · Farben.
- Technik: `EmberPuddle`, `EmberPuddleField` und `EmberPuddlesView` von Glutsamen wiederverwenden,
  mit eigenen Parametern (`FirePuddleParams`).

### 4.2 Feuerwelle

**Druckwelle** (`firewave_shockwave`)
- Wirkung: Beide Pulse stoßen getroffene Gegner nach außen.
- Preis: −25 % Schaden.
- Werte: `damage_multiplier` 0,75 · `knockback_px` 150.

**Nachhall** (`firewave_echo`)
- Wirkung: Am Rand prallt die Welle ab und läuft zur Figur zurück. Auf dem Rückweg trifft sie jeden
  Gegner noch einmal (je Puls höchstens einmal).
- Preis: +25 % Abklingzeit.
- Werte: `interval_multiplier` 1,25 · `return_ms` 300 · `echo_damage_multiplier` 1,0.

**Herzschlag** (`firewave_heartbeat`)
- Wirkung: Die Welle pocht fast jede Sekunde; mit dem zweiten Puls von Stufe 5 wird daraus ein
  Doppelschlag („ba-dumm“).
- Preis: kleinerer Radius und viel weniger Schaden je Puls.
- Werte: `interval_multiplier` 0,25 (3,4 s → 0,85 s; Schnellzauber und Abklingzeitverringerung
  wirken weiter) · `radius_multiplier` 0,6 (275 → 165) · `damage_multiplier` 0,4.

### 4.3 Flammenmantel

**Aufheizen** (`cloak_heat_up`)
- Wirkung: Je Tick, den ein Gegner ununterbrochen in der Aura bleibt, nimmt er 15 % mehr Schaden von
  ihr, höchstens 10 Stapel (+150 %). Verlässt er die Aura, sind die Stapel weg.
- Preis: −40 % Grundschaden.
- Werte: `damage_multiplier` 0,6 · `bonus_per_tick_percent` 15 · `max_stacks` 10 ·
  `heated_tint` (Farbton eines Gegners mit vollen Stapeln).
- Technik: Stapel je Gegner-ID im Domain-Objekt des Mantels.

**Leichenzünder** (`cloak_corpse_igniter`, Name aus dem Katalog)
- Wirkung: Stirbt ein Gegner in der Aura (egal wodurch), explodiert er. Explosionen können weitere
  Gegner in der Aura töten und so Ketten auslösen.
- Preis: −25 % Aura-Schaden.
- Werte: `damage_multiplier` 0,75 · `explosion_radius_px` 90 · `explosion_damage_ratio` 4,0 (des
  Aura-Ticks nach dem Preis) · `max_explosions_per_second` 12 · `lifesteal_coefficient` 0 · Farbe
  und Dauer der Explosion.

**Glutpanzer** (`cloak_ember_armor`)
- Wirkung: Du nimmst 15 % weniger Schaden von allem. Nahkämpfer, die dich treffen, nehmen
  Rückschaden.
- Preis: −40 % Radius.
- Werte: `radius_multiplier` 0,6 (240 → 144) · `damage_taken_reduction_percent` 15 ·
  `thorns_damage_ratio` 3,0 (des Aura-Ticks) · `thorns_lifesteal_coefficient` 0.
- Technik: Die Minderung wirkt in `PlayerVitals.take_damage` als Faktor, den der Lauf setzt (nur im
  Dungeon).

## 5. Neue Verschmelzungen

Seltenheit Verschmelzung wie der Feuersturm: Karte garantiert, sobald bereit, mit Schimmer und
Sound, zählt nicht als legendär, nicht verbannbar. Der Schaden ist immer ein Anteil der Vorgänger
auf Stufe 5 (wie `FirestormStats`, Regel 9). Jede bekommt eine `accent_color` (Regel 14) und ein
Kartenbild (offener Punkt F).

### 5.1 Glutbeben (`ember_quake`)

- Voraussetzungen: Meteorschauer 5 und Feuerwelle 5, beide ohne Wandlung.
- Wirkung: Die Meteore fallen wie auf Stufe 5. Jeder Einschlag schickt eine Feuerwelle vom
  Einschlagspunkt aus. Die Feuerwelle um die Figur entfällt.
- Werte: `meteor_damage_ratio` 1,0 · `ring_radius_ratio` 0,6 (des Wellen-Radius auf Stufe 5) ·
  `ring_damage_ratio` 0,8 (des Wellen-Schadens auf Stufe 5) · `ring_expand_ms` 300 · Optik.
- Platz: 2 Fähigkeiten werden 1. Akzentfarbe (Vorschlag): Magmarot `#e0442a`.
- Die Feuerwelle kann damit in den Feuersturm **oder** ins Glutbeben.

### 5.2 Weltenbrand (`world_blaze`)

- Voraussetzungen: Feuersturm und Meteorschauer 5 ohne Wandlung. Eine Verschmelzung zweiter Stufe:
  Sie braucht Feuerwelle, Flammenmantel und Meteorschauer.
- Wirkung: Der Feuersturm bleibt, wie er ist. Die Meteore fallen nur noch im Sturmgebiet (Ring
  zwischen dem halben Wirbel-Radius und der Puls-Reichweite), öfter und stärker. Der Sog des Pulses
  zieht die Gegner in die Einschläge.
- Werte: `inner_radius_ratio` 0,5 (des Wirbel-Radius) · Außenrand = Wirbel-Radius × `pulse_scale` ·
  `meteor_damage_ratio` 1,3 · `interval_multiplier` 0,7.
- Platz: Feuersturm und Meteorschauer werden 1. Akzentfarbe (Vorschlag): Weißglut `#ffe9a8`.
- Gedacht als Ziel für die Dungeons ohne Ende.

### 5.3 Ewige Glut (`eternal_ember`)

- Voraussetzungen: Phönixasche (1) und Glutherz 3.
- Wirkung: Die Phönixasche lädt sich `recharge_sec` 120 s nach dem Auslösen wieder auf. War sie bei
  der Wahl schon verbraucht, beginnt das Aufladen sofort (offener Punkt G). Die Regeneration von
  Glutherz bleibt.
- Technik: Neue Option-Eigenschaft `keeps_required_effects` (Gruppe „Verschmelzung“): Die
  Voraussetzungen gelten als ersetzt (werden nicht mehr angeboten), ihre Effekte wirken aber weiter.
  Heute überspringt `RunUpgradeState.get_chosen_effects` ersetzte Optionen. `PhoenixRevive` gibt den
  verbrauchten Effekt nach der Ladezeit wieder frei.
- Leiste der Upgrades: Das Symbol ist während des Aufladens abgedunkelt, der Tooltip nennt die
  Restzeit.
- Kein Fähigkeitsplatz. Akzentfarbe (Vorschlag): Phönix-Karmin `#ff4f7b`.

## 6. Optik

- Alle neuen Effekte mit Godot-Mitteln: `GPUParticles2D`/`CPUParticles2D`, Shader, additive
  Mischung, `Tween`, kurzes Bildschirmwackeln wie beim Feuersturm. Alle Werte des Aussehens stehen in
  einer eigenen Optik-Resource der Fähigkeit (Regel 8); die Domain entscheidet, die Ansicht zeigt.
- Lesbarkeit: Effekte am Boden liegen unter Gegnern und Geschossen (`z_index` aus der Config),
  Warnungen bleiben klar erkennbar.
- **Neue Meteor-Optik** (Daniel: „der Meteor musste eh von den Effekten noch angepasst werden“):
  - Warnung: leuchtender Bodenkreis, der sich bis zum Einschlag von innen füllt, dazu ein
    Schatten, der wächst, während der Meteor näherkommt.
  - Fall: Ein glühender Meteor mit Feuerschweif (Partikel) fliegt schräg von oben auf den Punkt und
    kommt genau beim Einschlag an.
  - Einschlag: heller Blitz, Druckwellen-Ring, Funken und Gesteinsbrocken (Partikel), kurzes
    Wackeln; danach ein Brandfleck, der verblasst.
  - Riesenmeteor, Sternenregen, Lavafelder und die Einschlagswellen des Glutbebens bauen darauf auf.

## 7. Oberfläche

UI-Teile nach dem Skill `ui-ux-pro-max` (globale Regel); Container und zentrales Theme wie bisher.

### 6.1 Wandlungs-Angebot (Level-up-Overlay)

- Hinweiszeile: „Wandlung: Meteorschauer – wähle eine oder lehne ab“ (Text in der
  `DungeonUiConfig`).
- Neue Seltenheit **Wandlung**: Rahmenfarbe `color_transformation` (Vorschlag Türkis `#3fd8c0`,
  deutlich anders als Grau, Blau, Violett, Gold und Orange der anderen Seltenheiten), Beschriftung
  „WANDLUNG“, Schimmer und Einflug wie Legendär und Verschmelzung, Sound wie Legendär.
- Karte: Die Beschreibung ist die Wirkung, die Stärke-Zeile der Preis („Preis: −50 % Schaden“,
  Vorlagen in `UpgradeStrengthTexts`), darunter der Hinweis aus 3.3, falls eine Verschmelzung
  verloren geht.
- Knopf „Wandlung ablehnen“ an der Stelle von „Neu würfeln“. Tooltip: „Die Wandlung ist danach für
  diesen Lauf weg. Du bekommst stattdessen ein normales Level-up.“ Eigene InputMap-Action
  (Vorschlag `level_up_decline`). Die vorhandene Klicksperre beim Öffnen schützt vor versehentlichem
  Ablehnen.
- Verbannen und Neu würfeln sind ausgeblendet.

### 6.2 Leiste der gewählten Upgrades

- Die gewandelte Fähigkeit zeigt ihr Symbol mit Wandlungs-Marker (Rand in `color_transformation`),
  Tooltip z. B. „Meteorschauer – Weltenbrecher“.
- Neue Verschmelzungen ersetzen ihre Vorgänger in der Leiste wie der Feuersturm.

## 8. Regeln-Fenster (Regel 12)

- Neue Seite **„Wandlungen“** (neue `InfoSection.Category`, Beschriftung in
  `DungeonInfoUiConfig.category_labels`): die Regeln aus 3.1 bis 3.3 in kurzen Sätzen (Texte aus der
  Config), darunter je Fähigkeit ihre 3 Wandlungen mit Wirkung und Preis, gebaut aus den Configs.
- Seite Upgrades: Meteorschauer mit seinen 5 Stufen wie Feuerwelle und Flammenmantel; die drei
  entfallenen Karten verschwinden.
- Gruppe Verschmelzung: Glutbeben, Weltenbrand und Ewige Glut mit Voraussetzungen und Wirkung.
- Neuer Begriff „Wandlung“ als `StatTermDef` mit „i“-Tooltip.
- Jede Etappe trägt ihre Inhalte selbst ein.

## 9. Technik

- Namen und Pfade sind Vorschläge; der Code gewinnt.
- **Seltenheit:** `UpgradeRarity.Rarity.TRANSFORMATION = 5` (feste Zahl wegen der `.tres`), nicht in
  `ORDER` (wird nie zufällig gezogen), in `DISPLAY_ORDER`, `is_special` = ja.
- **Option:** `AbilityUpgradeOption.transforms_option_id: String` (Gruppe „Wandlung“): die Option,
  die auf Maximalstufe sein muss. `validate()`: Pflicht bei der Seltenheit Wandlung, sonst verboten;
  `DungeonAbilitiesConfig.validate()` prüft, dass die ID eine Option mit `max_picks_per_run > 0`
  nennt. Dazu `keeps_required_effects: bool` (Gruppe „Verschmelzung“, nur für Ewige Glut).
- **Stand:** `RunUpgradeState` merkt sich je Basis-Option „gewandelt“ oder „abgelehnt“ und liefert
  die fällige Wandlung (Basis auf Maximalstufe, nicht ersetzt, noch nicht entschieden, mindestens
  eine Wandlung in der Config). Eine gewandelte Basis macht jede Verschmelzung mit ihr unmöglich.
- **Ziehung:** `UpgradeRoller.roll` liefert bei fälliger Wandlung das Angebot aus 3.2 und 3.3 und
  lässt die Pity unverändert; `reroll` und `replace_card` tun im Angebot nichts. Ablehnen: neue
  Funktion (Vorschlag `UpgradeRoller.decline_transformation(...)`), die die Ablehnung merkt und
  dasselbe Level-up normal zieht.
- **Wirkung:** Je Wandlung eine Effekt-Klasse (Regel 4), die sich über `accumulate_into` in die
  `AbilityEffectTally` einträgt; `MeteorShowerStats` und die Werte von Feuerwelle und Mantel lesen
  sie. Das Verhalten (Raster, Riesenmeteor, Lava, Rückstoß, Echo, Stapel, Explosionen, Rückschaden)
  steckt in `domain/` und wird mit Zeit und RNG als Parameter getestet (Regel 5). Rückstoß wie der
  Sog des Feuersturms (`FirestormAbility`) und der Rückstoß des Feuerballs (`push`).
- **Fähigkeiten:** Glutbeben und Weltenbrand bekommen je eine `DungeonAbility.Id`, einen `Scope`,
  eine Config (Vorschlag `EmberQuakeConfig`, `WorldBlazeConfig`) mit `validate()` und einen Test,
  der die `.tres` lädt (Regel 8), dazu Werte-Klassen wie `FirestormStats`.
- **`DungeonWorld` hat 987 von 1000 Zeilen** (gdlint-Grenze). Die Welt verdrahtet nur; neue
  Ansichten hängen an `UnlockedAbilityViews`, neue Abläufe kommen in eigene Helfer. Reicht der Platz
  nicht, vor einem Umbau Daniel fragen (offener Punkt H).
- **Power-Budget (Regel 13):** nicht betroffen. Lauf-Upgrades sind keine Quelle im `PowerBudget`
  (nur Ausrüstung, Passivbaum, Talente).
- **Dev:** Das Fenster „Dev: Upgrades“ kann schon Upgrades geben und Level-ups auslösen; damit lässt
  sich jede Fähigkeit auf Stufe 5 bringen. Kein neues Werkzeug nötig.

## 10. Etappen

Jede Etappe: Tests zuerst (GUT headless), Logik und Szenen/`.tres` in getrennten Commits (Regel 7),
`tools/check.ps1` grün, Eintrag in `CHANGELOG.md` unter `## 0.1.8`, Regeln-Fenster ergänzt. Daniel (22.11.2026): alle Etappen ohne Stopp durchbauen, am Ende
ein Bericht mit allen Prüfpunkten.

| # | Inhalt | Prüfpunkt im Spiel |
| --- | --- | --- |
| 1 | Meteorschauer als 5-Stufen-Karte (Sammel-Effekt, Stufen aus 3.4, drei Einzelkarten raus, Tests der alten IDs anpassen, Regeln-Fenster) | Eine Meteor-Karte mit Stufen; auf Stufe 5 fallen 8 Meteore |
| 2 | Neue Meteor-Optik (Abschnitt 6) | Meteore fallen sichtbar vom Himmel, schlagen mit Blitz, Funken und Brandfleck ein |
| 3 | Wandlungs-Regeln in Domain und Config (Seltenheit, Option-Felder, Stand, Ziehung, Ablehnen, Verschmelzung nur ohne Wandlung und ohne Ersatz, alle bereiten Verschmelzungen zeigen) | **Nichts Sichtbares** (es gibt noch keine Wandlung) |
| 4 | Wandlungs-Angebot im Overlay, Marker in der Leiste, Seite „Wandlungen“, Begriff „Wandlung“, erste Wandlung **Weltenbrecher** | Meteor auf 5 → nächstes Level-up zeigt Weltenbrecher und „Wandlung ablehnen“ |
| 5 | Sternenregen und Glutkrater | Meteor-Angebot mit allen 3 Wandlungen |
| 6 | Feuerwelle: Druckwelle, Nachhall, Herzschlag | Feuerwelle auf 5 → Angebot mit Hinweis „Feuersturm ist danach nicht mehr möglich“ |
| 7 | Flammenmantel: Aufheizen, Leichenzünder, Glutpanzer | Mantel auf 5 → Angebot; wurde die Feuerwelle abgelehnt, steht der Feuersturm links daneben |
| 8 | Verschmelzung Glutbeben | Meteor 5 und Feuerwelle 5 (beide abgelehnt) → Glutbeben |
| 9 | Verschmelzung Weltenbrand | Feuersturm und Meteor 5 (abgelehnt) → Weltenbrand |
| 10 | Verschmelzung Ewige Glut (`keeps_required_effects`, Aufladen, Leiste) | Phönixasche und Glutherz 3 → Ewige Glut; nach dem Auslösen lädt sie wieder auf |
| 11 | Abschluss: Regeln-Fenster und Patchnotes gesamt durchsehen, `docs/sprites.md` und `docs/asset-lizenzen.md` für neue Bilder | Ganzer Lauf mit Wandlung und Verschmelzung |

## 11. Tests (Auswahl)

- Config: Alle neuen `.tres` laden, `validate()` ist leer. Die Meteor-Option hat 5 Stufen mit den
  Summen aus 3.4 (8 Meteore, +80 % Radius, +80 % Schaden), aus der Config nachgerechnet.
  `transforms_option_id` nennt eine Option.
- Ziehung: Fällige Wandlung → genau ihre Wandlungen, keine anderen Karten; mit bereiter
  Verschmelzung diese links daneben; Pity unverändert; Neu würfeln und Verbannen wirkungslos;
  Ablehnen → normale Karten, die Wandlung kommt nie wieder; nach einer Wandlung keine Verschmelzung
  mit dieser Fähigkeit; Feuerwelle im Feuersturm → kein Glutbeben; zwei bereite Verschmelzungen →
  beide Karten; gleicher Seed → gleiches Ergebnis.
- Je Wandlung die Rechnung (Faktoren auf die Werte von Stufe 5) und das Verhalten: Raster deckt den
  Bereich, Riesenmeteor trifft die dichteste Gruppe, Lavafeld tickt und verschwindet, Rückstoß-Weg,
  Echo trifft je Puls einmal, Stapel wachsen und fallen weg, Kettenexplosion mit Obergrenze,
  Schadensminderung und Rückschaden.
- Verschmelzungen: Platz 2 → 1; Schaden aus den Vorgängern auf Stufe 5; Ewige Glut behält Glutherz
  und lädt nach `recharge_sec` wieder auf.
- Welt (Feature-Tests): Angebot nach Stufe 5, Ablehnen-Action, Ansichten erscheinen.
- Warteschleifen in Tests immer mit Obergrenze.

## 12. Abnahme

1. Der Meteorschauer ist eine Karte mit 5 Stufen; Stufe 5 = 8 Meteore, +80 % Radius, +80 % Schaden.
2. Feuerwelle, Flammenmantel oder Meteorschauer auf Stufe 5 → das nächste Level-up zeigt deren 3
   Wandlungen und „Wandlung ablehnen“, sonst nichts (außer einer bereiten Verschmelzung links).
3. Abgelehnt ist die Wandlung für den Lauf weg; das Level-up wird normal gezogen.
4. Nach einer Wandlung erscheint keine Verschmelzung mit dieser Fähigkeit; die Karte hat das vorher
   angekündigt.
5. Alle 9 Wandlungen wirken wie in Abschnitt 4 und zeigen Wirkung und Preis auf der Karte.
6. Glutbeben, Weltenbrand und Ewige Glut erscheinen garantiert, sobald sie bereit sind, und ersetzen
   ihre Vorgänger.
7. Feuerball und Feuersturm bleiben unverändert.
8. Regeln-Fenster: Seite „Wandlungen“, Meteor-Stufen, drei neue Verschmelzungen, Begriff „Wandlung“.
9. `tools/check.ps1` ist grün.

## 13. Offene Punkte

Alle Fragen vom 22.11.2026 sind beantwortet (Tabelle in Abschnitt 2).

## 14. Stand

Alle Etappen 1 bis 11 umgesetzt am 22.11.2026 (lokal committet, nicht gepusht), `tools/check.ps1`
grün. Bewusst anders als oben beschrieben:

- Wandlungen stehen nicht unter den Seltenheiten der Seite „Upgrades“, sondern nur auf der eigenen
  Seite „Wandlungen“ (keine doppelte Liste).
- Der Preis einer Wandlung steht in ihrer Beschreibung (fürs Regeln-Fenster) und kurz in der
  Stärke-Zeile der Karte; das Regeln-Fenster kennt die Stärke-Texte der Karten nicht.
- Weltenbrecher: Radius ×2 statt ×2,5 (bei 216 Grundradius sonst fast der halbe Bildschirm),
  Glutkrater: Lavafeld 0,6 statt 0,8 des Meteor-Radius.
- Sternenregen: jeder Meteor bekommt einen kleinen Zufallsversatz, damit das Raster natürlich wirkt.
- Leichenzünder: Tote kommen aus dem Gegner-Schritt der Welt (`HordeStep.deaths`), Glutpanzer liest
  die Nahkampf-Angreifer daraus (`HordeStep.melee_attacker_ids`).
- Glutbeben und Weltenbrand nutzen die Ansichten von Meteorschauer, Feuerwelle und Feuersturm;
  die Welt bekam keine neuen Knoten (DungeonWorld jetzt 990/1000 Zeilen).
- Ewige Glut hat keine eigene Akzentfarbe (sie ist eine Karte, keine Fähigkeit mit eigener Anzeige);
  Glutbeben färbt seine Wellen, Weltenbrand seine Warnkreise in der Akzentfarbe.
