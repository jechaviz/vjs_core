module veloscript_core

const disposable_stack_disposed_key = '__veloscript_disposable_stack_disposed__'
const disposable_stack_kind_key = '__veloscript_disposable_stack_kind__'

struct DisposableStackThrow {
	thrown bool
	value  Value
}

fn is_disposable_stack_constructor(name string) bool {
	return name == 'DisposableStack' || name == 'AsyncDisposableStack'
}

fn builtin_disposable_stack_constructor(name string) Value {
	mut constructor := disposable_stack_builtin_function(global_native_function(name), name, 0)
	mut hidden := constructor.hidden.clone()
	hidden['prototype'] = builtin_disposable_stack_prototype_reference(name)
	hidden[descriptor_writable_key('prototype')] = bool_value(false)
	hidden[descriptor_configurable_key('prototype')] = bool_value(false)
	return constructor.with_hidden_static_methods(hidden)
}

fn builtin_disposable_stack_prototype_reference(name string) Value {
	return builtin_object_with_prototype_identity({}, {}, builtin_object_prototype_reference(),
		name, '${name}.prototype')
}

fn disposable_stack_prototype_hidden(name string) map[string]Value {
	tag_key := property_key(symbol_to_string_tag_value())
	mut hidden := {
		'constructor': global_native_function(name)
	}
	hidden[accessor_get_key('disposed')] = disposable_stack_accessor_getter(name)
	hidden['adopt'] = disposable_stack_prototype_native_function(name, 'adopt', 2)
	hidden['defer'] = disposable_stack_prototype_native_function(name, 'defer', 1)
	hidden['move'] = disposable_stack_prototype_native_function(name, 'move', 0)
	hidden['use'] = disposable_stack_prototype_native_function(name, 'use', 1)
	if name == 'AsyncDisposableStack' {
		dispose_async := disposable_stack_prototype_native_function(name, 'disposeAsync', 0)
		hidden['disposeAsync'] = dispose_async
		hidden[property_key(symbol_async_dispose_value())] = dispose_async
	} else {
		dispose := disposable_stack_prototype_native_function(name, 'dispose', 0)
		hidden['dispose'] = dispose
		hidden[property_key(symbol_dispose_value())] = dispose
	}
	hidden[tag_key] = string_value(name)
	hidden[descriptor_writable_key(tag_key)] = bool_value(false)
	return hidden
}

fn builtin_disposable_stack_prototype_object(name string) Value {
	hidden := disposable_stack_prototype_hidden(name)
	return builtin_object_with_prototype_identity({}, hidden, builtin_object_prototype_reference(),
		name, '${name}.prototype')
}

fn disposable_stack_builtin_function(value Value, name string, length int) Value {
	mut hidden := value.hidden.clone()
	hidden['name'] = string_value(name)
	hidden['length'] = number_value(length)
	hidden[descriptor_writable_key('name')] = bool_value(false)
	hidden[descriptor_writable_key('length')] = bool_value(false)
	return value.with_hidden_static_methods(hidden)
}

fn disposable_stack_prototype_native_function(owner string, name string, length int) Value {
	return disposable_stack_builtin_function(native_function_value('${owner}.prototype.${name}', 0),
		name, length)
}

fn disposable_stack_accessor_getter(owner string) Value {
	return disposable_stack_builtin_function(native_function_value('${owner}.prototype.get.disposed',
		0), 'get disposed', 0)
}

fn is_disposable_stack_prototype_native(name string) bool {
	return name.starts_with('DisposableStack.prototype.')
		|| name.starts_with('AsyncDisposableStack.prototype.')
}

fn disposable_stack_prototype_is_reference(value Value) bool {
	if value.kind != .object || !is_disposable_stack_constructor(value.text) {
		return false
	}
	identity := object_identity(value) or { return false }
	return identity == 'object:${value.text}.prototype'
}

