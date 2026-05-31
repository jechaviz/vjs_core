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

fn test_runtime_typed_array_internal_set_canonical_indices_noop_after_coercion() {
	source := 'var a = new Uint8Array([1]); var calls = 0; var value = { valueOf: function() { calls += 1; return 9; } }; var ok0 = Reflect.set(a, "1.1", value); var ok1 = Reflect.set(a, "-1", value); var ok2 = Reflect.set(a, "-0", value); a["1.1"] = value; ok0 + ":" + ok1 + ":" + ok2 + ":" + calls + ":" + a.hasOwnProperty("1.1") + ":" + a[0];'
	result := run(source, empty_dom(), strict_policy())
	assert result.ok, result.error
	assert result.value.display() == 'true:true:true:4:false:1'
}

fn test_runtime_typed_array_internal_set_reflect_receiver_semantics() {
	source := 'var target = new Uint8Array([0, 0]); var receiver = {}; var short = new Uint8Array([1]); var calls = 0; var value = { valueOf: function() { calls += 1; return 7; } }; var ok = Reflect.set(target, 0, value, receiver); var targetAfterReceiver = target[0]; var fail = Reflect.set(target, 1, value, short); var same = Reflect.set(target, 0, value, target); ok + ":" + targetAfterReceiver + ":" + (receiver[0] === value) + ":" + fail + ":" + calls + ":" + short.hasOwnProperty(1) + ":" + same + ":" + target[0];'
	result := run(source, empty_dom(), strict_policy())
	assert result.ok, result.error
	assert result.value.display() == 'true:0:true:false:1:false:true:7'
}

fn test_runtime_typed_array_internal_set_bigint_wrapper_receiver() {
	source := 'var target = new BigInt64Array([0n]); var receiver = new BigInt64Array([1n]); var ok = Reflect.set(target, 0, Object(2n), receiver); ok + ":" + target[0] + ":" + receiver[0] + ":" + Object(3n).valueOf();'
	result := run(source, empty_dom(), strict_policy())
	assert result.ok, result.error
	assert result.value.display() == 'true:0:2:3'
}

fn test_runtime_typed_array_internal_set_prototype_receiver_semantics() {
	source := 'var target = new Uint8Array([0]); var calls = 0; var value = { valueOf: function() { calls += 1; return 5; } }; var child = Object.create(target); child[0] = value; var invalid = Object.create(target); invalid[1] = value; var arr = []; Object.setPrototypeOf(arr, target); arr[0] = value; var bad = []; Object.setPrototypeOf(bad, target); bad[1] = value; var traps = 0; var proxy = new Proxy(Object.create(target), { defineProperty: function(t, k, d) { traps += 1; Object.defineProperty(t, k, d); return true; } }); proxy[0] = value; var proxyInvalid = new Proxy(Object.create(target), { defineProperty: function() { traps += 10; return true; } }); proxyInvalid[1] = value; (child[0] === value) + ":" + invalid.hasOwnProperty(1) + ":" + arr.length + ":" + (arr[0] === value) + ":" + bad.length + ":" + traps + ":" + (proxy[0] === value) + ":" + calls;'
	result := run(source, empty_dom(), strict_policy())
	assert result.ok, result.error
	assert result.value.display() == 'true:false:1:true:0:1:true:0'
}
