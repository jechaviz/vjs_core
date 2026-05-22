module veloscript_core

fn escape_string(text string) string {
	units := utf16_code_units(text)
	mut out := []u8{cap: text.len}
	for raw in units {
		code := int(raw)
		if is_escape_unescaped_code_unit(code) {
			out << u8(code)
		} else if code < 0x100 {
			append_uri_escape(mut out, u8(code))
		} else {
			append_unicode_escape(mut out, code)
		}
	}
	return out.bytestr()
}

fn unescape_string(text string) string {
	units := utf16_code_units(text)
	mut out := []f64{cap: units.len}
	mut index := 0
	for index < units.len {
		code := int(units[index])
		if code != `%` {
			out << f64(code)
			index++
			continue
		}
		if index + 5 < units.len && int(units[index + 1]) == `u` {
			if decoded := escaped_hex_code_unit(units, index + 2, 4) {
				out << f64(decoded)
				index += 6
				continue
			}
		}
		if index + 2 < units.len {
			if decoded := escaped_hex_code_unit(units, index + 1, 2) {
				out << f64(decoded)
				index += 3
				continue
			}
		}
		out << f64(code)
		index++
	}
	return string_from_utf16_units(out)
}

fn append_unicode_escape(mut out []u8, code int) {
	out << `%`
	out << `u`
	out << uri_hex_digits[(code >> 12) & 0xf]
	out << uri_hex_digits[(code >> 8) & 0xf]
	out << uri_hex_digits[(code >> 4) & 0xf]
	out << uri_hex_digits[code & 0xf]
}

fn escaped_hex_code_unit(units []f64, start int, count int) ?int {
	mut value := u32(0)
	for offset in 0 .. count {
		digit := uri_hex_digit_from_code_unit(int(units[start + offset])) or { return none }
		value = (value << 4) + u32(digit)
	}
	return int(value)
}

fn uri_hex_digit_from_code_unit(code int) ?int {
	if code < 0 || code > 0xff {
		return none
	}
	return uri_hex_digit(u8(code))
}

fn is_escape_unescaped_code_unit(code int) bool {
	return (code >= `A` && code <= `Z`) || (code >= `a` && code <= `z`)
		|| (code >= `0` && code <= `9`)
		|| code in [`@`, `*`, `_`, `+`, `-`, `.`, `/`]
}
