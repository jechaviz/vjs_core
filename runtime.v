module veloscript_core

import math

struct Scope {
mut:
	values map[string]Value
}

pub struct Runtime {
pub:
	policy RuntimePolicy
	dom    DomSnapshot
mut:
	steps        int
	ops          []DomOp
	scopes       []Scope
	returning    bool
	return_value Value
	call_depth   int
}

pub fn new_runtime(policy RuntimePolicy, dom DomSnapshot) !Runtime {
	if dom.nodes.len > policy.max_dom_nodes {
		return error('dom exceeds policy max_dom_nodes=${policy.max_dom_nodes}')
	}
	return Runtime{
		policy:       policy
		dom:          dom
		return_value: undefined_value()
		scopes:       [
			Scope{
				values: {
					'document':   object_value({
						'title': string_value(dom.title)
					})
					'window':     object_value({})
					'globalThis': object_value({})
					'undefined':  undefined_value()
					'null':       null_value()
					'true':       bool_value(true)
					'false':      bool_value(false)
				}
			},
		]
	}
}

pub fn run(source string, dom DomSnapshot, policy RuntimePolicy) RunResult {
	policy.validate_source(source) or {
		return error_result(err.msg(), ['veloscript.phase=policy'])
	}
	program := parse(source) or { return error_result(err.msg(), ['veloscript.phase=parse']) }
	mut runtime := new_runtime(policy, dom) or {
		return error_result(err.msg(), ['veloscript.phase=runtime'])
	}
	value := runtime.eval_program(program) or {
		return error_result(err.msg(), runtime.diagnostics('runtime'))
	}
	return ok_result(value, runtime.ops, runtime.diagnostics('ok'))
}

fn (mut runtime Runtime) eval_program(program Program) !Value {
	mut last := undefined_value()
	for stmt in program.stmts {
		runtime.tick()!
		last = runtime.eval_stmt(stmt)!
		if runtime.returning {
			return error('return outside function')
		}
	}
	return last
}

fn (mut runtime Runtime) eval_stmt(stmt Stmt) !Value {
	return match stmt.kind {
		.expr {
			runtime.eval_expr(stmt.value)!
		}
		.var_decl {
			value := runtime.eval_expr(stmt.value)!
			runtime.declare(stmt.name, value)
			value
		}
		.assign {
			runtime.assign(stmt.target, runtime.eval_expr(stmt.value)!)!
		}
		.if_stmt {
			if runtime.eval_expr(stmt.value)!.truthy() {
				runtime.eval_block(stmt.body)!
			} else if stmt.else_body.len > 0 {
				runtime.eval_block(stmt.else_body)!
			} else {
				undefined_value()
			}
		}
		.while_stmt {
			runtime.eval_while(stmt)!
		}
		.for_stmt {
			runtime.eval_for(stmt)!
		}
		.return_stmt {
			runtime.eval_return(stmt)!
		}
		.func_decl {
			value := function_value(stmt.params, stmt.body)
			runtime.declare(stmt.name, value)
			value
		}
		.block {
			runtime.eval_block(stmt.body)!
		}
	}
}

fn (mut runtime Runtime) eval_block(body []Stmt) !Value {
	mut last := undefined_value()
	for child in body {
		runtime.tick()!
		last = runtime.eval_stmt(child)!
		if runtime.returning {
			break
		}
	}
	return last
}

fn (mut runtime Runtime) eval_while(stmt Stmt) !Value {
	mut last := undefined_value()
	for runtime.eval_expr(stmt.value)!.truthy() {
		last = runtime.eval_block(stmt.body)!
		if runtime.returning {
			break
		}
	}
	return last
}

fn (mut runtime Runtime) eval_for(stmt Stmt) !Value {
	mut last := undefined_value()
	for init in stmt.init {
		runtime.tick()!
		last = runtime.eval_stmt(init)!
	}
	for stmt.value.kind == .empty || runtime.eval_expr(stmt.value)!.truthy() {
		last = runtime.eval_block(stmt.body)!
		if runtime.returning {
			break
		}
		for post in stmt.post {
			runtime.tick()!
			last = runtime.eval_stmt(post)!
		}
	}
	return last
}

fn (mut runtime Runtime) eval_return(stmt Stmt) !Value {
	if runtime.call_depth == 0 {
		return error('return outside function')
	}
	value := if stmt.value.kind == .empty {
		undefined_value()
	} else {
		runtime.eval_expr(stmt.value)!
	}
	runtime.returning = true
	runtime.return_value = value
	return value
}

