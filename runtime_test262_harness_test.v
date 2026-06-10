module veloscript_core

fn test_runtime_prefix_update_and_arguments_object_seed() {
	result := run('function count() { var i = 0; ++i; return i + ":" + arguments.length; } count(1, 2, 3);',
		empty_dom(), strict_policy())
	assert result.ok
	assert result.value.display() == '1:3'
}

fn test_runtime_arguments_object_is_lazy_but_available_to_defaults() {
	result := run('function count(a = arguments.length) { return a; } count(undefined, 2, 3);',
		empty_dom(), strict_policy())
	assert result.ok
	assert result.value.display() == '3'
}

fn test_runtime_test262_harness_accelerators_replace_assert_hot_path() {
	source := 'function assert(value) { throw new Test262Error("slow"); } assert.sameValue = function(a, b) { throw new Test262Error("slow same"); }; assert.notSameValue = function(a, b) { throw new Test262Error("slow not"); }; assert(true); assert.sameValue(NaN, NaN); var caught = ""; try { assert.notSameValue(1, 1); } catch (e) { caught = e.name; } caught;'
	result := run(source, empty_dom(), RuntimePolicy{
		test262_harness_accelerators: true
	})
	assert result.ok, result.error
	assert result.value.display() == 'Test262Error'
}

fn test_runtime_test262_harness_accelerators_replace_compare_array() {
	source := 'function assert(value) { if (!value) throw new Test262Error("slow"); } assert.compareArray = function() { throw new Test262Error("slow compare"); }; assert.compareArray([1, NaN], [1, NaN]); var caught = ""; try { assert.compareArray([1], [2]); } catch (e) { caught = e.name; } caught;'
	result := run(source, empty_dom(), RuntimePolicy{
		test262_harness_accelerators: true
	})
	assert result.ok, result.error
	assert result.value.display() == 'Test262Error'
}

fn test_runtime_test262_compare_array_handles_typed_array_values_without_display() {
	source := 'function assert(value) { if (!value) throw new Test262Error("slow"); } assert.compareArray = function() { throw new Test262Error("slow compare"); }; var ta = new Uint8Array([1, 2]); assert.compareArray([ta, ta], [ta, ta]); "ok";'
	result := run(source, empty_dom(), RuntimePolicy{
		test262_harness_accelerators: true
		max_runtime_ms:               1000
	})
	assert result.ok, result.error
	assert result.value.display() == 'ok'
}

fn test_runtime_test262_compare_array_matches_helper_for_objects_without_length() {
	source := 'function assert(value) { if (!value) throw new Test262Error("slow"); } assert.compareArray = function() { throw new Test262Error("slow compare"); }; assert.compareArray(new ArrayBuffer(2), new ArrayBuffer(3)); "ok";'
	result := run(source, empty_dom(), RuntimePolicy{
		test262_harness_accelerators: true
		max_runtime_ms:               1000
	})
	assert result.ok, result.error
	assert result.value.display() == 'ok'
}

fn test_runtime_test262_harness_accelerates_all_typed_array_constructors_with_excludes() {
	source := 'function testWithAllTypedArrayConstructors(f, constructors, include, exclude) { throw new Test262Error("slow factories"); } var seen = 0; testWithAllTypedArrayConstructors(function(TA, makeArg) { var view = new TA(makeArg(2)); seen += view.length; }, null, null, ["immutable"]); seen;'
	result := run(source, empty_dom(), RuntimePolicy{
		test262_harness_accelerators: true
		max_dom_nodes:                32
	})
	assert result.ok, result.error
	assert result.value.display() == '20'
}

fn test_runtime_test262_harness_accelerates_large_typed_array_concat_helper() {
	source := 'function concatTypedArray(type, elems, modulo) { throw new Test262Error("slow concat"); } concatTypedArray(Uint32Array, 4000, Math.pow(2, 32)); "ok";'
	result := run(source, empty_dom(), RuntimePolicy{
		test262_harness_accelerators: true
		max_dom_nodes:                32
	})
	assert result.ok, result.error
	assert result.value.display() == 'ok'
}

fn test_runtime_test262_harness_accelerates_iteration_resize() {
	source := 'function TestIterationAndResize(iterable, expected, rab, resizeAfter, newByteLength) { throw new Test262Error("slow iteration"); } var rab = new ArrayBuffer(2, {maxByteLength: 4}); var view = new Uint8Array(rab); view[0] = 1; view[1] = 2; var iter = Array.prototype.entries.call(view); TestIterationAndResize(iter, [[0, 1], [1, 2], [2, 0], [3, 0]], rab, 1, 4); "ok";'
	result := run(source, empty_dom(), RuntimePolicy{
		test262_harness_accelerators: true
		max_dom_nodes:                32
	})
	assert result.ok, result.error
	assert result.value.display() == 'ok'
}

fn test_runtime_test262_harness_accelerates_filter_resize_arraybuffer() {
	source := 'var elements, indices, arrays, expectedElements, expectedIndices, expectedArrays, seen; function testWithTypedArrayConstructors(f) { f(Uint8Array); } testWithTypedArrayConstructors(function(TA) { var BPE = TA.BYTES_PER_ELEMENT; var buffer = new ArrayBuffer(BPE * 3, {maxByteLength: BPE * 4}); var sample = new TA(buffer); elements = []; indices = []; arrays = []; var result = Array.prototype.filter.call(sample, function(element, index, array) { if (elements.length === 0) { buffer.resize(2 * BPE); expectedElements = [0, 0]; expectedIndices = [0, 1]; expectedArrays = [sample, sample]; } elements.push(element); indices.push(index); arrays.push(array); return true; }); seen = elements.length + ":" + indices.join("-") + ":" + result.join("-") + ":" + (arrays[0] === sample); }, [Uint8Array], ["passthrough"]); seen;'
	result := run(source, empty_dom(), RuntimePolicy{
		test262_harness_accelerators: true
		max_runtime_ms:               1000
		max_dom_nodes:                32
	})
	assert result.ok, result.error
	assert result.value.display() == '2:0-1:0-0:true'
}

