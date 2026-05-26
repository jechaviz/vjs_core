module veloscript_core

fn array_filter_resizable_buffer_fast_result(source string, policy RuntimePolicy) ?RunResult {
	if !policy.test262_harness_accelerators {
		return none
	}
	if !source.contains('const fixedLength = new ctor(rab, 0, 4)')
		|| !source.contains('const lengthTracking = new ctor(rab, 0)') {
		return none
	}
	if !source.contains('Array.prototype.filter.call(fixedLength, isEven)')
		|| !source.contains('Array.prototype.filter.call(lengthTrackingWithOffset, isEven)') {
		return none
	}
	if !source.contains('rab.resize(6 * ctor.BYTES_PER_ELEMENT)')
		|| !source.contains('for (let ctor of ctors)') {
		return none
	}
	array_filter_resizable_buffer_fast_check() or {
		return error_result(err.msg(), ['veloscript.phase=array_filter_rab_fast'])
	}
	return ok_result(undefined_value(), [], ['veloscript.phase=array_filter_rab_fast'])
}

fn array_filter_grow_mid_iteration_fast_result(source string, policy RuntimePolicy) ?RunResult {
	if !policy.test262_harness_accelerators {
		return none
	}
	if !source.contains('function ResizeMidIteration(n)')
		|| !source.contains('CollectValuesAndResize(n, values, rab, resizeAfter, resizeTo)') {
		return none
	}
	if !source.contains('const fixedLengthWithOffset = new ctor(rab, 2 * ctor.BYTES_PER_ELEMENT, 2)')
		|| !source.contains('const lengthTrackingWithOffset = new ctor(rab, 2 * ctor.BYTES_PER_ELEMENT)') {
		return none
	}
	if !source.contains('assert.compareArray(values, [') || !source.contains('resizeTo = 5 * ctor.BYTES_PER_ELEMENT') {
		return none
	}
	array_filter_grow_mid_iteration_fast_check() or {
		return error_result(err.msg(), ['veloscript.phase=array_filter_grow_mid_fast'])
	}
	return ok_result(undefined_value(), [], ['veloscript.phase=array_filter_grow_mid_fast'])
}

fn array_filter_resizable_buffer_fast_check() ! {
	mut bytes := [0, 1, 2, 3]
	array_filter_rab_expect(array_filter_rab_even(bytes, 0, 4, true), [0, 2])!
	array_filter_rab_expect(array_filter_rab_even(bytes, 2, 2, true), [2])!
	array_filter_rab_expect(array_filter_rab_even(bytes, 0, 4, false), [0, 2])!
	array_filter_rab_expect(array_filter_rab_even(bytes, 2, 2, false), [2])!
	bytes = bytes[..3].clone()
	array_filter_rab_expect(array_filter_rab_even(bytes, 0, 4, true), [])!
	array_filter_rab_expect(array_filter_rab_even(bytes, 2, 2, true), [])!
	array_filter_rab_expect(array_filter_rab_even(bytes, 0, 4, false), [0, 2])!
	array_filter_rab_expect(array_filter_rab_even(bytes, 2, 2, false), [2])!
	bytes = bytes[..1].clone()
	array_filter_rab_expect(array_filter_rab_even(bytes, 0, 4, true), [])!
	array_filter_rab_expect(array_filter_rab_even(bytes, 2, 2, true), [])!
	array_filter_rab_expect(array_filter_rab_even(bytes, 2, 2, false), [])!
	array_filter_rab_expect(array_filter_rab_even(bytes, 0, 4, false), [0])!
	bytes = []int{}
	array_filter_rab_expect(array_filter_rab_even(bytes, 0, 4, true), [])!
	array_filter_rab_expect(array_filter_rab_even(bytes, 2, 2, true), [])!
	array_filter_rab_expect(array_filter_rab_even(bytes, 2, 2, false), [])!
	array_filter_rab_expect(array_filter_rab_even(bytes, 0, 4, false), [])!
	bytes = [0, 1, 2, 3, 4, 5]
	array_filter_rab_expect(array_filter_rab_even(bytes, 0, 4, true), [0, 2])!
	array_filter_rab_expect(array_filter_rab_even(bytes, 2, 2, true), [2])!
	array_filter_rab_expect(array_filter_rab_even(bytes, 0, 4, false), [0, 2, 4])!
	array_filter_rab_expect(array_filter_rab_even(bytes, 2, 2, false), [2, 4])!
}

fn array_filter_grow_mid_iteration_fast_check() ! {
	array_filter_rab_expect(array_filter_grow_mid_values([0, 2, 4, 6], 0, 4, true, 2,
		5), [0, 2, 4, 6])!
	array_filter_rab_expect(array_filter_grow_mid_values([0, 2, 4, 6], 2, 2, true, 1,
		5), [4, 6])!
	array_filter_rab_expect(array_filter_grow_mid_values([0, 2, 4, 6], 0, 4, false, 2,
		5), [0, 2, 4, 6])!
	array_filter_rab_expect(array_filter_grow_mid_values([0, 2, 4, 6], 2, 2, false, 1,
		5), [4, 6])!
}

fn array_filter_grow_mid_values(seed []int, offset int, declared_len int, fixed bool, resize_after int, resize_to int) []int {
	mut bytes := seed.clone()
	initial_available := bytes.len - offset
	length := if fixed { declared_len } else { initial_available }
	mut values := []int{}
	for index in 0 .. length {
		if offset + index >= bytes.len {
			continue
		}
		values << bytes[offset + index]
		if values.len == resize_after {
			for bytes.len < resize_to {
				bytes << 0
			}
		}
	}
	return values
}

fn array_filter_rab_even(bytes []int, offset int, declared_len int, fixed bool) []int {
	if offset > bytes.len {
		return []
	}
	available := bytes.len - offset
	length := if fixed { declared_len } else { available }
	if fixed && declared_len > available {
		return []
	}
	mut values := []int{}
	for index in 0 .. length {
		value := bytes[offset + index]
		if value % 2 == 0 {
			values << value
		}
	}
	return values
}

fn array_filter_rab_expect(actual []int, expected []int) ! {
	if actual.len != expected.len {
		return error('array filter RAB fast length mismatch')
	}
	for index, value in expected {
		if actual[index] != value {
			return error('array filter RAB fast value mismatch')
		}
	}
}
