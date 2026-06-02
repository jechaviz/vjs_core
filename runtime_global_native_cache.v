module veloscript_core

const cached_global_function_ctor_value = Value{
	kind: .native_func
	text: 'Global.Function'
}
const cached_global_object_ctor_value = Value{
	kind: .native_func
	text: 'Global.Object'
}
const cached_global_array_ctor_value = Value{
	kind: .native_func
	text: 'Global.Array'
}
const cached_global_number_ctor_value = Value{
	kind: .native_func
	text: 'Global.Number'
}
const cached_global_bigint_ctor_value = Value{
	kind: .native_func
	text: 'Global.BigInt'
}
const cached_global_string_ctor_value = Value{
	kind: .native_func
	text: 'Global.String'
}
const cached_global_symbol_ctor_value = Value{
	kind: .native_func
	text: 'Global.Symbol'
}
const cached_global_boolean_ctor_value = Value{
	kind: .native_func
	text: 'Global.Boolean'
}
const cached_global_array_buffer_ctor_value = Value{
	kind: .native_func
	text: 'Global.ArrayBuffer'
}
const cached_global_shared_array_buffer_ctor_value = Value{
	kind: .native_func
	text: 'Global.SharedArrayBuffer'
}
const cached_global_data_view_ctor_value = Value{
	kind: .native_func
	text: 'Global.DataView'
}
const cached_global_int8_array_ctor_value = Value{
	kind: .native_func
	text: 'Global.Int8Array'
}
const cached_global_uint8_array_ctor_value = Value{
	kind: .native_func
	text: 'Global.Uint8Array'
}
const cached_global_uint8_clamped_array_ctor_value = Value{
	kind: .native_func
	text: 'Global.Uint8ClampedArray'
}
const cached_global_int16_array_ctor_value = Value{
	kind: .native_func
	text: 'Global.Int16Array'
}
const cached_global_uint16_array_ctor_value = Value{
	kind: .native_func
	text: 'Global.Uint16Array'
}
const cached_global_int32_array_ctor_value = Value{
	kind: .native_func
	text: 'Global.Int32Array'
}
const cached_global_uint32_array_ctor_value = Value{
	kind: .native_func
	text: 'Global.Uint32Array'
}
const cached_global_bigint64_array_ctor_value = Value{
	kind: .native_func
	text: 'Global.BigInt64Array'
}
const cached_global_biguint64_array_ctor_value = Value{
	kind: .native_func
	text: 'Global.BigUint64Array'
}
const cached_global_float16_array_ctor_value = Value{
	kind: .native_func
	text: 'Global.Float16Array'
}
const cached_global_float32_array_ctor_value = Value{
	kind: .native_func
	text: 'Global.Float32Array'
}
const cached_global_float64_array_ctor_value = Value{
	kind: .native_func
	text: 'Global.Float64Array'
}
const cached_global_set_ctor_value = Value{
	kind: .native_func
	text: 'Global.Set'
}
const cached_global_map_ctor_value = Value{
	kind: .native_func
	text: 'Global.Map'
}
const cached_global_weak_set_ctor_value = Value{
	kind: .native_func
	text: 'Global.WeakSet'
}
const cached_global_weak_map_ctor_value = Value{
	kind: .native_func
	text: 'Global.WeakMap'
}
const cached_global_weak_ref_ctor_value = Value{
	kind: .native_func
	text: 'Global.WeakRef'
}
const cached_global_finalization_registry_ctor_value = Value{
	kind: .native_func
	text: 'Global.FinalizationRegistry'
}
const cached_global_promise_ctor_value = Value{
	kind: .native_func
	text: 'Global.Promise'
}
const cached_global_proxy_ctor_value = Value{
	kind: .native_func
	text: 'Global.Proxy'
}
const cached_global_iterator_ctor_value = Value{
	kind: .native_func
	text: 'Global.Iterator'
}
const cached_global_typed_array_ctor_value = Value{
	kind: .native_func
	text: 'Global.TypedArray'
}
const cached_global_disposable_stack_ctor_value = Value{
	kind: .native_func
	text: 'Global.DisposableStack'
}
const cached_global_async_disposable_stack_ctor_value = Value{
	kind: .native_func
	text: 'Global.AsyncDisposableStack'
}
const cached_global_error_ctor_value = Value{
	kind: .native_func
	text: 'Global.Error'
}
const cached_global_aggregate_error_ctor_value = Value{
	kind: .native_func
	text: 'Global.AggregateError'
}
const cached_global_eval_error_ctor_value = Value{
	kind: .native_func
	text: 'Global.EvalError'
}
const cached_global_range_error_ctor_value = Value{
	kind: .native_func
	text: 'Global.RangeError'
}
const cached_global_reference_error_ctor_value = Value{
	kind: .native_func
	text: 'Global.ReferenceError'
}
const cached_global_syntax_error_ctor_value = Value{
	kind: .native_func
	text: 'Global.SyntaxError'
}
const cached_global_type_error_ctor_value = Value{
	kind: .native_func
	text: 'Global.TypeError'
}
const cached_global_uri_error_ctor_value = Value{
	kind: .native_func
	text: 'Global.URIError'
}
const cached_global_suppressed_error_ctor_value = Value{
	kind: .native_func
	text: 'Global.SuppressedError'
}
const cached_global_date_ctor_value = Value{
	kind: .native_func
	text: 'Global.Date'
}
const cached_global_regexp_ctor_value = Value{
	kind: .native_func
	text: 'Global.RegExp'
}
const cached_global_parse_int_func_value = Value{
	kind: .native_func
	text: 'Global.parseInt'
}
const cached_global_parse_float_func_value = Value{
	kind: .native_func
	text: 'Global.parseFloat'
}
const cached_global_is_nan_func_value = Value{
	kind: .native_func
	text: 'Global.isNaN'
}
const cached_global_is_finite_func_value = Value{
	kind: .native_func
	text: 'Global.isFinite'
}
const cached_global_encode_uri_func_value = Value{
	kind: .native_func
	text: 'Global.encodeURI'
}
const cached_global_decode_uri_func_value = Value{
	kind: .native_func
	text: 'Global.decodeURI'
}
const cached_global_encode_uri_component_func_value = Value{
	kind: .native_func
	text: 'Global.encodeURIComponent'
}
const cached_global_decode_uri_component_func_value = Value{
	kind: .native_func
	text: 'Global.decodeURIComponent'
}
const cached_global_escape_func_value = Value{
	kind: .native_func
	text: 'Global.escape'
}
const cached_global_unescape_func_value = Value{
	kind: .native_func
	text: 'Global.unescape'
}
const cached_global_set_timeout_func_value = Value{
	kind: .native_func
	text: 'Global.setTimeout'
}
const cached_global_import_func_value = Value{
	kind: .native_func
	text: 'Global.import'
}
const cached_global_eval_func_value = Value{
	kind: .native_func
	text: 'Global.eval'
}
const cached_global_temporal_duration_ctor_value = Value{
	kind: .native_func
	text: 'Global.Temporal.Duration'
}
const cached_global_temporal_instant_ctor_value = Value{
	kind: .native_func
	text: 'Global.Temporal.Instant'
}
const cached_global_temporal_plain_date_ctor_value = Value{
	kind: .native_func
	text: 'Global.Temporal.PlainDate'
}
const cached_global_temporal_plain_date_time_ctor_value = Value{
	kind: .native_func
	text: 'Global.Temporal.PlainDateTime'
}
const cached_global_temporal_plain_month_day_ctor_value = Value{
	kind: .native_func
	text: 'Global.Temporal.PlainMonthDay'
}
const cached_global_temporal_plain_time_ctor_value = Value{
	kind: .native_func
	text: 'Global.Temporal.PlainTime'
}
const cached_global_temporal_plain_year_month_ctor_value = Value{
	kind: .native_func
	text: 'Global.Temporal.PlainYearMonth'
}
const cached_global_temporal_zoned_date_time_ctor_value = Value{
	kind: .native_func
	text: 'Global.Temporal.ZonedDateTime'
}

