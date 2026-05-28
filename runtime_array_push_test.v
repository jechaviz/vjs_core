module veloscript_core

fn test_runtime_array_push_is_generic_for_object_receivers() {
	source := 'var obj = {}; obj.push = Array.prototype.push; var first = obj.push(-1); obj.length = NaN; var second = obj.push(-2); first + ":" + second + ":" + obj.length + ":" + obj[0];'
	result := run(source, empty_dom(), strict_policy())
	assert result.ok, result.error
	assert result.value.display() == '1:1:1:-2'
}

fn test_runtime_array_push_call_updates_named_object_receiver() {
	source := 'var obj = {length: 9007199254740989}; var value = Array.prototype.push.call(obj, "x", "y"); value + ":" + obj.length + ":" + obj[9007199254740989] + ":" + obj[9007199254740990];'
	result := run(source, empty_dom(), strict_policy())
	assert result.ok, result.error
	assert result.value.display() == '9007199254740991:9007199254740991:x:y'
}

fn test_runtime_array_push_preserves_partial_object_writes_on_set_failure() {
	source := 'var obj = {length: Number.MAX_SAFE_INTEGER - 3}; Object.defineProperty(obj, Number.MAX_SAFE_INTEGER - 1, {value: 33, writable: false, enumerable: true, configurable: true}); var caught = ""; try { Array.prototype.push.call(obj, 1, 2, 3); } catch (e) { caught = e.name; } caught + ":" + obj[9007199254740988] + ":" + obj[9007199254740989] + ":" + obj[9007199254740990] + ":" + obj.length;'
	result := run(source, empty_dom(), strict_policy())
	assert result.ok, result.error
	assert result.value.display() == 'TypeError:1:2:33:9007199254740988'
}

fn test_runtime_array_push_array_length_edge_keeps_property_before_range_error() {
	source := 'var x = []; x.length = 4294967295; var first = x.push(); var caught = ""; try { x.push("x"); } catch (e) { caught = e.name; } first + ":" + caught + ":" + x[4294967295] + ":" + x.length;'
	result := run(source, empty_dom(), strict_policy())
	assert result.ok, result.error
	assert result.value.display() == '4294967295:RangeError:x:4294967295'
}

fn test_runtime_array_push_observes_prototype_setter_before_length_write() {
	source := 'var array = []; var calls = 0; Object.defineProperty(Array.prototype, "0", { set: function(_) { Object.defineProperty(array, "length", { writable: false }); calls++; } }); var caught = ""; try { array.push(1); } catch (e) { caught = e.name; } caught + ":" + array.hasOwnProperty("0") + ":" + array.length + ":" + calls;'
	result := run(source, empty_dom(), strict_policy())
	assert result.ok, result.error
	assert result.value.display() == 'TypeError:false:0:1'
}

fn test_runtime_array_push_throws_for_string_receiver_and_boxes_boolean() {
	source := 'var caught = ""; try { Array.prototype.push.call("abc"); } catch (e) { caught = e.name; } caught + ":" + Array.prototype.push.call(true);'
	result := run(source, empty_dom(), strict_policy())
	assert result.ok, result.error
	assert result.value.display() == 'TypeError:0'
}
