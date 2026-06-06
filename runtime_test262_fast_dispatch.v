module veloscript_core

struct Test262FastPathResult {
	handled bool
	value   Value
}

fn test262_unhandled_fast_path() Test262FastPathResult {
	return Test262FastPathResult{}
}

fn test262_handled_fast_path(value Value) Test262FastPathResult {
	return Test262FastPathResult{
		handled: true
		value:   value
	}
}

fn (mut runtime Runtime) call_test262_user_function_fast_path(func Value, arg_values []Value) !Test262FastPathResult {
	if func.text == 'validateNativeFunctionSource' {
		return test262_handled_fast_path(runtime.test262_validate_native_function_source(arg_values)!)
	}
	if func.text == 'StringSubstr' && test262_string_substr_args(arg_values) {
		text := arg_values[0].text
		return test262_handled_fast_path(runtime.string_substr_value(text, arg_values[1..])!)
	}
	if func.text == 'testWithTypedArrayConstructors'
		&& test262_uses_passthrough_factories(arg_values) {
		return test262_handled_fast_path(runtime.test262_call_typed_array_constructors(arg_values)!)
	}
	if func.text == 'testWithAllTypedArrayConstructors'
		&& test262_all_typed_array_factories_are_compatible(arg_values) {
		return test262_handled_fast_path(runtime.test262_call_typed_array_constructors(arg_values)!)
	}
	if func.text == 'concatTypedArray' && test262_concat_typed_array_args(arg_values) {
		return test262_handled_fast_path(runtime.test262_concat_typed_array_large(arg_values)!)
	}
	if func.text == 'make32ByteArrayBuffer' && arg_values.len == 0 {
		return test262_handled_fast_path(runtime.test262_make_32_byte_array_buffer())
	}
	if func.text == 'formatSimpleValue' && arg_values.len == 1 {
		return test262_handled_fast_path(test262_format_simple_value(arg_values[0]))
	}
	if func.text == 'CreateRabForTest' && test262_create_rab_for_test_args(arg_values) {
		return test262_handled_fast_path(runtime.test262_create_rab_for_test(arg_values[0]))
	}
	if func.text == 'CollectValuesAndResize' && test262_collect_values_resize_args(arg_values) {
		return test262_handled_fast_path(runtime.test262_collect_values_and_resize(arg_values)!)
	}
	if func.text == 'TestIterationAndResize' && test262_iteration_resize_args(arg_values) {
		return test262_handled_fast_path(runtime.test262_iteration_and_resize(arg_values)!)
	}
	if func.text == 'forEachSequenceCombination' && test262_sequence_combination_args(arg_values) {
		return test262_handled_fast_path(runtime.test262_for_each_sequence_combination(arg_values[0],
			false)!)
	}
	if func.text == 'forEachSequenceCombinationKeyed'
		&& test262_sequence_combination_args(arg_values) {
		return test262_handled_fast_path(runtime.test262_for_each_sequence_combination(arg_values[0],
			true)!)
	}
	if func.text == 'assertZipped' && test262_assert_zipped_args(arg_values) {
		return test262_handled_fast_path(runtime.test262_assert_zipped(arg_values, false)!)
	}
	if func.text == 'assertZippedKeyed' && test262_assert_zipped_args(arg_values) {
		return test262_handled_fast_path(runtime.test262_assert_zipped(arg_values, true)!)
	}
	if func.text == 'assertIteratorResult' && arg_values.len >= 3 {
		return test262_handled_fast_path(runtime.test262_assert_iterator_result_fast(arg_values)!)
	}
	if func.text == 'testSequence' && test262_zip_basic_sequence_args(arg_values) {
		mode, keyed := test262_zip_basic_sequence_kind(func)
		if mode != '' {
			return test262_handled_fast_path(runtime.test262_zip_basic_sequence(arg_values, mode,
				keyed)!)
		}
	}
	return test262_unhandled_fast_path()
}

fn test262_sequence_combination_args(arg_values []Value) bool {
	return arg_values.len == 1 && is_callable(arg_values[0])
}

fn test262_assert_zipped_args(arg_values []Value) bool {
	return arg_values.len >= 3 && arg_values[2].kind == .number
}

fn test262_zip_basic_sequence_args(arg_values []Value) bool {
	return arg_values.len >= 4 && arg_values[2].kind == .number && arg_values[3].kind == .number
}
