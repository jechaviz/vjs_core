module veloscript_core

fn test_runtime_uint8_array_constructor_from_iterable() {
	result := run('var a = new Uint8Array([257, -1, 2.9]); a.length + ":" + a[0] + ":" + a[1] + ":" + a[2] + ":" + Array.from(a).join("-");',
		empty_dom(), strict_policy())
	assert result.ok
	assert result.value.display() == '3:1:255:2:1-255-2'
}

fn test_runtime_typed_array_length_and_bytes() {
	result := run('var a = new Int32Array(3); var b = new Float64Array([1.5]); a.length + ":" + a[0] + ":" + Int32Array.BYTES_PER_ELEMENT + ":" + b.BYTES_PER_ELEMENT + ":" + b[0];',
		empty_dom(), strict_policy())
	assert result.ok
	assert result.value.display() == '3:0:4:8:1.5'
}

fn test_runtime_typed_array_byte_length_and_offset_seed() {
	result := run('var a = new Uint16Array([1, 2, 3]); var b = new Float64Array(2); a.length + ":" + a.byteLength + ":" + a.byteOffset + ":" + b.byteLength + ":" + Uint16Array.BYTES_PER_ELEMENT;',
		empty_dom(), strict_policy())
	assert result.ok
	assert result.value.display() == '3:6:0:16:2'
}

fn test_runtime_typed_array_from_array_buffer_reads_and_writes_bytes() {
	result := run('var buffer = new ArrayBuffer(4); var view = new Uint8Array(buffer); view[0] = 1; view[3] = 4; var again = new Uint8Array(buffer); again.join("-");',
		empty_dom(), strict_policy())
	assert result.ok
	assert result.value.display() == '1-0-0-4'
}

fn test_runtime_typed_array_constructor_accepts_iterable_and_array_like_objects() {
	source := 'var iterable = {}; iterable[Symbol.iterator] = function() { return [1, 2][Symbol.iterator](); }; var arrayLike = {length: 2}; arrayLike[0] = "3"; arrayLike[1] = "4"; new Uint8Array(iterable).join("-") + ":" + new Uint8Array(arrayLike).join("-");'
	result := run(source, empty_dom(), strict_policy())
	assert result.ok
	assert result.value.display() == '1-2:3-4'
}

fn test_runtime_for_of_typed_array_iterator_observes_detach_between_steps() {
	source := 'var view = new Uint8Array(3); var count = 0; var caught = false; try { for (let key of view.keys()) { $262.detachArrayBuffer(view.buffer); count += 1; } } catch (e) { caught = e.name === "TypeError"; } count + ":" + caught;'
	result := run(source, empty_dom(), strict_policy())
	assert result.ok
	assert result.value.display() == '1:true'
}

fn test_runtime_for_of_typed_array_iterator_observes_harness_detach_wrapper() {
	source := 'function $DETACHBUFFER(buffer) { if (!$262 || typeof $262.detachArrayBuffer !== "function") { throw new Test262Error("No method available to detach an ArrayBuffer"); } $262.detachArrayBuffer(buffer); } var view = new Uint8Array(3); var count = 0; var caught = false; try { for (let key of view.keys()) { $DETACHBUFFER(view.buffer); count += 1; } } catch (e) { caught = e.name === "TypeError"; } count + ":" + caught;'
	result := run(source, empty_dom(), strict_policy())
	assert result.ok
	assert result.value.display() == '1:true'
}

fn test_runtime_repeated_typed_array_detach_iterators_start_fresh() {
	source := 'function $DETACHBUFFER(buffer) { $262.detachArrayBuffer(buffer); } function runOne(TA) { var typedArray = new TA(5); var i = 0; try { for (let key of typedArray.keys()) { $DETACHBUFFER(typedArray.buffer); i++; } } catch (e) {} return i; } runOne(Uint8Array) + ":" + runOne(Int8Array) + ":" + runOne(Float64Array);'
	result := run(source, empty_dom(), strict_policy())
	assert result.ok
	assert result.value.display() == '1:1:1'
}

