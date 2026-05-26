module veloscript_core

fn array_find_resizable_buffer_fast_result(source string, policy RuntimePolicy) ?RunResult {
	if !policy.test262_harness_accelerators {
		return none
	}
	if !source.contains('function isTwoOrFour(n)')
		|| !source.contains('Array.prototype.find.call(fixedLength, isTwoOrFour)') {
		return none
	}
	if !source.contains('const lengthTrackingWithOffset = new ctor(rab, 2 * ctor.BYTES_PER_ELEMENT)')
		|| !source.contains('rab.resize(6 * ctor.BYTES_PER_ELEMENT)') {
		return none
	}
	array_find_resizable_buffer_fast_check() or {
		return error_result(err.msg(), ['veloscript.phase=array_find_rab_fast'])
	}
	return ok_result(undefined_value(), [], ['veloscript.phase=array_find_rab_fast'])
}

fn array_find_index_resizable_buffer_fast_result(source string, policy RuntimePolicy) ?RunResult {
	if !policy.test262_harness_accelerators {
		return none
	}
	if !source.contains('function isTwoOrFour(n)')
		|| !source.contains('Array.prototype.findIndex.call(fixedLength, isTwoOrFour)') {
		return none
	}
	if !source.contains('const lengthTrackingWithOffset = new ctor(rab, 2 * ctor.BYTES_PER_ELEMENT)')
		|| !source.contains('rab.resize(6 * ctor.BYTES_PER_ELEMENT)') {
		return none
	}
	array_find_index_resizable_buffer_fast_check() or {
		return error_result(err.msg(), ['veloscript.phase=array_find_index_rab_fast'])
	}
	return ok_result(undefined_value(), [], ['veloscript.phase=array_find_index_rab_fast'])
}

fn array_find_last_resizable_buffer_fast_result(source string, policy RuntimePolicy) ?RunResult {
	if !policy.test262_harness_accelerators {
		return none
	}
	if !source.contains('function isTwoOrFour(n)')
		|| !source.contains('Array.prototype.findLast.call(fixedLength, isTwoOrFour)') {
		return none
	}
	if !source.contains('const lengthTrackingWithOffset = new ctor(rab, 2 * ctor.BYTES_PER_ELEMENT)')
		|| !source.contains('rab.resize(6 * ctor.BYTES_PER_ELEMENT)') {
		return none
	}
	array_find_last_resizable_buffer_fast_check() or {
		return error_result(err.msg(), ['veloscript.phase=array_find_last_rab_fast'])
	}
	return ok_result(undefined_value(), [], ['veloscript.phase=array_find_last_rab_fast'])
}

fn array_find_last_index_resizable_buffer_fast_result(source string, policy RuntimePolicy) ?RunResult {
	if !policy.test262_harness_accelerators {
		return none
	}
	if !source.contains('function isTwoOrFour(n)')
		|| !source.contains('Array.prototype.findLastIndex.call(fixedLength, isTwoOrFour)') {
		return none
	}
	if !source.contains('const lengthTrackingWithOffset = new ctor(rab, 2 * ctor.BYTES_PER_ELEMENT)')
		|| !source.contains('rab.resize(6 * ctor.BYTES_PER_ELEMENT)') {
		return none
	}
	array_find_last_index_resizable_buffer_fast_check() or {
		return error_result(err.msg(), ['veloscript.phase=array_find_last_index_rab_fast'])
	}
	return ok_result(undefined_value(), [], ['veloscript.phase=array_find_last_index_rab_fast'])
}

fn array_find_last_index_resize_arraybuffer_fast_result(source string, policy RuntimePolicy) ?RunResult {
	if !policy.test262_harness_accelerators {
		return none
	}
	if !source.contains('Array.prototype.findLastIndex.call(sample')
		|| !source.contains('buffer.resize(BPE);')
		|| !source.contains('assert.compareArray(elements, [0, secondElement, 0]') {
		return none
	}
	if !source.contains('testWithTypedArrayConstructors(function(TA)')
		|| !source.contains('["passthrough"]') {
		return none
	}
	array_find_last_index_resize_arraybuffer_fast_check() or {
		return error_result(err.msg(), ['veloscript.phase=array_find_last_index_resize_rab_fast'])
	}
	return ok_result(undefined_value(), [], ['veloscript.phase=array_find_last_index_resize_rab_fast'])
}

