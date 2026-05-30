module veloscript_core

fn test_runtime_data_view_rejects_out_of_range_uint8_write() {
	result := run('var v = new DataView(new ArrayBuffer(4), 1, 2); v.setUint8(2, 1);', empty_dom(),
		strict_policy())
	assert !result.ok
	assert result.error == 'uncaught RangeError: DataView offset out of range'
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

fn test_runtime_array_buffer_is_view_accepts_empty_data_view_subclass() {
	source := 'class DV extends DataView {} var sample = new DV(new ArrayBuffer(1), 0, 0); ArrayBuffer.isView(sample);'
	result := run(source, empty_dom(), strict_policy())
	assert result.ok, result.error
	assert result.value.display() == 'true'
}

fn test_runtime_array_buffer_is_view_accepts_empty_typed_array_subclass() {
	source := 'class TA extends Uint8Array {} var sample = new TA(0); ArrayBuffer.isView(sample);'
	result := run(source, empty_dom(), strict_policy())
	assert result.ok, result.error
	assert result.value.display() == 'true'
}

fn test_runtime_array_buffer_subclasses_delegate_to_native_super() {
	source := 'class BufferA extends ArrayBuffer { constructor() { super(...arguments); } } class BufferB extends SharedArrayBuffer {} var a = new BufferA(4); var b = new BufferB(8); a.byteLength + ":" + b.byteLength + ":" + (Object.getPrototypeOf(a) === BufferA.prototype) + ":" + (Object.getPrototypeOf(b) === BufferB.prototype);'
	result := run(source, empty_dom(), strict_policy())
	assert result.ok, result.error
	assert result.value.display() == '4:8:true:true'
}

fn test_runtime_typed_array_from_typed_array_uses_default_array_buffer() {
	source := 'class GrossBuffer extends ArrayBuffer { constructor() { super(...arguments); } static get [Symbol.species]() { throw new Test262Error("unreachable"); } } var gross = new GrossBuffer(16); var grossTA = new Uint8Array(gross); var mysteryTA = new Int8Array(grossTA); (mysteryTA.buffer.__proto__ === ArrayBuffer.prototype) + ":" + (mysteryTA.buffer.constructor === ArrayBuffer);'
	result := run(source, empty_dom(), strict_policy())
	assert result.ok, result.error
	assert result.value.display() == 'true:true'
}

fn test_runtime_array_buffer_is_view_metadata() {
	source := 'var name = Object.getOwnPropertyDescriptor(ArrayBuffer.isView, "name"); var length = Object.getOwnPropertyDescriptor(ArrayBuffer.isView, "length"); name.value + ":" + name.writable + ":" + name.enumerable + ":" + name.configurable + ":" + length.value + ":" + length.writable + ":" + length.enumerable + ":" + length.configurable;'
	result := run(source, empty_dom(), strict_policy())
	assert result.ok
	assert result.value.display() == 'isView:false:false:true:1:false:false:true'
}

fn test_runtime_array_buffer_constructor_length_metadata() {
	source := 'var d = Object.getOwnPropertyDescriptor(ArrayBuffer, "length"); d.value + ":" + d.writable + ":" + d.enumerable + ":" + d.configurable + ":" + Object.hasOwn(ArrayBuffer, "length");'
	result := run(source, empty_dom(), strict_policy())
	assert result.ok, result.error
	assert result.value.display() == '1:false:false:true:true'
}

fn test_runtime_array_buffer_constructor_name_metadata() {
	source := 'var d = Object.getOwnPropertyDescriptor(ArrayBuffer, "name"); ArrayBuffer.name + ":" + d.writable + ":" + d.enumerable + ":" + d.configurable;'
	result := run(source, empty_dom(), strict_policy())
	assert result.ok, result.error
	assert result.value.display() == 'ArrayBuffer:false:false:true'
}

fn test_runtime_array_buffer_call_requires_new() {
	source := 'var caught = ""; try { ArrayBuffer(10); } catch (e) { caught = e.name; } caught;'
	result := run(source, empty_dom(), strict_policy())
	assert result.ok, result.error
	assert result.value.display() == 'TypeError'
}

fn test_runtime_array_buffer_alias_constructs_with_new() {
	source := 'var C = ArrayBuffer; var ab = new C(3); ab.byteLength;'
	result := run(source, empty_dom(), strict_policy())
	assert result.ok, result.error
	assert result.value.display() == '3'
}

fn test_runtime_array_buffer_detached_byte_length_is_zero() {
	source := 'var ab = new ArrayBuffer(1); $262.detachArrayBuffer(ab); ab.byteLength + ":" + ab.maxByteLength;'
	result := run(source, empty_dom(), strict_policy())
	assert result.ok, result.error
	assert result.value.display() == '0:0'
}

fn test_runtime_array_buffer_immutable_getter_metadata() {
	source := 'var getter = Object.getOwnPropertyDescriptor(ArrayBuffer.prototype, "immutable").get; var bad = ""; try { getter.call(1); } catch (e) { bad = e.name; } typeof getter + ":" + bad;'
	result := run(source, empty_dom(), strict_policy())
	assert result.ok, result.error
	assert result.value.display() == 'function:TypeError'
}

fn test_runtime_array_buffer_immutable_getter_returns_boolean_slot() {
	source := 'var ab = new ArrayBuffer(1); var iab = ab.transferToImmutable(); $262.detachArrayBuffer(ab); ab.immutable + ":" + iab.immutable;'
	result := run(source, empty_dom(), strict_policy())
	assert result.ok, result.error
	assert result.value.display() == 'false:true'
}

fn test_runtime_array_buffer_species_getter_returns_this() {
	source := 'var thisVal = {}; var accessor = Object.getOwnPropertyDescriptor(ArrayBuffer, Symbol.species).get; accessor.call(thisVal) === thisVal;'
	result := run(source, empty_dom(), strict_policy())
	assert result.ok
	assert result.value.display() == 'true'
}

fn test_runtime_array_buffer_reflect_construct_reads_new_target_prototype_before_allocation() {
	source := 'function DummyError() {} var newTarget = function() {}.bind(null); Object.defineProperty(newTarget, "prototype", { get: function() { throw new DummyError(); } }); var caught = ""; try { Reflect.construct(ArrayBuffer, [7 * 1125899906842624], newTarget); } catch (e) { caught = e.name + ":" + (e instanceof DummyError); } caught;'
	result := run(source, empty_dom(), strict_policy())
	assert result.ok, result.error
	assert result.value.display() == 'undefined:true'
}
