module main

import os

const max_lines = 600
const expected_test_functions = 1491
const ignored_dirs = ['.tmp', '.git', '.cache', 'build']

fn main() {
	root := if os.args.len > 1 { os.args[1] } else { os.getwd() }
	mut actual := top_level_test_files(root) or {
		eprintln('audit.ok=false')
		eprintln('audit.error=${err.msg()}')
		exit(2)
	}
	actual.sort()
	mut expected := expected_test_files()
	expected.sort()

	missing := diff(expected, actual)
	extra := diff(actual, expected)
	test_functions := test_function_count(root, actual) or {
		eprintln('audit.ok=false')
		eprintln('audit.error=${err.msg()}')
		exit(2)
	}
	v_files := audited_v_files(root) or {
		eprintln('audit.ok=false')
		eprintln('audit.error=${err.msg()}')
		exit(2)
	}
	oversized := oversized_v_files(root) or {
		eprintln('audit.ok=false')
		eprintln('audit.error=${err.msg()}')
		exit(2)
	}

	if actual.len != expected.len || test_functions != expected_test_functions || missing.len > 0
		|| extra.len > 0 || oversized.len > 0 {
		eprintln('audit.ok=false')
		eprintln('audit.root=${root}')
		eprintln('audit.expected_tests=${expected.len}')
		eprintln('audit.actual_tests=${actual.len}')
		eprintln('audit.expected_test_functions=${expected_test_functions}')
		eprintln('audit.actual_test_functions=${test_functions}')
		print_items('audit.missing', missing)
		print_items('audit.extra', extra)
		print_items('audit.oversized', oversized)
		exit(1)
	}

	println('audit.ok=true')
	println('audit.root=${root}')
	println('audit.test_files=${actual.len}')
	println('audit.test_functions=${test_functions}')
	println('audit.v_files=${v_files.len}')
	println('audit.max_lines=${max_lines}')
}

fn top_level_test_files(root string) ![]string {
	entries := os.ls(root)!
	mut files := []string{}
	for entry in entries {
		path := os.join_path(root, entry)
		if os.is_file(path) && entry.ends_with('_test.v') {
			files << entry
		}
	}
	return files
}

fn test_function_count(root string, files []string) !int {
	mut count := 0
	for file in files {
		for line in os.read_lines(os.join_path(root, file))! {
			if line.starts_with('fn test_') {
				count++
			}
		}
	}
	return count
}

fn oversized_v_files(root string) ![]string {
	files := audited_v_files(root)!
	mut oversized := []string{}
	for file in files {
		path := os.join_path(root, file)
		line_count := os.read_lines(path)!.len
		if line_count >= max_lines {
			oversized << '${file}:${line_count}'
		}
	}
	return oversized
}

fn audited_v_files(root string) ![]string {
	mut files := []string{}
	collect_v_files(root, '', mut files)!
	files.sort()
	return files
}

fn collect_v_files(dir string, rel_dir string, mut files []string) ! {
	entries := os.ls(dir)!
	for entry in entries {
		path := os.join_path(dir, entry)
		rel_path := if rel_dir == '' { entry } else { os.join_path(rel_dir, entry) }
		if os.is_dir(path) {
			if entry in ignored_dirs {
				continue
			}
			collect_v_files(path, rel_path, mut files)!
		} else if os.is_file(path) && entry.ends_with('.v') {
			files << rel_path.replace('\\', '/')
		}
	}
}

fn diff(left []string, right []string) []string {
	mut items := []string{}
	for item in left {
		if item !in right {
			items << item
		}
	}
	return items
}

fn print_items(label string, items []string) {
	for item in items {
		eprintln('${label}=${item}')
	}
}

