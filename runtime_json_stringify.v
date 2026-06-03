module veloscript_core

import strings

struct JsonStringifyContext {
	gap               string
	property_list     []string
	has_property_list bool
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
	mut seen_keys := map[string]bool{}
	mut has_property_list := false
	if replacer.kind == .array {
		has_property_list = true
		for item in replacer.items {
			key := json_replacer_key(item) or { continue }
			json_append_unique_key(mut property_list, mut seen_keys, key)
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

fn json_append_unique_key(mut keys []string, mut seen map[string]bool, key string) {
	if seen[key] {
		return
	}
	seen[key] = true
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
	mut out := strings.new_builder(2 + value.items.len * 4)
	out.write_u8(`[`)
	for index, item in value.items {
		encoded := json_encode(item, true, context, depth + 1)!
		if context.gap == '' {
			if index > 0 {
				out.write_u8(`,`)
			}
			out.write_string(encoded)
		} else {
			if index == 0 {
				out.write_u8(`\n`)
			} else {
				out.write_string(',\n')
			}
			json_write_indent(mut out, context, depth + 1)
			out.write_string(encoded)
		}
	}
	if context.gap == '' {
		out.write_u8(`]`)
		return out.str()
	}
	if value.items.len == 0 {
		return '[]'
	}
	out.write_u8(`\n`)
	json_write_indent(mut out, context, depth)
	out.write_u8(`]`)
	return out.str()
}

fn json_object(value Value, context JsonStringifyContext, depth int) !string {
	keys := json_object_keys(value, context)
	mut out := strings.new_builder(2 + keys.len * 8)
	out.write_u8(`{`)
	mut wrote := false
	for key in keys {
		item := value.fields[key]
		if item.kind == .undefined || item.kind == .func || item.kind == .native_func
			|| item.kind == .symbol {
			continue
		}
		encoded := json_encode(item, false, context, depth + 1)!
		quoted_key := json_quote(key)
		if context.gap == '' {
			if wrote {
				out.write_u8(`,`)
			}
			out.write_string(quoted_key)
			out.write_u8(`:`)
			out.write_string(encoded)
		} else {
			if !wrote {
				out.write_u8(`\n`)
			} else {
				out.write_string(',\n')
			}
			json_write_indent(mut out, context, depth + 1)
			out.write_string(quoted_key)
			out.write_string(': ')
			out.write_string(encoded)
		}
		wrote = true
	}
	if context.gap == '' {
		out.write_u8(`}`)
		return out.str()
	}
	if !wrote {
		return '{}'
	}
	out.write_u8(`\n`)
	json_write_indent(mut out, context, depth)
	out.write_u8(`}`)
	return out.str()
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
	mut keys := []string{cap: value.fields.len}
	for key, _ in value.fields {
		keys << key
	}
	keys.sort()
	return keys
}

fn json_write_indent(mut out strings.Builder, context JsonStringifyContext, depth int) {
	for _ in 0 .. depth {
		out.write_string(context.gap)
	}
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
					json_write_unicode_escape(mut out, int(ch))
				} else {
					out.write_u8(ch)
				}
			}
		}
	}
	out.write_u8(`"`)
	return out.str()
}

fn json_write_unicode_escape(mut out strings.Builder, code int) {
	hex := '0123456789abcdef'
	out.write_string('\\u')
	out.write_u8(hex[(code >> 12) & 0xf])
	out.write_u8(hex[(code >> 8) & 0xf])
	out.write_u8(hex[(code >> 4) & 0xf])
	out.write_u8(hex[code & 0xf])
}
