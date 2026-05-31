module veloscript_core

const temporal_duration_native_name = 'Global.Temporal.Duration'
const temporal_duration_name = 'Temporal.Duration'
const temporal_duration_fields = [
	'years',
	'months',
	'weeks',
	'days',
	'hours',
	'minutes',
	'seconds',
	'milliseconds',
	'microseconds',
	'nanoseconds',
]
const temporal_duration_property_bag_fields = [
	'days',
	'hours',
	'microseconds',
	'milliseconds',
	'minutes',
	'months',
	'nanoseconds',
	'seconds',
	'weeks',
	'years',
]
const temporal_duration_max_calendar_unit = 4294967295.0
const temporal_duration_max_seconds = 9007199254740991.999

struct TemporalDurationParts {
	years        f64
	months       f64
	weeks        f64
	days         f64
	hours        f64
	minutes      f64
	seconds      f64
	milliseconds f64
	microseconds f64
	nanoseconds  f64
}

struct TemporalDurationFraction {
	whole             f64
	lower_nanoseconds i64
}

fn builtin_temporal_object() Value {
	return object_value_with_prototype({}, {
		'Duration':       builtin_temporal_duration_constructor()
		'PlainDate':      builtin_temporal_plain_date_constructor()
		'PlainDateTime':  builtin_temporal_plain_date_time_constructor()
		'PlainMonthDay':  builtin_temporal_plain_month_day_constructor()
		'PlainYearMonth': builtin_temporal_plain_year_month_constructor()
		'ZonedDateTime':  builtin_temporal_zoned_date_time_constructor()
	}, builtin_object_prototype_object(), 'Temporal')
}

fn builtin_temporal_duration_constructor() Value {
	prototype := builtin_temporal_duration_prototype_object()
	mut hidden := function_with_metadata(native_function_value(temporal_duration_native_name, 0),
		'Duration', 0).hidden.clone()
	hidden['compare'] = static_native_function(temporal_duration_name, 'compare')
	hidden['from'] = static_native_function(temporal_duration_name, 'from')
	hidden['prototype'] = prototype
	hidden[descriptor_writable_key('length')] = bool_value(false)
	hidden[descriptor_writable_key('name')] = bool_value(false)
	hidden[descriptor_writable_key('prototype')] = bool_value(false)
	hidden[descriptor_configurable_key('prototype')] = bool_value(false)
	return native_function_value(temporal_duration_native_name, 0).with_hidden_static_methods(hidden)
}

fn builtin_temporal_duration_prototype_object() Value {
	tag_key := property_key(symbol_to_string_tag_value())
	mut hidden := {
		'constructor': global_native_function('Temporal.Duration')
		'total':       temporal_duration_prototype_function('total', 1)
		'toString':    temporal_duration_prototype_function('toString', 0)
		'with':        temporal_duration_prototype_function('with', 1)
		tag_key:       string_value(temporal_duration_name)
	}
	hidden[accessor_get_key('sign')] = temporal_duration_prototype_getter('sign')
	hidden[descriptor_writable_key(tag_key)] = bool_value(false)
	return builtin_object_with_prototype_identity({}, hidden, builtin_object_prototype_object(),
		'Temporal.Duration.prototype', 'Temporal.Duration.prototype')
}

fn is_temporal_native_constructor(name string) bool {
	return name == temporal_duration_native_name || name == temporal_plain_date_native_name
		|| name == temporal_plain_date_time_native_name
		|| name == temporal_plain_month_day_native_name
		|| name == temporal_plain_year_month_native_name
		|| name == temporal_zoned_date_time_native_name
}

fn is_temporal_duration_static_native(name string) bool {
	return name.starts_with('${temporal_duration_name}.')
}

fn is_temporal_duration_prototype_native(name string) bool {
	return name.starts_with('${temporal_duration_name}.prototype.')
}

fn temporal_duration_static_length(method string) int {
	return match method {
		'compare' { 2 }
		'from' { 1 }
		else { 0 }
	}
}

