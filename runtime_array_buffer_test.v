module veloscript_core

fn test_runtime_array_buffer_byte_length_and_slice() {
	result := run('var b = new ArrayBuffer(4); var s = b.slice(1, 3); b.byteLength + ":" + s.byteLength + ":" + (s instanceof ArrayBuffer);',
		empty_dom(), strict_policy())
	assert result.ok
	assert result.value.display() == '4:2:true'
}

fn test_runtime_data_view_uint8_reads_and_writes() {
	result := run('var v = new DataView(new ArrayBuffer(2)); v.setUint8(0, 257); v.setUint8(1, -1); v.getUint8(0) + ":" + v.getUint8(1) + ":" + v.byteLength;',
		empty_dom(), strict_policy())
	assert result.ok
	assert result.value.display() == '1:255:2'
}

fn test_runtime_data_view_int32_endianness() {
	result := run('var a = new DataView(new ArrayBuffer(4)); a.setInt32(0, 16909060); var b = new DataView(new ArrayBuffer(4)); b.setInt32(0, 16909060, true); a.getInt32(0) + ":" + b.getInt32(0, true);',
		empty_dom(), strict_policy())
	assert result.ok
	assert result.value.display() == '16909060:16909060'
}

fn test_runtime_array_buffer_is_view() {
	result := run('var v = new DataView(new ArrayBuffer(1)); var a = new Uint8Array([1]); ArrayBuffer.isView(v) + ":" + ArrayBuffer.isView(a) + ":" + ArrayBuffer.isView(new ArrayBuffer(1));',
		empty_dom(), strict_policy())
	assert result.ok
	assert result.value.display() == 'true:true:false'
}
