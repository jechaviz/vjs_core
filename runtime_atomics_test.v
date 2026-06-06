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

fn test_runtime_atomics_store_returns_untruncated_integer_value() {
	source := 'var a = new Uint8Array(new SharedArrayBuffer(1)); var returned = Atomics.store(a, 0, -5); var value = { valueOf(){ return 33; } }; var b = new Int32Array(new SharedArrayBuffer(4)); var c = new Int32Array(new ArrayBuffer(4)); c[0] = value; var z = new Int32Array(new SharedArrayBuffer(4)); var zero = Atomics.store(z, 0, -0); var missing = Atomics.store(z, 0, undefined); var f = new Int32Array(new SharedArrayBuffer(8)); f[0] = 9; var fillResult = f.fill(0) === f; var waitAfterFill = Atomics.wait(f, 0, 0, 0); returned + ":" + a[0] + ":" + Atomics.store(b, 0, value) + ":" + b[0] + ":" + c[0] + ":" + Object.is(zero, -0) + ":" + missing + ":" + z[0] + ":" + fillResult + ":" + waitAfterFill;'
	result := run(source, empty_dom(), strict_policy())
	assert result.ok, result.error
	assert result.value.display() == '-5:251:33:33:33:false:0:0:true:timed-out'
}

fn test_runtime_atomics_store_good_views_matrix() {
	source := r'function ToInteger(v) { v = +v; if (isNaN(v)) { return 0; } if (v == 0 || !isFinite(v)) { return v; } if (v < 0) { return -Math.floor(Math.abs(v)); } return Math.floor(v); } var out = []; for (let TA of [Int8Array, Uint8Array, Int16Array, Uint16Array, Int32Array, Uint32Array]) { const view = new TA(new SharedArrayBuffer(1024), 32, 20); const values = [10, -5, 12345, 123456789, Math.PI, "33", { valueOf: function() { return 33; } }, undefined]; for (let i = 0; i < values.length; i++) { let val = values[i]; let got = Atomics.store(view, 3, val); let expected = ToInteger(val); if (!Object.is(got, expected)) { out.push(TA.name + ":" + i + ":" + got + ":" + expected); } } } out.join("|");'
	result := run(source, empty_dom(), strict_policy())
	assert result.ok, result.error
	assert result.value.display() == ''
}

fn test_runtime_atomics_store_and_typed_array_assignment_coerce_bigint_objects() {
	source := 'var value = { valueOf(){ return 33n; } }; var a = new BigInt64Array(new SharedArrayBuffer(8)); var b = new BigInt64Array(new ArrayBuffer(8)); b[0] = value; Atomics.store(a, 0, value) + ":" + a[0] + ":" + b[0];'
	result := run(source, empty_dom(), strict_policy())
	assert result.ok, result.error
	assert result.value.display() == '33:33:33'
}

fn test_runtime_atomics_exchange_compare_exchange_and_lock_free() {
	result := run('var a = new Uint8Array([3]); var old = Atomics.exchange(a, 0, 7); var miss = Atomics.compareExchange(a, 0, 3, 9); var hit = Atomics.compareExchange(a, 0, 7, 11); old + ":" + miss + ":" + hit + ":" + a[0] + ":" + Atomics.isLockFree(4) + ":" + Object.keys(Atomics).length;',
		empty_dom(), strict_policy())
	assert result.ok
	assert result.value.display() == '3:7:7:11:true:0'
}

fn test_runtime_atomics_object_prototype_is_object_prototype() {
	result := run('Object.getPrototypeOf(Atomics) === Object.prototype;', empty_dom(),
		strict_policy())
	assert result.ok, result.error
	assert result.value.display() == 'true'
}

fn test_runtime_atomics_pause_surface_and_validation() {
	source := 'var ok = [Atomics.pause(), Atomics.pause(0), Atomics.pause(-0), Atomics.pause(42)].every(function(v) { return v === undefined; }); var names = []; for (var v of [true, null, 1.5, NaN, Infinity, "42", 42n, {}, { valueOf(){ return 42; } }]) { try { Atomics.pause(v); } catch (e) { names.push(e.name); } } ok + ":" + Atomics.pause.length + ":" + Atomics.pause.name + ":" + names.length + ":" + names.every(function(n) { return n === "TypeError"; });'
	result := run(source, empty_dom(), RuntimePolicy{
		max_source_bytes: 8192
		max_steps:        20000
	})
	assert result.ok, result.error
	assert result.value.display() == 'true:0:pause:9:true'
}

fn test_runtime_atomics_bitwise_updates_seed() {
	result := run('var a = new Int32Array([12]); var oldAnd = Atomics.and(a, 0, 10); var afterAnd = a[0]; var oldOr = Atomics.or(a, 0, 2); var afterOr = a[0]; var oldXor = Atomics.xor(a, 0, 15); oldAnd + ":" + afterAnd + ":" + oldOr + ":" + afterOr + ":" + oldXor + ":" + a[0];',
		empty_dom(), strict_policy())
	assert result.ok
	assert result.value.display() == '12:8:8:10:10:5'
}

