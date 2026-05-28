module veloscript_core

fn test_runtime_array_sort_preserves_sparse_length_and_holes() {
	source := 'var x = new Array(2); x.sort(); x.length + ":" + x.hasOwnProperty("0") + ":" + x[0] + ":" + x.hasOwnProperty("1");'
	result := run(source, empty_dom(), strict_policy())
	assert result.ok, result.error
	assert result.value.display() == '2:false:undefined:false'
}

fn test_runtime_array_sort_moves_undefined_before_holes() {
	source := 'var a = ["a", , void 0]; a.sort(); a.length + ":" + a.hasOwnProperty("0") + ":" + a[0] + ":" + a.hasOwnProperty("1") + ":" + a[1] + ":" + a.hasOwnProperty("2");'
	result := run(source, empty_dom(), strict_policy())
	assert result.ok, result.error
	assert result.value.display() == '3:true:a:true:undefined:false'
}

fn test_runtime_array_sort_is_generic_for_object_receivers() {
	source := 'var obj = {0: "b", 2: "a", length: 3}; Array.prototype.sort.call(obj); obj.length + ":" + obj[0] + ":" + obj[1] + ":" + (2 in obj);'
	result := run(source, empty_dom(), strict_policy())
	assert result.ok, result.error
	assert result.value.display() == '3:a:b:false'
}

fn test_runtime_array_sort_boxes_primitives() {
	source := 'var b = Array.prototype.sort.call(false); var n = Array.prototype.sort.call(0); var s = Array.prototype.sort.call(""); (b instanceof Boolean) + ":" + (n instanceof Number) + ":" + (s instanceof String);'
	result := run(source, empty_dom(), strict_policy())
	assert result.ok, result.error
	assert result.value.display() == 'true:true:true'
}

fn test_runtime_array_sort_comparefn_throws_before_writes() {
	source := 'var a = [3, 2, 1]; var count = 0; var caught = ""; try { a.sort(function(x, y) { count++; throw new Error("lolwat"); }); } catch (e) { caught = e.message; } caught + ":" + count + ":" + a[0] + "," + a[1] + "," + a[2];'
	result := run(source, empty_dom(), strict_policy())
	assert result.ok, result.error
	assert result.value.display() == 'lolwat:1:3,2,1'
}

fn test_runtime_array_sort_call_rejects_comparefn_before_length() {
	source := 'var sample = [1]; var poisoned = { get length() { throw new Error("length"); } }; var first = ""; var second = ""; try { sample.sort(null); } catch (e) { first = e.name; } try { [].sort.call(poisoned, null); } catch (e) { second = e.name; } first + ":" + second;'
	result := run(source, empty_dom(), strict_policy())
	assert result.ok, result.error
	assert result.value.display() == 'TypeError:TypeError'
}

fn test_runtime_array_sort_invalid_comparefn_passes_test262_native_assert_throws() {
	for value_source in ['null', 'true', 'false', '""', '/a/g', '42', '[]', '{}', 'Symbol()'] {
		source := 'var sample = [1]; var poisoned = { get length() { throw new Error("length"); } }; var first = ""; var second = ""; try { sample.sort(${value_source}); } catch (e) { first = e.name; } try { [].sort.call(poisoned, ${value_source}); } catch (e) { second = e.name; } first + ":" + second;'
		result := run(source, empty_dom(), RuntimePolicy{
			test262_harness_accelerators: true
		})
		assert result.ok, '${value_source}: ${result.error}'
		assert result.value.display() == 'TypeError:TypeError'
	}
}

fn test_runtime_array_sort_invalid_comparefn_clears_stale_native_assert_this_update() {
	source := 'function assert() {} assert.throws = function() {}; var sample = [1]; var poisoned = { get length() { throw new Error("length"); } }; assert.throws(TypeError, function() { sample.sort(null); }); assert.throws(TypeError, function() { [].sort.call(poisoned, null); }); assert.throws(TypeError, function() { sample.sort(true); }); assert.throws(TypeError, function() { [].sort.call(poisoned, true); }); assert.throws(TypeError, function() { sample.sort(false); }); assert.throws(TypeError, function() { [].sort.call(poisoned, false); }); Array.isArray(sample) + ":" + sample.length;'
	result := run(source, empty_dom(), RuntimePolicy{
		test262_harness_accelerators: true
	})
	assert result.ok, result.error
	assert result.value.display() == 'true:1'
}

fn test_runtime_array_sort_writes_typed_array_results_to_resized_buffer() {
	source := 'var rab = new ArrayBuffer(4, {maxByteLength: 8}); var fixed = new Uint8Array(rab, 0, 4); var full = new Uint8Array(rab, 0); for (var i = 0; i < full.length; i++) full[i] = 10 - i; function compare(a, b) { rab.resize(6); return a - b; } Array.prototype.sort.call(fixed, compare); Array.from(new Uint8Array(rab, 0)).join(",");'
	result := run(source, empty_dom(), strict_policy())
	assert result.ok, result.error
	assert result.value.display() == '7,8,9,10,0,0'
}

