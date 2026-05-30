module veloscript_core

fn test_runtime_typed_array_copy_within_preserves_brand_seed() {
	result := run('var a = new Uint8Array([1, 2, 3, 4]); var returned = a.copyWithin(1, 0, 2); a.join("-") + ":" + (a instanceof Uint8Array) + ":" + a.BYTES_PER_ELEMENT + ":" + (returned === a);',
		empty_dom(), strict_policy())
	assert result.ok, result.error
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

fn test_runtime_typed_array_reverse_preserves_brand_seed() {
	result := run('var a = new Uint8Array([1, 2, 3]); var returned = a.reverse(); a.join("-") + ":" + (a instanceof Uint8Array) + ":" + a.BYTES_PER_ELEMENT + ":" + (returned === a);',
		empty_dom(), strict_policy())
	assert result.ok
	assert result.value.display() == '3-2-1:true:1:true'
}

fn test_runtime_typed_array_reverse_updates_overlapping_buffer_views() {
	source := 'var buffer = new ArrayBuffer(8); var sample = new Uint8Array(buffer, 0, 4); var other = new Uint8Array(buffer, 0, 5); sample[0] = 42; sample[1] = 43; sample[2] = 2; sample[3] = 1; other[4] = 7; sample.reverse(); var a = Array.from(sample).join("-") + "/" + Array.from(other).join("-"); sample[0] = 7; sample[1] = 17; sample[2] = 1; sample[3] = 0; other[4] = 42; other.reverse(); a + ":" + Array.from(other).join("-") + "/" + Array.from(sample).join("-");'
	result := run(source, empty_dom(), strict_policy())
	assert result.ok, result.error
	assert result.value.display() == '1-2-43-42/1-2-43-42-7:42-0-1-17-7/42-0-1-17'
}

fn test_runtime_typed_array_sort_preserves_brand_seed() {
	result := run('var a = new Uint8Array([3, 1, 2]); var returned = a.sort(); var b = new Uint8Array([1, 2, 3]); b.sort((x, y) => y - x); a.join("-") + ":" + (a instanceof Uint8Array) + ":" + b.join("-") + ":" + (returned === a);',
		empty_dom(), strict_policy())
	assert result.ok
	assert result.value.display() == '1-2-3:true:3-2-1:true'
}

fn test_runtime_typed_array_sort_intrinsic_and_bigint_default_order() {
	source := 'var T = Object.getPrototypeOf(Int8Array); var n = new Uint8Array([20, 100, 3]); var returned = T.prototype.sort.call(n); var toStringCalled = false; BigInt.prototype.toString = function(){ toStringCalled = true; }; var b = new BigInt64Array([20n, 100n, 3n]); b.sort(); (returned === n) + ":" + n.join("-") + ":" + (b[0] === 3n && b[1] === 20n && b[2] === 100n) + ":" + toStringCalled + ":" + T.prototype.sort.length;'
	result := run(source, empty_dom(), strict_policy())
	assert result.ok, result.error
	assert result.value.display() == 'true:3-20-100:true:false:1'
}

fn test_runtime_typed_array_sort_comparefn_abrupt_stops_immediately() {
	source := 'var a = new Uint8Array([42, 43, 44]); var calls = 0; var caught = ""; try { a.sort(function(){ calls += 1; throw new TypeError("boom"); }); } catch (e) { caught = e.name; } caught + ":" + calls;'
	result := run(source, empty_dom(), strict_policy())
	assert result.ok, result.error
	assert result.value.display() == 'TypeError:1'
}

fn test_runtime_typed_array_sort_comparefn_result_uses_to_number() {
	source := 'var called = false; var a = new Uint8Array([2, 1]); a.sort(function(){ return { [Symbol.toPrimitive]: function(){ called = true; return -1; } }; }); called + ":" + a.join("-");'
	result := run(source, empty_dom(), strict_policy())
	assert result.ok, result.error
	assert result.value.display() == 'true:1-2'
}

fn test_runtime_typed_array_sort_is_stable_for_equal_compare_groups() {
	source := 'var a = new Uint8Array([7, 6, 5, 4, 3, 2, 1, 0]); a.sort(function(x, y){ return ((x / 4) | 0) - ((y / 4) | 0); }); a.join("-");'
	result := run(source, empty_dom(), strict_policy())
	assert result.ok, result.error
	assert result.value.display() == '3-2-1-0-7-6-5-4'
}

fn test_runtime_typed_array_sort_fixed_view_shrink_keeps_live_prefix() {
	source := 'var rab = new ArrayBuffer(4, {maxByteLength: 8}); var fixed = new Uint8Array(rab, 0, 4); var full = new Uint8Array(rab, 0); full[0] = 10; full[1] = 9; full[2] = 8; full[3] = 7; fixed.sort(function(a, b){ rab.resize(2); return a - b; }); Array.from(full).join("-");'
	result := run(source, empty_dom(), strict_policy())
	assert result.ok, result.error
	assert result.value.display() == '10-9'
}

fn test_runtime_typed_array_copy_by_value_methods() {
	result := run('var a = new Uint8Array([3, 1, 2]); var sorted = a.toSorted(); var desc = a.toSorted((x, y) => y - x); var reversed = a.toReversed(); var changed = a.with(-1, 258); a.join("-") + ":" + sorted.join("-") + ":" + desc.join("-") + ":" + reversed.join("-") + ":" + changed.join("-") + ":" + (changed instanceof Uint8Array);',
		empty_dom(), strict_policy())
	assert result.ok
	assert result.value.display() == '3-1-2:1-2-3:3-2-1:2-1-3:3-1-2:true'
}

fn test_runtime_typed_array_to_sorted_intrinsic_surface_and_invalid_receiver() {
	source := 'var T = Object.getPrototypeOf(Int8Array); var caught = ""; try { T.prototype.toSorted.call([3, 1, 2]); } catch (e) { caught = e.name; } typeof T.prototype.toSorted + ":" + T.prototype.toSorted.name + ":" + T.prototype.toSorted.length + ":" + caught;'
	result := run(source, empty_dom(), strict_policy())
	assert result.ok, result.error
	assert result.value.display() == 'function:toSorted:1:TypeError'
}

fn test_runtime_typed_array_to_sorted_rejects_detached_buffer() {
	source := 'var a = new Uint8Array([3, 1, 2]); $262.detachArrayBuffer(a.buffer); var caught = ""; try { a.toSorted(); } catch (e) { caught = e.name; } caught;'
	result := run(source, empty_dom(), strict_policy())
	assert result.ok, result.error
	assert result.value.display() == 'TypeError'
}

fn test_runtime_typed_array_to_reversed_intrinsic_surface_and_invalid_receiver() {
	source := 'var T = Object.getPrototypeOf(Int8Array); var caught = ""; try { T.prototype.toReversed.call([3, 1, 2]); } catch (e) { caught = e.name; } typeof T.prototype.toReversed + ":" + T.prototype.toReversed.name + ":" + T.prototype.toReversed.length + ":" + caught;'
	result := run(source, empty_dom(), strict_policy())
	assert result.ok, result.error
	assert result.value.display() == 'function:toReversed:0:TypeError'
}

fn test_runtime_typed_array_to_reversed_rejects_detached_buffer() {
	source := 'var a = new Uint8Array([3, 1, 2]); $262.detachArrayBuffer(a.buffer); var caught = ""; try { a.toReversed(); } catch (e) { caught = e.name; } caught;'
	result := run(source, empty_dom(), strict_policy())
	assert result.ok, result.error
	assert result.value.display() == 'TypeError'
}

fn test_runtime_typed_array_with_intrinsic_surface_and_invalid_receiver() {
	source := 'var T = Object.getPrototypeOf(Int8Array); var caught = ""; try { T.prototype.with.call([3, 1, 2], 0, 9); } catch (e) { caught = e.name; } typeof T.prototype.with + ":" + T.prototype.with.name + ":" + T.prototype.with.length + ":" + caught;'
	result := run(source, empty_dom(), strict_policy())
	assert result.ok, result.error
	assert result.value.display() == 'function:with:2:TypeError'
}

fn test_runtime_typed_array_with_coerces_value_before_range_check() {
	source := 'function MyError(){} var a = new Uint8Array([1]); var value = { valueOf: function(){ throw new MyError(); } }; var caught = ""; try { a.with(100, value); } catch (e) { caught = e instanceof MyError; } caught;'
	result := run(source, empty_dom(), strict_policy())
	assert result.ok, result.error
	assert result.value.display() == 'true'
}

fn test_runtime_typed_array_with_uses_current_length_after_value_coercion() {
	source := 'var rab = new ArrayBuffer(2, {maxByteLength: 5}); var ta = new Int8Array(rab); ta[0] = 11; ta[1] = 22; var value = { valueOf: function(){ rab.resize(5); return 123; } }; var result = ta.with(4, value); ta.length + ":" + result.length + ":" + result[0] + ":" + result[1];'
	result := run(source, empty_dom(), strict_policy())
	assert result.ok, result.error
	assert result.value.display() == '5:2:11:22'
}

fn test_runtime_typed_array_to_string_tag_getter_surface_and_receiver_rules() {
	source := 'var T = Object.getPrototypeOf(Int8Array); var d = Object.getOwnPropertyDescriptor(T.prototype, Symbol.toStringTag); var f = d.get; var a = new Float64Array(0); $262.detachArrayBuffer(a.buffer); typeof f + ":" + f.name + ":" + f.length + ":" + d.set + ":" + d.enumerable + ":" + d.configurable + ":" + f() + ":" + f.call(42) + ":" + f.call({}) + ":" + f.call(a) + ":" + a[Symbol.toStringTag];'
	result := run(source, empty_dom(), strict_policy())
	assert result.ok, result.error
	assert result.value.display() == 'function:get [Symbol.toStringTag]:0:undefined:false:true:undefined:undefined:undefined:Float64Array:Float64Array'
}

fn test_runtime_typed_array_at_intrinsic_surface_and_receiver_rules() {
	source := 'var T = Object.getPrototypeOf(Int8Array); var caught = ""; try { T.prototype.at.call([1, 2], 0); } catch (e) { caught = e.name; } typeof T.prototype.at + ":" + T.prototype.at.name + ":" + T.prototype.at.length + ":" + caught;'
	result := run(source, empty_dom(), strict_policy())
	assert result.ok, result.error
	assert result.value.display() == 'function:at:1:TypeError'
}

fn test_runtime_typed_array_at_uses_relative_index_and_to_integer() {
	source := 'var calls = 0; var a = new Int8Array([4, 5, 6]); var index = { valueOf: function(){ calls += 1; return -1; } }; a.at(index) + ":" + a.at(1.8) + ":" + a.at(9) + ":" + calls;'
	result := run(source, empty_dom(), strict_policy())
	assert result.ok, result.error
	assert result.value.display() == '6:5:undefined:1'
}

fn test_runtime_typed_array_at_rejects_out_of_bounds_resizable_view() {
	source := 'var rab = new ArrayBuffer(4, {maxByteLength: 8}); var a = new Uint8Array(rab, 0, 4); rab.resize(3); var caught = ""; try { a.at(0); } catch (e) { caught = e.name; } caught;'
	result := run(source, empty_dom(), strict_policy())
	assert result.ok, result.error
	assert result.value.display() == 'TypeError'
}

fn test_runtime_typed_array_buffer_getter_surface_and_receiver_rules() {
	source := 'var T = Object.getPrototypeOf(Int8Array); var d = Object.getOwnPropertyDescriptor(T.prototype, "buffer"); var f = d.get; var a = new Uint8Array(1); var b = a.buffer; $262.detachArrayBuffer(b); var caught = ""; try { f.call({}); } catch (e) { caught = e.name; } typeof f + ":" + f.name + ":" + f.length + ":" + d.set + ":" + d.enumerable + ":" + d.configurable + ":" + f.call(a).detached + ":" + a.buffer.detached + ":" + caught;'
	result := run(source, empty_dom(), strict_policy())
	assert result.ok, result.error
	assert result.value.display() == 'function:get buffer:0:undefined:false:true:true:true:TypeError'
}

fn test_runtime_typed_array_byte_length_getter_surface_and_resizable_state() {
	source := 'var T = Object.getPrototypeOf(Int8Array); var d = Object.getOwnPropertyDescriptor(T.prototype, "byteLength"); var f = d.get; var rab = new ArrayBuffer(4, {maxByteLength: 8}); var fixed = new Uint8Array(rab, 0, 4); var tracking = new Uint8Array(rab, 0); rab.resize(8); var grown = tracking.byteLength; rab.resize(3); var fixedOob = fixed.byteLength; var caught = ""; try { f.call({}); } catch (e) { caught = e.name; } var detached = new Uint8Array(1); $262.detachArrayBuffer(detached.buffer); typeof f + ":" + f.name + ":" + f.length + ":" + d.set + ":" + d.enumerable + ":" + d.configurable + ":" + grown + ":" + fixedOob + ":" + detached.byteLength + ":" + caught;'
	result := run(source, empty_dom(), strict_policy())
	assert result.ok, result.error
	assert result.value.display() == 'function:get byteLength:0:undefined:false:true:8:0:0:TypeError'
}

fn test_runtime_typed_array_byte_offset_getter_surface_and_resizable_state() {
	source := 'var T = Object.getPrototypeOf(Int8Array); var d = Object.getOwnPropertyDescriptor(T.prototype, "byteOffset"); var f = d.get; var rab = new ArrayBuffer(8, {maxByteLength: 16}); var view = new Uint8Array(rab, 4); var before = view.byteOffset; rab.resize(4); var boundary = view.byteOffset; rab.resize(0); var oob = view.byteOffset; var caught = ""; try { f.call({}); } catch (e) { caught = e.name; } var detached = new Uint8Array(1); $262.detachArrayBuffer(detached.buffer); typeof f + ":" + f.name + ":" + f.length + ":" + d.set + ":" + d.enumerable + ":" + d.configurable + ":" + before + ":" + boundary + ":" + oob + ":" + detached.byteOffset + ":" + caught;'
	result := run(source, empty_dom(), strict_policy())
	assert result.ok, result.error
	assert result.value.display() == 'function:get byteOffset:0:undefined:false:true:4:4:0:0:TypeError'
}

fn test_runtime_typed_array_symbol_iterator_matches_values_surface() {
	source := 'var T = Object.getPrototypeOf(Int8Array); var same = T.prototype[Symbol.iterator] === T.prototype.values; var d = Object.getOwnPropertyDescriptor(T.prototype, Symbol.iterator); var a = new Uint8Array([7, 8]); var it = T.prototype[Symbol.iterator].call(a); var arrayIteratorProto = Object.getPrototypeOf([][Symbol.iterator]()); var sameProto = Object.getPrototypeOf(it) === arrayIteratorProto; var detached = new Uint8Array(1); $262.detachArrayBuffer(detached.buffer); var caught = ""; try { detached.values(); } catch (e) { caught = e.name; } same + ":" + d.writable + ":" + d.enumerable + ":" + d.configurable + ":" + sameProto + ":" + it.next().value + ":" + it.next().value + ":" + caught;'
	result := run(source, empty_dom(), strict_policy())
	assert result.ok, result.error
	assert result.value.display() == 'true:true:false:true:true:7:8:TypeError'
}

fn test_runtime_typed_array_entries_surface_and_detached_validation() {
	source := 'var T = Object.getPrototypeOf(Int8Array); var d = Object.getOwnPropertyDescriptor(T.prototype, "entries"); var a = new Uint8Array([7, 8]); var it = T.prototype.entries.call(a); var arrayIteratorProto = Object.getPrototypeOf([][Symbol.iterator]()); var sameProto = Object.getPrototypeOf(it) === arrayIteratorProto; var first = it.next().value; var second = it.next().value; var detached = new Uint8Array(1); $262.detachArrayBuffer(detached.buffer); var caught = ""; try { detached.entries(); } catch (e) { caught = e.name; } d.value.name + ":" + d.value.length + ":" + d.writable + ":" + d.enumerable + ":" + d.configurable + ":" + sameProto + ":" + first[0] + "-" + first[1] + ":" + second[0] + "-" + second[1] + ":" + caught;'
	result := run(source, empty_dom(), strict_policy())
	assert result.ok, result.error
	assert result.value.display() == 'entries:0:true:false:true:true:0-7:1-8:TypeError'
}

fn test_runtime_typed_array_keys_surface_and_detached_validation() {
	source := 'var T = Object.getPrototypeOf(Int8Array); var d = Object.getOwnPropertyDescriptor(T.prototype, "keys"); var a = new Uint8Array([7, 8]); var it = T.prototype.keys.call(a); var arrayIteratorProto = Object.getPrototypeOf([][Symbol.iterator]()); var sameProto = Object.getPrototypeOf(it) === arrayIteratorProto; var detached = new Uint8Array(1); $262.detachArrayBuffer(detached.buffer); var caught = ""; try { detached.keys(); } catch (e) { caught = e.name; } d.value.name + ":" + d.value.length + ":" + d.writable + ":" + d.enumerable + ":" + d.configurable + ":" + sameProto + ":" + it.next().value + ":" + it.next().value + ":" + caught;'
	result := run(source, empty_dom(), strict_policy())
	assert result.ok, result.error
	assert result.value.display() == 'keys:0:true:false:true:true:0:1:TypeError'
}

fn test_runtime_typed_array_every_surface_and_detached_validation() {
	source := 'var T = Object.getPrototypeOf(Int8Array); var d = Object.getOwnPropertyDescriptor(T.prototype, "every"); var a = new Uint8Array([7, 8]); var seen = []; var ok = T.prototype.every.call(a, function(v, i, r) { seen.push(i + "-" + v + "-" + (r === a)); return true; }); var detached = new Uint8Array(1); $262.detachArrayBuffer(detached.buffer); var caught = ""; try { detached.every(function() { return true; }); } catch (e) { caught = e.name; } d.value.name + ":" + d.value.length + ":" + d.writable + ":" + d.enumerable + ":" + d.configurable + ":" + ok + ":" + seen.join(",") + ":" + caught;'
	result := run(source, empty_dom(), strict_policy())
	assert result.ok, result.error
	assert result.value.display() == 'every:1:true:false:true:true:0-7-true,1-8-true:TypeError'
}

fn test_runtime_typed_array_every_visits_snapshot_after_resize_and_reflect_set() {
	source := 'var buffer = new ArrayBuffer(3, {maxByteLength: 4}); var sample = new Uint8Array(buffer); var seen = []; var setOk = false; var result = sample.every(function(v, i) { if (i === 0) { setOk = Reflect.set(sample, 0, 9); buffer.resize(2); } seen.push(String(v)); return true; }); result + ":" + setOk + ":" + sample[0] + ":" + seen.join(",");'
	result := run(source, empty_dom(), strict_policy())
	assert result.ok, result.error
	assert result.value.display() == 'true:true:9:0,0,undefined'
}

fn test_runtime_typed_array_some_surface_and_snapshot_after_resize() {
	source := 'var T = Object.getPrototypeOf(Int8Array); var d = Object.getOwnPropertyDescriptor(T.prototype, "some"); var buffer = new ArrayBuffer(3, {maxByteLength: 4}); var sample = new Uint8Array(buffer); var seen = []; var result = T.prototype.some.call(sample, function(v, i, r) { if (i === 0) buffer.resize(2); seen.push(String(v) + "-" + (r === sample)); return false; }); var detached = new Uint8Array(1); $262.detachArrayBuffer(detached.buffer); var caught = ""; try { detached.some(function() { return false; }); } catch (e) { caught = e.name; } d.value.name + ":" + d.value.length + ":" + d.writable + ":" + d.enumerable + ":" + d.configurable + ":" + result + ":" + seen.join(",") + ":" + caught;'
	result := run(source, empty_dom(), strict_policy())
	assert result.ok, result.error
	assert result.value.display() == 'some:1:true:false:true:false:0-true,0-true,undefined-true:TypeError'
}

fn test_runtime_typed_array_for_each_surface_and_snapshot_after_resize() {
	source := 'var T = Object.getPrototypeOf(Int8Array); var d = Object.getOwnPropertyDescriptor(T.prototype, "forEach"); var buffer = new ArrayBuffer(3, {maxByteLength: 4}); var sample = new Uint8Array(buffer); var seen = []; var result = T.prototype.forEach.call(sample, function(v, i, r) { if (i === 0) buffer.resize(2); seen.push(String(v) + "-" + (r === sample)); }); var detached = new Uint8Array(1); $262.detachArrayBuffer(detached.buffer); var caught = ""; try { detached.forEach(function() {}); } catch (e) { caught = e.name; } d.value.name + ":" + d.value.length + ":" + d.writable + ":" + d.enumerable + ":" + d.configurable + ":" + result + ":" + seen.join(",") + ":" + caught;'
	result := run(source, empty_dom(), strict_policy())
	assert result.ok, result.error
	assert result.value.display() == 'forEach:1:true:false:true:undefined:0-true,0-true,undefined-true:TypeError'
}

fn test_runtime_typed_array_find_surface_and_detach_during_callback() {
	source := 'var T = Object.getPrototypeOf(Int8Array); var d = Object.getOwnPropertyDescriptor(T.prototype, "find"); var sample = new Uint8Array(2); var loops = 0; var found = sample.find(function(v, i, r) { if (i === 0) $262.detachArrayBuffer(sample.buffer); loops++; return v === undefined; }); var detached = new Uint8Array(1); $262.detachArrayBuffer(detached.buffer); var caught = ""; try { detached.find(function() {}); } catch (e) { caught = e.name; } d.value.name + ":" + d.value.length + ":" + d.writable + ":" + d.enumerable + ":" + d.configurable + ":" + found + ":" + loops + ":" + caught;'
	result := run(source, empty_dom(), strict_policy())
	assert result.ok, result.error
	assert result.value.display() == 'find:1:true:false:true:undefined:2:TypeError'
}

fn test_runtime_typed_array_find_reads_values_written_after_rab_grow() {
	source := 'var out = []; [Uint8Array, Uint16Array, BigInt64Array].forEach(function(TA) { var bpe = TA.BYTES_PER_ELEMENT; var rab = new ArrayBuffer(4 * bpe, {maxByteLength: 8 * bpe}); var write = new TA(rab); var tracking = new TA(rab); rab.resize(6 * bpe); for (var i = 0; i < 4; i++) write[i] = typeof write[0] == "bigint" ? 0n : 0; write[4] = typeof write[0] == "bigint" ? 2n : 2; write[5] = typeof write[0] == "bigint" ? 4n : 4; out.push(String(tracking.find(function(n) { return n == 2 || n == 4; }))); }); out.join(",");'
	result := run(source, empty_dom(), strict_policy())
	assert result.ok, result.error
	assert result.value.display() == '2,2,2'
}

fn test_runtime_typed_array_find_index_surface_and_rab_growth() {
	source := 'var T = Object.getPrototypeOf(Int8Array); var d = Object.getOwnPropertyDescriptor(T.prototype, "findIndex"); var rab = new ArrayBuffer(4, {maxByteLength: 8}); var write = new Uint8Array(rab); var tracking = new Uint8Array(rab); rab.resize(6); write[4] = 2; var index = tracking.findIndex(function(n) { return n == 2; }); var detached = new Uint8Array(1); $262.detachArrayBuffer(detached.buffer); var caught = ""; try { detached.findIndex(function() {}); } catch (e) { caught = e.name; } d.value.name + ":" + d.value.length + ":" + d.writable + ":" + d.enumerable + ":" + d.configurable + ":" + index + ":" + caught;'
	result := run(source, empty_dom(), strict_policy())
	assert result.ok, result.error
	assert result.value.display() == 'findIndex:1:true:false:true:4:TypeError'
}

fn test_runtime_typed_array_find_last_family_surface_rab_and_detach() {
	source := 'var T = Object.getPrototypeOf(Int8Array); var fd = Object.getOwnPropertyDescriptor(T.prototype, "findLast"); var id = Object.getOwnPropertyDescriptor(T.prototype, "findLastIndex"); var rab = new ArrayBuffer(4, {maxByteLength: 8}); var write = new Uint8Array(rab); var tracking = new Uint8Array(rab); rab.resize(6); write[1] = 2; write[4] = 2; write[5] = 3; var value = tracking.findLast(function(n) { return n == 2; }); var index = tracking.findLastIndex(function(n) { return n == 2; }); var detached = new Uint8Array(1); $262.detachArrayBuffer(detached.buffer); var caught = ""; try { detached.findLast(function() {}); } catch (e) { caught = e.name; } var loops = 0; var sample = new Uint8Array(2); sample.findLast(function() { if (loops == 0) $262.detachArrayBuffer(sample.buffer); loops++; return false; }); fd.value.name + ":" + fd.value.length + ":" + fd.writable + ":" + fd.enumerable + ":" + fd.configurable + ":" + id.value.name + ":" + id.value.length + ":" + id.writable + ":" + id.enumerable + ":" + id.configurable + ":" + value + ":" + index + ":" + caught + ":" + loops;'
	result := run(source, empty_dom(), strict_policy())
	assert result.ok, result.error
	assert result.value.display() == 'findLast:1:true:false:true:findLastIndex:1:true:false:true:2:4:TypeError:2'
}

fn test_runtime_typed_array_reduce_family_surface_resize_and_detach() {
	source := 'var T = Object.getPrototypeOf(Int8Array); var rd = Object.getOwnPropertyDescriptor(T.prototype, "reduce"); var rr = Object.getOwnPropertyDescriptor(T.prototype, "reduceRight"); var rab = new ArrayBuffer(3, {maxByteLength: 3}); var sample = new Uint8Array(rab); sample[0] = 1; sample[1] = 2; sample[2] = 3; var seen = []; var value = sample.reduce(function(prev, next, index, array) { if (index == 0) rab.resize(2); seen.push(prev + "/" + String(next) + "/" + index + "/" + (array === sample)); return index; }, 9); rab.resize(3); sample[2] = 3; var rightSeen = []; var right = sample.reduceRight(function(prev, next, index) { rightSeen.push(prev + "/" + String(next) + "/" + index); return index; }, 8); var detached = new Uint8Array(2); var loops = 0; detached.reduce(function(prev, next) { if (loops == 0) $262.detachArrayBuffer(detached.buffer); loops++; return next; }, 0); rd.value.name + ":" + rd.value.length + ":" + rd.writable + ":" + rd.enumerable + ":" + rd.configurable + ":" + rr.value.name + ":" + rr.value.length + ":" + rr.writable + ":" + rr.enumerable + ":" + rr.configurable + ":" + value + ":" + seen.join(",") + ":" + right + ":" + rightSeen.join(",") + ":" + loops;'
	result := run(source, empty_dom(), strict_policy())
	assert result.ok, result.error
	assert result.value.display() == 'reduce:1:true:false:true:reduceRight:1:true:false:true:2:9/1/0/true,0/2/1/true,1/undefined/2/true:0:8/3/2,2/2/1,1/1/0:2'
}

fn test_runtime_typed_array_to_locale_string_surface_and_primitive_dispatch() {
	source := 'var T = Object.getPrototypeOf(Int8Array); var desc = Object.getOwnPropertyDescriptor(T.prototype, "toLocaleString"); var old = Number.prototype.toLocaleString; var calls = []; Number.prototype.toLocaleString = function () { calls.push(this.valueOf()); return "N" + calls.length; }; var out = new Int8Array([7, 8]).toLocaleString(); Number.prototype.toLocaleString = old; desc.value.name + ":" + desc.value.length + ":" + desc.writable + ":" + desc.enumerable + ":" + desc.configurable + ":" + out + ":" + calls.join("/");'
	result := run(source, empty_dom(), strict_policy())
	assert result.ok, result.error
	assert result.value.display() == 'toLocaleString:0:true:false:true:N1,N2:7/8'
}

fn test_runtime_typed_array_join_surface_and_resize_after_separator() {
	source := 'var T = Object.getPrototypeOf(Int8Array); var d = Object.getOwnPropertyDescriptor(T.prototype, "join"); var rab = new ArrayBuffer(3, {maxByteLength: 5}); var ta = new Int8Array(rab); var calls = 0; var sep = { toString: function(){ calls++; rab.resize(0); return "-"; } }; var out = ta.join(sep); var sample = new Uint8Array([1,2,3]); var detachSep = { toString: function(){ $262.detachArrayBuffer(sample.buffer); return ","; } }; var detached = sample.join(detachSep); d.value.name + ":" + d.value.length + ":" + d.writable + ":" + d.enumerable + ":" + d.configurable + ":" + calls + ":" + out + ":" + detached;'
	result := run(source, empty_dom(), strict_policy())
	assert result.ok, result.error
	assert result.value.display() == 'join:1:true:false:true:1:--:,,'
}

fn test_runtime_typed_array_float_nan_and_default_sort_semantics() {
	result := run('var f64 = new Float64Array([NaN, undefined, 1]); var f32 = new Float32Array([NaN]); var i32 = new Int32Array([NaN]); var sorted = new Float64Array([NaN, 2, 1]).toSorted(); Number.isNaN(f64[0]) + ":" + Number.isNaN(f64[1]) + ":" + Number.isNaN(f32[0]) + ":" + i32[0] + ":" + sorted[0] + ":" + sorted[1] + ":" + Number.isNaN(sorted[2]);',
		empty_dom(), strict_policy())
	assert result.ok
	assert result.value.display() == 'true:true:true:0:1:2:true'
}
