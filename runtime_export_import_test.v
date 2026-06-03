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
