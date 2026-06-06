module veloscript_core

fn (mut runtime Runtime) bigint_static_bigint_text(values []Value) !string {
	value := if values.len > 1 { values[1] } else { undefined_value() }
	bigint := runtime.to_bigint_value(value)!
	if runtime.throwing {
		return '0'
	}
	return normalize_bigint_text(bigint.text)
}

fn bigint_uint_n_text(bits int, value_text string) !string {
	if bits <= 0 {
		return '0'
	}
	modulus := bigint_pow2_n_text(bits)!
	return bigint_unsigned_mod_text(value_text, modulus)!
}

fn bigint_int_n_text(bits int, value_text string) !string {
	if bits <= 0 {
		return '0'
	}
	modulus := bigint_pow2_n_text(bits)!
	half_modulus := bigint_pow2_n_text(bits - 1)!
	unsigned := bigint_unsigned_mod_text(value_text, modulus)!
	if bigint_decimal_compare_text(unsigned, half_modulus) >= 0 {
		return bigint_decimal_sub_text(unsigned, modulus)
	}
	return unsigned
}

fn bigint_unsigned_mod_text(value_text string, modulus string) !string {
	_, remainder := bigint_decimal_div_mod_text(value_text, modulus)!
	mut normalized := normalize_bigint_text(remainder)
	if bigint_decimal_compare_text(normalized, '0') < 0 {
		normalized = bigint_decimal_add_text(normalized, modulus)
	}
	return normalize_bigint_text(normalized)
}

fn bigint_pow2_n_text(bits int) !string {
	return bigint_decimal_pow_text('2', i64(bits))!
}
