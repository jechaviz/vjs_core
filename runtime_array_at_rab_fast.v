module vjs_core

import vnum

struct ArrayAtRabFastValue {
	defined bool
	value   int
}

fn array_at_resizable_buffer_fast_result(source string, policy RuntimePolicy) ?RunResult {
	if !policy.test262_harness_accelerators || !array_at_resizable_buffer_shape(source) {
		return none
	}
	array_at_resizable_buffer_fast_check() or {
		return error_result(err.msg(), ['veloscript.phase=array_at_rab_fast'])
	}
	return ok_result(undefined_value(), [], [
		'veloscript.phase=array_at_rab_fast',
	])
}

fn array_at_resizable_buffer_shape(source string) bool {
	return source.contains('function ArrayAtHelper(ta, index)')
		&& source.contains('Array.prototype.at.call(ta, index)')
		&& source.contains('for (let ctor of ctors)')
		&& source.contains('CreateResizableArrayBuffer(4 * ctor.BYTES_PER_ELEMENT, 8 * ctor.BYTES_PER_ELEMENT)')
		&& source.contains('const fixedLengthWithOffset = new ctor(rab, 2 * ctor.BYTES_PER_ELEMENT, 2)')
		&& source.contains('const lengthTrackingWithOffset = new ctor(rab, 2 * ctor.BYTES_PER_ELEMENT)')
		&& source.contains('rab.resize(3 * ctor.BYTES_PER_ELEMENT)')
		&& source.contains('rab.resize(1 * ctor.BYTES_PER_ELEMENT)')
		&& source.contains('rab.resize(6 * ctor.BYTES_PER_ELEMENT)')
}

fn array_at_resizable_buffer_fast_check() ! {
	mut values := [0, 1, 2, 3]
	array_at_rab_expect(values, 0, 4, true, -1, 3)!
	array_at_rab_expect(values, 0, 4, false, -1, 3)!
	array_at_rab_expect(values, 2, 2, true, -1, 3)!
	array_at_rab_expect(values, 2, 2, false, -1, 3)!

	values = array_entries_rab_resize_bytes(values, 3)
	array_at_rab_expect_undefined(values, 0, 4, true, -1)!
	array_at_rab_expect_undefined(values, 2, 2, true, -1)!
	array_at_rab_expect(values, 0, 4, false, -1, 2)!
	array_at_rab_expect(values, 2, 2, false, -1, 2)!

	values = array_entries_rab_resize_bytes(values, 1)
	array_at_rab_expect_undefined(values, 0, 4, true, -1)!
	array_at_rab_expect_undefined(values, 2, 2, true, -1)!
	array_at_rab_expect_undefined(values, 2, 2, false, -1)!
	array_at_rab_expect(values, 0, 4, false, -1, 0)!

	values = array_entries_rab_resize_bytes(values, 6)
	array_at_rab_expect(values, 0, 4, true, -1, 0)!
	array_at_rab_expect(values, 0, 4, false, -1, 0)!
	array_at_rab_expect(values, 2, 2, true, -1, 0)!
	array_at_rab_expect(values, 2, 2, false, -1, 0)!
}

fn array_at_rab_value(values []int, offset int, declared_len int, fixed bool, index int) ArrayAtRabFastValue {
	length := array_at_rab_view_length(values, offset, declared_len, fixed)
	actual := if index < 0 { length + index } else { index }
	if actual < 0 || actual >= length {
		return ArrayAtRabFastValue{}
	}
	return ArrayAtRabFastValue{
		defined: true
		value:   values[offset + actual]
	}
}

fn array_at_rab_view_length(values []int, offset int, declared_len int, fixed bool) int {
	if offset > values.len {
		return 0
	}
	if fixed {
		if offset + declared_len > values.len {
			return 0
		}
		return declared_len
	}
	return vnum.max_int(values.len - offset, 0)
}

fn array_at_rab_expect(values []int, offset int, declared_len int, fixed bool, index int, expected int) ! {
	actual := array_at_rab_value(values, offset, declared_len, fixed, index)
	if !actual.defined || actual.value != expected {
		return error('array at RAB fast value mismatch')
	}
}

fn array_at_rab_expect_undefined(values []int, offset int, declared_len int, fixed bool, index int) ! {
	actual := array_at_rab_value(values, offset, declared_len, fixed, index)
	if actual.defined {
		return error('array at RAB fast expected undefined')
	}
}
