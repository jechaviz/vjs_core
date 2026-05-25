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

fn test_runtime_array_buffer_reflect_construct_validates_max_length_before_new_target_prototype() {
	source := 'var newTarget = Object.defineProperty(function(){}.bind(null), "prototype", { get: function() { throw new Test262Error(); } }); var caught = ""; try { Reflect.construct(ArrayBuffer, [10, {maxByteLength: 0}], newTarget); } catch (e) { caught = e.name + ":" + (e.constructor === RangeError); } caught;'
	result := run(source, empty_dom(), strict_policy())
	assert result.ok, result.error
	assert result.value.display() == 'RangeError:true'
}