fn disposable_stack_prototype_reference_property_value(value Value, key string) Value {
	name := value.text
	if key == 'constructor' {
		return global_native_function(name)
	}
	if key == accessor_get_key('disposed') {
		return disposable_stack_accessor_getter(name)
	}
	if key in ['adopt', 'defer', 'move', 'use'] {
		return disposable_stack_prototype_native_function(name, key,
			disposable_stack_method_length(key))
	}
	if name == 'AsyncDisposableStack' && key == 'disposeAsync' {
		return disposable_stack_prototype_native_function(name, 'disposeAsync', 0)
	}
	if name == 'AsyncDisposableStack' && key == property_key(symbol_async_dispose_value()) {
		return disposable_stack_prototype_native_function(name, 'disposeAsync', 0)
	}
	if name == 'DisposableStack' && key == 'dispose' {
		return disposable_stack_prototype_native_function(name, 'dispose', 0)
	}
	if name == 'DisposableStack' && key == property_key(symbol_dispose_value()) {
		return disposable_stack_prototype_native_function(name, 'dispose', 0)
	}
	if key == property_key(symbol_to_string_tag_value()) {
		return string_value(name)
	}
	return undefined_value()
}

fn disposable_stack_prototype_reference_has_property(value Value, key string) bool {
	if key == 'disposed' {
		return true
	}
	return disposable_stack_prototype_reference_property_value(value, key).kind != .undefined
}

fn disposable_stack_prototype_own_property(value Value, key string) OwnProperty {
	if lazy_own_property_deleted(value, key) {
		return OwnProperty{}
	}
	if key == 'disposed' {
		return OwnProperty{
			exists:       true
			get:          disposable_stack_accessor_getter(value.text)
			set:          undefined_value()
			configurable: true
			accessor:     true
		}
	}
	property_value := disposable_stack_prototype_reference_property_value(value, key)
	if property_value.kind == .undefined {
		return OwnProperty{}
	}
	return OwnProperty{
		exists:       true
		value:        property_value
		writable:     key != property_key(symbol_to_string_tag_value())
		configurable: true
	}
}

fn disposable_stack_method_length(name string) int {
	return match name {
		'adopt' { 2 }
		'defer', 'use' { 1 }
		else { 0 }
	}
}

fn disposable_stack_native_owner(name string) string {
	if name.starts_with('AsyncDisposableStack.prototype.') {
		return 'AsyncDisposableStack'
	}
	return 'DisposableStack'
}

fn disposable_stack_native_method(name string) string {
	return name.all_after('${disposable_stack_native_owner(name)}.prototype.')
}

fn disposable_stack_value(name string, items []Value, disposed bool) Value {
	return disposable_stack_value_with_prototype(name, items, disposed,
		builtin_disposable_stack_prototype_object(name))
}

fn disposable_stack_value_with_prototype(name string, items []Value, disposed bool, prototype Value) Value {
	return object_value_with_prototype({}, {
		disposable_stack_disposed_key: bool_value(disposed)
		disposable_stack_kind_key:     string_value(name)
	}, prototype, name).with_items(items)
}

fn disposable_stack_value_preserve_metadata(base Value, items []Value, disposed bool) Value {
	mut hidden := base.hidden.clone()
	hidden[disposable_stack_disposed_key] = bool_value(disposed)
	return Value{
		kind:         .object
		text:         base.text
		fields:       base.fields.clone()
		hidden:       hidden
		has_proto:    base.has_proto
		proto_fields: base.proto_fields.clone()
		proto_hidden: base.proto_hidden.clone()
		extensible:   base.extensible
		sealed:       base.sealed
		frozen:       base.frozen
		items:        items.clone()
	}
}

fn (mut runtime Runtime) disposable_stack_state_value(base Value, items []Value, disposed bool) Value {
	return runtime.object_value_preserve_identity(base, disposable_stack_value_preserve_metadata(base,
		items, disposed))
}

fn (value Value) with_items(items []Value) Value {
	return Value{
		kind:         value.kind
		text:         value.text
		fields:       value.fields.clone()
		hidden:       value.hidden.clone()
		has_proto:    value.has_proto
		proto_fields: value.proto_fields.clone()
		proto_hidden: value.proto_hidden.clone()
		extensible:   value.extensible
		sealed:       value.sealed
		frozen:       value.frozen
		items:        items.clone()
	}
}

fn is_disposable_stack_object(value Value) bool {
	return value.kind == .object && value.text in ['DisposableStack', 'AsyncDisposableStack']
}

fn disposable_stack_has_state(value Value) bool {
	return value.kind == .object && disposable_stack_disposed_key in value.hidden
		&& disposable_stack_kind_key in value.hidden
}

