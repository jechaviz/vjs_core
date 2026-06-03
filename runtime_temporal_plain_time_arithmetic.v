module veloscript_core

fn (mut runtime Runtime) temporal_plain_time_add_or_subtract_value(base TemporalPlainTimeParts, args []Value, operation string) !Value {
	value := if args.len > 0 { args[0] } else { undefined_value() }
	duration := runtime.to_temporal_duration_parts(value)!
	if runtime.throwing {
		return undefined_value()
	}
	parts := temporal_plain_time_add_duration_parts(base, duration, operation)
	return runtime.temporal_plain_time_object(parts,
		runtime.current_temporal_plain_time_prototype())
}

fn (mut runtime Runtime) temporal_plain_time_difference_value(base TemporalPlainTimeParts, args []Value, operation string) !Value {
	value := if args.len > 0 { args[0] } else { undefined_value() }
	other := runtime.to_temporal_plain_time_parts(value, TemporalPlainTimeFromOptions{})!
	if runtime.throwing {
		return undefined_value()
	}
	options_value := if args.len > 1 { args[1] } else { undefined_value() }
	options := runtime.temporal_plain_time_difference_options(options_value, operation)!
	if runtime.throwing {
		return undefined_value()
	}
	base_nanoseconds := temporal_plain_time_day_nanoseconds(base)
	other_nanoseconds := temporal_plain_time_day_nanoseconds(other)
	delta := if operation == 'since' {
		base_nanoseconds - other_nanoseconds
	} else {
		other_nanoseconds - base_nanoseconds
	}
	total := temporal_instant_difference_round_total(temporal_plain_time_signed_total(delta),
		options)
	parts := temporal_duration_parts_from_signed_total(total, options.largest_unit)
	return runtime.temporal_duration_object(parts, runtime.current_temporal_duration_prototype())
}

fn (mut runtime Runtime) temporal_plain_time_difference_options(value Value, operation string) !TemporalInstantDifferenceOptions {
	if value.kind == .undefined {
		return temporal_plain_time_difference_default_options()
	}
	context := 'Temporal.PlainTime.prototype.${operation}'
	if !is_ecmascript_object_value(value) {
		runtime.throw_type_error('${context} options must be an object')
		return TemporalInstantDifferenceOptions{}
	}
	largest_value := runtime.object_get_property_value(value, 'largestUnit')!
	if runtime.throwing {
		return TemporalInstantDifferenceOptions{}
	}
	largest_unit := runtime.temporal_plain_time_difference_unit_value(largest_value, true)!
	if runtime.throwing {
		return TemporalInstantDifferenceOptions{}
	}
	increment := runtime.temporal_instant_rounding_increment_option(value)!
	if runtime.throwing {
		return TemporalInstantDifferenceOptions{}
	}
	rounding_mode := runtime.temporal_duration_rounding_mode_option_default(value, 'trunc')!
	if runtime.throwing {
		return TemporalInstantDifferenceOptions{}
	}
	smallest_value := runtime.object_get_property_value(value, 'smallestUnit')!
	if runtime.throwing {
		return TemporalInstantDifferenceOptions{}
	}
	smallest_unit := runtime.temporal_plain_time_difference_unit_value(smallest_value, false)!
	if runtime.throwing {
		return TemporalInstantDifferenceOptions{}
	}
	return runtime.temporal_plain_time_difference_validated_options(largest_unit, smallest_unit,
		increment, rounding_mode, context)!
}

fn temporal_plain_time_difference_default_options() TemporalInstantDifferenceOptions {
	return TemporalInstantDifferenceOptions{
		largest_unit:       'hour'
		smallest_unit:      'nanosecond'
		rounding_increment: 1
		rounding_mode:      'trunc'
	}
}

fn (mut runtime Runtime) temporal_plain_time_difference_unit_value(value Value, allow_auto bool) !string {
	if value.kind == .undefined {
		return ''
	}
	text := runtime.to_js_string_value(value)!
	if runtime.throwing {
		return ''
	}
	if allow_auto && text == 'auto' {
		return 'auto'
	}
	unit := temporal_duration_normalize_total_unit(text)
	if unit == '' {
		return '#invalid'
	}
	return unit
}

