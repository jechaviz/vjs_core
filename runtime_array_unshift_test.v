module veloscript_core

fn test_runtime_array_unshift_is_generic_for_object_receivers() {
	source := 'var obj = {0: "a", 3: "d", length: 4}; obj.unshift = Array.prototype.unshift; var value = obj.unshift("x", "y"); value + ":" + obj.length + ":" + obj[0] + ":" + obj[1] + ":" + obj[2] + ":" + obj[5];'
	result := run(source, empty_dom(), strict_policy())
	assert result.ok, result.error
	assert result.value.display() == '6:6:x:y:a:d'
}

fn test_runtime_array_unshift_uses_inherited_values() {
	source := 'Array.prototype[0] = 1; var x = []; x.length = 1; var value = x.unshift(0); var moved = x[1]; delete x[0]; value + ":" + moved + ":" + x[0] + ":" + x.length;'
	result := run(source, empty_dom(), strict_policy())
	assert result.ok, result.error
	assert result.value.display() == '2:1:1:2'
}

fn test_runtime_array_unshift_boxes_boolean_and_rejects_string_receiver() {
	source := 'var caught = ""; try { Array.prototype.unshift.call(""); } catch (e) { caught = e.name; } Array.prototype.unshift.call(true) + ":" + caught;'
	result := run(source, empty_dom(), strict_policy())
	assert result.ok, result.error
	assert result.value.display() == '0:TypeError'
}

fn test_runtime_array_unshift_rechecks_receiver_before_length_write() {
	source := 'var array = []; var calls = 0; Object.defineProperty(Array.prototype, "0", { set: function(_) { Object.freeze(array); calls++; } }); var caught = ""; try { array.unshift(1); } catch (e) { caught = e.name; } caught + ":" + array.hasOwnProperty("0") + ":" + array.length + ":" + calls;'
	result := run(source, empty_dom(), strict_policy())
	assert result.ok, result.error
	assert result.value.display() == 'TypeError:false:0:1'
}

fn test_runtime_array_unshift_observes_safe_integer_limit() {
	source := 'var obj = {length: Number.MAX_SAFE_INTEGER}; var caught = ""; try { Array.prototype.unshift.call(obj, null); } catch (e) { caught = e.name; } obj.length = Number.MAX_SAFE_INTEGER + 1; var same = Array.prototype.unshift.call(obj); caught + ":" + same + ":" + obj.length;'
	result := run(source, empty_dom(), strict_policy())
	assert result.ok, result.error
	assert result.value.display() == 'TypeError:9007199254740991:9007199254740991'
}
