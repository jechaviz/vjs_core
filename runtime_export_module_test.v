module veloscript_core

fn test_runtime_default_import_reads_virtual_module_default_export() {
	result := run_with_modules('import value from "dep"; value(3);', {
		'dep': 'export default function f(x) { return x + 4; }'
	}, empty_dom(), strict_policy())
	assert result.ok
	assert result.value.display() == '7'
}

fn test_runtime_default_import_reads_anonymous_default_function_and_class() {
	result := run_with_modules('import fn from "func"; import Box from "class"; fn(4) + ":" + new Box().value();', {
		'func':  'export default function (x) { return x + 5; }'
		'class': 'export default class { value() { return 21; } }'
	}, empty_dom(), strict_policy())
	assert result.ok, result.error
	assert result.value.display() == '9:21'
}

fn test_runtime_default_import_reads_async_default_function_and_generator() {
	source := 'import f from "async-fn"; import gen from "async-gen"; var out = ""; f(4).then(v => { out += v; }); gen(5).next().then(r => { out += ":" + r.value + ":" + r.done; }); out;'
	result := run_with_modules(source, {
		'async-fn':  'export default async function (x) { return await Promise.resolve(x + 6); }'
		'async-gen': 'export default async function* (x) { yield await Promise.resolve(x + 7); }'
	}, empty_dom(), strict_policy())
	assert result.ok, result.error
	assert result.value.display() == '10:12:false'
}

fn test_runtime_module_identity_ids_do_not_alias_across_modules() {
	result := run_with_modules('import { bag as left } from "left"; import { bag as right } from "right"; left.value = 1; right.value = 2; (left === right) + ":" + left.value + ":" + right.value;', {
		'left':  'export const bag = {};'
		'right': 'export const bag = {};'
	}, empty_dom(), strict_policy())
	assert result.ok, result.error
	assert result.value.display() == 'false:1:2'
}

fn test_runtime_dynamic_import_reads_virtual_module_namespace() {
	result := run_with_modules('var out = 0; import("dep").then(ns => { out = ns.value; }); out;', {
		'dep': 'export const value = 8;'
	}, empty_dom(), strict_policy())
	assert result.ok
	assert result.value.display() == '8'
}

fn test_runtime_dynamic_import_uses_runtime_to_string() {
	source := 'var out = ""; import({ toString: function(){ return "dep"; } }).then(ns => { out = ns.value; }); out;'
	result := run_with_modules(source, {
		'dep': 'export const value = "ok";'
	}, empty_dom(), strict_policy())
	assert result.ok, result.error
	assert result.value.display() == 'ok'
}

fn test_runtime_dynamic_import_rejects_symbol_specifier() {
	source := 'var out = ""; import(Symbol("dep")).catch(err => { out = err.name; }); out;'
	result := run_with_modules(source, {}, empty_dom(), strict_policy())
	assert result.ok, result.error
	assert result.value.display() == 'TypeError'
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
