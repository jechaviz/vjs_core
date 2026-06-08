module veloscript_core

import math

const bound_function_native = '__bound_function__'
const restricted_function_thrower_native = 'Intrinsic.ThrowTypeError'

struct BoundFunctionSlot {
	target   Value
	this_arg Value
	args     []Value
}

fn has_function_member(name string) bool {
	return name == 'call' || name == 'apply' || name == 'bind' || name == 'toString'
		|| name == function_symbol_has_instance_key()
}

fn function_prototype_method_names() []string {
	return ['constructor', 'call', 'apply', 'bind', 'toString']
}

fn restricted_function_thrower_value() Value {
	return function_with_metadata(native_function_value(restricted_function_thrower_native, 0), '',
		0)
}

fn add_restricted_function_accessors(mut hidden map[string]Value) {
	thrower := restricted_function_thrower_value()
	hidden[accessor_get_key('caller')] = thrower
	hidden[accessor_set_key('caller')] = thrower
	hidden[accessor_get_key('arguments')] = thrower
	hidden[accessor_set_key('arguments')] = thrower
}

fn function_symbol_has_instance_key() string {
	return property_key(symbol_has_instance_value())
}

fn function_prototype_is_reference(value Value) bool {
	if value.kind != .object || value.text != 'Function' {
		return false
	}
	identity := object_identity(value) or { return false }
	return identity == 'object:Function.prototype' || identity == 'object:other.Function.prototype'
}

fn function_prototype_callable_value(value Value) bool {
	return function_prototype_is_reference(value)
}

fn function_value_with_default_internal_prototype(value Value) Value {
	return function_value_with_internal_prototype_for_realm(value, value_realm(value))
}

fn function_value_with_internal_prototype_for_realm(value Value, realm string) Value {
	if !ordinary_function_needs_default_internal_prototype(value) {
		return value
	}
	return function_value_with_internal_prototype(value, default_realm_prototype(realm, 'Function'))
}

fn ordinary_function_needs_default_internal_prototype(value Value) bool {
	return value.kind in [.func, .native_func] && !value.has_proto
		&& object_prototype_storage_key !in value.hidden && !is_generator_function(value)
		&& !is_async_function(value) && !is_async_generator_function(value)
}

fn (mut runtime Runtime) call_function_prototype_object(args []Expr) !Value {
	runtime.eval_argument_values(args)!
	if runtime.throwing {
		return undefined_value()
	}
	return undefined_value()
}

fn function_prototype_reference_property_value(value Value, key string) Value {
	if !function_prototype_is_reference(value) {
		return undefined_value()
	}
	if function_prototype_restricted_accessor_storage_key(key) {
		return restricted_function_thrower_value()
	}
	if key == 'constructor' {
		return global_native_function('Function')
	}
	if !has_function_member(key) {
		return undefined_value()
	}
	return function_member_value(key)
}

fn function_prototype_reference_has_property(value Value, key string) bool {
	if function_prototype_restricted_accessor_name(key) {
		return function_prototype_is_reference(value)
	}
	return function_prototype_reference_property_value(value, key).kind != .undefined
}

fn function_prototype_restricted_accessor_name(key string) bool {
	return key == 'caller' || key == 'arguments'
}

fn function_restricted_accessor_read(value Value, key string) bool {
	return value.kind in [.func, .native_func] && function_prototype_restricted_accessor_name(key)
		&& function_uses_restricted_caller_accessor(value)
}

fn function_restricted_accessor_own_property(base Value, key string) OwnProperty {
	if !function_restricted_accessor_read(base, key) {
		return OwnProperty{}
	}
	thrower := restricted_function_thrower_value()
	return OwnProperty{
		exists:       true
		get:          thrower
		set:          thrower
		configurable: true
		accessor:     true
	}
}

