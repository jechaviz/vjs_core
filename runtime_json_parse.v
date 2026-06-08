module veloscript_core

import strings

struct JsonParser {
	text string
mut:
	index       int
	last_source string
}

struct JsonParsedValue {
	value  Value
	source string
}

fn parse_json_value(source string) !Value {
	return parse_json_value_with_source(source)!.value
}

fn parse_json_value_with_source(source string) !JsonParsedValue {
	mut parser := JsonParser{
		text: source
	}
	value := parser.parse_value()!
	parsed_source := parser.last_source
	parser.skip_ws()
	if !parser.done() {
		return error('unexpected JSON token at ${parser.index}')
	}
	return JsonParsedValue{
		value:  value
		source: parsed_source
	}
}

fn (mut parser JsonParser) parse_value() !Value {
	parser.skip_ws()
	if parser.done() {
		return error('unexpected end of JSON input')
	}
	start := parser.index
	ch := parser.text[parser.index]
	value := if ch == `"` {
		string_value(parser.parse_string()!)
	} else if ch == `{` {
		parser.parse_object()!
	} else if ch == `[` {
		parser.parse_array()!
	} else if parser.match_literal('true') {
		bool_value(true)
	} else if parser.match_literal('false') {
		bool_value(false)
	} else if parser.match_literal('null') {
		null_value()
	} else if ch == `-` || (ch >= `0` && ch <= `9`) {
		parser.parse_number()!
	} else {
		return error('unsupported JSON value at ${parser.index}')
	}
	parser.last_source = parser.text[start..parser.index]
	return value
}

fn (mut parser JsonParser) parse_object() !Value {
	parser.index++
	parser.skip_ws()
	mut fields := map[string]Value{}
	mut hidden := map[string]Value{}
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
		hidden[json_parse_source_key(key)] = string_value(parser.last_source)
		parser.skip_ws()
		if parser.consume_if(`}`) {
			break
		}
		parser.consume(`,`)!
	}
	return object_value_with_hidden(fields, hidden, '')
}

fn (mut parser JsonParser) parse_array() !Value {
	parser.index++
	parser.skip_ws()
	mut items := []Value{}
	mut hidden := map[string]Value{}
	if parser.consume_if(`]`) {
		return array_value(items)
	}
	for {
		items << parser.parse_value()!
		hidden[json_parse_source_key((items.len - 1).str())] = string_value(parser.last_source)
		parser.skip_ws()
		if parser.consume_if(`]`) {
			break
		}
		parser.consume(`,`)!
	}
	mut value := array_value(items)
	for key, source in hidden {
		value.hidden[key] = source
	}
	return value
}

fn (mut parser JsonParser) parse_string() !string {
	parser.consume(`"`)!
	start := parser.index
	mut segment_start := start
	mut out := strings.new_builder(parser.text.len - start)
	for !parser.done() {
		ch := parser.text[parser.index]
		if ch == `"` {
			if out.len == 0 {
				value := parser.text[start..parser.index]
				parser.index++
				return value
			}
			out.write_string(parser.text[segment_start..parser.index])
			parser.index++
			return out.str()
		}
		if ch == `\\` {
			out.write_string(parser.text[segment_start..parser.index])
			parser.index++
			out.write_string(parser.parse_string_escape()!)
			segment_start = parser.index
			continue
		}
		if ch < 0x20 {
			return error('unescaped JSON control character at ${parser.index}')
		}
		parser.index++
	}
	return error('unterminated JSON string')
}

fn (mut parser JsonParser) parse_string_escape() !string {
	if parser.done() {
		return error('unterminated JSON escape at ${parser.index}')
	}
	escaped := parser.text[parser.index]
	parser.index++
	return match escaped {
		`"` { '"' }
		`\\` { '\\' }
		`/` { '/' }
		`b` { u8(8).ascii_str() }
		`f` { u8(12).ascii_str() }
		`n` { '\n' }
		`r` { '\r' }
		`t` { '\t' }
		`u` { parser.parse_unicode_escape()! }
		else { error('unsupported JSON escape at ${parser.index - 1}') }
	}
}

fn (mut parser JsonParser) parse_unicode_escape() !string {
	code := parser.parse_hex4()!
	if is_high_surrogate(code) && parser.index + 6 <= parser.text.len
		&& parser.text[parser.index] == `\\` && parser.text[parser.index + 1] == `u` {
		start := parser.index
		parser.index += 2
		low := parser.parse_hex4() or {
			parser.index = start
			return utf32_to_str(u32(code))
		}
		if is_low_surrogate(low) {
			return utf32_to_str(u32(((code - 0xd800) * 0x400) + (low - 0xdc00) + 0x10000))
		}
		parser.index = start
	}
	return utf32_to_str(u32(code))
}

fn (mut parser JsonParser) parse_hex4() !int {
	if parser.index + 4 > parser.text.len {
		return error('short JSON unicode escape at ${parser.index}')
	}
	mut code := 0
	for _ in 0 .. 4 {
		digit := json_hex_digit(parser.text[parser.index]) or {
			return error('invalid JSON unicode escape at ${parser.index}')
		}
		code = code * 16 + digit
		parser.index++
	}
	return code
}

fn json_hex_digit(ch u8) ?int {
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

fn (mut parser JsonParser) parse_number() !Value {
	start := parser.index
	if parser.consume_if(`-`) {
		if parser.done() {
			return error('invalid JSON number at ${start}')
		}
	}
	if parser.done() {
		return error('invalid JSON number at ${start}')
	}
	if parser.text[parser.index] == `0` {
		parser.index++
		if !parser.done() && parser.text[parser.index] >= `0` && parser.text[parser.index] <= `9` {
			return error('invalid JSON leading zero at ${parser.index}')
		}
	} else if parser.text[parser.index] >= `1` && parser.text[parser.index] <= `9` {
		parser.consume_digits()
	} else {
		return error('invalid JSON number at ${start}')
	}
	if parser.consume_if(`.`) {
		fraction_start := parser.index
		parser.consume_digits()
		if parser.index == fraction_start {
			return error('invalid JSON fraction at ${parser.index}')
		}
	}
	if !parser.done() && (parser.text[parser.index] == `e` || parser.text[parser.index] == `E`) {
		parser.index++
		if !parser.done() && (parser.text[parser.index] == `+` || parser.text[parser.index] == `-`) {
			parser.index++
		}
		exponent_start := parser.index
		parser.consume_digits()
		if parser.index == exponent_start {
			return error('invalid JSON exponent at ${parser.index}')
		}
	}
	return number_value(parser.text[start..parser.index].f64())
}

fn (mut parser JsonParser) consume_digits() {
	for !parser.done() && parser.text[parser.index] >= `0` && parser.text[parser.index] <= `9` {
		parser.index++
	}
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
	for !parser.done() && json_is_whitespace(parser.text[parser.index]) {
		parser.index++
	}
}

fn json_is_whitespace(ch u8) bool {
	return ch == ` ` || ch == 0x09 || ch == 0x0a || ch == 0x0d
}

fn (parser JsonParser) done() bool {
	return parser.index >= parser.text.len
}
