module veloscript_core

fn test_runtime_object_descriptor_batch_static_helpers_are_readable() {
	result := run('typeof Object.defineProperties + ":" + typeof Object.getOwnPropertyDescriptors + ":" + Object.getOwnPropertyNames(Object).includes("defineProperties") + ":" + Object.getOwnPropertyNames(Object).includes("getOwnPropertyDescriptors");',
		empty_dom(), strict_policy())
	assert result.ok
	assert result.value.display() == 'function:function:true:true'
}

fn test_runtime_object_get_own_property_symbols() {
	result := run('var s = Symbol("k"); var o = {}; o[s] = 7; o.a = 1; var symbols = Object.getOwnPropertySymbols(o); symbols.length + ":" + (symbols[0] === s) + ":" + o[s] + ":" + Object.keys(o).join("-") + ":" + Object.getOwnPropertyNames(o).join("-");',
		empty_dom(), strict_policy())
	assert result.ok
	assert result.value.display() == '1:true:7:a:a'
}

fn test_runtime_reflect_own_keys_includes_symbols() {
	result := run('var s = Symbol.for("shared"); var o = {}; o.a = 1; o[s] = 2; var keys = Reflect.ownKeys(o); keys.length + ":" + keys[0] + ":" + (keys[1] === s) + ":" + Reflect.get(o, s) + ":" + Reflect.has(o, s);',
		empty_dom(), strict_policy())
	assert result.ok
	assert result.value.display() == '2:a:true:2:true'
}

fn test_runtime_symbol_descriptors_and_assign() {
	result := run('var s = Symbol("k"); var source = {}; source[s] = 5; var target = Object.assign({}, source); var d = Object.getOwnPropertyDescriptors(source); target[s] + ":" + d[s].value + ":" + d[s].enumerable;',
		empty_dom(), strict_policy())
	assert result.ok
	assert result.value.display() == '5:5:true'
}

fn test_runtime_symbol_has_instance_customizes_instanceof() {
	result := run('function C() {} Object.defineProperty(C, Symbol.hasInstance, {value: value => value.flag}); var yes = {flag: true}; var no = {flag: false}; (yes instanceof C) + ":" + (no instanceof C) + ":" + typeof C + ":" + Symbol.hasInstance.description;',
		empty_dom(), strict_policy())
	assert result.ok
	assert result.value.display() == 'true:false:function:Symbol.hasInstance'
}
