module veloscript_core

fn test_runtime_resizable_array_buffer_resize_coerces_new_length() {
	source := 'var log = []; var value = { valueOf: function() { log.push("valueOf"); return {}; }, toString: function() { log.push("toString"); return {}; } }; var b = new ArrayBuffer(0, {maxByteLength: 4}); var name = ""; try { b.resize(value); } catch (e) { name = e.name; } name + ":" + log.join(",");'
	result := run(source, empty_dom(), strict_policy())
	assert result.ok
	assert result.value.display() == 'TypeError:valueOf,toString'
}

fn test_runtime_resizable_array_buffer_rejects_bounds_and_fixed_resize() {
	too_small := run('new ArrayBuffer(4, {maxByteLength: 2});', empty_dom(), strict_policy())
	assert !too_small.ok
	assert too_small.error.contains('maxByteLength')
	negative := run('var name = ""; try { new ArrayBuffer(0, {maxByteLength: -1}); } catch (e) { name = e.name; } name;',
		empty_dom(), strict_policy())
	assert negative.ok
	assert negative.value.display() == 'RangeError'
	fixed := run('var b = new ArrayBuffer(2); b.resize(1);', empty_dom(), strict_policy())
	assert !fixed.ok
	assert fixed.error.contains('not resizable')
	fixed_caught := run('var b = new ArrayBuffer(2); var caught = ""; try { b.resize(1); } catch (e) { caught = e.name; } caught;',
		empty_dom(), strict_policy())
	assert fixed_caught.ok, fixed_caught.error
	assert fixed_caught.value.display() == 'TypeError'
}

fn test_runtime_resizable_array_buffer_resize_rejects_detached_before_resizable() {
	source := 'var b = new ArrayBuffer(1); $262.detachArrayBuffer(b); var caught = ""; try { b.resize(); } catch (e) { caught = e.name + ":" + e.message; } caught;'
	result := run(source, empty_dom(), strict_policy())
	assert result.ok, result.error
	assert result.value.display() == 'TypeError:ArrayBuffer is detached'
}

fn test_runtime_resizable_array_buffer_resize_coerces_length_before_detached_check() {
	source := 'function $DETACHBUFFER(buffer) { $262.detachArrayBuffer(buffer); } var b = new ArrayBuffer(4, {maxByteLength: 8}); var called = false; var caught = ""; try { b.resize({valueOf: function() { $DETACHBUFFER(b); called = true; return 0; }}); } catch (e) { caught = e.name; } called + ":" + caught + ":" + b.detached + ":" + b.byteLength;'
	result := run(source, empty_dom(), strict_policy())
	assert result.ok, result.error
	assert result.value.display() == 'true:TypeError:true:0'
}

fn test_runtime_resizable_array_buffer_resize_rejects_immutable_before_length_coercion() {
	source := 'var calls = []; var b = (new ArrayBuffer(4)).transferToImmutable(); var caught = ""; try { b.resize({valueOf: function() { calls.push("valueOf"); return 0; }}); } catch (e) { caught = e.name; } caught + ":" + calls.length;'
	result := run(source, empty_dom(), strict_policy())
	assert result.ok, result.error
	assert result.value.display() == 'TypeError:0'
}

fn test_runtime_resizable_array_buffer_resize_prunes_truncated_typed_array_slots() {
	source := 'var rab = new ArrayBuffer(4, {maxByteLength: 8}); var writer = new Uint8Array(rab); writer[3] = 7; rab.resize(2); rab.resize(4); new Uint8Array(rab).at(-1);'
	result := run(source, empty_dom(), strict_policy())
	assert result.ok, result.error
	assert result.value.display() == '0'
}

fn test_runtime_resizable_array_buffer_resize_returns_undefined() {
	source := 'var ab = new ArrayBuffer(4, {maxByteLength: 5}); var result = ab.resize(5); typeof result + ":" + typeof undefined + ":" + (result === undefined) + ":" + ab.byteLength;'
	result := run(source, empty_dom(), strict_policy())
	assert result.ok, result.error
	assert result.value.display() == 'undefined:undefined:true:5'
}

fn test_runtime_resizable_array_buffer_resize_passes_test262_same_value() {
	source := 'var ab = new ArrayBuffer(4, {maxByteLength: 5}); var result = ab.resize(5); assert.sameValue(result, undefined, "normal completion value"); ab.byteLength;'
	result := run(source, empty_dom(), test262_policy())
	assert result.ok, result.error
	assert result.value.display() == '5'
}

fn test_runtime_resizable_array_buffer_resize_matches_test262_fixture_flow() {
	source := 'var ab = new ArrayBuffer(4, {maxByteLength: 5}); var caught = false; var result; assert.sameValue(typeof ab.resize, "function"); try { result = ab.resize(5); } catch (_) { caught = true; } try { ab.slice(); } catch (_) { throw new Test262Error("The ArrayBuffer under test was detached"); } assert(caught || ab.byteLength === 5, "byteLength"); assert.sameValue(result, undefined, "normal completion value"); ab.byteLength;'
	result := run(source, empty_dom(), test262_policy())
	assert result.ok, result.error
	assert result.value.display() == '5'
}

fn test_runtime_array_buffer_instance_reads_inherited_prototype_methods() {
	source := 'var ab = new ArrayBuffer(4, {maxByteLength: 5}); var sab = new SharedArrayBuffer(1, {maxByteLength: 2}); var view = new DataView(new ArrayBuffer(1)); [typeof ab.resize, ab.resize.name, ab.resize.length, typeof sab.grow, typeof view.getUint8].join(":");'
	result := run(source, empty_dom(), test262_policy())
	assert result.ok, result.error
	assert result.value.display() == 'function:resize:1:function:function'
}

fn test_runtime_array_buffer_constructor_rejects_allocation_limits() {
	source := 'var a = ""; var b = ""; try { new ArrayBuffer(9007199254740991); } catch (e) { a = e.name; } try { new ArrayBuffer(-1); } catch (e) { b = e.name; } var c = new ArrayBuffer(-0.9).byteLength; a + ":" + b + ":" + c;'
	result := run(source, empty_dom(), strict_policy())
	assert result.ok
	assert result.value.display() == 'RangeError:RangeError:0'
}

fn test_runtime_data_view_uint8_reads_and_writes() {
	result := run('var v = new DataView(new ArrayBuffer(2)); v.setUint8(0, 257); v.setUint8(1, -1); v.getUint8(0) + ":" + v.getUint8(1) + ":" + v.byteLength;',
		empty_dom(), strict_policy())
	assert result.ok
	assert result.value.display() == '1:255:2'
}

fn test_runtime_data_view_int8_reads_and_writes() {
	result := run('var v = new DataView(new ArrayBuffer(2)); v.setInt8(0, -1); v.setInt8(1, 128); v.getInt8(0) + ":" + v.getUint8(0) + ":" + v.getInt8(1) + ":" + v.getUint8(1);',
		empty_dom(), strict_policy())
	assert result.ok
	assert result.value.display() == '-1:255:-128:128'
}
