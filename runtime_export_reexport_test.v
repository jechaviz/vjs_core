module veloscript_core

fn test_runtime_dynamic_import_rejects_missing_module_in_module_mode() {
	result := run_module_source('var out = ""; import("missing").catch(err => { out = err; }); out;',
		'file:///app/main.js', {}, true, empty_dom(), strict_policy())
	assert result.ok
	assert result.value.display() == 'module not found missing'
}

fn test_runtime_detached_dynamic_import_rejects_missing_module_in_module_mode() {
	result := run_module_source('var imp = import; var out = ""; imp("missing").catch(err => { out = err; }); out;',
		'file:///app/main.js', {}, true, empty_dom(), strict_policy())
	assert result.ok
	assert result.value.display() == 'module not found missing'
}

fn test_runtime_module_named_reexport_reads_dependency_export() {
	result := run_with_modules('import { renamed } from "bar" with { type: "json" }; renamed;', {
		'foo': 'export const value = 11;'
		'bar': 'export { value as renamed } from "foo" with { type: "json" };'
	}, empty_dom(), strict_policy())
	assert result.ok
	assert result.value.display() == '11'
}

fn test_runtime_module_export_star_reads_dependency_exports() {
	result := run_with_modules('import { value, other } from "bar"; value + ":" + other;', {
		'foo': 'export const value = 12; export const other = 13;'
		'bar': 'export * from "foo" assert { type: "json" };'
	}, empty_dom(), strict_policy())
	assert result.ok
	assert result.value.display() == '12:13'
}

fn test_runtime_module_import_and_reexport_string_literal_names() {
	result := run_with_modules('import { "renamed-name" as answer } from "bar"; answer;', {
		'foo': 'const value = 14; export { value as "not-id" };'
		'bar': 'export { "not-id" as "renamed-name" } from "foo";'
	}, empty_dom(), strict_policy())
	assert result.ok, result.error
	assert result.value.display() == '14'
}

fn test_runtime_module_export_star_as_namespace() {
	result := run_with_modules('import { "ns-name" as ns } from "bar"; ns.value + ":" + ns.other;', {
		'foo': 'export const value = 15; export const other = 16;'
		'bar': 'export * as "ns-name" from "foo";'
	}, empty_dom(), strict_policy())
	assert result.ok, result.error
	assert result.value.display() == '15:16'
}

fn test_runtime_module_reexport_rejects_missing_source_export() {
	result := run_module_source('import { renamed } from "bar"; renamed;', 'file:///app/main.js', {
		'foo': 'export const value = 17;'
		'bar': 'export { missing as renamed } from "foo";'
	}, true, empty_dom(), strict_policy())
	assert !result.ok
	assert result.error.contains('module export missing missing')
}