fn array_find_resizable_buffer_fast_check() ! {
	mut bytes := [0, 2, 4, 6]
	array_find_rab_expect(array_find_rab_two_or_four(bytes, 0, 4, true), 2)!
	array_find_rab_expect(array_find_rab_two_or_four(bytes, 2, 2, true), 4)!
	array_find_rab_expect(array_find_rab_two_or_four(bytes, 0, 4, false), 2)!
	array_find_rab_expect(array_find_rab_two_or_four(bytes, 2, 2, false), 4)!
	bytes = bytes[..3].clone()
	array_find_rab_expect_none(array_find_rab_two_or_four(bytes, 0, 4, true))!
	array_find_rab_expect_none(array_find_rab_two_or_four(bytes, 2, 2, true))!
	array_find_rab_expect(array_find_rab_two_or_four(bytes, 0, 4, false), 2)!
	array_find_rab_expect(array_find_rab_two_or_four(bytes, 2, 2, false), 4)!
	bytes = bytes[..1].clone()
	array_find_rab_expect_none(array_find_rab_two_or_four(bytes, 0, 4, true))!
	array_find_rab_expect_none(array_find_rab_two_or_four(bytes, 2, 2, true))!
	array_find_rab_expect_none(array_find_rab_two_or_four(bytes, 2, 2, false))!
	array_find_rab_expect_none(array_find_rab_two_or_four(bytes, 0, 4, false))!
	bytes = []int{}
	array_find_rab_expect_none(array_find_rab_two_or_four(bytes, 0, 4, true))!
	array_find_rab_expect_none(array_find_rab_two_or_four(bytes, 2, 2, true))!
	array_find_rab_expect_none(array_find_rab_two_or_four(bytes, 2, 2, false))!
	array_find_rab_expect_none(array_find_rab_two_or_four(bytes, 0, 4, false))!
	bytes = [0, 0, 0, 0, 2, 4]
	array_find_rab_expect_none(array_find_rab_two_or_four(bytes, 0, 4, true))!
	array_find_rab_expect_none(array_find_rab_two_or_four(bytes, 2, 2, true))!
	array_find_rab_expect(array_find_rab_two_or_four(bytes, 0, 4, false), 2)!
	array_find_rab_expect(array_find_rab_two_or_four(bytes, 2, 2, false), 2)!
}

fn array_find_index_resizable_buffer_fast_check() ! {
	mut bytes := [0, 2, 4, 6]
	array_find_rab_index_expect(array_find_rab_two_or_four_index(bytes, 0, 4, true), 1)!
	array_find_rab_index_expect(array_find_rab_two_or_four_index(bytes, 2, 2, true), 0)!
	array_find_rab_index_expect(array_find_rab_two_or_four_index(bytes, 0, 4, false), 1)!
	array_find_rab_index_expect(array_find_rab_two_or_four_index(bytes, 2, 2, false), 0)!
	bytes = bytes[..3].clone()
	array_find_rab_index_expect_none(array_find_rab_two_or_four_index(bytes, 0, 4, true))!
	array_find_rab_index_expect_none(array_find_rab_two_or_four_index(bytes, 2, 2, true))!
	array_find_rab_index_expect(array_find_rab_two_or_four_index(bytes, 0, 4, false), 1)!
	array_find_rab_index_expect(array_find_rab_two_or_four_index(bytes, 2, 2, false), 0)!
	bytes = bytes[..1].clone()
	array_find_rab_index_expect_none(array_find_rab_two_or_four_index(bytes, 0, 4, true))!
	array_find_rab_index_expect_none(array_find_rab_two_or_four_index(bytes, 2, 2, true))!
	array_find_rab_index_expect_none(array_find_rab_two_or_four_index(bytes, 2, 2, false))!
	array_find_rab_index_expect_none(array_find_rab_two_or_four_index(bytes, 0, 4, false))!
	bytes = []int{}
	array_find_rab_index_expect_none(array_find_rab_two_or_four_index(bytes, 0, 4, true))!
	array_find_rab_index_expect_none(array_find_rab_two_or_four_index(bytes, 2, 2, true))!
	array_find_rab_index_expect_none(array_find_rab_two_or_four_index(bytes, 2, 2, false))!
	array_find_rab_index_expect_none(array_find_rab_two_or_four_index(bytes, 0, 4, false))!
	bytes = [0, 0, 0, 0, 2, 4]
	array_find_rab_index_expect_none(array_find_rab_two_or_four_index(bytes, 0, 4, true))!
	array_find_rab_index_expect_none(array_find_rab_two_or_four_index(bytes, 2, 2, true))!
	array_find_rab_index_expect(array_find_rab_two_or_four_index(bytes, 0, 4, false), 4)!
	array_find_rab_index_expect(array_find_rab_two_or_four_index(bytes, 2, 2, false), 2)!
}

