module veloscript_core

const proxy_target_key = '[[ProxyTarget]]'
const proxy_handler_key = '[[ProxyHandler]]'
const proxy_revocation_id_key = '[[VeloscriptProxyRevocationId]]'
const proxy_target_ref_key = '[[VeloscriptProxyTargetRef]]'

fn builtin_proxy_constructor() Value {
	return global_native_function('Proxy')
}

fn proxy_constructor_is_lazy(value Value) bool {
	return value.kind == .native_func && value.text == 'Global.Proxy'
}

fn proxy_constructor_static_property_value(key string) Value {
	if key == 'revocable' {
		return static_native_function('Proxy', 'revocable')
	}
	return undefined_value()
}

fn proxy_constructor_static_has_property(key string) bool {
	return key == 'revocable'
}

fn is_proxy_constructor(name string) bool {
	return name == 'Proxy'
}

fn is_proxy_native(name string) bool {
	return name == 'Global.Proxy'
}

fn (mut runtime Runtime) new_proxy(args []Expr) !Value {
	if args.len < 2 {
		return error('Proxy requires target and handler')
	}
	target := runtime.eval_expr(args[0])!
	handler := runtime.eval_expr(args[1])!
	target_ref := if args[0].kind == .identifier { args[0].value } else { '' }
	return runtime.proxy_constructor_values_with_ref(target, handler, target_ref)
}

fn proxy_constructor_values(values []Value) !Value {
	if values.len < 2 {
		return error('Proxy requires target and handler')
	}
	target := values[0]
	handler := values[1]
	if !is_proxy_object_like(target) {
		return error('Proxy target must be an object')
	}
	if !is_proxy_object_like(handler) {
		return error('Proxy handler must be an object')
	}
	return proxy_value(target, handler)
}

fn (mut runtime Runtime) proxy_constructor_values_with_ref(target Value, handler Value, target_ref string) !Value {
	proxy := runtime.proxy_constructor_runtime_values([target, handler])!
	if target_ref == '' {
		return proxy
	}
	mut hidden := proxy.hidden.clone()
	hidden[proxy_target_ref_key] = string_value(target_ref)
	return value_with_own_properties(proxy, proxy.fields, hidden)
}

fn proxy_value_with_target(base Value, target Value) Value {
	mut hidden := base.hidden.clone()
	hidden[proxy_target_key] = target
	return value_with_own_properties(base, base.fields, hidden)
}

fn is_proxy_object_like(value Value) bool {
	return value.kind in [.object, .array, .func, .native_func, .date, .regexp, .set, .map, .promise,
		.proxy]
}

fn proxy_target(base Value) Value {
	return base.hidden[proxy_target_key] or { undefined_value() }
}

fn (runtime Runtime) proxy_target_live(base Value) Value {
	target := proxy_target(base)
	ref := base.hidden[proxy_target_ref_key] or { return runtime.live_identity_value(target) }
	if ref.kind != .str {
		return runtime.live_identity_value(target)
	}
	return runtime.lookup(ref.text) or { runtime.live_identity_value(target) }
}

fn proxy_handler(base Value) Value {
	return base.hidden[proxy_handler_key] or { object_value({}) }
}

fn proxy_revocation_id(base Value) string {
	marker := base.hidden[proxy_revocation_id_key] or { return '' }
	if marker.kind == .str {
		return marker.text
	}
	return ''
}

fn (runtime Runtime) proxy_is_revoked(base Value) bool {
	id := proxy_revocation_id(base)
	return id != '' && (runtime.proxy_revoked_ids[id] or { false })
}

fn (mut runtime Runtime) proxy_revocable_values(values []Value) !Value {
	proxy := runtime.proxy_constructor_runtime_values(values)!
	runtime.proxy_next_revocation_id++
	id := runtime.proxy_next_revocation_id.str()
	mut hidden := proxy.hidden.clone()
	hidden[proxy_revocation_id_key] = string_value(id)
	return object_value({
		'proxy':  value_with_own_properties(proxy, proxy.fields, hidden)
		'revoke': native_function_value('Proxy.revoke:${id}', 0)
	})
}

fn is_proxy_revoke_native(name string) bool {
	return name.starts_with('Proxy.revoke:')
}

fn (mut runtime Runtime) proxy_revoke_native(name string) Value {
	id := name.all_after('Proxy.revoke:')
	runtime.proxy_revoked_ids[id] = true
	return undefined_value()
}

fn proxy_trap(handler Value, name string) Value {
	return object_property_lookup(handler, name)
}

fn (mut runtime Runtime) proxy_trap_value(handler Value, name string) !Value {
	if handler.kind == .proxy {
		return runtime.proxy_get(handler, name)
	}
	return proxy_trap(handler, name)
}

