module veloscript_core

fn test_runtime_bitwise_basic_operators() {
	result := run('(5 & 3) + ":" + (5 | 2) + ":" + (5 ^ 1) + ":" + ~0;', empty_dom(),
		strict_policy())
	assert result.ok
	assert result.value.display() == '1:7:4:-1'
}

fn test_runtime_bitwise_shift_and_coercion() {
	result := run('(1 << 31) + ":" + (-8 >> 1) + ":" + (-1 >>> 0) + ":" + (1 << 32) + ":" + ("5" & true) + ":" + (NaN | 0) + ":" + (Infinity | 0) + ":" + (4294967295 >>> 0);',
		empty_dom(), strict_policy())
	assert result.ok
	assert result.value.display() == '-2147483648:-4:4294967295:1:1:0:0:4294967295'
}

fn test_runtime_bitwise_precedence() {
	result := run('(1 | 2 && 0) + ":" + (1 + 2 << 1) + ":" + (1 & 3 === 1) + ":" + ((1 & 3) === 1);',
		empty_dom(), strict_policy())
	assert result.ok
	assert result.value.display() == '0:6:0:true'
}

fn test_runtime_bitwise_compound_assignment() {
	result := run('var x = 1; x <<= 3; var y = -8; y >>= 1; var z = -1; z >>>= 0; var a = 6; a &= 3; a |= 8; a ^= 1; x + ":" + y + ":" + z + ":" + a;',
		empty_dom(), strict_policy())
	assert result.ok
	assert result.value.display() == '8:-4:4294967295:11'
}
