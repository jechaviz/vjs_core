module veloscript_core

fn test_runtime_typed_array_copy_within_preserves_brand_seed() {
	result := run('var a = new Uint8Array([1, 2, 3, 4]); var returned = a.copyWithin(1, 0, 2); a.join("-") + ":" + (a instanceof Uint8Array) + ":" + a.BYTES_PER_ELEMENT + ":" + (returned === a);',
		empty_dom(), strict_policy())
	assert result.ok, result.error
	assert result.value.display() == '1-1-2-4:true:1:true'
}

fn test_runtime_typed_array_copy_within_respects_byte_offset_buffer() {
	source := 'function makeArrayBuffer(TA, arr) { return new TA(arr).buffer; } function copyIntoArrayBuffer(destBuffer, srcBuffer) { var destView = new Uint8Array(destBuffer); var srcView = new Uint8Array(srcBuffer); for (var i = 0; i < srcView.length; i++) destView[i] = srcView[i]; return destBuffer; } function makeResizableArrayBuffer(TA, arr) { var fixed = makeArrayBuffer(TA, arr); var resizable = new ArrayBuffer(fixed.byteLength, { maxByteLength: fixed.byteLength * 2 }); return copyIntoArrayBuffer(resizable, fixed); } function makeGrownArrayBuffer(TA, arr) { var fixed = makeArrayBuffer(TA, arr); var grown = new ArrayBuffer(Math.floor(fixed.byteLength / 2), { maxByteLength: fixed.byteLength }); grown.resize(fixed.byteLength); return copyIntoArrayBuffer(grown, fixed); } function makeShrunkArrayBuffer(TA, arr) { var fixed = makeArrayBuffer(TA, arr); var shrunk = new ArrayBuffer(fixed.byteLength * 2, { maxByteLength: fixed.byteLength * 2 }); copyIntoArrayBuffer(shrunk, fixed); shrunk.resize(fixed.byteLength); return shrunk; } var out = []; [Uint8Array, Uint16Array, Float32Array].forEach(function(TA) { [function(TA, arr){ return arr; }, makeArrayBuffer, makeResizableArrayBuffer, makeGrownArrayBuffer, makeShrunkArrayBuffer].forEach(function(factory) { var ta = new TA(factory(TA, [0, 1, 2, 3])); var copied = new TA(ta.buffer, TA.BYTES_PER_ELEMENT).copyWithin(2, 0); out.push(copied.join("-") + "/" + ta.join("-")); }); }); out.join(":");'
	result := run(source, empty_dom(), strict_policy())
	assert result.ok, result.error
	assert result.value.display() == '1-2-1/0-1-2-1:1-2-1/0-1-2-1:1-2-1/0-1-2-1:1-2-1/0-1-2-1:1-2-1/0-1-2-1:1-2-1/0-1-2-1:1-2-1/0-1-2-1:1-2-1/0-1-2-1:1-2-1/0-1-2-1:1-2-1/0-1-2-1:1-2-1/0-1-2-1:1-2-1/0-1-2-1:1-2-1/0-1-2-1:1-2-1/0-1-2-1:1-2-1/0-1-2-1'
}

fn test_runtime_typed_array_copy_within_rechecks_detached_after_coercion() {
	source := 'var ta = new Uint8Array([0, 1, 2, 3]); function detachAndReturnIndex() { $262.detachArrayBuffer(ta.buffer); return 1; } var caught = ""; try { ta.copyWithin(0, { valueOf: detachAndReturnIndex }, 3); } catch (e) { caught = e.name; } caught;'
	result := run(source, empty_dom(), strict_policy())
	assert result.ok, result.error
	assert result.value.display() == 'TypeError'
}
