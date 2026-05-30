module veloscript_core

fn test_runtime_typed_array_filter_intrinsic_surface_and_callback_type_error() {
	source := 'var T = Object.getPrototypeOf(Int8Array); var d = Object.getOwnPropertyDescriptor(T.prototype, "filter"); var caught = ""; try { new Uint8Array(1).filter(null); } catch (e) { caught = e.name; } typeof d.value + ":" + d.value.name + ":" + d.value.length + ":" + d.writable + ":" + d.enumerable + ":" + d.configurable + ":" + caught;'
	result := run(source, empty_dom(), strict_policy())
	assert result.ok, result.error
	assert result.value.display() == 'function:filter:1:true:false:true:TypeError'
}

fn test_runtime_typed_array_filter_calls_callback_before_species() {
	source := 'var order = []; var ta = new Uint8Array([1, 2, 3]); ta.constructor = {}; ta.constructor[Symbol.species] = function(len) { order.push("ctor:" + len); return new Uint8Array(len); }; var out = ta.filter(function(x) { order.push("cb:" + x); return x > 1; }); order.join("|") + ":" + out.join("-");'
	result := run(source, empty_dom(), strict_policy())
	assert result.ok, result.error
	assert result.value.display() == 'cb:1|cb:2|cb:3|ctor:2:2-3'
}

fn test_runtime_typed_array_filter_rejects_short_species_after_callback() {
	source := 'var ta = new Uint8Array([1, 2]); var calls = 0; ta.constructor = {}; ta.constructor[Symbol.species] = function() { return new Uint8Array(1); }; var caught = ""; try { ta.filter(function() { calls++; return true; }); } catch (e) { caught = e.name; } caught + ":" + calls;'
	result := run(source, empty_dom(), strict_policy())
	assert result.ok, result.error
	assert result.value.display() == 'TypeError:2'
}

fn test_runtime_typed_array_filter_uses_live_values_per_iteration() {
	source := 'var ta = new Uint8Array([42, 43]); var seen = []; var out = ta.filter(function(x, i) { seen.push(x); if (i === 0) ta[1] = 44; return true; }); seen.join("-") + ":" + out.join("-");'
	result := run(source, empty_dom(), strict_policy())
	assert result.ok, result.error
	assert result.value.display() == '42-44:42-44'
}

fn test_runtime_typed_array_filter_species_can_return_larger_instance() {
	source := 'var target = new Uint8Array(3); var ta = new Uint8Array([0, 1, 2]); ta.constructor = {}; ta.constructor[Symbol.species] = function(len) { return target; }; var out = ta.filter(function(x) { return x > 0; }); (out === target) + ":" + out.length + ":" + out.join("-");'
	result := run(source, empty_dom(), strict_policy())
	assert result.ok, result.error
	assert result.value.display() == 'true:3:1-2-0'
}

fn test_runtime_typed_array_filter_reads_inherited_constructor_accessor() {
	source := 'var ta = new BigInt64Array([0n, 1n]); var calls = 0; Object.defineProperty(BigInt64Array.prototype, "constructor", { get: function() { calls++; } }); var out = ta.filter(function(x) { return x; }); calls + ":" + out.length + ":" + out[0] + ":" + calls;'
	result := run(source, empty_dom(), strict_policy())
	assert result.ok, result.error
	assert result.value.display() == '1:1:1:1'
}
