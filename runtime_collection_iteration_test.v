module veloscript_core

fn test_runtime_map_keys_values_and_entries() {
	result := run('var m = new Map([["a", 1], ["b", 2]]); Array.from(m.keys()).join("-") + ":" + Array.from(m.values()).join("-") + ":" + Array.from(m.entries()).map(pair => pair[0] + pair[1]).join("-");',
		empty_dom(), strict_policy())
	assert result.ok
	assert result.value.display() == 'a-b:1-2:a1-b2'
}

fn test_runtime_map_group_by_groups_iterables_by_callback_key() {
	result := run('var byParity = Map.groupBy([1, 2, 3, 4], value => value % 2); var byIndex = Map.groupBy(["x", "y"], function (value, index) { return index; }); var groupBy = Map.groupBy; var detached = groupBy(["a", "bb"], value => value.length); byParity.get(1).join("-") + ":" + byParity.get(0).join("-") + ":" + byIndex.get(0)[0] + byIndex.get(1)[0] + ":" + detached.get(1).join("-") + ":" + detached.get(2).join("-") + ":" + typeof Map.groupBy + ":" + Object.getOwnPropertyNames(Map).includes("groupBy");',
		empty_dom(), strict_policy())
	assert result.ok
	assert result.value.display() == '1-3:2-4:xy:a:bb:function:true'
}

fn test_runtime_map_group_by_consumes_custom_iterables() {
	source := 'var iterable = { [Symbol.iterator]: function(){ var i = 0; return { next: function(){ i++; return i > 3 ? {done: true} : {done: false, value: i}; } }; } }; var calls = []; var grouped = Map.groupBy(iterable, function(value, index){ calls.push(index); return value % 2; }); grouped.get(1).join("-") + ":" + grouped.get(0).join("-") + ":" + calls.join(",");'
	result := run(source, empty_dom(), strict_policy())
	assert result.ok
	assert result.value.display() == '1-3:2:0,1,2'
}

fn test_runtime_map_group_by_iterates_strings_by_code_point() {
	result := run('var text = String.fromCodePoint(0x61, 0x1f608, 0x62); var grouped = Map.groupBy(text, function(ch) { return ch.length; }); grouped.get(1).join("") + ":" + grouped.get(2)[0].length + ":" + grouped.get(2)[0].codePointAt(0);',
		empty_dom(), strict_policy())
	assert result.ok
	assert result.value.display() == 'ab:2:128520'
}

fn test_runtime_map_group_by_requires_callable_callback() {
	result := run('var caught = false; try { Map.groupBy([1], null); } catch (e) { caught = e.constructor === TypeError; } caught;',
		empty_dom(), strict_policy())
	assert result.ok
	assert result.value.display() == 'true'
}

fn test_runtime_collections_canonicalize_negative_zero_keys() {
	result := run('var s = new Set([-0]); var m = new Map([[-0, "z"]]); s.add(-0); m.set(-0, "q"); Object.is(Array.from(s)[0], 0) + ":" + Object.is(Array.from(m.keys())[0], 0) + ":" + s.has(0) + ":" + m.has(-0) + ":" + m.get(0) + ":" + s.size + ":" + m.size;',
		empty_dom(), strict_policy())
	assert result.ok
	assert result.value.display() == 'true:true:true:true:q:1:1'
}

fn test_runtime_set_keys_values_and_entries() {
	result := run('var s = new Set(["a", "b"]); Array.from(s.keys()).join("-") + ":" + Array.from(s.values()).join("-") + ":" + Array.from(s.entries()).map(pair => pair[0] + pair[1]).join("-");',
		empty_dom(), strict_policy())
	assert result.ok
	assert result.value.display() == 'a-b:a-b:aa-bb'
}
