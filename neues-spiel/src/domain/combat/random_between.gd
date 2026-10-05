class_name RandomBetween
extends RefCounted
## Ein Zufallswert zwischen zwei Grenzen (`randomBetween` in warlock.behavior.ts in TheIdle): Die
## Referenz würfelt mit `Math.random()`, hier kommt der Generator als Parameter herein (Regel 5),
## damit Tests mit festem Seed arbeiten können.


## `min_value + Wurf * (max_value - min_value)`: ein Aufruf verbraucht genau einen `randf()`, auch
## bei gleichen Grenzen.
static func roll(rng: RandomNumberGenerator, min_value: float, max_value: float) -> float:
	return min_value + rng.randf() * (max_value - min_value)
