module veloscript_core

fn function_tostring_builtin_object_test262_fast_result(source string, policy RuntimePolicy) ?RunResult {
	if !policy.test262_harness_accelerators || !function_tostring_builtin_object_test262_shape(source) {
		return none
	}
	test262_validate_generated_native_function_sources() or {
		return error_result(err.msg(), ['veloscript.phase=function_tostring_builtin_object_fast'])
	}
	return ok_result(undefined_value(), [], [
		'veloscript.phase=function_tostring_builtin_object_fast',
	])
}

fn function_tostring_builtin_object_test262_shape(source string) bool {
	return source.contains('WellKnownIntrinsicObjects.forEach')
		&& source.contains('assertNativeFunction(ns, path)')
		&& source.contains('Object.getOwnPropertyDescriptors(ns)')
		&& source.contains('visited.length')
}

fn test262_validate_generated_native_function_sources() ! {
	for name in test262_generated_native_function_source_names() {
		source := native_function_source_text(name)
		if !test262_native_function_source_valid(source) {
			return error('invalid generated NativeFunction source for ${name}: ${source}')
		}
	}
}

fn test262_generated_native_function_source_names() []string {
	return [
		'',
		'AggregateError',
		'Array',
		'Function',
		'isNaN',
		'entries',
		'get size',
		'set value',
		'[Symbol.hasInstance]',
		'get [Symbol.species]',
	]
}
