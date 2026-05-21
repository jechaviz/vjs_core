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
