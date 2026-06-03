module veloscript_core

import time

const class_native_super_key = '__veloscript_class_native_super__'

struct Scope {
mut:
	values                map[string]Value
	consts                map[string]bool
	annex_b_blocked       map[string]bool
	annex_b_child_blocked map[string]bool
	annex_b_catch_var     map[string]bool
	is_block              bool
	is_closure            bool
	is_with               bool
	with_object           Value
	disposable_start      int
}

pub struct Runtime {
pub:
	policy RuntimePolicy
	dom    DomSnapshot
mut:
	steps                                 int
	allocated_bytes                       int
	peak_process_memory_bytes             u64
	process_memory_baseline_bytes         u64
	process_memory_checked_at_ms          i64
	process_memory_checked_alloc_bytes    int
	process_memory_next_alloc_check_bytes int
	process_memory_collected_at_ms        i64
	process_memory_gc_runs                int
	process_memory_reclaimed_bytes        u64
	process_memory_next_step              int
	started_at_ms                         i64
	ops                                   []DomOp
	scopes                                []Scope
	returning                             bool
	breaking                              bool
	continuing                            bool
	throwing                              bool
	return_value                          Value
	throw_value                           Value
	last_call_this_updated                bool
	last_call_this_value                  Value
	last_call_function_updated            bool
	last_call_function_value              Value
	last_property_receiver_updated        bool
	last_property_receiver_value          Value
	promise_slots                         []PromiseSlot
	promise_all_slots                     []PromiseAllSlot
	promise_any_slots                     []PromiseAnySlot
	promise_combinator_elements           []PromiseCombinatorElementSlot
	promise_capabilities                  []PromiseCapability
	promise_finally_callbacks             []PromiseFinallyCallbackSlot
	bound_functions                       []BoundFunctionSlot
	test262_agent_reports                 []Value
	test262_agent_report_head             int
	test262_agent_timers                  []Test262AgentTimer
	test262_agent_timer_head              int
	test262_agent_sources                 []string
	test262_agent_broadcast_value         Value
	test262_agent_has_broadcast           bool
	test262_agent_waiters                 []Test262AgentWaiter
	test262_agent_spinners                []Test262AgentSpinner
	test262_agent_time_ms                 int
	test262_agent_worker_depth            int
	function_closure_envs                 map[string]map[string]Value
	function_registry                     map[string]Value
	iterator_factory_slots                []IteratorFactorySlot
	iterator_slots                        []IteratorSlot
	iterator_side_table_mark              int
	active_iterator_roots                 []Value
	generator_slots                       []GeneratorSlot
	generator_collecting                  bool
	generator_collected                   []Value
	modules                               map[string]string
	module_cache                          map[string]Value
	module_source_cache                   map[string]Value
	module_defer_cache                    map[string]Value
	current_module_url                    string
	strict_modules                        bool
	template_parts_cache                  map[string]TemplateParts
	template_parts_cache_order            []string
	template_expr_cache                   map[string]Expr
	template_expr_cache_order             []string
	symbol_counter                        int
	array_next_id                         int
	object_next_id                        int
	function_next_id                      int
	collection_next_id                    int
	date_next_id                          int
	regexp_next_id                        int
	proxy_next_id                         int
	array_buffer_detach_epoch             int
	array_buffer_next_id                  int
	array_buffer_detached_ids             map[string]bool
	array_buffer_current_by_id            map[string]Value
	object_current_by_id                  map[string]Value
	proxy_next_revocation_id              int
	proxy_revoked_ids                     map[string]bool
	eval_var_bindings                     map[string]bool
	global_object_aliases                 []string
	using_disposables                     []Value
	call_depth                            int
	async_depth                           int
	async_generator_depth                 int
	loop_depth                            int
	switch_depth                          int
	strict_mode                           bool
	annex_b_param_blocked                 map[string]bool
	test262_compare_array_calls           int
}

pub fn new_runtime(policy RuntimePolicy, dom DomSnapshot) !Runtime {
	return new_runtime_with_modules(policy, dom, {})
}

pub fn new_runtime_with_modules(policy RuntimePolicy, dom DomSnapshot, modules map[string]string) !Runtime {
	return new_runtime_with_module_config(policy, dom, modules, 'about:veloscript-module', false)
}