fn temporal_duration_prototype_function(name string, length int) Value {
	return function_with_metadata(native_function_value('${temporal_duration_name}.prototype.${name}',
		0), name, length)
}

fn temporal_duration_prototype_getter(name string) Value {
	return function_with_metadata(native_function_value('${temporal_duration_name}.prototype.get.${name}',
		0), 'get ${name}', 0)
}

fn (mut runtime Runtime) temporal_duration_construct_exprs(args []Expr) !Value {
	return runtime.temporal_duration_construct_values(runtime.eval_argument_values(args)!)!
}

fn (mut runtime Runtime) temporal_duration_construct_values(values []Value) !Value {
	parts := runtime.temporal_duration_parts_from_constructor_values(values)!
	if runtime.throwing {
		return undefined_value()
	}
	return runtime.temporal_duration_object(parts, runtime.current_temporal_duration_prototype())
}

fn (mut runtime Runtime) temporal_duration_construct_values_with_new_target(values []Value, target Value, new_target Value) !Value {
	result := runtime.temporal_duration_construct_values(values)!
	if runtime.throwing {
		return result
	}
	return runtime.reflect_apply_new_target(result, target, new_target)!
}

fn (mut runtime Runtime) temporal_duration_parts_from_constructor_values(values []Value) !TemporalDurationParts {
	mut numbers := []f64{cap: temporal_duration_fields.len}
	for index, name in temporal_duration_fields {
		numbers << runtime.temporal_duration_field_number(values, index, name)!
		if runtime.throwing {
			return TemporalDurationParts{}
		}
	}
	return runtime.temporal_duration_checked_parts(numbers)
}

fn (mut runtime Runtime) temporal_duration_field_number(values []Value, index int, name string) !f64 {
	if index >= values.len || values[index].kind == .undefined {
		return 0
	}
	number := runtime.to_number_value(values[index])!
	if runtime.throwing {
		return 0
	}
	if !is_finite_number(number) || !is_integer_number(number) {
		runtime.throw_js_error('RangeError', 'Temporal.Duration ${name} must be an integer')
		return 0
	}
	return canonical_temporal_duration_number(number)
}

fn canonical_temporal_duration_number(number f64) f64 {
	if number == 0 {
		return 0
	}
	return number
}

fn (mut runtime Runtime) temporal_duration_checked_parts(numbers []f64) !TemporalDurationParts {
	parts := temporal_duration_parts_from_numbers(numbers)
	if !temporal_duration_signs_valid(parts) {
		runtime.throw_js_error('RangeError', 'Temporal.Duration fields must not mix signs')
		return TemporalDurationParts{}
	}
	if !temporal_duration_range_valid(parts) {
		runtime.throw_js_error('RangeError', 'Temporal.Duration fields out of range')
		return TemporalDurationParts{}
	}
	return parts
}

fn temporal_duration_parts_from_numbers(numbers []f64) TemporalDurationParts {
	return TemporalDurationParts{
		years:        numbers[0]
		months:       numbers[1]
		weeks:        numbers[2]
		days:         numbers[3]
		hours:        numbers[4]
		minutes:      numbers[5]
		seconds:      numbers[6]
		milliseconds: numbers[7]
		microseconds: numbers[8]
		nanoseconds:  numbers[9]
	}
}

fn temporal_duration_signs_valid(parts TemporalDurationParts) bool {
	mut sign := 0
	for value in temporal_duration_numbers(parts) {
		if value == 0 {
			continue
		}
		value_sign := if value < 0 { -1 } else { 1 }
		if sign == 0 {
			sign = value_sign
		} else if sign != value_sign {
			return false
		}
	}
	return true
}

