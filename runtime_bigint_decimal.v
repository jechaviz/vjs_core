module veloscript_core

const bigint_decimal_pow_max_exponent = i64(4096)

struct BigintDecimalParts {
	negative bool
	digits   string
}

fn bigint_decimal_add_text(left string, right string) string {
	left_parts := bigint_decimal_parts(left)
	right_parts := bigint_decimal_parts(right)
	if left_parts.negative == right_parts.negative {
		return bigint_decimal_normalize_signed(left_parts.negative, bigint_decimal_abs_add(left_parts.digits,
			right_parts.digits))
	}
	comparison := bigint_decimal_abs_compare(left_parts.digits, right_parts.digits)
	if comparison == 0 {
		return '0'
	}
	if comparison > 0 {
		return bigint_decimal_normalize_signed(left_parts.negative, bigint_decimal_abs_sub(left_parts.digits,
			right_parts.digits))
	}
	return bigint_decimal_normalize_signed(right_parts.negative, bigint_decimal_abs_sub(right_parts.digits,
		left_parts.digits))
}

fn bigint_decimal_sub_text(left string, right string) string {
	right_parts := bigint_decimal_parts(right)
	return bigint_decimal_add_text(left, bigint_decimal_normalize_signed(!right_parts.negative,
		right_parts.digits))
}

fn bigint_decimal_mul_text(left string, right string) string {
	left_parts := bigint_decimal_parts(left)
	right_parts := bigint_decimal_parts(right)
	if left_parts.digits == '0' || right_parts.digits == '0' {
		return '0'
	}
	negative := left_parts.negative != right_parts.negative
	if zeros := bigint_decimal_power_of_ten_zeros(left_parts.digits) {
		return bigint_decimal_normalize_signed(negative, right_parts.digits + '0'.repeat(zeros))
	}
	if zeros := bigint_decimal_power_of_ten_zeros(right_parts.digits) {
		return bigint_decimal_normalize_signed(negative, left_parts.digits + '0'.repeat(zeros))
	}
	digits := bigint_decimal_abs_mul(left_parts.digits, right_parts.digits)
	return bigint_decimal_normalize_signed(negative, digits)
}

fn bigint_decimal_power_of_ten_zeros(digits string) ?int {
	if digits.len == 0 || digits[0] != `1` {
		return none
	}
	for index := 1; index < digits.len; index++ {
		if digits[index] != `0` {
			return none
		}
	}
	return digits.len - 1
}

fn bigint_decimal_div_mod_text(left string, right string) !(string, string) {
	left_parts := bigint_decimal_parts(left)
	right_parts := bigint_decimal_parts(right)
	if right_parts.digits == '0' {
		return error('BigInt division by zero')
	}
	quotient, remainder := bigint_decimal_abs_div_mod(left_parts.digits, right_parts.digits)
	return bigint_decimal_normalize_signed(left_parts.negative != right_parts.negative, quotient), bigint_decimal_normalize_signed(left_parts.negative,
		remainder)
}

fn bigint_decimal_compare_text(left string, right string) int {
	left_parts := bigint_decimal_parts(left)
	right_parts := bigint_decimal_parts(right)
	if left_parts.negative != right_parts.negative {
		return if left_parts.negative { -1 } else { 1 }
	}
	comparison := bigint_decimal_abs_compare(left_parts.digits, right_parts.digits)
	return if left_parts.negative { -comparison } else { comparison }
}

fn bigint_decimal_pow_text(base string, exponent i64) !string {
	if exponent < 0 {
		return error('BigInt exponent must be non-negative')
	}
	if exponent > bigint_decimal_pow_max_exponent {
		return error('BigInt exponent is too large')
	}
	mut result := '1'
	mut factor := normalize_bigint_text(base)
	mut remaining := exponent
	for remaining > 0 {
		if remaining % 2 == 1 {
			result = bigint_decimal_mul_text(result, factor)
		}
		remaining /= 2
		if remaining > 0 {
			factor = bigint_decimal_mul_text(factor, factor)
		}
	}
	return result
}

fn bigint_decimal_integer_to_f64(text string) f64 {
	parts := bigint_decimal_parts(text)
	mut number := if bigint_decimal_fits_i64(parts.digits) {
		f64(bigint_decimal_to_i64(parts.digits))
	} else {
		parts.digits.f64()
	}
	if parts.negative {
		number = -number
	}
	return number
}

fn bigint_decimal_integer_fits_f64(text string) bool {
	parts := bigint_decimal_parts(text)
	mut digits := parts.digits
	if digits == '0' {
		return true
	}
	for bigint_decimal_abs_is_even(digits) {
		digits = bigint_decimal_abs_div2(digits)
	}
	return bigint_decimal_abs_compare(digits, '9007199254740991') <= 0
}

fn bigint_decimal_abs_is_even(digits string) bool {
	if digits.len == 0 {
		return true
	}
	return (digits[digits.len - 1] - `0`) % 2 == 0
}

fn bigint_decimal_abs_div2(digits string) string {
	mut carry := 0
	mut out := []u8{cap: digits.len}
	for index := 0; index < digits.len; index++ {
		value := carry * 10 + int(digits[index] - `0`)
		quotient := value / 2
		if out.len > 0 || quotient != 0 {
			out << u8(quotient + 48)
		}
		carry = value % 2
	}
	if out.len == 0 {
		return '0'
	}
	return out.bytestr()
}