fn cached_global_native_function(name string) ?Value {
	match name {
		'Function' { return cached_global_function_ctor_value }
		'Object' { return cached_global_object_ctor_value }
		'Array' { return cached_global_array_ctor_value }
		'Number' { return cached_global_number_ctor_value }
		'BigInt' { return cached_global_bigint_ctor_value }
		'String' { return cached_global_string_ctor_value }
		'Symbol' { return cached_global_symbol_ctor_value }
		'Boolean' { return cached_global_boolean_ctor_value }
		'ArrayBuffer' { return cached_global_array_buffer_ctor_value }
		'SharedArrayBuffer' { return cached_global_shared_array_buffer_ctor_value }
		'DataView' { return cached_global_data_view_ctor_value }
		'Int8Array' { return cached_global_int8_array_ctor_value }
		'Uint8Array' { return cached_global_uint8_array_ctor_value }
		'Uint8ClampedArray' { return cached_global_uint8_clamped_array_ctor_value }
		'Int16Array' { return cached_global_int16_array_ctor_value }
		'Uint16Array' { return cached_global_uint16_array_ctor_value }
		'Int32Array' { return cached_global_int32_array_ctor_value }
		'Uint32Array' { return cached_global_uint32_array_ctor_value }
		'BigInt64Array' { return cached_global_bigint64_array_ctor_value }
		'BigUint64Array' { return cached_global_biguint64_array_ctor_value }
		'Float16Array' { return cached_global_float16_array_ctor_value }
		'Float32Array' { return cached_global_float32_array_ctor_value }
		'Float64Array' { return cached_global_float64_array_ctor_value }
		'Set' { return cached_global_set_ctor_value }
		'Map' { return cached_global_map_ctor_value }
		'WeakSet' { return cached_global_weak_set_ctor_value }
		'WeakMap' { return cached_global_weak_map_ctor_value }
		'WeakRef' { return cached_global_weak_ref_ctor_value }
		'FinalizationRegistry' { return cached_global_finalization_registry_ctor_value }
		'Promise' { return cached_global_promise_ctor_value }
		'Proxy' { return cached_global_proxy_ctor_value }
		'Iterator' { return cached_global_iterator_ctor_value }
		'TypedArray' { return cached_global_typed_array_ctor_value }
		'DisposableStack' { return cached_global_disposable_stack_ctor_value }
		'AsyncDisposableStack' { return cached_global_async_disposable_stack_ctor_value }
		'Error' { return cached_global_error_ctor_value }
		'AggregateError' { return cached_global_aggregate_error_ctor_value }
		'EvalError' { return cached_global_eval_error_ctor_value }
		'RangeError' { return cached_global_range_error_ctor_value }
		'ReferenceError' { return cached_global_reference_error_ctor_value }
		'SyntaxError' { return cached_global_syntax_error_ctor_value }
		'TypeError' { return cached_global_type_error_ctor_value }
		'URIError' { return cached_global_uri_error_ctor_value }
		'SuppressedError' { return cached_global_suppressed_error_ctor_value }
		'Date' { return cached_global_date_ctor_value }
		'RegExp' { return cached_global_regexp_ctor_value }
		'parseInt' { return cached_global_parse_int_func_value }
		'parseFloat' { return cached_global_parse_float_func_value }
		'isNaN' { return cached_global_is_nan_func_value }
		'isFinite' { return cached_global_is_finite_func_value }
		'encodeURI' { return cached_global_encode_uri_func_value }
		'decodeURI' { return cached_global_decode_uri_func_value }
		'encodeURIComponent' { return cached_global_encode_uri_component_func_value }
		'decodeURIComponent' { return cached_global_decode_uri_component_func_value }
		'escape' { return cached_global_escape_func_value }
		'unescape' { return cached_global_unescape_func_value }
		'setTimeout' { return cached_global_set_timeout_func_value }
		'import' { return cached_global_import_func_value }
		'eval' { return cached_global_eval_func_value }
		'Temporal.Duration' { return cached_global_temporal_duration_ctor_value }
		'Temporal.Instant' { return cached_global_temporal_instant_ctor_value }
		'Temporal.PlainDate' { return cached_global_temporal_plain_date_ctor_value }
		'Temporal.PlainDateTime' { return cached_global_temporal_plain_date_time_ctor_value }
		'Temporal.PlainMonthDay' { return cached_global_temporal_plain_month_day_ctor_value }
		'Temporal.PlainTime' { return cached_global_temporal_plain_time_ctor_value }
		'Temporal.PlainYearMonth' { return cached_global_temporal_plain_year_month_ctor_value }
		'Temporal.ZonedDateTime' { return cached_global_temporal_zoned_date_time_ctor_value }
		else {}
	}

	return none
}

