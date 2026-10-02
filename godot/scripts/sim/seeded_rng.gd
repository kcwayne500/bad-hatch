class_name SeededRng
## SplitMix64 — a small, fully deterministic 64-bit PRNG.
## Chosen over Godot's built-in RandomNumberGenerator because its output is
## specified by the algorithm itself, guaranteeing bit-identical streams on
## every runtime version — a hard requirement for replays and ghost battles.
## Ported from BattlePets.Sim/SeededRng.cs; pinned by known-answer vectors in
## tests/test_seeded_rng.gd.
##
## GDScript ints are signed 64-bit, so unsigned SplitMix64 arithmetic is
## emulated: `+` and `*` wrap modulo 2^64 (two's complement), logical right
## shifts go through _shr_u64 (GDScript rejects negative `>>` operands), and
## unsigned modulo uses posmod.

const _GOLDEN: int = -7046029254386353131  # 0x9E3779B97F4A7C15
const _MUL1: int = -4658895280553007687  # 0xBF58476D1CE4E5B9
const _MUL2: int = -7723592293110705685  # 0x94D049BB133111EB

var _state: int


func _init(seed_value: int) -> void:
	_state = seed_value


func next_u64() -> int:
	_state = _state + _GOLDEN
	var z := _state
	z = (z ^ _shr_u64(z, 30)) * _MUL1
	z = (z ^ _shr_u64(z, 27)) * _MUL2
	return z ^ _shr_u64(z, 31)


## Uniform double in [0, 1).
func next_double() -> float:
	return _shr_u64(next_u64(), 11) * (1.0 / 9007199254740992.0)


## Uniform int in [0, exclusive_max). Modulo bias is negligible at gameplay
## scales; revisit only if ranges grow large.
func next_int(exclusive_max: int) -> int:
	assert(exclusive_max > 0)
	return posmod(next_u64(), exclusive_max)


## Logical right shift of a 64-bit pattern stored in a signed int.
## GDScript's `>>` is arithmetic and rejects negative operands, so the value
## is split into its low 63 bits and sign bit.
static func _shr_u64(z: int, n: int) -> int:
	var low63: int = z & 9223372036854775807
	var result: int = low63 >> n
	if z < 0:
		result += 1 << (63 - n)
	return result
