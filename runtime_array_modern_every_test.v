module veloscript_core

fn test_runtime_array_every_call_visits_inherited_accessor() {
	source := 'function callbackfn(val, idx, obj) { if (idx === 1) { return val !== 11; } return true; } var proto = {}; Object.defineProperty(proto, "1", { get: function() { return 11; }, configurable: true }); var Con = function() {}; Con.prototype = proto; var child = new Con(); child.length = 20; Array.prototype.every.call(child, callbackfn);'
	result := run(source, empty_dom(), strict_policy())
	assert result.ok
	assert result.value.display() == 'false'
}

fn test_runtime_array_every_inherited_from_array_prototype_uses_child_length() {
	source := 'foo.prototype = new Array(1, 2, 3); function foo() {} var f = new foo(); f.length = "0"; function cb() {} f.every(cb);'
	result := run(source, empty_dom(), strict_policy())
	assert result.ok
	assert result.value.display() == 'true'
}

fn test_runtime_array_every_visits_date_regexp_and_string_objects() {
	source := 'function dateCb(v, i, obj) { return !(obj instanceof Date); } function reCb(v, i, obj) { return !(obj instanceof RegExp); } function stringCb(v, i, obj) { return !(obj instanceof String); } var d = new Date(0); d.length = 1; d[0] = 1; var r = new RegExp(); r.length = 1; r[0] = 1; var s = new String("hello"); [Array.prototype.every.call(d, dateCb), Array.prototype.every.call(r, reCb), Array.prototype.every.call(s, stringCb)].join(":");'
	result := run(source, empty_dom(), strict_policy())
	assert result.ok, result.error
	assert result.value.display() == 'false:false:false'
}

fn test_runtime_array_fill_call_near_max_safe_integer_object() {
	source := 'var value = {}; var startIndex = Number.MAX_SAFE_INTEGER - 3; var arrayLike = { length: Number.MAX_SAFE_INTEGER }; Array.prototype.fill.call(arrayLike, value, startIndex, startIndex + 3); (arrayLike[startIndex] === value) + ":" + (arrayLike[startIndex + 1] === value) + ":" + (arrayLike[startIndex + 2] === value);'
	result := run(source, empty_dom(), strict_policy())
	assert result.ok
	assert result.value.display() == 'true:true:true'
}

fn test_runtime_array_filter_call_accepts_json_array_like() {
	source := 'function callbackfn(val, idx, obj) { return "[object JSON]" === Object.prototype.toString.call(JSON); } JSON.length = 1; JSON[0] = 1; var newArr = Array.prototype.filter.call(JSON, callbackfn); newArr[0];'
	result := run(source, empty_dom(), strict_policy())
	assert result.ok
	assert result.value.display() == '1'
}

fn test_runtime_array_filter_reads_length_before_callback_validation() {
	source := 'var obj = {}; var lengthAccessed = false; var loopAccessed = false; Object.defineProperty(obj, "length", { get: function() { lengthAccessed = true; return 20; }, configurable: true }); Object.defineProperty(obj, "0", { get: function() { loopAccessed = true; return 10; }, configurable: true }); var name = ""; try { Array.prototype.filter.call(obj); } catch (e) { name = e.name; } name + ":" + lengthAccessed + ":" + loopAccessed;'
	result := run(source, empty_dom(), strict_policy())
	assert result.ok
	assert result.value.display() == 'TypeError:true:false'
}

fn test_runtime_array_find_preserves_abrupt_length_before_callback_check() {
	source := 'var obj = {}; Object.defineProperty(obj, "length", { get: function() { throw new RangeError("boom"); }, configurable: true }); var caught = ""; try { Array.prototype.find.call(obj); } catch (e) { caught = e.name; } caught;'
	result := run(source, empty_dom(), strict_policy())
	assert result.ok, result.error
	assert result.value.display() == 'RangeError'
}

fn test_runtime_array_find_rejects_nullish_receiver_before_iteration() {
	source := 'var count = 0; for (var value of [undefined, null]) { try { Array.prototype.find.call(value, function() {}); } catch (e) { if (e.name === "TypeError") count++; } } count;'
	result := run(source, empty_dom(), strict_policy())
	assert result.ok, result.error
	assert result.value.display() == '2'
}