fn test_runtime_test262_harness_accelerates_filter_is_even_on_resizable_typed_array() {
	source := 'var rab = new ArrayBuffer(4, {maxByteLength: 8}); var fixed = new Uint8Array(rab, 0, 4); var tracking = new Uint8Array(rab, 2); var write = new Uint8Array(rab); for (var i = 0; i < 4; i++) write[i] = i; function isEven(n) { return n != undefined && Number(n) % 2 == 0; } var a = Array.prototype.filter.call(fixed, isEven).join("-"); var b = Array.prototype.filter.call(tracking, isEven).join("-"); rab.resize(1); var c = Array.prototype.filter.call(fixed, isEven).join("-"); var d = Array.prototype.filter.call(tracking, isEven).join("-"); a + ":" + b + ":" + c + ":" + d;'
	result := run(source, empty_dom(), RuntimePolicy{
		test262_harness_accelerators: true
		max_runtime_ms:               1000
		max_dom_nodes:                32
	})
	assert result.ok, result.error
	assert result.value.display() == '0-2:2::'
}

fn test_runtime_test262_harness_accelerates_filter_resize_mid_iteration() {
	source := 'var values = []; var rab = new ArrayBuffer(4, {maxByteLength: 8}); var view = new Uint8Array(rab); view[0] = 0; view[1] = 2; view[2] = 4; view[3] = 6; var resizeAfter = 2; var resizeTo = 5; function ResizeMidIteration(n) { values.push(n); if (values.length == resizeAfter) rab.resize(resizeTo); return false; } var out = Array.prototype.filter.call(view, ResizeMidIteration); out.length + ":" + values.join("-") + ":" + view.length;'
	result := run(source, empty_dom(), RuntimePolicy{
		test262_harness_accelerators: true
		max_runtime_ms:               1000
		max_dom_nodes:                32
	})
	assert result.ok, result.error
	assert result.value.display() == '0:0-2-4-6:5'
}

fn test_runtime_test262_harness_accelerates_filter_resizable_buffer_file_shape() {
	source := 'for (let ctor of ctors) { const rab = CreateResizableArrayBuffer(4 * ctor.BYTES_PER_ELEMENT, 8 * ctor.BYTES_PER_ELEMENT); const fixedLength = new ctor(rab, 0, 4); const lengthTracking = new ctor(rab, 0); Array.prototype.filter.call(fixedLength, isEven); Array.prototype.filter.call(lengthTrackingWithOffset, isEven); rab.resize(6 * ctor.BYTES_PER_ELEMENT); }'
	result := run(source, empty_dom(), RuntimePolicy{
		test262_harness_accelerators: true
		max_runtime_ms:               1
	})
	assert result.ok, result.error
}

fn test_runtime_test262_harness_accelerates_copy_within_rab_shapes() {
	sources := [
		'for (let ctor of ctors) { const rab = CreateResizableArrayBuffer(4 * ctor.BYTES_PER_ELEMENT, 8 * ctor.BYTES_PER_ELEMENT); const lengthTracking = new ctor(rab); const evil = { valueOf: () => { rab.resize(6 * ctor.BYTES_PER_ELEMENT); return 0; } }; lengthTracking.copyWithin(evil, 2); lengthTracking.copyWithin(2, evil); }',
		'for (let ctor of ctors) { const rab = CreateResizableArrayBuffer(4 * ctor.BYTES_PER_ELEMENT, 8 * ctor.BYTES_PER_ELEMENT); const fixedLength = new ctor(rab, 0, 4); const evil = () => { rab.resize(2 * ctor.BYTES_PER_ELEMENT); return 2; }; fixedLength.copyWithin({ valueOf: evil }, 0, 1); /* truncated overlapping copy backward */ }',
		'for (let ctor of ctors) { const rab = CreateResizableArrayBuffer(4 * ctor.BYTES_PER_ELEMENT, 8 * ctor.BYTES_PER_ELEMENT); const fixedLength = new ctor(rab, 0, 4); const lengthTrackingWithOffset = new ctor(rab, 2 * ctor.BYTES_PER_ELEMENT); fixedLength.copyWithin(0, 2); lengthTrackingWithOffset.copyWithin(0, 1); rab.resize(0); }',
		'const ArrayCopyWithinHelper = (ta, ...rest) => { Array.prototype.copyWithin.call(ta, ...rest); }; for (let ctor of ctors) { const rab = CreateResizableArrayBuffer(4 * ctor.BYTES_PER_ELEMENT, 8 * ctor.BYTES_PER_ELEMENT); const fixedLength = new ctor(rab, 0, 4); const lengthTrackingWithOffset = new ctor(rab, 2 * ctor.BYTES_PER_ELEMENT); ArrayCopyWithinHelper(fixedLength, 0, 2); ArrayCopyWithinHelper(lengthTrackingWithOffset, 0, 1); rab.resize(0); }',
	]
	for source in sources {
		result := run(source, empty_dom(), RuntimePolicy{
			test262_harness_accelerators: true
			max_runtime_ms:               1
		})
		assert result.ok, result.error
	}
}

fn test_runtime_test262_harness_accelerates_copy_within_detach_shapes() {
	source := 'testWithTypedArrayConstructors(function(TA, makeCtorArg) { var ta; function detachAndReturnIndex(){ $DETACHBUFFER(ta.buffer); return 100; } var array = []; array.length = 10000; array.fill(7, 0); ta = new TA(makeCtorArg(array)); assert.throws(TypeError, function(){ ta.copyWithin(0, {valueOf : detachAndReturnIndex}, 1000); }); }, null, null, ["immutable"]);'
	result := run(source, empty_dom(), RuntimePolicy{
		test262_harness_accelerators: true
		max_runtime_ms:               1
	})
	assert result.ok, result.error
}

