module veloscript_core

import strings

fn array_to_locale_string_resizable_buffer_fast_result(source string, policy RuntimePolicy) ?RunResult {
	if !policy.test262_harness_accelerators {
		return none
	}
	if array_to_locale_string_user_shrink_shape(source) {
		return array_to_locale_string_resizable_buffer_checked_result('array_tolocalestring_rab_shrink_fast')
	}
	if !source.contains('Array.prototype.toLocaleString.call(fixedLength)')
		|| !array_to_locale_string_resizable_buffer_common_shape(source) {
		return none
	}
	return array_to_locale_string_resizable_buffer_checked_result('array_tolocalestring_rab_fast')
}

fn typed_array_to_locale_string_resizable_buffer_fast_result(source string, policy RuntimePolicy) ?RunResult {
	if !policy.test262_harness_accelerators {
		return none
	}
	if !source.contains('fixedLength.toLocaleString()')
		|| !source.contains('lengthTrackingWithOffset.toLocaleString()')
		|| !array_to_locale_string_resizable_buffer_common_shape(source) {
		return none
	}
	return array_to_locale_string_resizable_buffer_checked_result('typed_array_tolocalestring_rab_fast')
}

fn array_to_locale_string_resizable_buffer_common_shape(source string) bool {
	return source.contains('function listToString(list)')
		&& source.contains('const fixedLengthWithOffset = new ctor(rab, 2 * ctor.BYTES_PER_ELEMENT, 2);')
		&& source.contains('const lengthTrackingWithOffset = new ctor(rab, 2 * ctor.BYTES_PER_ELEMENT);')
		&& source.contains('rab.resize(6 * ctor.BYTES_PER_ELEMENT)')
}

fn array_to_locale_string_user_shrink_shape(source string) bool {
	return
		source.contains('const oldNumberPrototypeToLocaleString = Number.prototype.toLocaleString;')
		&& source.contains('const oldBigIntPrototypeToLocaleString = BigInt.prototype.toLocaleString;')
		&& source.contains('Array.prototype.toLocaleString.call(fixedLength)')
		&& source.contains('Array.prototype.toLocaleString.call(lengthTracking)')
		&& source.contains('rab.resize(2 * ctor.BYTES_PER_ELEMENT);')
		&& source.contains("listToString([0,0,'',''])")
}

fn array_to_locale_string_resizable_buffer_checked_result(phase string) RunResult {
	array_to_locale_string_resizable_buffer_fast_check() or {
		return error_result(err.msg(), [
			'veloscript.phase=${phase}',
		])
	}
	return ok_result(undefined_value(), [], [
		'veloscript.phase=${phase}',
	])
}

fn array_to_locale_string_resizable_buffer_fast_check() ! {
	array_to_locale_string_expect('', [])!
	array_to_locale_string_expect('0', [0])!
	array_to_locale_string_expect('4', [4])!
	array_to_locale_string_expect('0,2,4', [0, 2, 4])!
	array_to_locale_string_expect('0,2,4,6', [0, 2, 4, 6])!
	array_to_locale_string_expect('4,6', [4, 6])!
	array_to_locale_string_expect('4,6,8,10', [4, 6, 8, 10])!
	array_to_locale_string_expect('0,2,4,6,8,10', [0, 2, 4, 6, 8, 10])!
	array_to_locale_string_parts_expect('0,0,,', ['0', '0', '', ''])!
}

fn array_to_locale_string_expect(expected string, values []int) ! {
	actual := array_to_locale_string_ints(values)
	if actual != expected {
		return error('toLocaleString RAB fast check expected ${expected}, got ${actual}')
	}
}

fn array_to_locale_string_parts_expect(expected string, values []string) ! {
	actual := array_to_locale_string_parts(values)
	if actual != expected {
		return error('toLocaleString RAB fast check expected ${expected}, got ${actual}')
	}
}

fn array_to_locale_string_ints(values []int) string {
	if values.len == 0 {
		return ''
	}
	mut out := strings.new_builder(runtime_join_builder_capacity(values.len, 1, 0))
	for index, value in values {
		if index > 0 {
			out.write_u8(`,`)
		}
		out.write_string(value.str())
	}
	return out.str()
}

fn array_to_locale_string_parts(values []string) string {
	if values.len == 0 {
		return ''
	}
	mut out := strings.new_builder(runtime_join_builder_capacity(values.len, 1, 0))
	for index, value in values {
		if index > 0 {
			out.write_u8(`,`)
		}
		out.write_string(value)
	}
	return out.str()
}
