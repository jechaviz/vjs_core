module veloscript_core

fn test_runtime_symbol_prototype_methods_are_exposed_and_detachable() {
	source := 'var p = Symbol.prototype; var s = Symbol("velo"); typeof p + ":" + typeof p.toString + ":" + typeof p.valueOf + ":" + s.description + ":" + s.toString() + ":" + (p.valueOf.call(s) === s) + ":" + p.toString.call(Symbol.iterator);'
	result := run(source, empty_dom(), strict_policy())
	assert result.ok
	assert result.value.display() == 'object:function:function:velo:Symbol(velo):true:Symbol(Symbol.iterator)'
}
