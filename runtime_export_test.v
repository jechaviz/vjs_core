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

fn test_runtime_export_async_function_declarations_run_locally() {
	source := 'export async function f(x) { return await Promise.resolve(x + 2); } export async function* gen(x) { yield await Promise.resolve(x + 3); } var out = ""; f(4).then(v => { out += v; }); gen(5).next().then(r => { out += ":" + r.value + ":" + r.done; }); out;'
	result := run(source, empty_dom(), strict_policy())
	assert result.ok, result.error
	assert result.value.display() == '6:8:false'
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
