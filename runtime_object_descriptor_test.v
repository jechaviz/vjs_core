module veloscript_core

fn test_runtime_object_has_own_static() {
	result := run('var proto = {p: 1}; var o = Object.create(proto); o.x = 2; var p = new Proxy(Object.create({x: 1}), {}); Object.hasOwn("hi", "0") + ":" + Object.hasOwn(o, "x") + ":" + Object.hasOwn(o, "p") + ":" + Object.hasOwn(p, "x") + ":" + Object.hasOwn({a: 1}, "z");',
		empty_dom(), strict_policy())
	assert result.ok
	assert result.value.display() == 'true:true:false:false:false'
}

fn test_runtime_object_has_own_static_rejects_nullish_target() {
	result := run('Object.hasOwn(null, "x");', empty_dom(), strict_policy())
	assert !result.ok
	assert result.error.contains('Object.hasOwn target')
}

fn test_runtime_object_get_own_property_descriptor() {
	result := run('var d = Object.getOwnPropertyDescriptor({a: 3}, "a"); d.value + ":" + d.enumerable + ":" + d.writable + ":" + Object.getOwnPropertyDescriptor({}, "z");',
		empty_dom(), strict_policy())
	assert result.ok
	assert result.value.display() == '3:true:true:undefined'
}

fn test_runtime_object_get_prototype_of_functions_and_typed_arrays() {
	source := 'var T = Object.getPrototypeOf(Int8Array); typeof T + ":" + T.name + ":" + typeof Object.getPrototypeOf(function(){}).call;'
	result := run(source, empty_dom(), strict_policy())
	assert result.ok, result.error
	assert result.value.display() == 'function:TypedArray:function'
}

fn test_runtime_typed_array_from_iterator_method_requires_object_iterator() {
	source := 'var items = {}; items[Symbol.iterator] = $262.IsHTMLDDA; var caught = ""; try { Int8Array.from(items); } catch (e) { caught = e.name; } caught;'
	result := run(source, empty_dom(), strict_policy())
	assert result.ok, result.error
	assert result.value.display() == 'TypeError'
}

fn test_runtime_object_define_property_non_enumerable() {
	result := run('var o = {a: 1}; Object.defineProperty(o, "b", {value: 2}); Object.keys(o).join(",") + ":" + Object.getOwnPropertyNames(o).join(",") + ":" + o.b;',
		empty_dom(), strict_policy())
	assert result.ok
	assert result.value.display() == 'a:a,b:2'
}

fn test_runtime_object_define_property_enumerable() {
	result := run('var o = {}; Object.defineProperty(o, "x", {value: 4, enumerable: true}); Object.keys(o).join(",") + ":" + o.x;',
		empty_dom(), strict_policy())
	assert result.ok
	assert result.value.display() == 'x:4'
}

fn test_runtime_array_length_descriptor_and_names() {
	result := run('var d = Object.getOwnPropertyDescriptor([1, 2], "length"); d.value + ":" + d.enumerable + ":" + Object.getOwnPropertyNames([1, 2]).join("-");',
		empty_dom(), strict_policy())
	assert result.ok
	assert result.value.display() == '2:false:0-1-length'
}

fn test_runtime_object_define_properties() {
	result := run('var o = {}; var same = Object.defineProperties(o, {a: {value: 1, enumerable: true}, b: {value: 2}}); Object.keys(o).join("-") + ":" + Object.getOwnPropertyNames(o).join("-") + ":" + o.a + ":" + o.b + ":" + (same === o);',
		empty_dom(), strict_policy())
	assert result.ok
	assert result.value.display() == 'a:a-b:1:2:true'
}

fn test_runtime_object_get_own_property_descriptors() {
	result := run('var o = {}; Object.defineProperty(o, "hidden", {value: 7}); o.shown = 3; var d = Object.getOwnPropertyDescriptors(o); d.shown.value + ":" + d.shown.enumerable + ":" + d.hidden.value + ":" + d.hidden.enumerable;',
		empty_dom(), strict_policy())
	assert result.ok
	assert result.value.display() == '3:true:7:false'
}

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
