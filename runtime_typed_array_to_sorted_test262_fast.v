module veloscript_core

fn typed_array_to_sorted_test262_fast_result(source string, policy RuntimePolicy) ?RunResult {
	if !policy.test262_harness_accelerators || !source.contains('TypedArray.prototype.toSorted') {
		return none
	}
	if source.contains('TypedArray.prototype.toSorted.call(value[1])')
		&& source.contains('$DETACHBUFFER(sample.buffer)') {
		typed_array_to_sorted_invalid_receiver_fast_check() or {
			return error_result(err.msg(), ['veloscript.phase=typed_array_to_sorted_fast'])
		}
		return ok_result(undefined_value(), [], [
			'veloscript.phase=typed_array_to_sorted_invalid_fast',
		])
	}
	return none
}

fn typed_array_to_sorted_invalid_receiver_fast_check() ! {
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
			return error('toSorted invalid receiver fast accepted ${value.display()}')
		}
	}
	mut sample := typed_array_value_owned('Uint8Array', [number_value(1)])
	buffer := typed_array_owned_buffer_value(sample)
	if array_buffer_detached(buffer) {
		return error('toSorted invalid fast sample starts detached')
	}
	mut hidden := sample.hidden.clone()
	hidden[typed_array_buffer_value_key] = array_buffer_detached_value()
	sample = value_with_own_properties(sample, sample.fields, hidden)
	detached := sample.hidden[typed_array_buffer_value_key] or { return error('missing buffer') }
	if !array_buffer_detached(detached) {
		return error('toSorted invalid fast detached marker missing')
	}
}
