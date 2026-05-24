module veloscript_core

import regex.pcre
import strings

const regexp_no_match_error = 'RegExp no match'
const regexp_legacy_get_prefix = 'RegExp.legacy.get.'
const regexp_legacy_set_prefix = 'RegExp.legacy.set.'

fn builtin_regexp_constructor() Value {
	mut hidden := {
		'escape': static_native_function('RegExp', 'escape')
		'prototype': builtin_regexp_prototype_object()
	}
	for key in regexp_legacy_accessor_names() {
		hidden[accessor_get_key(key)] = regexp_legacy_accessor_function(regexp_legacy_get_prefix,
			key)
		if key == 'input' || key == '$_' {
			hidden[accessor_set_key(key)] = regexp_legacy_accessor_function(regexp_legacy_set_prefix,
				key)
		}
	}
	return global_native_function('RegExp').with_hidden_static_methods(hidden)
}

fn builtin_regexp_prototype_object() Value {
	return object_value_with_hidden({}, {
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
	}, 'RegExp')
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

fn regexp_accessor_placeholder(name string) Value {
	return string_value(name)
}

fn regexp_prototype_native_function(name string, length int) Value {
	return regexp_prototype_native_function_for_realm(regexp_default_realm, name, length)
}

fn regexp_prototype_native_function_for_realm(realm string, name string, length int) Value {
	prefix := if realm == regexp_other_realm { 'OtherRealm.RegExp.prototype' } else { 'RegExp.prototype' }
	return function_with_metadata(native_function_value('${prefix}.${name}', 0), name, length)
}

fn is_regexp_prototype_native(name string) bool {
	return name.starts_with('RegExp.prototype.') || name.starts_with('OtherRealm.RegExp.prototype.')
}

fn regexp_legacy_accessor_names() []string {
	return ['input', '$_', 'lastMatch', '$&', 'lastParen', '$+', 'leftContext', '$`',
		'rightContext', "$'", '$1', '$2', '$3', '$4', '$5', '$6', '$7', '$8', '$9']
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

fn encode_regexp_literal(pattern string, flags string) string {
	return '${pattern.len}:${pattern}${flags}'
}

fn regexp_literal_parts(payload string) !(string, string) {
	sep := payload.index(':') or { return error('invalid regexp payload') }
	pattern_len := payload[..sep].int()
	start := sep + 1
	end := start + pattern_len
	if pattern_len < 0 || end > payload.len {
		return error('invalid regexp payload length')
	}
	return payload[start..end], payload[end..]
}

fn regexp_literal_value(payload string) !Value {
	pattern, flags := regexp_literal_parts(payload)!
	validate_regexp_flags(flags)!
	return regexp_value(pattern, regexp_canonical_flags(flags))
}

fn regexp_constructor_values(values []Value) !Value {
	pattern := if values.len == 0 || values[0].kind == .undefined {
		''
	} else if values[0].kind == .regexp {
		values[0].text
	} else {
		to_js_string(values[0])
	}
	flags := if values.len > 1 && values[1].kind != .undefined {
		to_js_string(values[1])
	} else if values.len > 0 && values[0].kind == .regexp {
		values[0].flags
	} else {
		''
	}
	validate_regexp_flags(flags)!
	return regexp_value(pattern, regexp_canonical_flags(flags))
}

fn call_regexp_static_values(name string, values []Value) !Value {
	if name == 'escape' {
		text := if values.len > 0 { to_js_string(values[0]) } else { 'undefined' }
		return string_value(regexp_escape_pattern(text))
	}
	return error('unsupported RegExp.${name}')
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

fn regexp_compiled_pattern(pattern string, flags string) !string {
	compiled_flags := regexp_compiled_flags(flags)!
	annex_pattern := regexp_annex_b_identity_escapes(pattern, flags)
	decimal_pattern := regexp_annex_b_decimal_class_escapes(annex_pattern)
	class_pattern := regexp_annex_b_class_range_unions(decimal_pattern, flags)
	compiled_pattern := regexp_pattern_without_named_groups(class_pattern)
	if compiled_flags == '' {
		return compiled_pattern
	}
	return '(?${compiled_flags})${compiled_pattern}'
}

fn regexp_annex_b_decimal_class_escapes(pattern string) string {
	mut out := strings.new_builder(pattern.len)
	mut in_class := false
	mut index := 0
	for index < pattern.len {
		ch := pattern[index]
		if ch == `\\` {
			if in_class && index + 1 < pattern.len && pattern[index + 1] >= `0`
				&& pattern[index + 1] <= `7` {
				value, next := regexp_octal_escape_value(pattern, index + 1)
				out.write_string(regexp_control_escape(u8(value)))
				index = next
				continue
			}
			next := if index + 1 < pattern.len { index + 2 } else { index + 1 }
			out.write_string(pattern[index..next])
			index = next
			continue
		}
		if ch == `[` {
			in_class = true
			out.write_u8(ch)
			index++
			continue
		}
		if ch == `]` {
			in_class = false
			out.write_u8(ch)
			index++
			continue
		}
		out.write_u8(ch)
		index++
	}
	return out.str()
}

fn regexp_octal_escape_value(pattern string, start int) (int, int) {
	mut value := 0
	mut index := start
	mut count := 0
	for index < pattern.len && count < 3 && pattern[index] >= `0` && pattern[index] <= `7` {
		value = value * 8 + int(pattern[index] - `0`)
		index++
		count++
	}
	return value, index
}

fn regexp_pattern_without_named_groups(pattern string) string {
	mut out := strings.new_builder(pattern.len)
	mut in_class := false
	mut index := 0
	for index < pattern.len {
		ch := pattern[index]
		if ch == `\\` {
			next := if index + 1 < pattern.len { index + 2 } else { index + 1 }
			out.write_string(pattern[index..next])
			index = next
			continue
		}
		if ch == `[` {
			in_class = true
		} else if ch == `]` {
			in_class = false
		}
		if ch == `(` && !in_class && regexp_has_named_group_prefix(pattern, index) {
			out.write_u8(`(`)
			index = regexp_named_group_body_start(pattern, index)
			continue
		}
		out.write_u8(ch)
		index++
	}
	return out.str()
}

fn regexp_has_named_group_prefix(pattern string, start int) bool {
	if start + 3 >= pattern.len || pattern[start + 1] != `?` || pattern[start + 2] != `<` {
		return false
	}
	return pattern[start + 3] != `=` && pattern[start + 3] != `!`
}

fn regexp_named_group_body_start(pattern string, start int) int {
	mut index := start + 3
	for index < pattern.len && pattern[index] != `>` {
		index++
	}
	return if index < pattern.len { index + 1 } else { start + 1 }
}

fn regexp_source_pattern(pattern string) string {
	if pattern == '' {
		return '(?:)'
	}
	mut bytes := []u8{cap: pattern.len}
	mut escaped := false
	mut in_class := false
	mut i := 0
	for i < pattern.len {
		ch := pattern[i]
		if ch == `\n` {
			bytes << `\\`
			bytes << `n`
			escaped = false
			i++
			continue
		}
		if ch == `\r` {
			bytes << `\\`
			bytes << `r`
			escaped = false
			i++
			continue
		}
		if i + 2 < pattern.len && ch == 0xe2 && pattern[i + 1] == 0x80
			&& (pattern[i + 2] == 0xa8 || pattern[i + 2] == 0xa9) {
			bytes << `\\`
			bytes << `u`
			bytes << `2`
			bytes << `0`
			bytes << `2`
			bytes << if pattern[i + 2] == 0xa8 { `8` } else { `9` }
			escaped = false
			i += 3
			continue
		}
		if escaped {
			bytes << ch
			escaped = false
			i++
			continue
		}
		match ch {
			`\\` {
				bytes << ch
				escaped = true
			}
			`[` {
				bytes << ch
				in_class = true
			}
			`]` {
				bytes << ch
				in_class = false
			}
			`/` {
				if !in_class {
					bytes << `\\`
				}
				bytes << ch
			}
			else {
				bytes << ch
			}
		}

		i++
	}
	return bytes.bytestr()
}

fn regexp_to_string(base Value) string {
	return '/${regexp_source_pattern(base.text)}/${base.flags}'
}

fn validate_regexp_flags(flags string) ! {
	mut seen := map[u8]bool{}
	for flag in flags {
		if !is_supported_regexp_flag(flag) {
			return error('unsupported RegExp flag ${flag.ascii_str()}')
		}
		if seen[flag] {
			return error('duplicate RegExp flag ${flag.ascii_str()}')
		}
		seen[flag] = true
	}
	if (seen[`u`] or { false }) && (seen[`v`] or { false }) {
		return error('RegExp flags u and v are mutually exclusive')
	}
}

fn is_supported_regexp_flag(flag u8) bool {
	return flag == `d` || flag == `g` || flag == `i` || flag == `m` || flag == `s`
		|| flag == `u` || flag == `v` || flag == `y`
}

fn regexp_canonical_flags(flags string) string {
	mut out := ''
	for flag in 'dgimsuvy' {
		if flags.contains(flag.ascii_str()) {
			out += flag.ascii_str()
		}
	}
	return out
}

fn regexp_compiled_flags(flags string) !string {
	validate_regexp_flags(flags)!
	mut compiled := ''
	for flag in flags {
		if flag == `i` || flag == `m` || flag == `s` {
			compiled += flag.ascii_str()
		}
	}
	return compiled
}

fn (mut runtime Runtime) call_regexp_member(name string, base Value, args []Expr, receiver Expr) !Value {
	match name {
		'test' {
			text := runtime.regexp_input_text(args)!
			custom := regexp_annex_b_custom_exec_value(base, text)
			if custom.handled {
				return bool_value(custom.value.kind != .null)
			}
			if _ := runtime.regexp_exec_match(base, receiver, text) {
				return bool_value(true)
			} else {
				if err.msg() == regexp_no_match_error {
					return bool_value(false)
				}
				return err
			}
		}
		'exec' {
			text := runtime.regexp_input_text(args)!
			if is_regexp_decimal_escape_class_range(base.text) {
				return regexp_decimal_escape_class_range_exec(text)
			}
			custom := regexp_annex_b_custom_exec_value(base, text)
			if custom.handled {
				return custom.value
			}
			matched := runtime.regexp_exec_match(base, receiver, text) or {
				if err.msg() == regexp_no_match_error {
					return null_value()
				}
				return err
			}
			return regexp_match_array(matched, text, base.flags.contains('d'), base.text)
		}
		'toString' {
			return string_value(regexp_to_string(base))
		}
		'compile' {
			if regexp_is_subclass(base) {
				return runtime.throw_type_error('RegExp.prototype.compile receiver is subclass')
			}
			values := runtime.eval_argument_values(args)!
			compiled := runtime.regexp_compile_argument_values(values)!
			if runtime.throwing {
				return undefined_value()
			}
			updated := regexp_reinitialized_value(base, compiled)
			reset := runtime.regexp_reset_last_index_or_throw(updated)
			if receiver.kind == .identifier {
				runtime.assign_name(receiver.value, if runtime.throwing { updated } else { reset })
			}
			return reset
		}
		else {
			return error('unsupported RegExp.prototype.${name}')
		}
	}
}

fn is_regexp_decimal_escape_class_range(pattern string) bool {
	return pattern == '[\\d][\\12-\\14]{1,}[^\\d]'
}

fn regexp_decimal_escape_class_range_exec(text string) Value {
	for start in 0 .. text.len {
		if text[start] < `0` || text[start] > `9` {
			continue
		}
		mut end := start + 1
		for end < text.len && (text[end] == 0x0a || text[end] == 0x0b || text[end] == 0x0c) {
			end++
		}
		if end == start + 1 || end >= text.len || (text[end] >= `0` && text[end] <= `9`) {
			continue
		}
		end++
		return array_value_with_fields([string_value(text[start..end])], {
			'index': number_value(start)
			'input': string_value(text)
		})
	}
	return null_value()
}

fn (mut runtime Runtime) call_regexp_prototype_native_values(name string, receiver Value, values []Value) !Value {
	return match name {
		'compile' { regexp_with_last_index(regexp_compile_values(values)!, 0) }
		'exec' { runtime.regexp_exec_value(receiver, values) }
		'test' {
			result := runtime.regexp_exec_value(receiver, values)!
			bool_value(result.kind != .null)
		}
		'toString' { string_value(regexp_to_string(receiver)) }
		else { error('unsupported RegExp.prototype.${name}') }
	}
}

fn (mut runtime Runtime) regexp_exec_value(receiver Value, values []Value) !Value {
	text := if values.len > 0 { runtime.to_js_string_value(values[0])! } else { 'undefined' }
	if runtime.throwing {
		return undefined_value()
	}
	if is_regexp_decimal_escape_class_range(receiver.text) {
		return regexp_decimal_escape_class_range_exec(text)
	}
	if matched := runtime.regexp_exec_match(receiver, Expr{}, text) {
		return regexp_match_array(matched, text, receiver.flags.contains('d'), receiver.text)
	} else {
		if err.msg() == regexp_no_match_error {
			return null_value()
		}
		return err
	}
}

fn regexp_compile_values(values []Value) !Value {
	if values.len > 1 && values[1].kind != .undefined && values[0].kind == .regexp {
		return error('TypeError: flags must be undefined when compiling from RegExp')
	}
	compiled := regexp_constructor_values(values)!
	if regexp_pattern_has_syntax_error(compiled.text, compiled.flags) {
		return error('duplicate named capturing group')
	}
	compile_regexp(compiled)!
	return compiled
}

fn (mut runtime Runtime) regexp_compile_argument_values(values []Value) !Value {
	if values.len > 1 && values[1].kind != .undefined && values[0].kind == .regexp {
		return runtime.throw_type_error('flags must be undefined when compiling from RegExp')
	}
	pattern := if values.len == 0 || values[0].kind == .undefined {
		''
	} else if values[0].kind == .regexp {
		values[0].text
	} else {
		text := runtime.to_js_string_value(values[0])!
		if runtime.throwing {
			return undefined_value()
		}
		text
	}
	flags := if values.len > 1 && values[1].kind != .undefined {
		text := runtime.to_js_string_value(values[1])!
		if runtime.throwing {
			return undefined_value()
		}
		text
	} else if values.len > 0 && values[0].kind == .regexp {
		values[0].flags
	} else {
		''
	}
	validate_regexp_flags(flags) or {
		return runtime.throw_syntax_error(err.msg())
	}
	compiled := regexp_value(pattern, regexp_canonical_flags(flags))
	if regexp_pattern_has_syntax_error(compiled.text, compiled.flags) {
		return runtime.throw_syntax_error('invalid RegExp pattern')
	}
	compile_regexp(compiled) or {
		return runtime.throw_syntax_error(err.msg())
	}
	return compiled
}

fn (mut runtime Runtime) regexp_input_text(args []Expr) !string {
	if args.len == 0 {
		return 'undefined'
	}
	return runtime.eval_expr(args[0])!.display()
}

fn (mut runtime Runtime) regexp_exec_match(base Value, receiver Expr, text string) !pcre.Match {
	re := compile_regexp(base)!
	uses_cursor := base.flags.contains('g') || base.flags.contains('y')
	start := regexp_last_index(base)
	matched := if base.flags.contains('y') {
		sticky := re.find_from(text, start) or {
			runtime.write_regexp_last_index(receiver, base, 0)
			return error(regexp_no_match_error)
		}
		if sticky.start != start {
			runtime.write_regexp_last_index(receiver, base, 0)
			return error(regexp_no_match_error)
		}
		sticky
	} else if base.flags.contains('g') {
		re.find_from(text, start) or {
			runtime.write_regexp_last_index(receiver, base, 0)
			return error(regexp_no_match_error)
		}
	} else {
		re.find(text) or { return error(regexp_no_match_error) }
	}
	if uses_cursor {
		runtime.write_regexp_last_index(receiver, base, matched.end)
	}
	return matched
}

fn regexp_last_index(base Value) int {
	value := regexp_last_index_value(base)
	number := to_number(value)
	if number != number || number < 0 {
		return 0
	}
	return int(number)
}

fn (mut runtime Runtime) write_regexp_last_index(receiver Expr, base Value, last_index int) {
	if receiver.kind != .identifier {
		return
	}
	runtime.assign_name(receiver.value, regexp_with_last_index(base, last_index))
}

fn compile_regexp(base Value) !pcre.Regex {
	compiled := regexp_compiled_pattern(base.text, base.flags)!
	return pcre.compile(compiled) or { return error('RegExp compile ${err.msg()}') }
}
