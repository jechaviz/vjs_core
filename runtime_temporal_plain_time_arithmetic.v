module veloscript_core

import math

struct TemporalPlainTimeRoundOptions {
	smallest_unit      string
	rounding_increment i64
	rounding_mode      string
}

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

fn (mut runtime Runtime) temporal_plain_time_round_value(parts TemporalPlainTimeParts, args []Value) !Value {
	options := runtime.temporal_plain_time_round_options(args)!
	if runtime.throwing {
		return undefined_value()
	}
	total := temporal_plain_time_day_nanoseconds(parts)
	quantum := temporal_plain_time_round_quantum_nanoseconds(options)
	rounded := temporal_plain_time_round_day_nanoseconds(total, quantum, options.rounding_mode)
	rounded_parts := temporal_plain_time_parts_from_day_nanoseconds(rounded)
	return runtime.temporal_plain_time_object(rounded_parts,
		runtime.current_temporal_plain_time_prototype())
}

fn (mut runtime Runtime) temporal_plain_time_round_options(args []Value) !TemporalPlainTimeRoundOptions {
	value := if args.len > 0 { args[0] } else { undefined_value() }
	if value.kind == .str {
		unit := runtime.temporal_plain_time_round_unit(value, 'smallestUnit')!
		if runtime.throwing {
			return TemporalPlainTimeRoundOptions{}
		}
		return TemporalPlainTimeRoundOptions{
			smallest_unit:      unit
			rounding_increment: 1
			rounding_mode:      'halfExpand'
		}
	}
	if !is_ecmascript_object_value(value) {
		runtime.throw_type_error('Temporal.PlainTime.prototype.round options must be an object or string')
		return TemporalPlainTimeRoundOptions{}
	}
	smallest_value := runtime.object_get_property_value(value, 'smallestUnit')!
	if runtime.throwing {
		return TemporalPlainTimeRoundOptions{}
	}
	if smallest_value.kind == .undefined {
		runtime.throw_js_error('RangeError',
			'Temporal.PlainTime.prototype.round smallestUnit is required')
		return TemporalPlainTimeRoundOptions{}
	}
	unit := runtime.temporal_plain_time_round_unit(smallest_value, 'smallestUnit')!
	if runtime.throwing {
		return TemporalPlainTimeRoundOptions{}
	}
	increment := runtime.temporal_plain_time_rounding_increment_option(value)!
	if runtime.throwing {
		return TemporalPlainTimeRoundOptions{}
	}
	rounding_mode := runtime.temporal_duration_rounding_mode_option_default(value, 'halfExpand')!
	if runtime.throwing {
		return TemporalPlainTimeRoundOptions{}
	}
	runtime.temporal_duration_validate_rounding_increment(unit, increment)!
	if runtime.throwing {
		return TemporalPlainTimeRoundOptions{}
	}
	return TemporalPlainTimeRoundOptions{
		smallest_unit:      unit
		rounding_increment: increment
		rounding_mode:      rounding_mode
	}
}

fn (mut runtime Runtime) temporal_plain_time_round_unit(value Value, name string) !string {
	text := runtime.to_js_string_value(value)!
	if runtime.throwing {
		return ''
	}
	unit := temporal_duration_normalize_total_unit(text)
	if !temporal_time_unit_name(unit) {
		runtime.throw_js_error('RangeError',
			'Temporal.PlainTime.prototype.round ${name} is invalid')
		return ''
	}
	return unit
}

fn (mut runtime Runtime) temporal_plain_time_rounding_increment_option(options Value) !i64 {
	value := runtime.object_get_property_value(options, 'roundingIncrement')!
	if runtime.throwing || value.kind == .undefined {
		return 1
	}
	number := runtime.to_number_value(value)!
	if runtime.throwing {
		return 1
	}
	if is_nan_number(number) || !is_finite_number(number) {
		runtime.throw_js_error('RangeError',
			'Temporal.PlainTime.prototype.round roundingIncrement is out of range')
		return 1
	}
	increment := math.trunc(number)
	if increment < 1 || increment > 1000000000 {
		runtime.throw_js_error('RangeError',
			'Temporal.PlainTime.prototype.round roundingIncrement is out of range')
		return 1
	}
	return i64(increment)
}

fn temporal_plain_time_round_quantum_nanoseconds(options TemporalPlainTimeRoundOptions) i64 {
	unit_nanoseconds := match options.smallest_unit {
		'hour' { temporal_nanoseconds_per_hour }
		'minute' { temporal_nanoseconds_per_minute }
		'second' { temporal_nanoseconds_per_second }
		'millisecond' { temporal_nanoseconds_per_millisecond }
		'microsecond' { temporal_nanoseconds_per_microsecond }
		else { i64(1) }
	}

	return unit_nanoseconds * options.rounding_increment
}

fn temporal_plain_time_round_day_nanoseconds(total i64, quantum i64, rounding_mode string) i64 {
	if quantum <= 1 {
		return total
	}
	quotient := total / quantum
	remainder := total % quantum
	if remainder == 0 {
		return total
	}
	mut rounded := quotient * quantum
	if temporal_plain_time_rounds_up_integer(quotient, remainder, quantum, rounding_mode) {
		rounded += quantum
	}
	return temporal_plain_time_floor_mod_day(rounded)
}

fn temporal_plain_time_rounds_up_integer(quotient i64, remainder i64, quantum i64, rounding_mode string) bool {
	half_cmp := temporal_duration_compare_twice_remainder(remainder, quantum)
	return match rounding_mode {
		'ceil', 'expand' { true }
		'halfCeil', 'halfExpand' { half_cmp >= 0 }
		'halfFloor', 'halfTrunc' { half_cmp > 0 }
		'halfEven' { half_cmp > 0 || (half_cmp == 0 && quotient % 2 != 0) }
		else { false }
	}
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