fn expected_test_files() []string {
	return [
		'lexer_test.v',
		'plan_test.v',
		'runtime_abstract_module_source_test.v',
		'runtime_aggregate_error_test.v',
		'runtime_annex_b_catch_test.v',
		'runtime_annex_b_eval_bindings_test.v',
		'runtime_annex_b_eval_if_test.v',
		'runtime_annex_b_eval_lexical_test.v',
		'runtime_annex_b_for_in_test.v',
		'runtime_annex_b_functions_test.v',
		'runtime_annex_b_test.v',
		'runtime_async_generator_function_test.v',
		'runtime_async_generator_prototype_test.v',
		'runtime_async_generator_test.v',
		'runtime_realm_async_generator_test.v',
		'runtime_array_buffer_dataview_bounds_test.v',
		'runtime_array_buffer_dataview_float_test.v',
		'runtime_array_buffer_dataview_int_test.v',
		'runtime_array_buffer_metadata_test.v',
		'runtime_array_buffer_prototype_test.v',
		'runtime_array_buffer_resize_test.v',
		'runtime_array_buffer_slice_species_test.v',
		'runtime_array_buffer_slice_test.v',
		'runtime_array_buffer_test.v',
		'runtime_array_buffer_transfer_test.v',
		'runtime_array_concat_dense_test.v',
		'runtime_array_copy_within_abrupt_test.v',
		'runtime_array_every_typed_array_resize_test.v',
		'runtime_array_filter_test.v',
		'runtime_array_find_last_test.v',
		'runtime_array_foreach_test.v',
		'runtime_array_from_async_close_test.v',
		'runtime_array_from_async_test.v',
		'runtime_array_join_test.v',
		'runtime_array_length_assignment_test.v',
		'runtime_array_map_test.v',
		'runtime_array_modern_copy_test.v',
		'runtime_array_modern_detachable_test.v',
		'runtime_array_modern_every_test.v',
		'runtime_array_modern_find_typed_compare_float16_test.v',
		'runtime_array_modern_find_typed_compare_float32_test.v',
		'runtime_array_modern_find_typed_compare_float64_test.v',
		'runtime_array_modern_find_typed_compare_int16_test.v',
		'runtime_array_modern_find_typed_compare_int32_test.v',
		'runtime_array_modern_find_typed_compare_int8_test.v',
		'runtime_array_modern_find_typed_compare_uint16_test.v',
		'runtime_array_modern_find_typed_compare_uint32_test.v',
		'runtime_array_modern_find_typed_compare_uint8_clamped_test.v',
		'runtime_array_modern_find_typed_compare_uint8_test.v',
		'runtime_array_modern_find_typed_test.v',
		'runtime_array_modern_from_error_test.v',
		'runtime_array_modern_from_iterator_test.v',
		'runtime_array_modern_from_test.v',
		'runtime_array_modern_iteration_test.v',
		'runtime_array_modern_of_test.v',
		'runtime_array_modern_properties_test.v',
		'runtime_array_modern_search_test.v',
		'runtime_array_modern_splice_test.v',
		'runtime_array_modern_test.v',
		'runtime_array_pop_test.v',
		'runtime_array_push_test.v',
		'runtime_array_reduce_test.v',
		'runtime_array_reverse_test.v',
		'runtime_array_shift_test.v',
		'runtime_array_sort_test.v',
		'runtime_array_splice_test.v',
		'runtime_array_string_conversion_test.v',
		'runtime_array_unshift_test.v',
		'runtime_arrays_basic_test.v',
		'runtime_async_test.v',
		'runtime_atomics_test.v',
		'runtime_bigint_prototype_detached_test.v',
		'runtime_bigint_test.v',
		'runtime_bitwise_test.v',
		'runtime_class_fields_test.v',
		'runtime_class_static_test.v',
		'runtime_class_super_method_test.v',
		'runtime_class_super_test.v',
		'runtime_closure_accessor_live_binding_test.v',
		'runtime_closure_array_identity_test.v',
		'runtime_closure_core_test.v',
		'runtime_coercion_test.v',
		'runtime_collection_iteration_test.v',
		'runtime_collection_methods_test.v',
		'runtime_collection_prototype_detached_test.v',
		'runtime_collection_test.v',
		'runtime_collection_weak_methods_test.v',
		'runtime_collection_weak_test.v',
		'runtime_const_binding_test.v',
		'runtime_constructor_surface_test.v',
		'runtime_control_flow_test.v',
		'runtime_core_builtins_test.v',
		'runtime_data_view_prototype_detached_test.v',
		'runtime_date_prototype_detached_test.v',
		'runtime_date_test.v',
		'runtime_disposable_stack_test.v',
		'runtime_error_test.v',
		'runtime_exponentiation_test.v',
		'runtime_export_import_meta_test.v',
		'runtime_export_import_test.v',
		'runtime_export_module_test.v',
		'runtime_export_reexport_test.v',
		'runtime_export_test.v',
		'runtime_for_await_test.v',
		'runtime_function_bind_test.v',
		'runtime_function_call_apply_test.v',
		'runtime_functions_test.v',
		'runtime_generator_control_test.v',
		'runtime_generator_delegate_test.v',
		'runtime_generator_test.v',
		'runtime_global_object_binding_test.v',
		'runtime_global_object_functions_test.v',
		'runtime_global_object_test.v',
		'runtime_global_object_uri_test.v',
		'runtime_iteration_core_test.v',
		'runtime_iterator_helpers_test.v',
		'runtime_iterator_zip_test.v',
		'runtime_labeled_function_test.v',
		'runtime_lexical_scope_test.v',
		'runtime_logical_assignment_test.v',
		'runtime_loop_ops_test.v',
		'runtime_math_number_test.v',
		'runtime_modern_array_helpers_test.v',
		'runtime_modern_class_test.v',
		'runtime_modern_destructuring_defaults_test.v',
		'runtime_modern_destructuring_test.v',
		'runtime_modern_global_helpers_test.v',
		'runtime_modern_json_parse_test.v',
		'runtime_modern_json_stringify_test.v',
		'runtime_modern_json_values_test.v',
		'runtime_modern_parameters_test.v',
		'runtime_modern_test.v',
		'runtime_numeric_separator_test.v',
		'runtime_object_descriptor_define_test.v',
		'runtime_object_descriptor_symbols_test.v',
		'runtime_object_descriptor_test.v',
		'runtime_object_extensibility_test.v',
		'runtime_object_modern_computed_test.v',
		'runtime_object_modern_group_test.v',
		'runtime_object_modern_test.v',
		'runtime_object_prototype_test.v',
		'runtime_primitive_builtins_test.v',
		'runtime_primitive_prototype_test.v',
		'runtime_private_fields_test.v',
		'runtime_promise_date_static_test.v',
		'runtime_promise_static_modern_test.v',
		'runtime_promise_test.v',
		'runtime_prototype_test.v',
		'runtime_proxy_test.v',
		'runtime_reference_errors_test.v',
		'runtime_reflect_test.v',
		'runtime_regexp_annex_b_extended_test.v',
		'runtime_regexp_annex_b_ranges_test.v',
		'runtime_regexp_annex_b_test.v',
		'runtime_regexp_compile_test.v',
		'runtime_regexp_flags_test.v',
		'runtime_regexp_global_test.v',
		'runtime_regexp_prototype_detached_test.v',
		'runtime_regexp_source_test.v',
		'runtime_regexp_split_fast_test.v',
		'runtime_regexp_test.v',
		'runtime_relational_test.v',
		'runtime_resource_budget_iteration_test.v',
		'runtime_resource_budget_process_test.v',
		'runtime_resource_budget_test.v',
		'runtime_static_constants_test.v',
		'runtime_static_method_test.v',
		'runtime_static_readable_test.v',
		'runtime_strict_mode_test.v',
		'runtime_string_code_units_test.v',
		'runtime_string_detached_test.v',
		'runtime_string_modern_offsets_test.v',
		'runtime_string_modern_regexp_test.v',
		'runtime_string_modern_replace_test.v',
		'runtime_string_modern_substr_test.v',
		'runtime_string_modern_symbols_test.v',
		'runtime_string_modern_test.v',
		'runtime_string_raw_test.v',
		'runtime_string_regexp_test.v',
		'runtime_symbol_iterator_array_test.v',
		'runtime_symbol_iterator_collection_test.v',
		'runtime_symbol_iterator_test.v',
		'runtime_symbol_prototype_test.v',
		'runtime_symbol_registry_test.v',
		'runtime_temporal_duration_test.v',
		'runtime_temporal_root_test.v',
		'runtime_temporal_zoned_date_time_test.v',
		'runtime_test.v',
		'runtime_test262_agent_test.v',
		'runtime_test262_assert_throws_test.v',
		'runtime_test262_harness_test.v',
		'runtime_test262_typedarray_fast_test.v',
		'runtime_typed_array_detach_test.v',
		'runtime_typed_array_filter_test.v',
		'runtime_typed_array_map_test.v',
		'runtime_typed_array_methods_test.v',
		'runtime_typed_array_numeric_test.v',
		'runtime_typed_array_search_test.v',
		'runtime_typed_array_set_test.v',
		'runtime_typed_array_slice_subarray_test.v',
		'runtime_typed_array_static_test.v',
		'runtime_typed_array_test.v',
		'runtime_weakref_test.v',
	]
}
