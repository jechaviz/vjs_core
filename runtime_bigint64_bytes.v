module veloscript_core

fn bigint_from_signed_u64(raw u64) Value {
	sign_bit := u64(1) << 63
	if (raw & sign_bit) == 0 {
		return bigint_value(raw.str())
	}
	return bigint_value('-${u64(0) - raw}')
}

fn bigint_to_u64_wrapped(value Value) !u64 {
	bigint := bigint_constructor_value(value)!
	return bigint_to_u64_wrapped_bigint(bigint)
}

fn bigint_to_u64_wrapped_bigint(bigint Value) !u64 {
	if bigint.text.starts_with('-') {
		return u64(0) - decimal_digits_to_u64_wrapped(bigint.text[1..])!
	}
	return decimal_digits_to_u64_wrapped(bigint.text)!
}

fn decimal_digits_to_u64_wrapped(text string) !u64 {
	mut result := u64(0)
	for ch in text {
		if ch < `0` || ch > `9` {
			return error('invalid BigInt literal')
		}
		result = result * 10 + u64(ch - `0`)
	}
	return result
}
