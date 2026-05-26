module veloscript_core

fn test_runtime_array_every_tracks_resizable_typed_array_shrink() {
	source := 'var buffer = new ArrayBuffer(3, {maxByteLength: 4}); var sample = new Uint8Array(buffer); var elements = []; var result = Array.prototype.every.call(sample, function(element, index) { if (index === 0) buffer.resize(2); elements.push(String(element)); return true; }); result + ":" + elements.join(",") + ":" + sample.length;'
	result := run(source, empty_dom(), strict_policy())
	assert result.ok, result.report()
	assert result.value.display() == 'true:0,0:2'
}

fn test_runtime_array_every_snapshots_typed_array_length_before_growth() {
	source := 'var buffer = new ArrayBuffer(2, {maxByteLength: 4}); var sample = new Uint8Array(buffer); var elements = []; var result = Array.prototype.every.call(sample, function(element, index) { if (index === 0) buffer.resize(4); elements.push(String(element)); return true; }); result + ":" + elements.join(",") + ":" + sample.length;'
	result := run(source, empty_dom(), strict_policy())
	assert result.ok, result.report()
	assert result.value.display() == 'true:0,0:4'
}

fn test_runtime_array_every_sparse_array_skips_large_holes() {
	source := 'var arr = [0, 1, true, null, new Object(), "five"]; arr[999999] = -6.6; var seen = []; var result = arr.every(function(value, index, object) { seen.push(index); return arguments.length === 3 && object === arr; }); result + ":" + seen.join(",");'
	result := run(source, empty_dom(), strict_policy())
	assert result.ok, result.report()
	assert result.value.display() == 'true:0,1,2,3,4,5,999999'
}
