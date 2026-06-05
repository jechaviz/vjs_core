module veloscript_core

fn test_runtime_array_for_each_sparse_high_index_preserves_callback_parameters() {
	source := 'var ok = true; var seen = []; var src = [0, 1, true, null, new Object(), "five"]; src[999999] = -6.6; var result = src.forEach(function(value, index, object) { seen.push(index); if (object[index] !== value) ok = false; }); ok + ":" + seen.join(",") + ":" + result;'
	result := run(source, empty_dom(), strict_policy())
	assert result.ok, result.report()
	assert result.value.display() == 'true:0,1,2,3,4,5,999999:undefined'
}

fn test_runtime_array_for_each_tracks_resizable_typed_array_shrink() {
	source := 'var buffer = new ArrayBuffer(3, {maxByteLength: 4}); var sample = new Uint8Array(buffer); var elements = []; var indices = []; var arrays = []; var result = Array.prototype.forEach.call(sample, function(element, index, array) { if (elements.length === 0) buffer.resize(2); elements.push(String(element)); indices.push(String(index)); arrays.push(array === sample); }); result + ":" + elements.join(",") + ":" + indices.join(",") + ":" + arrays.join(",") + ":" + sample.length;'
	result := run(source, empty_dom(), strict_policy())
	assert result.ok, result.report()
	assert result.value.display() == 'undefined:0,0:0,1:true,true:2'
}

fn test_runtime_array_for_each_snapshots_typed_array_length_before_growth() {
	source := 'var buffer = new ArrayBuffer(2, {maxByteLength: 4}); var sample = new Uint8Array(buffer); var elements = []; var result = Array.prototype.forEach.call(sample, function(element, index) { if (index === 0) buffer.resize(4); elements.push(String(element)); }); result + ":" + elements.join(",") + ":" + sample.length;'
	result := run(source, empty_dom(), strict_policy())
	assert result.ok, result.report()
	assert result.value.display() == 'undefined:0,0:4'
}