fn test_runtime_array_sort_uses_object_prototype_accessors_without_own_property() {
	source := 'var logs = []; Object.defineProperty(Object.prototype, "2", { get: function() { logs.push("get"); return 4; }, set: function(v) { logs.push("set " + v); }, configurable: true }); var array = [undefined, 3, , 2, undefined, , 1]; array.sort(); var out = logs.join("|") + ":" + ("2" in array) + ":" + array.hasOwnProperty("2") + ":" + array[3] + ":" + ("6" in array); delete Object.prototype[2]; out;'
	result := run(source, empty_dom(), strict_policy())
	assert result.ok, result.error
	assert result.value.display() == 'get|set 3:true:false:4:false'
}

fn test_runtime_array_literal_preserves_multiple_elisions_and_trailing_value() {
	source := 'var array = [undefined, "c", , "b", undefined, , "a", "d"]; array.length + ":" + array.hasOwnProperty("2") + ":" + array.hasOwnProperty("5") + ":" + array[6] + ":" + array[7];'
	result := run(source, empty_dom(), strict_policy())
	assert result.ok, result.error
	assert result.value.display() == '8:false:false:a:d'
}

fn test_runtime_array_accessor_getter_pushes_from_live_length() {
	source := 'var array = [undefined, "c", , "b", undefined, , "a", "d"]; Object.defineProperty(array, "2", { get: function() { var before = array.length; array.push("foo"); var middle = array.length; array.push("bar"); return before + ":" + middle + ":" + array.length; } }); var trace = array[2]; trace + ":" + array[8] + ":" + array[9] + ":" + array.length;'
	result := run(source, empty_dom(), strict_policy())
	assert result.ok, result.error
	assert result.value.display() == '8:9:10:foo:bar:10'
}

fn test_runtime_array_accessor_getter_pops_from_live_length() {
	source := 'var array = [undefined, "c", , "b", undefined, , "a", "d"]; Object.defineProperty(array, "2", { get: function() { var before = array.length; array.pop(); var middle = array.length; array.pop(); return before + ":" + middle + ":" + array.length; } }); var trace = array[2]; trace + ":" + array[6] + ":" + array[7] + ":" + array.length;'
	result := run(source, empty_dom(), strict_policy())
	assert result.ok, result.error
	assert result.value.display() == '8:7:6:undefined:undefined:6'
}

fn test_runtime_array_sort_keeps_getter_appended_elements_beyond_initial_length() {
	source := 'var array = [undefined, "c", , "b", undefined, , "a", "d"]; Object.defineProperty(array, "2", { get: function() { array.push("foo"); array.push("bar"); return this.foo; }, set: function(v) { this.foo = v; } }); array.sort(); array[0] + ":" + array[1] + ":" + array[3] + ":" + array[8] + ":" + array[9] + ":" + array.length + ":" + array.foo + ":" + array[2] + ":" + array[10] + ":" + array[11] + ":" + array.length;'
	result := run(source, empty_dom(), strict_policy())
	assert result.ok, result.error
	assert result.value.display() == 'a:b:d:foo:bar:10:c:c:foo:bar:12'
}

fn test_runtime_array_sort_keeps_getter_popped_elements_out_of_collection() {
	source := 'var array = [undefined, "c", , "b", undefined, , "a", "d"]; Object.defineProperty(array, "2", { get: function() { array.pop(); array.pop(); return this.foo; }, set: function(v) { this.foo = v; } }); array.sort(); array[0] + ":" + array[1] + ":" + array[3] + ":" + array[4] + ":" + ("5" in array) + ":" + array.length + ":" + array.foo + ":" + array[2] + ":" + array.length;'
	result := run(source, empty_dom(), strict_policy())
	assert result.ok, result.error
	assert result.value.display() == 'b:c:undefined:undefined:false:6:undefined:undefined:4'
}

fn test_runtime_array_sort_keeps_getter_deletions_after_collected_values() {
	source := 'var array = [undefined, "c", , "b", undefined, , "a", "d"]; Object.defineProperty(array, "2", { get: function() { delete array[1]; return this.foo; }, set: function(v) { this.foo = v; } }); array.sort(); array[0] + ":" + array[1] + ":" + array[3] + ":" + array.length + ":" + array.foo + ":" + array[2] + ":" + ("1" in array) + ":" + array.hasOwnProperty("1");'
	result := run(source, empty_dom(), strict_policy())
	assert result.ok, result.error
	assert result.value.display() == 'a:b:d:8:c:c:false:false'
}
