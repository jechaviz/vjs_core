module veloscript_core

import strings

const runtime_template_cache_limit = 128
const runtime_template_cache_compact_head = runtime_template_cache_limit

struct TemplateParts {
	strings     []string
	expressions []string
}

fn (mut runtime Runtime) template(expr Expr) !Value {
	return string_value(runtime.expand_template(expr.value)!)
}

fn (mut runtime Runtime) expand_template(raw string) !string {
	parts := runtime.cached_template_parts(raw)!
	mut out := strings.new_builder(raw.len)
	for index, text in parts.strings {
		if index > 0 {
			source := parts.expressions[index - 1]
			out.write_string(runtime.to_js_string_value(runtime.eval_template_expr(source)!)!)
		}
		out.write_string(text)
	}
	return out.str()
}

fn (mut runtime Runtime) tagged_template(expr Expr) !Value {
	if expr.args.len == 0 {
		return error('tagged template target missing')
	}
	parts := runtime.cached_template_parts(expr.value)!
	tag_args := runtime.tagged_template_args(parts)!
	target, this_arg := runtime.tagged_template_call_target(expr.args[0])!
	if target.kind == .func || target.kind == .native_func {
		return runtime.call_callable_value(target, tag_args, this_arg)
	}
	return runtime.throw_type_error('tagged template target is not callable')
}

fn (mut runtime Runtime) tagged_template_args(parts TemplateParts) ![]Value {
	mut args := [runtime.template_strings_array(parts.strings)]
	for source in parts.expressions {
		args << runtime.eval_template_expr(source)!
	}
	return args
}

fn (mut runtime Runtime) template_strings_array(values []string) Value {
	items := string_values_owned(values)
	raw := runtime.array_value(items)
	mut fields := map[string]Value{}
	fields['raw'] = raw
	mut hidden := map[string]Value{}
	hidden[descriptor_writable_key('raw')] = bool_value(false)
	hidden[descriptor_configurable_key('raw')] = bool_value(false)
	hidden[descriptor_enumerable_key('raw')] = bool_value(false)
	return value_with_own_properties(runtime.array_value(items), fields, hidden)
}

fn (mut runtime Runtime) tagged_template_call_target(target Expr) !(Value, Value) {
	if target.kind == .member || target.kind == .optional_member {
		base := runtime.eval_expr(target.args[0])!
		if base.is_nullish() && target.kind == .optional_member {
			return undefined_value(), undefined_value()
		}
		return runtime.read_member(base, target.value)!, base
	}
	if target.kind == .index || target.kind == .optional_index {
		base := runtime.eval_expr(target.args[0])!
		if base.is_nullish() && target.kind == .optional_index {
			return undefined_value(), undefined_value()
		}
		key := runtime.eval_expr(target.args[1])!
		return runtime.read_index(base, key)!, base
	}
	return runtime.eval_expr(target)!, undefined_value()
}

fn template_parts(raw string) !TemplateParts {
	mut literal_parts := []string{}
	mut expressions := []string{}
	mut current := strings.new_builder(raw.len)
	mut index := 0
	for index < raw.len {
		if index + 1 < raw.len && raw[index] == `$` && raw[index + 1] == `{` {
			raw_expr, next := read_template_expression_raw(raw, index)!
			literal_parts << current.str()
			current = strings.new_builder(raw.len - next)
			expressions << raw_expr[2..raw_expr.len - 1].trim_space()
			index = next
			continue
		}
		current.write_string(raw[index].ascii_str())
		index++
	}
	literal_parts << current.str()
	return TemplateParts{
		strings:     literal_parts
		expressions: expressions
	}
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
	runtime.cache_template_expr(source, expr)
	return runtime.eval_expr(expr)
}

fn (mut runtime Runtime) cache_template_expr(source string, expr Expr) {
	if runtime.template_expr_cache.len >= runtime_template_cache_limit {
		runtime.evict_oldest_template_expr_cache_entry()
	}
	runtime.template_expr_cache[source] = expr
	runtime.template_expr_cache_order << source
}

fn (mut runtime Runtime) evict_oldest_template_expr_cache_entry() {
	if runtime.template_expr_cache_order.len == 0
		|| runtime.template_expr_cache_head >= runtime.template_expr_cache_order.len {
		runtime.template_expr_cache = map[string]Expr{}
		runtime.template_expr_cache_head = 0
		return
	}
	key := runtime.template_expr_cache_order[runtime.template_expr_cache_head]
	runtime.template_expr_cache_head++
	runtime.template_expr_cache.delete(key)
	runtime.compact_template_expr_cache_order()
}

fn (mut runtime Runtime) compact_template_expr_cache_order() {
	if runtime.template_expr_cache_head < runtime_template_cache_compact_head {
		return
	}
	if runtime.template_expr_cache_head >= runtime.template_expr_cache_order.len {
		runtime.template_expr_cache_order = []string{cap: runtime_template_cache_limit}
		runtime.template_expr_cache_head = 0
		return
	}
	runtime.template_expr_cache_order =
		runtime.template_expr_cache_order[runtime.template_expr_cache_head..].clone()
	runtime.template_expr_cache_head = 0
}

fn (mut runtime Runtime) cached_template_parts(raw string) !TemplateParts {
	if cached := runtime.template_parts_cache[raw] {
		return cached
	}
	parts := template_parts(raw)!
	runtime.cache_template_parts(raw, parts)
	return parts
}

fn (mut runtime Runtime) cache_template_parts(raw string, parts TemplateParts) {
	if runtime.template_parts_cache.len >= runtime_template_cache_limit {
		runtime.evict_oldest_template_parts_cache_entry()
	}
	runtime.template_parts_cache[raw] = parts
	runtime.template_parts_cache_order << raw
}

fn (mut runtime Runtime) evict_oldest_template_parts_cache_entry() {
	if runtime.template_parts_cache_order.len == 0
		|| runtime.template_parts_cache_head >= runtime.template_parts_cache_order.len {
		runtime.template_parts_cache = map[string]TemplateParts{}
		runtime.template_parts_cache_head = 0
		return
	}
	key := runtime.template_parts_cache_order[runtime.template_parts_cache_head]
	runtime.template_parts_cache_head++
	runtime.template_parts_cache.delete(key)
	runtime.compact_template_parts_cache_order()
}

fn (mut runtime Runtime) compact_template_parts_cache_order() {
	if runtime.template_parts_cache_head < runtime_template_cache_compact_head {
		return
	}
	if runtime.template_parts_cache_head >= runtime.template_parts_cache_order.len {
		runtime.template_parts_cache_order = []string{cap: runtime_template_cache_limit}
		runtime.template_parts_cache_head = 0
		return
	}
	runtime.template_parts_cache_order =
		runtime.template_parts_cache_order[runtime.template_parts_cache_head..].clone()
	runtime.template_parts_cache_head = 0
}