fn temporal_duration_range_valid(parts TemporalDurationParts) bool {
	if temporal_abs(parts.years) > temporal_duration_max_calendar_unit
		|| temporal_abs(parts.months) > temporal_duration_max_calendar_unit
		|| temporal_abs(parts.weeks) > temporal_duration_max_calendar_unit {
		return false
	}
	if temporal_abs(parts.seconds) > js_max_safe_integer {
		return false
	}
	if temporal_abs(parts.seconds) == js_max_safe_integer
		&& (temporal_abs(parts.milliseconds) >= 1000 || temporal_abs(parts.microseconds) >= 1000000
		|| temporal_abs(parts.nanoseconds) >= 1000000000) {
		return false
	}
	return temporal_abs(temporal_duration_total_seconds(parts)) <= temporal_duration_max_seconds
}

fn temporal_duration_numbers(parts TemporalDurationParts) []f64 {
	return [
		parts.years,
		parts.months,
		parts.weeks,
		parts.days,
		parts.hours,
		parts.minutes,
		parts.seconds,
		parts.milliseconds,
		parts.microseconds,
		parts.nanoseconds,
	]
}

fn (mut runtime Runtime) temporal_duration_object(parts TemporalDurationParts, prototype Value) Value {
	return runtime.object_value_with_identity(object_value_with_prototype(temporal_duration_fields_map(parts),
		{}, prototype, temporal_duration_name))
}

fn temporal_duration_fields_map(parts TemporalDurationParts) map[string]Value {
	return {
		'years':        number_value(parts.years)
		'months':       number_value(parts.months)
		'weeks':        number_value(parts.weeks)
		'days':         number_value(parts.days)
		'hours':        number_value(parts.hours)
		'minutes':      number_value(parts.minutes)
		'seconds':      number_value(parts.seconds)
		'milliseconds': number_value(parts.milliseconds)
		'microseconds': number_value(parts.microseconds)
		'nanoseconds':  number_value(parts.nanoseconds)
	}
}

fn (runtime Runtime) current_temporal_duration_prototype() Value {
	temporal := runtime.lookup('Temporal') or {
		return builtin_temporal_duration_prototype_object()
	}
	constructor := object_property_lookup(temporal, 'Duration')
	prototype := runtime.live_identity_value(object_property_lookup(constructor, 'prototype'))
	if is_object_like_prototype(prototype) {
		return prototype
	}
	return builtin_temporal_duration_prototype_object()
}

fn (mut runtime Runtime) call_temporal_duration_static_values(name string, args []Value) !Value {
	return match name {
		'compare' { runtime.temporal_duration_compare_values(args)! }
		'from' { runtime.temporal_duration_from_values(args)! }
		else { error('unsupported ${temporal_duration_name}.${name}') }
	}
}

fn (mut runtime Runtime) temporal_duration_from_values(args []Value) !Value {
	value := if args.len > 0 { args[0] } else { undefined_value() }
	parts := runtime.to_temporal_duration_parts(value)!
	if runtime.throwing {
		return undefined_value()
	}
	return runtime.temporal_duration_object(parts, runtime.current_temporal_duration_prototype())
}

fn (mut runtime Runtime) to_temporal_duration_parts(value Value) !TemporalDurationParts {
	if value.kind == .str {
		return runtime.temporal_duration_parts_from_string(value.text)
	}
	if is_ecmascript_object_value(value) {
		if temporal_duration_object_has_fields(value) {
			return runtime.temporal_duration_parts_from_object_fields(value)!
		}
		return runtime.temporal_duration_parts_from_property_bag(value)!
	}
	runtime.throw_type_error('Temporal.Duration value expected')
	return TemporalDurationParts{}
}

fn temporal_duration_object_has_fields(value Value) bool {
	for name in temporal_duration_fields {
		if !stored_own_property_exists(value, name) {
			return false
		}
	}
	return true
}

fn (mut runtime Runtime) temporal_duration_parts_from_object_fields(value Value) !TemporalDurationParts {
	mut numbers := []f64{cap: temporal_duration_fields.len}
	for name in temporal_duration_fields {
		field := object_property_lookup(value, name)
		if field.kind != .number {
			runtime.throw_type_error('Temporal.Duration field ${name} is invalid')
			return TemporalDurationParts{}
		}
		numbers << field.number
	}
	return runtime.temporal_duration_checked_parts(numbers)
}

