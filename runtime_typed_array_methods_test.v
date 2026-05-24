module veloscript_core

fn test_runtime_typed_array_copy_within_preserves_brand_seed() {
	result := run('var a = new Uint8Array([1, 2, 3, 4]); var returned = a.copyWithin(1, 0, 2); a.join("-") + ":" + (a instanceof Uint8Array) + ":" + a.BYTES_PER_ELEMENT + ":" + (returned === a);',
		empty_dom(), strict_policy())
	assert result.ok
	assert result.value.display() == '1-1-2-4:true:1:true'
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
