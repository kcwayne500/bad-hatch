extends GdToolsTest
## Ported from BattlePets.Sim.Tests/DeterministicRngTests.cs.
## SplitMix64 known-answer vectors pin the exact bit stream across languages.

const KNOWN_SEED_12345_FIRST_3 := [
	2454886589211414944,
	3778200017661327597,
	2205171434679333405,
]
const KNOWN_SEED_DEADBEEF_FIRST_2 := [5395234354446855067, -2425071639551997662]


func test_same_seed_produces_identical_sequences() -> void:
	var a := SeededRng.new(12345)
	var b := SeededRng.new(12345)
	for i in range(100):
		assert_eq(a.next_u64(), b.next_u64(), "draw %d" % i)


func test_different_seeds_produce_different_sequences() -> void:
	var a := SeededRng.new(1)
	var b := SeededRng.new(2)
	var any_diff := false
	for i in range(10):
		if a.next_u64() != b.next_u64():
			any_diff = true
	assert_true(any_diff, "seeds 1 and 2 diverge within 10 draws")


func test_replayed_instances_produce_bit_identical_streams() -> void:
	var first := SeededRng.new(0xDEADBEEF)
	var second := SeededRng.new(0xDEADBEEF)
	for i in range(10):
		assert_eq(first.next_u64(), second.next_u64(), "u64 %d" % i)
		assert_eq(first.next_double(), second.next_double(), "double %d" % i)
		assert_eq(first.next_int(6), second.next_int(6), "int %d" % i)


func test_splitmix64_known_answer_vectors() -> void:
	var rng := SeededRng.new(12345)
	for expected in KNOWN_SEED_12345_FIRST_3:
		assert_eq(rng.next_u64(), expected)
	var rng2 := SeededRng.new(0xDEADBEEF)
	for expected in KNOWN_SEED_DEADBEEF_FIRST_2:
		assert_eq(rng2.next_u64(), expected)


func test_next_double_is_within_unit_interval() -> void:
	var rng := SeededRng.new(42)
	for i in range(1000):
		var v := rng.next_double()
		assert_between(v, 0.0, 1.0, "draw %d" % i)


func test_next_int_is_within_exclusive_max() -> void:
	var rng := SeededRng.new(7)
	for i in range(1000):
		assert_between(rng.next_int(6), 0, 5, "draw %d" % i)