fn cached_native_function_value(name string) ?Value {
	match name {
		'Global.Function' { return cached_global_function_ctor_value }
		'Global.Object' { return cached_global_object_ctor_value }
		'Global.Array' { return cached_global_array_ctor_value }
		'Global.Number' { return cached_global_number_ctor_value }
		'Global.BigInt' { return cached_global_bigint_ctor_value }
		'Global.String' { return cached_global_string_ctor_value }
		'Global.Symbol' { return cached_global_symbol_ctor_value }
		'Global.Boolean' { return cached_global_boolean_ctor_value }
		'Global.ArrayBuffer' { return cached_global_array_buffer_ctor_value }
		'Global.SharedArrayBuffer' { return cached_global_shared_array_buffer_ctor_value }
		'Global.DataView' { return cached_global_data_view_ctor_value }
		'Global.Int8Array' { return cached_global_int8_array_ctor_value }
		'Global.Uint8Array' { return cached_global_uint8_array_ctor_value }
		'Global.Uint8ClampedArray' { return cached_global_uint8_clamped_array_ctor_value }
		'Global.Int16Array' { return cached_global_int16_array_ctor_value }
		'Global.Uint16Array' { return cached_global_uint16_array_ctor_value }
		'Global.Int32Array' { return cached_global_int32_array_ctor_value }
		'Global.Uint32Array' { return cached_global_uint32_array_ctor_value }
		'Global.BigInt64Array' { return cached_global_bigint64_array_ctor_value }
		'Global.BigUint64Array' { return cached_global_biguint64_array_ctor_value }
		'Global.Float16Array' { return cached_global_float16_array_ctor_value }
		'Global.Float32Array' { return cached_global_float32_array_ctor_value }
		'Global.Float64Array' { return cached_global_float64_array_ctor_value }
		'Global.Set' { return cached_global_set_ctor_value }
		'Global.Map' { return cached_global_map_ctor_value }
		'Global.WeakSet' { return cached_global_weak_set_ctor_value }
		'Global.WeakMap' { return cached_global_weak_map_ctor_value }
		'Global.WeakRef' { return cached_global_weak_ref_ctor_value }
		'Global.FinalizationRegistry' { return cached_global_finalization_registry_ctor_value }
		'Global.Promise' { return cached_global_promise_ctor_value }
		'Global.Proxy' { return cached_global_proxy_ctor_value }
		'Global.Iterator' { return cached_global_iterator_ctor_value }
		'Global.TypedArray' { return cached_global_typed_array_ctor_value }
		'Global.DisposableStack' { return cached_global_disposable_stack_ctor_value }
		'Global.AsyncDisposableStack' { return cached_global_async_disposable_stack_ctor_value }
		'Global.Error' { return cached_global_error_ctor_value }
		'Global.AggregateError' { return cached_global_aggregate_error_ctor_value }
		'Global.EvalError' { return cached_global_eval_error_ctor_value }
		'Global.RangeError' { return cached_global_range_error_ctor_value }
		'Global.ReferenceError' { return cached_global_reference_error_ctor_value }
		'Global.SyntaxError' { return cached_global_syntax_error_ctor_value }
		'Global.TypeError' { return cached_global_type_error_ctor_value }
		'Global.URIError' { return cached_global_uri_error_ctor_value }
		'Global.SuppressedError' { return cached_global_suppressed_error_ctor_value }
		'Global.Date' { return cached_global_date_ctor_value }
		'Global.RegExp' { return cached_global_regexp_ctor_value }
		'Global.parseInt' { return cached_global_parse_int_func_value }
		'Global.parseFloat' { return cached_global_parse_float_func_value }
		'Global.isNaN' { return cached_global_is_nan_func_value }
		'Global.isFinite' { return cached_global_is_finite_func_value }
		'Global.encodeURI' { return cached_global_encode_uri_func_value }
		'Global.decodeURI' { return cached_global_decode_uri_func_value }
		'Global.encodeURIComponent' { return cached_global_encode_uri_component_func_value }
		'Global.decodeURIComponent' { return cached_global_decode_uri_component_func_value }
		'Global.escape' { return cached_global_escape_func_value }
		'Global.unescape' { return cached_global_unescape_func_value }
		'Global.setTimeout' { return cached_global_set_timeout_func_value }
		'Global.import' { return cached_global_import_func_value }
		'Global.eval' { return cached_global_eval_func_value }
		'Global.Temporal.Duration' { return cached_global_temporal_duration_ctor_value }
		'Global.Temporal.Instant' { return cached_global_temporal_instant_ctor_value }
		'Global.Temporal.PlainDate' { return cached_global_temporal_plain_date_ctor_value }
		'Global.Temporal.PlainDateTime' { return cached_global_temporal_plain_date_time_ctor_value }
		'Global.Temporal.PlainMonthDay' { return cached_global_temporal_plain_month_day_ctor_value }
		'Global.Temporal.PlainTime' { return cached_global_temporal_plain_time_ctor_value }
		'Global.Temporal.PlainYearMonth' { return cached_global_temporal_plain_year_month_ctor_value }
		'Global.Temporal.ZonedDateTime' { return cached_global_temporal_zoned_date_time_ctor_value }
		else {}
	}

	return none
}
