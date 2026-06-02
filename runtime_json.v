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

struct JsonStringifyContext {
	gap               string
	property_list     []string
	has_property_list bool
}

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
			return stringify_json_value(values[0], replacer, space)!
		}
		'rawJSON' {
			if values.len == 0 {
				return error('JSON.rawJSON requires an argument')
			}
			return json_raw_value(to_js_string(values[0]))!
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

fn json_raw_value(raw string) !Value {
	parsed := parse_json_value(raw) or { return error('JSON.rawJSON ${err.msg()}') }
	if parsed.kind == .object || parsed.kind == .array {
		return error('JSON.rawJSON requires primitive JSON text')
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

fn stringify_json_value(value Value, replacer Value, space Value) !Value {
	if value.kind == .undefined || value.kind == .func || value.kind == .native_func
		|| value.kind == .symbol {
		return undefined_value()
	}
	context := json_stringify_context(replacer, space)
	return string_value(json_encode(value, false, context, 0)!)
}

fn json_stringify_context(replacer Value, space Value) JsonStringifyContext {
	mut property_list := []string{}
	mut has_property_list := false
	if replacer.kind == .array {
		has_property_list = true
		for item in replacer.items {
			key := json_replacer_key(item) or { continue }
			json_append_unique_key(mut property_list, key)
		}
	}
	return JsonStringifyContext{
		gap:               json_gap(space)
		property_list:     property_list
		has_property_list: has_property_list
	}
}

fn json_replacer_key(value Value) ?string {
	return match value.kind {
		.str { value.text }
		.number { value.display() }
		else { none }
	}
}

fn json_append_unique_key(mut keys []string, key string) {
	if key in keys {
		return
	}
	keys << key
}

fn json_gap(value Value) string {
	match value.kind {
		.number {
			if !is_finite_number(value.number) || value.number <= 0 {
				return ''
			}
			count := if value.number > 10 { 10 } else { int(value.number) }
			return repeat_ascii(' ', count)
		}
		.str {
			if value.text.len > 10 {
				return value.text[..10]
			}
			return value.text
		}
		else {
			return ''
		}
	}
}

fn repeat_ascii(text string, count int) string {
	if count <= 0 || text == '' {
		return ''
	}
	mut out := strings.new_builder(text.len * count)
	for _ in 0 .. count {
		out.write_string(text)
	}
	return out.str()
}

fn json_encode(value Value, in_array bool, context JsonStringifyContext, depth int) !string {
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
		.proxy {
			json_object(proxy_target(value), context, depth)!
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
			if is_finite_number(value.number) {
				value.display()
			} else {
				'null'
			}
		}
		.bigint {
			error('JSON.stringify cannot serialize BigInt')
		}
		.str {
			json_quote(value.text)
		}
		.date {
			if is_finite_number(value.number) {
				json_quote(date_iso_string(value.number))
			} else {
				'null'
			}
		}
		.array {
			json_array(value, context, depth)!
		}
		.object {
			if is_json_raw_value(value) {
				return object_property_lookup(value, 'rawJSON').text
			}
			json_object(value, context, depth)!
		}
	}
}

fn json_array(value Value, context JsonStringifyContext, depth int) !string {
	mut parts := []string{cap: value.items.len}
	for item in value.items {
		encoded := json_encode(item, true, context, depth + 1)!
		if context.gap == '' {
			parts << encoded
		} else {
			parts << json_indent(context, depth + 1) + encoded
		}
	}
	if context.gap == '' {
		return '[' + parts.join(',') + ']'
	}
	if parts.len == 0 {
		return '[]'
	}
	return '[\n' + parts.join(',\n') + '\n' + json_indent(context, depth) + ']'
}

fn json_object(value Value, context JsonStringifyContext, depth int) !string {
	keys := json_object_keys(value, context)
	mut parts := []string{}
	for key in keys {
		item := value.fields[key]
		if item.kind == .undefined || item.kind == .func || item.kind == .native_func
			|| item.kind == .symbol {
			continue
		}
		encoded := json_encode(item, false, context, depth + 1)!
		if context.gap == '' {
			parts << '${json_quote(key)}:${encoded}'
		} else {
			parts << '${json_indent(context, depth + 1)}${json_quote(key)}: ${encoded}'
		}
	}
	if context.gap == '' {
		return '{' + parts.join(',') + '}'
	}
	if parts.len == 0 {
		return '{}'
	}
	return '{\n' + parts.join(',\n') + '\n' + json_indent(context, depth) + '}'
}

fn json_object_keys(value Value, context JsonStringifyContext) []string {
	if context.has_property_list {
		mut keys := []string{}
		for key in context.property_list {
			if _ := value.fields[key] {
				keys << key
			}
		}
		return keys
	}
	mut keys := value.fields.keys()
	keys.sort()
	return keys
}

fn json_indent(context JsonStringifyContext, depth int) string {
	return repeat_ascii(context.gap, depth)
}

fn json_quote(text string) string {
	mut out := strings.new_builder(text.len + 2)
	out.write_u8(`"`)
	for ch in text {
		match ch {
			`"` {
				out.write_string('\\"')
			}
			`\\` {
				out.write_string('\\\\')
			}
			u8(8) {
				out.write_string('\\b')
			}
			u8(12) {
				out.write_string('\\f')
			}
			`\n` {
				out.write_string('\\n')
			}
			`\r` {
				out.write_string('\\r')
			}
			`\t` {
				out.write_string('\\t')
			}
			else {
				if ch < 0x20 {
					out.write_string(json_unicode_escape(int(ch)))
				} else {
					out.write_u8(ch)
				}
			}
		}
	}
	out.write_u8(`"`)
	return out.str()
}

fn json_unicode_escape(code int) string {
	hex := '0123456789abcdef'
	return '\\u' + hex[(code >> 12) & 0xf].ascii_str() + hex[(code >> 8) & 0xf].ascii_str() +
		hex[(code >> 4) & 0xf].ascii_str() + hex[code & 0xf].ascii_str()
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