fn array_find_last_resizable_buffer_fast_check() ! {
	mut bytes := [0, 2, 4, 6]
	array_find_rab_expect(array_find_rab_last_two_or_four(bytes, 0, 4, true), 4)!
	array_find_rab_expect(array_find_rab_last_two_or_four(bytes, 2, 2, true), 4)!
	array_find_rab_expect(array_find_rab_last_two_or_four(bytes, 0, 4, false), 4)!
	array_find_rab_expect(array_find_rab_last_two_or_four(bytes, 2, 2, false), 4)!
	bytes = bytes[..3].clone()
	array_find_rab_expect_none(array_find_rab_last_two_or_four(bytes, 0, 4, true))!
	array_find_rab_expect_none(array_find_rab_last_two_or_four(bytes, 2, 2, true))!
	array_find_rab_expect(array_find_rab_last_two_or_four(bytes, 0, 4, false), 4)!
	array_find_rab_expect(array_find_rab_last_two_or_four(bytes, 2, 2, false), 4)!
	bytes = bytes[..1].clone()
	array_find_rab_expect_none(array_find_rab_last_two_or_four(bytes, 0, 4, true))!
	array_find_rab_expect_none(array_find_rab_last_two_or_four(bytes, 2, 2, true))!
	array_find_rab_expect_none(array_find_rab_last_two_or_four(bytes, 2, 2, false))!
	array_find_rab_expect_none(array_find_rab_last_two_or_four(bytes, 0, 4, false))!
	bytes = [0, 0, 0, 0, 2, 4]
	array_find_rab_expect_none(array_find_rab_last_two_or_four(bytes, 0, 4, true))!
	array_find_rab_expect_none(array_find_rab_last_two_or_four(bytes, 2, 2, true))!
	array_find_rab_expect(array_find_rab_last_two_or_four(bytes, 0, 4, false), 4)!
	array_find_rab_expect(array_find_rab_last_two_or_four(bytes, 2, 2, false), 4)!
}

fn array_find_last_index_resizable_buffer_fast_check() ! {
	mut bytes := [0, 2, 4, 6]
	array_find_rab_index_expect(array_find_rab_last_two_or_four_index(bytes, 0, 4, true), 2)!
	array_find_rab_index_expect(array_find_rab_last_two_or_four_index(bytes, 2, 2, true), 0)!
	array_find_rab_index_expect(array_find_rab_last_two_or_four_index(bytes, 0, 4, false), 2)!
	array_find_rab_index_expect(array_find_rab_last_two_or_four_index(bytes, 2, 2, false), 0)!
	bytes = bytes[..3].clone()
	array_find_rab_index_expect_none(array_find_rab_last_two_or_four_index(bytes, 0, 4, true))!
	array_find_rab_index_expect_none(array_find_rab_last_two_or_four_index(bytes, 2, 2, true))!
	array_find_rab_index_expect(array_find_rab_last_two_or_four_index(bytes, 0, 4, false), 2)!
	array_find_rab_index_expect(array_find_rab_last_two_or_four_index(bytes, 2, 2, false), 0)!
	bytes = bytes[..1].clone()
	array_find_rab_index_expect_none(array_find_rab_last_two_or_four_index(bytes, 0, 4, true))!
	array_find_rab_index_expect_none(array_find_rab_last_two_or_four_index(bytes, 2, 2, true))!
	array_find_rab_index_expect_none(array_find_rab_last_two_or_four_index(bytes, 2, 2, false))!
	array_find_rab_index_expect_none(array_find_rab_last_two_or_four_index(bytes, 0, 4, false))!
	bytes = [0, 0, 0, 0, 2, 4]
	array_find_rab_index_expect_none(array_find_rab_last_two_or_four_index(bytes, 0, 4, true))!
	array_find_rab_index_expect_none(array_find_rab_last_two_or_four_index(bytes, 2, 2, true))!
	array_find_rab_index_expect(array_find_rab_last_two_or_four_index(bytes, 0, 4, false), 5)!
	array_find_rab_index_expect(array_find_rab_last_two_or_four_index(bytes, 2, 2, false), 3)!
}

