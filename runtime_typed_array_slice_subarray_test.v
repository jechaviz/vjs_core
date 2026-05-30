module veloscript_core

fn test_runtime_typed_array_slice_and_subarray_intrinsic_surface() {
	source := 'var T = Object.getPrototypeOf(Int8Array); var sd = Object.getOwnPropertyDescriptor(T.prototype, "slice"); var bd = Object.getOwnPropertyDescriptor(T.prototype, "subarray"); var caught = ""; try { T.prototype.slice.call([1, 2]); } catch (e) { caught = e.name; } sd.value.name + ":" + sd.value.length + ":" + sd.enumerable + ":" + bd.value.name + ":" + bd.value.length + ":" + bd.enumerable + ":" + caught;'
	result := run(source, empty_dom(), strict_policy())
	assert result.ok, result.error
	assert result.value.display() == 'slice:2:false:subarray:2:false:TypeError'
}

fn test_runtime_typed_array_slice_uses_species_and_coerces_values() {
	source := 'var ta = new Uint8Array([10, 20, 30]); var calls = 0; ta.constructor = {}; ta.constructor[Symbol.species] = function(len) { calls++; return new Int16Array(len + 1); }; var out = ta.slice({ valueOf: function() { return 1; } }); calls + ":" + (out.constructor === Int16Array) + ":" + out.length + ":" + out.join("-");'
	result := run(source, empty_dom(), strict_policy())
	assert result.ok, result.error
	assert result.value.display() == '1:true:3:20-30-0'
}

fn test_runtime_typed_array_slice_observes_constructor_getter_and_abrupt_start() {
	source := 'var ta = new Uint8Array([1, 2]); var calls = 0; Object.defineProperty(ta, "constructor", { get: function() { calls++; } }); var out = ta.slice(); var caught = ""; try { ta.slice({ valueOf: function(){ throw new TypeError("boom"); } }); } catch (e) { caught = e.name; } calls + ":" + out.join("-") + ":" + caught;'
	result := run(source, empty_dom(), strict_policy())
	assert result.ok, result.error
	assert result.value.display() == '1:1-2:TypeError'
}

fn test_runtime_typed_array_slice_resizable_and_species_resize_regressions() {
	source := 'var rab1 = new ArrayBuffer(4, {maxByteLength: 8}); var ta1 = new Uint8Array(rab1); for (var i = 0; i < 4; i++) ta1[i] = i + 1; var end = { valueOf: function(){ rab1.resize(6); return 5; } }; var first = ta1.slice(4, end); var second = ta1.slice(3, end); var grow = first.length + ":" + Array.from(second).join("-"); var rab2 = new ArrayBuffer(4 * Float64Array.BYTES_PER_ELEMENT, {maxByteLength: 8 * Float64Array.BYTES_PER_ELEMENT}); var ta2 = new Float64Array(rab2); for (var j = 0; j < 4; j++) ta2[j] = j + 1; var start = { valueOf: function(){ rab2.resize(2 * Float64Array.BYTES_PER_ELEMENT); return 0; } }; var out = ta2.slice(start); var shrink = out.length + ":" + Array.from(out).join("-"); var rab3 = new ArrayBuffer(4, {maxByteLength: 8}); var resize = false; class MyArray extends Uint8Array { constructor(...params) { super(...params); if (resize) rab3.resize(2); } } var fixed = new MyArray(rab3, 0, 4); resize = true; var caught = ""; try { fixed.slice(); } catch (e) { caught = e.name; } grow + "|" + shrink + "|" + caught + ":" + rab3.byteLength;'
	result := run(source, empty_dom(), strict_policy())
	assert result.ok, result.error
	assert result.value.display() == '0:4-0|4:1-2-0-0|TypeError:2'
}

fn test_runtime_typed_array_subarray_shares_buffer_and_uses_byte_offset() {
	source := 'var buffer = new ArrayBuffer(6); var ta = new Uint8Array(buffer); for (var i = 0; i < ta.length; i++) ta[i] = i + 1; var sub = ta.subarray(2, 5); sub[0] = 99; sub.byteOffset + ":" + sub.length + ":" + ta[2] + ":" + Array.from(sub).join("-");'
	result := run(source, empty_dom(), strict_policy())
	assert result.ok, result.error
	assert result.value.display() == '2:3:99:99-4-5'
}

fn test_runtime_typed_array_subarray_species_receives_buffer_offset_and_length() {
	source := 'var ta = new Uint8Array([7, 8, 9]); var seen = []; ta.constructor = {}; ta.constructor[Symbol.species] = function(buffer, offset, length) { seen = [buffer === ta.buffer, offset, length]; return new Uint8Array(buffer, offset, length); }; var out = ta.subarray(1); seen.join(":") + ":" + out.join("-");'
	result := run(source, empty_dom(), strict_policy())
	assert result.ok, result.error
	assert result.value.display() == 'true:1:2:8-9'
}
