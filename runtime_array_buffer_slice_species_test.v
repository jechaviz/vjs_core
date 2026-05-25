module veloscript_core

fn test_runtime_array_buffer_slice_rejects_nonconstructor_species() {
	source := 'var b = new ArrayBuffer(8); var species = { marker: 123 }; b.constructor = species; var marker = b.constructor.marker; var a = false; var c = false; species[Symbol.species] = {}; try { b.slice(); } catch (e) { a = e.name === "TypeError"; } species[Symbol.species] = Function.prototype; try { b.slice(); } catch (e) { c = e.name === "TypeError"; } marker + ":" + a + ":" + c;'
	result := run(source, empty_dom(), strict_policy())
	assert result.ok
	assert result.value.display() == '123:true:true'
}

fn test_runtime_array_buffer_slice_rejects_immutable_species_result_after_bounds() {
	source := 'var calls = []; var species = {}; var b = new ArrayBuffer(8); species[Symbol.species] = function(length) { calls.push("species:" + length); return b.sliceToImmutable(); }; b.constructor = species; var start = { valueOf(){ calls.push("start"); return 1; } }; var end = { valueOf(){ calls.push("end"); return 2; } }; var caught = ""; try { b.slice(start, end); } catch (e) { caught = e.name; } caught + ":" + calls.join(",");'
	result := run(source, empty_dom(), strict_policy())
	assert result.ok, result.error
	assert result.value.display() == 'TypeError:start,end,species:1'
}

fn test_runtime_array_buffer_slice_preserves_larger_species_result_length() {
	source := 'var species = {}; species[Symbol.species] = function(length) { return new ArrayBuffer(10); }; var b = new ArrayBuffer(8); b.constructor = species; b.slice().byteLength;'
	result := run(source, empty_dom(), strict_policy())
	assert result.ok, result.error
	assert result.value.display() == '10'
}

fn test_runtime_array_buffer_slice_rejects_same_species_result() {
	source := 'var species = {}; var b = new ArrayBuffer(8); species[Symbol.species] = function(length) { return b; }; b.constructor = species; var caught = ""; try { b.slice(); } catch (e) { caught = e.name; } caught;'
	result := run(source, empty_dom(), strict_policy())
	assert result.ok, result.error
	assert result.value.display() == 'TypeError'
}

fn test_runtime_array_buffer_reflect_construct_uses_new_target_realm_prototype() {
	source := 'var other = $262.createRealm().global; var C = new other.Function(); C.prototype = null; var o = Reflect.construct(ArrayBuffer, [], C); typeof C + ":" + o.byteLength + ":" + (Object.getPrototypeOf(o) === other.ArrayBuffer.prototype);'
	result := run(source, empty_dom(), strict_policy())
	assert result.ok
	assert result.value.display() == 'function:0:true'
}

fn test_runtime_array_buffer_reflect_construct_uses_new_target_prototype_accessor() {
	source := 'var first = Reflect.construct(ArrayBuffer, [8], Object); var newTarget = function() {}.bind(null); Object.defineProperty(newTarget, "prototype", { get: function() { return Array.prototype; } }); var second = Reflect.construct(ArrayBuffer, [16], newTarget); (Object.getPrototypeOf(first) === Object.prototype) + ":" + (Object.getPrototypeOf(second) === Array.prototype);'
	result := run(source, empty_dom(), strict_policy())
	assert result.ok
	assert result.value.display() == 'true:true'
}

fn test_runtime_array_buffer_slice_rejects_detached_receiver() {
	source := 'var b = new ArrayBuffer(4); b.transferToFixedLength(5); var direct = false; var detached = b.detached; try { b.slice(); } catch (e) { direct = e.name === "TypeError"; } var viaCall = false; try { ArrayBuffer.prototype.slice.call(b); } catch (e) { viaCall = e.name === "TypeError"; } detached + ":" + direct + ":" + viaCall;'
	result := run(source, empty_dom(), strict_policy())
	assert result.ok
	assert result.value.display() == 'true:true:true'
}

fn test_runtime_array_buffer_transfer_copies_uint8_view_writes() {
	source := 'var source = new ArrayBuffer(4); var sourceArray = new Uint8Array(source); sourceArray[0] = 1; sourceArray[1] = 2; sourceArray[2] = 3; sourceArray[3] = 4; var dest = source.transferToFixedLength(5); new Uint8Array(dest).join("-") + ":" + source.detached;'
	result := run(source, empty_dom(), strict_policy())
	assert result.ok
	assert result.value.display() == '1-2-3-4-0:true'
}
