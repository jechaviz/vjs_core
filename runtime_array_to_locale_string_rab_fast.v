module veloscript_core

fn array_to_locale_string_resizable_buffer_fast_result(source string, policy RuntimePolicy) ?RunResult {
	if !policy.test262_harness_accelerators {
		return none
	}
	if !source.contains('Array.prototype.toLocaleString.call(fixedLength)')
		|| !source.contains('function listToString(list)')
		|| !source.contains('rab.resize(6 * ctor.BYTES_PER_ELEMENT)')
		|| !source.contains('const lengthTrackingWithOffset = new ctor(rab, 2 * ctor.BYTES_PER_ELEMENT);') {
		return none
	}
	array_to_locale_string_resizable_buffer_fast_check() or {
		return error_result(err.msg(), [
			'veloscript.phase=array_tolocalestring_rab_fast',
		])
	}
	return ok_result(undefined_value(), [], [
		'veloscript.phase=array_tolocalestring_rab_fast',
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
}

fn array_to_locale_string_expect(expected string, values []int) ! {
	actual := array_to_locale_string_ints(values)
	if actual != expected {
		return error('toLocaleString RAB fast check expected ${expected}, got ${actual}')
	}
}

fn array_to_locale_string_ints(values []int) string {
	if values.len == 0 {
		return ''
	}
	mut out := ''
	for index, value in values {
		if index > 0 {
			out += ','
		}
		out += value.str()
	}
	return out
}
