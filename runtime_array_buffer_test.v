module veloscript_core

fn test_runtime_array_buffer_byte_length_and_slice() {
	result := run('var b = new ArrayBuffer(4); var s = b.slice(1, 3); b.byteLength + ":" + s.byteLength + ":" + (s instanceof ArrayBuffer);',
		empty_dom(), strict_policy())
	assert result.ok
	assert result.value.display() == '4:2:true'
}

fn test_runtime_array_buffer_transfer_resizes_and_detaches_receiver_seed() {
	result := run('var b = new ArrayBuffer(3); var moved = b.transfer(5); moved.byteLength + ":" + b.byteLength + ":" + new DataView(moved).getUint8(4) + ":" + (moved instanceof ArrayBuffer);',
		empty_dom(), strict_policy())
	assert result.ok
	assert result.value.display() == '5:0:0:true'
}

fn test_runtime_array_buffer_transfer_to_fixed_length_truncates() {
	result := run('var b = new ArrayBuffer(4); var moved = b.transferToFixedLength(2); moved.byteLength + ":" + b.byteLength;',
		empty_dom(), strict_policy())
	assert result.ok
	assert result.value.display() == '2:0'
}

fn test_runtime_array_buffer_detached_property_seed() {
	result := run('var empty = new ArrayBuffer(0); var b = new ArrayBuffer(3, {maxByteLength: 5}); var moved = b.transfer(4); empty.detached + ":" + b.detached + ":" + moved.detached + ":" + moved.byteLength + ":" + moved.resizable + ":" + moved.maxByteLength;',
		empty_dom(), strict_policy())
	assert result.ok
	assert result.value.display() == 'false:true:false:4:true:5'
}

fn test_runtime_resizable_array_buffer_resize_seed() {
	result := run('var b = new ArrayBuffer(2, {maxByteLength: 5}); var before = b.resizable + ":" + b.maxByteLength; b.resize(4); before + ":" + b.byteLength + ":" + b.maxByteLength + ":" + new DataView(b).getUint8(3);',
		empty_dom(), strict_policy())
	assert result.ok
	assert result.value.display() == 'true:5:4:5:0'
}

fn test_runtime_resizable_array_buffer_resize_coerces_new_length() {
	source := 'var log = []; var value = { valueOf: function() { log.push("valueOf"); return {}; }, toString: function() { log.push("toString"); return {}; } }; var b = new ArrayBuffer(0, {maxByteLength: 4}); var name = ""; try { b.resize(value); } catch (e) { name = e.name; } name + ":" + log.join(",");'
	result := run(source, empty_dom(), strict_policy())
	assert result.ok
	assert result.value.display() == 'TypeError:valueOf,toString'
}

fn test_runtime_resizable_array_buffer_rejects_bounds_and_fixed_resize() {
	too_small := run('new ArrayBuffer(4, {maxByteLength: 2});', empty_dom(), strict_policy())
	assert !too_small.ok
	assert too_small.error.contains('maxByteLength')
	negative := run('var name = ""; try { new ArrayBuffer(0, {maxByteLength: -1}); } catch (e) { name = e.name; } name;',
		empty_dom(), strict_policy())
	assert negative.ok
	assert negative.value.display() == 'RangeError'
	fixed := run('var b = new ArrayBuffer(2); b.resize(1);', empty_dom(), strict_policy())
	assert !fixed.ok
	assert fixed.error.contains('not resizable')
}

fn test_runtime_array_buffer_constructor_rejects_allocation_limits() {
	source := 'var a = ""; var b = ""; try { new ArrayBuffer(9007199254740991); } catch (e) { a = e.name; } try { new ArrayBuffer(-1); } catch (e) { b = e.name; } var c = new ArrayBuffer(-0.9).byteLength; a + ":" + b + ":" + c;'
	result := run(source, empty_dom(), strict_policy())
	assert result.ok
	assert result.value.display() == 'RangeError:RangeError:0'
}

