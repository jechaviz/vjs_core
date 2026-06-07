module veloscript_core

fn test_runtime_array_map_throws_type_error_for_nullish_receiver_before_callback() {
	source := 'var a = ""; try { Array.prototype.map.call(undefined); } catch (e) { a += e.name; } try { Array.prototype.map.call(null); } catch (e) { a += ":" + e.name; } a;'
	result := run(source, empty_dom(), strict_policy())
	assert result.ok, result.error
	assert result.value.display() == 'TypeError:TypeError'
}

fn test_runtime_array_map_boxes_primitive_receivers_for_callback_array_arg() {
	source := 'Boolean.prototype[0] = true; Boolean.prototype.length = 1; Number.prototype[0] = 1; Number.prototype.length = 1; function boolCb(v, i, obj) { return obj instanceof Boolean; } function numberCb(v, i, obj) { return obj instanceof Number; } function stringCb(v, i, obj) { return obj instanceof String; } Array.prototype.map.call(false, boolCb)[0] + ":" + Array.prototype.map.call(2.5, numberCb)[0] + ":" + Array.prototype.map.call("abc", stringCb).join("");'
	result := run(source, empty_dom(), strict_policy())
	assert result.ok, result.error
	assert result.value.display() == 'true:true:truetruetrue'
}

fn test_runtime_array_map_skips_holes_and_preserves_result_length() {
	source := 'var a = [0, , 2]; var seen = []; var out = a.map(function(v, i) { seen.push(i); return v + 1; }); seen.join("-") + ":" + out.length + ":" + out.hasOwnProperty("1") + ":" + out[0] + ":" + out[2];'
	result := run(source, empty_dom(), strict_policy())
	assert result.ok, result.error
	assert result.value.display() == '0-2:3:false:1:3'
}

fn test_runtime_array_map_rejects_lengths_above_array_create_limit() {
	source := 'var names = []; for (var value of [Infinity, "Infinity", 4294967296]) { try { Array.prototype.map.call({0: 1, length: value}, function(x) { return x; }); } catch (e) { names.push(e.name); } } names.join("-");'
	result := run(source, empty_dom(), strict_policy())
	assert result.ok, result.error
	assert result.value.display() == 'RangeError-RangeError-RangeError'
}

fn test_runtime_array_map_result_observes_live_deleted_array_prototype_index() {
	source := 'function callbackfn(val, idx) { return idx === 1 && typeof val === "undefined"; } var arr = [0, , 2]; Object.defineProperty(arr, "0", { get: function() { delete Array.prototype[1]; return 0; }, configurable: true }); Array.prototype[1] = 1; var out = arr.map(callbackfn); out.length + ":" + out.hasOwnProperty("1") + ":" + typeof out[1];'
	result := run(source, empty_dom(), strict_policy())
	assert result.ok, result.error
	assert result.value.display() == '3:false:undefined'
}

fn test_runtime_array_map_sparse_high_index_preserves_callback_parameters() {
	source := 'var ok = true; var seen = []; var src = [0, 1, true, null, new Object(), "five"]; src[999999] = -6.6; var out = src.map(function(value, index, object) { seen.push(index); if (object[index] !== value) ok = false; return String(value); }); ok + ":" + seen.join(",") + ":" + out.length + ":" + out.hasOwnProperty("6") + ":" + out[999999];'
	result := run(source, empty_dom(), strict_policy())
	assert result.ok, result.report()
	assert result.value.display() == 'true:0,1,2,3,4,5,999999:1000000:false:-6.6'
}

fn test_runtime_array_sparse_high_index_assignment_does_not_materialize_holes() {
	source := 'var src = []; src[999999] = 1; src.length + ":" + src.hasOwnProperty("0") + ":" + src.hasOwnProperty("999999") + ":" + src[999999];'
	result := run(source, empty_dom(), strict_policy())
	assert result.ok, result.report()
	assert result.value.display() == '1000000:false:true:1'
}

fn test_runtime_array_map_call_tracks_resizable_typed_array_views() {
	source := 'var rab = new ArrayBuffer(4, {maxByteLength: 8}); var fixed = new Uint8Array(rab, 0, 4); var tracking = new Uint8Array(rab, 0); var write = new Uint8Array(rab); for (var i = 0; i < 4; i++) write[i] = i * 2; function plusOne(n) { return n + 1; } var a = Array.prototype.map.call(fixed, plusOne).join("-"); rab.resize(2); var b = Array.prototype.map.call(fixed, plusOne).join("-"); var c = Array.prototype.map.call(tracking, plusOne).join("-"); rab.resize(6); write = new Uint8Array(rab); for (var j = 0; j < 6; j++) write[j] = j * 2; var d = Array.prototype.map.call(fixed, plusOne).join("-"); var e = Array.prototype.map.call(tracking, plusOne).join("-"); a + ":" + b + ":" + c + ":" + d + ":" + e;'
	result := run(source, empty_dom(), strict_policy())
	assert result.ok, result.report()
	assert result.value.display() == '1-3-5-7::1-3:1-3-5-7:1-3-5-7-9-11'
}
