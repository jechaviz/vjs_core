module vjs_core

import strings

struct JsonStringifyContext {
	gap               string
	property_list     []string
	has_property_list bool
	replacer_function Value
	stack             []string
}

struct JsonSerializedProperty {
	encoded string
	holder  Value
	updated bool
}

struct JsonReplacerKeyResult {
	found bool
	key   string
}

fn (mut runtime Runtime) stringify_json_value(value Value, replacer Value, space Value) !Value {
	context := runtime.json_stringify_context(replacer, space)!
	if runtime.throwing {
		return undefined_value()
	}
	wrapper := runtime.json_stringify_wrapper(value)
	result := runtime.json_serialize_property('', wrapper, false, context, 0)!
	if runtime.throwing || result.encoded == 'undefined' {
		return undefined_value()
	}
	return string_value(result.encoded)
}

fn (mut runtime Runtime) json_stringify_context(replacer Value, space Value) !JsonStringifyContext {
	mut property_list := []string{}
	mut seen_keys := map[string]bool{}
	mut has_property_list := false
	replacer_function := if is_callable(replacer) { replacer } else { undefined_value() }
	if json_stringify_is_array_replacer(replacer) {
		has_property_list = true
		length := runtime.array_like_length_value(replacer)!
		if runtime.throwing {
			return JsonStringifyContext{}
		}
		for index in 0 .. length {
			item := runtime.object_get_property_value(replacer, index.str())!
			if runtime.throwing {
				return JsonStringifyContext{}
			}
			result := runtime.json_replacer_key(item)!
			if runtime.throwing {
				return JsonStringifyContext{}
			}
			if !result.found {
				continue
			}
			json_append_unique_key(mut property_list, mut seen_keys, result.key)
		}
	}
	return JsonStringifyContext{
		gap:               runtime.json_gap(space)!
		property_list:     property_list
		has_property_list: has_property_list
		replacer_function: replacer_function
		stack:             []
	}
}

fn json_context_with_stack(context JsonStringifyContext, stack []string) JsonStringifyContext {
	return JsonStringifyContext{
		gap:               context.gap
		property_list:     context.property_list
		has_property_list: context.has_property_list
		replacer_function: context.replacer_function
		stack:             stack
	}
}

fn (mut runtime Runtime) json_context_enter_value(value Value, context JsonStringifyContext) !JsonStringifyContext {
	identity := value_identity(value) or { return context }
	if identity in context.stack {
		runtime.throw_type_error('Converting circular structure to JSON')
		return context
	}
	mut stack := context.stack.clone()
	stack << identity
	return json_context_with_stack(context, stack)
}

fn json_stringify_is_array_replacer(value Value) bool {
	return value.kind == .array || (value.kind == .proxy && proxy_target(value).kind == .array)
}

fn (mut runtime Runtime) json_replacer_key(value Value) !JsonReplacerKeyResult {
	match value.kind {
		.str {
			return JsonReplacerKeyResult{
				found: true
				key:   value.text
			}
		}
		.number {
			return JsonReplacerKeyResult{
				found: true
				key:   value.display()
			}
		}
		.object {
			if value.text in ['String', 'Number'] {
				key := runtime.to_js_string_value(value)!
				if runtime.throwing {
					return JsonReplacerKeyResult{}
				}
				return JsonReplacerKeyResult{
					found: true
					key:   key
				}
			}
			return JsonReplacerKeyResult{}
		}
		else {
			return JsonReplacerKeyResult{}
		}
	}
}

fn json_append_unique_key(mut keys []string, mut seen map[string]bool, key string) {
	if seen[key] {
		return
	}
	seen[key] = true
	keys << key
}