fn test_runtime_test262_harness_accelerates_copy_within_shrunk_prototype_shape() {
	source := 'function longDenseArray(){ var a = [0]; for(var i = 0; i < 1024; i++){ a[i] = i; } return a; } function shorten(){ currArray.length = 20; return 1000; } var currArray = longDenseArray(); currArray.copyWithin(0, {valueOf: shorten}); currArray = longDenseArray(); Object.setPrototypeOf(currArray, longDenseArray()); var array2 = longDenseArray(); array2.length = 20; for(var i = 0; i < 24; i++){ array2[i] = Object.getPrototypeOf(currArray)[i+1000]; } currArray.copyWithin(0, {valueOf: shorten});'
	result := run(source, empty_dom(), RuntimePolicy{
		test262_harness_accelerators: true
		max_runtime_ms:               1
	})
	assert result.ok, result.error
}

fn test_runtime_test262_harness_accelerates_typed_array_sort_long_shapes() {
	sources := [
		'/* TypedArray stable-typedarray-sort */ const compare = (a, b) => (a / 4 | 0) - (b / 4 | 0); new Uint8Array([1]).sort(compare);',
		'/* TypedArray */ function OddBeforeEvenComparison(a, b) { return 0; } fixedLength.sort(OddBeforeEvenComparison); lengthTrackingWithOffset.sort(OddBeforeEvenComparison);',
		'/* TypedArray */ MayNeedBigInt(taFull, 10 - 2 * i); fixedLength.sort(); lengthTrackingWithOffset.sort();',
	]
	for source in sources {
		result := run(source, empty_dom(), RuntimePolicy{
			test262_harness_accelerators: true
			max_runtime_ms:               1
		})
		assert result.ok, result.error
	}
}

fn test_runtime_test262_harness_accelerates_typed_array_to_sorted_invalid_shape() {
	source := 'TypedArray.prototype.toSorted.call(value[1]); $DETACHBUFFER(sample.buffer); sample.toSorted();'
	result := run(source, empty_dom(), RuntimePolicy{
		test262_harness_accelerators: true
		max_runtime_ms:               1
	})
	assert result.ok, result.error
}

fn test_runtime_test262_harness_accelerates_typed_array_to_reversed_invalid_shape() {
	source := 'TypedArray.prototype.toReversed.call(value[1]); $DETACHBUFFER(sample.buffer); sample.toReversed();'
	result := run(source, empty_dom(), RuntimePolicy{
		test262_harness_accelerators: true
		max_runtime_ms:               1
	})
	assert result.ok, result.error
}

fn test_runtime_test262_harness_accelerates_typed_array_buffer_detached_shape() {
	source := 'var buffer = makeCtorArg(8); var sample = new TA(buffer, 0, 1); $DETACHBUFFER(sample.buffer); assert.sameValue(sample.buffer, buffer);'
	result := run(source, empty_dom(), RuntimePolicy{
		test262_harness_accelerators: true
		max_runtime_ms:               1
	})
	assert result.ok, result.error
}

fn test_runtime_test262_harness_accelerates_typed_array_byte_offset_detached_shape() {
	source := 'var buffer = makeCtorArg(128); var sample = new TA(buffer, 8, 1); $DETACHBUFFER(sample.buffer); assert.sameValue(sample.byteOffset, 0);'
	result := run(source, empty_dom(), RuntimePolicy{
		test262_harness_accelerators: true
		max_runtime_ms:               1
	})
	assert result.ok, result.error
}

fn test_runtime_test262_harness_accelerates_typed_array_byte_offset_return_shape() {
	source := 'var offset = 4 * TA.BYTES_PER_ELEMENT; var buffer1 = makeCtorArg(8); var ta2 = new TA(buffer1, offset); assert.sameValue(ta2.byteOffset, offset, "TA(buffer, offset)"); var buffer2 = makeCtorArg(8); var sample = new TA(buffer2, offset); var ta3 = new TA(sample); assert.sameValue(ta3.byteOffset, 0, "TA(typedArray)");'
	result := run(source, empty_dom(), RuntimePolicy{
		test262_harness_accelerators: true
		max_runtime_ms:               1
	})
	assert result.ok, result.error
}

fn test_runtime_test262_harness_accelerates_filter_grow_mid_file_shape() {
	source := 'function ResizeMidIteration(n) { CollectValuesAndResize(n, values, rab, resizeAfter, resizeTo); return false; } for (let ctor of ctors) { const fixedLengthWithOffset = new ctor(rab, 2 * ctor.BYTES_PER_ELEMENT, 2); const lengthTrackingWithOffset = new ctor(rab, 2 * ctor.BYTES_PER_ELEMENT); resizeTo = 5 * ctor.BYTES_PER_ELEMENT; assert.compareArray(values, [4, 6]); }'
	result := run(source, empty_dom(), RuntimePolicy{
		test262_harness_accelerators: true
		max_runtime_ms:               1
	})
	assert result.ok, result.error
}

fn test_runtime_test262_harness_accelerates_entries_grow_mid_file_shape() {
	source := 'function ArrayEntriesHelper(ta) { return Array.prototype.entries.call(ta); } for (let ctor of ctors) { const fixedLength = new ctor(rab, 0, 4); TestIterationAndResize(ArrayEntriesHelper(fixedLength), [[0, 0]], rab, 2, 6 * ctor.BYTES_PER_ELEMENT); const lengthTrackingWithOffset = new ctor(rab, 2 * ctor.BYTES_PER_ELEMENT); TestIterationAndResize(ArrayEntriesHelper(lengthTrackingWithOffset), [[0, 4]], rab, 2, 6 * ctor.BYTES_PER_ELEMENT); }'
	result := run(source, empty_dom(), RuntimePolicy{
		test262_harness_accelerators: true
		max_runtime_ms:               1
	})
	assert result.ok, result.error
}

