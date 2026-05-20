module veloscript_core

fn (mut runtime Runtime) call_string_member(name string, base Value, args []Expr) !Value {
	match name {
		'charAt' {
			index := if args.len > 0 { int(runtime.eval_expr(args[0])!.number) } else { 0 }
			if index < 0 || index >= base.text.len {
				return string_value('')
			}
			return string_value(base.text[index].ascii_str())
		}
		'indexOf' {
			needle := if args.len > 0 { runtime.eval_expr(args[0])!.display() } else { 'undefined' }
			start := if args.len > 1 { int(runtime.eval_expr(args[1])!.number) } else { 0 }
			return number_value(string_index_of(base.text, needle, start))
		}
		'includes' {
			needle := if args.len > 0 { runtime.eval_expr(args[0])!.display() } else { 'undefined' }
			start := if args.len > 1 { int(runtime.eval_expr(args[1])!.number) } else { 0 }
			return bool_value(string_index_of(base.text, needle, start) >= 0)
		}
		'startsWith' {
			needle := if args.len > 0 { runtime.eval_expr(args[0])!.display() } else { 'undefined' }
			start := if args.len > 1 { int(runtime.eval_expr(args[1])!.number) } else { 0 }
			return bool_value(string_starts_with(base.text, needle, start))
		}
		'endsWith' {
			needle := if args.len > 0 { runtime.eval_expr(args[0])!.display() } else { 'undefined' }
			end := if args.len > 1 { int(runtime.eval_expr(args[1])!.number) } else { base.text.len }
			return bool_value(string_ends_with(base.text, needle, end))
		}
		'slice' {
			start := if args.len > 0 { int(runtime.eval_expr(args[0])!.number) } else { 0 }
			end := if args.len > 1 { int(runtime.eval_expr(args[1])!.number) } else { base.text.len }
			from := clamp_index(start, base.text.len)
			to := clamp_index(end, base.text.len)
			if to < from {
				return string_value('')
			}
			return string_value(base.text[from..to])
		}
		'split' {
			sep := if args.len > 0 { runtime.eval_expr(args[0])!.display() } else { 'undefined' }
			return array_value(base.text.split(sep).map(string_value(it)))
		}
		'trim' {
			return string_value(base.text.trim_space())
		}
		'toLowerCase' {
			return string_value(base.text.to_lower())
		}
		'toUpperCase' {
			return string_value(base.text.to_upper())
		}
		else {
			return error('unsupported String.prototype.${name}')
		}
	}
}

fn string_index_of(text string, needle string, start int) f64 {
	from := clamp_index(start, text.len)
	if needle == '' {
		return from
	}
	index := text[from..].index(needle) or { return -1.0 }
	return f64(from + index)
}

fn string_starts_with(text string, needle string, start int) bool {
	from := clamp_index(start, text.len)
	return from + needle.len <= text.len && text[from..from + needle.len] == needle
}

fn string_ends_with(text string, needle string, end int) bool {
	to := clamp_index(end, text.len)
	return to - needle.len >= 0 && text[to - needle.len..to] == needle
}
