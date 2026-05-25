module veloscript_core

import encoding.utf8

const uri_hex_digits = '0123456789ABCDEF'

fn encode_uri_string(text string, component bool) !string {
	if !utf8.validate_str(text) {
		return error('URI malformed')
	}
	mut out := []u8{cap: text.len}
	for index in 0 .. text.len {
		ch := text[index]
		if is_uri_unescaped_byte(ch) || (!component && is_uri_reserved_or_hash_byte(ch)) {
			out << ch
		} else {
			append_uri_escape(mut out, ch)
		}
	}
	return out.bytestr()
}

fn decode_uri_string(text string, component bool) !string {
	mut out := []u8{cap: text.len}
	mut index := 0
	for index < text.len {
		ch := text[index]
		if ch != `%` {
			out << ch
			index++
			continue
		}
		decoded := uri_percent_byte(text, index)!
		if !component && is_uri_reserved_or_hash_byte(decoded) {
			out << `%`
			out << text[index + 1]
			out << text[index + 2]
		} else {
			out << decoded
		}
		index += 3
	}
	decoded_text := out.bytestr()
	if !utf8.validate_str(decoded_text) {
		return error('URI malformed')
	}
	return decoded_text
}

fn append_uri_escape(mut out []u8, ch u8) {
	out << `%`
	out << uri_hex_digits[ch >> 4]
	out << uri_hex_digits[ch & 0xf]
}

fn uri_percent_byte(text string, index int) !u8 {
	if index + 2 >= text.len {
		return error('URI malformed')
	}
	hi := uri_hex_digit(text[index + 1]) or { return error('URI malformed') }
	lo := uri_hex_digit(text[index + 2]) or { return error('URI malformed') }
	return u8((hi * 16) + lo)
}

fn uri_hex_digit(ch u8) ?int {
	if ch >= `0` && ch <= `9` {
		return int(ch - `0`)
	}
	if ch >= `a` && ch <= `f` {
		return int(ch - `a`) + 10
	}
	if ch >= `A` && ch <= `F` {
		return int(ch - `A`) + 10
	}
	return none
}

fn is_uri_unescaped_byte(ch u8) bool {
	return (ch >= `A` && ch <= `Z`) || (ch >= `a` && ch <= `z`)
		|| (ch >= `0` && ch <= `9`) || ch in [`-`, `_`, `.`, `!`, `~`, `*`, `(`, `)`]
		|| ch == 0x27
}

fn is_uri_reserved_or_hash_byte(ch u8) bool {
	return ch in [`;`, `/`, `?`, `:`, `@`, `&`, `=`, `+`, `$`, `,`, `#`]
}
