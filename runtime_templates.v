module veloscript_core

import strings

fn (mut runtime Runtime) template(expr Expr) !Value {
	return string_value(runtime.expand_template(expr.value)!)
}

fn (mut runtime Runtime) expand_template(raw string) !string {
	mut out := strings.new_builder(raw.len)
	mut index := 0
	for index < raw.len {
		if index + 1 < raw.len && raw[index] == `$` && raw[index + 1] == `{` {
			end := template_expression_end(raw, index + 2)!
			source := raw[index + 2..end].trim_space()
			out.write_string(runtime.eval_template_expr(source)!.display())
			index = end + 1
			continue
		}
		out.write_string(raw[index].ascii_str())
		index++
	}
	return out.str()
}

fn template_expression_end(raw string, start int) !int {
	mut depth := 1
	mut index := start
	for index < raw.len {
		if raw[index] == `{` {
			depth++
		} else if raw[index] == `}` {
			depth--
			if depth == 0 {
				return index
			}
		}
		index++
	}
	return error('unterminated template expression')
}

fn (mut runtime Runtime) eval_template_expr(source string) !Value {
	if source == '' {
		return error('empty template expression')
	}
	if cached := runtime.template_expr_cache[source] {
		return runtime.eval_expr(cached)
	}
	program := parse(source)!
	if program.stmts.len != 1 || program.stmts[0].kind != .expr {
		return error('template expression must be an expression')
	}
	expr := program.stmts[0].value
	runtime.template_expr_cache[source] = expr
	return runtime.eval_expr(expr)
}
