module veloscript_core

import regex.pcre

const regexp_no_match_error = 'RegExp no match'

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
	return regexp_value(pattern, flags)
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
	return regexp_value(pattern, flags)
}

fn regexp_compiled_pattern(pattern string, flags string) !string {
	compiled_flags := regexp_compiled_flags(flags)!
	if compiled_flags == '' {
		return pattern
	}
	return '(?${compiled_flags})${pattern}'
}

fn validate_regexp_flags(flags string) ! {
	mut seen := map[u8]bool{}
	for flag in flags {
		if flag !in [`g`, `i`, `m`, `s`] {
			return error('unsupported RegExp flag ${flag.ascii_str()}')
		}
		if seen[flag] {
			return error('duplicate RegExp flag ${flag.ascii_str()}')
		}
		seen[flag] = true
	}
}

fn regexp_compiled_flags(flags string) !string {
	validate_regexp_flags(flags)!
	mut compiled := ''
	for flag in flags {
		if flag != `g` {
			compiled += flag.ascii_str()
		}
	}
	return compiled
}

fn (mut runtime Runtime) call_regexp_member(name string, base Value, args []Expr, receiver Expr) !Value {
	match name {
		'test' {
			if args.len == 0 {
				return bool_value(false)
			}
			text := runtime.eval_expr(args[0])!.display()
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
			if args.len == 0 {
				return null_value()
			}
			text := runtime.eval_expr(args[0])!.display()
			matched := runtime.regexp_exec_match(base, receiver, text) or {
				if err.msg() == regexp_no_match_error {
					return null_value()
				}
				return err
			}
			mut items := [string_value(matched.text)]
			for group in matched.groups {
				items << string_value(group)
			}
			return array_value(items)
		}
		'toString' {
			return string_value(base.display())
		}
		else {
			return error('unsupported RegExp.prototype.${name}')
		}
	}
}

fn (mut runtime Runtime) regexp_exec_match(base Value, receiver Expr, text string) !pcre.Match {
	re := compile_regexp(base)!
	matched := if base.flags.contains('g') {
		re.find_from(text, regexp_last_index(base)) or {
			runtime.write_regexp_last_index(receiver, base, 0)
			return error(regexp_no_match_error)
		}
	} else {
		re.find(text) or { return error(regexp_no_match_error) }
	}
	if base.flags.contains('g') {
		runtime.write_regexp_last_index(receiver, base, matched.end)
	}
	return matched
}

fn regexp_last_index(base Value) int {
	if base.number != base.number || base.number < 0 {
		return 0
	}
	return int(base.number)
}

fn (mut runtime Runtime) write_regexp_last_index(receiver Expr, base Value, last_index int) {
	if receiver.kind != .identifier {
		return
	}
	runtime.assign_name(receiver.value, regexp_with_last_index(base, last_index))
}

fn regexp_with_last_index(base Value, last_index int) Value {
	return Value{
		kind:   .regexp
		text:   base.text
		flags:  base.flags
		number: last_index
	}
}

fn compile_regexp(base Value) !pcre.Regex {
	compiled := regexp_compiled_pattern(base.text, base.flags)!
	return pcre.compile(compiled) or { return error('RegExp compile ${err.msg()}') }
}
