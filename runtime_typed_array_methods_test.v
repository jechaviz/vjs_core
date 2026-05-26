module veloscript_core

fn test_runtime_typed_array_copy_within_preserves_brand_seed() {
	result := run('var a = new Uint8Array([1, 2, 3, 4]); var returned = a.copyWithin(1, 0, 2); a.join("-") + ":" + (a instanceof Uint8Array) + ":" + a.BYTES_PER_ELEMENT + ":" + (returned === a);',
		empty_dom(), strict_policy())
	assert result.ok
	assert result.value.display() == '1-1-2-4:true:1:true'
}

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

fn test_runtime_typed_array_reverse_preserves_brand_seed() {
	result := run('var a = new Uint8Array([1, 2, 3]); var returned = a.reverse(); a.join("-") + ":" + (a instanceof Uint8Array) + ":" + a.BYTES_PER_ELEMENT + ":" + (returned === a);',
		empty_dom(), strict_policy())
	assert result.ok
	assert result.value.display() == '3-2-1:true:1:true'
}

fn test_runtime_typed_array_sort_preserves_brand_seed() {
	result := run('var a = new Uint8Array([3, 1, 2]); var returned = a.sort(); var b = new Uint8Array([1, 2, 3]); b.sort((x, y) => y - x); a.join("-") + ":" + (a instanceof Uint8Array) + ":" + b.join("-") + ":" + (returned === a);',
		empty_dom(), strict_policy())
	assert result.ok
	assert result.value.display() == '1-2-3:true:3-2-1:true'
}

fn test_runtime_typed_array_copy_by_value_methods() {
	result := run('var a = new Uint8Array([3, 1, 2]); var sorted = a.toSorted(); var desc = a.toSorted((x, y) => y - x); var reversed = a.toReversed(); var changed = a.with(-1, 258); a.join("-") + ":" + sorted.join("-") + ":" + desc.join("-") + ":" + reversed.join("-") + ":" + changed.join("-") + ":" + (changed instanceof Uint8Array);',
		empty_dom(), strict_policy())
	assert result.ok
	assert result.value.display() == '3-1-2:1-2-3:3-2-1:2-1-3:3-1-2:true'
}

fn test_runtime_typed_array_float_nan_and_default_sort_semantics() {
	result := run('var f64 = new Float64Array([NaN, undefined, 1]); var f32 = new Float32Array([NaN]); var i32 = new Int32Array([NaN]); var sorted = new Float64Array([NaN, 2, 1]).toSorted(); Number.isNaN(f64[0]) + ":" + Number.isNaN(f64[1]) + ":" + Number.isNaN(f32[0]) + ":" + i32[0] + ":" + sorted[0] + ":" + sorted[1] + ":" + Number.isNaN(sorted[2]);',
		empty_dom(), strict_policy())
	assert result.ok
	assert result.value.display() == 'true:true:true:0:1:2:true'
}
