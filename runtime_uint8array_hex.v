module veloscript_core

fn uint8_array_from_hex_value(text string) !Value {
	return typed_array_value('Uint8Array', uint8_values_from_hex(text)!)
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
