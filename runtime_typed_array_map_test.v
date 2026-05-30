module veloscript_core

fn test_runtime_typed_array_map_intrinsic_surface_and_callback_type_error() {
	source := 'var T = Object.getPrototypeOf(Int8Array); var d = Object.getOwnPropertyDescriptor(T.prototype, "map"); var caught = ""; try { new Uint8Array(1).map(null); } catch (e) { caught = e.name; } typeof d.value + ":" + d.value.name + ":" + d.value.length + ":" + d.writable + ":" + d.enumerable + ":" + d.configurable + ":" + caught;'
	result := run(source, empty_dom(), strict_policy())
	assert result.ok, result.error
	assert result.value.display() == 'function:map:1:true:false:true:TypeError'
}

fn test_runtime_typed_array_map_uses_species_and_fresh_buffer() {
	source := 'var ta = new Uint8Array([1, 2]); var calls = 0; function C(len) { calls++; return new Uint8Array(len + 1); } ta.constructor = {}; ta.constructor[Symbol.species] = C; var out = ta.map(function(x, i) { return x + i + 1; }); calls + ":" + out.length + ":" + out.join("-") + ":" + (out.buffer === ta.buffer);'
	result := run(source, empty_dom(), strict_policy())
	assert result.ok, result.error
	assert result.value.display() == '1:3:2-4-0:false'
}

fn test_runtime_typed_array_map_rejects_short_species_result_before_callback() {
	source := 'var ta = new Uint8Array([1, 2]); var calls = 0; ta.constructor = {}; ta.constructor[Symbol.species] = function() { return new Uint8Array(1); }; var caught = ""; try { ta.map(function() { calls++; return 0; }); } catch (e) { caught = e.name; } caught + ":" + calls;'
	result := run(source, empty_dom(), strict_policy())
	assert result.ok, result.error
	assert result.value.display() == 'TypeError:0'
}

fn test_runtime_typed_array_map_reads_inherited_constructor_accessor() {
	source := 'var ta = new BigInt64Array([1n, 2n]); var calls = 0; Object.defineProperty(BigInt64Array.prototype, "constructor", { get: function() { calls++; } }); var out = ta.map(function() { return 0n; }); calls + ":" + (Object.getPrototypeOf(out) === Object.getPrototypeOf(ta)) + ":" + out.constructor + ":" + calls;'
	result := run(source, empty_dom(), strict_policy())
	assert result.ok, result.error
	assert result.value.display() == '1:true:undefined:2'
}

fn test_runtime_typed_array_map_species_constructor_this_is_instance() {
	source := 'var ta = new Uint8Array([1, 2]); var ok = false; ta.constructor = {}; ta.constructor[Symbol.species] = function(len) { ok = this instanceof ta.constructor[Symbol.species]; return new Uint8Array(len); }; ta.map(function(x) { return x; }); ok;'
	result := run(source, empty_dom(), strict_policy())
	assert result.ok, result.error
	assert result.value.display() == 'true'
}

fn test_runtime_typed_array_map_species_closure_uses_live_binding() {
	source := 'var ta = new BigInt64Array([1n, 2n]); var customCount; ta.constructor = {}; ta.constructor[Symbol.species] = function() { return new BigInt64Array(customCount); }; customCount = 3; var out = ta.map(function() { return 0n; }); out.length;'
	result := run(source, empty_dom(), strict_policy())
	assert result.ok, result.error
	assert result.value.display() == '3'
}

fn test_runtime_typed_array_map_species_closure_uses_live_callback_binding() {
	source := 'var seen = 0; function run(f) { f(BigInt64Array, function(x) { return x; }); } run(function(TA, makeCtorArg) { var sample = new TA(makeCtorArg(2)); var customCount; sample.constructor = {}; sample.constructor[Symbol.species] = function() { return new TA(customCount); }; customCount = 3; var out = sample.map(function() { return 0n; }); seen = out.length; }); seen;'
	result := run(source, empty_dom(), strict_policy())
	assert result.ok, result.error
	assert result.value.display() == '3'
}
