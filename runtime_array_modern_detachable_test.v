module veloscript_core

fn test_runtime_array_reduce_prototype_methods_are_detachable() {
	source := 'var p = Array.prototype; var obj = {0: "a", 2: "c", length: 3}; var left = p.reduce.call(obj, (out, value, index, self) => out + value + index + (self === obj), ""); var right = p.reduceRight.call(obj, (out, value, index) => out + value + index, ""); var seeded = p.reduce.call([], (out, value) => value, "seed"); typeof p.reduce + ":" + typeof p.reduceRight + ":" + left + ":" + right + ":" + seeded;'
	result := run(source, empty_dom(), strict_policy())
	assert result.ok
	assert result.value.display() == 'function:function:a0truec2true:c2a0:seed'
}

fn test_runtime_array_copying_prototype_methods_are_detachable() {
	source := 'var p = Array.prototype; var obj = {0: "a", 1: ["b", ["c"]], 2: "d", length: 3}; var sliced = p.slice.call(obj, -2, 3); var flat1 = p.flat.call(obj); var flat2 = p.flat.call(obj, 2); typeof p.slice + ":" + typeof p.flat + ":" + sliced[0][0] + sliced[1] + ":" + flat1.join("-") + ":" + Array.isArray(flat1[2]) + ":" + flat2.join("-");'
	result := run(source, empty_dom(), strict_policy())
	assert result.ok
	assert result.value.display() == 'function:function:bd:a-b-c-d:true:a-b-c-d'
}

fn test_runtime_array_flat_map_prototype_method_is_detachable() {
	source := 'var p = Array.prototype; var obj = {0: 1, 2: 3, length: 3}; var ctx = {base: 10}; var out = p.flatMap.call(obj, function (value, index, self) { return [this.base + value, index + (self === obj ? 100 : 0)]; }, ctx); typeof p.flatMap + ":" + out.join("-");'
	result := run(source, empty_dom(), strict_policy())
	assert result.ok
	assert result.value.display() == 'function:11-100-13-102'
}

fn test_runtime_array_string_and_iterator_prototype_methods_are_detachable() {
	source := 'var p = Array.prototype; var obj = {0: 1, 1: null, 2: undefined, 3: {toLocaleString: function () { return "L"; }}, length: 4}; var iter = p[Symbol.iterator].call(["x", "y"]); iter.next(); typeof p.toString + ":" + typeof p.toLocaleString + ":" + typeof p[Symbol.iterator] + ":" + p.toString.call(obj) + ":" + p.toLocaleString.call(obj) + ":" + iter.next().value;'
	result := run(source, empty_dom(), strict_policy())
	assert result.ok
	assert result.value.display() == 'function:function:function:1,,,[object Object]:1,,,L:y'
}

fn test_runtime_array_copy_within_nullish_receiver_throws_type_error() {
	source := 'var out = ""; try { Array.prototype.copyWithin.call(undefined, 0, 0); } catch (e) { out = e.name; } out;'
	result := run(source, empty_dom(), strict_policy())
	assert result.ok
	assert result.value.display() == 'TypeError'
}

fn test_runtime_array_every_call_accepts_json_array_like() {
	source := 'function callbackfn(val, idx, obj) { return ("[object JSON]" !== Object.prototype.toString.call(obj)); } JSON.length = 1; JSON[0] = 1; Array.prototype.every.call(JSON, callbackfn);'
	result := run(source, empty_dom(), strict_policy())
	assert result.ok
	assert result.value.display() == 'false'
}

fn test_runtime_array_every_call_accepts_date_array_like() {
	source := 'var obj = new Date(0); obj.length = 1; obj[0] = 1; Array.prototype.every.call(obj, function(val, idx, self) { return !(self instanceof Date); });'
	result := run(source, empty_dom(), strict_policy())
	assert result.ok, result.error
	assert result.value.display() == 'false'
}

fn test_runtime_array_every_call_accepts_regexp_array_like() {
	source := 'var obj = new RegExp(); obj.length = 1; obj[0] = 1; Array.prototype.every.call(obj, function(val, idx, self) { return !(self instanceof RegExp); });'
	result := run(source, empty_dom(), strict_policy())
	assert result.ok, result.error
	assert result.value.display() == 'false'
}

fn test_runtime_array_every_call_observes_boolean_prototype_array_like() {
	source := 'var accessed = false; Boolean.prototype[0] = 1; Boolean.prototype.length = 1; var result = Array.prototype.every.call(false, function(val, idx, self) { accessed = true; return self instanceof Boolean; }); result + ":" + accessed;'
	result := run(source, empty_dom(), strict_policy())
	assert result.ok, result.error
	assert result.value.display() == 'true:true'
}

fn test_runtime_array_every_noncallable_callback_throws_type_error() {
	source := 'var out = ""; try { new Array(10).every(true); } catch (e) { out = e.name; } out;'
	result := run(source, empty_dom(), strict_policy())
	assert result.ok
	assert result.value.display() == 'TypeError'
}

fn test_runtime_array_every_skips_deleted_prototype_hole() {
	source := 'var accessed = false; function callbackfn(val, idx, obj) { accessed = true; return idx !== 1; } var arr = [0, , 2]; Object.defineProperty(arr, "0", { get: function() { delete Array.prototype[1]; return 0; }, configurable: true }); Array.prototype[1] = 1; arr.every(callbackfn) + ":" + accessed;'
	result := run(source, empty_dom(), strict_policy())
	assert result.ok
	assert result.value.display() == 'true:true'
}
