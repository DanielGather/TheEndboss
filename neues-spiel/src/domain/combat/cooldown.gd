class_name Cooldown
extends RefCounted
## Die Formel der Abklingzeit (calculateCooldownMs in cooldown.utils.ts, PRD_Blink Abschnitt 6 und 8
## in TheIdle). `cooldown_reduction` kommt fertig begrenzt aus den Endwerten
## (`GameState.get_final_stats().cooldown_reduction.total`, der Deckel steht in der
## `CharacterConfig`); hier findet keine zweite Begrenzung statt. Jede Fähigkeit mit eigener
## Basis-Abklingzeit (Feuerball, Blink, künftige) nutzt diese Funktion statt einer eigenen Rechnung,
## damit die Formel nie auseinanderläuft (Regel 9).


## Die Abklingzeit in Millisekunden: die Basis (Sekunden, vor der Verringerung) mal
## (1 - Verringerung).
static func calculate_cooldown_ms(base_cooldown_s: float, cooldown_reduction: float) -> float:
	return base_cooldown_s * 1000.0 * (1.0 - cooldown_reduction)
