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
