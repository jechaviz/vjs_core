module veloscript_core

fn test_runtime_typed_array_to_string_tag_getter_surface_and_receiver_rules() {
	source := 'var T = Object.getPrototypeOf(Int8Array); var d = Object.getOwnPropertyDescriptor(T.prototype, Symbol.toStringTag); var f = d.get; var a = new Float64Array(0); $262.detachArrayBuffer(a.buffer); typeof f + ":" + f.name + ":" + f.length + ":" + d.set + ":" + d.enumerable + ":" + d.configurable + ":" + f() + ":" + f.call(42) + ":" + f.call({}) + ":" + f.call(a) + ":" + a[Symbol.toStringTag];'
	result := run(source, empty_dom(), strict_policy())
	assert result.ok, result.error
	assert result.value.display() == 'function:get [Symbol.toStringTag]:0:undefined:false:true:undefined:undefined:undefined:Float64Array:Float64Array'
}

fn test_runtime_typed_array_at_intrinsic_surface_and_receiver_rules() {
	source := 'var T = Object.getPrototypeOf(Int8Array); var caught = ""; try { T.prototype.at.call([1, 2], 0); } catch (e) { caught = e.name; } typeof T.prototype.at + ":" + T.prototype.at.name + ":" + T.prototype.at.length + ":" + caught;'
	result := run(source, empty_dom(), strict_policy())
	assert result.ok, result.error
	assert result.value.display() == 'function:at:1:TypeError'
}

fn test_runtime_typed_array_at_uses_relative_index_and_to_integer() {
	source := 'var calls = 0; var a = new Int8Array([4, 5, 6]); var index = { valueOf: function(){ calls += 1; return -1; } }; a.at(index) + ":" + a.at(1.8) + ":" + a.at(9) + ":" + calls;'
	result := run(source, empty_dom(), strict_policy())
	assert result.ok, result.error
	assert result.value.display() == '6:5:undefined:1'
}

fn test_runtime_typed_array_at_rejects_out_of_bounds_resizable_view() {
	source := 'var rab = new ArrayBuffer(4, {maxByteLength: 8}); var a = new Uint8Array(rab, 0, 4); rab.resize(3); var caught = ""; try { a.at(0); } catch (e) { caught = e.name; } caught;'
	result := run(source, empty_dom(), strict_policy())
	assert result.ok, result.error
	assert result.value.display() == 'TypeError'
}

fn test_runtime_typed_array_buffer_getter_surface_and_receiver_rules() {
	source := 'var T = Object.getPrototypeOf(Int8Array); var d = Object.getOwnPropertyDescriptor(T.prototype, "buffer"); var f = d.get; var a = new Uint8Array(1); var b = a.buffer; $262.detachArrayBuffer(b); var caught = ""; try { f.call({}); } catch (e) { caught = e.name; } typeof f + ":" + f.name + ":" + f.length + ":" + d.set + ":" + d.enumerable + ":" + d.configurable + ":" + f.call(a).detached + ":" + a.buffer.detached + ":" + caught;'
	result := run(source, empty_dom(), strict_policy())
	assert result.ok, result.error
	assert result.value.display() == 'function:get buffer:0:undefined:false:true:true:true:TypeError'
}

fn test_runtime_typed_array_byte_length_getter_surface_and_resizable_state() {
	source := 'var T = Object.getPrototypeOf(Int8Array); var d = Object.getOwnPropertyDescriptor(T.prototype, "byteLength"); var f = d.get; var rab = new ArrayBuffer(4, {maxByteLength: 8}); var fixed = new Uint8Array(rab, 0, 4); var tracking = new Uint8Array(rab, 0); rab.resize(8); var grown = tracking.byteLength; rab.resize(3); var fixedOob = fixed.byteLength; var caught = ""; try { f.call({}); } catch (e) { caught = e.name; } var detached = new Uint8Array(1); $262.detachArrayBuffer(detached.buffer); typeof f + ":" + f.name + ":" + f.length + ":" + d.set + ":" + d.enumerable + ":" + d.configurable + ":" + grown + ":" + fixedOob + ":" + detached.byteLength + ":" + caught;'
	result := run(source, empty_dom(), strict_policy())
	assert result.ok, result.error
	assert result.value.display() == 'function:get byteLength:0:undefined:false:true:8:0:0:TypeError'
}

fn test_runtime_typed_array_byte_offset_getter_surface_and_resizable_state() {
	source := 'var T = Object.getPrototypeOf(Int8Array); var d = Object.getOwnPropertyDescriptor(T.prototype, "byteOffset"); var f = d.get; var rab = new ArrayBuffer(8, {maxByteLength: 16}); var view = new Uint8Array(rab, 4); var before = view.byteOffset; rab.resize(4); var boundary = view.byteOffset; rab.resize(0); var oob = view.byteOffset; var caught = ""; try { f.call({}); } catch (e) { caught = e.name; } var detached = new Uint8Array(1); $262.detachArrayBuffer(detached.buffer); typeof f + ":" + f.name + ":" + f.length + ":" + d.set + ":" + d.enumerable + ":" + d.configurable + ":" + before + ":" + boundary + ":" + oob + ":" + detached.byteOffset + ":" + caught;'
	result := run(source, empty_dom(), strict_policy())
	assert result.ok, result.error
	assert result.value.display() == 'function:get byteOffset:0:undefined:false:true:4:4:0:0:TypeError'
}
