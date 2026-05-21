module veloscript_core

struct JsonParser {
	text string
mut:
	index int
}

fn (mut runtime Runtime) call_json_static(name string, args []Expr) !Value {
	return call_json_static_values(name, runtime.eval_argument_values(args)!)
}

fn call_json_static_values(name string, values []Value) !Value {
	match name {
		'parse' {
			if values.len == 0 {
				return error('JSON.parse requires an argument')
			}
			return parse_json_value(values[0].display()) or {
				return error('JSON.parse ${err.msg()}')
			}
		}
		'stringify' {
			if values.len == 0 {
				return undefined_value()
			}
			return stringify_json_value(values[0])!
		}
		else {
			return error('unsupported JSON.${name}')
		}
	}
}

fn parse_json_value(source string) !Value {
	mut parser := JsonParser{
		text: source
	}
	value := parser.parse_value()!
	parser.skip_ws()
	if !parser.done() {
		return error('unexpected JSON token at ${parser.index}')
	}
	return value
}

fn (mut parser JsonParser) parse_value() !Value {
	parser.skip_ws()
	if parser.done() {
		return error('unexpected end of JSON input')
	}
	ch := parser.text[parser.index]
	if ch == `"` {
		return string_value(parser.parse_string()!)
	}
	if ch == `{` {
		return parser.parse_object()
	}
	if ch == `[` {
		return parser.parse_array()
	}
	if parser.match_literal('true') {
		return bool_value(true)
	}
	if parser.match_literal('false') {
		return bool_value(false)
	}
	if parser.match_literal('null') {
		return null_value()
	}
	if ch == `-` || (ch >= `0` && ch <= `9`) {
		return parser.parse_number()
	}
	return error('unsupported JSON value at ${parser.index}')
}

fn (mut parser JsonParser) parse_object() !Value {
	parser.index++
	parser.skip_ws()
	mut fields := map[string]Value{}
	if parser.consume_if(`}`) {
		return object_value(fields)
	}
	for {
		parser.skip_ws()
		if parser.done() || parser.text[parser.index] != `"` {
			return error('expected JSON object key at ${parser.index}')
		}
		key := parser.parse_string()!
		parser.skip_ws()
		parser.consume(`:`)!
		fields[key] = parser.parse_value()!
		parser.skip_ws()
		if parser.consume_if(`}`) {
			break
		}
		parser.consume(`,`)!
	}
	return object_value(fields)
}

fn (mut parser JsonParser) parse_array() !Value {
	parser.index++
	parser.skip_ws()
	mut items := []Value{}
	if parser.consume_if(`]`) {
		return array_value(items)
	}
	for {
		items << parser.parse_value()!
		parser.skip_ws()
		if parser.consume_if(`]`) {
			break
		}
		parser.consume(`,`)!
	}
	return array_value(items)
}

fn (mut parser JsonParser) parse_string() !string {
	parser.consume(`"`)!
	mut bytes := []u8{}
	for !parser.done() {
		ch := parser.text[parser.index]
		parser.index++
		if ch == `"` {
			return bytes.bytestr()
		}
		if ch == `\\` {
			if parser.done() {
				return error('unterminated JSON escape at ${parser.index}')
			}
			escaped := parser.text[parser.index]
			parser.index++
			bytes << match escaped {
				`"` { `"` }
				`\\` { `\\` }
				`/` { `/` }
				`b` { u8(8) }
				`f` { u8(12) }
				`n` { `\n` }
				`r` { `\r` }
				`t` { `\t` }
				else { return error('unsupported JSON escape at ${parser.index - 1}') }
			}

			continue
		}
		bytes << ch
	}
	return error('unterminated JSON string')
}

fn (mut parser JsonParser) parse_number() !Value {
	start := parser.index
	if parser.consume_if(`-`) {
		if parser.done() {
			return error('invalid JSON number at ${start}')
		}
	}
	parser.consume_digits()
	if parser.consume_if(`.`) {
		parser.consume_digits()
	}
	if !parser.done() && (parser.text[parser.index] == `e` || parser.text[parser.index] == `E`) {
		parser.index++
		if !parser.done() && (parser.text[parser.index] == `+` || parser.text[parser.index] == `-`) {
			parser.index++
		}
		parser.consume_digits()
	}
	return number_value(parser.text[start..parser.index].f64())
}

fn (mut parser JsonParser) consume_digits() {
	for !parser.done() && parser.text[parser.index] >= `0` && parser.text[parser.index] <= `9` {
		parser.index++
	}
}

fn stringify_json_value(value Value) !Value {
	if value.kind == .undefined || value.kind == .func || value.kind == .native_func
		|| value.kind == .symbol {
		return undefined_value()
	}
	return string_value(json_encode(value, false)!)
}

fn json_encode(value Value, in_array bool) !string {
	return match value.kind {
		.undefined, .func, .native_func, .symbol, .regexp, .dom_node, .class_list {
			if in_array {
				'null'
			} else {
				'undefined'
			}
		}
		.set, .map, .promise {
			'{}'
		}
		.null {
			'null'
		}
		.boolean {
			if value.boolean {
				'true'
			} else {
				'false'
			}
		}
		.number {
			value.text
		}
		.bigint {
			error('JSON.stringify cannot serialize BigInt')
		}
		.str {
			json_quote(value.text)
		}
		.date {
			json_quote(date_iso_string(value.number))
		}
		.array {
			json_array(value)!
		}
		.object {
			json_object(value)!
		}
	}
}

fn json_array(value Value) !string {
	mut parts := []string{cap: value.items.len}
	for item in value.items {
		parts << json_encode(item, true)!
	}
	return '[' + parts.join(',') + ']'
}

fn json_object(value Value) !string {
	mut keys := value.fields.keys()
	keys.sort()
	mut parts := []string{}
	for key in keys {
		item := value.fields[key]
		if item.kind == .undefined || item.kind == .func || item.kind == .native_func
			|| item.kind == .symbol {
			continue
		}
		parts << '${json_quote(key)}:${json_encode(item, false)!}'
	}
	return '{' + parts.join(',') + '}'
}

fn json_quote(text string) string {
	mut out := '"'
	for ch in text {
		out += match ch {
			`"` { '\\"' }
			`\\` { '\\\\' }
			`\n` { '\\n' }
			`\r` { '\\r' }
			`\t` { '\\t' }
			else { ch.ascii_str() }
		}
	}
	return out + '"'
}

fn (mut parser JsonParser) match_literal(literal string) bool {
	if parser.index + literal.len <= parser.text.len
		&& parser.text[parser.index..parser.index + literal.len] == literal {
		parser.index += literal.len
		return true
	}
	return false
}

fn (mut parser JsonParser) consume(expected u8) ! {
	if parser.done() || parser.text[parser.index] != expected {
		return error('expected JSON `${expected.ascii_str()}` at ${parser.index}')
	}
	parser.index++
}

fn (mut parser JsonParser) consume_if(expected u8) bool {
	if parser.done() || parser.text[parser.index] != expected {
		return false
	}
	parser.index++
	return true
}

fn (mut parser JsonParser) skip_ws() {
	for !parser.done() && parser.text[parser.index] <= ` ` {
		parser.index++
	}
}

fn (parser JsonParser) done() bool {
	return parser.index >= parser.text.len
}
