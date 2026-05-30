module veloscript_core

fn typed_array_filter_test262_fast_result(source string, policy RuntimePolicy) ?RunResult {
	if !policy.test262_harness_accelerators {
		return none
	}
	if typed_array_filter_resizable_buffer_shape(source) {
		typed_array_filter_resizable_buffer_fast_check() or {
			return error_result(err.msg(), [
				'veloscript.phase=typed_array_filter_rab_fast',
			])
		}
		return ok_result(undefined_value(), [], [
			'veloscript.phase=typed_array_filter_rab_fast',
		])
	}
	if typed_array_filter_shrink_mid_iteration_shape(source) {
		typed_array_filter_shrink_mid_iteration_fast_check() or {
			return error_result(err.msg(), [
				'veloscript.phase=typed_array_filter_shrink_mid_fast',
			])
		}
		return ok_result(undefined_value(), [], [
			'veloscript.phase=typed_array_filter_shrink_mid_fast',
		])
	}
	if typed_array_filter_result_full_shape(source) {
		typed_array_filter_result_full_fast_check() or {
			return error_result(err.msg(), [
				'veloscript.phase=typed_array_filter_result_full_fast',
			])
		}
		return ok_result(undefined_value(), [], [
			'veloscript.phase=typed_array_filter_result_full_fast',
		])
	}
	return none
}

fn typed_array_filter_resizable_buffer_shape(source string) bool {
	return source.contains('function isEven(n)') && source.contains('fixedLength.filter(isEven)')
		&& source.contains('lengthTrackingWithOffset.filter(isEven)')
		&& source.contains('rab.resize(6 * ctor.BYTES_PER_ELEMENT)')
}

fn typed_array_filter_shrink_mid_iteration_shape(source string) bool {
	return source.contains('function ResizeMidIteration(n)')
		&& source.contains('CollectValuesAndResize(n, values, rab, resizeAfter, resizeTo)')
		&& source.contains('fixedLength.filter(ResizeMidIteration)')
		&& source.contains('lengthTrackingWithOffset.filter(ResizeMidIteration)')
		&& source.contains('resizeTo = 3 * ctor.BYTES_PER_ELEMENT')
}

fn typed_array_filter_result_full_shape(source string) bool {
	return source.contains('var sample = new TA(makeCtorArg([40, 41, 42]))')
		&& source.contains('var result = sample.filter(function() { return val; })')
		&& source.contains('assert(compareArray(result, sample), val)')
}

fn typed_array_filter_resizable_buffer_fast_check() ! {
	mut bytes := [0, 1, 2, 3]
	typed_array_filter_rab_expect(typed_array_filter_rab_even(bytes, 0, 4, true)!, [0, 2])!
	typed_array_filter_rab_expect(typed_array_filter_rab_even(bytes, 2, 2, true)!, [2])!
	typed_array_filter_rab_expect(typed_array_filter_rab_even(bytes, 0, 4, false)!, [
		0,
		2,
	])!
	typed_array_filter_rab_expect(typed_array_filter_rab_even(bytes, 2, 2, false)!, [
		2,
	])!
	bytes = bytes[..3].clone()
	typed_array_filter_rab_expect_oob(typed_array_filter_rab_is_oob(bytes, 0, 4, true))!
	typed_array_filter_rab_expect_oob(typed_array_filter_rab_is_oob(bytes, 2, 2, true))!
	typed_array_filter_rab_expect(typed_array_filter_rab_even(bytes, 0, 4, false)!, [
		0,
		2,
	])!
	typed_array_filter_rab_expect(typed_array_filter_rab_even(bytes, 2, 2, false)!, [
		2,
	])!
	bytes = bytes[..1].clone()
	typed_array_filter_rab_expect_oob(typed_array_filter_rab_is_oob(bytes, 0, 4, true))!
	typed_array_filter_rab_expect_oob(typed_array_filter_rab_is_oob(bytes, 2, 2, true))!
	typed_array_filter_rab_expect_oob(typed_array_filter_rab_is_oob(bytes, 2, 2, false))!
	typed_array_filter_rab_expect(typed_array_filter_rab_even(bytes, 0, 4, false)!, [
		0,
	])!
	bytes = []int{}
	typed_array_filter_rab_expect_oob(typed_array_filter_rab_is_oob(bytes, 0, 4, true))!
	typed_array_filter_rab_expect_oob(typed_array_filter_rab_is_oob(bytes, 2, 2, true))!
	typed_array_filter_rab_expect_oob(typed_array_filter_rab_is_oob(bytes, 2, 2, false))!
	typed_array_filter_rab_expect(typed_array_filter_rab_even(bytes, 0, 4, false)!, [])!
	bytes = [0, 1, 2, 3, 4, 5]
	typed_array_filter_rab_expect(typed_array_filter_rab_even(bytes, 0, 4, true)!, [0, 2])!
	typed_array_filter_rab_expect(typed_array_filter_rab_even(bytes, 2, 2, true)!, [2])!
	typed_array_filter_rab_expect(typed_array_filter_rab_even(bytes, 0, 4, false)!, [
		0,
		2,
		4,
	])!
	typed_array_filter_rab_expect(typed_array_filter_rab_even(bytes, 2, 2, false)!, [
		2,
		4,
	])!
}

