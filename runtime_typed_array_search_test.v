module veloscript_core

fn test_runtime_typed_array_search_methods_seed() {
	result := run('var u = new Uint8Array([1, 2, 3, 2]); var f = new Float64Array([NaN, 0, -0, 2]); var b = new BigInt64Array([BigInt("1"), BigInt("-1")]); u.includes(2, 2) + ":" + u.indexOf(2, -2) + ":" + u.lastIndexOf(2, -2) + ":" + u.includes("2") + ":" + f.includes(NaN) + ":" + f.indexOf(NaN) + ":" + f.includes(-0) + ":" + b.includes(BigInt("-1")) + ":" + b.indexOf(BigInt("1")) + ":" + b.includes(1);',
		empty_dom(), strict_policy())
	assert result.ok
	assert result.value.display() == 'true:3:1:false:true:-1:true:true:0:false'
}

fn test_runtime_array_includes_preserves_resizable_float_special_values() {
	source := 'var rab = new ArrayBuffer(32, {maxByteLength: 64}); var f64 = new Float64Array(rab); f64[0] = -Infinity; f64[1] = Infinity; f64[2] = NaN; Array.prototype.includes.call(f64, -Infinity) + ":" + Array.prototype.includes.call(f64, Infinity) + ":" + Array.prototype.includes.call(f64, NaN);'
	result := run(source, empty_dom(), strict_policy())
	assert result.ok, result.error
	assert result.value.display() == 'true:true:true'
}

fn test_runtime_typed_array_includes_surface_resize_and_detach() {
	source := 'var T = Object.getPrototypeOf(Int8Array); var d = Object.getOwnPropertyDescriptor(T.prototype, "includes"); var rab = new ArrayBuffer(4, {maxByteLength: 8}); var fixed = new Uint8Array(rab, 0, 4); fixed[0] = 1; var shrinkFixed = { valueOf: function(){ rab.resize(2); return 0; } }; var fixedUndefined = fixed.includes(undefined, shrinkFixed); rab.resize(4); var tracking = new Uint8Array(rab); tracking[0] = 1; var shrinkTracking = { valueOf: function(){ rab.resize(2); return 0; } }; var trackingUndefined = tracking.includes(undefined, shrinkTracking); var sample = new Uint8Array([0]); var detachZero = { valueOf: function(){ $262.detachArrayBuffer(sample.buffer); return 0; } }; var detachedZero = sample.includes(0, detachZero); var other = new Uint8Array([0]); var detachUndefined = { valueOf: function(){ $262.detachArrayBuffer(other.buffer); return 0; } }; var detachedUndefined = other.includes(undefined, detachUndefined); var dead = new Uint8Array(1); $262.detachArrayBuffer(dead.buffer); var caught = ""; try { dead.includes(0); } catch (e) { caught = e.name; } d.value.name + ":" + d.value.length + ":" + d.writable + ":" + d.enumerable + ":" + d.configurable + ":" + fixedUndefined + ":" + trackingUndefined + ":" + detachedZero + ":" + detachedUndefined + ":" + caught;'
	result := run(source, empty_dom(), strict_policy())
	assert result.ok, result.error
	assert result.value.display() == 'includes:1:true:false:true:true:true:false:true:TypeError'
}

fn test_runtime_typed_array_instance_prototype_lookup_is_dynamic() {
	source := 'var a = new Uint8Array([7]); typeof a.includes + ":" + (Object.getPrototypeOf(a) === Uint8Array.prototype) + ":" + ("push" in a) + ":" + String(a.push) + ":" + a.BYTES_PER_ELEMENT + ":" + a.buffer.byteLength + ":" + a[Symbol.toStringTag] + ":" + typeof a.hasOwnProperty;'
	result := run(source, empty_dom(), strict_policy())
	assert result.ok, result.error
	assert result.value.display() == 'function:true:false:undefined:1:1:Uint8Array:function'
}

fn test_runtime_typed_array_map_filter_preserve_brand_seed() {
	result := run('var a = new Uint8Array([1, 2]); var mapped = a.map((x, i, arr) => x + 255 + i + (arr instanceof Uint8Array ? 0 : 1000)); var filtered = new Uint8Array([1, 2, 3]).filter((x, i, arr) => x > 1 && arr instanceof Uint8Array); (mapped instanceof Uint8Array) + ":" + mapped.join("-") + ":" + mapped.BYTES_PER_ELEMENT + ":" + filtered.join("-") + ":" + (filtered instanceof Uint8Array);',
		empty_dom(), strict_policy())
	assert result.ok
	assert result.value.display() == 'true:0-2:1:2-3:true'
}

fn test_runtime_typed_array_set_rejects_out_of_bounds_source() {
	result := run('var a = new Uint8Array(2); a.set([1, 2, 3]);', empty_dom(), strict_policy())
	assert !result.ok
	assert result.error.contains('out of bounds')
}

fn test_runtime_typed_array_with_rejects_out_of_range_index() {
	result := run('var a = new Uint8Array([1]); a.with(1, 2);', empty_dom(), strict_policy())
	assert !result.ok
	assert result.error.contains('out of range')
}
