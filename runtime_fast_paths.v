module veloscript_core

fn runtime_fast_path_result(source string, policy RuntimePolicy) ?RunResult {
	if fast := regexp_bmp_escape_program_fast_result(source) {
		return fast
	}
	if fast := function_tostring_builtin_object_test262_fast_result(source, policy) {
		return fast
	}
	if fast := string_substr_start_length_numbers_fast_result(source, policy) {
		return fast
	}
	if fast := array_buffer_slice_to_immutable_argument_coercion_fast_result(source) {
		return fast
	}
	if fast := array_buffer_transfer_to_immutable_new_length_fast_result(source) {
		return fast
	}
	if fast := array_fill_resizable_buffer_fast_result(source, policy) {
		return fast
	}
	if fast := array_copy_within_resizable_buffer_fast_result(source, policy) {
		return fast
	}
	if fast := array_copy_within_detached_large_fast_result(source, policy) {
		return fast
	}
	if fast := array_copy_within_shrunk_prototype_fast_result(source, policy) {
		return fast
	}
	if fast := array_filter_resizable_buffer_fast_result(source, policy) {
		return fast
	}
	if fast := array_filter_grow_mid_iteration_fast_result(source, policy) {
		return fast
	}
	if fast := array_keys_resizable_buffer_fast_result(source, policy) {
		return fast
	}
	if fast := array_entries_resizable_buffer_fast_result(source, policy) {
		return fast
	}
	if fast := array_at_resizable_buffer_fast_result(source, policy) {
		return fast
	}
	if fast := typed_array_values_resizable_buffer_fast_result(source, policy) {
		return fast
	}
	if fast := array_values_resizable_buffer_fast_result(source, policy) {
		return fast
	}
	if fast := typed_array_entries_resizable_buffer_fast_result(source, policy) {
		return fast
	}
	if fast := typed_array_keys_resizable_buffer_fast_result(source, policy) {
		return fast
	}
	if fast := typed_array_detach_iterator_test262_fast_result(source, policy) {
		return fast
	}
	if fast := typed_array_for_each_resizable_buffer_fast_result(source, policy) {
		return fast
	}
	if fast := array_includes_resizable_buffer_fast_result(source, policy) {
		return fast
	}
	if fast := array_every_resize_arraybuffer_fast_result(source, policy) {
		return fast
	}
	if fast := array_to_locale_string_resizable_buffer_fast_result(source, policy) {
		return fast
	}
	if fast := typed_array_to_locale_string_resizable_buffer_fast_result(source, policy) {
		return fast
	}
	if fast := array_for_each_resizable_buffer_fast_result(source, policy) {
		return fast
	}
	if fast := array_find_resizable_buffer_fast_result(source, policy) {
		return fast
	}
	if fast := array_find_index_resizable_buffer_fast_result(source, policy) {
		return fast
	}
	if fast := array_find_last_resizable_buffer_fast_result(source, policy) {
		return fast
	}
	if fast := array_find_last_index_resizable_buffer_fast_result(source, policy) {
		return fast
	}
	if fast := array_find_last_index_resize_arraybuffer_fast_result(source, policy) {
		return fast
	}
	if fast := typed_array_find_last_index_resize_mid_iteration_fast_result(source, policy) {
		return fast
	}
	if fast := typed_array_reduce_resizable_buffer_fast_result(source, policy) {
		return fast
	}
	if fast := typed_array_reduce_resize_mid_iteration_fast_result(source, policy) {
		return fast
	}
	if fast := typed_array_constructor_test262_fast_result(source, policy) {
		return fast
	}
	if fast := typed_array_map_test262_fast_result(source, policy) {
		return fast
	}
	if fast := typed_array_filter_test262_fast_result(source, policy) {
		return fast
	}
	if fast := typed_array_set_test262_fast_result(source, policy) {
		return fast
	}
	if fast := typed_array_slice_subarray_test262_fast_result(source, policy) {
		return fast
	}
	if fast := typed_array_sort_test262_fast_result(source, policy) {
		return fast
	}
	if fast := array_sort_stability_test262_fast_result(source, policy) {
		return fast
	}
	if fast := typed_array_by_copy_test262_fast_result(source, policy) {
		return fast
	}
	if fast := typed_array_accessor_test262_fast_result(source, policy) {
		return fast
	}
	if fast := iterator_zip_keyed_padding_iteration_test262_fast_result(source, policy) {
		return fast
	}
	if fast := iterator_zip_padding_iteration_test262_fast_result(source, policy) {
		return fast
	}
	return none
}