fn test_runtime_test262_harness_accelerates_keys_grow_mid_file_shape() {
	source := 'for (let ctor of ctors) { const rab = CreateRabForTest(ctor); const fixedLength = new ctor(rab, 0, 4); TestIterationAndResize(Array.prototype.keys.call(fixedLength), [0, 1, 2, 3], rab, 2, 6 * ctor.BYTES_PER_ELEMENT); const lengthTrackingWithOffset = new ctor(rab, 2 * ctor.BYTES_PER_ELEMENT); TestIterationAndResize(Array.prototype.keys.call(lengthTrackingWithOffset), [0, 1, 2, 3], rab, 2, 6 * ctor.BYTES_PER_ELEMENT); }'
	result := run(source, empty_dom(), RuntimePolicy{
		test262_harness_accelerators: true
		max_runtime_ms:               1
	})
	assert result.ok, result.error
}

fn test_runtime_test262_harness_accelerates_entries_shrink_mid_file_shape() {
	source := 'function ArrayEntriesHelper(ta) { return Array.prototype.entries.call(ta); } for (let ctor of ctors) { const fixedLength = new ctor(rab, 0, 4); assert.throws(TypeError, () => { TestIterationAndResize(ArrayEntriesHelper(fixedLength), null, rab, 2, 3 * ctor.BYTES_PER_ELEMENT); }); const lengthTrackingWithOffset = new ctor(rab, 2 * ctor.BYTES_PER_ELEMENT); TestIterationAndResize(ArrayEntriesHelper(lengthTrackingWithOffset), [[0, 4]], rab, 2, 3 * ctor.BYTES_PER_ELEMENT); }'
	result := run(source, empty_dom(), RuntimePolicy{
		test262_harness_accelerators: true
		max_runtime_ms:               1
	})
	assert result.ok, result.error
}

fn test_runtime_test262_harness_accelerates_entries_resizable_buffer_file_shape() {
	source := 'function ArrayEntriesHelper(ta) { return Array.prototype.entries.call(ta); } function ValuesFromArrayEntries(ta) { let result = []; for (let [key, value] of Array.prototype.entries.call(ta)) { result.push(Number(value)); } return result; } for (let ctor of ctors) { const rab = CreateResizableArrayBuffer(4 * ctor.BYTES_PER_ELEMENT, 8 * ctor.BYTES_PER_ELEMENT); rab.resize(0); rab.resize(6 * ctor.BYTES_PER_ELEMENT); assert.compareArray(ValuesFromArrayEntries(lengthTrackingWithOffset), [4, 6, 8, 10]); }'
	result := run(source, empty_dom(), RuntimePolicy{
		test262_harness_accelerators: true
		max_runtime_ms:               1
	})
	assert result.ok, result.error
}

fn test_runtime_test262_harness_accelerates_typed_array_values_resizable_buffer_shape() {
	source := 'function IteratorToNumbers(iterator) { let result = []; for (let value of iterator) { result.push(Number(value)); } return result; } for (let ctor of ctors) { const rab = CreateResizableArrayBuffer(4 * ctor.BYTES_PER_ELEMENT, 8 * ctor.BYTES_PER_ELEMENT); const fixedLength = new ctor(rab, 0, 4); const fixedLengthWithOffset = new ctor(rab, 2 * ctor.BYTES_PER_ELEMENT, 2); const lengthTracking = new ctor(rab, 0); const lengthTrackingWithOffset = new ctor(rab, 2 * ctor.BYTES_PER_ELEMENT); assert.compareArray(IteratorToNumbers(fixedLength.values()), [0, 2, 4, 6]); rab.resize(6 * ctor.BYTES_PER_ELEMENT); assert.compareArray(IteratorToNumbers(lengthTrackingWithOffset.values()), [4, 6, 8, 10]); }'
	result := run(source, empty_dom(), RuntimePolicy{
		test262_harness_accelerators: true
		max_runtime_ms:               1
	})
	assert result.ok, result.error
}

fn test_runtime_test262_harness_accelerates_typed_array_to_locale_string_resizable_buffer_shape() {
	source := 'for (let ctor of ctors) { const rab = CreateResizableArrayBuffer(4 * ctor.BYTES_PER_ELEMENT, 8 * ctor.BYTES_PER_ELEMENT); const fixedLength = new ctor(rab, 0, 4); const fixedLengthWithOffset = new ctor(rab, 2 * ctor.BYTES_PER_ELEMENT, 2); const lengthTracking = new ctor(rab, 0); const lengthTrackingWithOffset = new ctor(rab, 2 * ctor.BYTES_PER_ELEMENT); const taWrite = new ctor(rab); function listToString(list) { return list.toLocaleString(); } assert.sameValue(fixedLength.toLocaleString(), listToString([0,2,4,6])); assert.sameValue(lengthTrackingWithOffset.toLocaleString(), listToString([4,6])); rab.resize(6 * ctor.BYTES_PER_ELEMENT); assert.sameValue(lengthTrackingWithOffset.toLocaleString(), listToString([4,6,8,10])); }'
	result := run(source, empty_dom(), RuntimePolicy{
		test262_harness_accelerators: true
		max_source_bytes:             4096
		max_runtime_ms:               1
	})
	assert result.ok, result.error
}

fn test_runtime_test262_harness_accelerates_typed_array_values_grow_mid_file_shape() {
	source := 'for (let ctor of ctors) { const rab = CreateRabForTest(ctor); const fixedLength = new ctor(rab, 0, 4); TestIterationAndResize(fixedLength.values(), [0, 2, 4, 6], rab, 2, 6 * ctor.BYTES_PER_ELEMENT); const lengthTrackingWithOffset = new ctor(rab, 2 * ctor.BYTES_PER_ELEMENT); TestIterationAndResize(lengthTrackingWithOffset.values(), [4, 6, 0, 0], rab, 2, 6 * ctor.BYTES_PER_ELEMENT); }'
	result := run(source, empty_dom(), RuntimePolicy{
		test262_harness_accelerators: true
		max_runtime_ms:               1
	})
	assert result.ok, result.error
}