fn bigint_decimal_parts(text string) BigintDecimalParts {
	clean := normalize_bigint_text(text)
	if clean.starts_with('-') {
		return BigintDecimalParts{
			negative: true
			digits:   clean[1..]
		}
	}
	return BigintDecimalParts{
		digits: clean
	}
}

fn bigint_decimal_normalize_signed(negative bool, digits string) string {
	clean := bigint_decimal_strip_leading_zeros(digits)
	if clean == '0' {
		return '0'
	}
	if negative {
		return '-' + clean
	}
	return clean
}

fn bigint_decimal_strip_leading_zeros(digits string) string {
	mut index := 0
	for index < digits.len - 1 && digits[index] == `0` {
		index++
	}
	if index >= digits.len {
		return '0'
	}
	return digits[index..]
}

fn bigint_decimal_abs_compare(left string, right string) int {
	left_clean := bigint_decimal_strip_leading_zeros(left)
	right_clean := bigint_decimal_strip_leading_zeros(right)
	if left_clean.len > right_clean.len {
		return 1
	}
	if left_clean.len < right_clean.len {
		return -1
	}
	for index := 0; index < left_clean.len; index++ {
		if left_clean[index] > right_clean[index] {
			return 1
		}
		if left_clean[index] < right_clean[index] {
			return -1
		}
	}
	return 0
}

fn bigint_decimal_fits_i64(clean string) bool {
	max_i64_text := '9223372036854775807'
	if clean.len < max_i64_text.len {
		return true
	}
	if clean.len > max_i64_text.len {
		return false
	}
	return clean <= max_i64_text
}

fn bigint_decimal_to_i64(clean string) i64 {
	mut value := i64(0)
	for index := 0; index < clean.len; index++ {
		value = value * 10 + i64(clean[index] - `0`)
	}
	return value
}

fn bigint_decimal_abs_add(left string, right string) string {
	mut left_index := left.len
	mut right_index := right.len
	mut carry := 0
	reversed_cap := if left.len > right.len { left.len + 1 } else { right.len + 1 }
	mut reversed := []u8{cap: reversed_cap}
	for left_index > 0 || right_index > 0 || carry > 0 {
		mut sum := carry
		if left_index > 0 {
			left_index--
			sum += int(left[left_index] - `0`)
		}
		if right_index > 0 {
			right_index--
			sum += int(right[right_index] - `0`)
		}
		reversed << u8(sum % 10 + 48)
		carry = sum / 10
	}
	return bigint_decimal_reverse_digits(reversed)
}

fn bigint_decimal_abs_sub(left string, right string) string {
	mut left_index := left.len
	mut right_index := right.len
	mut borrow := 0
	mut reversed := []u8{cap: left.len}
	for left_index > 0 {
		left_index--
		mut digit := int(left[left_index] - `0`) - borrow
		if right_index > 0 {
			right_index--
			digit -= int(right[right_index] - `0`)
		}
		if digit < 0 {
			digit += 10
			borrow = 1
		} else {
			borrow = 0
		}
		reversed << u8(digit + 48)
	}
	return bigint_decimal_strip_leading_zeros(bigint_decimal_reverse_digits(reversed))
}

fn bigint_decimal_abs_div_mod(left string, right string) (string, string) {
	left_clean := bigint_decimal_strip_leading_zeros(left)
	right_clean := bigint_decimal_strip_leading_zeros(right)
	if bigint_decimal_abs_compare(left_clean, right_clean) < 0 {
		return '0', left_clean
	}
	mut remainder := '0'
	mut quotient := []u8{cap: left_clean.len}
	for index := 0; index < left_clean.len; index++ {
		digit_text := left_clean[index].ascii_str()
		remainder = if remainder == '0' {
			digit_text
		} else {
			remainder + digit_text
		}
		remainder = bigint_decimal_strip_leading_zeros(remainder)
		mut digit := 0
		for digit < 9 && bigint_decimal_abs_compare(remainder, right_clean) >= 0 {
			remainder = bigint_decimal_abs_sub(remainder, right_clean)
			digit++
		}
		quotient << u8(digit + 48)
	}
	return bigint_decimal_strip_leading_zeros(quotient.bytestr()), remainder
}

fn bigint_decimal_abs_mul(left string, right string) string {
	left_clean := bigint_decimal_strip_leading_zeros(left)
	right_clean := bigint_decimal_strip_leading_zeros(right)
	if left_clean == '0' || right_clean == '0' {
		return '0'
	}
	mut cells := []int{len: left_clean.len + right_clean.len}
	for left_pos := left_clean.len; left_pos > 0; left_pos-- {
		left_index := left_pos - 1
		left_digit := int(left_clean[left_index] - `0`)
		for right_pos := right_clean.len; right_pos > 0; right_pos-- {
			right_index := right_pos - 1
			right_digit := int(right_clean[right_index] - `0`)
			cells[left_index + right_index + 1] += left_digit * right_digit
		}
	}
	for pos := cells.len; pos > 1; pos-- {
		index := pos - 1
		cells[index - 1] += cells[index] / 10
		cells[index] %= 10
	}
	mut out := []u8{cap: cells.len}
	mut started := false
	for cell in cells {
		if cell != 0 || started {
			started = true
			out << u8(cell + 48)
		}
	}
	if out.len == 0 {
		return '0'
	}
	return out.bytestr()
}

fn bigint_decimal_reverse_digits(reversed []u8) string {
	if reversed.len == 0 {
		return '0'
	}
	mut out := []u8{cap: reversed.len}
	for pos := reversed.len; pos > 0; pos-- {
		out << reversed[pos - 1]
	}
	return out.bytestr()
}
