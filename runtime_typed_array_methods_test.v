module veloscript_core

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