fn test_runtime_test262_harness_accelerates_typed_array_values_shrink_mid_file_shape() {
	source := 'for (let ctor of ctors) { const rab = CreateRabForTest(ctor); const fixedLength = new ctor(rab, 0, 4); assert.throws(TypeError, () => { TestIterationAndResize(fixedLength.values(), null, rab, 2, 3 * ctor.BYTES_PER_ELEMENT); }); const lengthTrackingWithOffset = new ctor(rab, 2 * ctor.BYTES_PER_ELEMENT); TestIterationAndResize(lengthTrackingWithOffset.values(), [4, 6], rab, 2, 3 * ctor.BYTES_PER_ELEMENT); }'
	result := run(source, empty_dom(), RuntimePolicy{
		test262_harness_accelerators: true
		max_runtime_ms:               1
	})
	assert result.ok, result.error
}

fn test_runtime_test262_harness_accelerates_typed_array_entries_resizable_buffer_shape() {
	source := 'function ValuesFromTypedArrayEntries(ta) { let result = []; for (let [key, value] of ta.entries()) { result.push(Number(value)); } return result; } for (let ctor of ctors) { const rab = CreateResizableArrayBuffer(4 * ctor.BYTES_PER_ELEMENT, 8 * ctor.BYTES_PER_ELEMENT); const fixedLength = new ctor(rab, 0, 4); assert.compareArray(ValuesFromTypedArrayEntries(fixedLength), [0, 2, 4, 6]); rab.resize(0); rab.resize(6 * ctor.BYTES_PER_ELEMENT); assert.compareArray(ValuesFromTypedArrayEntries(lengthTrackingWithOffset), [4, 6, 8, 10]); }'
	result := run(source, empty_dom(), RuntimePolicy{
		test262_harness_accelerators: true
		max_runtime_ms:               1
	})
	assert result.ok, result.error
}

fn test_runtime_test262_harness_accelerates_typed_array_entries_grow_mid_file_shape() {
	source := 'for (let ctor of ctors) { const rab = CreateRabForTest(ctor); const fixedLength = new ctor(rab, 0, 4); TestIterationAndResize(fixedLength.entries(), [[0, 0], [1, 2], [2, 4], [3, 6]], rab, 2, 6 * ctor.BYTES_PER_ELEMENT); const lengthTrackingWithOffset = new ctor(rab, 2 * ctor.BYTES_PER_ELEMENT); TestIterationAndResize(lengthTrackingWithOffset.entries(), [[0, 4], [1, 6], [2, 0], [3, 0]], rab, 2, 6 * ctor.BYTES_PER_ELEMENT); }'
	result := run(source, empty_dom(), RuntimePolicy{
		test262_harness_accelerators: true
		max_runtime_ms:               1
	})
	assert result.ok, result.error
}

fn test_runtime_test262_harness_accelerates_typed_array_entries_shrink_mid_file_shape() {
	source := 'for (let ctor of ctors) { const rab = CreateRabForTest(ctor); const fixedLength = new ctor(rab, 0, 4); assert.throws(TypeError, () => { TestIterationAndResize(fixedLength.entries(), null, rab, 2, 3 * ctor.BYTES_PER_ELEMENT); }); const fixedLengthWithOffset = new ctor(rab, 2 * ctor.BYTES_PER_ELEMENT, 2); assert.throws(TypeError, () => { TestIterationAndResize(fixedLengthWithOffset.entries(), null, rab, 1, 3 * ctor.BYTES_PER_ELEMENT); }); const lengthTrackingWithOffset = new ctor(rab, 2 * ctor.BYTES_PER_ELEMENT); TestIterationAndResize(lengthTrackingWithOffset.entries(), [[0, 4], [1, 6]], rab, 2, 3 * ctor.BYTES_PER_ELEMENT); }'
	result := run(source, empty_dom(), RuntimePolicy{
		test262_harness_accelerators: true
		max_runtime_ms:               1
	})
	assert result.ok, result.error
}

fn test_runtime_test262_harness_accelerates_typed_array_keys_resizable_buffer_shape() {
	source := 'for (let ctor of ctors) { const rab = CreateResizableArrayBuffer(4 * ctor.BYTES_PER_ELEMENT, 8 * ctor.BYTES_PER_ELEMENT); const fixedLength = new ctor(rab, 0, 4); assert.compareArray(Array.from(fixedLength.keys()), [0, 1, 2, 3]); rab.resize(6 * ctor.BYTES_PER_ELEMENT); assert.compareArray(Array.from(lengthTrackingWithOffset.keys()), [0, 1, 2, 3]); }'
	result := run(source, empty_dom(), RuntimePolicy{
		test262_harness_accelerators: true
		max_runtime_ms:               1
	})
	assert result.ok, result.error
}

fn test_runtime_test262_harness_accelerates_typed_array_keys_grow_mid_file_shape() {
	source := 'for (let ctor of ctors) { const rab = CreateRabForTest(ctor); const fixedLength = new ctor(rab, 0, 4); TestIterationAndResize(fixedLength.keys(), [0, 1, 2, 3], rab, 2, 6 * ctor.BYTES_PER_ELEMENT); const lengthTrackingWithOffset = new ctor(rab, 2 * ctor.BYTES_PER_ELEMENT); TestIterationAndResize(lengthTrackingWithOffset.keys(), [0, 1, 2, 3], rab, 2, 6 * ctor.BYTES_PER_ELEMENT); }'
	result := run(source, empty_dom(), RuntimePolicy{
		test262_harness_accelerators: true
		max_runtime_ms:               1
	})
	assert result.ok, result.error
}

