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
