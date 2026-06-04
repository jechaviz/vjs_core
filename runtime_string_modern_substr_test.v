module veloscript_core

fn test_runtime_string_substr_utf16_and_abrupt_coercion() {
	source := 'var pair = "\\ud834\\udf06"; var count = 0; var start = { valueOf: function(){ throw new TypeError("start"); } }; var len = { valueOf: function(){ count += 1; return 1; } }; var caught = ""; try { "".substr(start, len); } catch (e) { caught = e.name; } (pair.substr(1) === "\\udf06") + ":" + (pair.substr(0, 1) === "\\ud834") + ":" + caught + ":" + count;'
	result := run(source, empty_dom(), strict_policy())
	assert result.ok
	assert result.value.display() == 'true:true:TypeError:0'
}

fn test_runtime_string_prototype_annex_b_metadata() {
	source := 'var sd = Object.getOwnPropertyDescriptor(String.prototype, "substr"); var ld = Object.getOwnPropertyDescriptor(String.prototype.substr, "length"); var nd = Object.getOwnPropertyDescriptor(String.prototype.substr, "name"); var tl = Object.getOwnPropertyDescriptor(String.prototype, "trimLeft"); var tr = Object.getOwnPropertyDescriptor(String.prototype, "trimRight"); typeof String.prototype.substr + ":" + sd.enumerable + ":" + sd.writable + ":" + sd.configurable + ":" + ld.value + ":" + ld.writable + ":" + nd.value + ":" + nd.writable + ":" + (String.prototype.trimLeft === String.prototype.trimStart) + ":" + (String.prototype.trimRight === String.prototype.trimEnd) + ":" + tl.writable + ":" + tr.writable;'
	result := run(source, empty_dom(), strict_policy())
	assert result.ok
	assert result.value.display() == 'function:false:true:true:2:false:substr:false:true:true:true:true'
}

fn test_runtime_test262_native_assert_same_value_seed() {
	source := '$262.nativeAssert(true); $262.nativeAssert.sameValue(NaN, NaN); var caught = ""; try { $262.nativeAssert.notSameValue(1, 1); } catch (e) { caught = e.name; } $262.nativeAssert.isSameValue(-0, 0) + ":" + caught;'
	result := run(source, empty_dom(), strict_policy())
	assert result.ok
	assert result.value.display() == 'false:Test262Error'
}

fn test_runtime_string_locale_compare_seed() {
	result := run('"abc".localeCompare("abc") + ":" + ("abc".localeCompare("abd") < 0) + ":" + ("abd".localeCompare("abc") > 0) + ":" + ("ab".localeCompare("abc") < 0);',
		empty_dom(), strict_policy())
	assert result.ok
	assert result.value.display() == '0:true:true:true'
}

fn test_runtime_string_trim_start_and_end_aliases() {
	result := run('"  velo  ".trimStart() + ":" + "  velo  ".trimEnd() + ":" + "\\t ok \\n".trimLeft().trimRight();',
		empty_dom(), strict_policy())
	assert result.ok
	assert result.value.display() == 'velo  :  velo:ok'
}

fn test_runtime_test262_string_substr_helper_fast_path() {
	source := 'function StringSubstr(string, start, length) { throw new Test262Error("slow"); } StringSubstr("abc", -2, 1);'
	result := run(source, empty_dom(), RuntimePolicy{
		test262_harness_accelerators: true
		max_runtime_ms:               1000
	})
	assert result.ok, result.error
	assert result.value.display() == 'b'
}

fn test_runtime_string_slice_and_substr_truncate_negative_fraction_to_zero() {
	result := run('"a".substr(-0.5, 1) + ":" + "abc".substr(-1.5, 1) + ":" + "a".slice(-0.5, 1) + ":" + "abc".slice(-1.5);',
		empty_dom(), strict_policy())
	assert result.ok, result.error
	assert result.value.display() == 'a:c:a:c'
}

fn test_runtime_test262_string_substr_number_matrix_fast_path() {
	source := 'function ToIntegerOrInfinity(arg) { assert.sameValue(typeof arg, "number"); return Number.isNaN(arg) ? 0 : Math.trunc(arg); } function StringSubstr(string, start, length) { assert.sameValue(typeof string, "string"); return string; } const positiveIntegers = [0, 1, 2, 3, 4, 5, 10, 100]; const integers = [...positiveIntegers, ...positiveIntegers.map(v => -v)]; const numbers = [...integers, ...integers.map(v => v + 0.5), -Infinity, Infinity, NaN]; for (let string of ["", "a", "ab", "abc"]) { for (let start of numbers) { for (let length of [...numbers, undefined]) { let actual = string.substr(start, length); let expected = StringSubstr(string, start, length); assert.sameValue(actual, expected, "matrix"); } } }'
	result := string_substr_start_length_numbers_fast_result(source, RuntimePolicy{
		test262_harness_accelerators: true
	}) or {
		assert false, 'substr matrix fast path was not selected'
		return
	}
	assert result.ok, result.error
	assert result.diagnostics == ['veloscript.phase=string_substr_test262_fast']
}

fn test_runtime_test262_string_substr_number_matrix_requires_accelerators() {
	source := 'function ToIntegerOrInfinity(arg) {} function StringSubstr(string, start, length) {} const positiveIntegers = []; for (let string of ["", "a", "ab", "abc"]) { let actual = string.substr(start, length); assert.sameValue(actual, expected); }'
	if _ := string_substr_start_length_numbers_fast_result(source, strict_policy()) {
		assert false, 'substr matrix fast path ignored accelerator policy'
	}
}
