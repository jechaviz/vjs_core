module veloscript_core

const weak_ref_target_key = '__veloscript_weak_ref_target__'
const finalization_registry_callback_key = '__veloscript_finalization_registry_callback__'

fn is_weak_ref_constructor(name string) bool {
	return name == 'WeakRef' || name == 'FinalizationRegistry'
}

fn builtin_weak_ref_constructor(name string) Value {
	return function_value_with_name(function_value([], []), name)
}

fn (mut runtime Runtime) new_weak_ref_like(name string, args []Expr) !Value {
	return match name {
		'WeakRef' { runtime.new_weak_ref(args)! }
		'FinalizationRegistry' { runtime.new_finalization_registry(args)! }
		else { error('unsupported weak reference constructor ${name}') }
	}
}

fn (mut runtime Runtime) new_weak_ref(args []Expr) !Value {
	if args.len == 0 {
		return error('WeakRef target must be an object')
	}
	target := runtime.eval_expr(args[0])!
	if !is_weak_key(target) {
		return error('WeakRef target must be an object')
	}
	return weak_ref_value(target)
}

fn (mut runtime Runtime) new_finalization_registry(args []Expr) !Value {
	if args.len == 0 {
		return error('FinalizationRegistry cleanup callback must be a function')
	}
	callback := runtime.eval_expr(args[0])!
	if callback.kind != .func && callback.kind != .native_func {
		return error('FinalizationRegistry cleanup callback must be a function')
	}
	return finalization_registry_value(callback, [])
}

fn weak_ref_value(target Value) Value {
	return Value{
		kind:   .object
		text:   'WeakRef'
		hidden: {
			weak_ref_target_key: target
		}
	}
}

fn finalization_registry_value(callback Value, entries []Value) Value {
	return Value{
		kind:   .object
		text:   'FinalizationRegistry'
		hidden: {
			finalization_registry_callback_key: callback
		}
		items:  entries.clone()
	}
}

fn is_weak_ref_object(value Value) bool {
	return value.kind == .object
		&& (value.text == 'WeakRef' || value.text == 'FinalizationRegistry')
}

fn (mut runtime Runtime) call_weak_ref_object_member(target Expr, base Value, args []Expr) !Value {
	if base.text == 'WeakRef' {
		return call_weak_ref_member(target.value, base)
	}
	if base.text == 'FinalizationRegistry' {
		return runtime.call_finalization_registry_member(target, base, args)!
	}
	return error('unsupported weak reference object ${base.text}')
}

fn call_weak_ref_member(name string, base Value) !Value {
	return match name {
		'deref' { base.hidden[weak_ref_target_key] or { undefined_value() } }
		else { error('unsupported WeakRef.prototype.${name}') }
	}
}

fn (mut runtime Runtime) call_finalization_registry_member(target Expr, base Value, args []Expr) !Value {
	return match target.value {
		'register' { runtime.finalization_registry_register(target, base, args)! }
		'unregister' { runtime.finalization_registry_unregister(target, base, args)! }
		else { error('unsupported FinalizationRegistry.prototype.${target.value}') }
	}
}

fn (mut runtime Runtime) finalization_registry_register(target Expr, base Value, args []Expr) !Value {
	if args.len < 2 {
		return error('FinalizationRegistry.register requires target and held value')
	}
	weak_target := runtime.eval_expr(args[0])!
	validate_weak_key('FinalizationRegistry target', weak_target)!
	held_value := runtime.eval_expr(args[1])!
	token := if args.len > 2 { runtime.eval_expr(args[2])! } else { undefined_value() }
	if token.kind != .undefined {
		validate_weak_key('FinalizationRegistry unregister token', token)!
	}
	mut entries := base.items.clone()
	entries << array_value([weak_target, held_value, token])
	runtime.assign_weak_ref_receiver(target, finalization_registry_value(base.hidden[finalization_registry_callback_key],
		entries))
	return undefined_value()
}

fn (mut runtime Runtime) finalization_registry_unregister(target Expr, base Value, args []Expr) !Value {
	if args.len == 0 {
		return bool_value(false)
	}
	token := runtime.eval_expr(args[0])!
	validate_weak_key('FinalizationRegistry unregister token', token)!
	mut entries := base.items.clone()
	mut removed := false
	mut index := entries.len - 1
	for entries.len > 0 && index >= 0 {
		entry := entries[index]
		if entry.kind == .array && entry.items.len >= 3 && same_value_zero(entry.items[2], token) {
			entries.delete(index)
			removed = true
		}
		index--
	}
	runtime.assign_weak_ref_receiver(target, finalization_registry_value(base.hidden[finalization_registry_callback_key],
		entries))
	return bool_value(removed)
}

fn (mut runtime Runtime) assign_weak_ref_receiver(target Expr, value Value) {
	if target.args.len > 0 && target.args[0].kind == .identifier {
		runtime.assign_name(target.args[0].value, value)
	}
}