pub fn new_runtime_with_module_config(policy RuntimePolicy, dom DomSnapshot, modules map[string]string, current_module_url string, strict_modules bool) !Runtime {
	if dom.nodes.len > policy.max_dom_nodes {
		return error('dom exceeds policy max_dom_nodes=${policy.max_dom_nodes}')
	}
	mut global_values := builtin_global_scope_values(dom)
	if policy.test262_harness_accelerators {
		global_values['assert'] = test262_native_assert_object()
	}
	return Runtime{
		policy:                        policy
		dom:                           dom
		started_at_ms:                 time.now().unix_milli()
		process_memory_next_step:      runtime_memory_guard_interval
		modules:                       modules.clone()
		module_cache:                  map[string]Value{}
		module_source_cache:           map[string]Value{}
		module_defer_cache:            map[string]Value{}
		template_parts_cache:          map[string]TemplateParts{}
		template_parts_cache_order:    []string{cap: runtime_template_cache_limit}
		template_expr_cache:           map[string]Expr{}
		template_expr_cache_order:     []string{cap: runtime_template_cache_limit}
		array_buffer_detached_ids:     map[string]bool{}
		array_buffer_current_by_id:    map[string]Value{}
		object_current_by_id:          map[string]Value{}
		proxy_revoked_ids:             map[string]bool{}
		function_closure_envs:         map[string]map[string]Value{}
		function_registry:             map[string]Value{}
		eval_var_bindings:             map[string]bool{}
		annex_b_param_blocked:         map[string]bool{}
		global_object_aliases:         ['this', 'globalThis', 'window']
		current_module_url:            current_module_url
		strict_modules:                strict_modules
		return_value:                  undefined_value()
		throw_value:                   undefined_value()
		last_call_function_value:      undefined_value()
		test262_agent_broadcast_value: undefined_value()
		scopes:                        [
			Scope{
				values: global_values
			},
		]
	}
}

pub fn run(source string, dom DomSnapshot, policy RuntimePolicy) RunResult {
	return run_with_modules(source, {}, dom, policy)
}

pub fn run_with_modules(source string, modules map[string]string, dom DomSnapshot, policy RuntimePolicy) RunResult {
	return run_module_source(source, 'about:veloscript-module', modules, false, dom, policy)
}

pub fn run_module_source(source string, url string, modules map[string]string, strict_modules bool, dom DomSnapshot, policy RuntimePolicy) RunResult {
	defer {
		gc_collect()
	}
	policy.validate_source(source) or {
		return error_result(err.msg(), ['veloscript.phase=policy'])
	}
	if fast := runtime_fast_path_result(source, policy) {
		return fast
	}
	program := parse(source) or { return error_result(err.msg(), ['veloscript.phase=parse']) }
	mut runtime := new_runtime_with_module_config(policy, dom, modules, url, strict_modules) or {
		return error_result(err.msg(), ['veloscript.phase=runtime'])
	}
	value := runtime.eval_program(program) or {
		return error_result(err.msg(), runtime.diagnostics('runtime'))
	}
	return ok_result(value, runtime.ops, runtime.diagnostics('ok'))
}

