module veloscript_core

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
