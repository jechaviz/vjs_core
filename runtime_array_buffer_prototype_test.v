module veloscript_core

fn test_runtime_array_buffer_species_accessor_is_configurable() {
	source := 'var desc = Object.getOwnPropertyDescriptor(ArrayBuffer, Symbol.species); var deleted = delete ArrayBuffer[Symbol.species]; desc.configurable + ":" + deleted + ":" + Object.hasOwn(ArrayBuffer, Symbol.species);'
	result := run(source, empty_dom(), strict_policy())
	assert result.ok
	assert result.value.display() == 'true:true:false'
}

fn test_runtime_array_buffer_species_accessor_is_not_writable() {
	source := 'var desc = Object.getOwnPropertyDescriptor(ArrayBuffer, Symbol.species); var original = ArrayBuffer[Symbol.species]; ArrayBuffer[Symbol.species] = Symbol.species; var after = ArrayBuffer[Symbol.species]; (desc.set === undefined) + ":" + (typeof desc.get) + ":" + (after === original) + ":" + Object.hasOwn(ArrayBuffer, Symbol.species);'
	result := run(source, empty_dom(), strict_policy())
	assert result.ok, result.error
	assert result.value.display() == 'true:function:true:true'
}

fn test_runtime_array_buffer_subclass_inherits_species_receiver() {
	source := 'class BufferA extends ArrayBuffer { constructor() { super(...arguments); } } class BufferB extends SharedArrayBuffer {} (BufferA[Symbol.species] === BufferA) + ":" + (BufferB[Symbol.species] === BufferB);'
	result := run(source, empty_dom(), strict_policy())
	assert result.ok, result.error
	assert result.value.display() == 'true:true'
}

fn test_runtime_array_buffer_species_symbols_and_override() {
	source := 'var before = false; var syms = Object.getOwnPropertySymbols(ArrayBuffer); for (var i = 0; i < syms.length; i++) { if (syms[i] === Symbol.species) before = true; } var calls = 0; function C(length) { calls += 100; return new ArrayBuffer(length); } Object.defineProperty(ArrayBuffer, Symbol.species, { get: function() { calls += 1; return C; }, configurable: true }); var sliced = new ArrayBuffer(3).slice(1); before + ":" + calls + ":" + sliced.byteLength + ":" + Object.hasOwn(ArrayBuffer, Symbol.species);'
	result := run(source, empty_dom(), strict_policy())
	assert result.ok, result.error
	assert result.value.display() == 'true:101:2:true'
}

fn test_runtime_array_buffer_species_delete_then_assign_materializes() {
	source := 'delete ArrayBuffer[Symbol.species]; var before = Object.hasOwn(ArrayBuffer, Symbol.species); function C(length) { return new ArrayBuffer(length + 1); } ArrayBuffer[Symbol.species] = C; var after = Object.hasOwn(ArrayBuffer, Symbol.species); var sliced = new ArrayBuffer(2).slice(0); before + ":" + after + ":" + sliced.byteLength;'
	result := run(source, empty_dom(), strict_policy())
	assert result.ok, result.error
	assert result.value.display() == 'false:true:3'
}

fn test_runtime_shared_array_buffer_species_accessor_is_lazy_own_symbol() {
	source := 'var desc = Object.getOwnPropertyDescriptor(SharedArrayBuffer, Symbol.species); var found = false; var syms = Object.getOwnPropertySymbols(SharedArrayBuffer); for (var i = 0; i < syms.length; i++) { if (syms[i] === Symbol.species) found = true; } var receiver = {}; found + ":" + desc.get.name + ":" + desc.get.length + ":" + (desc.get.call(receiver) === receiver);'
	result := run(source, empty_dom(), strict_policy())
	assert result.ok, result.error
	assert result.value.display() == 'true:get [Symbol.species]:0:true'
}

fn test_runtime_shared_array_buffer_species_accessor_is_not_writable() {
	source := 'var original = SharedArrayBuffer[Symbol.species]; SharedArrayBuffer[Symbol.species] = Symbol.species; (SharedArrayBuffer[Symbol.species] === original) + ":" + Object.hasOwn(SharedArrayBuffer, Symbol.species);'
	result := run(source, empty_dom(), strict_policy())
	assert result.ok, result.error
	assert result.value.display() == 'true:true'
}

