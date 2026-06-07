module veloscript_core

fn test_runtime_array_copy_within_call_updates_resizable_typed_array_buffer() {
	source := 'var rab = new ArrayBuffer(4, {maxByteLength: 8}); var fixed = new Uint8Array(rab, 0, 4); var fixedOffset = new Uint8Array(rab, 2, 2); var tracking = new Uint8Array(rab, 0); var trackingOffset = new Uint8Array(rab, 2); var write = new Uint8Array(rab); for (var i = 0; i < 4; i++) write[i] = i; Array.prototype.copyWithin.call(fixed, 0, 2); var a = Array.from(fixed).join("-"); for (var i = 0; i < 4; i++) write[i] = i; Array.prototype.copyWithin.call(fixedOffset, 0, 1); var b = Array.from(fixedOffset).join("-"); for (var i = 0; i < 4; i++) write[i] = i; Array.prototype.copyWithin.call(tracking, 0, 2); var c = Array.from(tracking).join("-"); Array.prototype.copyWithin.call(trackingOffset, 0, 1); var d = Array.from(trackingOffset).join("-"); a + ":" + b + ":" + c + ":" + d;'
	result := run(source, empty_dom(), strict_policy())
	assert result.ok
	assert result.value.display() == '2-3-2-3:3-3:2-3-2-3:3-3'
}

fn test_runtime_array_copy_within_call_tracks_resizable_typed_array_shrink() {
	source := 'var rab = new ArrayBuffer(4, {maxByteLength: 8}); var fixed = new Uint8Array(rab, 0, 4); var fixedOffset = new Uint8Array(rab, 2, 2); var tracking = new Uint8Array(rab, 0); var trackingOffset = new Uint8Array(rab, 2); var write = new Uint8Array(rab); rab.resize(3); for (var i = 0; i < 3; i++) write[i] = i; var a = Array.from(fixed).join("-") + "/" + Array.from(fixedOffset).join("-"); Array.prototype.copyWithin.call(fixed, 0, 1); Array.prototype.copyWithin.call(fixedOffset, 0, 1); var b = Array.from(fixed).join("-") + "/" + Array.from(fixedOffset).join("-"); var c = Array.from(tracking).join("-"); Array.prototype.copyWithin.call(tracking, 0, 1); var d = Array.from(tracking).join("-"); Array.prototype.copyWithin.call(trackingOffset, 0, 1); var e = Array.from(trackingOffset).join("-"); a + ":" + b + ":" + c + ":" + d + ":" + e;'
	result := run(source, empty_dom(), strict_policy())
	assert result.ok
	assert result.value.display() == '/:/:0-1-2:1-2-2:2'
}

fn test_runtime_array_copy_within_call_tracks_resizable_typed_array_grow() {
	source := 'var rab = new ArrayBuffer(4, {maxByteLength: 8}); var fixed = new Uint8Array(rab, 0, 4); var fixedOffset = new Uint8Array(rab, 2, 2); var tracking = new Uint8Array(rab, 0); var trackingOffset = new Uint8Array(rab, 2); var write = new Uint8Array(rab); rab.resize(6); for (var i = 0; i < 6; i++) write[i] = i; Array.prototype.copyWithin.call(fixed, 0, 2); var a = Array.from(fixed).join("-"); for (var i = 0; i < 6; i++) write[i] = i; Array.prototype.copyWithin.call(fixedOffset, 0, 1); var b = Array.from(fixedOffset).join("-"); for (var i = 0; i < 6; i++) write[i] = i; Array.prototype.copyWithin.call(tracking, 0, 2); var c = Array.from(tracking).join("-"); for (var i = 0; i < 6; i++) write[i] = i; Array.prototype.copyWithin.call(trackingOffset, 0, 1); var d = Array.from(trackingOffset).join("-"); a + ":" + b + ":" + c + ":" + d;'
	result := run(source, empty_dom(), strict_policy())
	assert result.ok
	assert result.value.display() == '2-3-2-3:3-3:2-3-4-5-4-5:3-4-5-5'
}

fn test_runtime_array_copy_within_uses_static_typed_array_element_size() {
	source := 'var out = ""; var ctors = [Int16Array]; for (var ctor of ctors) { var rab = new ArrayBuffer(4 * ctor.BYTES_PER_ELEMENT, {maxByteLength: 8 * ctor.BYTES_PER_ELEMENT}); var fixed = new ctor(rab, 0, 4); var write = new ctor(rab); for (var i = 0; i < 4; i++) write[i] = i; Array.prototype.copyWithin.call(fixed, 0, 2); out = fixed.length + ":" + Array.from(fixed).join("-") + ":" + ctor.BYTES_PER_ELEMENT; } out;'
	result := run(source, empty_dom(), strict_policy())
	assert result.ok
	assert result.value.display() == '4:2-3-2-3:2'
}

fn test_runtime_array_copy_within_noop_preserves_oob_fixed_view_length() {
	source := 'var ctor = Uint8Array; var rab = new ArrayBuffer(4 * ctor.BYTES_PER_ELEMENT, {maxByteLength: 8 * ctor.BYTES_PER_ELEMENT}); var fixed = new ctor(rab, 0, 4); var write = new ctor(rab); for (var i = 0; i < 4; i++) write[i] = i; rab.resize(0); Array.prototype.copyWithin.call(fixed, 0, 1, 1); var empty = Array.from(fixed).length; rab.resize(6 * ctor.BYTES_PER_ELEMENT); for (var j = 0; j < 6; j++) write[j] = j; Array.prototype.copyWithin.call(fixed, 0, 2); empty + ":" + fixed.length + ":" + Array.from(fixed).join("-");'
	result := run(source, empty_dom(), strict_policy())
	assert result.ok
	assert result.value.display() == '0:4:2-3-2-3'
}