fn (mut runtime Runtime) eval_program(program Program) !Value {
	runtime.strict_mode = has_strict_directive(program.stmts)
	runtime.bind_static_imports(program.stmts)!
	runtime.predeclare_var_declarations(program.stmts)
	runtime.predeclare_annex_b_functions(program.stmts)
	runtime.hoist_functions(program.stmts)
	mut last := undefined_value()
	for stmt in program.stmts {
		if should_drain_test262_agent_timers_before_stmt(stmt) {
			runtime.drain_test262_agent_timers()!
			if runtime.throwing {
				return error('uncaught ${runtime.throw_value.display()}')
			}
		}
		runtime.compact_iterator_side_tables_if_needed()
		runtime.tick()!
		last = runtime.eval_stmt(stmt)!
		if runtime.returning {
			runtime.dispose_scope_resources(0)!
			return error('return outside function')
		}
		if runtime.breaking {
			runtime.dispose_scope_resources(0)!
			return error('break outside loop')
		}
		if runtime.continuing {
			runtime.dispose_scope_resources(0)!
			return error('continue outside loop')
		}
		if runtime.throwing {
			runtime.dispose_scope_resources(0)!
			return error('uncaught ${runtime.throw_value.display()}')
		}
	}
	runtime.dispose_scope_resources(0)!
	if runtime.throwing {
		return error('uncaught ${runtime.throw_value.display()}')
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
			if stmt.mode == 'using' {
				return runtime.declare_using(stmt.name, value)
			}
			if stmt.mode == 'await_using' {
				return runtime.declare_await_using(stmt.name, value)
			}
			runtime.declare_mode(stmt.mode, stmt.name, value)
			value
		}
		.destructuring_decl {
			value := runtime.eval_expr(stmt.value)!
			runtime.bind_pattern(stmt.target, value, true)!
			value
		}
		.assign {
			runtime.assign(stmt.target, runtime.eval_expr(stmt.value)!)!
		}
		.if_stmt {
			runtime.eval_if(stmt)!
		}
		.while_stmt {
			runtime.eval_while(stmt)!
		}
		.with_stmt {
			runtime.eval_with(stmt)!
		}
		.for_stmt {
			runtime.eval_for(stmt)!
		}
		.for_each_stmt {
			runtime.eval_for_each(stmt)!
		}
		.do_while_stmt {
			runtime.eval_do_while(stmt)!
		}
		.switch_stmt {
			runtime.eval_switch(stmt)!
		}
		.return_stmt {
			runtime.eval_return(stmt)!
		}
		.yield_stmt {
			if runtime.generator_collecting {
				runtime.collect_generator_yield(stmt)!
			} else {
				error('yield outside generator')
			}
		}
		.break_stmt {
			runtime.eval_break()!
		}
		.continue_stmt {
			runtime.eval_continue()!
		}
		.throw_stmt {
			runtime.eval_throw(stmt)!
		}
		.try_stmt {
			runtime.eval_try(stmt)!
		}
		.func_decl {
			if runtime.policy.test262_harness_accelerators && stmt.name == 'assert' {
				return undefined_value()
			}
			if !runtime.strict_mode && runtime.annex_b_function_var_binding_allowed(stmt.name) {
				if runtime.scopes.len > 0 && runtime.scopes[runtime.scopes.len - 1].is_block {
					runtime.declare_annex_b_function_var(stmt.name,
						runtime.function_declaration_value(stmt))
				} else {
					runtime.declare_var_if_missing(stmt.name,
						runtime.function_declaration_value(stmt))
				}
			}
			undefined_value()
		}
		.class_decl {
			runtime.declare(stmt.name, function_value_with_name(runtime.scoped_class_value(stmt)!,
				stmt.name))
			undefined_value()
		}
		.block {
			if stmt.mode == 'decl_list' {
				runtime.eval_stmt_list(stmt.body)!
			} else {
				runtime.eval_block(stmt.body)!
			}
		}
	}
}

fn has_strict_directive(stmts []Stmt) bool {
	for stmt in stmts {
		if stmt.kind != .expr || stmt.value.kind != .literal
			|| !stmt.value.value.starts_with('__str__:') {
			return false
		}
		if stmt.value.value == '__str__:use strict' {
			return true
		}
	}
	return false
}