fn test_runtime_array_buffer_prototype_detached_getter_metadata() {
	source := 'var desc = Object.getOwnPropertyDescriptor(ArrayBuffer.prototype, "detached"); var buffer = new ArrayBuffer(0); desc.get.name + ":" + desc.get.length + ":" + Object.getOwnPropertyDescriptor(desc.get, "name").writable + ":" + Object.getOwnPropertyDescriptor(desc.get, "length").writable + ":" + desc.get.call(buffer);'
	result := run(source, empty_dom(), strict_policy())
	assert result.ok
	assert result.value.display() == 'get detached:0:false:false:false'
}

fn test_runtime_array_buffer_prototype_accessors_are_configurable() {
	source := 'var desc = Object.getOwnPropertyDescriptor(ArrayBuffer.prototype, "byteLength"); var deleted = delete ArrayBuffer.prototype.byteLength; desc.configurable + ":" + deleted + ":" + Object.hasOwn(ArrayBuffer.prototype, "byteLength");'
	result := run(source, empty_dom(), strict_policy())
	assert result.ok, result.error
	assert result.value.display() == 'true:true:false'
}

fn test_runtime_array_buffer_prototype_resize_function_is_extensible() {
	source := 'Object.isExtensible(ArrayBuffer.prototype.resize);'
	result := run(source, empty_dom(), strict_policy())
	assert result.ok, result.error
	assert result.value.display() == 'true'
}

fn test_runtime_array_buffer_prototype_symbol_to_string_tag_metadata() {
	source := 'var desc = Object.getOwnPropertyDescriptor(ArrayBuffer.prototype, Symbol.toStringTag); ArrayBuffer.prototype[Symbol.toStringTag] + ":" + desc.writable + ":" + desc.enumerable + ":" + desc.configurable + ":" + Object.hasOwn(ArrayBuffer.prototype, Symbol.toStringTag);'
	result := run(source, empty_dom(), strict_policy())
	assert result.ok
	assert result.value.display() == 'ArrayBuffer:false:false:true:true'
}

fn test_runtime_array_buffer_prototype_constructor_metadata() {
	source := 'var d = Object.getOwnPropertyDescriptor(ArrayBuffer.prototype, "constructor"); (ArrayBuffer.prototype.constructor === ArrayBuffer) + ":" + d.writable + ":" + d.enumerable + ":" + d.configurable;'
	result := run(source, empty_dom(), strict_policy())
	assert result.ok, result.error
	assert result.value.display() == 'true:true:false:true'
}

fn test_runtime_array_buffer_prototype_getters_throw_type_error_for_invalid_receivers() {
	source := 'var getter = Object.getOwnPropertyDescriptor(ArrayBuffer.prototype, "maxByteLength").get; var caught = 0; for (var value of [undefined, null, 42, "1", true, false, Symbol("s")]) { try { getter.call(value); } catch (e) { if (e.name === "TypeError") caught += 1; } } caught;'
	result := run(source, empty_dom(), strict_policy())
	assert result.ok
	assert result.value.display() == '7'
}

fn test_runtime_array_buffer_prototype_getters_reject_shared_array_buffer() {
	source := 'var sab = new SharedArrayBuffer(4); var max = Object.getOwnPropertyDescriptor(ArrayBuffer.prototype, "maxByteLength"); var resizable = Object.getOwnPropertyDescriptor(ArrayBuffer.prototype, "resizable"); var caught = 0; try { max.get.call(sab); } catch (e) { if (e.name === "TypeError") caught += 1; } Object.defineProperties(sab, { maxByteLength: max, resizable: resizable }); try { sab.maxByteLength; } catch (e) { if (e.name === "TypeError") caught += 1; } try { sab.resizable; } catch (e) { if (e.name === "TypeError") caught += 1; } caught;'
	result := run(source, empty_dom(), strict_policy())
	assert result.ok
	assert result.value.display() == '3'
}
