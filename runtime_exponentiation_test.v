module veloscript_core

fn test_runtime_exponentiation_is_right_associative() {
	result := run('2 ** 3 ** 2 + ":" + (2 ** 3) ** 2 + ":" + 2 * 3 ** 2;', empty_dom(),
		strict_policy())
	assert result.ok
	assert result.value.display() == '512:64:18'
}

fn test_runtime_exponentiation_compound_assignment() {
	result := run('var x = 2; x **= 4; var o = {n: 3}; o.n **= 2; x + ":" + o.n;', empty_dom(),
		strict_policy())
	assert result.ok
	assert result.value.display() == '16:9'
}

fn test_runtime_exponentiation_supports_bigint() {
	result := run('BigInt(2) ** BigInt(5);', empty_dom(), strict_policy())
	assert result.ok
	assert result.value.display() == '32'
}

fn test_runtime_exponentiation_rejects_unparenthesized_unary_left() {
	result := run('-2 ** 2;', empty_dom(), strict_policy())
	assert !result.ok
	assert result.diagnostics[0] == 'veloscript.phase=parse'
}
