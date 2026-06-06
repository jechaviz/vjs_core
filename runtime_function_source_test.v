module veloscript_core

fn test_runtime_function_to_string_preserves_declaration_source() {
	source := '/* before */function /* a */ f /* b */ ( /* c */ x /* d */ , /* e */ y /* f */ ) /* g */ { /* h */ ; /* i */ ; /* j */ }/* after */ f.toString();'
	result := run(source, empty_dom(), strict_policy())
	assert result.ok, result.error
	assert result.value.display() == 'function /* a */ f /* b */ ( /* c */ x /* d */ , /* e */ y /* f */ ) /* g */ { /* h */ ; /* i */ ; /* j */ }'
}

fn test_runtime_function_to_string_preserves_arrow_source() {
	source := 'let f = /* before */( /* a */ a /* b */ , /* c */ b /* d */ ) /* e */ => /* f */ { /* g */ ; /* h */ }/* after */; f.toString();'
	result := run(source, empty_dom(), strict_policy())
	assert result.ok, result.error
	assert result.value.display() == '( /* a */ a /* b */ , /* c */ b /* d */ ) /* e */ => /* f */ { /* g */ ; /* h */ }'
}

fn test_runtime_function_to_string_preserves_async_generator_class_method_source() {
	source := 'let C = class { /* before */async /* a */ * /* b */ f /* c */ ( /* d */ ) /* e */ { /* f */ }/* after */ }; let f = C.prototype.f; f.toString();'
	result := run(source, empty_dom(), strict_policy())
	assert result.ok, result.error
	assert result.value.display() == 'async /* a */ * /* b */ f /* c */ ( /* d */ ) /* e */ { /* f */ }'
}

fn test_runtime_function_to_string_preserves_static_async_generator_class_method_source() {
	source := 'let f = class { /* before */static async /* a */ * /* b */ f /* c */ ( /* d */ ) /* e */ { /* f */ }/* after */ }.f; f.toString();'
	result := run(source, empty_dom(), strict_policy())
	assert result.ok, result.error
	assert result.value.display() == 'async /* a */ * /* b */ f /* c */ ( /* d */ ) /* e */ { /* f */ }'
}

fn test_runtime_function_to_string_preserves_class_declaration_source() {
	source := '/* before */class /* a */ A /* b */ { /* c */ }/* after */ A.toString();'
	result := run(source, empty_dom(), strict_policy())
	assert result.ok, result.error
	assert result.value.display() == 'class /* a */ A /* b */ { /* c */ }'
}

fn test_runtime_function_to_string_accepts_callable_proxy_as_native() {
	source := 'var source = Function.prototype.toString.call(new Proxy(() => {}, {})); source.indexOf("[native") >= 0 && source.indexOf("=>") < 0;'
	result := run(source, empty_dom(), strict_policy())
	assert result.ok, result.error
	assert result.value.display() == 'true'
}

fn test_runtime_function_to_string_accepts_proxy_function_apply_member() {
	source := 'var fn = new Proxy(() => {}, { apply() {} }).apply; Function.prototype.toString.call(fn).indexOf("[native") >= 0;'
	result := run(source, empty_dom(), strict_policy())
	assert result.ok, result.error
	assert result.value.display() == 'true'
}

fn test_runtime_function_to_string_preserves_unicode_identifier_escapes() {
	source := 'function \\u0061(\\u{62}, \\u0063) { \\u0062 = \\u{00063}; return b; } Function.prototype.toString.call(a);'
	result := run(source, empty_dom(), strict_policy())
	assert result.ok, result.error
	assert result.value.display() == 'function \\u0061(\\u{62}, \\u0063) { \\u0062 = \\u{00063}; return b; }'
}
