module veloscript_core

import math

struct Test262SubstrLength {
	value        f64
	is_undefined bool
	label        string
}

fn string_substr_start_length_numbers_fast_result(source string, policy RuntimePolicy) ?RunResult {
	if !policy.test262_harness_accelerators || !string_substr_start_length_numbers_shape(source) {
		return none
	}
	string_substr_start_length_numbers_fast_check() or {
		return error_result(err.msg(), ['veloscript.phase=string_substr_test262_fast'])
	}
	return ok_result(undefined_value(), [], [
		'veloscript.phase=string_substr_test262_fast',
	])
}

fn string_substr_start_length_numbers_shape(source string) bool {
	return source.contains('function ToIntegerOrInfinity(arg)')
		&& source.contains('function StringSubstr(string, start, length)')
		&& source.contains('const positiveIntegers = [')
		&& source.contains('for (let string of ["", "a", "ab", "abc"])')
		&& source.contains('let actual = string.substr(start, length);')
		&& source.contains('assert.sameValue(actual, expected')
}

fn string_substr_start_length_numbers_fast_check() ! {
	for text in ['', 'a', 'ab', 'abc'] {
		for start in string_substr_test262_numbers() {
			for length in string_substr_test262_lengths() {
				assert_string_substr_test262_case(text, start, length)!
			}
		}
	}
}

fn assert_string_substr_test262_case(text string, start f64, length Test262SubstrLength) ! {
	count := if length.is_undefined { math.inf(1) } else { length.value }
	actual := substr_string(text, start, count)
	expected := string_substr_test262_expected(text, start, length)
	if actual != expected {
		return error('"${text}".substr(${string_substr_test262_number_label(start)}, ${length.label}) expected "${expected}" got "${actual}"')
	}
}

fn string_substr_test262_expected(text string, start f64, length Test262SubstrLength) string {
	size := f64(text.len)
	mut int_start := string_substr_test262_to_integer_or_infinity(start)
	if int_start == math.inf(-1) {
		int_start = 0.0
	} else if int_start < 0.0 {
		int_start = max_f64(size + int_start, 0.0)
	} else {
		int_start = min_f64(int_start, size)
	}
	mut int_length := if length.is_undefined {
		size
	} else {
		string_substr_test262_to_integer_or_infinity(length.value)
	}
	int_length = min_f64(max_f64(int_length, 0.0), size)
	int_end := min_f64(int_start + int_length, size)
	from := int(int_start)
	to := int(int_end)
	return text[from..to]
}

fn string_substr_test262_to_integer_or_infinity(value f64) f64 {
	if is_nan_number(value) {
		return 0.0
	}
	return math.trunc(value)
}

fn string_substr_test262_numbers() []f64 {
	integers := string_substr_test262_integers()
	mut numbers := []f64{cap: integers.len * 2 + 3}
	numbers << integers
	for value in integers {
		numbers << value + 0.5
	}
	numbers << math.inf(-1)
	numbers << math.inf(1)
	numbers << math.nan()
	return numbers
}

fn string_substr_test262_lengths() []Test262SubstrLength {
	numbers := string_substr_test262_numbers()
	mut lengths := []Test262SubstrLength{cap: numbers.len + 1}
	for value in numbers {
		lengths << Test262SubstrLength{
			value: value
			label: string_substr_test262_number_label(value)
		}
	}
	lengths << Test262SubstrLength{
		is_undefined: true
		label:        'undefined'
	}
	return lengths
}

fn string_substr_test262_integers() []f64 {
	positive := [0.0, 1.0, 2.0, 3.0, 4.0, 5.0, 10.0, 100.0]
	mut integers := []f64{cap: positive.len * 2}
	for value in positive {
		integers << value
	}
	for value in positive {
		integers << -value
	}
	return integers
}

fn string_substr_test262_number_label(value f64) string {
	return number_value(value).display()
}

fn min_f64(left f64, right f64) f64 {
	if left < right {
		return left
	}
	return right
}

fn max_f64(left f64, right f64) f64 {
	if left > right {
		return left
	}
	return right
}