fn test_runtime_data_view_uint8_reads_and_writes() {
	result := run('var v = new DataView(new ArrayBuffer(2)); v.setUint8(0, 257); v.setUint8(1, -1); v.getUint8(0) + ":" + v.getUint8(1) + ":" + v.byteLength;',
		empty_dom(), strict_policy())
	assert result.ok
	assert result.value.display() == '1:255:2'
}

fn test_runtime_data_view_int8_reads_and_writes() {
	result := run('var v = new DataView(new ArrayBuffer(2)); v.setInt8(0, -1); v.setInt8(1, 128); v.getInt8(0) + ":" + v.getUint8(0) + ":" + v.getInt8(1) + ":" + v.getUint8(1);',
		empty_dom(), strict_policy())
	assert result.ok
	assert result.value.display() == '-1:255:-128:128'
}

fn test_runtime_data_view_int32_endianness() {
	result := run('var a = new DataView(new ArrayBuffer(4)); a.setInt32(0, 16909060); var b = new DataView(new ArrayBuffer(4)); b.setInt32(0, 16909060, true); a.getInt32(0) + ":" + b.getInt32(0, true);',
		empty_dom(), strict_policy())
	assert result.ok
	assert result.value.display() == '16909060:16909060'
}

fn test_runtime_data_view_uint32_endianness() {
	result := run('var a = new DataView(new ArrayBuffer(4)); a.setUint32(0, 16909060); a.getUint32(0) + ":" + a.getUint32(0, true) + ":" + a.getUint8(0) + ":" + a.getUint8(1) + ":" + a.getUint8(2) + ":" + a.getUint8(3);',
		empty_dom(), strict_policy())
	assert result.ok
	assert result.value.display() == '16909060:67305985:1:2:3:4'
}

fn test_runtime_data_view_uint32_rejects_out_of_range() {
	result := run('var v = new DataView(new ArrayBuffer(4)); v.getUint32(1);', empty_dom(),
		strict_policy())
	assert !result.ok
	assert result.error == 'DataView offset out of range'
}

fn test_runtime_data_view_float32_reads_and_writes() {
	result := run('var v = new DataView(new ArrayBuffer(4)); v.setFloat32(0, 1.5); v.getFloat32(0) + ":" + v.getUint8(0) + ":" + v.getUint8(1) + ":" + v.getUint8(2) + ":" + v.getUint8(3);',
		empty_dom(), strict_policy())
	assert result.ok
	assert result.value.display() == '1.5:63:192:0:0'
}

fn test_runtime_data_view_float16_reads_and_writes() {
	result := run('var v = new DataView(new ArrayBuffer(2)); v.setFloat16(0, 1.5); v.getFloat16(0) + ":" + v.getUint8(0) + ":" + v.getUint8(1);',
		empty_dom(), strict_policy())
	assert result.ok
	assert result.value.display() == '1.5:62:0'
}

fn test_runtime_data_view_float64_reads_and_writes() {
	result := run('var a = new DataView(new ArrayBuffer(8)); a.setFloat64(0, -0, true); var b = new DataView(new ArrayBuffer(8)); b.setFloat64(0, 1.5); Object.is(a.getFloat64(0, true), -0) + ":" + a.getUint8(7) + ":" + b.getFloat64(0) + ":" + b.getUint8(0) + ":" + b.getUint8(1);',
		empty_dom(), strict_policy())
	assert result.ok
	assert result.value.display() == 'true:128:1.5:63:248'
}

fn test_runtime_data_view_bigint64_reads_and_writes() {
	result := run('var v = new DataView(new ArrayBuffer(8)); v.setBigInt64(0, BigInt("-1")); v.getBigInt64(0) + ":" + v.getBigUint64(0) + ":" + v.getUint8(0) + ":" + v.getUint8(7);',
		empty_dom(), strict_policy())
	assert result.ok
	assert result.value.display() == '-1:18446744073709551615:255:255'
}

