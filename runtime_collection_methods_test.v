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

fn test_runtime_map_constructor_is_inherited_from_prototype() {
	result := run('[Map.prototype.constructor === Map, (new Map()).constructor === Map].join(":");',
		empty_dom(), strict_policy())
	assert result.ok
	assert result.value.display() == 'true:true'
}

fn test_runtime_collection_prototype_lazy_surface_is_reflective() {
	result := run('var md = Object.getOwnPropertyDescriptor(Map.prototype, "constructor"); var sd = Object.getOwnPropertyDescriptor(Set.prototype, "size"); var names = Object.getOwnPropertyNames(Set.prototype); [Map.prototype.constructor.prototype === Map.prototype, Map.prototype.constructor.groupBy === Map.groupBy, md.writable, md.configurable, sd.get.name, sd.set === undefined, sd.configurable, names.indexOf("size") >= 0, "size" in Set.prototype].join(":");',
		empty_dom(), strict_policy())
	assert result.ok
	assert result.value.display() == 'true:true:true:true:get size:true:true:true:true'
}

fn test_runtime_collection_prototypes_inherit_from_object_prototype() {
	result := run('Object.getPrototypeOf(Map.prototype) === Object.prototype && Object.getPrototypeOf(Set.prototype) === Object.prototype;',
		empty_dom(), strict_policy())
	assert result.ok
	assert result.value.display() == 'true'
}

fn test_runtime_map_for_each_visits_deleted_then_readded_key() {
	result := run('var map = new Map([["foo", 0], ["bar", 1]]); var count = 0; var out = []; map.forEach(function(value, key) { if (count === 0) { map.delete("foo"); map.set("foo", "baz"); } out.push(key + "=" + value); count++; }); count + ":" + out.join(",") + ":" + map.size;',
		empty_dom(), strict_policy())
	assert result.ok
	assert result.value.display() == '3:foo=0,bar=1,foo=baz:2'
}

fn test_runtime_map_get_or_insert_computed_throw_preserves_receiver() {
	result := run('var map = new Map([[0, "zero"]]); var caught = ""; try { map.getOrInsertComputed(1, function() { throw new TypeError("boom"); }); } catch (e) { caught = e.name; } caught + ":" + map.get(0) + ":" + map.has(1);',
		empty_dom(), strict_policy())
	assert result.ok
	assert result.value.display() == 'TypeError:zero:false'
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
	result := run('var s = new Set([1, 2]); var c = s.union(s); var alias = c; var other = s.union(s); (c === s) + ":" + (alias === c) + ":" + (other === c) + ":" + (c instanceof Set) + ":" + Array.from(c).join("-");',
		empty_dom(), strict_policy())
	assert result.ok
	assert result.value.display() == 'false:true:false:true:1-2'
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
