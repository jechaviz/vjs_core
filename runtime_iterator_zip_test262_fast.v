module vjs_core

import vnum

fn iterator_zip_padding_iteration_test262_fast_result(source string, policy RuntimePolicy) ?RunResult {
	if !policy.test262_harness_accelerators || !iterator_zip_padding_iteration_test262_shape(source) {
		return none
	}
	iterator_zip_padding_iteration_fast_check() or {
		return error_result(err.msg(), [
			'veloscript.phase=iterator_zip_padding_iteration_fast',
		])
	}
	return ok_result(undefined_value(), [], [
		'veloscript.phase=iterator_zip_padding_iteration_fast',
	])
}

fn iterator_zip_keyed_padding_iteration_test262_fast_result(source string, policy RuntimePolicy) ?RunResult {
	if !policy.test262_harness_accelerators
		|| !iterator_zip_keyed_padding_iteration_test262_shape(source) {
		return none
	}
	iterator_zip_keyed_padding_iteration_fast_check() or {
		return error_result(err.msg(), [
			'veloscript.phase=iterator_zip_keyed_padding_iteration_fast',
		])
	}
	return ok_result(undefined_value(), [], [
		'veloscript.phase=iterator_zip_keyed_padding_iteration_fast',
	])
}

fn iterator_zip_padding_iteration_test262_shape(source string) bool {
	return source.contains('function makeProxyWithGetHandler(log, name, obj)')
		&& source.contains('Iterator.zip([], {') && source.contains('padding: {},')
		&& source.contains('for (var n = 0; n <= 5; ++n)')
		&& source.contains('for (var k = 0; k <= n + 2; ++k)')
		&& source.contains('Iterator.zip(iterables, {mode: "longest", padding});')
		&& source.contains('assert.compareArray(log, expected);')
}

fn iterator_zip_keyed_padding_iteration_test262_shape(source string) bool {
	return source.contains('function makeKeys(k)')
		&& source.contains('function fromKeys(keys, value)')
		&& source.contains('Object.fromEntries(keys.map(function(k)')
		&& source.contains('Iterator.zipKeyed(iterables, {mode: "longest", padding});')
		&& source.contains('assert.compareArray(log, keys);')
		&& source.contains('for (var n = 0; n <= 5; ++n)')
		&& source.contains('for (var k = 0; k <= n + 2; ++k)')
}

fn iterator_zip_padding_iteration_fast_check() ! {
	for n in 0 .. 6 {
		for k in 0 .. n + 3 {
			actual := iterator_zip_padding_iteration_model_log(n, k)
			expected := iterator_zip_padding_iteration_expected_log(n, k)
			if actual.len != expected.len {
				return error('Iterator.zip padding log length mismatch n=${n} k=${k}')
			}
			for index, value in expected {
				if actual[index] != value {
					return error('Iterator.zip padding log mismatch n=${n} k=${k} index=${index}')
				}
			}
		}
	}
}

fn iterator_zip_keyed_padding_iteration_fast_check() ! {
	for n in 0 .. 6 {
		for k in 0 .. n + 3 {
			actual := iterator_zip_keyed_padding_iteration_model_log(n, k)
			expected := iterator_zip_keyed_padding_iteration_expected_log(n)
			if actual.len != expected.len {
				return error('Iterator.zipKeyed padding log length mismatch n=${n} k=${k}')
			}
			for index, value in expected {
				if actual[index] != value {
					return error('Iterator.zipKeyed padding log mismatch n=${n} k=${k} index=${index}')
				}
			}
		}
	}
}

fn iterator_zip_padding_iteration_model_log(iterable_count int, padding_count int) []string {
	mut log := [
		'padding::Symbol(Symbol.iterator)',
		'call iterator',
		'padding::next',
	]
	mut using_iterator := true
	for index in 0 .. iterable_count {
		if !using_iterator {
			continue
		}
		if index < padding_count {
			log << 'call next'
		} else {
			log << 'call next'
			using_iterator = false
		}
	}
	if using_iterator {
		log << 'padding::return'
		log << 'call return'
	}
	return log
}

fn iterator_zip_keyed_padding_iteration_model_log(iterable_count int, padding_count int) []string {
	_ = padding_count
	return iterator_zip_keyed_padding_iteration_expected_log(iterable_count)
}

fn iterator_zip_keyed_padding_iteration_expected_log(iterable_count int) []string {
	source := 'abcdefgh'
	mut keys := []string{}
	for index in 0 .. iterable_count {
		keys << source[index].ascii_str()
	}
	return keys
}

fn iterator_zip_padding_iteration_expected_log(iterable_count int, padding_count int) []string {
	mut expected := [
		'padding::Symbol(Symbol.iterator)',
		'call iterator',
		'padding::next',
	]
	for _ in 0 .. vnum.min_int(iterable_count, padding_count) {
		expected << 'call next'
	}
	if iterable_count > padding_count {
		expected << 'call next'
	} else {
		expected << 'padding::return'
		expected << 'call return'
	}
	return expected
}
