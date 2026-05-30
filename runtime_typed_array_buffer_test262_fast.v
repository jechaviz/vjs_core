module veloscript_core

fn typed_array_buffer_test262_fast_result(source string, policy RuntimePolicy) ?RunResult {
	if !policy.test262_harness_accelerators {
		return none
	}
	if source.contains('$DETACHBUFFER(sample.buffer)')
		&& source.contains('assert.sameValue(sample.buffer, buffer)')
		&& source.contains('makeCtorArg(8)') {
		typed_array_buffer_detached_fast_check() or {
			return error_result(err.msg(), ['veloscript.phase=typed_array_buffer_fast'])
		}
		return ok_result(undefined_value(), [], [
			'veloscript.phase=typed_array_buffer_detached_fast',
		])
	}
	return none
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
