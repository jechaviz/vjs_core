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
	assert result.error == 'uncaught RangeError: DataView offset out of range'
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

fn test_runtime_data_view_float16_prototype_metadata_and_call_writeback() {
	source := 'var v = new DataView(new ArrayBuffer(2)); var fn = DataView.prototype.setFloat16; fn.call(v, 0, 1.5); fn.length + ":" + fn.name + ":" + v.getFloat16(0);'
	result := run(source, empty_dom(), strict_policy())
	assert result.ok, result.error
	assert result.value.display() == '2:setFloat16:1.5'
}

fn test_runtime_data_view_float16_detached_and_range_throw_js_errors() {
	source := 'var b = new ArrayBuffer(2); var v = new DataView(b); var names = []; $262.detachArrayBuffer(b); try { v.getFloat16(0); } catch (e) { names.push(e.name); } try { DataView.prototype.getFloat16.call(v, 2); } catch (e) { names.push(e.name); } names.join(":");'
	result := run(source, empty_dom(), strict_policy())
	assert result.ok, result.error
	assert result.value.display() == 'TypeError:TypeError'
}

fn test_runtime_data_view_float16_range_and_immutable_set_order() {
	source := 'var range = ""; try { new DataView(new ArrayBuffer(2)).setFloat16(1, 1); } catch (e) { range = e.name; } var calls = 0; var view = new DataView((new ArrayBuffer(2)).transferToImmutable()); try { view.setFloat16({ valueOf(){ calls += 1; return 0; } }, { valueOf(){ calls += 10; return 1; } }); } catch (e) { range += ":" + e.name; } range + ":" + calls;'
	result := run(source, empty_dom(), strict_policy())
	assert result.ok, result.error
	assert result.value.display() == 'RangeError:TypeError:0'
}

fn test_runtime_data_view_writes_alias_underlying_buffer_offsets() {
	source := 'var buffer = new ArrayBuffer(8); var first = new DataView(buffer); first.setUint8(4, 75); first.setUint8(5, 75); first.setUint8(6, 76); first.setUint8(7, 77); var second = new DataView(buffer, 4); second.getFloat16(0, false) + ":" + second.getFloat16(2, true);'
	result := run(source, empty_dom(), strict_policy())
	assert result.ok, result.error
	assert result.value.display() == '14.5859375:21.1875'
}

fn test_runtime_data_view_reads_shared_array_buffer_storage() {
	source := 'var buffer = new SharedArrayBuffer(4); var view = new DataView(buffer); view.setUint8(0, 1); view.setUint8(1, 2); view.setUint8(2, 3); view.setUint8(3, 4); view.getInt32(0) + ":" + view.getInt32(0, true);'
	result := run(source, empty_dom(), strict_policy())
	assert result.ok, result.error
	assert result.value.display() == '16909060:67305985'
}

fn test_runtime_data_view_constructor_metadata_and_internal_accessors() {
	source := 'var buffer = new ArrayBuffer(4); var view = new DataView(buffer, 1); DataView.length + ":" + DataView.name + ":" + view.hasOwnProperty("byteLength") + ":" + view.byteLength + ":" + view.byteOffset + ":" + (view.buffer === buffer) + ":" + (view.constructor === DataView);'
	result := run(source, empty_dom(), strict_policy())
	assert result.ok, result.error
	assert result.value.display() == '1:DataView:false:3:1:true:true'
}

fn test_runtime_data_view_reflect_construct_uses_custom_prototype() {
	source := 'function C() {} var proto = {}; C.prototype = proto; var view = Reflect.construct(DataView, [new ArrayBuffer(2), 0], C); (Object.getPrototypeOf(view) === proto) + ":" + (view.constructor === Object);'
	result := run(source, empty_dom(), strict_policy())
	assert result.ok, result.error
	assert result.value.display() == 'true:true'
}

fn test_runtime_data_view_detached_and_resizable_accessors() {
	source := 'var detached = ""; var b = new ArrayBuffer(1); var d = new DataView(b); $262.detachArrayBuffer(b); try { d.byteLength; } catch (e) { detached = e.name; } var r = new ArrayBuffer(4, {maxByteLength: 5}); var view = new DataView(r, 1); var before = view.byteLength; r.resize(5); var grown = view.byteLength; r.resize(3); detached + ":" + before + ":" + grown + ":" + view.byteLength;'
	result := run(source, empty_dom(), strict_policy())
	assert result.ok, result.error
	assert result.value.display() == 'TypeError:3:4:2'
}

fn test_runtime_data_view_prototype_setters_write_back_receiver() {
	source := 'var buffer = new ArrayBuffer(4); var view = new DataView(buffer); DataView.prototype.setUint8.call(view, 0, 257); DataView.prototype.setUint16.call(view, 1, 258); view.getUint8(0) + ":" + view.getUint16(1) + ":" + DataView.prototype.setUint8.length;'
	result := run(source, empty_dom(), strict_policy())
	assert result.ok, result.error
	assert result.value.display() == '1:258:2'
}

fn test_runtime_data_view_setters_use_numeric_wrapping_and_js_range() {
	source := 'var buffer = new ArrayBuffer(2); var view = new DataView(buffer); var caught = ""; view.setUint8(0, 4294967295); view.setUint16(0, 4294967295, true); try { view.setUint8(Infinity, 1); } catch (e) { caught = e.name; } view.getUint8(0) + ":" + view.getUint16(0, true) + ":" + caught;'
	result := run(source, empty_dom(), strict_policy())
	assert result.ok, result.error
	assert result.value.display() == '255:65535:RangeError'
}
