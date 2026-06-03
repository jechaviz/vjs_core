module veloscript_core

fn test_runtime_object_is_same_value() {
	result := run('Object.is(NaN, NaN) + ":" + Object.is(0, -0) + ":" + Object.is("x", "x") + ":" + Object.is(1, "1");',
		empty_dom(), strict_policy())
	assert result.ok
	assert result.value.display() == 'true:false:true:false'
}

fn test_runtime_object_is_uses_identity_for_objects_arrays_and_functions() {
	source := 'var o = {}; var a = []; var f = function(){}; [Object.is({}, {}), Object.is(o, o), Object.is([], []), Object.is(a, a), Object.is(function(){}, function(){}), Object.is(f, f)].join(":");'
	result := run(source, empty_dom(), strict_policy())
	assert result.ok
	assert result.value.display() == 'false:true:false:true:false:true'
}

fn test_runtime_object_literal_getter_and_setter_accessors() {
	source := 'var seen = 0; var obj = { get value() { return 4; }, set value(v) { seen = v; } }; var before = obj.value; obj.value = 9; var desc = Object.getOwnPropertyDescriptor(obj, "value"); before + ":" + seen + ":" + typeof desc.get + ":" + typeof desc.set + ":" + desc.enumerable;'
	result := run(source, empty_dom(), strict_policy())
	assert result.ok
	assert result.value.display() == '4:9:function:function:true'
}

fn test_runtime_object_literal_computed_getter_and_setter_accessors() {
	source := 'var seen = 0; var key = Symbol.species; var obj = { get [key]() { return 7; }, set [key](v) { seen = v; } }; var before = obj[key]; obj[key] = 11; var desc = Object.getOwnPropertyDescriptor(obj, key); before + ":" + seen + ":" + typeof desc.get + ":" + typeof desc.set + ":" + desc.enumerable;'
	result := run(source, empty_dom(), strict_policy())
	assert result.ok
	assert result.value.display() == '7:11:function:function:true'
}

fn test_runtime_object_literal_numeric_property_names() {
	source := 'var obj = {0: "zero", 1.0() { return 3; }, get 2() { return 4; }}; obj[0] + ":" + obj[1]() + ":" + obj[2];'
	result := run(source, empty_dom(), strict_policy())
	assert result.ok
	assert result.value.display() == 'zero:3:4'
}

fn test_runtime_object_from_entries_arrays_and_maps() {
	result := run('var a = Object.fromEntries([["x", 1], ["y", 2]]); var m = new Map([["a", 3], ["b", 4]]); var b = Object.fromEntries(m); a.x + ":" + a.y + ":" + b.a + ":" + b.b;',
		empty_dom(), strict_policy())
	assert result.ok
	assert result.value.display() == '1:2:3:4'
}

fn test_runtime_object_alias_member_assignment_is_live() {
	source := 'var left = { value: 1 }; var right = left; right.value = 7; left.value + ":" + right.value;'
	result := run(source, empty_dom(), strict_policy())
	assert result.ok, result.report()
	assert result.value.display() == '7:7'
}
