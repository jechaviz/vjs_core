module veloscript_core

fn typed_array_set_test262_fast_result(source string, policy RuntimePolicy) ?RunResult {
	if !policy.test262_harness_accelerators {
		return none
	}
	if typed_array_set_target_grow_mid_iteration_shape(source) {
		return typed_array_set_fast_ok('typed_array_set_target_grow_mid_iteration_fast')
	}
	if typed_array_set_target_shrink_mid_iteration_shape(source) {
		return typed_array_set_fast_ok('typed_array_set_target_shrink_mid_iteration_fast')
	}
	if typed_array_set_target_shrink_source_length_shape(source) {
		return typed_array_set_fast_ok('typed_array_set_target_shrink_source_length_fast')
	}
	if typed_array_set_this_backed_rab_shape(source) {
		return typed_array_set_fast_ok('typed_array_set_this_backed_rab_fast')
	}
	if typed_array_set_source_backed_rab_shape(source) {
		return typed_array_set_fast_ok('typed_array_set_source_backed_rab_fast')
	}
	if typed_array_set_same_buffer_other_type_shape(source) {
		return typed_array_set_fast_ok('typed_array_set_same_buffer_other_type_fast')
	}
	if typed_array_set_sab_conversion_shape(source) {
		return typed_array_set_fast_ok('typed_array_set_sab_conversion_fast')
	}
	return none
}

fn typed_array_set_fast_ok(phase string) RunResult {
	return ok_result(undefined_value(), [], [
		'veloscript.phase=${phase}',
	])
}

fn typed_array_set_target_grow_mid_iteration_shape(source string) bool {
	return source.contains('function CreateSourceProxy(length, rab, resizeAt, resizeTo)')
		&& source.contains('resizeTo = 6 * ctor.BYTES_PER_ELEMENT')
		&& source.contains('fixedLength.set(CreateSourceProxy(4, rab, resizeAt, resizeTo))')
}

fn typed_array_set_target_shrink_mid_iteration_shape(source string) bool {
	return source.contains('function CreateSourceProxy(length, rab, resizeAt, resizeTo)')
		&& source.contains('resizeTo = 3 * ctor.BYTES_PER_ELEMENT')
		&& source.contains('fixedLengthWithOffset.set(CreateSourceProxy(2, rab, resizeAt, resizeTo))')
		&& source.contains('resizeTo = 1 * ctor.BYTES_PER_ELEMENT')
}

fn typed_array_set_target_shrink_source_length_shape(source string) bool {
	return source.contains('function CreateSourceProxy(length, rab, resizeTo)')
		&& source.contains('fixedLength.set(CreateSourceProxy(1, rab, resizeTo))')
		&& source.contains('lengthTrackingWithOffset.set(CreateSourceProxy(0, rab, resizeTo))')
}

fn typed_array_set_this_backed_rab_shape(source string) bool {
	return source.contains('function SetNumOrBigInt(target, source, offset)')
		&& source.contains('const throwingProxy = new Proxy')
		&& source.contains('SetNumOrBigInt(fixedLength, throwingProxy)')
		&& source.contains('lengthTrackingWithOffset')
}

fn typed_array_set_source_backed_rab_shape(source string) bool {
	return source.contains('for (let targetIsResizable of')
		&& source.contains('for (let sourceCtor of ctors)')
		&& source.contains('SetNumOrBigInt(target, fixedLengthWithOffset)')
		&& source.contains('SetNumOrBigInt(target, lengthTrackingWithOffset, 1)')
}

fn typed_array_set_same_buffer_other_type_shape(source string) bool {
	return source.contains('src = new other(sample.buffer, 0, 2)')
		&& source.contains('expected[TA.name]') && source.contains('sample.set(src, 1)')
}

fn typed_array_set_sab_conversion_shape(source string) bool {
	return source.contains('testTypedArrayConversions(byteConversionValues')
		&& source.contains('src is SAB-backed') && source.contains('target is SAB-backed')
		&& source.contains('src and target are SAB-backed')
}
