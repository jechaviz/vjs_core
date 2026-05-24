module veloscript_core

fn test_runtime_array_find_index_resized_buffer_across_typed_array_ctors() {
	for ctor in ['Float64Array', 'Float32Array', 'Float16Array', 'Int32Array', 'Int16Array',
		'Int8Array', 'Uint32Array', 'Uint16Array', 'Uint8Array', 'Uint8ClampedArray'] {
		source := 'var TA = ${ctor}; var BPE = TA.BYTES_PER_ELEMENT; var buffer = new ArrayBuffer(BPE * 3, {maxByteLength: BPE * 4}); var sample = new TA(buffer); var seen = []; var result = Array.prototype.findIndex.call(sample, function(value, index) { if (index === 0) buffer.resize(BPE * 2); seen.push(String(value)); return false; }); result === -1 && seen.join(",") === "0,0,undefined" && sample.length === 2;'
		result := run(source, empty_dom(), strict_policy())
		assert result.ok, '${ctor}: ${result.report()}'
		assert result.value.display() == 'true'
		gc_collect()
	}
}
