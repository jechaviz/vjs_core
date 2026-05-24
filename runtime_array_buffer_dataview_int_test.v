module veloscript_core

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