fn (mut runtime Runtime) temporal_duration_parts_from_property_bag(value Value) !TemporalDurationParts {
	mut field_numbers := map[string]f64{}
	mut found := false
	for name in temporal_duration_property_bag_fields {
		field := runtime.object_get_property_value(value, name)!
		if runtime.throwing {
			return TemporalDurationParts{}
		}
		if field.kind == .undefined {
			continue
		}
		found = true
		number := runtime.to_number_value(field)!
		if runtime.throwing {
			return TemporalDurationParts{}
		}
		if !is_finite_number(number) || !is_integer_number(number) {
			runtime.throw_js_error('RangeError',
				'Temporal.Duration property ${name} must be an integer')
			return TemporalDurationParts{}
		}
		field_numbers[name] = canonical_temporal_duration_number(number)
	}
	if !found {
		runtime.throw_type_error('Temporal.Duration property bag has no duration fields')
		return TemporalDurationParts{}
	}
	numbers := temporal_duration_numbers_from_field_map(field_numbers)
	return runtime.temporal_duration_checked_parts(numbers)
}

fn temporal_duration_numbers_from_field_map(field_numbers map[string]f64) []f64 {
	mut numbers := []f64{cap: temporal_duration_fields.len}
	for name in temporal_duration_fields {
		numbers << field_numbers[name] or { 0 }
	}
	return numbers
}

fn (mut runtime Runtime) temporal_duration_parts_from_string(text string) !TemporalDurationParts {
	parsed := parse_temporal_duration_string(text) or {
		runtime.throw_js_error('RangeError', 'invalid Temporal.Duration string')
		return TemporalDurationParts{}
	}
	return runtime.temporal_duration_checked_parts(temporal_duration_numbers(parsed))
}

fn parse_temporal_duration_string(text string) ?TemporalDurationParts {
	if text.len < 2 {
		return none
	}
	mut sign := 1.0
	mut index := 0
	if text[index] == `-` || text[index] == `+` {
		if text[index] == `-` {
			sign = -1
		}
		index++
	}
	if index >= text.len || text[index] != `P` {
		return none
	}
	index++
	mut in_time := false
	mut numbers := []f64{len: temporal_duration_fields.len, init: 0}
	mut seen := false
	for index < text.len {
		if text[index] == `T` {
			in_time = true
			index++
			continue
		}
		start := index
		for index < text.len && (is_digit_byte(text[index]) || text[index] == `.`) {
			index++
		}
		if start == index || index >= text.len {
			return none
		}
		raw := text[start..index]
		unit := text[index]
		index++
		seen = true
		if raw.contains('.') {
			fraction := temporal_duration_fractional_time_unit(raw, unit, in_time) or {
				return none
			}
			temporal_duration_apply_fractional_time_unit(mut numbers, unit, fraction.whole,
				fraction.lower_nanoseconds, sign)
			continue
		}
		value := raw.f64() * sign
		match unit {
			`Y` {
				numbers[0] = value
			}
			`M` {
				if in_time {
					numbers[5] = value
				} else {
					numbers[1] = value
				}
			}
			`W` {
				numbers[2] = value
			}
			`D` {
				numbers[3] = value
			}
			`H` {
				numbers[4] = value
			}
			`S` {
				numbers[6] = value
			}
			else {
				return none
			}
		}
	}
	if !seen {
		return none
	}
	return temporal_duration_parts_from_numbers(numbers)
}

fn temporal_duration_fractional_time_unit(raw string, unit u8, in_time bool) ?TemporalDurationFraction {
	parts := raw.split('.')
	if parts.len != 2 || parts[0] == '' || parts[1] == '' || parts[1].len > 9 || !in_time {
		return none
	}
	scale := match unit {
		`H` { 3600000000000.0 }
		`M` { 60000000000.0 }
		`S` { 1000000000.0 }
		else { return none }
	}

	whole := parts[0].f64()
	fraction := ('0.' + parts[1]).f64()
	return TemporalDurationFraction{
		whole:             whole
		lower_nanoseconds: temporal_duration_round_positive(fraction * scale)
	}
}