fn function_prototype_restricted_accessor_storage_key(key string) bool {
	return key == accessor_get_key('caller') || key == accessor_set_key('caller')
		|| key == accessor_get_key('arguments') || key == accessor_set_key('arguments')
}

fn function_member_value(name string) Value {
	if has_function_member(name) {
		return function_with_metadata(native_function_value('Function.prototype.${name}', 0),
			function_member_display_name(name), function_member_length(name))
	}
	return undefined_value()
}

fn function_member_length(name string) int {
	if name == function_symbol_has_instance_key() {
		return 1
	}
	return match name {
		'apply' { 2 }
		'call', 'bind' { 1 }
		'toString' { 0 }
		else { 0 }
	}
}

fn function_member_display_name(name string) string {
	if name == function_symbol_has_instance_key() {
		return '[Symbol.hasInstance]'
	}
	return name
}

fn (mut runtime Runtime) call_function_member(name string, target Value, args []Expr) !Value {
	values := runtime.eval_argument_values(args)!
	return match name {
		'call' { runtime.function_call_member_values(target, values, args) }
		else { runtime.call_function_member_values(name, target, values) }
	}
}

fn (mut runtime Runtime) call_function_member_values(name string, target Value, values []Value) !Value {
	if name == function_symbol_has_instance_key() {
		value := if values.len > 0 { values[0] } else { undefined_value() }
		return bool_value(runtime.ordinary_has_instance(target, value)!)
	}
	return match name {
		'apply' { runtime.function_apply_values(target, values) }
		'bind' { runtime.function_bind_values(target, values) }
		'toString' { runtime.function_to_string_value(target) }
		else { error('unsupported Function.prototype.${name}') }
	}
}

fn (mut runtime Runtime) function_call_member_values(target Value, values []Value, arg_exprs []Expr) !Value {
	result := runtime.function_call_values(target, values)!
	if runtime.throwing {
		return result
	}
	if runtime.last_call_this_updated && native_call_updates_first_argument(target)
		&& arg_exprs.len > 1 {
		name := call_receiver_writeback_name(arg_exprs[1])
		if name != '' {
			runtime.assign_name(name, runtime.last_call_this_value)
		}
		runtime.last_call_this_updated = false
		runtime.last_call_this_value = undefined_value()
		return result
	}
	if runtime.last_call_this_updated && arg_exprs.len > 0 {
		name := call_receiver_writeback_name(arg_exprs[0])
		if name != '' {
			runtime.assign_name(name, runtime.last_call_this_value)
		}
		runtime.last_call_this_updated = false
		runtime.last_call_this_value = undefined_value()
		return result
	}
	if should_write_back_call_receiver(target) && arg_exprs.len > 0
		&& call_receiver_writeback_name(arg_exprs[0]) != '' {
		runtime.assign_name(arg_exprs[0].value, result)
	}
	return result
}

fn call_receiver_writeback_name(expr Expr) string {
	if expr.kind != .identifier {
		return ''
	}
	if is_unassignable_call_receiver_name(expr.value) {
		return ''
	}
	return expr.value
}

fn is_unassignable_call_receiver_name(name string) bool {
	return match name {
		'true', 'false', 'null', 'undefined', 'NaN', 'Infinity' { true }
		else { false }
	}
}

fn should_write_back_call_receiver(target Value) bool {
	return target.kind == .native_func
		&& (target.text == 'Array.prototype.fill' || target.text == 'Array.prototype.copyWithin')
}

fn native_call_updates_this(target Value) bool {
	return target.kind == .native_func && (array_native_call_updates_this(target.text)
		|| typed_array_native_call_updates_this(target.text)
		|| date_native_call_updates_this(target.text)
		|| weak_ref_native_call_updates_this(target.text))
}

fn array_native_call_updates_this(name string) bool {
	return match name {
		'Array.prototype.pop', 'Array.prototype.push', 'Array.prototype.reverse',
		'Array.prototype.shift', 'Array.prototype.sort', 'Array.prototype.splice',
		'Array.prototype.unshift' {
			true
		}
		else {
			false
		}
	}
}

