class_name DetHash
extends RefCounted
## Deterministic integer hashing. Never use the global RNG in generation:
## the same seed and coordinates must give the same result on every machine.

const _MASK_32 := 0xFFFFFFFF


static func mix(seed_value: int, x: int, y: int, salt: int = 0) -> int:
	var h := (seed_value * 0x27D4EB2D + x * 0x165667B1 + y * 0x61C88647 + salt * 0x9E3779B1) & _MASK_32
	h = ((h ^ (h >> 15)) * 0x85EBCA6B) & _MASK_32
	h = ((h ^ (h >> 13)) * 0xC2B2AE35) & _MASK_32
	h = h ^ (h >> 16)
	return h


## Uniform float in [0, 1).
static func unit(seed_value: int, x: int, y: int, salt: int = 0) -> float:
	return float(mix(seed_value, x, y, salt)) / 4294967296.0
