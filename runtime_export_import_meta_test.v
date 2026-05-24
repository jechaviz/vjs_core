module veloscript_core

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
