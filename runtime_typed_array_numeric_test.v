module veloscript_core

fn test_runtime_typed_array_numeric_family_coercion() {
	result := run('var i8 = new Int8Array([128, -1]); var u16 = new Uint16Array([-1, 65536]); var i16 = new Int16Array([32768, -1]); var u32 = new Uint32Array([-1]); var f16 = new Float16Array([1.337]); var f32 = new Float32Array([1.337]); i8.join("-") + ":" + u16.join("-") + ":" + i16.join("-") + ":" + u32[0] + ":" + (f16[0] > 1.336 && f16[0] < 1.338) + ":" + (f32[0] > 1.336 && f32[0] < 1.338) + ":" + Float16Array.BYTES_PER_ELEMENT + ":" + Float32Array.BYTES_PER_ELEMENT;',
		empty_dom(), strict_policy())
	assert result.ok
	assert result.value.display() == '-128--1:65535-0:-32768--1:4294967295:true:true:2:4'
}

fn test_runtime_bigint64_typed_array_family() {
	result := run('var signed = new BigInt64Array([BigInt("-1"), BigInt("9223372036854775808")]); var unsigned = BigUint64Array.of(BigInt("-1")); signed[0] + ":" + signed[1] + ":" + unsigned[0] + ":" + BigInt64Array.BYTES_PER_ELEMENT + ":" + typeof BigUint64Array.from;',
		empty_dom(), strict_policy())
	assert result.ok
	assert result.value.display() == '-1:-9223372036854775808:18446744073709551615:8:function'
}

fn test_runtime_typed_array_instanceof_and_detached_constructor() {
	result := run('var U = Uint8Array; var a = new U([1]); (a instanceof Uint8Array) + ":" + Array.from(a).join("-") + ":" + Object.keys(Uint8Array).length;',
		empty_dom(), strict_policy())
	assert result.ok
	assert result.value.display() == 'true:1:0'
}

fn test_runtime_typed_array_slice_subarray_and_set() {
	result := run('var a = new Uint8Array([1, 2, 3, 4]); var s = a.slice(1, 3); var u = a.subarray(-3, -1); a.set([255, 256], 1); a.join("-") + ":" + s.join("-") + ":" + (s instanceof Uint8Array) + ":" + u.join("-") + ":" + a.BYTES_PER_ELEMENT;',
		empty_dom(), strict_policy())
	assert result.ok
	assert result.value.display() == '1-255-0-4:2-3:true:255-0:1'
}

fn test_runtime_typed_array_fill_preserves_brand_and_coerces_seed() {
	result := run('var a = new Uint8Array([1, 2, 3]); var returned = a.fill(257, 1); a.join("-") + ":" + (a instanceof Uint8Array) + ":" + a.BYTES_PER_ELEMENT + ":" + (returned === a);',
		empty_dom(), strict_policy())
	assert result.ok
	assert result.value.display() == '1-1-1:true:1:true'
}