fn temporal_duration_round_positive(value f64) i64 {
	return i64(value + 0.5)
}

fn temporal_duration_apply_fractional_time_unit(mut numbers []f64, unit u8, whole f64, lower_nanoseconds i64, sign f64) {
	match unit {
		`H` {
			numbers[4] = whole * sign
			temporal_duration_apply_subseconds(mut numbers, lower_nanoseconds, 5, sign)
		}
		`M` {
			numbers[5] = whole * sign
			temporal_duration_apply_subseconds(mut numbers, lower_nanoseconds, 6, sign)
		}
		`S` {
			numbers[6] = whole * sign
			temporal_duration_apply_subseconds(mut numbers, lower_nanoseconds, 7, sign)
		}
		else {}
	}
}

fn temporal_duration_apply_subseconds(mut numbers []f64, total_nanoseconds i64, start_field int, sign f64) {
	mut remaining := total_nanoseconds
	if start_field <= 5 {
		minutes := remaining / 60000000000
		numbers[5] = f64(minutes) * sign
		remaining %= 60000000000
	}
	if start_field <= 6 {
		seconds := remaining / 1000000000
		numbers[6] = f64(seconds) * sign
		remaining %= 1000000000
	}
	if start_field <= 7 {
		milliseconds := remaining / 1000000
		numbers[7] = f64(milliseconds) * sign
		remaining %= 1000000
	}
	microseconds := remaining / 1000
	numbers[8] = f64(microseconds) * sign
	numbers[9] = f64(remaining % 1000) * sign
}

fn is_digit_byte(ch u8) bool {
	return ch >= `0` && ch <= `9`
}

fn temporal_duration_total_seconds(parts TemporalDurationParts) f64 {
	return parts.days * 86400 + parts.hours * 3600 + parts.minutes * 60 + parts.seconds +
		parts.milliseconds / 1000 + parts.microseconds / 1000000 + parts.nanoseconds / 1000000000
}

fn temporal_abs(value f64) f64 {
	if value < 0 {
		return -value
	}
	return value
}

fn (mut runtime Runtime) call_temporal_duration_prototype_native_values(func Value, receiver Value, args []Value) !Value {
	method := func.text.all_after('${temporal_duration_name}.prototype.')
	parts := runtime.temporal_duration_receiver_parts(receiver, method)!
	if runtime.throwing {
		return undefined_value()
	}
	return match method {
		'get.sign' { number_value(temporal_duration_sign(parts)) }
		'toString' { runtime.temporal_duration_to_string_value(parts, args)! }
		'total' { runtime.temporal_duration_total_value(parts, args)! }
		'with' { runtime.temporal_duration_with_value(parts, args)! }
		else { error('unsupported ${temporal_duration_name}.prototype.${method}') }
	}
}

fn (mut runtime Runtime) temporal_duration_receiver_parts(receiver Value, method string) !TemporalDurationParts {
	if receiver.kind == .object && temporal_duration_object_has_fields(receiver)
		&& (receiver.text == temporal_duration_name
		|| object_prototype_chain_contains(runtime.current_temporal_duration_prototype(), receiver)) {
		return runtime.temporal_duration_parts_from_object_fields(receiver)!
	}
	runtime.throw_type_error('Temporal.Duration.prototype.${method} receiver is not a Temporal.Duration')
	return TemporalDurationParts{}
}

fn (mut runtime Runtime) temporal_duration_total_value(parts TemporalDurationParts, args []Value) !Value {
	unit_value := if args.len > 0 { args[0] } else { undefined_value() }
	unit := if unit_value.kind == .object {
		property := runtime.object_get_property_value(unit_value, 'unit')!
		if runtime.throwing {
			return undefined_value()
		}
		property.display()
	} else {
		unit_value.display()
	}
	return match unit {
		'second', 'seconds' { number_value(temporal_duration_total_seconds(parts)) }
		else { runtime.throw_js_error('RangeError', 'unsupported Temporal.Duration total unit') }
	}
}