fn disposable_stack_kind(value Value) string {
	marker := value.hidden[disposable_stack_kind_key] or { return '' }
	return if marker.kind == .str { marker.text } else { '' }
}

fn disposable_stack_is_disposed(value Value) bool {
	marker := value.hidden[disposable_stack_disposed_key] or { return false }
	return marker.truthy()
}

fn (mut runtime Runtime) new_disposable_stack(name string, _ []Expr) !Value {
	prototype := runtime.current_constructor_prototype(name,
		builtin_disposable_stack_prototype_object(name))
	return runtime.object_value_with_identity(disposable_stack_value_with_prototype(name, [],
		false, prototype))
}

fn (mut runtime Runtime) disposable_stack_construct_value(name string) Value {
	return runtime.object_value_with_identity(disposable_stack_value(name, [], false))
}

fn (mut runtime Runtime) call_disposable_stack_member(target Expr, base Value, args []Expr) !Value {
	values := runtime.eval_argument_values(args)!
	saved_updated := runtime.last_call_this_updated
	saved_value := runtime.last_call_this_value
	runtime.last_call_this_updated = false
	runtime.last_call_this_value = undefined_value()
	result := runtime.call_disposable_stack_method_values(base.text, target.value, base, values)!
	updated := runtime.last_call_this_updated
	updated_value := runtime.last_call_this_value
	runtime.last_call_this_updated = saved_updated
	runtime.last_call_this_value = saved_value
	if updated && target.args.len > 0 && target.args[0].kind == .identifier {
		runtime.assign_name(target.args[0].value, updated_value)
	}
	return result
}

fn (mut runtime Runtime) call_async_disposable_stack_member(target Expr, base Value, args []Expr) !Value {
	return runtime.call_disposable_stack_member(target, base, args)
}

fn (mut runtime Runtime) call_disposable_stack_prototype_native_values(func Value, receiver Value, values []Value) !Value {
	owner := disposable_stack_native_owner(func.text)
	method := disposable_stack_native_method(func.text)
	return runtime.call_disposable_stack_method_values(owner, method, receiver, values)
}

fn (mut runtime Runtime) call_disposable_stack_method_values(owner string, method string, receiver Value, values []Value) !Value {
	if method == 'get.disposed' {
		return runtime.disposable_stack_disposed_getter(owner, receiver)
	}
	if owner == 'AsyncDisposableStack' && method == 'disposeAsync' {
		return runtime.async_disposable_stack_dispose_values(owner, receiver)
	}
	if owner == 'DisposableStack' && method == 'dispose' {
		return runtime.disposable_stack_dispose_values(owner, receiver)
	}
	return match method {
		'adopt' {
			runtime.disposable_stack_adopt_values(owner, receiver, values)
		}
		'defer' {
			runtime.disposable_stack_defer_values(owner, receiver, values)
		}
		'move' {
			runtime.disposable_stack_move_values(owner, receiver)
		}
		'use' {
			if owner == 'AsyncDisposableStack' {
				runtime.async_disposable_stack_use_values(owner, receiver, values)
			} else {
				runtime.disposable_stack_use_values(owner, receiver, values)
			}
		}
		else {
			error('unsupported ${owner}.prototype.${method}')
		}
	}
}

fn (mut runtime Runtime) disposable_stack_receiver(owner string, receiver Value, method string) !Value {
	stack := runtime.live_identity_value(receiver)
	if !disposable_stack_has_state(stack) {
		return runtime.throw_type_error('${method} receiver lacks DisposableStack state')
	}
	if disposable_stack_kind(stack) != owner {
		return runtime.throw_type_error('${method} receiver has incompatible DisposableStack state')
	}
	return stack
}

fn (mut runtime Runtime) disposable_stack_pending_receiver(owner string, receiver Value, method string) !Value {
	stack := runtime.disposable_stack_receiver(owner, receiver, method)!
	if runtime.throwing {
		return undefined_value()
	}
	if disposable_stack_is_disposed(stack) {
		return runtime.throw_js_error('ReferenceError', '${method} receiver is disposed')
	}
	return stack
}

