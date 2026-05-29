module veloscript_core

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

fn test_runtime_set_union_returns_distinct_set_identity() {
	result := run('var s = new Set([1, 2]); var c = s.union(s); (c === s) + ":" + (c instanceof Set) + ":" + Array.from(c).join("-");',
		empty_dom(), strict_policy())
	assert result.ok
	assert result.value.display() == 'false:true:1-2'
}

fn test_runtime_set_composition_accepts_class_generator_keys() {
	result := run('class C { get size() { return 2; } has(value) { return value > 0; } * keys() { yield 2; yield 3; } } var c = new C(); Array.from(new Set([1]).union(c)).join("-") + ":" + typeof c.has + ":" + typeof c.keys;',
		empty_dom(), strict_policy())
	assert result.ok
	assert result.value.display() == '1-2-3:function:function'
}

fn test_runtime_set_composition_consumes_iterator_objects() {
	result := run('var other = { size: 2, has(value) { return true; }, keys() { var i = 0; return { next() { i++; return i < 3 ? { value: i, done: false } : { value: undefined, done: true }; } }; } }; Array.from(new Set([0]).union(other)).join("-");',
		empty_dom(), strict_policy())
	assert result.ok
	assert result.value.display() == '0-1-2'
}
