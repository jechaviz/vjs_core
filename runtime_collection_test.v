module veloscript_core

fn test_runtime_set_add_has_size_and_delete() {
	result := run('var s = new Set(); s.add(1); s.add(1); s.add(2); var removed = s.delete(1); removed + ":" + s.has(1) + ":" + s.has(2) + ":" + s.size;',
		empty_dom(), strict_policy())
	assert result.ok
	assert result.value.display() == 'true:false:true:1'
}

fn test_runtime_collection_identity_and_alias_mutation() {
	source := 'var s = new Set(); var sAlias = s; var sOther = new Set(); s.add(1); var m = new Map(); var mAlias = m; var mOther = new Map(); m.set("x", 2); var ws = new WeakSet(); var key = {}; var wsAlias = ws; var wsOther = new WeakSet(); ws.add(key); var wm = new WeakMap(); var wmAlias = wm; var wmOther = new WeakMap(); wm.set(key, 3); [s === sAlias, s === sOther, Object.is(s, sAlias), sAlias.has(1), m === mAlias, m === mOther, mAlias.get("x"), ws === wsAlias, ws === wsOther, wsAlias.has(key), wm === wmAlias, wm === wmOther, wmAlias.get(key)].join(":");'
	result := run(source, empty_dom(), strict_policy())
	assert result.ok, result.error
	assert result.value.display() == 'true:false:true:true:true:false:2:true:false:true:true:false:3'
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

fn test_runtime_collection_constructors_consume_custom_iterables() {
	source := 'var setIterable = { [Symbol.iterator]: function(){ var i = 0; return { next: function(){ i++; return i > 3 ? {done: true} : {done: false, value: i % 2}; } }; } }; var mapIterable = { [Symbol.iterator]: function(){ var i = 0; return { next: function(){ i++; return i > 2 ? {done: true} : {done: false, value: ["k" + i, i]}; } }; } }; var s = new Set(setIterable); var m = new Map(mapIterable); Array.from(s).join("-") + ":" + m.get("k1") + ":" + m.get("k2") + ":" + m.size;'
	result := run(source, empty_dom(), strict_policy())
	assert result.ok
	assert result.value.display() == '1-0:1:2:2'
}

fn test_runtime_collection_constructors_work_when_stored_in_variables() {
	source := 'var SetCtor = Set; var MapCtor = Map; var s = new SetCtor([1, 1, 2]); var m = new MapCtor([["a", 7]]); var caught = ""; try { Set(); } catch (err) { caught = err.name; } Array.from(s).join("-") + ":" + m.get("a") + ":" + caught;'
	result := run(source, empty_dom(), strict_policy())
	assert result.ok
	assert result.value.display() == '1-2:7:TypeError'
}

fn test_runtime_map_constructor_reads_array_like_entry_pairs() {
	source := 'var pair = {0: "a", 1: 7}; var missing = ["b"]; var m = new Map([pair, missing]); m.get("a") + ":" + m.has("b") + ":" + m.get("b") + ":" + m.size;'
	result := run(source, empty_dom(), strict_policy())
	assert result.ok
	assert result.value.display() == '7:true:undefined:2'
}

fn test_runtime_map_constructor_uses_dynamic_set_adder() {
	source := 'var mapSet = Map.prototype.set; var calls = []; Map.prototype.set = function(k, v) { calls.push(k + ":" + v + ":" + (this instanceof Map)); mapSet.call(this, k, v); }; var map = new Map([["foo", 1], ["bar", 2]]); calls.join("|") + ":" + map.get("foo") + ":" + map.size;'
	result := run(source, empty_dom(), strict_policy())
	assert result.ok
	assert result.value.display() == 'foo:1:true|bar:2:true:1:2'
}

fn test_runtime_map_constructor_iterator_errors_are_type_errors() {
	source := 'var out = []; try { new Map({[Symbol.iterator]: undefined}); } catch (e) { out.push(e.name); } try { new Map([1]); } catch (e) { out.push(e.name); } out.join(":");'
	result := run(source, empty_dom(), strict_policy())
	assert result.ok
	assert result.value.display() == 'TypeError:TypeError'
}

fn test_runtime_map_constructor_closes_iterator_on_entry_accessor_throw() {
	source := 'function Test262Error() {} var count = 0; var item = ["a", 1]; Object.defineProperty(item, "0", { get: function() { throw new Test262Error(); } }); var iterable = { [Symbol.iterator]: function() { return { next: function() { return { value: item, done: false }; }, return: function() { count++; return {}; } }; } }; var caught = false; try { new Map(iterable); } catch (e) { caught = e.constructor === Test262Error; } caught + ":" + count;'
	result := run(source, empty_dom(), strict_policy())
	assert result.ok
	assert result.value.display() == 'true:1'
}

fn test_runtime_weak_map_constructor_reads_array_like_entry_pairs() {
	source := 'var key = {}; var pair = {0: key, 1: 9}; var wm = new WeakMap([pair]); wm.get(key);'
	result := run(source, empty_dom(), strict_policy())
	assert result.ok
	assert result.value.display() == '9'
}

fn test_runtime_map_iteration_returns_pairs() {
	result := run('var m = new Map([["a", 1], ["b", 2]]); Array.from(m).map(pair => pair[0] + pair[1]).join("-");',
		empty_dom(), strict_policy())
	assert result.ok
	assert result.value.display() == 'a1-b2'
}
