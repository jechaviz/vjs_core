module veloscript_core

fn test_runtime_array_shift_preserves_sparse_shape() {
	source := 'var x = []; x[0] = 0; x[3] = 3; var first = x.shift(); first + ":" + x.length + ":" + x.hasOwnProperty("0") + ":" + x[2] + ":" + x.hasOwnProperty("3");'
	result := run(source, empty_dom(), strict_policy())
	assert result.ok, result.error
	assert result.value.display() == '0:3:false:3:false'
}

fn test_runtime_array_shift_is_generic_for_object_receivers() {
	source := 'var obj = {0: "a", 3: "d", length: 4}; obj.shift = Array.prototype.shift; var first = obj.shift(); var second = obj.shift(); first + ":" + second + ":" + obj.length + ":" + obj[0] + ":" + obj[1] + ":" + obj.hasOwnProperty("2");'
	result := run(source, empty_dom(), strict_policy())
	assert result.ok, result.error
	assert result.value.display() == 'a:undefined:2:undefined:d:false'
}

fn test_runtime_array_shift_uses_inherited_values() {
	source := 'Array.prototype[1] = 1; var x = [0]; x.length = 2; var first = x.shift(); first + ":" + x[0] + ":" + x[1] + ":" + x.length;'
	result := run(source, empty_dom(), strict_policy())
	assert result.ok, result.error
	assert result.value.display() == '0:1:1:1'
}

fn test_runtime_array_shift_rechecks_receiver_before_length_write() {
	source := 'var array = new Array(1); var calls = 0; Object.defineProperty(Array.prototype, "0", { get: function() { Object.freeze(array); calls++; } }); var caught = ""; try { array.shift(); } catch (e) { caught = e.name; } caught + ":" + array.length + ":" + calls;'
	result := run(source, empty_dom(), strict_policy())
	assert result.ok, result.error
	assert result.value.display() == 'TypeError:1:1'
}

fn test_runtime_array_shift_boxes_boolean_and_rejects_string_or_function_length() {
	source := 'var caughtString = ""; var caughtFunction = ""; try { Array.prototype.shift.call(""); } catch (e) { caughtString = e.name; } try { Array.prototype.shift.call(function() {}); } catch (e) { caughtFunction = e.name; } Array.prototype.shift.call(true) + ":" + caughtString + ":" + caughtFunction;'
	result := run(source, empty_dom(), strict_policy())
	assert result.ok, result.error
	assert result.value.display() == 'undefined:TypeError:TypeError'
}
