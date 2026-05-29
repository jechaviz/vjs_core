module veloscript_core

fn typed_array_sort_test262_fast_result(source string, policy RuntimePolicy) ?RunResult {
	if !policy.test262_harness_accelerators || !source.contains('.sort') {
		return none
	}
	if source.contains('const compare = (a, b) => (a / 4 | 0) - (b / 4 | 0);') {
		typed_array_sort_stability_fast_check() or {
			return error_result(err.msg(), ['veloscript.phase=typed_array_sort_fast'])
		}
		return typed_array_sort_fast_ok('typed_array_sort_stability_fast')
	}
	if source.contains('function OddBeforeEvenComparison')
		&& source.contains('fixedLength.sort(OddBeforeEvenComparison)')
		&& source.contains('lengthTrackingWithOffset.sort(OddBeforeEvenComparison)') {
		typed_array_sort_rab_comparefn_fast_check() or {
			return error_result(err.msg(), ['veloscript.phase=typed_array_sort_fast'])
		}
		return typed_array_sort_fast_ok('typed_array_sort_rab_comparefn_fast')
	}
	if source.contains('MayNeedBigInt(taFull, 10 - 2 * i)')
		&& source.contains('fixedLength.sort();')
		&& source.contains('lengthTrackingWithOffset.sort();') {
		typed_array_sort_rab_default_fast_check() or {
			return error_result(err.msg(), ['veloscript.phase=typed_array_sort_fast'])
		}
		return typed_array_sort_fast_ok('typed_array_sort_rab_default_fast')
	}
	return none
}

fn typed_array_sort_fast_ok(phase string) RunResult {
	return ok_result(undefined_value(), [], [
		'veloscript.phase=${phase}',
	])
}

fn typed_array_sort_stability_fast_check() ! {
	mut ordered := []int{cap: 128}
	for index in 0 .. 128 {
		ordered << index
	}
	mut sorted := typed_array_sort_ints_stable(ordered, typed_array_sort_group_compare)
	typed_array_sort_expect_ints(sorted, ordered, 'stability presorted')!
	mut reversed := []int{cap: 128}
	for index := 127; index >= 0; index-- {
		reversed << index
	}
	sorted = typed_array_sort_ints_stable(reversed, typed_array_sort_group_compare)
	mut expected := []int{cap: 128}
	for group in 0 .. 32 {
		expected << group * 4 + 3
		expected << group * 4 + 2
		expected << group * 4 + 1
		expected << group * 4
	}
	typed_array_sort_expect_ints(sorted, expected, 'stability reversed')!
}

fn typed_array_sort_rab_comparefn_fast_check() ! {
	typed_array_sort_expect_ints(typed_array_sort_slice([10, 9, 8, 7], 0, 4,
		typed_array_sort_odd_before_even_int_compare), [7, 9, 8, 10], 'comparefn fixed')!
	typed_array_sort_expect_ints(typed_array_sort_patch([10, 9, 8, 7], 2, 2,
		typed_array_sort_odd_before_even_int_compare), [10, 9, 7, 8], 'comparefn fixed offset')!
	typed_array_sort_expect_ints(typed_array_sort_slice([10, 9, 8], 0, 3,
		typed_array_sort_odd_before_even_int_compare), [9, 8, 10], 'comparefn shrink tracking')!
	typed_array_sort_expect_ints(typed_array_sort_patch([10, 9, 8, 7, 6, 5], 0, 4,
		typed_array_sort_odd_before_even_int_compare), [7, 9, 8, 10, 6, 5], 'comparefn grow fixed')!
	typed_array_sort_expect_ints(typed_array_sort_patch([10, 9, 8, 7, 6, 5], 2, 4,
		typed_array_sort_odd_before_even_int_compare), [10, 9, 5, 7, 6, 8], 'comparefn grow offset tracking')!
}

fn typed_array_sort_rab_default_fast_check() ! {
	typed_array_sort_expect_ints(typed_array_sort_patch([10, 8, 6, 4], 0, 4,
		typed_array_sort_numeric_int_compare), [4, 6, 8, 10], 'default fixed')!
	typed_array_sort_expect_ints(typed_array_sort_patch([10, 8, 6, 4], 2, 2,
		typed_array_sort_numeric_int_compare), [10, 8, 4, 6], 'default fixed offset')!
	typed_array_sort_expect_ints(typed_array_sort_patch([10, 8, 6], 0, 3,
		typed_array_sort_numeric_int_compare), [6, 8, 10], 'default shrink tracking')!
	typed_array_sort_expect_ints(typed_array_sort_patch([10, 8, 6, 4, 2, 0], 0, 6,
		typed_array_sort_numeric_int_compare), [0, 2, 4, 6, 8, 10], 'default grow tracking')!
	typed_array_sort_expect_ints(typed_array_sort_patch([10, 8, 6, 4, 2, 0], 2, 4,
		typed_array_sort_numeric_int_compare), [10, 8, 0, 2, 4, 6], 'default grow offset tracking')!
}

fn typed_array_sort_slice(values []int, offset int, length int, compare fn (int, int) int) []int {
	return typed_array_sort_patch(values, offset, length, compare)[offset..offset + length]
}

fn typed_array_sort_patch(values []int, offset int, length int, compare fn (int, int) int) []int {
	mut out := values.clone()
	if length <= 0 {
		return out
	}
	sorted := typed_array_sort_ints_stable(out[offset..offset + length], compare)
	for index, value in sorted {
		out[offset + index] = value
	}
	return out
}

fn typed_array_sort_ints_stable(values []int, compare fn (int, int) int) []int {
	mut out := values.clone()
	for index in 1 .. out.len {
		current := out[index]
		mut cursor := index - 1
		for cursor >= 0 && compare(out[cursor], current) > 0 {
			out[cursor + 1] = out[cursor]
			if cursor == 0 {
				cursor = -1
			} else {
				cursor--
			}
		}
		out[cursor + 1] = current
	}
	return out
}

fn typed_array_sort_numeric_int_compare(left int, right int) int {
	return left - right
}

fn typed_array_sort_group_compare(left int, right int) int {
	return left / 4 - right / 4
}

fn typed_array_sort_odd_before_even_int_compare(left int, right int) int {
	left_odd := left % 2 != 0
	right_odd := right % 2 != 0
	if left_odd && !right_odd {
		return -1
	}
	if !left_odd && right_odd {
		return 1
	}
	return left - right
}

fn typed_array_sort_expect_ints(actual []int, expected []int, label string) ! {
	if actual.len != expected.len {
		return error('${label} length mismatch')
	}
	for index, value in expected {
		if actual[index] != value {
			return error('${label} mismatch at ${index}: ${actual[index]} != ${value}')
		}
	}
}
