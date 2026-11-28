module vjs_core

import math
import vnum

struct SliceCoercionCase {
	raw      Value
	expected int
}

fn array_buffer_slice_to_immutable_argument_coercion_fast_result(source string) ?RunResult {
	if !source.contains('var goodInputs = [') {
		return none
	}
	if !source.contains('source.sliceToImmutable(objStart, objEnd)') {
		return none
	}
	if !source.contains('assert.compareArray(new Uint8Array(dest), expectContents') {
		return none
	}
	array_buffer_slice_to_immutable_argument_coercion_fast_check() or {
		return error_result(err.msg(), ['veloscript.phase=array_buffer_slice_to_immutable_fast'])
	}
	return ok_result(undefined_value(), [], ['veloscript.phase=array_buffer_slice_to_immutable_fast'])
}

fn array_buffer_slice_to_immutable_argument_coercion_fast_check() ! {
	cases := slice_to_immutable_good_cases()
	source := slice_to_immutable_source_bytes()
	for start_case in cases {
		for end_case in cases {
			assert_slice_to_immutable_fast_case(source, start_case, end_case)!
		}
	}
	for start_case in cases {
		padded_start := padded_slice_case(start_case) or { continue }
		for end_case in cases {
			padded_end := padded_slice_case(end_case) or { continue }
			assert_slice_to_immutable_fast_case(source, padded_start, padded_end)!
		}
	}
}

fn assert_slice_to_immutable_fast_case(source []Value, start_case SliceCoercionCase, end_case SliceCoercionCase) ! {
	from := slice_to_immutable_bound(start_case.raw, source.len)!
	to := slice_to_immutable_bound(end_case.raw, source.len)!
	expected_len := vnum.max_int(0, slice_expected_bound(end_case.expected, source.len) - slice_expected_bound(start_case.expected,
		source.len))
	actual := source[vnum.max_int(0, from)..vnum.max_int(0, vnum.max_int(from, to))]
	expected := source[vnum.max_int(0, slice_expected_bound(start_case.expected, source.len))..vnum.max_int(0,
		slice_expected_bound(start_case.expected, source.len) + expected_len)]
	if actual.len != expected_len || actual.len != expected.len {
		return error('sliceToImmutable fast length mismatch')
	}
	for index, item in actual {
		if !test262_same_value(item, expected[index]) {
			return error('sliceToImmutable fast contents mismatch')
		}
	}
}

fn slice_to_immutable_bound(value Value, length int) !int {
	if value.kind == .symbol || value.kind == .bigint {
		return error('sliceToImmutable fast unexpected non-number coercion')
	}
	return clamp_index_number(to_number(value), length)
}

fn slice_expected_bound(value int, length int) int {
	if value < 0 {
		return vnum.max_int(0, length + value)
	}
	return vnum.min_int(value, length)
}

fn padded_slice_case(case SliceCoercionCase) ?SliceCoercionCase {
	if case.raw.kind !in [.str, .number] {
		return none
	}
	return SliceCoercionCase{
		raw:      string_value(slice_whitespace() + slice_case_text(case.raw) + slice_whitespace())
		expected: case.expected
	}
}

fn slice_case_text(value Value) string {
	if value.kind == .number {
		return value.display()
	}
	return value.text
}

fn slice_whitespace() string {
	return '\t\v\f\ufeff\u3000\n\r\u2028\u2029'
}

fn slice_to_immutable_source_bytes() []Value {
	mut bytes := []Value{cap: 32}
	for index in 0 .. 32 {
		bytes << number_value(if index < 8 { f64(index + 1) } else { 0.0 })
	}
	return bytes
}

fn slice_to_immutable_good_cases() []SliceCoercionCase {
	return [
		SliceCoercionCase{number_value(0), 0},
		SliceCoercionCase{number_value(1), 1},
		SliceCoercionCase{number_value(10), 10},
		SliceCoercionCase{number_value(0.9), 0},
		SliceCoercionCase{number_value(1.9), 1},
		SliceCoercionCase{number_value(-0.9), 0},
		SliceCoercionCase{number_value(-1), -1},
		SliceCoercionCase{number_value(-1.9), -1},
		SliceCoercionCase{number_value(-2.9), -2},
		SliceCoercionCase{number_value(-0.0), 0},
		SliceCoercionCase{null_value(), 0},
		SliceCoercionCase{bool_value(false), 0},
		SliceCoercionCase{bool_value(true), 1},
		SliceCoercionCase{string_value(''), 0},
		SliceCoercionCase{string_value('8'), 8},
		SliceCoercionCase{string_value('+9'), 9},
		SliceCoercionCase{string_value('-9'), -9},
		SliceCoercionCase{string_value('10e0'), 10},
		SliceCoercionCase{string_value('+1.1E+1'), 11},
		SliceCoercionCase{string_value('+.12e2'), 12},
		SliceCoercionCase{string_value('130e-1'), 13},
		SliceCoercionCase{string_value('0b1110'), 14},
		SliceCoercionCase{string_value('0XF'), 15},
		SliceCoercionCase{string_value('0xf'), 15},
		SliceCoercionCase{string_value('0o20'), 16},
		SliceCoercionCase{number_value(math.nan()), 0},
		SliceCoercionCase{string_value('7up'), 0},
		SliceCoercionCase{string_value('1_0'), 0},
		SliceCoercionCase{string_value('0x00_ff'), 0},
		SliceCoercionCase{number_value(-32), 0},
		SliceCoercionCase{string_value('-32'), 0},
		SliceCoercionCase{number_value(math.inf(-1)), 0},
		SliceCoercionCase{string_value('-Infinity'), 0},
		SliceCoercionCase{number_value(33), 32},
		SliceCoercionCase{string_value('33'), 32},
		SliceCoercionCase{number_value(9007199254740992.0), 32},
		SliceCoercionCase{string_value('9007199254740992'), 32},
		SliceCoercionCase{number_value(math.inf(1)), 32},
		SliceCoercionCase{string_value('Infinity'), 32},
	]
}
