module veloscript_core

const json_raw_brand_key = '__veloscript_json_raw__'

fn (mut runtime Runtime) call_json_static(name string, args []Expr) !Value {
	return runtime.call_json_static_values(name, runtime.eval_argument_values(args)!)
}

fn (mut runtime Runtime) call_json_static_values(name string, values []Value) !Value {
	match name {
		'parse' {
			return runtime.json_parse_values(values)
		}
		'stringify' {
			if values.len == 0 {
				return undefined_value()
			}
			replacer := if values.len > 1 { values[1] } else { undefined_value() }
			space := if values.len > 2 { values[2] } else { undefined_value() }
			return runtime.stringify_json_value(values[0], replacer, space)!
		}
		'rawJSON' {
			input := if values.len > 0 { values[0] } else { undefined_value() }
			raw := runtime.to_js_string_value(input)!
			if runtime.throwing {
				return undefined_value()
			}
			return runtime.json_raw_value(raw)
		}
		'isRawJSON' {
			value := if values.len > 0 { values[0] } else { undefined_value() }
			return bool_value(is_json_raw_value(value))
		}
		else {
			return error('unsupported JSON.${name}')
		}
	}
}

fn (mut runtime Runtime) json_raw_value(raw string) !Value {
	if raw == '' || json_raw_text_has_illegal_boundary(raw) {
		return runtime.throw_syntax_error('JSON.rawJSON invalid raw JSON boundary')
	}
	parsed := parse_json_value(raw) or {
		return runtime.throw_syntax_error('JSON.rawJSON ${err.msg()}')
	}
	if parsed.kind == .object || parsed.kind == .array {
		return runtime.throw_syntax_error('JSON.rawJSON requires primitive JSON text')
	}
	return object_value_with_hidden({
		'rawJSON': string_value(raw)
	}, {
		json_raw_brand_key: bool_value(true)
	}, 'JSONRaw')
}

fn is_json_raw_value(value Value) bool {
	return value.kind == .object && value.text == 'JSONRaw'
		&& object_property_lookup(value, json_raw_brand_key).truthy()
}

fn json_raw_text_has_illegal_boundary(raw string) bool {
	return json_raw_boundary_char_is_illegal(raw[0])
		|| json_raw_boundary_char_is_illegal(raw[raw.len - 1])
}

fn json_raw_boundary_char_is_illegal(ch u8) bool {
	return ch == `\t` || ch == `\n` || ch == `\r` || ch == ` `
}
