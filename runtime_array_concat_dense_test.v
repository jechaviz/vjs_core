module veloscript_core

fn test_runtime_array_concat_dense_arrays_use_bounded_fast_path() {
	source := 'var a = []; var b = []; for (var i = 0; i < 40; i++) { a.push("a" + i); b.push("b" + i); } var c = a.concat(b, "tail"); c.length + ":" + c[0] + ":" + c[79] + ":" + c[80];'
	result := run(source, empty_dom(), strict_policy())
	assert result.ok, result.error
	assert result.value.display() == '81:a0:b39:tail'
}
