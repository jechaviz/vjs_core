module veloscript_core

fn is_disposable_stack_constructor(name string) bool {
	return name == 'DisposableStack' || name == 'AsyncDisposableStack'
}

fn builtin_disposable_stack_constructor(name string) Value {
	return function_value_with_name(function_value([], []), name)
}

fn disposable_stack_value(name string, items []Value, disposed bool) Value {
	return Value{
		kind:   .object
		text:   name
		fields: {
			'disposed': bool_value(disposed)
		}
		items:  items.clone()
	}
}

fn is_disposable_stack_object(value Value) bool {
	return value.kind == .object
		&& (value.text == 'DisposableStack' || value.text == 'AsyncDisposableStack')
}

fn (mut runtime Runtime) new_disposable_stack(name string, _ []Expr) !Value {
	return disposable_stack_value(name, [], false)
}

fn (mut runtime Runtime) call_disposable_stack_member(target Expr, base Value, args []Expr) !Value {
	if object_property_lookup(base, 'disposed').truthy()
		&& target.value !in ['dispose', 'disposeAsync'] {
		return error('${base.text} is disposed')
	}
	if base.text == 'AsyncDisposableStack' {
		return runtime.call_async_disposable_stack_member(target, base, args)!
	}
	return match target.value {
		'defer' { runtime.disposable_stack_defer(target, base, args)! }
		'use' { runtime.disposable_stack_use(target, base, args)! }
		'adopt' { runtime.disposable_stack_adopt(target, base, args)! }
		'dispose' { runtime.disposable_stack_dispose(target, base)! }
		else { error('unsupported DisposableStack.prototype.${target.value}') }
	}
}

fn (mut runtime Runtime) call_async_disposable_stack_member(target Expr, base Value, args []Expr) !Value {
	return match target.value {
		'defer' { runtime.disposable_stack_defer(target, base, args)! }
		'use' { runtime.async_disposable_stack_use(target, base, args)! }
		'adopt' { runtime.disposable_stack_adopt(target, base, args)! }
		'disposeAsync' { runtime.async_disposable_stack_dispose(target, base)! }
		else { error('unsupported AsyncDisposableStack.prototype.${target.value}') }
	}
}

fn (mut runtime Runtime) disposable_stack_defer(target Expr, base Value, args []Expr) !Value {
	if args.len == 0 {
		return error('DisposableStack.defer requires a callback')
	}
	callback := runtime.eval_expr(args[0])!
	if !is_callable(callback) {
		return error('DisposableStack.defer callback must be a function')
	}
	mut items := base.items.clone()
	items << array_value([string_value('defer'), callback])
	runtime.assign_disposable_stack_receiver(target, disposable_stack_value(base.text, items, false))
	return undefined_value()
}

fn (mut runtime Runtime) disposable_stack_use(target Expr, base Value, args []Expr) !Value {
	value := if args.len > 0 { runtime.eval_expr(args[0])! } else { undefined_value() }
	if value.kind == .undefined || value.kind == .null {
		return value
	}
	disposer := object_property_lookup(value, property_key(symbol_dispose_value()))
	if !is_callable(disposer) {
		return error('DisposableStack.use value is not disposable')
	}
	mut items := base.items.clone()
	items << array_value([string_value('use'), value, disposer])
	runtime.assign_disposable_stack_receiver(target, disposable_stack_value(base.text, items, false))
	return value
}

fn (mut runtime Runtime) async_disposable_stack_use(target Expr, base Value, args []Expr) !Value {
	value := if args.len > 0 { runtime.eval_expr(args[0])! } else { undefined_value() }
	if value.kind == .undefined || value.kind == .null {
		return value
	}
	disposer := object_property_lookup(value, property_key(symbol_async_dispose_value()))
	if !is_callable(disposer) {
		return error('AsyncDisposableStack.use value is not async disposable')
	}
	mut items := base.items.clone()
	items << array_value([string_value('use'), value, disposer])
	runtime.assign_disposable_stack_receiver(target, disposable_stack_value(base.text, items, false))
	return value
}

fn (mut runtime Runtime) disposable_stack_adopt(target Expr, base Value, args []Expr) !Value {
	if args.len < 2 {
		return error('DisposableStack.adopt requires value and callback')
	}
	value := runtime.eval_expr(args[0])!
	callback := runtime.eval_expr(args[1])!
	if !is_callable(callback) {
		return error('DisposableStack.adopt callback must be a function')
	}
	mut items := base.items.clone()
	items << array_value([string_value('adopt'), value, callback])
	runtime.assign_disposable_stack_receiver(target, disposable_stack_value(base.text, items, false))
	return value
}

fn (mut runtime Runtime) disposable_stack_dispose(target Expr, base Value) !Value {
	for index := base.items.len - 1; index >= 0; index-- {
		entry := base.items[index]
		if entry.kind != .array || entry.items.len == 0 {
			continue
		}
		kind := entry.items[0].display()
		if kind == 'defer' && entry.items.len >= 2 {
			runtime.call_callable_value(entry.items[1], [], undefined_value())!
		} else if kind == 'use' && entry.items.len >= 3 {
			runtime.call_callable_value(entry.items[2], [], entry.items[1])!
		} else if kind == 'adopt' && entry.items.len >= 3 {
			runtime.call_callable_value(entry.items[2], [entry.items[1]], undefined_value())!
		}
	}
	runtime.assign_disposable_stack_receiver(target, disposable_stack_value(base.text, [], true))
	return undefined_value()
}

fn (mut runtime Runtime) async_disposable_stack_dispose(target Expr, base Value) !Value {
	for index := base.items.len - 1; index >= 0; index-- {
		entry := base.items[index]
		if entry.kind != .array || entry.items.len == 0 {
			continue
		}
		kind := entry.items[0].display()
		result := if kind == 'defer' && entry.items.len >= 2 {
			runtime.call_callable_value(entry.items[1], [], undefined_value())!
		} else if kind == 'use' && entry.items.len >= 3 {
			runtime.call_callable_value(entry.items[2], [], entry.items[1])!
		} else if kind == 'adopt' && entry.items.len >= 3 {
			runtime.call_callable_value(entry.items[2], [entry.items[1]], undefined_value())!
		} else {
			undefined_value()
		}
		runtime.await_value(result)!
	}
	runtime.assign_disposable_stack_receiver(target, disposable_stack_value(base.text, [], true))
	return runtime.settled_promise(undefined_value(), false)
}

fn (mut runtime Runtime) assign_disposable_stack_receiver(target Expr, value Value) {
	if target.args.len > 0 && target.args[0].kind == .identifier {
		runtime.assign_name(target.args[0].value, value)
	}
}