fn test_runtime_arrow_assert_throws_typed_array_detach_iterator_preserves_body_count() {
	source := 'function $DETACHBUFFER(buffer) { $262.detachArrayBuffer(buffer); } function assertThrows(fn) { try { fn(); return "none"; } catch (e) { return e.name; } } var typedArray = new Uint8Array(5); var i = 0; var name = assertThrows(() => { for (let key of typedArray.keys()) { $DETACHBUFFER(typedArray.buffer); i++; } }); name + ":" + i;'
	result := run(source, empty_dom(), strict_policy())
	assert result.ok
	assert result.value.display() == 'TypeError:1'
}

fn test_runtime_bound_typed_array_callback_detach_iterator_preserves_body_count() {
	source := 'function $DETACHBUFFER(buffer) { $262.detachArrayBuffer(buffer); } function assertThrows(fn) { try { fn(); return "none"; } catch (e) { return e.name + "|" + e.message; } } function run(f) { return f.bind(undefined, Uint8Array)(); } run((TA) => { var typedArray = new TA(5); var i = 0; var marker = typeof typedArray.keys; var name = assertThrows(() => { for (let key of typedArray.keys()) { try { $DETACHBUFFER(typedArray.buffer); marker = "after"; i++; } catch (e) { marker = e.name; throw e; } } }); return name + ":" + i + ":" + marker; });'
	result := run(source, empty_dom(), strict_policy())
	assert result.ok
	assert result.value.display() == 'TypeError|ArrayBuffer is detached:1:after'
}

fn test_runtime_typed_array_from_and_of_statics() {
	result := run('var a = Uint8Array.from([256, 5]); var b = Float64Array.of(1, 2.5); a.join("-") + ":" + b.join("-") + ":" + typeof Uint8Array.from;',
		empty_dom(), strict_policy())
	assert result.ok
	assert result.value.display() == '0-5:1-2.5:function'
}

fn test_runtime_uint8_array_hex_static_and_member_helpers() {
	result := run('var bytes = Uint8Array.fromHex("0aff"); var target = new Uint8Array(3); var report = target.setFromHex("0102ff"); bytes.toHex() + ":" + bytes.join("-") + ":" + report.read + ":" + report.written + ":" + target.toHex() + ":" + typeof Uint8Array.fromHex;',
		empty_dom(), strict_policy())
	assert result.ok
	assert result.value.display() == '0aff:10-255:6:3:0102ff:function'
}

fn test_runtime_uint8_array_base64_static_and_member_helpers() {
	result := run('var bytes = Uint8Array.fromBase64("AQID"); var target = new Uint8Array(2); var report = target.setFromBase64("ChQ="); bytes.toBase64() + ":" + bytes.join("-") + ":" + report.read + ":" + report.written + ":" + target.toBase64() + ":" + typeof Uint8Array.fromBase64;',
		empty_dom(), strict_policy())
	assert result.ok
	assert result.value.display() == 'AQID:1-2-3:4:2:ChQ=:function'
}

fn test_runtime_uint8_array_from_base64_rejects_invalid_input() {
	result := run('Uint8Array.fromBase64("!!!!");', empty_dom(), strict_policy())
	assert !result.ok
	assert result.error.contains('invalid base64 digit')
}

fn test_runtime_uint8_array_from_hex_rejects_invalid_input() {
	result := run('Uint8Array.fromHex("0xzz");', empty_dom(), strict_policy())
	assert !result.ok
	assert result.error.contains('invalid hex digit')
}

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
	assert result.value.display() == '1-255-0-4:2-3:true:2-3:1'
}

fn test_runtime_typed_array_fill_preserves_brand_and_coerces_seed() {
	result := run('var a = new Uint8Array([1, 2, 3]); var returned = a.fill(257, 1); a.join("-") + ":" + (a instanceof Uint8Array) + ":" + a.BYTES_PER_ELEMENT + ":" + (returned === a);',
		empty_dom(), strict_policy())
	assert result.ok
	assert result.value.display() == '1-1-1:true:1:true'
}

fn test_runtime_typed_array_copy_within_preserves_brand_seed() {
	result := run('var a = new Uint8Array([1, 2, 3, 4]); var returned = a.copyWithin(1, 0, 2); a.join("-") + ":" + (a instanceof Uint8Array) + ":" + a.BYTES_PER_ELEMENT + ":" + (returned === a);',
		empty_dom(), strict_policy())
	assert result.ok
	assert result.value.display() == '1-1-2-4:true:1:true'
}

