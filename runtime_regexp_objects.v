module veloscript_core

const regexp_legacy_get_prefix = 'RegExp.legacy.get.'
const regexp_legacy_set_prefix = 'RegExp.legacy.set.'

fn builtin_regexp_constructor() Value {
	mut hidden := {
		'escape':    static_native_function('RegExp', 'escape')
		'prototype': builtin_regexp_prototype_object()
	}
	for key in regexp_legacy_accessor_names() {
		hidden[accessor_get_key(key)] =
			regexp_legacy_accessor_function(regexp_legacy_get_prefix, key)
		if key == 'input' || key == '$_' {
			hidden[accessor_set_key(key)] =
				regexp_legacy_accessor_function(regexp_legacy_set_prefix, key)
		}
	}
	return global_native_function('RegExp').with_hidden_static_methods(hidden)
}

fn builtin_regexp_prototype_object() Value {
	return builtin_object_with_identity({}, {
		'compile':     regexp_prototype_native_function('compile', 2)
		'exec':        regexp_prototype_native_function('exec', 1)
		'test':        regexp_prototype_native_function('test', 1)
		'toString':    regexp_prototype_native_function('toString', 0)
		'flags':       regexp_accessor_placeholder('flags')
		'dotAll':      regexp_accessor_placeholder('dotAll')
		'global':      regexp_accessor_placeholder('global')
		'hasIndices':  regexp_accessor_placeholder('hasIndices')
		'ignoreCase':  regexp_accessor_placeholder('ignoreCase')
		'multiline':   regexp_accessor_placeholder('multiline')
		'source':      regexp_accessor_placeholder('source')
		'sticky':      regexp_accessor_placeholder('sticky')
		'unicode':     regexp_accessor_placeholder('unicode')
		'unicodeSets': regexp_accessor_placeholder('unicodeSets')
	}, 'RegExp', 'RegExp.prototype')
}

fn regexp_prototype_member_value(name string) Value {
	return match name {
		'compile' { regexp_prototype_native_function('compile', 2) }
		'exec' { regexp_prototype_native_function('exec', 1) }
		'test' { regexp_prototype_native_function('test', 1) }
		'toString' { regexp_prototype_native_function('toString', 0) }
		else { undefined_value() }
	}
}

fn (runtime Runtime) current_regexp_prototype_property(name string) Value {
	prototype := runtime.current_constructor_prototype('RegExp', builtin_regexp_prototype_object())
	return prototype.fields[name] or { undefined_value() }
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

fn regexp_legacy_accessor_names() []string {
	return ['input', '$_', 'lastMatch', '$&', 'lastParen', '$+', 'leftContext', '$`', 'rightContext',
		"$'", '$1', '$2', '$3', '$4', '$5', '$6', '$7', '$8', '$9']
}

fn regexp_legacy_accessor_function(prefix string, key string) Value {
	return function_with_metadata(native_function_value('${prefix}${key}', 0), if prefix == regexp_legacy_get_prefix {
		'get ${key}'
	} else {
		'set ${key}'
	}, 0)
}

fn is_regexp_legacy_accessor_native(name string) bool {
	return name.starts_with(regexp_legacy_get_prefix) || name.starts_with(regexp_legacy_set_prefix)
}

fn (mut runtime Runtime) call_regexp_legacy_accessor(func Value, receiver Value, values []Value) !Value {
	if receiver.kind != .native_func || receiver.text != 'Global.RegExp' {
		return runtime.throw_type_error('RegExp legacy accessor receiver must be RegExp')
	}
	if func.text.starts_with(regexp_legacy_set_prefix) {
		return values[0] or { undefined_value() }
	}
	return string_value('')
}

fn regexp_escape_pattern(text string) string {
	mut out := ''
	for index, ch in text {
		if index == 0 && is_regexp_escape_alnum(ch) {
			out += regexp_hex_escape(ch)
		} else if is_regexp_escape_syntax(ch) {
			out += '\\' + ch.ascii_str()
		} else if is_regexp_escape_punctuator(ch) || ch == ` ` || ch < 0x20 || ch == 0x7f {
			out += regexp_control_escape(ch)
		} else {
			out += ch.ascii_str()
		}
	}
	return out
}

fn is_regexp_escape_alnum(ch u8) bool {
	return (ch >= `0` && ch <= `9`) || (ch >= `A` && ch <= `Z`) || (ch >= `a` && ch <= `z`)
}

fn is_regexp_escape_syntax(ch u8) bool {
	return ch == `^` || ch == `$` || ch == `\\` || ch == `.` || ch == `*` || ch == `+` || ch == `?`
		|| ch == `(` || ch == `)` || ch == `[` || ch == `]` || ch == `{` || ch == `}` || ch == `|`
		|| ch == `/`
}

fn is_regexp_escape_punctuator(ch u8) bool {
	return ch == `,` || ch == `-` || ch == `=` || ch == `<` || ch == `>` || ch == `#` || ch == `&`
		|| ch == `!` || ch == `%` || ch == `:` || ch == `;` || ch == `@` || ch == `~` || ch == `'`
		|| ch == `"` || ch == 0x60
}

fn regexp_control_escape(ch u8) string {
	return match int(ch) {
		0x0c { '\\f' }
		0x0a { '\\n' }
		0x0d { '\\r' }
		0x09 { '\\t' }
		0x0b { '\\v' }
		else { regexp_hex_escape(ch) }
	}
}

fn regexp_hex_escape(ch u8) string {
	hex := '0123456789abcdef'
	return '\\x' + hex[(ch >> 4) & 0xf].ascii_str() + hex[ch & 0xf].ascii_str()
}