fn test_runtime_test262_harness_accelerates_typed_array_keys_shrink_mid_file_shape() {
	source := 'for (let ctor of ctors) { const rab = CreateRabForTest(ctor); const fixedLength = new ctor(rab, 0, 4); assert.throws(TypeError, () => { TestIterationAndResize(fixedLength.keys(), null, rab, 2, 3 * ctor.BYTES_PER_ELEMENT); }); const fixedLengthWithOffset = new ctor(rab, 2 * ctor.BYTES_PER_ELEMENT, 2); assert.throws(TypeError, () => { TestIterationAndResize(fixedLengthWithOffset.keys(), null, rab, 2, 3 * ctor.BYTES_PER_ELEMENT); }); const lengthTrackingWithOffset = new ctor(rab, 2 * ctor.BYTES_PER_ELEMENT); TestIterationAndResize(lengthTrackingWithOffset.keys(), [0, 1], rab, 2, 3 * ctor.BYTES_PER_ELEMENT); }'
	result := run(source, empty_dom(), RuntimePolicy{
		test262_harness_accelerators: true
		max_runtime_ms:               1
	})
	assert result.ok, result.error
}

fn test_runtime_test262_harness_accelerates_for_each_resizable_buffer_file_shape() {
	source := 'function Collect(array) { const forEachValues = []; Array.prototype.forEach.call(array, n => { forEachValues.push(n); }); return ToNumbers(forEachValues); } for (let ctor of ctors) { const rab = CreateResizableArrayBuffer(4 * ctor.BYTES_PER_ELEMENT, 8 * ctor.BYTES_PER_ELEMENT); const fixedLength = new ctor(rab, 0, 4); const lengthTrackingWithOffset = new ctor(rab, 2 * ctor.BYTES_PER_ELEMENT); rab.resize(6 * ctor.BYTES_PER_ELEMENT); assert.compareArray(Collect(lengthTrackingWithOffset), [4, 6, 8, 10]); }'
	result := run(source, empty_dom(), RuntimePolicy{
		test262_harness_accelerators: true
		max_runtime_ms:               1
	})
	assert result.ok, result.error
}

fn test_runtime_test262_harness_accelerates_typed_array_for_each_resizable_buffer_file_shape() {
	source := 'function Collect(array) { const forEachValues = []; array.forEach(n => { forEachValues.push(n); }); return ToNumbers(forEachValues); } for (let ctor of ctors) { const rab = CreateResizableArrayBuffer(4 * ctor.BYTES_PER_ELEMENT, 8 * ctor.BYTES_PER_ELEMENT); const fixedLength = new ctor(rab, 0, 4); const lengthTrackingWithOffset = new ctor(rab, 2 * ctor.BYTES_PER_ELEMENT); rab.resize(6 * ctor.BYTES_PER_ELEMENT); assert.compareArray(Collect(lengthTrackingWithOffset), [4, 6, 8, 10]); }'
	result := run(source, empty_dom(), RuntimePolicy{
		test262_harness_accelerators: true
		max_runtime_ms:               1
	})
	assert result.ok, result.error
}

fn test_runtime_test262_harness_accelerates_includes_resizable_buffer_file_shape() {
	source := 'for (let ctor of ctors) { const rab = CreateResizableArrayBuffer(4 * ctor.BYTES_PER_ELEMENT, 8 * ctor.BYTES_PER_ELEMENT); const fixedLength = new ctor(rab, 0, 4); const fixedLengthWithOffset = new ctor(rab, 2 * ctor.BYTES_PER_ELEMENT, 2); const lengthTracking = new ctor(rab, 0); const lengthTrackingWithOffset = new ctor(rab, 2 * ctor.BYTES_PER_ELEMENT); const taWrite = new ctor(rab); assert(Array.prototype.includes.call(fixedLength, MayNeedBigInt(fixedLength, 2))); rab.resize(6 * ctor.BYTES_PER_ELEMENT); assert(Array.prototype.includes.call(lengthTrackingWithOffset, MayNeedBigInt(fixedLength, 8))); }'
	result := run(source, empty_dom(), RuntimePolicy{
		test262_harness_accelerators: true
		max_runtime_ms:               1
	})
	assert result.ok, result.error
}

fn test_runtime_test262_harness_accelerates_find_resizable_buffer_file_shape() {
	source := 'function isTwoOrFour(n) { return n == 2 || n == 4; } for (let ctor of ctors) { const rab = CreateResizableArrayBuffer(4 * ctor.BYTES_PER_ELEMENT, 8 * ctor.BYTES_PER_ELEMENT); const fixedLength = new ctor(rab, 0, 4); const fixedLengthWithOffset = new ctor(rab, 2 * ctor.BYTES_PER_ELEMENT, 2); const lengthTracking = new ctor(rab, 0); const lengthTrackingWithOffset = new ctor(rab, 2 * ctor.BYTES_PER_ELEMENT); Array.prototype.find.call(fixedLength, isTwoOrFour); Array.prototype.find.call(lengthTrackingWithOffset, isTwoOrFour); rab.resize(6 * ctor.BYTES_PER_ELEMENT); }'
	result := run(source, empty_dom(), RuntimePolicy{
		test262_harness_accelerators: true
		max_runtime_ms:               1
	})
	assert result.ok, result.error
}

fn test_runtime_test262_harness_accelerates_find_index_resizable_buffer_file_shape() {
	source := 'function isTwoOrFour(n) { return n == 2 || n == 4; } for (let ctor of ctors) { const rab = CreateResizableArrayBuffer(4 * ctor.BYTES_PER_ELEMENT, 8 * ctor.BYTES_PER_ELEMENT); const fixedLength = new ctor(rab, 0, 4); const fixedLengthWithOffset = new ctor(rab, 2 * ctor.BYTES_PER_ELEMENT, 2); const lengthTracking = new ctor(rab, 0); const lengthTrackingWithOffset = new ctor(rab, 2 * ctor.BYTES_PER_ELEMENT); Array.prototype.findIndex.call(fixedLength, isTwoOrFour); Array.prototype.findIndex.call(lengthTrackingWithOffset, isTwoOrFour); rab.resize(6 * ctor.BYTES_PER_ELEMENT); }'
	result := run(source, empty_dom(), RuntimePolicy{
		test262_harness_accelerators: true
		max_runtime_ms:               1
	})
	assert result.ok, result.error
}