fn test_runtime_typed_array_reverse_preserves_brand_seed() {
	result := run('var a = new Uint8Array([1, 2, 3]); var returned = a.reverse(); a.join("-") + ":" + (a instanceof Uint8Array) + ":" + a.BYTES_PER_ELEMENT + ":" + (returned === a);',
		empty_dom(), strict_policy())
	assert result.ok
	assert result.value.display() == '3-2-1:true:1:true'
}

fn test_runtime_typed_array_sort_preserves_brand_seed() {
	result := run('var a = new Uint8Array([3, 1, 2]); var returned = a.sort(); var b = new Uint8Array([1, 2, 3]); b.sort((x, y) => y - x); a.join("-") + ":" + (a instanceof Uint8Array) + ":" + b.join("-") + ":" + (returned === a);',
		empty_dom(), strict_policy())
	assert result.ok
	assert result.value.display() == '1-2-3:true:3-2-1:true'
}

fn test_runtime_typed_array_copy_by_value_methods() {
	result := run('var a = new Uint8Array([3, 1, 2]); var sorted = a.toSorted(); var desc = a.toSorted((x, y) => y - x); var reversed = a.toReversed(); var changed = a.with(-1, 258); a.join("-") + ":" + sorted.join("-") + ":" + desc.join("-") + ":" + reversed.join("-") + ":" + changed.join("-") + ":" + (changed instanceof Uint8Array);',
		empty_dom(), strict_policy())
	assert result.ok
	assert result.value.display() == '3-1-2:1-2-3:3-2-1:2-1-3:3-1-2:true'
}

fn test_runtime_typed_array_float_nan_and_default_sort_semantics() {
	result := run('var f64 = new Float64Array([NaN, undefined, 1]); var f32 = new Float32Array([NaN]); var i32 = new Int32Array([NaN]); var sorted = new Float64Array([NaN, 2, 1]).toSorted(); Number.isNaN(f64[0]) + ":" + Number.isNaN(f64[1]) + ":" + Number.isNaN(f32[0]) + ":" + i32[0] + ":" + sorted[0] + ":" + sorted[1] + ":" + Number.isNaN(sorted[2]);',
		empty_dom(), strict_policy())
	assert result.ok
	assert result.value.display() == 'true:true:true:0:1:2:true'
}

fn test_runtime_typed_array_search_methods_seed() {
	result := run('var u = new Uint8Array([1, 2, 3, 2]); var f = new Float64Array([NaN, 0, -0, 2]); var b = new BigInt64Array([BigInt("1"), BigInt("-1")]); u.includes(2, 2) + ":" + u.indexOf(2, -2) + ":" + u.lastIndexOf(2, -2) + ":" + u.includes("2") + ":" + f.includes(NaN) + ":" + f.indexOf(NaN) + ":" + f.includes(-0) + ":" + b.includes(BigInt("-1")) + ":" + b.indexOf(BigInt("1")) + ":" + b.includes(1);',
		empty_dom(), strict_policy())
	assert result.ok
	assert result.value.display() == 'true:3:1:false:true:-1:true:true:0:false'
}

fn test_runtime_typed_array_map_filter_preserve_brand_seed() {
	result := run('var a = new Uint8Array([1, 2]); var mapped = a.map((x, i, arr) => x + 255 + i + (arr instanceof Uint8Array ? 0 : 1000)); var filtered = new Uint8Array([1, 2, 3]).filter((x, i, arr) => x > 1 && arr instanceof Uint8Array); (mapped instanceof Uint8Array) + ":" + mapped.join("-") + ":" + mapped.BYTES_PER_ELEMENT + ":" + filtered.join("-") + ":" + (filtered instanceof Uint8Array);',
		empty_dom(), strict_policy())
	assert result.ok
	assert result.value.display() == 'true:0-2:1:2-3:true'
}

fn test_runtime_typed_array_set_rejects_out_of_bounds_source() {
	result := run('var a = new Uint8Array(2); a.set([1, 2, 3]);', empty_dom(), strict_policy())
	assert !result.ok
	assert result.error.contains('out of bounds')
}

fn test_runtime_typed_array_with_rejects_out_of_range_index() {
	result := run('var a = new Uint8Array([1]); a.with(1, 2);', empty_dom(), strict_policy())
	assert !result.ok
	assert result.error.contains('out of range')
}
