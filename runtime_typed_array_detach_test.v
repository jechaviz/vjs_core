module veloscript_core

fn test_runtime_for_of_typed_array_iterator_observes_detach_between_steps() {
	source := 'var view = new Uint8Array(3); var count = 0; var caught = false; try { for (let key of view.keys()) { $262.detachArrayBuffer(view.buffer); count += 1; } } catch (e) { caught = e.name === "TypeError"; } count + ":" + caught;'
	result := run(source, empty_dom(), strict_policy())
	assert result.ok
	assert result.value.display() == '1:true'
}

fn test_runtime_for_of_typed_array_iterator_observes_harness_detach_wrapper() {
	source := 'function $DETACHBUFFER(buffer) { if (!$262 || typeof $262.detachArrayBuffer !== "function") { throw new Test262Error("No method available to detach an ArrayBuffer"); } $262.detachArrayBuffer(buffer); } var view = new Uint8Array(3); var count = 0; var caught = false; try { for (let key of view.keys()) { $DETACHBUFFER(view.buffer); count += 1; } } catch (e) { caught = e.name === "TypeError"; } count + ":" + caught;'
	result := run(source, empty_dom(), strict_policy())
	assert result.ok
	assert result.value.display() == '1:true'
}

fn test_runtime_repeated_typed_array_detach_iterators_start_fresh() {
	source := 'function $DETACHBUFFER(buffer) { $262.detachArrayBuffer(buffer); } function runOne(TA) { var typedArray = new TA(5); var i = 0; try { for (let key of typedArray.keys()) { $DETACHBUFFER(typedArray.buffer); i++; } } catch (e) {} return i; } runOne(Uint8Array) + ":" + runOne(Int8Array) + ":" + runOne(Float64Array);'
	result := run(source, empty_dom(), strict_policy())
	assert result.ok
	assert result.value.display() == '1:1:1'
}

fn test_runtime_typed_array_entries_observe_resizable_buffer_growth() {
	source := 'var b = new ArrayBuffer(4, {maxByteLength: 6}); var view = new Uint8Array(b); view[0] = 1; view[1] = 2; view[2] = 3; view[3] = 4; var iter = Array.prototype.entries.call(view); var a = iter.next().value; b.resize(6); var c = iter.next().value; var d = iter.next().value; var e = iter.next().value; var f = iter.next().value; var g = iter.next().value; a[0] + "=" + a[1] + "," + c[0] + "=" + c[1] + "," + d[0] + "=" + d[1] + "," + e[0] + "=" + e[1] + "," + f[0] + "=" + f[1] + "," + g[0] + "=" + g[1];'
	result := run(source, empty_dom(), strict_policy())
	assert result.ok, result.error
	assert result.value.display() == '0=1,1=2,2=3,3=4,4=0,5=0'
}

fn test_runtime_typed_array_fixed_entries_throw_after_resize_out_of_bounds() {
	source := 'var b = new ArrayBuffer(4, {maxByteLength: 8}); var view = new Uint8Array(b, 0, 4); var iter = Array.prototype.entries.call(view); iter.next(); iter.next(); b.resize(3); var caught = ""; try { iter.next(); } catch (e) { caught = e.name; } caught;'
	result := run(source, empty_dom(), strict_policy())
	assert result.ok, result.error
	assert result.value.display() == 'TypeError'
}

fn test_runtime_typed_array_offset_tracking_entries_throw_after_resize_out_of_bounds() {
	source := 'var b = new ArrayBuffer(4, {maxByteLength: 8}); var view = new Uint8Array(b, 2); var iter = Array.prototype.entries.call(view); b.resize(1); var caught = ""; try { iter.next(); } catch (e) { caught = e.name; } caught;'
	result := run(source, empty_dom(), strict_policy())
	assert result.ok, result.error
	assert result.value.display() == 'TypeError'
}

fn test_runtime_arrow_assert_throws_typed_array_detach_iterator_preserves_body_count() {
	source := 'function $DETACHBUFFER(buffer) { $262.detachArrayBuffer(buffer); } function assertThrows(fn) { try { fn(); return "none"; } catch (e) { return e.name; } } var typedArray = new Uint8Array(5); var i = 0; var name = assertThrows(() => { for (let key of typedArray.keys()) { $DETACHBUFFER(typedArray.buffer); i++; } }); name + ":" + i;'
	result := run(source, empty_dom(), strict_policy())
	assert result.ok
	assert result.value.display() == 'TypeError:1'
}

fn test_runtime_bound_typed_array_callback_detach_iterator_preserves_body_count() {
	source := 'function $DETACHBUFFER(buffer) { $262.detachArrayBuffer(buffer); } function assertThrows(fn) { try { fn(); return "none"; } catch (e) { return e.name + "|" + e.message; } } function run(f) { return f.bind(undefined, Uint8Array)(); } run((TA) => { var typedArray = new TA(5); var i = 0; var marker = typeof typedArray.keys; var name = assertThrows(() => { for (let key of typedArray.keys()) { try { $DETACHBUFFER(typedArray.buffer); marker = "after"; i++; } catch (e) { marker = e.name; throw e; } } }); return name + ":" + i + ":" + marker; });'
	result := run(source, empty_dom(), strict_policy())
	assert result.ok
	assert result.value.display() == 'TypeError|ArrayBuffer is detached:1:after'
}

fn test_runtime_test262_typed_array_detach_iterator_assert_throws_fast_path() {
	source := 'function assert(value, message) { if (!value) throw new Test262Error(message); } assert.throws = function() { throw new Test262Error("slow throws"); }; function $DETACHBUFFER(buffer) { $262.detachArrayBuffer(buffer); } function testWithAllTypedArrayConstructors(f, constructors, include, exclude) { throw new Test262Error("slow factories"); } testWithAllTypedArrayConstructors(function(TA, makeCtorArg) { var typedArray = new TA(makeCtorArg(5)); var i = 0; assert.throws(TypeError, function() { for (let key of typedArray.keys()) { $DETACHBUFFER(typedArray.buffer); i++; } }); assert(i === 1, "body count"); }, null, null, ["immutable"]); "ok";'
	result := run(source, empty_dom(), RuntimePolicy{
		test262_harness_accelerators: true
	})
	assert result.ok, result.error
	assert result.value.display() == 'undefined'
	assert 'veloscript.phase=typed_array_detach_iterator_fast' in result.diagnostics
}