fn (mut runtime Runtime) disposable_stack_disposed_getter(owner string, receiver Value) Value {
	if !disposable_stack_has_state(receiver) {
		return runtime.throw_type_error('DisposableStack.prototype.disposed receiver lacks DisposableStack state')
	}
	if disposable_stack_kind(receiver) != owner {
		return runtime.throw_type_error('DisposableStack.prototype.disposed receiver has incompatible DisposableStack state')
	}
	return bool_value(disposable_stack_is_disposed(receiver))
}

fn (mut runtime Runtime) disposable_stack_defer_values(owner string, receiver Value, values []Value) !Value {
	stack := runtime.disposable_stack_pending_receiver(owner, receiver, '${owner}.prototype.defer')!
	if runtime.throwing {
		return undefined_value()
	}
	callback := if values.len > 0 { values[0] } else { undefined_value() }
	if !is_callable(callback) {
		return runtime.throw_type_error('DisposableStack.prototype.defer callback is not callable')
	}
	mut items := stack.items.clone()
	items << array_value([string_value('defer'), callback])
	runtime.replace_disposable_stack_this(runtime.disposable_stack_state_value(stack, items, false))
	return undefined_value()
}

fn (mut runtime Runtime) disposable_stack_use_values(owner string, receiver Value, values []Value) !Value {
	stack := runtime.disposable_stack_pending_receiver(owner, receiver, '${owner}.prototype.use')!
	if runtime.throwing {
		return undefined_value()
	}
	value := if values.len > 0 { values[0] } else { undefined_value() }
	if value.kind == .undefined || value.kind == .null {
		return value
	}
	if !is_constructor_return_object(value) {
		return runtime.throw_type_error('DisposableStack.prototype.use value is not an object')
	}
	disposer := runtime.object_get_property_value(value, property_key(symbol_dispose_value()))!
	if runtime.throwing {
		return undefined_value()
	}
	if disposer.kind == .undefined || disposer.kind == .null {
		return runtime.throw_type_error('DisposableStack.prototype.use value is not disposable')
	}
	if !is_callable(disposer) {
		return runtime.throw_type_error('DisposableStack.prototype.use value dispose method is not callable')
	}
	mut items := stack.items.clone()
	items << array_value([string_value('use'), value, disposer])
	runtime.replace_disposable_stack_this(runtime.disposable_stack_state_value(stack, items, false))
	return value
}

fn (mut runtime Runtime) async_disposable_stack_use_values(owner string, receiver Value, values []Value) !Value {
	stack := runtime.disposable_stack_pending_receiver(owner, receiver, '${owner}.prototype.use')!
	if runtime.throwing {
		return undefined_value()
	}
	value := if values.len > 0 { values[0] } else { undefined_value() }
	if value.kind == .undefined || value.kind == .null {
		return value
	}
	if !is_constructor_return_object(value) {
		return runtime.throw_type_error('AsyncDisposableStack.prototype.use value is not an object')
	}
	mut disposer := runtime.object_get_property_value(value,
		property_key(symbol_async_dispose_value()))!
	if runtime.throwing {
		return undefined_value()
	}
	if disposer.kind == .undefined || disposer.kind == .null {
		disposer = runtime.object_get_property_value(value, property_key(symbol_dispose_value()))!
		if runtime.throwing {
			return undefined_value()
		}
	}
	if disposer.kind == .undefined || disposer.kind == .null {
		return runtime.throw_type_error('AsyncDisposableStack.prototype.use value is not disposable')
	}
	if !is_callable(disposer) {
		return runtime.throw_type_error('AsyncDisposableStack.prototype.use value dispose method is not callable')
	}
	mut items := stack.items.clone()
	items << array_value([string_value('use'), value, disposer])
	runtime.replace_disposable_stack_this(runtime.disposable_stack_state_value(stack, items, false))
	return value
}

fn (mut runtime Runtime) disposable_stack_adopt_values(owner string, receiver Value, values []Value) !Value {
	stack := runtime.disposable_stack_pending_receiver(owner, receiver, '${owner}.prototype.adopt')!
	if runtime.throwing {
		return undefined_value()
	}
	value := if values.len > 0 { values[0] } else { undefined_value() }
	callback := if values.len > 1 { values[1] } else { undefined_value() }
	if !is_callable(callback) {
		return runtime.throw_type_error('DisposableStack.prototype.adopt callback is not callable')
	}
	mut items := stack.items.clone()
	items << array_value([string_value('adopt'), value, callback])
	runtime.replace_disposable_stack_this(runtime.disposable_stack_state_value(stack, items, false))
	return value
}

