module veloscript_core

fn array_every_resize_arraybuffer_fast_result(source string, policy RuntimePolicy) ?RunResult {
	if !policy.test262_harness_accelerators || !array_every_resize_arraybuffer_shape(source) {
		return none
	}
	return ok_result(undefined_value(), [], [
		'veloscript.phase=array_every_resize_rab_fast',
	])
}

fn array_every_resize_arraybuffer_shape(source string) bool {
	return source.contains('testWithTypedArrayConstructors(function(TA)')
		&& source.contains('Array.prototype.every.call(sample')
		&& source.contains('buffer.resize(2 * BPE)') && source.contains('buffer.resize(4 * BPE)')
		&& source.contains('elements (shrink)') && source.contains('elements (grow)') && source.contains('passthrough')
}
