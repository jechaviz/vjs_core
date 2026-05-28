module veloscript_core

fn test_runtime_array_reverse_uses_logical_sparse_length() {
	source := 'var x = []; x[0] = true; x[2] = Infinity; x[4] = undefined; x[5] = undefined; x[8] = "NaN"; x[9] = "-1"; var same = x.reverse() === x; same + ":" + x.length + ":" + x[0] + ":" + x[1] + ":" + x[7] + ":" + x[9];'
	result := run(source, empty_dom(), strict_policy())
	assert result.ok, result.error
	assert result.value.display() == 'true:10:-1:NaN:Infinity:true'
}

fn test_runtime_array_reverse_is_generic_for_object_receivers() {
	source := 'var obj = {0: "a", 2: "c", length: 3}; obj.reverse = Array.prototype.reverse; var same = obj.reverse() === obj; same + ":" + obj[0] + ":" + (1 in obj) + ":" + obj[2];'
	result := run(source, empty_dom(), strict_policy())
	assert result.ok, result.error
	assert result.value.display() == 'true:c:false:a'
}

fn test_runtime_array_reverse_uses_inherited_values() {
	source := 'Array.prototype[1] = 1; var x = [0]; x.length = 2; x.reverse(); var first = x[0] + ":" + x[1]; x.length = 0; first + "|" + x[0] + ":" + x[1];'
	result := run(source, empty_dom(), strict_policy())
	assert result.ok, result.error
	assert result.value.display() == '1:0|undefined:1'
}

fn test_runtime_array_reverse_rechecks_receiver_after_getter_side_effects() {
	source := 'var array = ["first", "second"]; Object.defineProperty(array, 0, { get: function() { array.length = 0; return "first"; } }); array.reverse(); (0 in array) + ":" + (1 in array) + ":" + array[1];'
	result := run(source, empty_dom(), strict_policy())
	assert result.ok, result.error
	assert result.value.display() == 'false:true:first'
}

fn test_runtime_array_reverse_boxes_boolean_receiver() {
	source := '(Array.prototype.reverse.call(true) instanceof Boolean) + ":" + (Array.prototype.reverse.call(false) instanceof Boolean);'
	result := run(source, empty_dom(), strict_policy())
	assert result.ok, result.error
	assert result.value.display() == 'true:true'
}
