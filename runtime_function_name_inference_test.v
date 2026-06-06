module veloscript_core

fn test_runtime_infers_binding_names_for_anonymous_function_initializers() {
	source := 'const f = function() {}; const g = () => {}; const C = class {}; [f.name, g.name, C.name, Function.prototype.toString.call(f)].join(":");'
	result := run(source, empty_dom(), strict_policy())
	assert result.ok, result.error
	assert result.value.display() == 'f:g:C:function() {}'
}

fn test_runtime_preserves_explicit_function_name_over_binding_name() {
	result := run('const f = function explicit() {}; f.name;', empty_dom(), strict_policy())
	assert result.ok, result.error
	assert result.value.display() == 'explicit'
}

fn test_runtime_does_not_infer_name_for_returned_anonymous_function() {
	source := 'function make() { return function() {}; } const f = make(); f.name;'
	result := run(source, empty_dom(), strict_policy())
	assert result.ok, result.error
	assert result.value.display() == ''
}
