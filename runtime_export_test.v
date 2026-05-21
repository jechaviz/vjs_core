module veloscript_core

fn test_runtime_export_const_declaration_runs_locally() {
	result := run('export const x = 2; x + 1;', empty_dom(), strict_policy())
	assert result.ok
	assert result.value.display() == '3'
}

fn test_runtime_export_function_and_class_declarations_run_locally() {
	result := run('export function f(x) { return x + 1; } export class Box { value() { return f(4); } } new Box().value();',
		empty_dom(), strict_policy())
	assert result.ok
	assert result.value.display() == '5'
}

fn test_runtime_export_specifier_list_is_metadata_only() {
	result := run('const x = 4; export { x as value }; x;', empty_dom(), strict_policy())
	assert result.ok
	assert result.value.display() == '4'
}

fn test_runtime_default_export_function_declaration_binds_name() {
	result := run('export default function f(x) { return x + 2; } f(3);', empty_dom(),
		strict_policy())
	assert result.ok
	assert result.value.display() == '5'
}

fn test_runtime_default_export_class_declaration_binds_name() {
	result := run('export default class Box { value() { return 6; } } new Box().value();',
		empty_dom(), strict_policy())
	assert result.ok
	assert result.value.display() == '6'
}

fn test_runtime_import_declarations_are_metadata_only() {
	for source in ['import "dep"; 3;', 'import { x as y } from "dep"; 4;',
		'import value, { x } from "dep"; 5;', 'import * as ns from "dep"; 6;'] {
		result := run(source, empty_dom(), strict_policy())
		assert result.ok
	}
}

fn test_runtime_dynamic_import_returns_settled_namespace_promise() {
	result := run('var out = 0; import("dep").then(ns => { out = Object.keys(ns).length + 1; }); out;',
		empty_dom(), strict_policy())
	assert result.ok
	assert result.value.display() == '1'
}

fn test_runtime_dynamic_import_supports_detached_call() {
	result := run('var imp = import; var out = 0; imp("dep").then(ns => { out = 7; }); out;',
		empty_dom(), strict_policy())
	assert result.ok
	assert result.value.display() == '7'
}

fn test_runtime_import_meta_url_is_deterministic() {
	result := run('import.meta.url;', empty_dom(), strict_policy())
	assert result.ok
	assert result.value.display() == 'about:veloscript-module'
}

fn test_runtime_import_meta_url_uses_current_module_url() {
	result := run_module_source('import.meta.url;', 'file:///app/main.js', {}, true, empty_dom(),
		strict_policy())
	assert result.ok
	assert result.value.display() == 'file:///app/main.js'
}

fn test_runtime_static_named_import_reads_virtual_module_export() {
	result := run_with_modules('import { value as x } from "dep"; x + 1;', {
		'dep': 'export const value = 4;'
	}, empty_dom(), strict_policy())
	assert result.ok
	assert result.value.display() == '5'
}

fn test_runtime_namespace_import_reads_virtual_module_export() {
	result := run_with_modules('import * as ns from "dep"; ns.value;', {
		'dep': 'export const value = 6;'
	}, empty_dom(), strict_policy())
	assert result.ok
	assert result.value.display() == '6'
}

fn test_runtime_default_import_reads_virtual_module_default_export() {
	result := run_with_modules('import value from "dep"; value(3);', {
		'dep': 'export default function f(x) { return x + 4; }'
	}, empty_dom(), strict_policy())
	assert result.ok
	assert result.value.display() == '7'
}

fn test_runtime_dynamic_import_reads_virtual_module_namespace() {
	result := run_with_modules('var out = 0; import("dep").then(ns => { out = ns.value; }); out;', {
		'dep': 'export const value = 8;'
	}, empty_dom(), strict_policy())
	assert result.ok
	assert result.value.display() == '8'
}

fn test_runtime_strict_module_import_rejects_missing_module() {
	result := run_module_source('import { value } from "missing"; value;', 'file:///app/main.js',
		{}, true, empty_dom(), strict_policy())
	assert !result.ok
	assert result.error.contains('module not found missing')
}

fn test_runtime_module_policy_applies_to_virtual_modules() {
	result := run_module_source('import { value } from "dep"; value;', 'file:///app/main.js', {
		'dep': 'export const value = "123456789";'
	}, true, empty_dom(), RuntimePolicy{
		max_source_bytes: 8
		max_steps:        4096
		max_dom_nodes:    512
		allow_timers:     true
		allow_events:     true
	})
	assert !result.ok
	assert result.error.contains('source exceeds policy')
}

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
	result := run_with_modules('import { renamed } from "bar"; renamed;', {
		'foo': 'export const value = 11;'
		'bar': 'export { value as renamed } from "foo";'
	}, empty_dom(), strict_policy())
	assert result.ok
	assert result.value.display() == '11'
}

fn test_runtime_module_export_star_reads_dependency_exports() {
	result := run_with_modules('import { value, other } from "bar"; value + ":" + other;', {
		'foo': 'export const value = 12; export const other = 13;'
		'bar': 'export * from "foo";'
	}, empty_dom(), strict_policy())
	assert result.ok
	assert result.value.display() == '12:13'
}
