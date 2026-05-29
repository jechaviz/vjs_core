module veloscript_core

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

fn test_runtime_data_view_bigint64_setter_uses_to_bigint_order() {
	source := 'var missing = ""; try { new DataView(new ArrayBuffer(8)).setBigInt64(0); } catch (e) { missing = e.name; } var b = new ArrayBuffer(8); var view = new DataView(b); var poisoned = { valueOf: function(){ throw new Error("poisoned"); } }; var order = ""; $262.detachArrayBuffer(b); try { view.setBigInt64(0, poisoned); } catch (e) { order = e.name; } var range = ""; try { BigInt(1.5); } catch (e) { range = e.name; } missing + ":" + order + ":" + range;'
	result := run(source, empty_dom(), strict_policy())
	assert result.ok, result.error
	assert result.value.display() == 'TypeError:Error:RangeError'
}

fn test_runtime_data_view_float64_rejects_out_of_range() {
	result := run('var v = new DataView(new ArrayBuffer(8)); v.getFloat64(1);', empty_dom(),
		strict_policy())
	assert !result.ok
	assert result.error == 'uncaught RangeError: DataView offset out of range'
}

fn test_runtime_data_view_uint16_int16_endianness() {
	result := run('var a = new DataView(new ArrayBuffer(4)); a.setUint16(0, 258); a.setInt16(2, -2, true); a.getUint16(0) + ":" + a.getUint16(0, true) + ":" + a.getInt16(2, true) + ":" + a.getUint8(2) + ":" + a.getUint8(3);',
		empty_dom(), strict_policy())
	assert result.ok
	assert result.value.display() == '258:513:-2:254:255'
}
