module veloscript_core

import strings

const regexp_annex_b_get_prefix = 'RegExp.annexB.get.'
const regexp_annex_b_set_prefix = 'RegExp.annexB.set.'
const regexp_species_getter_native = 'RegExp.Symbol.species.get'

fn builtin_regexp_constructor() Value {
	mut hidden := {
		'escape':    regexp_escape_static_function()
		'prototype': builtin_regexp_prototype_reference()
	}
	hidden[accessor_get_key(symbol_species_property_key)] = regexp_species_getter()
	return global_native_function('RegExp').with_hidden_static_methods(hidden)
}

fn regexp_constructor_is_lazy(value Value) bool {
	return value.kind == .native_func && value.text == 'Global.RegExp'
}

fn regexp_constructor_property_value(key string) Value {
	if key == accessor_get_key(symbol_species_property_key) {
		return regexp_species_getter()
	}
	if key == 'escape' {
		return regexp_escape_static_function()
	}
	if key.starts_with(accessor_get_prefix) {
		visible := accessor_visible_key(key)
		if visible in regexp_annex_b_accessor_names() {
			return regexp_annex_b_accessor_function(regexp_annex_b_get_prefix, visible)
		}
	}
	if key.starts_with(accessor_set_prefix) {
		visible := accessor_visible_key(key)
		if visible == 'input' || visible == '$_' {
			return regexp_annex_b_accessor_function(regexp_annex_b_set_prefix, visible)
		}
	}
	return undefined_value()
}

fn regexp_constructor_has_property(key string) bool {
	return key == symbol_species_property_key || key == 'escape'
		|| key in regexp_annex_b_accessor_names()
		|| regexp_constructor_property_value(key).kind != .undefined
}

fn regexp_escape_static_function() Value {
	return static_native_function('RegExp', 'escape')
}

fn regexp_species_getter() Value {
	return function_with_metadata(native_function_value(regexp_species_getter_native, 0),
		'get [Symbol.species]', 0)
}

fn regexp_constructor_species_key(value Value, key string) bool {
	return regexp_constructor_virtual_species_key(value, key)
		&& !stored_own_property_exists(value, key) && !lazy_own_property_deleted(value, key)
}

fn regexp_constructor_virtual_species_key(value Value, key string) bool {
	return regexp_constructor_is_lazy(value) && key == symbol_species_property_key
}

fn builtin_regexp_prototype_object() Value {
	return builtin_object_with_identity({}, {
		'compile':                          regexp_prototype_native_function('compile', 2)
		'exec':                             regexp_prototype_native_function('exec', 1)
		'test':                             regexp_prototype_native_function('test', 1)
		'toString':                         regexp_prototype_native_function('toString', 0)
		property_key(symbol_match_value()): regexp_prototype_native_function('[Symbol.match]', 1)
		'flags':                            regexp_accessor_placeholder('flags')
		'dotAll':                           regexp_accessor_placeholder('dotAll')
		'global':                           regexp_accessor_placeholder('global')
		'hasIndices':                       regexp_accessor_placeholder('hasIndices')
		'ignoreCase':                       regexp_accessor_placeholder('ignoreCase')
		'multiline':                        regexp_accessor_placeholder('multiline')
		'source':                           regexp_accessor_placeholder('source')
		'sticky':                           regexp_accessor_placeholder('sticky')
		'unicode':                          regexp_accessor_placeholder('unicode')
		'unicodeSets':                      regexp_accessor_placeholder('unicodeSets')
	}, 'RegExp', 'RegExp.prototype')
}

fn builtin_regexp_prototype_reference() Value {
	return builtin_object_with_identity({}, {}, 'RegExp', 'RegExp.prototype')
}

fn regexp_prototype_is_reference(value Value) bool {
	if value.kind != .object || value.text != 'RegExp' {
		return false
	}
	identity := object_identity(value) or { return false }
	return identity == 'object:RegExp.prototype'
}

fn regexp_prototype_method_names() []string {
	return ['compile', 'exec', 'test', 'toString']
}

fn regexp_prototype_placeholder_names() []string {
	return ['flags', 'dotAll', 'global', 'hasIndices', 'ignoreCase', 'multiline', 'source', 'sticky',
		'unicode', 'unicodeSets']
}