fn (mut runtime Runtime) json_gap(value Value) !string {
	mut space := value
	if value.kind == .object && value.text in ['Number', 'String'] {
		space = if value.text == 'Number' {
			number_value(runtime.to_number_value(value)!)
		} else {
			string_value(runtime.to_js_string_value(value)!)
		}
		if runtime.throwing {
			return ''
		}
	}
	match space.kind {
		.number {
			if !is_finite_number(space.number) || space.number <= 0 {
				return ''
			}
			count := if space.number > 10 { 10 } else { int(space.number) }
			return repeat_ascii(' ', count)
		}
		.str {
			if space.text.len > 10 {
				return space.text[..10]
			}
			return space.text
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

fn (mut runtime Runtime) json_stringify_wrapper(value Value) Value {
	prototype := runtime.current_constructor_prototype('Object', builtin_object_prototype_object())
	return runtime.object_value_with_identity(object_value_with_prototype({
		'': value
	}, {}, prototype, ''))
}

fn (mut runtime Runtime) json_serialize_property(key string, holder Value, in_array bool, context JsonStringifyContext, depth int) !JsonSerializedProperty {
	runtime.last_property_receiver_updated = false
	runtime.last_property_receiver_value = undefined_value()
	mut value := runtime.object_get_property_value(holder, key)!
	if runtime.throwing {
		return JsonSerializedProperty{}
	}
	value = runtime.json_apply_to_json(value, key)!
	if runtime.throwing {
		return JsonSerializedProperty{}
	}
	mut current_holder := holder
	mut holder_updated := false
	if runtime.last_property_receiver_updated {
		current_holder = runtime.last_property_receiver_value
		holder_updated = true
		runtime.last_property_receiver_updated = false
		runtime.last_property_receiver_value = undefined_value()
	}
	if is_callable(context.replacer_function) {
		value = runtime.call_callable_value_preserving_this_update(context.replacer_function, [
			string_value(key),
			value,
		], current_holder)!
		if runtime.throwing {
			return JsonSerializedProperty{}
		}
	}
	value = runtime.json_unbox_serializable_object(value)!
	if runtime.throwing {
		return JsonSerializedProperty{}
	}
	runtime.last_property_receiver_updated = false
	runtime.last_property_receiver_value = undefined_value()
	encoded := runtime.json_encode(value, in_array, context, depth)!
	runtime.last_property_receiver_updated = false
	runtime.last_property_receiver_value = undefined_value()
	return JsonSerializedProperty{
		encoded: encoded
		holder:  current_holder
		updated: holder_updated
	}
}

fn (mut runtime Runtime) json_apply_to_json(value Value, key string) !Value {
	if !json_value_can_have_to_json(value) {
		return value
	}
	to_json := runtime.object_get_property_value(value, 'toJSON')!
	if runtime.throwing || !is_callable(to_json) {
		return value
	}
	return runtime.call_callable_value_preserving_this_update(to_json, [
		string_value(key),
	], value)
}

fn (mut runtime Runtime) json_unbox_serializable_object(value Value) !Value {
	if value.kind != .object {
		return value
	}
	match value.text {
		'Number' {
			number := runtime.to_number_value(value)!
			if runtime.throwing {
				return undefined_value()
			}
			return number_value(number)
		}
		'String' {
			text := runtime.to_js_string_value(value)!
			if runtime.throwing {
				return undefined_value()
			}
			return string_value(text)
		}
		'Boolean' {
			inner := primitive_wrapper_inner_value(value)
			if inner.kind == .boolean {
				return inner
			}
		}
		'BigInt' {
			inner := primitive_wrapper_inner_value(value)
			if inner.kind == .bigint {
				return inner
			}
		}
		else {}
	}

	return value
}

fn json_value_can_have_to_json(value Value) bool {
	return value.kind in [
		.bigint,
		.object,
		.array,
		.date,
		.regexp,
		.set,
		.map,
		.promise,
		.proxy,
		.func,
		.native_func,
		.dom_node,
		.class_list,
		.dom_style,
	]
}

fn (mut runtime Runtime) json_encode(value Value, in_array bool, context JsonStringifyContext, depth int) !string {
	return match value.kind {
		.undefined, .func, .native_func, .symbol, .dom_node, .class_list, .dom_style, .dom_dataset {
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
			if runtime.is_ecmascript_array_value(value) {
				return runtime.json_array(value, context, depth)!
			}
			runtime.json_object(value, context, depth)!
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
			runtime.throw_type_error('JSON.stringify cannot serialize BigInt')
			''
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
		.regexp {
			runtime.json_object(value, context, depth)!
		}
		.array {
			runtime.json_array(value, context, depth)!
		}
		.object {
			if is_json_raw_value(value) {
				return object_property_lookup(value, 'rawJSON').text
			}
			runtime.json_object(value, context, depth)!
		}
	}
}

fn (mut runtime Runtime) json_array(value Value, context JsonStringifyContext, depth int) !string {
	child_context := runtime.json_context_enter_value(value, context)!
	if runtime.throwing {
		return ''
	}
	length := runtime.array_like_length_value(value)!
	mut out := strings.new_builder(2 + length * 4)
	out.write_u8(`[`)
	mut current := value
	for index in 0 .. length {
		result := runtime.json_serialize_property(index.str(), current, true, child_context,

			depth + 1)!
		if runtime.throwing {
			return ''
		}
		if result.updated {
			current = result.holder
		}
		if child_context.gap == '' {
			if index > 0 {
				out.write_u8(`,`)
			}
			out.write_string(result.encoded)
		} else {
			if index == 0 {
				out.write_u8(`\n`)
			} else {
				out.write_string(',\n')
			}
			json_write_indent(mut out, child_context, depth + 1)
			out.write_string(result.encoded)
		}
	}
	if child_context.gap == '' {
		out.write_u8(`]`)
		return out.str()
	}
	if length == 0 {
		return '[]'
	}
	out.write_u8(`\n`)
	json_write_indent(mut out, child_context, depth)
	out.write_u8(`]`)
	return out.str()
}

fn (mut runtime Runtime) json_object(value Value, context JsonStringifyContext, depth int) !string {
	child_context := runtime.json_context_enter_value(value, context)!
	if runtime.throwing {
		return ''
	}
	keys := runtime.json_object_keys(value, child_context)!
	mut out := strings.new_builder(2 + keys.len * 8)
	out.write_u8(`{`)
	mut wrote := false
	mut current := value
	for key in keys {
		result := runtime.json_serialize_property(key, current, false, child_context, depth + 1)!
		if runtime.throwing {
			return ''
		}
		if result.updated {
			current = result.holder
		}
		if result.encoded == 'undefined' {
			continue
		}
		quoted_key := json_quote(key)
		if child_context.gap == '' {
			if wrote {
				out.write_u8(`,`)
			}
			out.write_string(quoted_key)
			out.write_u8(`:`)
			out.write_string(result.encoded)
		} else {
			if !wrote {
				out.write_u8(`\n`)
			} else {
				out.write_string(',\n')
			}
			json_write_indent(mut out, child_context, depth + 1)
			out.write_string(quoted_key)
			out.write_string(': ')
			out.write_string(result.encoded)
		}
		wrote = true
	}
	if child_context.gap == '' {
		out.write_u8(`}`)
		return out.str()
	}
	if !wrote {
		return '{}'
	}
	out.write_u8(`\n`)
	json_write_indent(mut out, child_context, depth)
	out.write_u8(`}`)
	return out.str()
}

fn (mut runtime Runtime) json_object_keys(value Value, context JsonStringifyContext) ![]string {
	if context.has_property_list {
		return context.property_list.clone()
	}
	if value.kind == .proxy {
		return runtime.json_proxy_object_keys(value)
	}
	all_keys := own_property_names(value)!
	mut keys := []string{cap: all_keys.len}
	for key in all_keys {
		if is_symbol_property_key(key) {
			continue
		}
		property := own_property(value, key)
		if property.exists && property.enumerable {
			keys << key
		}
	}
	return keys
}

fn (mut runtime Runtime) json_proxy_object_keys(value Value) ![]string {
	items := runtime.proxy_object_keys(value)!.items
	mut keys := []string{cap: items.len}
	for item in items {
		if item.kind == .str {
			keys << item.text
		}
	}
	return keys
}

fn json_write_indent(mut out strings.Builder, context JsonStringifyContext, depth int) {
	for _ in 0 .. depth {
		out.write_string(context.gap)
	}
}

fn json_quote(text string) string {
	units := utf16_code_units(text)
	mut out := strings.new_builder(text.len + 2)
	out.write_u8(`"`)
	mut index := 0
	for index < units.len {
		code := int(units[index])
		match code {
			0x22 {
				out.write_string('\\"')
			}
			0x5c {
				out.write_string('\\\\')
			}
			0x08 {
				out.write_string('\\b')
			}
			0x0c {
				out.write_string('\\f')
			}
			0x0a {
				out.write_string('\\n')
			}
			0x0d {
				out.write_string('\\r')
			}
			0x09 {
				out.write_string('\\t')
			}
			else {
				if code < 0x20 {
					json_write_unicode_escape(mut out, code)
				} else if is_high_surrogate(code) {
					if index + 1 < units.len && is_low_surrogate(int(units[index + 1])) {
						out.write_string(string_from_utf16_units(units[index..index + 2]))
						index += 2
						continue
					}
					json_write_unicode_escape(mut out, code)
				} else if is_low_surrogate(code) {
					json_write_unicode_escape(mut out, code)
				} else {
					out.write_string(string_from_utf16_units([units[index]]))
				}
			}
		}

		index++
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
