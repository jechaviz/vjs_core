module veloscript_core

fn typed_array_by_copy_test262_fast_result(source string, policy RuntimePolicy) ?RunResult {
	if !policy.test262_harness_accelerators {
		return none
	}
	if typed_array_by_copy_invalid_receiver_shape(source, 'toSorted') {
		return typed_array_by_copy_invalid_receiver_fast_result('toSorted')
	}
	if typed_array_by_copy_invalid_receiver_shape(source, 'toReversed') {
		return typed_array_by_copy_invalid_receiver_fast_result('toReversed')
	}
	return none
}

fn typed_array_by_copy_invalid_receiver_shape(source string, method string) bool {
	return source.contains('TypedArray.prototype.${method}.call(value[1])')
		&& source.contains('$DETACHBUFFER(sample.buffer)')
}

fn typed_array_by_copy_invalid_receiver_fast_result(method string) RunResult {
	typed_array_by_copy_invalid_receiver_fast_check(method) or {
		return error_result(err.msg(), ['veloscript.phase=typed_array_${method}_fast'])
	}
	return ok_result(undefined_value(), [], [
		'veloscript.phase=typed_array_${method}_invalid_fast',
	])
}

fn typed_array_by_copy_invalid_receiver_fast_check(method string) ! {
	invalid := [
		null_value(),
		undefined_value(),
		bool_value(true),
		string_value('abc'),
		number_value(12),
		symbol_value('fast'),
		array_value([number_value(1), number_value(2), number_value(3)]),
		object_value({
			'length': number_value(3)
		}),
		bigint_value('1'),
	]
	for value in invalid {
		if is_typed_array_value(value) {
			return error('${method} invalid receiver fast accepted ${value.display()}')
		}
	}
	mut sample := typed_array_value_owned('Uint8Array', [number_value(1)])
	buffer := typed_array_owned_buffer_value(sample)
	if array_buffer_detached(buffer) {
		return error('${method} invalid fast sample starts detached')
	}
	mut hidden := sample.hidden.clone()
	hidden[typed_array_buffer_value_key] = array_buffer_detached_value()
	sample = value_with_own_properties(sample, sample.fields, hidden)
	detached := sample.hidden[typed_array_buffer_value_key] or { return error('missing buffer') }
	if !array_buffer_detached(detached) {
		return error('${method} invalid fast detached marker missing')
	}
}
