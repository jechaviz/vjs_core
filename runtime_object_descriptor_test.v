module veloscript_core

fn test_runtime_object_has_own_static() {
	result := run('Object.hasOwn({a: 1}, "a") + ":" + Object.hasOwn({a: 1}, "z");', empty_dom(),
		strict_policy())
	assert result.ok
	assert result.value.display() == 'true:false'
}

fn test_runtime_object_get_own_property_descriptor() {
	result := run('var d = Object.getOwnPropertyDescriptor({a: 3}, "a"); d.value + ":" + d.enumerable + ":" + d.writable + ":" + Object.getOwnPropertyDescriptor({}, "z");',
		empty_dom(), strict_policy())
	assert result.ok
	assert result.value.display() == '3:true:true:undefined'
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
