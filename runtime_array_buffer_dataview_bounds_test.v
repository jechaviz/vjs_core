module veloscript_core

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
	assert result.error == 'uncaught RangeError: DataView offset out of range'
}

fn test_runtime_data_view_constructor_rejects_detached_array_buffer() {
	result := run('var b = new ArrayBuffer(2); b.transfer(); new DataView(b);', empty_dom(),
		strict_policy())
	assert !result.ok
	assert result.error == 'uncaught TypeError: ArrayBuffer is detached'
}
