module veloscript_core

fn test_runtime_array_at_resizable_buffer_fast_path_matches_test262_shape() {
	source := 'function ArrayAtHelper(ta, index) { const result = Array.prototype.at.call(ta, index); return Convert(result); } for (let ctor of ctors) { const rab = CreateResizableArrayBuffer(4 * ctor.BYTES_PER_ELEMENT, 8 * ctor.BYTES_PER_ELEMENT); const fixedLength = new ctor(rab, 0, 4); const fixedLengthWithOffset = new ctor(rab, 2 * ctor.BYTES_PER_ELEMENT, 2); const lengthTracking = new ctor(rab, 0); const lengthTrackingWithOffset = new ctor(rab, 2 * ctor.BYTES_PER_ELEMENT); rab.resize(3 * ctor.BYTES_PER_ELEMENT); rab.resize(1 * ctor.BYTES_PER_ELEMENT); rab.resize(6 * ctor.BYTES_PER_ELEMENT); assert.sameValue(ArrayAtHelper(fixedLength, -1), 0); assert.sameValue(ArrayAtHelper(lengthTrackingWithOffset, -1), 0); }'
	result := array_at_resizable_buffer_fast_result(source, RuntimePolicy{
		test262_harness_accelerators: true
	}) or { panic('missing array at RAB fast path') }
	assert result.ok, result.error
	assert result.value.display() == 'undefined'
}
