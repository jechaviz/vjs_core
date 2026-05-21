module veloscript_core

fn test_runtime_set_add_has_size_and_delete() {
	result := run('var s = new Set(); s.add(1); s.add(1); s.add(2); var removed = s.delete(1); removed + ":" + s.has(1) + ":" + s.has(2) + ":" + s.size;',
		empty_dom(), strict_policy())
	assert result.ok
	assert result.value.display() == 'true:false:true:1'
}

fn test_runtime_set_constructor_and_iteration() {
	result := run('var s = new Set([1, 1, 2]); Array.from(s).join("-") + ":" + s.size;',
		empty_dom(), strict_policy())
	assert result.ok
	assert result.value.display() == '1-2:2'
}

fn test_runtime_map_set_get_has_size_and_delete() {
	result := run('var m = new Map(); m.set("a", 1); m.set("a", 2); m.set("b", 3); var gone = m.delete("b"); m.get("a") + ":" + m.has("b") + ":" + gone + ":" + m.size;',
		empty_dom(), strict_policy())
	assert result.ok
	assert result.value.display() == '2:false:true:1'
}

fn test_runtime_map_constructor_pairs_and_object_entries() {
	result := run('var pairs = new Map([["a", 1], ["a", 2]]); var entries = new Map(Object.entries({b: 3, c: 4})); pairs.get("a") + ":" + entries.get("b") + ":" + entries.size;',
		empty_dom(), strict_policy())
	assert result.ok
	assert result.value.display() == '2:3:2'
}

fn test_runtime_map_iteration_returns_pairs() {
	result := run('var m = new Map([["a", 1], ["b", 2]]); Array.from(m).map(pair => pair[0] + pair[1]).join("-");',
		empty_dom(), strict_policy())
	assert result.ok
	assert result.value.display() == 'a1-b2'
}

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

fn test_runtime_map_group_by_requires_callable_callback() {
	result := run('Map.groupBy([1], null);', empty_dom(), strict_policy())
	assert !result.ok
	assert result.error.contains('callback')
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

fn test_runtime_collection_for_each_callback_order() {
	result := run('var setOut = ""; new Set([1, 2]).forEach((value, key) => { setOut += value + key; }); var mapOut = ""; new Map([["a", 1], ["b", 2]]).forEach((value, key) => { mapOut += key + value; }); setOut + ":" + mapOut;',
		empty_dom(), strict_policy())
	assert result.ok
	assert result.value.display() == '24:a1b2'
}

fn test_runtime_collection_clear_mutates_receiver() {
	result := run('var s = new Set([1, 2]); var m = new Map([["a", 1]]); var setReturn = s.clear(); var mapReturn = m.clear(); s.size + ":" + m.size + ":" + setReturn + ":" + mapReturn;',
		empty_dom(), strict_policy())
	assert result.ok
	assert result.value.display() == '0:0:undefined:undefined'
}

fn test_runtime_set_union_and_intersection_composition() {
	result := run('var a = new Set([1, 2]); var b = new Set([2, 3]); Array.from(a.union(b)).join("-") + ":" + Array.from(a.intersection(b)).join("-") + ":" + Array.from(a).join("-");',
		empty_dom(), strict_policy())
	assert result.ok
	assert result.value.display() == '1-2-3:2:1-2'
}

fn test_runtime_set_difference_and_symmetric_difference_composition() {
	result := run('var a = new Set([1, 2, 3]); var b = new Set([2, 4]); Array.from(a.difference(b)).join("-") + ":" + Array.from(a.symmetricDifference(b)).join("-");',
		empty_dom(), strict_policy())
	assert result.ok
	assert result.value.display() == '1-3:1-3-4'
}

fn test_runtime_set_composition_predicates() {
	result := run('var a = new Set([1, 2]); var b = new Set([1, 2, 3]); var c = new Set([4]); a.isSubsetOf(b) + ":" + b.isSupersetOf(a) + ":" + a.isDisjointFrom(c) + ":" + a.isDisjointFrom(b);',
		empty_dom(), strict_policy())
	assert result.ok
	assert result.value.display() == 'true:true:true:false'
}

fn test_runtime_weakmap_seed_set_get_has_delete() {
	result := run('var key = {}; var wm = new WeakMap(); wm.set(key, 3); wm.get(key) + ":" + wm.has(key) + ":" + wm.delete(key) + ":" + wm.has(key) + ":" + wm.size;',
		empty_dom(), strict_policy())
	assert result.ok
	assert result.value.display() == '3:true:true:false:undefined'
}

fn test_runtime_weakset_seed_add_has_delete() {
	result := run('var key = {}; var ws = new WeakSet(); ws.add(key); ws.has(key) + ":" + ws.delete(key) + ":" + ws.has(key) + ":" + ws.size;',
		empty_dom(), strict_policy())
	assert result.ok
	assert result.value.display() == 'true:true:false:undefined'
}

fn test_runtime_weak_collections_reject_primitive_keys() {
	result := run('new WeakMap().set("x", 1);', empty_dom(), strict_policy())
	assert !result.ok
	assert result.error.contains('key must be an object')
}

fn test_runtime_weak_collections_reject_primitive_constructor_keys() {
	result := run('new WeakMap([["x", 1]]);', empty_dom(), strict_policy())
	assert !result.ok
	assert result.error.contains('WeakMap key must be an object')
}

fn test_runtime_weak_collections_are_not_iterable() {
	result := run('var ws = new WeakSet(); typeof ws[Symbol.iterator];', empty_dom(),
		strict_policy())
	assert result.ok
	assert result.value.display() == 'undefined'
}

fn test_runtime_weak_collections_reject_strong_collection_methods() {
	result := run('new WeakSet().clear();', empty_dom(), strict_policy())
	assert !result.ok
	assert result.error.contains('unsupported WeakSet.prototype.clear')
}
