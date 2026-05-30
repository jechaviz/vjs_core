module veloscript_core

fn test_runtime_bigint_prototype_methods_are_exposed_and_detachable() {
	source := 'var p = BigInt.prototype; var x = BigInt(255); typeof p + ":" + typeof p.toString + ":" + typeof p.toLocaleString + ":" + p.toLocaleString.length + ":" + typeof p.valueOf + ":" + x.toString(16) + ":" + x.toLocaleString() + ":" + p.toString.call(x, 16) + ":" + (p.valueOf.call(x) === x);'
	result := run(source, empty_dom(), strict_policy())
	assert result.ok
	assert result.value.display() == 'object:function:function:0:function:ff:255:ff:true'
}
