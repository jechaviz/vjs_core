module veloscript_core

fn test_runtime_object_is_same_value() {
	result := run('Object.is(NaN, NaN) + ":" + Object.is(0, -0) + ":" + Object.is("x", "x") + ":" + Object.is(1, "1");',
		empty_dom(), strict_policy())
	assert result.ok
	assert result.value.display() == 'true:false:true:false'
}

fn test_runtime_object_literal_getter_and_setter_accessors() {
	source := 'var seen = 0; var obj = { get value() { return 4; }, set value(v) { seen = v; } }; var before = obj.value; obj.value = 9; var desc = Object.getOwnPropertyDescriptor(obj, "value"); before + ":" + seen + ":" + typeof desc.get + ":" + typeof desc.set + ":" + desc.enumerable;'
	result := run(source, empty_dom(), strict_policy())
	assert result.ok
	assert result.value.display() == '4:9:function:function:false'
}

fn test_runtime_object_literal_computed_getter_and_setter_accessors() {
	source := 'var seen = 0; var key = Symbol.species; var obj = { get [key]() { return 7; }, set [key](v) { seen = v; } }; var before = obj[key]; obj[key] = 11; var desc = Object.getOwnPropertyDescriptor(obj, key); before + ":" + seen + ":" + typeof desc.get + ":" + typeof desc.set + ":" + desc.enumerable;'
	result := run(source, empty_dom(), strict_policy())
	assert result.ok
	assert result.value.display() == '7:11:function:function:false'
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

fn test_runtime_object_entries_from_entries_skip_non_enumerable_and_symbols() {
	result := run('var s = Symbol("s"); var o = {}; o.visible = 1; Object.defineProperty(o, "hidden", {value: 2}); o[s] = 3; var entries = Object.entries(o); var copy = Object.fromEntries(entries); entries.length + ":" + entries[0][0] + ":" + entries[0][1] + ":" + copy.visible + ":" + copy.hidden + ":" + copy[s];',
		empty_dom(), strict_policy())
	assert result.ok
	assert result.value.display() == '1:visible:1:1:undefined:undefined'
}

fn test_runtime_object_keys_values_entries_coerce_primitives_seed() {
	result := run('Object.keys(42).length + ":" + Object.values(true).length + ":" + Object.entries(false).length + ":" + Object.keys(BigInt(1)).length + ":" + Object.keys(Symbol("x")).length;',
		empty_dom(), strict_policy())
	assert result.ok
	assert result.value.display() == '0:0:0:0:0'
}

fn test_runtime_object_group_by_groups_iterables_with_callback_index() {
	result := run('var byParity = Object.groupBy([1, 2, 3, 4], function (value, index) { return value % 2 ? "odd" : "even"; }); var byChar = Object.groupBy("aba", ch => ch); var byIndex = Object.groupBy(["x", "y"], function (value, index) { return index; }); var groupBy = Object.groupBy; var byLength = groupBy(["a", "bb"], value => value.length); byParity.odd.join("-") + ":" + byParity.even.join("-") + ":" + byChar.a.join("") + ":" + byChar.b.join("") + ":" + byIndex[0][0] + byIndex[1][0] + ":" + byLength[1].join("-") + ":" + byLength[2].join("-") + ":" + typeof Object.groupBy;',
		empty_dom(), strict_policy())
	assert result.ok
	assert result.value.display() == '1-3:2-4:aa:b:xy:a:bb:function'
}

fn test_runtime_object_group_by_requires_callable_callback() {
	result := run('Object.groupBy([1], null);', empty_dom(), strict_policy())
	assert !result.ok
	assert result.error.contains('callback')
}

fn test_runtime_object_modern_static_methods_are_readable() {
	result := run('typeof Object.is + ":" + typeof Object.fromEntries + ":" + Object.keys(Object).length + ":" + Object.getOwnPropertyNames(Object).includes("groupBy");',
		empty_dom(), strict_policy())
	assert result.ok
	assert result.value.display() == 'function:function:0:true'
}

fn test_runtime_object_computed_string_property_name() {
	result := run('var key = "name"; var o = {[key]: "velo"}; o.name;', empty_dom(),
		strict_policy())
	assert result.ok
	assert result.value.display() == 'velo'
}

fn test_runtime_object_computed_number_property_name() {
	result := run('var o = {[1 + 1]: "two"}; o[2];', empty_dom(), strict_policy())
	assert result.ok
	assert result.value.display() == 'two'
}

fn test_runtime_object_computed_symbol_property_name() {
	result := run('var key = Symbol("k"); var o = {[key]: 5}; o[key] + ":" + Object.keys(o).length + ":" + Object.getOwnPropertySymbols(o).length;',
		empty_dom(), strict_policy())
	assert result.ok
	assert result.value.display() == '5:0:1'
}