fn typed_array_native_call_updates_this(name string) bool {
	return is_typed_array_prototype_native(name)
		&& typed_array_native_method_updates_this(typed_array_prototype_native_name(name))
}

fn typed_array_native_method_updates_this(name string) bool {
	return match name {
		'copyWithin', 'fill', 'reverse', 'set', 'sort' { true }
		else { false }
	}
}

fn date_native_call_updates_this(name string) bool {
	return is_date_prototype_native(name)
		&& is_date_setter_method(name.all_after('Date.prototype.'))
}

fn (mut runtime Runtime) function_to_string_value(target Value) !Value {
	if !is_callable(target) && !function_prototype_callable_value(target) {
		return runtime.throw_type_error('Function.prototype.toString receiver is not callable')
	}
	return string_value(function_source_text(target))
}

fn function_source_text(target Value) string {
	if source := target.hidden[function_source_storage_key] {
		if source.kind == .str {
			return source.text
		}
	}
	if target.kind == .native_func {
		name := if is_bound_function(target) { '' } else { function_display_name(target) }
		return native_function_source_text(name)
	}
	if target.kind != .func {
		return native_function_source_text('')
	}
	name := function_display_name(target)
	return native_function_source_text(name)
}

fn native_function_source_text(name string) string {
	if name == '' {
		return 'function () { [native code] }'
	}
	return 'function ${name}() { [native code] }'
}

fn (mut runtime Runtime) function_call_values(target Value, values []Value) !Value {
	this_arg := if values.len > 0 { values[0] } else { undefined_value() }
	call_args := if values.len > 1 { values[1..] } else { []Value{} }
	return runtime.call_callable_value(target, call_args, this_arg)
}

fn (mut runtime Runtime) function_apply_values(target Value, values []Value) !Value {
	this_arg := if values.len > 0 { values[0] } else { undefined_value() }
	if values.len < 2 || values[1].kind == .undefined || values[1].kind == .null {
		return runtime.call_callable_value(target, []Value{}, this_arg)
	}
	call_args := runtime.array_argument_list_items(values[1])!
	if runtime.throwing {
		return undefined_value()
	}
	return runtime.call_callable_value(target, call_args, this_arg)
}

fn (mut runtime Runtime) function_bind_values(target Value, values []Value) !Value {
	if !is_callable(target) {
		return runtime.throw_type_error('Function.prototype.bind target is not callable')
	}
	this_arg := if values.len > 0 { values[0] } else { undefined_value() }
	bound_args := if values.len > 1 { values[1..] } else { []Value{} }
	length := runtime.bound_function_length(target, bound_args.len)!
	if runtime.throwing {
		return undefined_value()
	}
	name := runtime.bound_function_name(target)!
	if runtime.throwing {
		return undefined_value()
	}
	slot := runtime.bound_functions.len
	runtime.bound_functions << BoundFunctionSlot{
		target:   target
		this_arg: this_arg
		args:     bound_args.clone()
	}
	mut result := function_with_metadata_number(native_function_value(bound_function_native, slot),
		'bound ${name}', length)
	realm := value_realm(target)
	return value_with_realm(function_value_with_internal_prototype_for_realm(result, realm), realm)
}

fn function_with_metadata(value Value, name string, length int) Value {
	return function_with_metadata_number(value, name, f64(length))
}

fn function_with_metadata_number(value Value, name string, length f64) Value {
	mut hidden := value.hidden.clone()
	hidden['name'] = string_value(name)
	hidden['length'] = number_value(length)
	return value.with_hidden_static_methods(hidden)
}

