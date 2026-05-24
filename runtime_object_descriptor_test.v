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