fn test_runtime_data_view_biguint64_little_endian() {
	result := run('var v = new DataView(new ArrayBuffer(8)); v.setBigUint64(0, BigInt("72623859790382856"), true); v.getBigUint64(0, true) + ":" + v.getBigUint64(0) + ":" + v.getUint8(0) + ":" + v.getUint8(7);',
		empty_dom(), strict_policy())
	assert result.ok
	assert result.value.display() == '72623859790382856:578437695752307201:8:1'
}

fn test_runtime_data_view_float64_rejects_out_of_range() {
	result := run('var v = new DataView(new ArrayBuffer(8)); v.getFloat64(1);', empty_dom(),
		strict_policy())
	assert !result.ok
	assert result.error == 'DataView offset out of range'
}

fn test_runtime_data_view_uint16_int16_endianness() {
	result := run('var a = new DataView(new ArrayBuffer(4)); a.setUint16(0, 258); a.setInt16(2, -2, true); a.getUint16(0) + ":" + a.getUint16(0, true) + ":" + a.getInt16(2, true) + ":" + a.getUint8(2) + ":" + a.getUint8(3);',
		empty_dom(), strict_policy())
	assert result.ok
	assert result.value.display() == '258:513:-2:254:255'
}

fn test_runtime_data_view_u16_helpers_write_bytes() {
	mut bytes := [number_value(0), number_value(0)]
	write_u16_bytes(mut bytes, 0, 258, false)!
	assert bytes[0].display() == '1'
	assert bytes[1].display() == '2'
}

fn test_runtime_data_view_constructor_offset_and_length() {
	result := run('var v = new DataView(new ArrayBuffer(8), 2, 4); v.setUint8(3, 255); v.byteOffset + ":" + v.byteLength + ":" + v.getUint8(3);',
		empty_dom(), strict_policy())
	assert result.ok
	assert result.value.display() == '2:4:255'
}

fn test_runtime_data_view_exposes_source_buffer() {
	result := run('var buffer = new ArrayBuffer(8); var view = new DataView(buffer, 2, 4); view.setUint8(0, 7); view.buffer.byteLength + ":" + view.byteOffset + ":" + view.byteLength + ":" + view.buffer.detached;',
		empty_dom(), strict_policy())
	assert result.ok
	assert result.value.display() == '8:2:4:false'
}

fn test_runtime_data_view_constructor_rejects_out_of_range_view() {
	result := run('new DataView(new ArrayBuffer(4), 3, 2);', empty_dom(), strict_policy())
	assert !result.ok
	assert result.error == 'DataView offset out of range'
}

fn test_runtime_data_view_constructor_rejects_detached_array_buffer() {
	result := run('var b = new ArrayBuffer(2); b.transfer(); new DataView(b);', empty_dom(),
		strict_policy())
	assert !result.ok
	assert result.error == 'ArrayBuffer is detached'
}

fn test_runtime_data_view_rejects_out_of_range_uint8_write() {
	result := run('var v = new DataView(new ArrayBuffer(4), 1, 2); v.setUint8(2, 1);', empty_dom(),
		strict_policy())
	assert !result.ok
	assert result.error == 'DataView offset out of range'
}

fn test_runtime_data_view_offsets_coerce_nan_to_zero() {
	result := run('var v = new DataView(new ArrayBuffer(2)); v.setUint8(undefined, 7); v.getUint8(Number("x"));',
		empty_dom(), strict_policy())
	assert result.ok
	assert result.value.display() == '7'
}

fn test_runtime_array_buffer_is_view() {
	result := run('var v = new DataView(new ArrayBuffer(1)); var a = new Uint8Array([1]); ArrayBuffer.isView(v) + ":" + ArrayBuffer.isView(a) + ":" + ArrayBuffer.isView(new ArrayBuffer(1));',
		empty_dom(), strict_policy())
	assert result.ok
	assert result.value.display() == 'true:true:false'
}

