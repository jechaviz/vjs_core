module veloscript_core

fn test_runtime_default_export_class_declaration_binds_name() {
	result := run('export default class Box { value() { return 6; } } new Box().value();',
		empty_dom(), strict_policy())
	assert result.ok
	assert result.value.display() == '6'
}

fn test_runtime_import_declarations_are_metadata_only() {
	for source in ['import "dep"; 3;', 'import { x as y } from "dep"; 4;',
		'import value, { x } from "dep"; 5;', 'import * as ns from "dep"; 6;',
		'import "dep" with { type: "json" }; 7;',
		'import value, { x } from "dep" with { "type": "json", }; 8;',
		'import * as ns from "dep" assert { type: "json" }; 9;',
		'import { "not-id" as value } from "dep"; 10;'] {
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

fn test_runtime_dynamic_source_import_returns_module_source_promise() {
	source := 'var out = ""; import.source("dep").then(mod => { out = Object.prototype.toString.call(mod); }); out;'
	result := run_with_modules(source, {
		'dep': 'throw new Error("should not evaluate"); export const value = 1;'
	}, empty_dom(), strict_policy())
	assert result.ok, result.error
	assert result.value.display() == '[object ModuleSource]'
}

fn test_runtime_dynamic_source_import_supports_detached_call() {
	source := 'var load = import.source; var out = ""; load("dep").then(mod => { out = Object.prototype.toString.call(mod); }); out;'
	result := run_with_modules(source, {
		'dep': 'export const value = 1;'
	}, empty_dom(), strict_policy())
	assert result.ok, result.error
	assert result.value.display() == '[object ModuleSource]'
}

fn test_runtime_dynamic_import_accepts_module_source_object() {
	source := 'import source mod from "dep"; var out = 0; import(mod).then(ns => { out = ns.value; }); out;'
	result := run_with_modules(source, {
		'dep': 'export const value = 14;'
	}, empty_dom(), strict_policy())
	assert result.ok, result.error
	assert result.value.display() == '14'
}

fn test_runtime_dynamic_source_import_returns_existing_module_source_object() {
	source := 'import source mod from "dep"; var out = ""; import.source(mod).then(src => { out = String(src === mod); }); out;'
	result := run_with_modules(source, {
		'dep': 'export const value = 1;'
	}, empty_dom(), strict_policy())
	assert result.ok, result.error
	assert result.value.display() == 'true'
}

fn test_runtime_dynamic_source_import_rejects_missing_module_in_module_mode() {
	result := run_module_source('var out = ""; import.source("missing").catch(err => { out = err; }); out;',
		'file:///app/main.js', {}, true, empty_dom(), strict_policy())
	assert result.ok, result.error
	assert result.value.display() == 'module not found missing'
}

fn test_runtime_dynamic_defer_import_returns_lazy_namespace_promise() {
	source := 'var out = ""; import.defer("dep").then(ns => { out = "bound"; }); out;'
	result := run_with_modules(source, {
		'dep': 'throw new Error("should not evaluate yet"); export const value = 1;'
	}, empty_dom(), strict_policy())
	assert result.ok, result.error
	assert result.value.display() == 'bound'
}

fn test_runtime_dynamic_defer_import_evaluates_on_property_read() {
	source := 'var out = 0; import.defer("dep").then(ns => { out = ns.value; }); out;'
	result := run_with_modules(source, {
		'dep': 'export const value = 23;'
	}, empty_dom(), strict_policy())
	assert result.ok, result.error
	assert result.value.display() == '23'
}

fn test_runtime_dynamic_defer_import_supports_detached_call() {
	source := 'var load = import.defer; var out = 0; load("dep").then(ns => { out = ns.value; }); out;'
	result := run_with_modules(source, {
		'dep': 'export const value = 29;'
	}, empty_dom(), strict_policy())
	assert result.ok, result.error
	assert result.value.display() == '29'
}

fn test_runtime_dynamic_defer_import_rejects_missing_module_in_module_mode() {
	result := run_module_source('var out = ""; import.defer("missing").catch(err => { out = err; }); out;',
		'file:///app/main.js', {}, true, empty_dom(), strict_policy())
	assert result.ok, result.error
	assert result.value.display() == 'module not found missing'
}

fn test_runtime_source_import_binds_abstract_module_source_without_evaluating_module() {
	source := 'import source mod from "dep"; Object.prototype.toString.call(mod) + ":" + typeof mod + ":" + mod.value;'
	result := run_with_modules(source, {
		'dep': 'throw new Error("should not evaluate"); export const value = 9;'
	}, empty_dom(), strict_policy())
	assert result.ok, result.error
	assert result.value.display() == '[object ModuleSource]:object:undefined'
}

fn test_runtime_defer_import_namespace_does_not_evaluate_until_property_read() {
	source := 'import defer * as ns from "dep"; "bound";'
	result := run_with_modules(source, {
		'dep': 'throw new Error("should not evaluate yet"); export const value = 9;'
	}, empty_dom(), strict_policy())
	assert result.ok, result.error
	assert result.value.display() == 'bound'
}

fn test_runtime_defer_import_namespace_evaluates_on_property_read() {
	source := 'import defer * as ns from "dep"; ns.value;'
	result := run_with_modules(source, {
		'dep': 'export const value = 17;'
	}, empty_dom(), strict_policy())
	assert result.ok, result.error
	assert result.value.display() == '17'
}

fn test_runtime_defer_import_namespace_reuses_identity() {
	source := 'import defer * as left from "dep"; import defer * as right from "dep"; left === right;'
	result := run_with_modules(source, {
		'dep': 'export const value = 1;'
	}, empty_dom(), strict_policy())
	assert result.ok, result.error
	assert result.value.display() == 'true'
}

fn test_runtime_strict_defer_import_rejects_missing_module() {
	result := run_module_source('import defer * as ns from "missing"; "x";', 'file:///app/main.js',
		{}, true, empty_dom(), strict_policy())
	assert !result.ok
	assert result.error.contains('module not found missing')
}

fn test_runtime_source_import_reuses_module_source_identity() {
	source := 'import source left from "dep"; import source right from "dep"; left === right;'
	result := run_with_modules(source, {
		'dep': 'export const value = 1;'
	}, empty_dom(), strict_policy())
	assert result.ok, result.error
	assert result.value.display() == 'true'
}

fn test_runtime_source_import_is_lexical_binding() {
	source := 'import source mod from "dep"; mod = 1;'
	result := run_with_modules(source, {
		'dep': 'export const value = 1;'
	}, empty_dom(), strict_policy())
	assert !result.ok
	assert result.error.contains('assignment to const name mod')
}

fn test_runtime_strict_source_import_rejects_missing_module() {
	result := run_module_source('import source mod from "missing"; mod;', 'file:///app/main.js',
		{}, true, empty_dom(), strict_policy())
	assert !result.ok
	assert result.error.contains('module not found missing')
}
