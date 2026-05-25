module veloscript_core

fn test_runtime_array_buffer_species_accessor_is_configurable() {
	source := 'var desc = Object.getOwnPropertyDescriptor(ArrayBuffer, Symbol.species); var deleted = delete ArrayBuffer[Symbol.species]; desc.configurable + ":" + deleted + ":" + Object.hasOwn(ArrayBuffer, Symbol.species);'
	result := run(source, empty_dom(), strict_policy())
	assert result.ok
	assert result.value.display() == 'true:true:false'
}

fn test_runtime_array_buffer_prototype_detached_getter_metadata() {
	source := 'var desc = Object.getOwnPropertyDescriptor(ArrayBuffer.prototype, "detached"); var buffer = new ArrayBuffer(0); desc.get.name + ":" + desc.get.length + ":" + Object.getOwnPropertyDescriptor(desc.get, "name").writable + ":" + Object.getOwnPropertyDescriptor(desc.get, "length").writable + ":" + desc.get.call(buffer);'
	result := run(source, empty_dom(), strict_policy())
	assert result.ok
	assert result.value.display() == 'get detached:0:false:false:false'
}

fn test_runtime_array_buffer_prototype_resize_function_is_extensible() {
	source := 'Object.isExtensible(ArrayBuffer.prototype.resize);'
	result := run(source, empty_dom(), strict_policy())
	assert result.ok, result.error
	assert result.value.display() == 'true'
}

fn test_runtime_array_buffer_prototype_symbol_to_string_tag_metadata() {
	source := 'var desc = Object.getOwnPropertyDescriptor(ArrayBuffer.prototype, Symbol.toStringTag); ArrayBuffer.prototype[Symbol.toStringTag] + ":" + desc.writable + ":" + desc.enumerable + ":" + desc.configurable;'
	result := run(source, empty_dom(), strict_policy())
	assert result.ok
	assert result.value.display() == 'ArrayBuffer:false:false:true'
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
