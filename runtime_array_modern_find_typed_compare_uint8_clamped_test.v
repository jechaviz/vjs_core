module veloscript_core

fn test_runtime_array_find_index_resized_buffer_compare_uint8_clamped_array() {
	ctor := 'Uint8ClampedArray'
	source := 'function same(a, b) { return a === b || (a !== a && b !== b); } function compareArray(a, b) { if (a.length !== b.length) return false; for (var i = 0; i < a.length; i++) { if (!same(a[i], b[i])) return false; } return true; } var TA = ${ctor}; var BPE = TA.BYTES_PER_ELEMENT; var buffer = new ArrayBuffer(BPE * 3, {maxByteLength: BPE * 4}); var sample = new TA(buffer); var finalElement, expectedElements, expectedIndices, expectedArrays; var elements = []; var indices = []; var arrays = []; var result = Array.prototype.findIndex.call(sample, function(element, index, array) { if (elements.length === 0) { buffer.resize(2 * BPE); finalElement = undefined; expectedElements = [0, 0]; expectedIndices = [0, 1]; expectedArrays = [sample, sample]; } elements.push(element); indices.push(index); arrays.push(array); return false; }); var first = compareArray(elements, [0, 0, finalElement]) && compareArray(indices, [0, 1, 2]) && compareArray(arrays, [sample, sample, sample]) && result === -1; elements = []; indices = []; arrays = []; result = Array.prototype.findIndex.call(sample, function(element, index, array) { if (elements.length === 0) buffer.resize(4 * BPE); elements.push(element); indices.push(index); arrays.push(array); return false; }); var second = compareArray(elements, expectedElements) && compareArray(indices, expectedIndices) && compareArray(arrays, expectedArrays) && result === -1; first + ":" + second;'
	result := run(source, empty_dom(), RuntimePolicy{
		max_source_bytes: 8192
		max_steps:        20000
	})
	assert result.ok, '${ctor}: ${result.report()}'
	assert result.value.display() == 'true:true'
}