fn test_runtime_array_buffer_is_view_metadata() {
	source := 'var name = Object.getOwnPropertyDescriptor(ArrayBuffer.isView, "name"); var length = Object.getOwnPropertyDescriptor(ArrayBuffer.isView, "length"); name.value + ":" + name.writable + ":" + name.enumerable + ":" + name.configurable + ":" + length.value + ":" + length.writable + ":" + length.enumerable + ":" + length.configurable;'
	result := run(source, empty_dom(), strict_policy())
	assert result.ok
	assert result.value.display() == 'isView:false:false:true:1:false:false:true'
}

fn test_runtime_array_buffer_species_getter_returns_this() {
	source := 'var thisVal = {}; var accessor = Object.getOwnPropertyDescriptor(ArrayBuffer, Symbol.species).get; accessor.call(thisVal) === thisVal;'
	result := run(source, empty_dom(), strict_policy())
	assert result.ok
	assert result.value.display() == 'true'
}

fn test_runtime_array_buffer_species_accessor_is_configurable() {
	source := 'var desc = Object.getOwnPropertyDescriptor(ArrayBuffer, Symbol.species); var deleted = delete ArrayBuffer[Symbol.species]; desc.configurable + ":" + deleted + ":" + Object.hasOwn(ArrayBuffer, Symbol.species);'
	result := run(source, empty_dom(), strict_policy())
	assert result.ok
	assert result.value.display() == 'true:true:false'
}

fn test_runtime_array_buffer_prototype_detached_getter_metadata() {
	source := 'var desc = Object.getOwnPropertyDescriptor(ArrayBuffer.prototype, "detached"); var buffer = new ArrayBuffer(0); desc.get.name + ":" + desc.get.length + ":" + Object.getOwnPropertyDescriptor(desc.get, "name").writable + ":" + Object.getOwnPropertyDescriptor(desc.get, "length").writable + ":" + desc.get.call(buffer);'
	result := run(source, empty_dom(), strict_policy())
	assert result.ok
	assert result.value.display() == 'get detached:0:false:false:false'
}

fn test_runtime_array_buffer_prototype_symbol_to_string_tag_metadata() {
	source := 'var desc = Object.getOwnPropertyDescriptor(ArrayBuffer.prototype, Symbol.toStringTag); ArrayBuffer.prototype[Symbol.toStringTag] + ":" + desc.writable + ":" + desc.enumerable + ":" + desc.configurable;'
	result := run(source, empty_dom(), strict_policy())
	assert result.ok
	assert result.value.display() == 'ArrayBuffer:false:false:true'
}

fn test_runtime_array_buffer_prototype_getters_throw_type_error_for_invalid_receivers() {
	source := 'var getter = Object.getOwnPropertyDescriptor(ArrayBuffer.prototype, "maxByteLength").get; var caught = 0; for (var value of [undefined, null, 42, "1", true, false, Symbol("s")]) { try { getter.call(value); } catch (e) { if (e.name === "TypeError") caught += 1; } } caught;'
	result := run(source, empty_dom(), strict_policy())
	assert result.ok
	assert result.value.display() == '7'
}

fn test_runtime_array_buffer_prototype_getters_reject_shared_array_buffer() {
	source := 'var sab = new SharedArrayBuffer(4); var max = Object.getOwnPropertyDescriptor(ArrayBuffer.prototype, "maxByteLength"); var resizable = Object.getOwnPropertyDescriptor(ArrayBuffer.prototype, "resizable"); var caught = 0; try { max.get.call(sab); } catch (e) { if (e.name === "TypeError") caught += 1; } Object.defineProperties(sab, { maxByteLength: max, resizable: resizable }); try { sab.maxByteLength; } catch (e) { if (e.name === "TypeError") caught += 1; } try { sab.resizable; } catch (e) { if (e.name === "TypeError") caught += 1; } caught;'
	result := run(source, empty_dom(), strict_policy())
	assert result.ok
	assert result.value.display() == '3'
}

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

