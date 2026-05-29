module veloscript_core

fn test_runtime_shared_array_buffer_constructor_seed() {
	result := run('var b = new SharedArrayBuffer(4); b.byteLength + ":" + (b instanceof SharedArrayBuffer) + ":" + typeof SharedArrayBuffer;',
		empty_dom(), strict_policy())
	assert result.ok
	assert result.value.display() == '4:true:function'
}

fn test_runtime_shared_array_buffer_constructor_rejects_unsafe_lengths() {
	source := 'var caught = ""; try { new SharedArrayBuffer(9007199254740991); } catch (e) { caught = e.name; } caught;'
	result := run(source, empty_dom(), strict_policy())
	assert result.ok, result.error
	assert result.value.display() == 'RangeError'
}

fn test_runtime_shared_array_buffer_growable_and_slice_species() {
	source := 'var b = new SharedArrayBuffer(1, {maxByteLength: 3}); var before = b.growable + ":" + b.maxByteLength; b.grow(2); var s = b.slice(0); before + ":" + b.byteLength + ":" + (s instanceof SharedArrayBuffer) + ":" + s.byteLength;'
	result := run(source, empty_dom(), strict_policy())
	assert result.ok, result.error
	assert result.value.display() == 'true:3:2:true:2'
}

fn test_runtime_atomics_load_store_and_arithmetic() {
	result := run('var a = new Int32Array([1, 2]); var old = Atomics.add(a, 0, 4); var stored = Atomics.store(a, 1, 9); old + ":" + a[0] + ":" + stored + ":" + Atomics.load(a, 1);',
		empty_dom(), strict_policy())
	assert result.ok
	assert result.value.display() == '1:5:9:9'
}

fn test_runtime_atomics_exchange_compare_exchange_and_lock_free() {
	result := run('var a = new Uint8Array([3]); var old = Atomics.exchange(a, 0, 7); var miss = Atomics.compareExchange(a, 0, 3, 9); var hit = Atomics.compareExchange(a, 0, 7, 11); old + ":" + miss + ":" + hit + ":" + a[0] + ":" + Atomics.isLockFree(4) + ":" + Object.keys(Atomics).length;',
		empty_dom(), strict_policy())
	assert result.ok
	assert result.value.display() == '3:7:7:11:true:0'
}

fn test_runtime_atomics_bitwise_updates_seed() {
	result := run('var a = new Int32Array([12]); var oldAnd = Atomics.and(a, 0, 10); var afterAnd = a[0]; var oldOr = Atomics.or(a, 0, 2); var afterOr = a[0]; var oldXor = Atomics.xor(a, 0, 15); oldAnd + ":" + afterAnd + ":" + oldOr + ":" + afterOr + ":" + oldXor + ":" + a[0];',
		empty_dom(), strict_policy())
	assert result.ok
	assert result.value.display() == '12:8:8:10:10:5'
}

fn test_runtime_atomics_bitwise_static_surface_and_detached_calls_seed() {
	result := run('var a = new Int32Array([12]); var and = Atomics.and; var or = globalThis.Atomics.or; var xor = window.Atomics.xor; var descriptor = Object.getOwnPropertyDescriptor(Atomics, "and"); and(a, 0, 10) + ":" + a[0] + ":" + or(a, 0, 2) + ":" + a[0] + ":" + xor(a, 0, 15) + ":" + a[0] + ":" + typeof Atomics.and + ":" + Object.keys(Atomics).length + ":" + Object.getOwnPropertyNames(Atomics).includes("xor") + ":" + descriptor.enumerable;',
		empty_dom(), strict_policy())
	assert result.ok
	assert result.value.display() == '12:8:8:10:10:5:function:0:true:false'
}

fn test_runtime_atomics_preserves_synthetic_buffer_identity() {
	source := 'var buffer = new Int32Array([0, 0]).buffer; var view = new Int32Array(buffer); var old = Atomics.add(view, 0, 1); old + ":" + Atomics.load(view, 0) + ":" + view[0];'
	result := run(source, empty_dom(), strict_policy())
	assert result.ok, result.error
	assert result.value.display() == '0:1:1'
}

fn test_runtime_atomics_bigint_preserves_synthetic_buffer_identity() {
	source := 'var buffer = new BigInt64Array([0n, 0n]).buffer; var view = new BigInt64Array(buffer); var old = Atomics.add(view, 0, 1n); old + ":" + Atomics.load(view, 0) + ":" + view[0];'
	result := run(source, empty_dom(), strict_policy())
	assert result.ok, result.error
	assert result.value.display() == '0:1:1'
}

fn test_runtime_atomics_immutable_write_rejects_before_coercion() {
	source := 'var calls = []; var buffer = new ArrayBuffer(8).transferToImmutable(); var view = new Int32Array(buffer); var caught = ""; try { Atomics.add(view, { valueOf(){ calls.push("index"); return 0; } }, { valueOf(){ calls.push("value"); return 1; } }); } catch (e) { caught = e.name; } caught + ":" + calls.length;'
	result := run(source, empty_dom(), strict_policy())
	assert result.ok, result.error
	assert result.value.display() == 'TypeError:0'
}