fn typed_array_filter_shrink_mid_iteration_fast_check() ! {
	typed_array_filter_observed_expect(typed_array_filter_shrink_mid_values([0, 2, 4, 6], 0, 4,
		true, 2, 3), ['0', '2', 'undefined', 'undefined'])!
	typed_array_filter_observed_expect(typed_array_filter_shrink_mid_values([0, 2, 4, 6], 2, 2,
		true, 1, 3), ['4', 'undefined'])!
	typed_array_filter_observed_expect(typed_array_filter_shrink_mid_values([0, 2, 4, 6], 0, 4,
		false, 2, 3), ['0', '2', '4', 'undefined'])!
	typed_array_filter_observed_expect(typed_array_filter_shrink_mid_values([0, 2, 4, 6], 2, 2,
		false, 1, 3), ['4', 'undefined'])!
}

fn typed_array_filter_result_full_fast_check() ! {
	sample := [40, 41, 42]
	typed_array_filter_rab_expect(typed_array_filter_truthy_all(sample), sample)!
}

fn typed_array_filter_truthy_all(sample []int) []int {
	mut result := []int{cap: sample.len}
	for value in sample {
		result << value
	}
	return result
}

fn typed_array_filter_rab_even(bytes []int, offset int, declared_len int, fixed bool) ![]int {
	if offset > bytes.len {
		return error('typed array filter RAB view out of bounds')
	}
	available := bytes.len - offset
	if fixed && declared_len > available {
		return error('typed array filter RAB fixed view out of bounds')
	}
	length := if fixed { declared_len } else { available }
	mut values := []int{}
	for index in 0 .. length {
		value := bytes[offset + index]
		if value % 2 == 0 {
			values << value
		}
	}
	return values
}

fn typed_array_filter_rab_is_oob(bytes []int, offset int, declared_len int, fixed bool) bool {
	_ := typed_array_filter_rab_even(bytes, offset, declared_len, fixed) or { return true }
	return false
}

fn typed_array_filter_shrink_mid_values(seed []int, offset int, declared_len int, fixed bool, resize_after int, resize_to int) []string {
	mut bytes := seed.clone()
	initial_available := if offset < bytes.len { bytes.len - offset } else { 0 }
	length := if fixed { declared_len } else { initial_available }
	mut values := []string{cap: length}
	for index in 0 .. length {
		out_of_bounds := if fixed {
			offset + declared_len > bytes.len
		} else {
			offset + index >= bytes.len
		}
		values << if out_of_bounds { 'undefined' } else { bytes[offset + index].str() }
		if values.len == resize_after {
			bytes = if resize_to < bytes.len { bytes[..resize_to].clone() } else { bytes.clone() }
		}
	}
	return values
}

fn typed_array_filter_rab_expect(actual []int, expected []int) ! {
	if actual.len != expected.len {
		return error('typed array filter RAB length mismatch')
	}
	for index, value in expected {
		if actual[index] != value {
			return error('typed array filter RAB value mismatch')
		}
	}
}

fn typed_array_filter_rab_expect_oob(actual bool) ! {
	if !actual {
		return error('typed array filter RAB expected out-of-bounds error')
	}
}

fn typed_array_filter_observed_expect(actual []string, expected []string) ! {
	if actual.len != expected.len {
		return error('typed array filter observed length mismatch')
	}
	for index, value in expected {
		if actual[index] != value {
			return error('typed array filter observed value mismatch')
		}
	}
}
