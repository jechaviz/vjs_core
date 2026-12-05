module vjs_core

import strings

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
	runes := wtf8_runes(text)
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

fn string_from_utf16_units(units []f64) string {
	mut out := strings.new_builder(runtime_saturating_product(units.len, 4,
		runtime_join_builder_max_capacity))
	mut index := 0
	for index < units.len {
		first := int(units[index])
		if is_high_surrogate(first) && index + 1 < units.len {
			second := int(units[index + 1])
			if is_low_surrogate(second) {
				out.write_string(utf32_to_wtf8(u32(((first - 0xd800) * 0x400) + (second - 0xdc00) +
					0x10000)))
				index += 2
				continue
			}
		}
		out.write_string(utf32_to_wtf8(u32(first)))
		index++
	}
	return out.str()
}

fn string_is_well_formed_utf16(text string) bool {
	if is_ascii_text(text) {
		return true
	}
	units := utf16_code_units(text)
	mut index := 0
	for index < units.len {
		code := int(units[index])
		if is_high_surrogate(code) {
			if index + 1 >= units.len || !is_low_surrogate(int(units[index + 1])) {
				return false
			}
			index += 2
			continue
		}
		if is_low_surrogate(code) {
			return false
		}
		index++
	}
	return true
}

fn string_to_well_formed_utf16(text string) string {
	if string_is_well_formed_utf16(text) {
		return text
	}
	units := utf16_code_units(text)
	mut out := strings.new_builder(runtime_saturating_product(units.len, 4,
		runtime_join_builder_max_capacity))
	mut index := 0
	for index < units.len {
		code := int(units[index])
		if is_high_surrogate(code) {
			if index + 1 < units.len && is_low_surrogate(int(units[index + 1])) {
				out.write_string(string_from_utf16_units(units[index..index + 2]))
				index += 2
				continue
			}
			out.write_string(utf32_to_wtf8(u32(0xfffd)))
			index++
			continue
		}
		if is_low_surrogate(code) {
			out.write_string(utf32_to_wtf8(u32(0xfffd)))
			index++
			continue
		}
		out.write_string(utf32_to_wtf8(u32(code)))
		index++
	}
	return out.str()
}

fn string_utf16_len_fast(text string) int {
	if is_ascii_text(text) {
		return text.len
	}
	mut length := 0
	mut offset := 0
	for offset < text.len {
		code := utf8_code_point_at(text, offset)
		length += if code <= 0xffff { 1 } else { 2 }
		offset += utf8_char_len(text[offset])
	}
	return length
}

fn string_utf16_unit_at(text string, index int) ?f64 {
	if index < 0 {
		return none
	}
	if is_ascii_text(text) {
		if index < text.len {
			return f64(text[index])
		}
		return none
	}
	mut unit_index := 0
	mut offset := 0
	for offset < text.len {
		code := utf8_code_point_at(text, offset)
		if code <= 0xffff {
			if unit_index == index {
				return f64(code)
			}
			unit_index++
		} else {
			adjusted := code - 0x10000
			if unit_index == index {
				return f64(0xd800 + (adjusted >> 10))
			}
			if unit_index + 1 == index {
				return f64(0xdc00 + (adjusted & 0x3ff))
			}
			unit_index += 2
		}
		offset += utf8_char_len(text[offset])
	}
	return none
}

fn string_from_utf16_unit(unit f64) string {
	return utf32_to_wtf8(u32(int(unit)))
}

fn string_utf16_code_point_at(text string, index int) ?f64 {
	first_value := string_utf16_unit_at(text, index) or { return none }
	first := int(first_value)
	if is_high_surrogate(first) {
		second := int(string_utf16_unit_at(text, index + 1) or { return first_value })
		if is_low_surrogate(second) {
			return f64(((first - 0xd800) * 0x400) + (second - 0xdc00) + 0x10000)
		}
	}
	return first_value
}

fn is_ascii_text(text string) bool {
	for index in 0 .. text.len {
		if text[index] >= 0x80 {
			return false
		}
	}
	return true
}

fn utf8_code_point_at(text string, offset int) int {
	length := utf8_char_len(text[offset])
	if length == 1 || offset + length > text.len {
		return int(text[offset])
	}
	lead := u32(text[offset])
	if length == 2 {
		return int(((lead & 0x1f) << 6) | (u32(text[offset + 1]) & 0x3f))
	}
	if length == 3 {
		return int(((lead & 0x0f) << 12) | ((u32(text[offset + 1]) & 0x3f) << 6) |
			(u32(text[offset + 2]) & 0x3f))
	}
	return int(((lead & 0x07) << 18) | ((u32(text[offset + 1]) & 0x3f) << 12) |
		((u32(text[offset + 2]) & 0x3f) << 6) | (u32(text[offset + 3]) & 0x3f))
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
	mut out := strings.new_builder(runtime_saturating_product(values.len, 4,
		runtime_join_builder_max_capacity))
	for value in values {
		out.write_string(utf32_to_wtf8(u32(to_uint16_code_unit(value))))
	}
	return out.str()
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
	mut out := strings.new_builder(runtime_saturating_product(values.len, 4,
		runtime_join_builder_max_capacity))
	for value in values {
		code := to_code_point(value)!
		out.write_string(utf32_to_wtf8(u32(code)))
	}
	return out.str()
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