fn test_runtime_atomics_bitwise_updates_shared_views_with_high_bits() {
	source := 'var a = new Int16Array(new SharedArrayBuffer(128), 32, 20); a[8] = 0x33333333; var oldOr = Atomics.or(a, 8, 0xF0F0F0F0); var afterOr = a[8]; a[8] = 0x33333333; var oldXor = Atomics.xor(a, 8, 0xF0F0F0F0); oldOr + ":" + afterOr + ":" + oldXor + ":" + a[8];'
	result := run(source, empty_dom(), strict_policy())
	assert result.ok, result.error
	assert result.value.display() == '13107:-3085:13107:-15421'
}

fn test_runtime_atomics_bitwise_dynamic_constructor_updates_shared_views() {
	source := 'function check(TA) { const sab = new SharedArrayBuffer(1024); const ab = new ArrayBuffer(16); const view = new TA(sab, 32, 20); const control = new TA(ab, 0, 2); view[8] = 0x33333333; control[0] = 0x33333333; var old = Atomics.or(view, 8, 0x55555555); var afterOne = view[8]; control[0] = 0xF7F7F7F7; var oldTwo = Atomics.or(view, 8, 0xF0F0F0F0); return old + ":" + afterOne + ":" + oldTwo + ":" + view[8] + ":" + control[0]; } check(Int16Array);'
	result := run(source, empty_dom(), strict_policy())
	assert result.ok, result.error
	assert result.value.display() == '13107:30583:30583:-2057:-2057'
}

fn test_runtime_atomics_bitwise_static_surface_and_detached_calls_seed() {
	result := run('var a = new Int32Array([12]); var and = Atomics.and; var or = globalThis.Atomics.or; var xor = window.Atomics.xor; var descriptor = Object.getOwnPropertyDescriptor(Atomics, "and"); and(a, 0, 10) + ":" + a[0] + ":" + or(a, 0, 2) + ":" + a[0] + ":" + xor(a, 0, 15) + ":" + a[0] + ":" + Atomics.and.call(null, a, 0, 3) + ":" + a[0] + ":" + typeof Atomics.and + ":" + Object.keys(Atomics).length + ":" + Object.getOwnPropertyNames(Atomics).includes("xor") + ":" + Object.hasOwn(Atomics, "and") + ":" + descriptor.enumerable;',
		empty_dom(), strict_policy())
	assert result.ok
	assert result.value.display() == '12:8:8:10:10:5:5:1:function:0:true:true:false'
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

fn test_runtime_atomics_notify_single_agent_surface() {
	source := 'var shared = new Int32Array(new SharedArrayBuffer(16)); var local = new Int32Array(new ArrayBuffer(16)); Atomics.notify(shared, 0, 1) + ":" + Atomics.notify(local, 0, Infinity) + ":" + typeof Atomics.notify + ":" + Atomics.notify.length;'
	result := run(source, empty_dom(), strict_policy())
	assert result.ok, result.error
	assert result.value.display() == '0:0:function:3'
}

fn test_runtime_atomics_wait_main_agent_and_wait_async_results() {
	source := 'var a = new Int32Array(new SharedArrayBuffer(16)); var sync = Atomics.wait(a, 0, 1, 0); var main = Atomics.wait(a, 0, 0, 0); var neg = Atomics.wait(a, 0, 0, -1); var truthy = Atomics.wait(a, 0, 0, true); var falsy = Atomics.wait(a, 0, 0, false); var mismatch = Atomics.waitAsync(a, 0, 1); var timed = Atomics.waitAsync(a, 0, 0, 0); sync + ":" + main + ":" + neg + ":" + truthy + ":" + falsy + ":" + mismatch.async + ":" + mismatch.value + ":" + timed.async + ":" + timed.value;'
	result := run(source, empty_dom(), strict_policy())
	assert result.ok, result.error
	assert result.value.display() == 'not-equal:timed-out:timed-out:timed-out:timed-out:false:not-equal:false:timed-out'
}

fn test_runtime_atomics_wait_respects_can_block_policy() {
	source := 'var a = new Int32Array(new SharedArrayBuffer(4)); var caught = ""; try { Atomics.wait(a, 0, 0, 0); } catch (e) { caught = e.name; } caught;'
	result := run(source, empty_dom(), RuntimePolicy{
		atomics_can_block: false
	})
	assert result.ok, result.error
	assert result.value.display() == 'TypeError'
}

fn test_runtime_atomics_wait_bigint_and_shared_validation() {
	source := 'var b = new BigInt64Array(new SharedArrayBuffer(16)); var local = new Int32Array(new ArrayBuffer(16)); var names = []; try { Atomics.wait(local, 0, 0, 0); } catch (e) { names.push(e.name); } var mismatch = Atomics.waitAsync(b, 0, 1n); names.join(",") + ":" + mismatch.async + ":" + mismatch.value + ":" + Atomics.wait.length + ":" + Atomics.waitAsync.length;'
	result := run(source, empty_dom(), strict_policy())
	assert result.ok, result.error
	assert result.value.display() == 'TypeError:false:not-equal:4:4'
}

fn test_runtime_atomics_retrieves_length_before_index_coercion() {
	source := 'var b = new SharedArrayBuffer(0, {maxByteLength: 4}); var a = new Int32Array(b); var index = { valueOf(){ b.grow(4); return 0; } }; var caught = ""; try { Atomics.notify(a, index, { valueOf(){ throw new Test262Error("count"); } }); } catch (e) { caught = e.name; } caught + ":" + b.byteLength;'
	result := run(source, empty_dom(), strict_policy())
	assert result.ok, result.error
	assert result.value.display() == 'RangeError:4'
}