fn (mut runtime Runtime) eval_expr(expr Expr) !Value {
	runtime.tick()!
	return match expr.kind {
		.empty {
			undefined_value()
		}
		.literal {
			if expr.value == '__function__' {
				function_value(expr.params, expr.body)
			} else {
				literal_value(expr.value)
			}
		}
		.identifier {
			runtime.lookup(expr.value)!
		}
		.member {
			runtime.member(expr)!
		}
		.call {
			runtime.call(expr)!
		}
		.object {
			runtime.object(expr)!
		}
		.array {
			runtime.array(expr)!
		}
		.unary {
			runtime.unary(expr)!
		}
		.binary {
			runtime.binary(expr)!
		}
	}
}

fn literal_value(value string) Value {
	if value.starts_with('__str__:') {
		return string_value(value.all_after('__str__:'))
	}
	if value.len > 0 && value[0].is_digit() {
		return number_value(value.f64())
	}
	return string_value(value)
}

fn (runtime Runtime) lookup(name string) !Value {
	for offset := runtime.scopes.len - 1; offset >= 0; offset-- {
		if value := runtime.scopes[offset].values[name] {
			return value
		}
	}
	return error('undefined name ${name}')
}

fn (mut runtime Runtime) declare(name string, value Value) {
	if runtime.scopes.len == 0 {
		runtime.scopes << Scope{}
	}
	last := runtime.scopes.len - 1
	runtime.scopes[last].values[name] = value
}

fn (mut runtime Runtime) assign_name(name string, value Value) Value {
	for offset := runtime.scopes.len - 1; offset >= 0; offset-- {
		if _ := runtime.scopes[offset].values[name] {
			runtime.scopes[offset].values[name] = value
			return value
		}
	}
	runtime.declare(name, value)
	return value
}

fn (mut runtime Runtime) member(expr Expr) !Value {
	base := runtime.eval_expr(expr.args[0])!
	return match base.kind {
		.object {
			base.fields[expr.value] or { undefined_value() }
		}
		.array {
			if expr.value == 'length' {
				number_value(base.items.len)
			} else {
				undefined_value()
			}
		}
		.dom_node {
			match expr.value {
				'textContent' {
					node := runtime.dom.find(base.selector) or { return undefined_value() }
					string_value(node.text)
				}
				'classList' {
					class_list_value(base.selector)
				}
				else {
					undefined_value()
				}
			}
		}
		else {
			undefined_value()
		}
	}
}

fn (mut runtime Runtime) call(expr Expr) !Value {
	if expr.args.len == 0 {
		return error('call target missing')
	}
	target := expr.args[0]
	if target.kind == .member {
		return runtime.call_member(target, expr.args[1..])!
	}
	if target.kind == .identifier && target.value == 'setTimeout' {
		return runtime.call_set_timeout(expr.args[1..])!
	}
	value := runtime.eval_expr(target)!
	if value.kind == .func {
		return runtime.call_user_function(value, expr.args[1..])!
	}
	return error('unsupported call')
}

fn (mut runtime Runtime) call_user_function(func Value, arg_exprs []Expr) !Value {
	mut values := map[string]Value{}
	for index, param in func.params {
		values[param] = if index < arg_exprs.len {
			runtime.eval_expr(arg_exprs[index])!
		} else {
			undefined_value()
		}
	}
	saved_returning := runtime.returning
	saved_return_value := runtime.return_value
	runtime.returning = false
	runtime.return_value = undefined_value()
	runtime.call_depth++
	runtime.scopes << Scope{
		values: values
	}
	runtime.eval_block(func.body)!
	result := if runtime.returning { runtime.return_value } else { undefined_value() }
	runtime.scopes.delete(runtime.scopes.len - 1)
	runtime.call_depth--
	runtime.returning = saved_returning
	runtime.return_value = saved_return_value
	return result
}

fn (mut runtime Runtime) call_member(target Expr, args []Expr) !Value {
	if target.args.len == 0 {
		return error('member call target missing')
	}
	base := runtime.eval_expr(target.args[0])!
	if base.kind == .object && target.args[0].kind == .identifier
		&& target.args[0].value == 'document' {
		if target.value == 'querySelector' {
			selector := runtime.eval_expr(args[0])!.display()
			if _ := runtime.dom.find(selector) {
				return dom_node_value(selector)
			}
			return null_value()
		}
	}
	if base.kind == .class_list {
		name := runtime.eval_expr(args[0])!.display()
		match target.value {
			'add' { runtime.ops << dom_op(.add_class, base.selector, 'class', name, 0) }
			'remove' { runtime.ops << dom_op(.remove_class, base.selector, 'class', name, 0) }
			'toggle' { runtime.ops << dom_op(.add_class, base.selector, 'class', name, 0) }
			else { return error('unsupported classList.${target.value}') }
		}

		return null_value()
	}
	if base.kind == .dom_node && target.value == 'addEventListener' {
		if !runtime.policy.allow_events {
			return error('events blocked by policy')
		}
		event_name := runtime.eval_expr(args[0])!.display()
		runtime.ops << dom_op(.add_event, base.selector, event_name, 'callback', 0)
		return null_value()
	}
	return error('unsupported member call ${target.value}')
}