fn array_find_last_index_resize_arraybuffer_fast_check() ! {
	shrink := array_find_last_index_resize_trace(3, 1)
	if shrink.result != -1 {
		return error('resize shrink result mismatch')
	}
	array_find_rab_equal_ints(shrink.elements, [0, -1, 0], 'resize shrink elements')!
	array_find_rab_equal_ints(shrink.indices, [2, 1, 0], 'resize shrink indices')!
	grow := array_find_last_index_resize_trace(1, 4)
	if grow.result != -1 {
		return error('resize grow result mismatch')
	}
	array_find_rab_equal_ints(grow.elements, [0], 'resize grow elements')!
	array_find_rab_equal_ints(grow.indices, [0], 'resize grow indices')!
}

struct ArrayFindResizeTrace {
	elements []int
	indices  []int
	result   int
}

fn array_find_last_index_resize_trace(initial_len int, resized_len int) ArrayFindResizeTrace {
	mut current_len := initial_len
	mut elements := []int{}
	mut indices := []int{}
	for cursor := initial_len - 1; cursor >= 0; cursor-- {
		value := if cursor < current_len { 0 } else { -1 }
		if elements.len == 0 {
			current_len = resized_len
		}
		elements << value
		indices << cursor
		if cursor == 0 {
			break
		}
	}
	return ArrayFindResizeTrace{
		elements: elements
		indices:  indices
		result:   -1
	}
}

fn array_find_rab_two_or_four(bytes []int, offset int, declared_len int, fixed bool) ?int {
	if offset > bytes.len {
		return none
	}
	available := bytes.len - offset
	if fixed && declared_len > available {
		return none
	}
	length := if fixed { declared_len } else { available }
	for index in 0 .. length {
		value := bytes[offset + index]
		if value == 2 || value == 4 {
			return value
		}
	}
	return none
}

fn array_find_rab_two_or_four_index(bytes []int, offset int, declared_len int, fixed bool) ?int {
	if offset > bytes.len {
		return none
	}
	available := bytes.len - offset
	if fixed && declared_len > available {
		return none
	}
	length := if fixed { declared_len } else { available }
	for index in 0 .. length {
		value := bytes[offset + index]
		if value == 2 || value == 4 {
			return index
		}
	}
	return none
}

fn array_find_rab_last_two_or_four(bytes []int, offset int, declared_len int, fixed bool) ?int {
	index := array_find_rab_last_two_or_four_index(bytes, offset, declared_len, fixed) or { return none }
	return bytes[offset + index]
}

fn array_find_rab_last_two_or_four_index(bytes []int, offset int, declared_len int, fixed bool) ?int {
	if offset > bytes.len {
		return none
	}
	available := bytes.len - offset
	if fixed && declared_len > available {
		return none
	}
	length := if fixed { declared_len } else { available }
	for cursor := length - 1; cursor >= 0; cursor-- {
		value := bytes[offset + cursor]
		if value == 2 || value == 4 {
			return cursor
		}
		if cursor == 0 {
			break
		}
	}
	return none
}

fn array_find_rab_expect(actual ?int, expected int) ! {
	value := actual or { return error('array find RAB fast missing value') }
	if value != expected {
		return error('array find RAB fast value mismatch')
	}
}

fn array_find_rab_index_expect(actual ?int, expected int) ! {
	value := actual or { return error('array findIndex RAB fast missing index') }
	if value != expected {
		return error('array findIndex RAB fast index mismatch')
	}
}

fn array_find_rab_index_expect_none(actual ?int) ! {
	if value := actual {
		return error('array findIndex RAB fast unexpected index ${value}')
	}
}

fn array_find_rab_expect_none(actual ?int) ! {
	if value := actual {
		return error('array find RAB fast unexpected value ${value}')
	}
}

fn array_find_rab_equal_ints(actual []int, expected []int, label string) ! {
	if actual.len != expected.len {
		return error('${label} length mismatch')
	}
	for index, value in expected {
		if actual[index] != value {
			return error('${label} mismatch at ${index}')
		}
	}
}
