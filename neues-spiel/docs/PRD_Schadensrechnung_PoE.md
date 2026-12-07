# PRD: Schadensrechnung wie in PoE (Stab als Grundwert, ein Prozent-Topf)

Stand 07.12.2026, Entscheidungen Daniel 07.12.

## Ziel

Prozente rechnen immer vom Grundschaden der Waffe. Ein höherer Grundwert (Stab, flacher
Grundschaden aus Karten, später flache Item-Affixe) hebt damit automatisch alles, was Prozente gibt.
Flache Werte sind deshalb wertvoll, je mehr Prozente der Spieler hat.

## Rechnung (neu)

```
Treffer = (Grundschaden des Zaubers × Stab + flacher Grundschaden)
          × (1 + Summe aller Prozente)
          × Preise und andere „mehr“-Faktoren
```

- **Stab**: der Grundwert (`StaffItemDef.attack_damage` mal Qualität), z. B. 1 oder 1,5. Er steht
  als Zahl da.
- **Summe aller Prozente (ein Topf, Entscheidung Daniel)**: Angriffsschaden-Affixe der Ausrüstung,
  flache Angriffsschaden-Knoten des Passivbaums (beide heute als Prozent angezeigt, z. B. +12 %),
  Runen, Talente, Karten des Laufs, Relikte, Stabeigenschaft. Alles wird zusammengezählt und
  einmal malgenommen.
- **Bleiben Faktoren** wie heute: Preise der Runen (× 0,7), Prozent-Knoten des Passivbaums auf den
  Endwert („−15 % Angriffsschaden“), Tausch-Runen (Blutmagie, Lebensquell, Sturmschritt), Krit.
- **Werte bleiben (Entscheidung Daniel)**: Keine Zahl in Ausrüstung, Stäben, Runen oder Karten wird
  angepasst. Die Grenzen in `balancing_ladder.tres` fasst niemand an (Regel 13).

Beispiel: Stab 1,5, Ausrüstung +12 %, Schwere Glut +45 %, Feuerball 1 → heute 1,62 × 1,45 = 2,35,
neu 1,5 × (1 + 0,57) = 2,36. Mit Stab 1: heute 1,12 × 1,45 = 1,62, neu 1,57 (etwas schwächer).

## Etappen

1. **Endwerte trennen.** `FinalStats`/`CharacterStats` liefern den Grundwert (Stab) und die
   Prozente aus Ausrüstung und Passivbaum getrennt; Dungeon-Gewichtung (`DungeonStatCalc`) wirkt
   weiter auf den Ausrüstungsanteil. Tests zuerst.
2. **Dungeon.** `AbilityCharacterStats` trägt beides; `AbilityStats.compute` legt die Prozente in
   den Topf der Runen/Karten/Talente. Feuerwelle, Flammenmantel, Meteorschauer und andere Leser von
   `get_damage_scale()` rechnen mit Stab × (1 + Prozente). Tests zuerst.
3. **Boss-Kampf.** `SpellCombatStats`/`PlayerCombatProfile`/`BossFireballBoost` ebenso: Stab als
   Schaden, Prozente in den Topf des Boosts. Simulation (`balancing/`) liest dieselbe Rechnung.
4. **Anzeige.** „Schaden pro Treffer“: Zeile „Stab“ als Zahl, „Ausrüstung und Passivbaum +12 %“
   als Quelle in der Summe der Zuschläge, Hinweis zur Rechnung. Charakter-Fenster: Gesamtwert wie
   bisher in Prozent. Regeln-Fenster und Enzyklopädie erklären die Rechnung. CHANGELOG.
5. **Balancing-Bericht.** Budget- und Leitertests laufen lassen, Abweichungen an Daniel berichten,
   nichts an den Grenzen ändern.

Je Etappe: Tests zuerst, `check.ps1`, Commit, Bericht, Stopp bis „weiter“.