fn test_runtime_array_buffer_slice_to_immutable_rejects_test262_detached_receiver() {
	source := 'var calls = 0; var b = new ArrayBuffer(4); var start = { valueOf(){ calls += 1; return 0; } }; $262.detachArrayBuffer(b); var caught = false; try { b.sliceToImmutable(start, 1); } catch (e) { caught = e.name === "TypeError"; } caught + ":" + calls + ":" + Object.getOwnPropertyDescriptor(ArrayBuffer.prototype, "detached").get.call(b);'
	result := run(source, empty_dom(), strict_policy())
	assert result.ok
	assert result.value.display() == 'true:0:true'
}

fn test_runtime_array_buffer_slice_result_has_standard_prototype() {
	source := 'var b = new ArrayBuffer(8); b.constructor = undefined; Object.getPrototypeOf(b.slice()) === ArrayBuffer.prototype;'
	result := run(source, empty_dom(), strict_policy())
	assert result.ok
	assert result.value.display() == 'true'
}

fn test_runtime_array_buffer_slice_rejects_nonconstructor_species() {
	source := 'var b = new ArrayBuffer(8); var species = { marker: 123 }; b.constructor = species; var marker = b.constructor.marker; var a = false; var c = false; species[Symbol.species] = {}; try { b.slice(); } catch (e) { a = e.name === "TypeError"; } species[Symbol.species] = Function.prototype; try { b.slice(); } catch (e) { c = e.name === "TypeError"; } marker + ":" + a + ":" + c;'
	result := run(source, empty_dom(), strict_policy())
	assert result.ok
	assert result.value.display() == '123:true:true'
}

fn test_runtime_array_buffer_reflect_construct_uses_new_target_realm_prototype() {
	source := 'var other = $262.createRealm().global; var C = new other.Function(); C.prototype = null; var o = Reflect.construct(ArrayBuffer, [], C); typeof C + ":" + o.byteLength + ":" + (Object.getPrototypeOf(o) === other.ArrayBuffer.prototype);'
	result := run(source, empty_dom(), strict_policy())
	assert result.ok
	assert result.value.display() == 'function:0:true'
}

fn test_runtime_array_buffer_reflect_construct_uses_new_target_prototype_accessor() {
	source := 'var first = Reflect.construct(ArrayBuffer, [8], Object); var newTarget = function() {}.bind(null); Object.defineProperty(newTarget, "prototype", { get: function() { return Array.prototype; } }); var second = Reflect.construct(ArrayBuffer, [16], newTarget); (Object.getPrototypeOf(first) === Object.prototype) + ":" + (Object.getPrototypeOf(second) === Array.prototype);'
	result := run(source, empty_dom(), strict_policy())
	assert result.ok
	assert result.value.display() == 'true:true'
}

fn test_runtime_array_buffer_slice_rejects_detached_receiver() {
	source := 'var b = new ArrayBuffer(4); b.transferToFixedLength(5); var direct = false; var detached = b.detached; try { b.slice(); } catch (e) { direct = e.name === "TypeError"; } var viaCall = false; try { ArrayBuffer.prototype.slice.call(b); } catch (e) { viaCall = e.name === "TypeError"; } detached + ":" + direct + ":" + viaCall;'
	result := run(source, empty_dom(), strict_policy())
	assert result.ok
	assert result.value.display() == 'true:true:true'
}

fn test_runtime_array_buffer_transfer_copies_uint8_view_writes() {
	source := 'var source = new ArrayBuffer(4); var sourceArray = new Uint8Array(source); sourceArray[0] = 1; sourceArray[1] = 2; sourceArray[2] = 3; sourceArray[3] = 4; var dest = source.transferToFixedLength(5); new Uint8Array(dest).join("-") + ":" + source.detached;'
	result := run(source, empty_dom(), strict_policy())
	assert result.ok
	assert result.value.display() == '1-2-3-4-0:true'
}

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