fn (mut runtime Runtime) eval_expr(expr Expr) !Value {
	runtime.tick()!
	return match expr.kind {
		.empty {
			undefined_value()
		}
		.literal {
			if expr.value == '__function__' {
				runtime.scoped_named_function_value(expr.name, expr.params, expr.defaults,
					expr.rest, expr.body)
			} else if expr.value == '__arrow_function__' {
				runtime.scoped_arrow_function_value(expr.params, expr.defaults, expr.rest,
					expr.body)
			} else if expr.value == '__generator__' {
				runtime.scoped_named_generator_function_value(expr.name, expr.params,
					expr.defaults, expr.rest, expr.body)
			} else if expr.value == '__async_function__' {
				runtime.scoped_named_async_function_value(expr.name, expr.params, expr.defaults,
					expr.rest, expr.body)
			} else if expr.value == '__async_arrow_function__' {
				runtime.scoped_async_arrow_function_value(expr.params, expr.defaults, expr.rest,
					expr.body)
			} else if expr.value == '__async_generator__' {
				runtime.scoped_named_async_generator_function_value(expr.name, expr.params,
					expr.defaults, expr.rest, expr.body)
			} else {
				literal_value(expr.value)
			}
		}
		.class_expr {
			mut parent := Expr{}
			if expr.args.len > 0 {
				parent = expr.args[0]
			}
			stmt := Stmt{
				kind:     .class_decl
				name:     expr.value
				target:   parent
				params:   expr.params
				defaults: expr.defaults
				rest:     expr.rest
				body:     expr.body
				methods:  expr.methods
				fields:   expr.fields
				post:     expr.post
			}
			runtime.scoped_class_value(stmt)!
		}
		.template {
			runtime.template(expr)!
		}
		.tagged_template {
			runtime.tagged_template(expr)!
		}
		.regexp {
			runtime.regexp_value_with_identity(regexp_literal_value(expr.value)!)
		}
		.identifier {
			runtime.resolve_identifier(expr.value) or {
				runtime.throw_js_error('ReferenceError', err.msg())
			}
		}
		.group {
			mut last := undefined_value()
			for arg in expr.args {
				last = runtime.eval_expr(arg)!
				if runtime.throwing {
					break
				}
			}
			last
		}
		.member {
			runtime.member(expr)!
		}
		.optional_member {
			runtime.optional_member(expr)!
		}
		.index {
			runtime.index(expr)!
		}
		.optional_index {
			runtime.optional_index(expr)!
		}
		.call {
			runtime.call(expr)!
		}
		.optional_call {
			runtime.optional_call(expr)!
		}
		.new_expr {
			runtime.new_object(expr)!
		}
		.spread {
			error('spread cannot be evaluated outside a spread context')
		}
		.object {
			runtime.object(expr)!
		}
		.array {
			runtime.array(expr)!
		}
		.assignment {
			if expr.value != '' {
				runtime.compound_assign(expr.args[0], expr.value, expr.args[1])!
			} else {
				if expr.args.len >= 2 && is_call_assignment_target(expr.args[0]) {
					runtime.eval_expr(expr.args[0])!
					if runtime.throwing {
						return undefined_value()
					}
					return runtime.throw_js_error('ReferenceError', 'invalid assignment target')
				}
				runtime.assign_expr(expr.args[0], expr.args[1])!
			}
		}
		.unary {
			runtime.unary(expr)!
		}
		.binary {
			runtime.binary(expr)!
		}
		.conditional {
			if runtime.eval_expr(expr.args[0])!.truthy() {
				runtime.eval_expr(expr.args[1])!
			} else {
				runtime.eval_expr(expr.args[2])!
			}
		}
	}
}

