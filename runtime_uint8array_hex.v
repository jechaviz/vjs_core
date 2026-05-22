module veloscript_core

const base64_alphabet = 'ABCDEFGHIJKLMNOPQRSTUVWXYZabcdefghijklmnopqrstuvwxyz0123456789+/'

fn uint8_array_from_hex_value(text string) !Value {
	return typed_array_value('Uint8Array', uint8_values_from_hex(text)!)
}

fn uint8_array_from_base64_value(text string) !Value {
	return typed_array_value('Uint8Array', uint8_values_from_base64(text)!)
}

fn uint8_values_from_hex(text string) ![]Value {
	if text.len % 2 != 0 {
		return error('Uint8Array hex string must have an even length')
	}
	mut values := []Value{cap: text.len / 2}
	for index := 0; index < text.len; index += 2 {
		hi := hex_digit_value(text[index]) or { return error('Uint8Array invalid hex digit') }
		lo := hex_digit_value(text[index + 1]) or { return error('Uint8Array invalid hex digit') }
		values << number_value(f64((hi * 16) + lo))
	}
	return values
}

fn uint8_array_to_hex_value(base Value) Value {
	mut out := []u8{cap: base.items.len * 2}
	for item in base.items {
		byte := int(to_number(item)) & 0xff
		out << hex_char(byte >> 4)
		out << hex_char(byte & 0xf)
	}
	return string_value(out.bytestr())
}

fn uint8_array_to_base64_value(base Value) Value {
	mut out := []u8{cap: ((base.items.len + 2) / 3) * 4}
	mut index := 0
	for index < base.items.len {
		first := int(to_number(base.items[index])) & 0xff
		second := if index + 1 < base.items.len { int(to_number(base.items[index + 1])) & 0xff } else { 0 }
		third := if index + 2 < base.items.len { int(to_number(base.items[index + 2])) & 0xff } else { 0 }
		out << base64_alphabet[(first / 4) & 0x3f]
		out << base64_alphabet[((first & 0x03) * 16) | ((second / 16) & 0x0f)]
		out << if index + 1 < base.items.len { base64_alphabet[((second & 0x0f) * 4) | ((third / 64) & 0x03)] } else { `=` }
		out << if index + 2 < base.items.len { base64_alphabet[third & 0x3f] } else { `=` }
		index += 3
	}
	return string_value(out.bytestr())
}

fn (mut runtime Runtime) uint8_array_set_from_hex(target Expr, base Value, args []Expr) !Value {
	if args.len == 0 {
		return error('Uint8Array.setFromHex requires a string')
	}
	source := to_js_string(runtime.eval_expr(args[0])!)
	values := uint8_values_from_hex(source)!
	mut items := base.items.clone()
	written := if values.len < items.len { values.len } else { items.len }
	for index in 0 .. written {
		items[index] = values[index]
	}
	runtime.assign_typed_array_receiver(target, typed_array_value('Uint8Array', items))
	return object_value({
		'read':    number_value(written * 2)
		'written': number_value(written)
	})
}

fn (mut runtime Runtime) uint8_array_set_from_base64(target Expr, base Value, args []Expr) !Value {
	if args.len == 0 {
		return error('Uint8Array.setFromBase64 requires a string')
	}
	source := to_js_string(runtime.eval_expr(args[0])!)
	values := uint8_values_from_base64(source)!
	mut items := base.items.clone()
	written := if values.len < items.len { values.len } else { items.len }
	for index in 0 .. written {
		items[index] = values[index]
	}
	runtime.assign_typed_array_receiver(target, typed_array_value('Uint8Array', items))
	return object_value({
		'read':    number_value(source.len)
		'written': number_value(written)
	})
}

fn uint8_values_from_base64(text string) ![]Value {
	clean := base64_clean(text)
	if clean.len % 4 != 0 {
		return error('Uint8Array invalid base64 length')
	}
	mut values := []Value{cap: clean.len / 4 * 3}
	for index := 0; index < clean.len; index += 4 {
		a := base64_digit_value(clean[index]) or { return error('Uint8Array invalid base64 digit') }
		b := base64_digit_value(clean[index + 1]) or { return error('Uint8Array invalid base64 digit') }
		c_pad := clean[index + 2] == `=`
		d_pad := clean[index + 3] == `=`
		c := if c_pad { 0 } else { base64_digit_value(clean[index + 2]) or { return error('Uint8Array invalid base64 digit') } }
		d := if d_pad { 0 } else { base64_digit_value(clean[index + 3]) or { return error('Uint8Array invalid base64 digit') } }
		values << number_value(f64((a * 4) | (b / 16)))
		if !c_pad {
			values << number_value(f64(((b & 0x0f) * 16) | (c / 4)))
		}
		if !d_pad {
			values << number_value(f64(((c & 0x03) * 64) | d))
		}
	}
	return values
}

fn base64_clean(text string) string {
	mut out := []u8{cap: text.len}
	for ch in text {
		if ch in [` `, `\n`, `\r`, `\t`] {
			continue
		}
		out << ch
	}
	return out.bytestr()
}

fn base64_digit_value(ch u8) ?int {
	if ch >= `A` && ch <= `Z` {
		return int(ch - `A`)
	}
	if ch >= `a` && ch <= `z` {
		return int(ch - `a`) + 26
	}
	if ch >= `0` && ch <= `9` {
		return int(ch - `0`) + 52
	}
	if ch == `+` {
		return 62
	}
	if ch == `/` {
		return 63
	}
	return none
}

fn hex_digit_value(ch u8) ?int {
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

fn hex_char(value int) u8 {
	return '0123456789abcdef'[value & 0xf]
}
