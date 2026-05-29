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

fn test_runtime_typed_array_dynamic_constructor_views_share_resizable_buffer_identity() {
	source := 'var ctor = Uint16Array; var rab = new ArrayBuffer(8, {maxByteLength: 16}); var fixed = new ctor(rab, 0, 4); var tracking = new ctor(rab, 0); var writer = new ctor(rab); writer[3] = 3; var before = Array.prototype.at.call(fixed, -1) + ":" + Array.prototype.at.call(tracking, -1); rab.resize(6); before + ":" + Array.prototype.at.call(fixed, -1) + ":" + Array.prototype.at.call(tracking, -1);'
	result := run(source, empty_dom(), strict_policy())
	assert result.ok, result.error
	assert result.value.display() == '3:3:undefined:0'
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

fn test_runtime_typed_array_instances_expose_constructor_prototype() {
	source := 'var view = new BigInt64Array(new SharedArrayBuffer(8)); var proto = Object.getPrototypeOf(view); var Ctor = proto.constructor; (proto === BigInt64Array.prototype) + ":" + (new Ctor(new SharedArrayBuffer(Ctor.BYTES_PER_ELEMENT))).length + ":" + proto.BYTES_PER_ELEMENT;'
	result := run(source, empty_dom(), strict_policy())
	assert result.ok, result.error
	assert result.value.display() == 'true:1:8'
}
