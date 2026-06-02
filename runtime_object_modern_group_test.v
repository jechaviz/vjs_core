module veloscript_core

fn test_runtime_object_entries_from_entries_skip_non_enumerable_and_symbols() {
	result := run('var s = Symbol("s"); var o = {}; o.visible = 1; Object.defineProperty(o, "hidden", {value: 2}); o[s] = 3; var entries = Object.entries(o); var copy = Object.fromEntries(entries); entries.length + ":" + entries[0][0] + ":" + entries[0][1] + ":" + copy.visible + ":" + copy.hidden + ":" + copy[s];',
		empty_dom(), strict_policy())
	assert result.ok
	assert result.value.display() == '1:visible:1:1:undefined:undefined'
}

fn test_runtime_object_from_entries_uses_to_property_key() {
	source := 'var calls = []; var s = Symbol("s"); var key = { toString: function(){ calls.push("key"); return "name"; } }; var pair = {0: key, 1: 3}; var obj = Object.fromEntries([[s, 2], pair, ["b", 4]]); var symbols = Object.getOwnPropertySymbols(obj); obj[s] + ":" + obj.name + ":" + Object.keys(obj).join("-") + ":" + (symbols[0] === s) + ":" + calls.join(",");'
	result := run(source, empty_dom(), strict_policy())
	assert result.ok
	assert result.value.display() == '2:3:name-b:true:key'
}

fn test_runtime_object_from_entries_uses_undefined_for_missing_pair_values() {
	result := run('var obj = Object.fromEntries([["a"]]); Object.prototype.hasOwnProperty.call(obj, "a") + ":" + obj.a;',
		empty_dom(), strict_policy())
	assert result.ok
	assert result.value.display() == 'true:undefined'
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

fn test_runtime_object_group_by_uses_to_property_key() {
	source := 'var calls = []; var s = Symbol("s"); var grouped = Object.groupBy(["a", "b", "c"], function(value, index) { if (index === 0) return s; return { toString: function(){ calls.push(value); return value === "b" ? "name" : "tail"; } }; }); var symbols = Object.getOwnPropertySymbols(grouped); (Object.getPrototypeOf(grouped) === null) + ":" + grouped[s].join("") + ":" + grouped.name.join("") + ":" + grouped.tail.join("") + ":" + Object.keys(grouped).join("-") + ":" + (symbols[0] === s) + ":" + calls.join(",");'
	result := run(source, empty_dom(), strict_policy())
	assert result.ok
	assert result.value.display() == 'true:a:b:c:name-tail:true:b,c'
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