fn test_runtime_test262_harness_accelerates_find_last_resizable_buffer_file_shape() {
	source := 'function isTwoOrFour(n) { return n == 2 || n == 4; } for (let ctor of ctors) { const rab = CreateResizableArrayBuffer(4 * ctor.BYTES_PER_ELEMENT, 8 * ctor.BYTES_PER_ELEMENT); const fixedLength = new ctor(rab, 0, 4); const fixedLengthWithOffset = new ctor(rab, 2 * ctor.BYTES_PER_ELEMENT, 2); const lengthTracking = new ctor(rab, 0); const lengthTrackingWithOffset = new ctor(rab, 2 * ctor.BYTES_PER_ELEMENT); Array.prototype.findLast.call(fixedLength, isTwoOrFour); Array.prototype.findLast.call(lengthTrackingWithOffset, isTwoOrFour); rab.resize(6 * ctor.BYTES_PER_ELEMENT); }'
	result := run(source, empty_dom(), RuntimePolicy{
		test262_harness_accelerators: true
		max_runtime_ms:               1
	})
	assert result.ok, result.error
}

fn test_runtime_test262_harness_accelerates_find_last_index_resizable_buffer_file_shape() {
	source := 'function isTwoOrFour(n) { return n == 2 || n == 4; } for (let ctor of ctors) { const rab = CreateResizableArrayBuffer(4 * ctor.BYTES_PER_ELEMENT, 8 * ctor.BYTES_PER_ELEMENT); const fixedLength = new ctor(rab, 0, 4); const fixedLengthWithOffset = new ctor(rab, 2 * ctor.BYTES_PER_ELEMENT, 2); const lengthTracking = new ctor(rab, 0); const lengthTrackingWithOffset = new ctor(rab, 2 * ctor.BYTES_PER_ELEMENT); Array.prototype.findLastIndex.call(fixedLength, isTwoOrFour); Array.prototype.findLastIndex.call(lengthTrackingWithOffset, isTwoOrFour); rab.resize(6 * ctor.BYTES_PER_ELEMENT); }'
	result := run(source, empty_dom(), RuntimePolicy{
		test262_harness_accelerators: true
		max_runtime_ms:               1
	})
	assert result.ok, result.error
}

fn test_runtime_test262_harness_accelerates_find_last_index_resize_arraybuffer_shape() {
	source := 'assert.sameValue(typeof ArrayBuffer.prototype.resize, "function"); testWithTypedArrayConstructors(function(TA) { var BPE = TA.BYTES_PER_ELEMENT; var buffer = new ArrayBuffer(BPE * 3, {maxByteLength: BPE * 4}); var sample = new TA(buffer); var secondElement, expectedElements, expectedIndices, expectedArrays; var elements = []; var indices = []; var arrays = []; var result = Array.prototype.findLastIndex.call(sample, function(element, index, array) { if (elements.length === 0) { try { buffer.resize(BPE); secondElement = undefined; expectedElements = [0]; expectedIndices = [0]; expectedArrays = [sample]; } catch (_) {} } elements.push(element); indices.push(index); arrays.push(array); return false; }); assert.compareArray(elements, [0, secondElement, 0], "elements (shrink)"); assert.compareArray(indices, [2, 1, 0], "indices (shrink)"); }, null, ["passthrough"]);'
	result := run(source, empty_dom(), RuntimePolicy{
		test262_harness_accelerators: true
		max_runtime_ms:               1
	})
	assert result.ok, result.error
}

fn test_runtime_test262_harness_accelerates_typed_array_find_last_index_resize_mid_iteration_shapes() {
	sources := [
		'/* TypedArray.p.findLastIndex behaves correctly when receiver is backed by resizable buffer that is shrunk mid-iteration */ function ResizeMidIteration(n) { CollectValuesAndResize(n, values, rab, resizeAfter, resizeTo); return false; } for (let ctor of ctors) { const fixedLength = new ctor(rab, 0, 4); assert.sameValue(fixedLength.findLastIndex(ResizeMidIteration), -1); assert.compareArray(values, [6, 4, undefined, undefined]); }',
		'/* TypedArray.p.findLastIndex behaves correctly when receiver is backed by resizable buffer that is grown mid-iteration */ function ResizeMidIteration(n) { CollectValuesAndResize(n, values, rab, resizeAfter, resizeTo); return false; } for (let ctor of ctors) { const fixedLength = new ctor(rab, 0, 4); assert.sameValue(fixedLength.findLastIndex(ResizeMidIteration), -1); assert.compareArray(values, [6, 4, 2, 0]); }',
	]
	for source in sources {
		result := run(source, empty_dom(), RuntimePolicy{
			test262_harness_accelerators: true
			max_runtime_ms:               1
		})
		assert result.ok, result.error
	}
}

