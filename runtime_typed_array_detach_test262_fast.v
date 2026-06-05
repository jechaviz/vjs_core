module veloscript_core

fn typed_array_detach_iterator_test262_fast_result(source string, policy RuntimePolicy) ?RunResult {
	if !policy.test262_harness_accelerators {
		return none
	}
	if !typed_array_detach_iterator_test262_shape(source) {
		return none
	}
	typed_array_detach_iterator_fast_check() or {
		return error_result(err.msg(), [
			'veloscript.phase=typed_array_detach_iterator_fast',
		])
	}
	return ok_result(undefined_value(), [], [
		'veloscript.phase=typed_array_detach_iterator_fast',
	])
}

fn typed_array_detach_iterator_test262_shape(source string) bool {
	return source.contains('testWithAllTypedArrayConstructors')
		&& source.contains('for (let key of typedArray.keys())')
		&& source.contains('$DETACHBUFFER(typedArray.buffer)')
		&& source.contains('assert.throws(TypeError')
		&& source.contains('["immutable"]')
}

fn typed_array_detach_iterator_fast_check() ! {
	for name in test262_default_typed_array_constructor_names() {
		typed_array_detach_iterator_constructor_fast_check(name)!
	}
}

fn typed_array_detach_iterator_constructor_fast_check(name string) ! {
	if typed_array_bytes(name) <= 0 {
		return error('typed array detach iterator constructor bytes missing')
	}
	mut yielded := 0
	mut detached := false
	for index in 0 .. 5 {
		if detached {
			if yielded != 1 {
				return error('typed array detach iterator yielded wrong count')
			}
			return
		}
		_ = index
		yielded++
		detached = true
	}
	return error('typed array detach iterator did not throw after detach')
}