fn (mut runtime Runtime) call_set_timeout(args []Expr) !Value {
	if !runtime.policy.allow_timers {
		return error('timers blocked by policy')
	}
	delay := if args.len > 1 { int(runtime.eval_expr(args[1])!.number) } else { 0 }
	runtime.ops << dom_op(.timer, '', 'setTimeout', 'callback', delay)
	return number_value(0)
}

fn (mut runtime Runtime) assign(target Expr, value Value) !Value {
	if target.kind == .member && target.args.len > 0 {
		base := runtime.eval_expr(target.args[0])!
		if target.args[0].kind == .identifier && target.args[0].value == 'document'
			&& target.value == 'title' {
			runtime.ops << dom_op(.set_title, '', 'title', value.display(), 0)
			return value
		}
		if base.kind == .dom_node && target.value == 'textContent' {
			runtime.ops << dom_op(.set_text, base.selector, 'textContent', value.display(), 0)
			return value
		}
	}
	if target.kind == .identifier {
		return runtime.assign_name(target.value, value)
	}
	return error('unsupported assignment target')
}

fn (mut runtime Runtime) object(expr Expr) !Value {
	mut fields := map[string]Value{}
	for index, key in expr.keys {
		fields[key] = runtime.eval_expr(expr.args[index])!
	}
	return object_value(fields)
}

fn (mut runtime Runtime) array(expr Expr) !Value {
	mut items := []Value{cap: expr.args.len}
	for item in expr.args {
		items << runtime.eval_expr(item)!
	}
	return array_value(items)
}

fn (mut runtime Runtime) unary(expr Expr) !Value {
	value := runtime.eval_expr(expr.args[0])!
	return match expr.value {
		'!' { bool_value(!value.truthy()) }
		'-' { number_value(-value.number) }
		'+' { number_value(value.number) }
		else { error('unsupported unary operator ${expr.value}') }
	}
}

fn (mut runtime Runtime) binary(expr Expr) !Value {
	left := runtime.eval_expr(expr.args[0])!
	match expr.value {
		'&&' {
			if !left.truthy() {
				return left
			}
			return runtime.eval_expr(expr.args[1])!
		}
		'||' {
			if left.truthy() {
				return left
			}
			return runtime.eval_expr(expr.args[1])!
		}
		else {}
	}

	right := runtime.eval_expr(expr.args[1])!
	return match expr.value {
		'+' {
			if left.kind == .str || right.kind == .str {
				string_value(left.display() + right.display())
			} else {
				number_value(left.number + right.number)
			}
		}
		'-' {
			number_value(left.number - right.number)
		}
		'*' {
			number_value(left.number * right.number)
		}
		'/' {
			number_value(left.number / right.number)
		}
		'%' {
			number_value(math.fmod(left.number, right.number))
		}
		'<' {
			bool_value(left.number < right.number)
		}
		'<=' {
			bool_value(left.number <= right.number)
		}
		'>' {
			bool_value(left.number > right.number)
		}
		'>=' {
			bool_value(left.number >= right.number)
		}
		'==' {
			bool_value(loose_equal(left, right))
		}
		'!=' {
			bool_value(!loose_equal(left, right))
		}
		'===' {
			bool_value(strict_equal(left, right))
		}
		'!==' {
			bool_value(!strict_equal(left, right))
		}
		else {
			error('unsupported binary operator ${expr.value}')
		}
	}
}

fn strict_equal(left Value, right Value) bool {
	if left.kind != right.kind {
		return false
	}
	return left.display() == right.display()
}

fn loose_equal(left Value, right Value) bool {
	if strict_equal(left, right) {
		return true
	}
	if (left.kind == .undefined && right.kind == .null)
		|| (left.kind == .null && right.kind == .undefined) {
		return true
	}
	if left.kind == .number && right.kind == .str {
		return left.number == right.text.f64()
	}
	if left.kind == .str && right.kind == .number {
		return left.text.f64() == right.number
	}
	return false
}

fn (mut runtime Runtime) tick() ! {
	runtime.steps++
	if runtime.steps > runtime.policy.max_steps {
		return error('step limit exceeded')
	}
}

fn (runtime Runtime) diagnostics(phase string) []string {
	return [
		'veloscript.phase=${phase}',
		'veloscript.steps=${runtime.steps}',
		'veloscript.max_steps=${runtime.policy.max_steps}',
		'veloscript.max_source_bytes=${runtime.policy.max_source_bytes}',
		'veloscript.dom_nodes=${runtime.dom.nodes.len}',
	]
}

fn dom_op(kind DomOpKind, selector string, name string, value string, delay_ms int) DomOp {
	return DomOp{
		kind:     kind
		selector: selector
		name:     name
		value:    value
		delay_ms: delay_ms
	}
}
