module veloscript_core

fn (mut runtime Runtime) string_code_unit_index_arg(args []Expr) !int {
	if args.len == 0 {
		return 0
	}
	value := runtime.eval_expr(args[0])!
	number := to_number(value)
	if is_nan_number(number) || number == 0 {
		return 0
	}
	if !is_finite_number(number) {
		return if number > 0 { 1_000_000_000 } else { -1 }
	}
	return int(number)
}

fn utf16_code_units(text string) []f64 {
	runes := text.runes()
	mut units := []f64{cap: runes.len}
	for r in runes {
		code := int(r)
		if code <= 0xffff {
			units << f64(code)
			continue
		}
		adjusted := code - 0x10000
		units << f64(0xd800 + (adjusted >> 10))
		units << f64(0xdc00 + (adjusted & 0x3ff))
	}
	return units
}

fn utf16_code_point_at(units []f64, index int) f64 {
	first := int(units[index])
	if is_high_surrogate(first) && index + 1 < units.len {
		second := int(units[index + 1])
		if is_low_surrogate(second) {
			return f64(((first - 0xd800) * 0x400) + (second - 0xdc00) + 0x10000)
		}
	}
	return f64(first)
}

fn string_from_char_codes(values []Value) string {
	mut out := ''
	for value in values {
		out += utf32_to_str(u32(to_uint16_code_unit(value)))
	}
	return out
}

fn to_uint16_code_unit(value Value) int {
	number := to_number(value)
	if is_nan_number(number) || !is_finite_number(number) || number == 0 {
		return 0
	}
	mut integer := int(number)
	integer %= 0x10000
	if integer < 0 {
		integer += 0x10000
	}
	return integer
}

fn string_from_code_points(values []Value) !string {
	mut out := ''
	for value in values {
		code := to_code_point(value)!
		out += utf32_to_str(u32(code))
	}
	return out
}

fn to_code_point(value Value) !int {
	number := to_number(value)
	if !is_finite_number(number) || !is_integer_number(number) || number < 0 || number > 0x10ffff {
		return error('invalid code point')
	}
	return int(number)
}

fn is_high_surrogate(code int) bool {
	return code >= 0xd800 && code <= 0xdbff
}

fn is_low_surrogate(code int) bool {
	return code >= 0xdc00 && code <= 0xdfff
}