fn is_proxy_trap_callable(trap Value) bool {
	return is_callable(trap)
}

fn (mut runtime Runtime) call_proxy_trap_value(trap Value, args []Value) !Value {
	return runtime.call_callable_value_preserving_this_update(trap, args, undefined_value())
}

fn (mut runtime Runtime) call_proxy_value(base Value, args []Value, this_arg Value) !Value {
	if runtime.proxy_is_revoked(base) {
		return runtime.throw_type_error('Proxy has been revoked')
	}
	target := runtime.proxy_target_live(base)
	if !is_callable(target) {
		return runtime.throw_type_error('Proxy target is not callable')
	}
	handler := proxy_handler(base)
	trap := runtime.proxy_trap_value(handler, 'apply')!
	if is_proxy_trap_callable(trap) {
		return runtime.call_proxy_trap_value(trap, [target, this_arg, array_value(args)])
	}
	return runtime.call_callable_value(target, args, this_arg)
}

fn (mut runtime Runtime) proxy_construct_value(base Value, args []Value, new_target Value) !Value {
	if runtime.proxy_is_revoked(base) {
		return runtime.throw_type_error('Proxy has been revoked')
	}
	target := runtime.proxy_target_live(base)
	if !runtime.reflect_is_constructor_value(target) {
		return runtime.throw_type_error('Proxy target is not a constructor')
	}
	handler := proxy_handler(base)
	trap := runtime.proxy_trap_value(handler, 'construct')!
	if is_proxy_trap_callable(trap) {
		result := runtime.call_proxy_trap_value(trap, [target, array_value(args), new_target])!
		if runtime.throwing {
			return result
		}
		if !is_ecmascript_object_value(result) {
			return runtime.throw_type_error('Proxy construct trap returned non-object')
		}
		return result
	}
	return runtime.reflect_construct_target(target, args, new_target)
}

fn (mut runtime Runtime) proxy_get(base Value, key string) !Value {
	if runtime.proxy_is_revoked(base) {
		return runtime.throw_type_error('Proxy has been revoked')
	}
	target := runtime.proxy_target_live(base)
	handler := proxy_handler(base)
	trap := runtime.proxy_trap_value(handler, 'get')!
	if is_proxy_trap_callable(trap) {
		return runtime.call_proxy_trap_value(trap, [target, proxy_property_key_value(key),
			base])
	}
	return runtime.read_member(target, key)!
}

fn proxy_property_key_value(key string) Value {
	if is_symbol_property_key(key) {
		return symbol_from_property_key(key)
	}
	return string_value(key)
}

fn (mut runtime Runtime) proxy_set_member(receiver string, base Value, key string, value Value) !Value {
	if runtime.proxy_is_revoked(base) {
		return runtime.throw_type_error('Proxy has been revoked')
	}
	target := runtime.proxy_target_live(base)
	handler := proxy_handler(base)
	trap := runtime.proxy_trap_value(handler, 'set')!
	if is_proxy_trap_callable(trap) {
		result := runtime.call_proxy_trap_value(trap, [target, string_value(key), value, base])!
		if runtime.throwing {
			return undefined_value()
		}
		if !result.truthy() {
			return error('Proxy set trap returned false')
		}
		return value
	}
	typed_array_outcome := runtime.typed_array_set_via_prototype_with_refs(target, key, value,
		base, receiver)!
	if typed_array_outcome.handled {
		if typed_array_outcome.receiver_updated && receiver != '' {
			runtime.assign_name(receiver, typed_array_outcome.receiver)
		}
		if !typed_array_outcome.ok && runtime.strict_mode {
			return runtime.throw_type_error('Cannot set TypedArray proxy property')
		}
		return value
	}
	updated := proxy_set_target_property(target, key, value)!
	if target_ref := base.hidden[proxy_target_ref_key] {
		if target_ref.kind == .str {
			runtime.assign_name(target_ref.text, updated)
		}
	}
	if receiver != '' {
		runtime.assign_name(receiver, runtime.proxy_value_preserve_identity(base, proxy_value(updated,
			handler)))
	}
	return value
}

fn (mut runtime Runtime) proxy_get_own_property_descriptor(base Value, key string) !Value {
	if runtime.proxy_is_revoked(base) {
		return runtime.throw_type_error('Proxy has been revoked')
	}
	target := runtime.proxy_target_live(base)
	handler := proxy_handler(base)
	trap := runtime.proxy_trap_value(handler, 'getOwnPropertyDescriptor')!
	if is_proxy_trap_callable(trap) {
		return runtime.call_proxy_trap_value(trap, [target, proxy_property_key_value(key)])
	}
	if target.kind == .proxy {
		return runtime.proxy_get_own_property_descriptor(target, key)
	}
	return object_get_own_property_descriptor_values([target, string_value(key)])
}

