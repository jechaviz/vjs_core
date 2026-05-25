module veloscript_core

fn test_runtime_array_buffer_prototype_resize_is_not_constructor() {
	source := 'var reflect = false; try { Reflect.construct(function(){}, [], ArrayBuffer.prototype.resize); } catch (e) { reflect = e.name === "TypeError"; } var b = new ArrayBuffer(8); var direct = false; try { new b.resize(); } catch (e) { direct = e.name === "TypeError"; } typeof ArrayBuffer.prototype.resize + ":" + ArrayBuffer.prototype.resize.name + ":" + ArrayBuffer.prototype.resize.length + ":" + reflect + ":" + direct;'
	result := run(source, empty_dom(), strict_policy())
	assert result.ok
	assert result.value.display() == 'function:resize:1:true:true'
}

fn test_runtime_array_buffer_prototype_slice_to_immutable_rejects_invalid_receivers_before_args() {
	source := 'var fn = ArrayBuffer.prototype.sliceToImmutable; var calls = 0; var start = { valueOf(){ calls += 1; return 0; } }; var caught = 0; for (var value of [{}, [], function(){}, ArrayBuffer.prototype, new Int8Array(8), new DataView(new ArrayBuffer(8), 0)]) { try { fn.call(value, start, start); } catch (e) { if (e.name === "TypeError") caught += 1; } } caught + ":" + calls + ":" + typeof fn + ":" + fn.name + ":" + fn.length;'
	result := run(source, empty_dom(), strict_policy())
	assert result.ok
	assert result.value.display() == '6:0:function:sliceToImmutable:2'
}

fn test_runtime_array_buffer_slice_to_immutable_basic_copy() {
	source := 'var source = new ArrayBuffer(4); var dest = source.sliceToImmutable(1, 3); dest.byteLength + ":" + dest.immutable + ":" + new DataView(dest).getUint8(0);'
	result := run(source, empty_dom(), strict_policy())
	assert result.ok
	assert result.value.display() == '2:true:0'
}

fn test_runtime_array_from_typed_array_reads_identifier_backing_buffer() {
	source := 'var ab = new ArrayBuffer(2); var view = new Uint8Array(ab); view[0] = 7; var arr = Array.from(new Uint8Array(ab)); arr.length + ":" + arr[0] + ":" + arr.slice(0, true).length + ":" + arr.slice(0, true)[0];'
	result := run(source, empty_dom(), strict_policy())
	assert result.ok, result.error
	assert result.value.display() == '2:7:1:7'
}

fn test_runtime_array_buffer_slice_to_immutable_typed_array_view_reads_buffer_contents() {
	source := 'var ab = new ArrayBuffer(32); var view = new Uint8Array(ab); for (var i = 0; i < 8; i++) view[i] = i + 1; var dest = ab.sliceToImmutable(0, true); Array.from(new Uint8Array(ab)).slice(0, true).join(",") + ":" + Array.from(new Uint8Array(dest)).join(",") + ":" + dest.byteLength;'
	result := run(source, empty_dom(), strict_policy())
	assert result.ok, result.error
	assert result.value.display() == '1:1:1'
}

fn test_runtime_array_buffer_slice_to_immutable_rejects_test262_detached_receiver() {
	source := 'var calls = 0; var b = new ArrayBuffer(4); var start = { valueOf(){ calls += 1; return 0; } }; $262.detachArrayBuffer(b); var caught = false; try { b.sliceToImmutable(start, 1); } catch (e) { caught = e.name === "TypeError"; } caught + ":" + calls + ":" + Object.getOwnPropertyDescriptor(ArrayBuffer.prototype, "detached").get.call(b);'
	result := run(source, empty_dom(), strict_policy())
	assert result.ok
	assert result.value.display() == 'true:0:true'
}

fn test_runtime_array_buffer_slice_to_immutable_rejects_receiver_detached_during_bounds() {
	source := 'var b = new ArrayBuffer(8); var calls = []; var start = { valueOf(){ calls.push("start"); return 0; } }; var end = { valueOf(){ $262.detachArrayBuffer(b); calls.push("end"); return 1; } }; var caught = ""; try { b.sliceToImmutable(start, end); } catch (e) { caught = e.name; } caught + ":" + calls.join(",");'
	result := run(source, empty_dom(), strict_policy())
	assert result.ok, result.error
	assert result.value.display() == 'TypeError:start,end'
}

fn test_runtime_array_buffer_slice_to_immutable_rejects_receiver_shrunk_below_end() {
	source := 'var b = new ArrayBuffer(10, {maxByteLength: 10}); var start = { valueOf(){ b.resize(9); return -7; } }; var end = { valueOf(){ b.resize(5); return -4; } }; var caught = ""; try { b.sliceToImmutable(start, end); } catch (e) { caught = e.name; } caught + ":" + b.byteLength;'
	result := run(source, empty_dom(), strict_policy())
	assert result.ok, result.error
	assert result.value.display() == 'RangeError:5'
}

fn test_runtime_array_buffer_slice_result_has_standard_prototype() {
	source := 'var b = new ArrayBuffer(8); b.constructor = undefined; Object.getPrototypeOf(b.slice()) === ArrayBuffer.prototype;'
	result := run(source, empty_dom(), strict_policy())
	assert result.ok
	assert result.value.display() == 'true'
}

fn test_runtime_array_buffer_slice_coerces_start_before_end() {
	source := 'var b = new ArrayBuffer(8); var log = ""; var start = { valueOf: function(){ log += "start-"; return 0; } }; var end = { valueOf: function(){ log += "end"; return 8; } }; b.slice(start, end); log;'
	result := run(source, empty_dom(), strict_policy())
	assert result.ok, result.error
	assert result.value.display() == 'start-end'
}
