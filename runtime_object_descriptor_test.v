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