fn regexp_prototype_property_names() []string {
	mut names := regexp_prototype_method_names()
	names << regexp_prototype_placeholder_names()
	return names
}

fn regexp_prototype_symbol_property_names() []string {
	return [property_key(symbol_match_value())]
}

fn regexp_prototype_reference_property_value(value Value, key string) Value {
	if !regexp_prototype_is_reference(value) {
		return undefined_value()
	}
	if is_regexp_prototype_method_name(key) {
		return regexp_prototype_member_value(key)
	}
	if key == property_key(symbol_match_value()) {
		return regexp_prototype_native_function('[Symbol.match]', 1)
	}
	if is_regexp_prototype_placeholder_name(key) {
		return regexp_accessor_placeholder(key)
	}
	return undefined_value()
}

fn regexp_prototype_reference_has_property(value Value, key string) bool {
	return regexp_prototype_reference_property_value(value, key).kind != .undefined
}

fn regexp_prototype_member_value(name string) Value {
	return match name {
		'compile' { regexp_prototype_native_function('compile', 2) }
		'exec' { regexp_prototype_native_function('exec', 1) }
		'test' { regexp_prototype_native_function('test', 1) }
		'toString' { regexp_prototype_native_function('toString', 0) }
		'[Symbol.match]' { regexp_prototype_native_function('[Symbol.match]', 1) }
		else { undefined_value() }
	}
}

fn is_regexp_prototype_method_name(name string) bool {
	return match name {
		'compile', 'exec', 'test', 'toString', '[Symbol.match]' { true }
		else { false }
	}
}

fn is_regexp_prototype_placeholder_name(name string) bool {
	return match name {
		'dotAll', 'flags', 'global', 'hasIndices', 'ignoreCase', 'multiline', 'source', 'sticky',
		'unicode', 'unicodeSets' {
			true
		}
		else {
			false
		}
	}
}

fn (runtime Runtime) current_regexp_prototype_property(name string) Value {
	if name in regexp_prototype_placeholder_names() {
		return undefined_value()
	}
	prototype := runtime.current_constructor_prototype('RegExp', builtin_regexp_prototype_object())
	return object_property_lookup(prototype, name)
}

fn regexp_accessor_placeholder(name string) Value {
	return string_value(name)
}

fn regexp_prototype_native_function(name string, length int) Value {
	return regexp_prototype_native_function_for_realm(regexp_default_realm, name, length)
}

fn regexp_prototype_native_function_for_realm(realm string, name string, length int) Value {
	prefix := if realm == regexp_other_realm {
		'OtherRealm.RegExp.prototype'
	} else {
		'RegExp.prototype'
	}
	return function_with_metadata(native_function_value('${prefix}.${name}', 0), name, length)
}

fn is_regexp_prototype_native(name string) bool {
	return name.starts_with('RegExp.prototype.') || name.starts_with('OtherRealm.RegExp.prototype.')
}

fn regexp_annex_b_accessor_names() []string {
	return ['input', '$_', 'lastMatch', '$&', 'lastParen', '$+', 'leftContext', '$`', 'rightContext',
		"$'", '$1', '$2', '$3', '$4', '$5', '$6', '$7', '$8', '$9']
}

fn regexp_annex_b_accessor_function(prefix string, key string) Value {
	return function_with_metadata(native_function_value('${prefix}${key}', 0), if prefix == regexp_annex_b_get_prefix {
		'get ${key}'
	} else {
		'set ${key}'
	}, 0)
}

fn is_regexp_annex_b_accessor_native(name string) bool {
	return name.starts_with(regexp_annex_b_get_prefix)
		|| name.starts_with(regexp_annex_b_set_prefix)
}

fn (mut runtime Runtime) call_regexp_annex_b_accessor(func Value, receiver Value, values []Value) !Value {
	if receiver.kind != .native_func || receiver.text != 'Global.RegExp' {
		return runtime.throw_type_error('RegExp Annex B accessor receiver must be RegExp')
	}
	if func.text.starts_with(regexp_annex_b_set_prefix) {
		return values[0] or { undefined_value() }
	}
	return string_value('')
}

