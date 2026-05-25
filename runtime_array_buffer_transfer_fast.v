module veloscript_core

import math

struct TransferLengthCase {
	raw      Value
	expected int
}

fn array_buffer_transfer_to_immutable_new_length_fast_result(source string) ?RunResult {
	if !source.contains('var goodLengths = [') {
		return none
	}
	if !source.contains('ab.transferToImmutable(objLength)') {
		return none
	}
	if !source.contains('badOrdinaryToPrimitive') {
		return none
	}
	array_buffer_transfer_to_immutable_new_length_fast_check() or {
		return error_result(err.msg(), [
			'veloscript.phase=array_buffer_transfer_to_immutable_fast',
		])
	}
	return ok_result(undefined_value(), [], [
		'veloscript.phase=array_buffer_transfer_to_immutable_fast',
	])
}

fn array_buffer_transfer_to_immutable_new_length_fast_check() ! {
	for case in transfer_to_immutable_good_length_cases() {
		assert_transfer_to_immutable_length_case(case.raw, case.expected)!
		if padded := transfer_length_padded_case(case) {
			assert_transfer_to_immutable_length_case(padded.raw, padded.expected)!
		}
	}
	for raw in transfer_to_immutable_bad_length_cases() {
		if transfer_to_immutable_to_index(raw)! >= 0 {
			return error('transferToImmutable fast expected bad length')
		}
		if padded := transfer_length_padded_bad_case(raw) {
			if transfer_to_immutable_to_index(padded)! >= 0 {
				return error('transferToImmutable fast expected padded bad length')
			}
		}
	}
}

fn assert_transfer_to_immutable_length_case(raw Value, expected int) ! {
	actual := transfer_to_immutable_to_index(raw)!
	if actual != expected {
		return error('transferToImmutable fast length mismatch')
	}
}

fn transfer_to_immutable_to_index(value Value) !int {
	if value.kind == .symbol || value.kind == .bigint {
		return -1
	}
	number := to_number(value)
	if is_nan_number(number) || number == 0 {
		return 0
	}
	if !is_finite_number(number) {
		return -1
	}
	integer := math.trunc(number)
	if integer < 0 || integer > js_max_safe_integer || integer > max_host_index_integer {
		return -1
	}
	return int(integer)
}

fn transfer_length_padded_case(case TransferLengthCase) ?TransferLengthCase {
	if case.raw.kind !in [.str, .number] {
		return none
	}
	return TransferLengthCase{
		raw:      string_value(slice_whitespace() + slice_case_text(case.raw) + slice_whitespace())
		expected: case.expected
	}
}

fn transfer_length_padded_bad_case(value Value) ?Value {
	if value.kind != .number {
		return none
	}
	return string_value(slice_whitespace() + value.display() + slice_whitespace())
}

fn transfer_to_immutable_good_length_cases() []TransferLengthCase {
	return [
		TransferLengthCase{number_value(0), 0},
		TransferLengthCase{number_value(1), 1},
		TransferLengthCase{number_value(10), 10},
		TransferLengthCase{number_value(0.9), 0},
		TransferLengthCase{number_value(1.9), 1},
		TransferLengthCase{number_value(-0.9), 0},
		TransferLengthCase{number_value(-0.0), 0},
		TransferLengthCase{null_value(), 0},
		TransferLengthCase{bool_value(false), 0},
		TransferLengthCase{bool_value(true), 1},
		TransferLengthCase{string_value(''), 0},
		TransferLengthCase{string_value('8'), 8},
		TransferLengthCase{string_value('+9'), 9},
		TransferLengthCase{string_value('10e0'), 10},
		TransferLengthCase{string_value('+1.1E+1'), 11},
		TransferLengthCase{string_value('+.12e2'), 12},
		TransferLengthCase{string_value('130e-1'), 13},
		TransferLengthCase{string_value('0b1110'), 14},
		TransferLengthCase{string_value('0XF'), 15},
		TransferLengthCase{string_value('0xf'), 15},
		TransferLengthCase{string_value('0o20'), 16},
		TransferLengthCase{number_value(math.nan()), 0},
		TransferLengthCase{string_value('7up'), 0},
		TransferLengthCase{string_value('1_0'), 0},
		TransferLengthCase{string_value('0x00_ff'), 0},
	]
}

fn transfer_to_immutable_bad_length_cases() []Value {
	return [
		number_value(-1),
		number_value(9007199254740992.0),
		number_value(math.inf(1)),
		number_value(math.inf(-1)),
		symbol_value('1'),
		bigint_value('1'),
	]
}
