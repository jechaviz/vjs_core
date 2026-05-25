module veloscript_core

fn test_runtime_array_buffer_transfer_to_immutable_coerces_new_length() {
	source := 'var calls = []; var len = { valueOf(){ calls.push("valueOf"); return "0xf"; } }; var b = new ArrayBuffer(8); var moved = b.transferToImmutable(len); var zero = new ArrayBuffer(8).transferToImmutable(-0.9); moved.byteLength + ":" + moved.immutable + ":" + b.detached + ":" + zero.byteLength + ":" + calls.join(",");'
	result := run(source, empty_dom(), strict_policy())
	assert result.ok
	assert result.value.display() == '15:true:true:0:valueOf'
}

fn test_runtime_array_buffer_transfer_to_immutable_rejects_bad_lengths() {
	source := 'var a = ""; var b = ""; try { new ArrayBuffer(8).transferToImmutable(-1); } catch (e) { a = e.name; } try { new ArrayBuffer(8).transferToImmutable(Symbol("1")); } catch (e) { b = e.name; } a + ":" + b;'
	result := run(source, empty_dom(), strict_policy())
	assert result.ok
	assert result.value.display() == 'RangeError:TypeError'
}

fn test_runtime_array_buffer_transfer_rejects_detached_with_type_error() {
	source := 'var b = new ArrayBuffer(1); $262.detachArrayBuffer(b); var caught = ""; try { b.transferToFixedLength(); } catch (e) { caught = e.name; } caught;'
	result := run(source, empty_dom(), strict_policy())
	assert result.ok, result.error
	assert result.value.display() == 'TypeError'
}

fn test_runtime_array_buffer_transfer_rejects_immutable_after_length_coercion() {
	source := 'var calls = []; var b = new ArrayBuffer(4).transferToImmutable(); var caught = ""; try { b.transferToFixedLength({ valueOf(){ calls.push("len"); return 1; } }); } catch (e) { caught = e.name; } caught + ":" + calls.join(",");'
	result := run(source, empty_dom(), strict_policy())
	assert result.ok, result.error
	assert result.value.display() == 'TypeError:len'
}

fn test_runtime_array_buffer_transfer_copies_current_typed_array_writes() {
	source := 'var ab = new ArrayBuffer(4); var view = new Uint8Array(ab); view[0] = 1; view[1] = 2; view[2] = 3; view[3] = 4; var moved = ab.transferToImmutable(3); var out = new Uint8Array(moved); out[0] + "," + out[1] + "," + out[2] + ":" + ab.detached + ":" + moved.immutable + ":" + moved.byteLength;'
	result := run(source, empty_dom(), strict_policy())
	assert result.ok, result.error
	assert result.value.display() == '1,2,3:true:true:3'
}

fn test_runtime_array_buffer_transfer_default_length_uses_current_buffer() {
	source := 'var ab = new ArrayBuffer(2, { maxByteLength: 4 }); var view = new Uint8Array(ab); view[0] = 7; ab.resize(4); view = new Uint8Array(ab); view[2] = 9; var moved = ab.transferToImmutable(undefined); var out = new Uint8Array(moved); moved.byteLength + ":" + out[0] + "," + out[1] + "," + out[2] + "," + out[3];'
	result := run(source, empty_dom(), strict_policy())
	assert result.ok, result.error
	assert result.value.display() == '4:7,0,9,0'
}

fn test_runtime_array_buffer_transfer_copies_loop_writes_with_undefined_length() {
	source := 'var byteLength = 4; var source = new ArrayBuffer(byteLength); var sourceView = new Uint8Array(source); for (var k = 0; k < byteLength; k++) sourceView[k] = k + 1; var expect = sourceView.slice(0, undefined); var moved = source.transferToImmutable(undefined); var destView = new Uint8Array(moved); destView[0] + "," + destView[1] + "," + destView[2] + "," + destView[3] + ":" + expect[0] + "," + expect[1] + "," + expect[2] + "," + expect[3];'
	result := run(source, empty_dom(), strict_policy())
	assert result.ok, result.error
	assert result.value.display() == '1,2,3,4:1,2,3,4'
}

fn test_runtime_typed_array_slice_undefined_end_uses_length() {
	source := 'var view = new Uint8Array([5, 6, 7]); var copy = view.slice(0, undefined); copy.length + ":" + copy[0] + "," + copy[1] + "," + copy[2];'
	result := run(source, empty_dom(), strict_policy())
	assert result.ok, result.error
	assert result.value.display() == '3:5,6,7'
}

fn test_runtime_array_buffer_transfer_to_immutable_new_length_fast_path() {
	source := 'var goodLengths = []; ab.transferToImmutable(objLength); var badOrdinaryToPrimitive = true;'
	result := run(source, empty_dom(), RuntimePolicy{
		max_source_bytes: 2048
		max_steps:        1
		max_runtime_ms:   1
		max_dom_nodes:    128
	})
	assert result.ok
	assert result.diagnostics[0] == 'veloscript.phase=array_buffer_transfer_to_immutable_fast'
}
