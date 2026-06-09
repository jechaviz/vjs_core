module veloscript_core

import math

fn number_to_fixed_decimal_text(number f64, digits int) string {
	sign := if number < 0 { '-' } else { '' }
	scaled := number_scaled_fixed_integer_text(abs_number(number), digits)
	if digits == 0 {
		return sign + scaled
	}
	return sign + number_fixed_decimal_point_text(scaled, digits)
}

fn number_scaled_fixed_integer_text(number f64, digits int) string {
	return number_scaled_decimal_integer_text(number, digits)
}

fn number_scaled_decimal_integer_text(number f64, decimal_exponent int) string {
	if number == 0 {
		return '0'
	}
	raw := math.f64_bits(number)
	exponent_bits := int((raw >> 52) & u64(0x7ff))
	fraction := raw & ((u64(1) << 52) - 1)
	mut mantissa := fraction
	mut binary_exponent := -1074
	if exponent_bits != 0 {
		mantissa = (u64(1) << 52) | fraction
		binary_exponent = exponent_bits - 1023 - 52
	}
	if decimal_exponent < 0 {
		return number_scaled_negative_decimal_integer_text(mantissa, binary_exponent,
			-decimal_exponent)
	}
	mut scaled := number_decimal_mul_pow5(mantissa.str(), decimal_exponent)
	shift := binary_exponent + decimal_exponent
	if shift >= 0 {
		return number_decimal_mul_pow2(scaled, shift)
	}
	return number_decimal_round_div_pow2(scaled, -shift)
}

fn number_scaled_negative_decimal_integer_text(mantissa u64, binary_exponent int, decimal_shift int) string {
	mut numerator := mantissa.str()
	mut denominator := '1' + '0'.repeat(decimal_shift)
	if binary_exponent >= 0 {
		numerator = number_decimal_mul_pow2(numerator, binary_exponent)
	} else {
		denominator = number_decimal_mul_pow2(denominator, -binary_exponent)
	}
	return number_decimal_round_div_text(numerator, denominator)
}

fn number_decimal_round_div_text(numerator string, denominator string) string {
	quotient, remainder := bigint_decimal_div_mod_text(numerator, denominator) or { return '0' }
	twice_remainder := bigint_decimal_mul_text(remainder, '2')
	if bigint_decimal_compare_text(twice_remainder, denominator) >= 0 {
		return bigint_decimal_add_text(quotient, '1')
	}
	return quotient
}

fn number_decimal_mul_pow5(text string, exponent int) string {
	mut out := text
	for _ in 0 .. exponent {
		out = bigint_decimal_mul_text(out, '5')
	}
	return out
}

fn number_decimal_mul_pow2(text string, exponent int) string {
	mut out := text
	for _ in 0 .. exponent {
		out = bigint_decimal_mul_text(out, '2')
	}
	return out
}

fn number_decimal_round_div_pow2(text string, exponent int) string {
	mut quotient := text
	for _ in 0 .. exponent {
		quotient = number_decimal_divide_by_two(quotient)
	}
	product := number_decimal_mul_pow2(quotient, exponent)
	remainder := bigint_decimal_sub_text(text, product)
	twice_remainder := bigint_decimal_mul_text(remainder, '2')
	threshold := number_decimal_mul_pow2('1', exponent)
	if bigint_decimal_compare_text(twice_remainder, threshold) >= 0 {
		return bigint_decimal_add_text(quotient, '1')
	}
	return quotient
}

fn number_decimal_divide_by_two(text string) string {
	mut carry := 0
	mut out := []u8{cap: text.len}
	for index := 0; index < text.len; index++ {
		current := carry * 10 + int(text[index] - `0`)
		digit := current / 2
		carry = current % 2
		out << u8(digit + 48)
	}
	return bigint_decimal_strip_leading_zeros(out.bytestr())
}

fn number_fixed_decimal_point_text(scaled string, digits int) string {
	mut padded := scaled
	if padded.len <= digits {
		padded = '0'.repeat(digits - padded.len + 1) + padded
	}
	point := padded.len - digits
	return padded[..point] + '.' + padded[point..]
}
