module veloscript_core

fn test_runtime_array_prototype_methods_throw_when_called_as_functions() {
	source := 'var names = ["concat", "copyWithin", "entries", "map", "pop", "reverse", "shift", "sort", "splice", "unshift", "values"]; var count = 0; names.forEach(function(name) { var fn = Array.prototype[name]; try { fn(); } catch (e) { if (e.name === "TypeError") count++; } }); count + ":" + names.length;'
	result := run(source, empty_dom(), strict_policy())
	assert result.ok, result.error
	assert result.value.display() == '11:11'
}

fn test_runtime_array_pop_uses_logical_sparse_length() {
	source := 'var x = []; x[0] = 0; x[3] = 3; var first = x.pop(); var a = first + ":" + x.length + ":" + x[3] + ":" + x[2]; x.length = 1; var second = x.pop(); a + "|" + second + ":" + x.length;'
	result := run(source, empty_dom(), strict_policy())
	assert result.ok, result.error
	assert result.value.display() == '3:3:undefined:undefined|0:0'
}

fn test_runtime_array_pop_is_generic_for_object_receivers() {
	source := 'var obj = {0: "a", length: 1}; obj.pop = Array.prototype.pop; var value = obj.pop(); value + ":" + obj.length + ":" + ("0" in obj);'
	result := run(source, empty_dom(), strict_policy())
	assert result.ok, result.error
	assert result.value.display() == 'a:0:false'
}

fn test_runtime_array_pop_call_updates_named_object_receiver() {
	source := 'var obj = {0: "a", length: 1}; var value = Array.prototype.pop.call(obj); value + ":" + obj.length + ":" + ("0" in obj);'
	result := run(source, empty_dom(), strict_policy())
	assert result.ok, result.error
	assert result.value.display() == 'a:0:false'
}

fn test_runtime_array_pop_preserves_object_method_across_length_coercions() {
	source := 'var obj = {}; obj.pop = Array.prototype.pop; obj[0] = -1; obj.length = { valueOf: function() { return 1; } }; var first = obj.pop(); obj[0] = -1; obj.length = { toString: function() { return 0; } }; var second = obj.pop(); first + ":" + second + ":" + typeof obj.pop;'
	result := run(source, empty_dom(), strict_policy())
	assert result.ok, result.error
	assert result.value.display() == '-1:undefined:function'
}

fn test_runtime_array_pop_does_not_replace_receiver_when_length_coercion_throws() {
	source := 'var obj = {}; obj.pop = Array.prototype.pop; try { obj.length = { valueOf: function() { throw "error"; } }; obj.pop(); } catch (e) {} typeof obj.pop;'
	result := run(source, empty_dom(), strict_policy())
	assert result.ok, result.error
	assert result.value.display() == 'function'
}

fn test_runtime_array_pop_throws_when_length_becomes_non_writable_during_get() {
	source := 'var array = new Array(1); Object.defineProperty(Array.prototype, "0", { get: function() { Object.defineProperty(array, "length", { writable: false }); } }); var caught = ""; try { array.pop(); } catch (e) { caught = e.name; } caught + ":" + array.length;'
	result := run(source, empty_dom(), strict_policy())
	assert result.ok, result.error
	assert result.value.display() == 'TypeError:1'
}

fn test_runtime_array_pop_throws_for_string_receiver() {
	source := 'var caught = ""; try { Array.prototype.pop.call("abc"); } catch (e) { caught = e.name; } caught;'
	result := run(source, empty_dom(), strict_policy())
	assert result.ok, result.error
	assert result.value.display() == 'TypeError'
}