fn (mut runtime Runtime) scoped_class_value(stmt Stmt) !Value {
	mut params := stmt.params.clone()
	mut defaults := stmt.defaults.clone()
	mut rest := stmt.rest
	mut body := stmt.body.clone()
	mut methods := map[string]Value{}
	mut static_methods := map[string]Value{}
	mut static_fields := map[string]Value{}
	mut class_prototype := object_value({})
	mut super_constructor := Value{}
	mut instance_super := Value{}
	mut static_super := Value{}
	if stmt.target.kind != .empty {
		parent := runtime.eval_expr(stmt.target)!
		if parent.kind != .func && !(parent.kind == .native_func
			&& is_constructible_global_native(parent.text)) {
			return runtime.throw_type_error('parent class is not a constructor')
		}
		super_constructor = parent
		instance_super = class_instance_super(parent)
		static_super = object_value(parent.hidden)
		class_prototype = class_derived_prototype(parent)
		for name, method in parent.methods {
			methods[name] = method
		}
		for name, method in parent.hidden {
			static_methods[name] = method
		}
		if promise_constructor_is_lazy(parent) {
			for name in promise_constructor_static_method_names() {
				static_methods[name] = promise_constructor_static_property_value(name)
			}
		}
		if parent.kind == .native_func && is_typed_array_native(parent.text) {
			static_methods[accessor_get_key(property_key(symbol_species_value()))] =
				typed_array_species_getter()
		}
		for name, value in parent.fields {
			static_fields[name] = value
		}
		if body.len == 0 && params.len == 0 && rest == '' {
			params = parent.params.clone()
			defaults = parent.defaults.clone()
			rest = parent.rest
			body = parent.body.clone()
		}
	}
	resolved_fields := runtime.resolved_class_fields(stmt.fields)!
	body = add_instance_field_initializers(body, resolved_fields,
		super_constructor.kind != .undefined)
	mut closure := runtime.capture_closure()
	if super_constructor.kind != .undefined {
		closure['super'] = super_constructor
		if super_constructor.kind == .native_func {
			closure[class_native_super_key] = super_constructor
		}
	}
	base := function_value_with_class_prototype(function_value_with_closure(params, defaults, rest,
		body, closure), class_prototype)
	runtime.add_scoped_class_methods(mut methods, mut static_methods, stmt.methods, instance_super,
		static_super)!
	for name, value in runtime.class_static_fields(resolved_fields)! {
		if is_private_name(name) {
			static_methods[name] = value
		} else {
			static_fields[name] = value
		}
	}
	mut ctor := function_value_with_methods(base, methods)
	if static_methods.len > 0 {
		ctor = ctor.with_hidden_static_methods(static_methods)
	}
	if static_fields.len > 0 {
		ctor = value_with_fields(ctor, static_fields)
	}
	ctor = runtime.apply_class_static_blocks(stmt.name, ctor, stmt.post)!
	return runtime.function_value_with_identity(ctor)
}

const runtime_time_guard_interval = 256
const runtime_memory_guard_interval = 64

fn (mut runtime Runtime) tick() ! {
	runtime.steps++
	if runtime.steps > runtime.policy.max_steps {
		return error('step limit exceeded')
	}
	if runtime.policy.max_runtime_ms > 0 && runtime.steps % runtime_time_guard_interval == 0
		&& time.now().unix_milli() - runtime.started_at_ms > i64(runtime.policy.max_runtime_ms) {
		return error('runtime time limit exceeded')
	}
	if runtime.policy.max_process_memory_bytes > 0
		&& runtime.steps >= runtime.process_memory_next_step {
		runtime.guard_process_memory('runtime step ${runtime.steps}')!
	}
}

fn (runtime Runtime) diagnostics(phase string) []string {
	return [
		'veloscript.phase=${phase}',
		'veloscript.steps=${runtime.steps}',
		'veloscript.max_steps=${runtime.policy.max_steps}',
		'veloscript.max_runtime_ms=${runtime.policy.max_runtime_ms}',
		'veloscript.max_source_bytes=${runtime.policy.max_source_bytes}',
		'veloscript.allocated_bytes=${runtime.allocated_bytes}',
		'veloscript.max_string_bytes=${runtime.policy.max_string_bytes}',
		'veloscript.max_array_items=${runtime.policy.max_array_items}',
		'veloscript.max_runtime_alloc_bytes=${runtime.policy.max_runtime_alloc_bytes}',
		'veloscript.peak_process_memory_bytes=${runtime.peak_process_memory_bytes}',
		'veloscript.max_process_memory_bytes=${runtime.policy.max_process_memory_bytes}',
		'veloscript.process_memory_gc_runs=${runtime.process_memory_gc_runs}',
		'veloscript.process_memory_reclaimed_bytes=${runtime.process_memory_reclaimed_bytes}',
		'veloscript.process_memory_pressure_band=${runtime_process_memory_decision(runtime.peak_process_memory_bytes,
			runtime.policy.max_process_memory_bytes).band}',
		'veloscript.process_memory_alloc_sample_bytes=${runtime_process_memory_reservation_sample_bytes_for(runtime.peak_process_memory_bytes,
			runtime.policy.max_process_memory_bytes)}',
		'veloscript.process_memory_next_alloc_check_bytes=${runtime.process_memory_next_alloc_check_bytes}',
		'veloscript.process_memory_next_step=${runtime.process_memory_next_step}',
		'veloscript.template_parts_cache_entries=${runtime.template_parts_cache.len}',
		'veloscript.template_expr_cache_entries=${runtime.template_expr_cache.len}',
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
