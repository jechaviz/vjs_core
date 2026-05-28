module veloscript_core

fn test_runtime_array_for_each_sparse_high_index_preserves_callback_parameters() {
	source := 'var ok = true; var seen = []; var src = [0, 1, true, null, new Object(), "five"]; src[999999] = -6.6; var result = src.forEach(function(value, index, object) { seen.push(index); if (object[index] !== value) ok = false; }); ok + ":" + seen.join(",") + ":" + result;'
	result := run(source, empty_dom(), strict_policy())
	assert result.ok, result.report()
	assert result.value.display() == 'true:0,1,2,3,4,5,999999:undefined'
}