fn test_runtime_array_find_last_passes_max_safe_index_without_truncation() {
	source := 'var seen = []; var obj = { length: Number.MAX_VALUE }; Array.prototype.findLast.call(obj, function(value, index) { seen.push(index); return true; }); seen[0];'
	result := run(source, empty_dom(), strict_policy())
	assert result.ok, result.error
	assert result.value.display() == '9007199254740990'
}

fn test_runtime_array_filter_proxy_array_uses_species_constructor() {
	source := 'var array = []; var proxy = new Proxy(new Proxy(array, {}), {}); var Ctor = function() {}; array.constructor = function() {}; array.constructor[Symbol.species] = Ctor; var result = Array.prototype.filter.call(proxy, function() {}); Object.getPrototypeOf(result) === Ctor.prototype;'
	result := run(source, empty_dom(), strict_policy())
	assert result.ok
	assert result.value.display() == 'true'
}

fn test_runtime_array_find_index_call_accepts_typed_array_like_receiver() {
	source := 'var sample = new Uint8Array([0, 2, 4]); var seen = []; var result = Array.prototype.findIndex.call(sample, function(value, index, array) { seen.push(value + ":" + index + ":" + (array === sample)); return value === 4; }); result + "|" + seen.join(",");'
	result := run(source, empty_dom(), strict_policy())
	assert result.ok
	assert result.value.display() == '2|0:0:true,2:1:true,4:2:true'
}

fn test_runtime_array_find_observes_live_mutated_indices() {
	source := 'var arr = ["Shoes", "Car", "Bike"]; var seen = []; arr.find(function(value) { if (seen.length === 0) arr.splice(1, 1); seen.push(String(value)); }); seen.join("|");'
	result := run(source, empty_dom(), strict_policy())
	assert result.ok, result.error
	assert result.value.display() == 'Shoes|Bike|undefined'
}

fn test_runtime_array_find_index_tracks_resized_typed_array_buffer() {
	source := 'var TA = Uint8Array; var buffer = new ArrayBuffer(3, {maxByteLength: 4}); var sample = new TA(buffer); var seen = []; var result = Array.prototype.findIndex.call(sample, function(value, index) { if (index === 0) buffer.resize(2); seen.push(String(value)); return false; }); result + "|" + seen.join(",") + "|" + sample.length;'
	result := run(source, empty_dom(), strict_policy())
	assert result.ok
	assert result.value.display() == '-1|0,0,undefined|2'
}

fn test_runtime_array_some_uses_live_length_getter_receiver() {
	source := 'var obj = {}; Object.defineProperty(obj, "length", { get: function() { obj[2] = "length"; return 3; }, configurable: true }); Array.prototype.some.call(obj, function(value, index) { return index === 2 && value === "length"; });'
	result := run(source, empty_dom(), strict_policy())
	assert result.ok, result.report()
	assert result.value.display() == 'true'
}

fn test_runtime_array_some_sparse_large_length_visits_existing_indices() {
	source := 'var obj = {0: 12, length: "Infinity"}; Array.prototype.some.call(obj, function(value) { return value > 10; });'
	result := run(source, empty_dom(), strict_policy())
	assert result.ok, result.report()
	assert result.value.display() == 'true'
}

fn test_runtime_array_some_callback_receiver_object_mutation_is_live() {
	source := 'var obj = {0: 9, 1: 8, length: 2}; Array.prototype.some.call(obj, function(value, index, receiver) { if (index === 0) receiver[index + 1] = 11; return value > 10; });'
	result := run(source, empty_dom(), strict_policy())
	assert result.ok, result.report()
	assert result.value.display() == 'true'
}

fn test_runtime_array_callback_receiver_array_mutation_is_live() {
	source := 'var array = [9, 8]; Array.prototype.some.call(array, function(value, index, receiver) { if (index === 0) receiver[index + 1] = 11; return value > 10; });'
	result := run(source, empty_dom(), strict_policy())
	assert result.ok, result.report()
	assert result.value.display() == 'true'
}