fn (mut runtime Runtime) temporal_plain_time_difference_validated_options(largest_unit string, smallest_unit string, increment i64, rounding_mode string, context string) !TemporalInstantDifferenceOptions {
	smallest := if smallest_unit == '' { 'nanosecond' } else { smallest_unit }
	largest := if largest_unit == '' || largest_unit == 'auto' { 'hour' } else { largest_unit }
	if !temporal_time_unit_name(largest) {
		runtime.throw_js_error('RangeError', '${context} largestUnit is invalid')
		return TemporalInstantDifferenceOptions{}
	}
	if !temporal_time_unit_name(smallest) {
		runtime.throw_js_error('RangeError', '${context} smallestUnit is invalid')
		return TemporalInstantDifferenceOptions{}
	}
	if temporal_instant_difference_unit_rank(smallest) < temporal_instant_difference_unit_rank(largest) {
		runtime.throw_js_error('RangeError', '${context} smallestUnit is larger than largestUnit')
		return TemporalInstantDifferenceOptions{}
	}
	runtime.temporal_duration_validate_rounding_increment(smallest, increment)!
	if runtime.throwing {
		return TemporalInstantDifferenceOptions{}
	}
	return TemporalInstantDifferenceOptions{
		largest_unit:       largest
		smallest_unit:      smallest
		rounding_increment: increment
		rounding_mode:      rounding_mode
	}
}

fn temporal_plain_time_signed_total(delta i64) TemporalSignedDecimal {
	if delta == 0 {
		return TemporalSignedDecimal{}
	}
	return TemporalSignedDecimal{
		sign:   if delta < 0 { -1 } else { 1 }
		digits: temporal_plain_time_abs_i64_text(delta)
	}
}

fn temporal_plain_time_abs_i64_text(value i64) string {
	if value < 0 {
		return (-value).str()
	}
	return value.str()
}

fn temporal_plain_time_add_duration_parts(base TemporalPlainTimeParts, duration TemporalDurationParts, operation string) TemporalPlainTimeParts {
	base_nanoseconds := temporal_plain_time_day_nanoseconds(base)
	delta := temporal_plain_time_duration_day_delta(duration)
	applied := if operation == 'subtract' {
		base_nanoseconds - delta
	} else {
		base_nanoseconds + delta
	}
	return temporal_plain_time_parts_from_day_nanoseconds(temporal_plain_time_floor_mod_day(applied))
}

fn temporal_plain_time_duration_day_delta(duration TemporalDurationParts) i64 {
	sign := temporal_duration_sign(duration)
	if sign == 0 {
		return 0
	}
	total := temporal_duration_time_total_nanoseconds(duration)
	_, remainder := temporal_decimal_div_mod_i64(total, temporal_nanoseconds_per_day)
	return i64(sign) * remainder
}

fn temporal_plain_time_floor_mod_day(value i64) i64 {
	remainder := value % temporal_nanoseconds_per_day
	if remainder < 0 {
		return remainder + temporal_nanoseconds_per_day
	}
	return remainder
}

fn temporal_plain_time_parts_from_day_nanoseconds(value i64) TemporalPlainTimeParts {
	mut remaining := value
	hour := int(remaining / temporal_nanoseconds_per_hour)
	remaining %= temporal_nanoseconds_per_hour
	minute := int(remaining / temporal_nanoseconds_per_minute)
	remaining %= temporal_nanoseconds_per_minute
	second := int(remaining / temporal_nanoseconds_per_second)
	remaining %= temporal_nanoseconds_per_second
	millisecond := int(remaining / temporal_nanoseconds_per_millisecond)
	remaining %= temporal_nanoseconds_per_millisecond
	microsecond := int(remaining / temporal_nanoseconds_per_microsecond)
	nanosecond := int(remaining % temporal_nanoseconds_per_microsecond)
	return TemporalPlainTimeParts{
		hour:        hour
		minute:      minute
		second:      second
		millisecond: millisecond
		microsecond: microsecond
		nanosecond:  nanosecond
	}
}