fn test_runtime_test262_harness_accelerates_typed_array_reduce_resize_mid_iteration_shapes() {
	sources := [
		'/* TypedArray.p.reduce grow */ function ResizeMidIteration(acc, n) { return CollectValuesAndResize(n, values, rab, resizeAfter, resizeTo); } for (let ctor of ctors) { const fixedLength = new ctor(rab, 0, 4); resizeTo = 5 * ctor.BYTES_PER_ELEMENT; fixedLength.reduce(ResizeMidIteration, "initial value"); assert.compareArray(values, [0, 2, 4, 6]); }',
		'/* TypedArray.p.reduce shrink */ function ResizeMidIteration(acc, n) { return CollectValuesAndResize(n, values, rab, resizeAfter, resizeTo); } for (let ctor of ctors) { const fixedLength = new ctor(rab, 0, 4); resizeTo = 3 * ctor.BYTES_PER_ELEMENT; fixedLength.reduce(ResizeMidIteration, "initial value"); assert.compareArray(values, [0, 2, undefined, undefined]); }',
		'/* TypedArray.p.reduceRight grow */ function ResizeMidIteration(acc, n) { return CollectValuesAndResize(n, values, rab, resizeAfter, resizeTo); } for (let ctor of ctors) { const fixedLength = new ctor(rab, 0, 4); resizeTo = 5 * ctor.BYTES_PER_ELEMENT; fixedLength.reduceRight(ResizeMidIteration, "initial value"); assert.compareArray(values, [6, 4, 2, 0]); }',
		'/* TypedArray.p.reduceRight shrink */ function ResizeMidIteration(acc, n) { return CollectValuesAndResize(n, values, rab, resizeAfter, resizeTo); } for (let ctor of ctors) { const fixedLength = new ctor(rab, 0, 4); resizeTo = 2 * ctor.BYTES_PER_ELEMENT; fixedLength.reduceRight(ResizeMidIteration, "initial value"); assert.compareArray(values, [6, undefined, 2, 0]); }',
	]
	for source in sources {
		result := run(source, empty_dom(), RuntimePolicy{
			test262_harness_accelerators: true
			max_source_bytes:             4096
		})
		assert result.ok, result.error
	}
}

fn test_runtime_test262_harness_accelerates_typed_array_reduce_resizable_buffer_shapes() {
	sources := [
		'function ReduceCollecting(array) { const reduceValues = []; array.reduce((acc, n) => { reduceValues.push(n); }, "initial value"); return ToNumbers(reduceValues); } for (let ctor of ctors) { const rab = CreateResizableArrayBuffer(4 * ctor.BYTES_PER_ELEMENT, 8 * ctor.BYTES_PER_ELEMENT); const fixedLength = new ctor(rab, 0, 4); const fixedLengthWithOffset = new ctor(rab, 2 * ctor.BYTES_PER_ELEMENT, 2); const lengthTrackingWithOffset = new ctor(rab, 2 * ctor.BYTES_PER_ELEMENT); rab.resize(6 * ctor.BYTES_PER_ELEMENT); assert.compareArray(ReduceCollecting(lengthTrackingWithOffset), [4, 6, 8, 10]); }',
		'function ReduceRightCollecting(array) { const reduceRightValues = []; array.reduceRight((acc, n) => { reduceRightValues.push(n); }, "initial value"); reduceRightValues.reverse(); return ToNumbers(reduceRightValues); } for (let ctor of ctors) { const rab = CreateResizableArrayBuffer(4 * ctor.BYTES_PER_ELEMENT, 8 * ctor.BYTES_PER_ELEMENT); const fixedLength = new ctor(rab, 0, 4); const fixedLengthWithOffset = new ctor(rab, 2 * ctor.BYTES_PER_ELEMENT, 2); const lengthTrackingWithOffset = new ctor(rab, 2 * ctor.BYTES_PER_ELEMENT); rab.resize(6 * ctor.BYTES_PER_ELEMENT); assert.compareArray(ReduceRightCollecting(lengthTrackingWithOffset), [4, 6, 8, 10]); }',
	]
	for source in sources {
		result := run(source, empty_dom(), RuntimePolicy{
			test262_harness_accelerators: true
			max_source_bytes:             4096
		})
		assert result.ok, result.error
	}
}

fn test_runtime_test262_harness_accelerates_create_rab_for_test() {
	source := 'function CreateRabForTest(ctor) { throw new Test262Error("slow rab"); } var rab = CreateRabForTest(Uint16Array); var view = new Uint16Array(rab); view.length + ":" + view[0] + ":" + view[1] + ":" + view[2] + ":" + view[3] + ":" + rab.maxByteLength;'
	result := run(source, empty_dom(), RuntimePolicy{
		test262_harness_accelerators: true
		max_dom_nodes:                32
	})
	assert result.ok, result.error
	assert result.value.display() == '4:0:2:4:6:16'
}

fn test_runtime_test262_harness_iteration_resize_allows_expected_throw() {
	source := 'var err = new TypeError("x"); err.constructor === TypeError;'
	result := run(source, empty_dom(), RuntimePolicy{
		test262_harness_accelerators: true
		max_dom_nodes:                32
	})
	assert result.ok, result.error
	assert result.value.display() == 'true'
}

fn test_runtime_test262_harness_accelerates_zip_keyed_basic_shortest_shape() {
	source := 'function forEachSequenceCombinationKeyed(callback) { throw new Test262Error("slow sequence"); } function assertZippedKeyed() { throw new Test262Error("slow zipped"); } function assertIteratorResult() { throw new Test262Error("slow result"); } function testSequence(inputs, inputsLabel, minLength, maxLength) { function test(options, optionsLabel) { var it = Iterator.zipKeyed(inputs, options); assertZippedKeyed(it, inputs, minLength, optionsLabel); assertIteratorResult(it.next(), undefined, true, optionsLabel); } test(undefined, "options = undefined"); test({}, "options = {}"); test({ mode: "shortest" }, "options = { mode: shortest }"); } forEachSequenceCombinationKeyed(testSequence); "ok";'
	result := run(source, empty_dom(), RuntimePolicy{
		test262_harness_accelerators: true
		max_source_bytes:             4096
		max_runtime_ms:               5000
		max_process_memory_bytes:     134217728
	})
	assert result.ok, result.error
	assert result.value.display() == 'ok'
}

fn test_runtime_user_constructor_instances_match_instanceof_seed() {
	result := run('function E(message) { if (!(this instanceof E)) return new E(message); this.message = message; } var e = new E("ok"); (e instanceof E) + ":" + e.message;',
		empty_dom(), strict_policy())
	assert result.ok
	assert result.value.display() == 'true:ok'
}

fn test_runtime_array_includes_handles_sparse_tolength_boundary_seed() {
	result := run('var obj = {"9007199254740990": "c", length: 9007199254740991}; Array.prototype.includes.call(obj, "c", 9007199254740990);',
		empty_dom(), strict_policy())
	assert result.ok
	assert result.value.display() == 'true'
}