fn (mut runtime Runtime) bound_function_length(target Value, bound_arg_count int) !f64 {
	if !own_property(target, 'length').exists {
		return 0
	}
	length_value := runtime.object_get_property_value(target, 'length')!
	if runtime.throwing || length_value.kind != .number {
		return 0
	}
	target_len := bound_function_length_number(length_value.number)
	if target_len == math.inf(1) {
		return target_len
	}
	length := target_len - f64(bound_arg_count)
	if length < 0 {
		return 0
	}
	return length
}

fn bound_function_length_number(number f64) f64 {
	if is_nan_number(number) || number <= 0 {
		return 0
	}
	if number == math.inf(1) {
		return math.inf(1)
	}
	return math.floor(number)
}

fn (mut runtime Runtime) bound_function_name(target Value) !string {
	name_value := runtime.object_get_property_value(target, 'name')!
	if runtime.throwing || name_value.kind != .str {
		return ''
	}
	return name_value.text
}

fn function_declared_length(value Value) int {
	if length := value.hidden['length'] {
		if length.kind == .number && length.number > 0 {
			return int(length.number)
		}
		return 0
	}
	if value.kind != .func {
		return native_function_declared_length(value.text)
	}
	for index, _ in value.params {
		if index < value.defaults.len && value.defaults[index].kind != .empty {
			return index
		}
	}
	return value.params.len
}

fn native_function_declared_length(name string) int {
	if name.starts_with('Function.prototype.') {
		return function_member_length(name.all_after('Function.prototype.'))
	}
	if name.starts_with('Global.') {
		constructor_name := name.all_after('Global.')
		return match constructor_name {
			'eval', 'parseFloat', 'isNaN', 'isFinite', 'encodeURI', 'decodeURI',
			'encodeURIComponent', 'decodeURIComponent', 'escape', 'unescape' {
				1
			}
			'parseInt', 'setTimeout' {
				2
			}
			'Array', 'ArrayBuffer', 'BigInt', 'Boolean', 'DataView', 'Function', 'Number',
			'Object', 'SharedArrayBuffer', 'String' {
				1
			}
			'Date' {
				7
			}
			'Proxy' {
				2
			}
			'Error', 'EvalError', 'RangeError', 'ReferenceError', 'SyntaxError', 'TypeError',
			'URIError' {
				1
			}
			'AggregateError' {
				2
			}
			'SuppressedError' {
				3
			}
			else {
				if is_typed_array_constructor(constructor_name) {
					3
				} else {
					0
				}
			}
		}
	}
	return 0
}

fn function_display_name(value Value) string {
	if name := value.hidden['name'] {
		return name.display()
	}
	if value.kind == .func {
		return value.text
	}
	if value.kind == .native_func {
		return native_function_display_name(value.text)
	}
	return ''
}

fn native_function_display_name(name string) string {
	if name.starts_with('Function.prototype.') {
		return function_member_display_name(name.all_after('Function.prototype.'))
	}
	if name.starts_with('Global.') {
		return name.all_after('Global.')
	}
	if index := name.last_index('.') {
		return name[index + 1..]
	}
	return name
}

fn function_lazy_metadata_key(value Value, key string) bool {
	return function_virtual_metadata_key(value, key) && !stored_own_property_exists(value, key)
		&& !lazy_own_property_deleted(value, key)
}

fn function_virtual_metadata_key(value Value, key string) bool {
	return value.kind in [.func, .native_func] && (key == 'length' || key == 'name')
}

fn function_lazy_metadata_property_value(value Value, key string) Value {
	if !function_lazy_metadata_key(value, key) {
		return undefined_value()
	}
	if key == 'length' {
		return number_value(function_declared_length(value))
	}
	return string_value(function_display_name(value))
}

fn is_bound_function(func Value) bool {
	return func.kind == .native_func && func.text == bound_function_native
}

fn (mut runtime Runtime) call_bound_function_values(func Value, args []Value) !Value {
	slot := int(func.number)
	if slot < 0 || slot >= runtime.bound_functions.len {
		return error('invalid bound function slot')
	}
	bound := runtime.bound_functions[slot]
	mut call_args := bound.args.clone()
	call_args << args
	return runtime.call_callable_value(bound.target, call_args, bound.this_arg)
}