fn regexp_escape_pattern(text string) string {
	units := utf16_code_units(text)
	mut out := strings.new_builder(runtime_saturating_product(units.len, 6,
		runtime_join_builder_max_capacity))
	mut index := 0
	mut point_index := 0
	for index < units.len {
		code_point, width := regexp_escape_code_point_at(units, index)
		code_units := units[index..index + width]
		if point_index == 0 && is_regexp_escape_alnum(code_point) {
			out.write_string(regexp_hex_escape(code_point))
		} else {
			out.write_string(regexp_escape_code_point(code_point, code_units))
		}
		index += width
		point_index++
	}
	return out.str()
}

fn regexp_escape_code_point_at(units []f64, index int) (int, int) {
	first := int(units[index])
	if is_high_surrogate(first) && index + 1 < units.len {
		second := int(units[index + 1])
		if is_low_surrogate(second) {
			return ((first - 0xd800) * 0x400) + (second - 0xdc00) + 0x10000, 2
		}
	}
	return first, 1
}

fn regexp_escape_code_point(code int, units []f64) string {
	if is_regexp_escape_syntax(code) {
		return '\\' + u8(code).ascii_str()
	}
	if escaped := regexp_named_control_escape(code) {
		return escaped
	}
	if is_regexp_escape_punctuator(code) || is_regexp_escape_whitespace_or_lineterminator(code)
		|| is_high_surrogate(code) || is_low_surrogate(code) {
		if code <= 0xff {
			return regexp_hex_escape(code)
		}
		return regexp_unicode_escape_units(units)
	}
	return string_from_utf16_units(units)
}

fn is_regexp_escape_alnum(ch int) bool {
	return (ch >= `0` && ch <= `9`) || (ch >= `A` && ch <= `Z`) || (ch >= `a` && ch <= `z`)
}

fn is_regexp_escape_syntax(ch int) bool {
	return ch == `^` || ch == `$` || ch == `\\` || ch == `.` || ch == `*` || ch == `+` || ch == `?`
		|| ch == `(` || ch == `)` || ch == `[` || ch == `]` || ch == `{` || ch == `}` || ch == `|`
		|| ch == `/`
}

fn is_regexp_escape_punctuator(ch int) bool {
	return ch == `,` || ch == `-` || ch == `=` || ch == `<` || ch == `>` || ch == `#` || ch == `&`
		|| ch == `!` || ch == `%` || ch == `:` || ch == `;` || ch == `@` || ch == `~` || ch == `'`
		|| ch == `"` || ch == 0x60
}

fn is_regexp_escape_whitespace_or_lineterminator(ch int) bool {
	return match ch {
		0x0009, 0x000a, 0x000b, 0x000c, 0x000d, 0x0020, 0x00a0, 0x1680, 0x2028, 0x2029, 0x202f,
		0x205f, 0x3000, 0xfeff {
			true
		}
		else {
			ch >= 0x2000 && ch <= 0x200a
		}
	}
}

fn regexp_named_control_escape(ch int) ?string {
	return match int(ch) {
		0x09 { '\\t' }
		0x0a { '\\n' }
		0x0b { '\\v' }
		0x0c { '\\f' }
		0x0d { '\\r' }
		else { none }
	}
}

fn regexp_control_escape(ch int) string {
	return regexp_named_control_escape(ch) or { regexp_hex_escape(ch) }
}

fn regexp_hex_escape(ch int) string {
	hex := '0123456789abcdef'
	return '\\x' + hex[(ch >> 4) & 0xf].ascii_str() + hex[ch & 0xf].ascii_str()
}

fn regexp_unicode_escape_units(units []f64) string {
	mut out := strings.new_builder(runtime_saturating_product(units.len, 6,
		runtime_join_builder_max_capacity))
	for unit in units {
		out.write_string(regexp_unicode_escape(int(unit)))
	}
	return out.str()
}

fn regexp_unicode_escape(ch int) string {
	hex := '0123456789abcdef'
	return '\\u' + hex[(ch >> 12) & 0xf].ascii_str() + hex[(ch >> 8) & 0xf].ascii_str() +
		hex[(ch >> 4) & 0xf].ascii_str() + hex[ch & 0xf].ascii_str()
}
