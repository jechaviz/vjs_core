module veloscript_core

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

fn test_runtime_object_define_accessor_slot_with_undefined_getter_is_own_property() {
	result := run('var desc = {}; Object.defineProperty(desc, "get", { set: function() {} }); var o = Object.create({}, { prop: desc }); var d = Object.getOwnPropertyDescriptor(o, "prop"); [o.hasOwnProperty("prop"), typeof o.prop, d.get === undefined, d.set === undefined, d.enumerable, d.configurable].join(":");',
		empty_dom(), strict_policy())
	assert result.ok
	assert result.value.display() == 'true:undefined:true:true:false:false'
}