fn (mut runtime Runtime) bound_function_construct_values(func Value, args []Value, new_target Value) !Value {
	slot := int(func.number)
	if slot < 0 || slot >= runtime.bound_functions.len {
		return error('invalid bound function slot')
	}
	bound := runtime.bound_functions[slot]
	if !runtime.reflect_is_constructor_value(bound.target) {
		return runtime.throw_type_error('new target is not a constructor')
	}
	mut construct_args := bound.args.clone()
	construct_args << args
	effective_new_target := if same_value(func, new_target) { bound.target } else { new_target }
	return runtime.reflect_construct_target(bound.target, construct_args, effective_new_target)
}

fn (mut runtime Runtime) call_callable_value(target Value, args []Value, this_arg Value) !Value {
	effective_this := runtime.callable_this_value(this_arg)
	if target.kind == .func {
		return runtime.call_user_function_values(target, args, effective_this, false)
	}
	if target.kind == .native_func {
		return runtime.call_native_function_values_with_this(target, args, effective_this)
	}
	if target.kind == .proxy {
		return runtime.call_proxy_value(target, args, effective_this)
	}
	return runtime.throw_type_error('target is not callable')
}

fn (mut runtime Runtime) call_callable_value_preserving_this_update(target Value, args []Value, this_arg Value) !Value {
	saved_updated := runtime.last_call_this_updated
	saved_value := runtime.last_call_this_value
	runtime.last_call_this_updated = false
	runtime.last_call_this_value = undefined_value()
	runtime.clear_last_call_function_update()
	result := runtime.call_callable_value(target, args, this_arg) or {
		runtime.last_call_this_updated = saved_updated
		runtime.last_call_this_value = saved_value
		return err
	}
	runtime.last_call_this_updated = saved_updated
	runtime.last_call_this_value = saved_value
	return result
}

fn (mut runtime Runtime) call_callable_value_with_this_result(target Value, args []Value, this_arg Value) !(Value, Value) {
	result, updated_this, _ := runtime.call_callable_value_with_this_update(target, args, this_arg)!
	return result, updated_this
}

fn (mut runtime Runtime) call_callable_value_with_this_update(target Value, args []Value, this_arg Value) !(Value, Value, bool) {
	saved_updated := runtime.last_call_this_updated
	saved_value := runtime.last_call_this_value
	runtime.last_call_this_updated = false
	runtime.last_call_this_value = undefined_value()
	runtime.clear_last_call_function_update()
	result := runtime.call_callable_value(target, args, this_arg)!
	updated := runtime.last_call_this_updated
	updated_this := if runtime.last_call_this_updated {
		runtime.last_call_this_value
	} else {
		this_arg
	}
	runtime.last_call_this_updated = saved_updated
	runtime.last_call_this_value = saved_value
	return result, updated_this, updated
}

fn function_prototype_own_property(base Value, key string) OwnProperty {
	if !function_prototype_is_reference(base) || lazy_own_property_deleted(base, key) {
		return OwnProperty{}
	}
	if function_prototype_restricted_accessor_name(key) {
		thrower := restricted_function_thrower_value()
		return OwnProperty{
			exists:       true
			get:          thrower
			set:          thrower
			configurable: true
			accessor:     true
		}
	}
	value := function_prototype_reference_property_value(base, key)
	if value.kind == .undefined {
		return OwnProperty{}
	}
	return OwnProperty{
		exists:       true
		value:        value
		writable:     function_prototype_property_writable(key)
		configurable: function_prototype_property_configurable(key)
	}
}

fn function_prototype_property_writable(key string) bool {
	return key != function_symbol_has_instance_key()
}

fn function_prototype_property_configurable(key string) bool {
	return key != function_symbol_has_instance_key()
}
