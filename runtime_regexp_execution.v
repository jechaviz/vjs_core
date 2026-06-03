module veloscript_core

import regex.pcre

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
	runtime.assign_name(receiver.value,
		runtime.regexp_value_preserve_identity(base, regexp_with_last_index(base, last_index)))
}

fn compile_regexp(base Value) !pcre.Regex {
	compiled := regexp_compiled_pattern(base.text, base.flags)!
	return pcre.compile(compiled) or { return error('RegExp compile ${err.msg()}') }
}