fn (mut runtime Runtime) disposable_stack_move_values(owner string, receiver Value) !Value {
	stack := runtime.disposable_stack_pending_receiver(owner, receiver, '${owner}.prototype.move')!
	if runtime.throwing {
		return undefined_value()
	}
	moved := runtime.object_value_with_identity(disposable_stack_value(owner, stack.items.clone(),
		false))
	runtime.replace_disposable_stack_this(runtime.disposable_stack_state_value(stack, [], true))
	return moved
}

fn (mut runtime Runtime) disposable_stack_dispose_values(owner string, receiver Value) !Value {
	stack := runtime.disposable_stack_receiver(owner, receiver, '${owner}.prototype.dispose')!
	if runtime.throwing {
		return undefined_value()
	}
	if disposable_stack_is_disposed(stack) {
		return undefined_value()
	}
	entries := stack.items.clone()
	disposed_stack := runtime.disposable_stack_state_value(stack, [], true)
	runtime.replace_disposable_stack_this(disposed_stack)
	mut completion := undefined_value()
	mut has_completion := false
	for offset in 0 .. entries.len {
		entry := entries[entries.len - 1 - offset]
		outcome := runtime.disposable_stack_call_entry(entry)!
		if outcome.thrown {
			if has_completion {
				completion = runtime.suppressed_error_object_value_from_values([outcome.value,
					completion])!
			} else {
				completion = outcome.value
				has_completion = true
			}
		}
	}
	runtime.replace_disposable_stack_this(disposed_stack)
	if has_completion {
		runtime.throwing = true
		runtime.throw_value = completion
	}
	return undefined_value()
}

fn (mut runtime Runtime) async_disposable_stack_dispose_values(owner string, receiver Value) !Value {
	stack := runtime.disposable_stack_receiver(owner, receiver, '${owner}.prototype.disposeAsync')!
	if runtime.throwing {
		return runtime.settled_promise(runtime.throw_value, true)
	}
	if disposable_stack_is_disposed(stack) {
		return runtime.settled_promise(undefined_value(), false)
	}
	entries := stack.items.clone()
	disposed_stack := runtime.disposable_stack_state_value(stack, [], true)
	runtime.replace_disposable_stack_this(disposed_stack)
	for offset in 0 .. entries.len {
		entry := entries[entries.len - 1 - offset]
		result := runtime.disposable_stack_call_entry_result(entry)!
		if runtime.throwing {
			thrown := runtime.throw_value
			runtime.throwing = false
			runtime.throw_value = undefined_value()
			return runtime.settled_promise(thrown, true)
		}
		runtime.await_value(result)!
	}
	runtime.replace_disposable_stack_this(disposed_stack)
	return runtime.settled_promise(undefined_value(), false)
}

fn (mut runtime Runtime) disposable_stack_call_entry(entry Value) !DisposableStackThrow {
	_ := runtime.disposable_stack_call_entry_result(entry)!
	if runtime.throwing {
		thrown := runtime.throw_value
		runtime.throwing = false
		runtime.throw_value = undefined_value()
		return DisposableStackThrow{
			thrown: true
			value:  thrown
		}
	}
	return DisposableStackThrow{}
}

fn (mut runtime Runtime) disposable_stack_call_entry_result(entry Value) !Value {
	if entry.kind != .array || entry.items.len == 0 {
		return undefined_value()
	}
	kind := entry.items[0].display()
	if kind == 'defer' && entry.items.len >= 2 {
		return runtime.call_callable_value(entry.items[1], [], undefined_value())
	}
	if kind == 'use' && entry.items.len >= 3 {
		return runtime.call_callable_value(entry.items[2], [], entry.items[1])
	}
	if kind == 'adopt' && entry.items.len >= 3 {
		return runtime.call_callable_value(entry.items[2], [entry.items[1]], undefined_value())
	}
	return undefined_value()
}

fn (mut runtime Runtime) replace_disposable_stack_this(value Value) {
	runtime.last_call_this_updated = true
	runtime.last_call_this_value = value
}
