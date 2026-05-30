module veloscript_core

fn test_runtime_typed_array_set_intrinsic_surface() {
	source := 'var T = Object.getPrototypeOf(Int8Array); var d = Object.getOwnPropertyDescriptor(T.prototype, "set"); d.value.name + ":" + d.value.length + ":" + d.writable + ":" + d.enumerable + ":" + d.configurable;'
	result := run(source, empty_dom(), strict_policy())
	assert result.ok, result.error
	assert result.value.display() == 'set:1:true:false:true'
}

fn test_runtime_typed_array_set_array_like_reads_live_values() {
	source := 'var sample = new Uint8Array([0, 0, 0]); var value = 3; var src = { length: 3, 0: 1, get 1() { value = 9; return 2; }, get 2() { return value; } }; var returned = sample.set(src); String(returned) + ":" + sample.join("-");'
	result := run(source, empty_dom(), strict_policy())
	assert result.ok, result.error
	assert result.value.display() == 'undefined:1-2-9'
}

fn test_runtime_typed_array_set_typed_array_overlap_snapshots_source() {
	source := 'var sample = new Uint8Array([1, 2, 3, 4]); sample.set(sample.subarray(0, 3), 1); sample.join("-");'
	result := run(source, empty_dom(), strict_policy())
	assert result.ok, result.error
	assert result.value.display() == '1-1-2-3'
}

fn test_runtime_typed_array_set_uses_to_integer_or_infinity_offset() {
	source := 'var sample = new Uint8Array([1, 2]); sample.set([7], -0.5); sample.set([8], { valueOf: function() { return 1.9; } }); var caught = ""; try { sample.set([9], -1); } catch (e) { caught = e.name; } sample.join("-") + ":" + caught;'
	result := run(source, empty_dom(), strict_policy())
	assert result.ok, result.error
	assert result.value.display() == '7-8:RangeError'
}

fn test_runtime_typed_array_set_bigint_coercion_and_mismatch() {
	source := 'var big = new BigInt64Array(2); big.set(["1", true]); var caughtNumber = ""; try { big.set([1]); } catch (e) { caughtNumber = e.name; } var caughtMismatch = ""; try { new Uint8Array(2).set(big); } catch (e) { caughtMismatch = e.name; } big[0] + ":" + big[1] + ":" + caughtNumber + ":" + caughtMismatch;'
	result := run(source, empty_dom(), strict_policy())
	assert result.ok, result.error
	assert result.value.display() == '1:1:TypeError:TypeError'
}

fn test_runtime_typed_array_set_array_like_target_detach_mid_iteration() {
	source := 'var sample = new Uint8Array([1, 2, 3]); var called = false; var src = { length: 3, 0: 42, get 1() { $262.detachArrayBuffer(sample.buffer); }, get 2() { called = true; return 2; } }; sample.set(src); called + ":" + sample.length + ":" + sample.byteLength + ":" + sample.byteOffset;'
	result := run(source, empty_dom(), strict_policy())
	assert result.ok, result.error
	assert result.value.display() == 'true:0:0:0'
}
