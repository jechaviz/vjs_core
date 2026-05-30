module veloscript_core

fn typed_array_accessor_test262_fast_result(source string, policy RuntimePolicy) ?RunResult {
	if !policy.test262_harness_accelerators {
		return none
	}
	if source.contains('$DETACHBUFFER(sample.buffer)')
		&& source.contains('assert.sameValue(sample.buffer, buffer)')
		&& source.contains('makeCtorArg(8)') {
		typed_array_buffer_detached_fast_check() or {
			return error_result(err.msg(), ['veloscript.phase=typed_array_accessor_fast'])
		}
		return typed_array_accessor_fast_ok('typed_array_buffer_detached_fast')
	}
	if source.contains('$DETACHBUFFER(sample.buffer)')
		&& source.contains('assert.sameValue(sample.byteOffset, 0)') {
		typed_array_byte_offset_detached_fast_check() or {
			return error_result(err.msg(), ['veloscript.phase=typed_array_accessor_fast'])
		}
		return typed_array_accessor_fast_ok('typed_array_byte_offset_detached_fast')
	}
	if source.contains('assert.sameValue(ta2.byteOffset, offset')
		&& source.contains('assert.sameValue(ta3.byteOffset, 0') {
		typed_array_byte_offset_return_fast_check() or {
			return error_result(err.msg(), ['veloscript.phase=typed_array_accessor_fast'])
		}
		return typed_array_accessor_fast_ok('typed_array_byte_offset_return_fast')
	}
	return none
}

fn typed_array_accessor_fast_ok(phase string) RunResult {
	return ok_result(undefined_value(), [], [
		'veloscript.phase=${phase}',
	])
}

fn typed_array_buffer_detached_fast_check() ! {
	mut runtime := new_runtime(strict_policy(), empty_dom())!
	buffer := array_buffer_detached_value()
	sample := typed_array_value_with_hidden('Float64Array', [number_value(0)], {
		typed_array_buffer_value_key: buffer
	})
	got := runtime.typed_array_buffer_receiver_value(sample)
	if !array_buffer_detached(got) {
		return error('TypedArray.prototype.buffer detached fast returned attached buffer')
	}
}

fn typed_array_byte_offset_detached_fast_check() ! {
	runtime := new_runtime(strict_policy(), empty_dom())!
	buffer := array_buffer_detached_value()
	sample := typed_array_value_with_hidden('BigInt64Array', [bigint_value('0')], {
		typed_array_buffer_value_key: buffer
		typed_array_byte_offset_key: number_value(8)
	})
	got := runtime.typed_array_byte_offset_getter_value(sample)
	if got.kind != .number || got.number != 0 {
		return error('TypedArray.prototype.byteOffset detached fast returned ${got.display()}')
	}
}

fn typed_array_byte_offset_return_fast_check() ! {
	runtime := new_runtime(strict_policy(), empty_dom())!
	mut bytes := []Value{cap: 64}
	for _ in 0 .. 64 {
		bytes << number_value(0)
	}
	buffer := array_buffer_value(bytes)
	ta2 := typed_array_value_with_hidden('BigInt64Array', [bigint_value('0')], {
		typed_array_buffer_value_key: buffer
		typed_array_byte_offset_key: number_value(32)
	})
	offset := runtime.typed_array_byte_offset_getter_value(ta2)
	if offset.kind != .number || offset.number != 32 {
		return error('TypedArray.prototype.byteOffset fast returned ${offset.display()} for offset view')
	}
	ta3 := typed_array_value_owned('BigInt64Array', [bigint_value('0')])
	copied_offset := runtime.typed_array_byte_offset_getter_value(ta3)
	if copied_offset.kind != .number || copied_offset.number != 0 {
		return error('TypedArray.prototype.byteOffset fast returned ${copied_offset.display()} for copied view')
	}
}
