module veloscript_core

struct TemporalPlainTimeWithFields {
	parts   TemporalPlainTimeParts
	has_any bool
}

struct TemporalPlainTimeOptionalInt {
	defined bool
	value   int
}

fn (mut runtime Runtime) temporal_plain_time_with_value(base TemporalPlainTimeParts, args []Value) !Value {
	fields := if args.len > 0 { args[0] } else { undefined_value() }
	if !is_ecmascript_object_value(fields) {
		return runtime.throw_type_error('Temporal.PlainTime.prototype.with argument must be an object')
	}
	if fields.kind == .object && temporal_zoned_date_time_with_rejected_object_name(fields.text) {
		return runtime.throw_type_error('Temporal.PlainTime.prototype.with cannot accept a Temporal object')
	}
	merged := runtime.temporal_plain_time_with_partial_fields(fields, base)!
	if runtime.throwing {
		return undefined_value()
	}
	if !merged.has_any {
		return runtime.throw_type_error('Temporal.PlainTime.prototype.with requires at least one field')
	}
	options_value := if args.len > 1 { args[1] } else { undefined_value() }
	options := runtime.temporal_plain_time_options_from_value(options_value,
		'Temporal.PlainTime.prototype.with')!
	if runtime.throwing {
		return undefined_value()
	}
	parts := runtime.temporal_plain_time_parts_with_overflow(merged.parts, options.overflow)!
	if runtime.throwing {
		return undefined_value()
	}
	return runtime.temporal_plain_time_object(parts,
		runtime.current_temporal_plain_time_prototype())
}

fn (mut runtime Runtime) temporal_plain_time_with_partial_fields(value Value, base TemporalPlainTimeParts) !TemporalPlainTimeWithFields {
	mut hour_value := base.hour
	mut minute_value := base.minute
	mut second_value := base.second
	mut millisecond_value := base.millisecond
	mut microsecond_value := base.microsecond
	mut nanosecond_value := base.nanosecond
	mut has_any := false
	hour := runtime.temporal_plain_time_with_optional_int_field(value, 'hour')!
	if hour.defined {
		hour_value = hour.value
		has_any = true
	}
	microsecond := runtime.temporal_plain_time_with_optional_int_field(value, 'microsecond')!
	if microsecond.defined {
		microsecond_value = microsecond.value
		has_any = true
	}
	millisecond := runtime.temporal_plain_time_with_optional_int_field(value, 'millisecond')!
	if millisecond.defined {
		millisecond_value = millisecond.value
		has_any = true
	}
	minute := runtime.temporal_plain_time_with_optional_int_field(value, 'minute')!
	if minute.defined {
		minute_value = minute.value
		has_any = true
	}
	nanosecond := runtime.temporal_plain_time_with_optional_int_field(value, 'nanosecond')!
	if nanosecond.defined {
		nanosecond_value = nanosecond.value
		has_any = true
	}
	second := runtime.temporal_plain_time_with_optional_int_field(value, 'second')!
	if second.defined {
		second_value = second.value
		has_any = true
	}
	return TemporalPlainTimeWithFields{
		parts:   TemporalPlainTimeParts{
			hour:        hour_value
			minute:      minute_value
			second:      second_value
			millisecond: millisecond_value
			microsecond: microsecond_value
			nanosecond:  nanosecond_value
		}
		has_any: has_any
	}
}

fn (mut runtime Runtime) temporal_plain_time_with_optional_int_field(value Value, name string) !TemporalPlainTimeOptionalInt {
	field := runtime.object_get_property_value(value, name)!
	if runtime.throwing || field.kind == .undefined {
		return TemporalPlainTimeOptionalInt{}
	}
	return TemporalPlainTimeOptionalInt{
		defined: true
		value:   runtime.temporal_plain_time_int_value(field, name)!
	}
}
