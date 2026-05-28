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
		source := 'function assert() {} assert.throws = function() {}; var sample = [1]; var poisoned = { get length() { throw new Error("length"); } }; assert.throws(TypeError, function() { sample.sort(${value_source}); }); assert.throws(TypeError, function() { [].sort.call(poisoned, ${value_source}); }); "ok";'
		result := run(source, empty_dom(), RuntimePolicy{
			test262_harness_accelerators: true
		})
		assert result.ok, '${value_source}: ${result.error}'
		assert result.value.display() == 'ok'
	}
}

fn test_runtime_array_sort_uses_object_prototype_accessors_without_own_property() {
	source := 'var logs = []; Object.defineProperty(Object.prototype, "2", { get: function() { logs.push("get"); return 4; }, set: function(v) { logs.push("set " + v); }, configurable: true }); var array = [undefined, 3, , 2, undefined, , 1]; array.sort(); var out = logs.join("|") + ":" + ("2" in array) + ":" + array.hasOwnProperty("2") + ":" + array[3] + ":" + ("6" in array); delete Object.prototype[2]; out;'
	result := run(source, empty_dom(), strict_policy())
	assert result.ok, result.error
	assert result.value.display() == 'get|set 3:true:false:4:false'
}
