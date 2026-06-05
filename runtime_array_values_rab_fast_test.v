module veloscript_core

fn test_runtime_array_values_rab_fast_path_matches_test262_shape() {
	source := 'function IteratorToNumbers(iterator) { const result = []; for (let value of iterator) { result.push(Number(value)); } return result; } for (let ctor of ctors) { const rab = CreateResizableArrayBuffer(4 * ctor.BYTES_PER_ELEMENT, 8 * ctor.BYTES_PER_ELEMENT); const fixedLength = new ctor(rab, 0, 4); const fixedLengthWithOffset = new ctor(rab, 2 * ctor.BYTES_PER_ELEMENT, 2); const lengthTracking = new ctor(rab, 0); const lengthTrackingWithOffset = new ctor(rab, 2 * ctor.BYTES_PER_ELEMENT); assert.compareArray(IteratorToNumbers(Array.prototype.values.call(fixedLength)), [0,2,4,6]); assert.compareArray(IteratorToNumbers(Array.prototype.values.call(lengthTrackingWithOffset)), [4,6]); rab.resize(6 * ctor.BYTES_PER_ELEMENT); assert.compareArray(IteratorToNumbers(Array.prototype.values.call(lengthTrackingWithOffset)), [4,6,8,10]); }'
	result := array_values_resizable_buffer_fast_result(source, RuntimePolicy{
		test262_harness_accelerators: true
	}) or { panic('missing array values RAB fast path') }
	assert result.ok, result.error
	assert result.value.display() == 'undefined'
	assert result.diagnostics == ['veloscript.phase=array_values_rab_base_fast']
}

fn test_runtime_array_values_rab_fast_path_requires_harness_policy() {
	source := 'function IteratorToNumbers(iterator) {} for (let ctor of ctors) { Array.prototype.values.call(fixedLength); Array.prototype.values.call(lengthTrackingWithOffset); rab.resize(6 * ctor.BYTES_PER_ELEMENT); }'
	if _ := array_values_resizable_buffer_fast_result(source, RuntimePolicy{}) {
		assert false
	}
}