fn (mut runtime Runtime) proxy_define_property(base Value, key string, descriptor Value) !bool {
	if runtime.proxy_is_revoked(base) {
		runtime.throw_type_error('Proxy has been revoked')
		return false
	}
	target := runtime.proxy_target_live(base)
	handler := proxy_handler(base)
	trap := runtime.proxy_trap_value(handler, 'defineProperty')!
	if is_proxy_trap_callable(trap) {
		result := runtime.call_proxy_trap_value(trap, [target, string_value(key), descriptor])!
		if runtime.throwing {
			return false
		}
		return result.truthy()
	}
	object_define_property_values([target, string_value(key), descriptor])!
	return true
}

fn (mut runtime Runtime) proxy_delete_property(base Value, key string) !bool {
	if runtime.proxy_is_revoked(base) {
		runtime.throw_type_error('Proxy has been revoked')
		return false
	}
	target := runtime.proxy_target_live(base)
	handler := proxy_handler(base)
	trap := runtime.proxy_trap_value(handler, 'deleteProperty')!
	if is_proxy_trap_callable(trap) {
		result := runtime.call_proxy_trap_value(trap, [target, string_value(key)])!
		if runtime.throwing {
			return false
		}
		return result.truthy()
	}
	return !(target.frozen || key in target.hidden)
}

fn (mut runtime Runtime) call_proxy_member(target Expr, base Value, args []Expr, optional_method bool) !Value {
	method := runtime.proxy_get(base, target.value)!
	if optional_method && method.is_nullish() {
		return undefined_value()
	}
	if is_callable(method) {
		return runtime.call_callable_value(method, runtime.eval_argument_values(args)!, base)
	}
	return error('unsupported Proxy member call ${target.value}')
}

fn proxy_set_target_property(target Value, key string, value Value) !Value {
	if target.kind == .object {
		if !object_allows_property_write(target, key) {
			return target
		}
		mut fields := target.fields.clone()
		fields[key] = value
		return object_value_preserve_prototype(fields, target.hidden, target)
	}
	if target.kind == .array {
		mut fields := target.fields.clone()
		fields[key] = value
		return array_value_with_fields(target.items, fields)
	}
	return error('Proxy target does not support property writes')
}

fn (mut runtime Runtime) proxy_has(base Value, key string) !bool {
	if runtime.proxy_is_revoked(base) {
		runtime.throw_type_error('Proxy has been revoked')
		return false
	}
	target := runtime.proxy_target_live(base)
	handler := proxy_handler(base)
	trap := runtime.proxy_trap_value(handler, 'has')!
	if is_proxy_trap_callable(trap) {
		return runtime.call_proxy_trap_value(trap, [target, proxy_property_key_value(key)])!.truthy()
	}
	return runtime.has_property_runtime(target, key)!
}

fn (mut runtime Runtime) proxy_own_keys(base Value) ![]Value {
	if runtime.proxy_is_revoked(base) {
		runtime.throw_type_error('Proxy has been revoked')
		return []Value{}
	}
	target := runtime.proxy_target_live(base)
	handler := proxy_handler(base)
	trap := runtime.proxy_trap_value(handler, 'ownKeys')!
	if is_proxy_trap_callable(trap) {
		keys := runtime.call_proxy_trap_value(trap, [target])!
		if runtime.throwing {
			return []Value{}
		}
		if keys.kind != .array {
			return error('Proxy ownKeys trap must return an array')
		}
		return keys.items.clone()
	}
	if target.kind == .proxy {
		return runtime.proxy_own_keys(target)
	}
	return string_values_with_symbols_owned(own_property_names(target)!,
		own_property_symbols(target)!)
}

fn (mut runtime Runtime) proxy_object_keys(base Value) !Value {
	mut items := []Value{}
	for key in runtime.proxy_own_keys(base)! {
		if key.kind != .str {
			continue
		}
		descriptor := runtime.proxy_get_own_property_descriptor(base, key.text)!
		if runtime.throwing {
			return array_value(items)
		}
		if descriptor.kind == .undefined {
			continue
		}
		enumerable := object_property_lookup(descriptor, 'enumerable')
		if enumerable.truthy() {
			items << key
		}
	}
	return array_value(items)
}

fn (mut runtime Runtime) proxy_in_operator(key Value, base Value) !Value {
	key_text := runtime.property_key_value(key)!
	if runtime.throwing {
		return undefined_value()
	}
	return bool_value(runtime.proxy_has(base, key_text)!)
}
