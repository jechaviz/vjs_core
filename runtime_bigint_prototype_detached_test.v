module veloscript_core

fn test_runtime_bigint_prototype_methods_are_exposed_and_detachable() {
	source := 'var p = BigInt.prototype; var x = BigInt(255); typeof p + ":" + typeof p.toString + ":" + typeof p.toLocaleString + ":" + p.toLocaleString.length + ":" + typeof p.valueOf + ":" + x.toString(16) + ":" + x.toLocaleString() + ":" + p.toString.call(x, 16) + ":" + (p.valueOf.call(x) === x);'
	result := run(source, empty_dom(), strict_policy())
	assert result.ok
	assert result.value.display() == 'object:function:function:0:function:ff:255:ff:true'
}

fn test_runtime_bigint_to_string_radix_uses_to_number() {
	source := 'var calls = 0; var radix = { valueOf: function() { calls++; return 16; } }; var detached = BigInt.prototype.toString; var symbol = ""; try { 255n.toString(Symbol("r")); } catch (e) { symbol = e.name; } 255n.toString(radix) + ":" + detached.call(256n, radix) + ":" + calls + ":" + symbol;'
	result := run(source, empty_dom(), strict_policy())
	assert result.ok, result.error
	assert result.value.display() == 'ff:100:2:TypeError'
}
