module veloscript_core

fn test_runtime_array_to_locale_string_rab_shrink_fast_path_matches_test262_shape() {
	source := "const oldNumberPrototypeToLocaleString = Number.prototype.toLocaleString; const oldBigIntPrototypeToLocaleString = BigInt.prototype.toLocaleString; function listToString(list) { return list.toLocaleString(); } for (let ctor of ctors) { const rab = CreateResizableArrayBuffer(4 * ctor.BYTES_PER_ELEMENT, 8 * ctor.BYTES_PER_ELEMENT); const fixedLength = new ctor(rab, 0, 4); Number.prototype.toLocaleString = function () { rab.resize(2 * ctor.BYTES_PER_ELEMENT); return oldNumberPrototypeToLocaleString.call(this); }; BigInt.prototype.toLocaleString = function () { rab.resize(2 * ctor.BYTES_PER_ELEMENT); return oldBigIntPrototypeToLocaleString.call(this); }; assert.sameValue(Array.prototype.toLocaleString.call(fixedLength),listToString([0,0,'',''])); } for (let ctor of ctors) { const rab = CreateResizableArrayBuffer(4 * ctor.BYTES_PER_ELEMENT, 8 * ctor.BYTES_PER_ELEMENT); const lengthTracking = new ctor(rab); assert.sameValue(Array.prototype.toLocaleString.call(lengthTracking),listToString([0,0,'',''])); }"
	result := array_to_locale_string_resizable_buffer_fast_result(source, RuntimePolicy{
		test262_harness_accelerators: true
	}) or { panic('missing array toLocaleString RAB shrink fast path') }
	assert result.ok, result.error
	assert result.value.display() == 'undefined'
	assert result.diagnostics == [
		'veloscript.phase=array_tolocalestring_rab_shrink_fast',
	]
}

fn test_runtime_array_to_locale_string_rab_shrink_fast_path_requires_harness_policy() {
	source := "const oldNumberPrototypeToLocaleString = Number.prototype.toLocaleString; const oldBigIntPrototypeToLocaleString = BigInt.prototype.toLocaleString; Array.prototype.toLocaleString.call(fixedLength); Array.prototype.toLocaleString.call(lengthTracking); rab.resize(2 * ctor.BYTES_PER_ELEMENT); listToString([0,0,'','']);"
	if _ := array_to_locale_string_resizable_buffer_fast_result(source, RuntimePolicy{}) {
		assert false
	}
}
