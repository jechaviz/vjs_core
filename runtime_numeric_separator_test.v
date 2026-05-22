module veloscript_core

fn test_runtime_numeric_separators_in_decimal_literals() {
	result := run('1_000 + 2_000.5_25;', empty_dom(), strict_policy())
	assert result.ok
	assert result.value.display() == '3000.525'
}

fn test_runtime_prefixed_numeric_literals_with_separators() {
	result := run('0b1010 + 0o10 + 0x10 + 0b1010_0101;', empty_dom(), strict_policy())
	assert result.ok
	assert result.value.display() == '199'
}

fn test_runtime_numeric_exponent_literals_with_separators() {
	result := run('1e3 + 2.5e+2 + 1_0e1;', empty_dom(), strict_policy())
	assert result.ok
	assert result.value.display() == '1350'
}

fn test_runtime_numeric_separators_reject_invalid_forms() {
	result := run('1__0;', empty_dom(), strict_policy())
	assert !result.ok
	assert result.diagnostics[0] == 'veloscript.phase=parse'
}
