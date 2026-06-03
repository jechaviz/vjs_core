module veloscript_core

import math

struct TemporalPlainDateTimeRoundOptions {
	smallest_unit      string
	rounding_increment i64
	rounding_mode      string
}

fn (mut runtime Runtime) temporal_plain_date_time_round_value(receiver Value, args []Value) !Value {
	options := runtime.temporal_plain_date_time_round_options(args)!
	if runtime.throwing {
		return undefined_value()
	}
	base := temporal_plain_date_time_base_fields(receiver)
	rounded := runtime.temporal_plain_date_time_round_fields(base, options)!
	if runtime.throwing {
		return undefined_value()
	}
	return runtime.temporal_plain_date_time_object_from_fields(rounded,
		temporal_calendar_id_value(receiver))
}

fn (mut runtime Runtime) temporal_plain_date_time_round_options(args []Value) !TemporalPlainDateTimeRoundOptions {
	value := if args.len > 0 { args[0] } else { undefined_value() }
	if value.kind == .str {
		unit := runtime.temporal_plain_date_time_round_unit(value, 'smallestUnit')!
		if runtime.throwing {
			return TemporalPlainDateTimeRoundOptions{}
		}
		return TemporalPlainDateTimeRoundOptions{
			smallest_unit:      unit
			rounding_increment: 1
			rounding_mode:      'halfExpand'
		}
	}
	if !is_ecmascript_object_value(value) {
		runtime.throw_type_error('Temporal.PlainDateTime.prototype.round options must be an object or string')
		return TemporalPlainDateTimeRoundOptions{}
	}
	smallest_value := runtime.object_get_property_value(value, 'smallestUnit')!
	if runtime.throwing {
		return TemporalPlainDateTimeRoundOptions{}
	}
	if smallest_value.kind == .undefined {
		runtime.throw_js_error('RangeError',
			'Temporal.PlainDateTime.prototype.round smallestUnit is required')
		return TemporalPlainDateTimeRoundOptions{}
	}
	unit := runtime.temporal_plain_date_time_round_unit(smallest_value, 'smallestUnit')!
	if runtime.throwing {
		return TemporalPlainDateTimeRoundOptions{}
	}
	increment := runtime.temporal_plain_date_time_rounding_increment_option(value)!
	if runtime.throwing {
		return TemporalPlainDateTimeRoundOptions{}
	}
	rounding_mode := runtime.temporal_duration_rounding_mode_option_default(value, 'halfExpand')!
	if runtime.throwing {
		return TemporalPlainDateTimeRoundOptions{}
	}
	runtime.temporal_plain_date_time_validate_rounding_increment(unit, increment)!
	if runtime.throwing {
		return TemporalPlainDateTimeRoundOptions{}
	}
	return TemporalPlainDateTimeRoundOptions{
		smallest_unit:      unit
		rounding_increment: increment
		rounding_mode:      rounding_mode
	}
}

fn (mut runtime Runtime) temporal_plain_date_time_round_unit(value Value, name string) !string {
	text := runtime.to_js_string_value(value)!
	if runtime.throwing {
		return ''
	}
	unit := temporal_duration_normalize_total_unit(text)
	if unit != 'day' && !temporal_time_unit_name(unit) {
		runtime.throw_js_error('RangeError',
			'Temporal.PlainDateTime.prototype.round ${name} is invalid')
		return ''
	}
	return unit
}

fn (mut runtime Runtime) temporal_plain_date_time_rounding_increment_option(options Value) !i64 {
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
			'Temporal.PlainDateTime.prototype.round roundingIncrement is out of range')
		return 1
	}
	increment := math.trunc(number)
	if increment < 1 || increment > 1000000000 {
		runtime.throw_js_error('RangeError',
			'Temporal.PlainDateTime.prototype.round roundingIncrement is out of range')
		return 1
	}
	return i64(increment)
}

fn (mut runtime Runtime) temporal_plain_date_time_validate_rounding_increment(unit string, increment i64) ! {
	if unit == 'day' && increment != 1 {
		runtime.throw_js_error('RangeError',
			'Temporal.PlainDateTime.prototype.round roundingIncrement is invalid')
		return
	}
	runtime.temporal_duration_validate_rounding_increment(unit, increment)!
}

fn (mut runtime Runtime) temporal_plain_date_time_round_fields(base TemporalZonedDateTimeBagFields, options TemporalPlainDateTimeRoundOptions) !TemporalZonedDateTimeBagFields {
	date := TemporalPlainDateParts{
		year:  base.year
		month: base.month
		day:   base.day
	}
	time := TemporalPlainTimeParts{
		hour:        base.hour
		minute:      base.minute
		second:      base.second
		millisecond: base.millisecond
		microsecond: base.microsecond
		nanosecond:  base.nanosecond
	}
	total := temporal_plain_time_day_nanoseconds(time)
	if options.smallest_unit == 'day' {
		return runtime.temporal_plain_date_time_round_day_fields(date, total, options)!
	}
	quantum := temporal_plain_date_time_round_quantum_nanoseconds(options)
	rounded_total := temporal_plain_date_time_round_time_nanoseconds(total, quantum,
		options.rounding_mode)
	overflow_days := int(rounded_total / temporal_nanoseconds_per_day)
	remainder := rounded_total % temporal_nanoseconds_per_day
	return runtime.temporal_plain_date_time_rounded_result_fields(date, remainder, overflow_days)!
}

fn (mut runtime Runtime) temporal_plain_date_time_round_day_fields(date TemporalPlainDateParts, total i64, options TemporalPlainDateTimeRoundOptions) !TemporalZonedDateTimeBagFields {
	day_offset := temporal_plain_date_time_round_day_offset(total, options.rounding_mode)
	return runtime.temporal_plain_date_time_rounded_result_fields(date, 0, day_offset)!
}

fn temporal_plain_date_time_round_quantum_nanoseconds(options TemporalPlainDateTimeRoundOptions) i64 {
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

fn temporal_plain_date_time_round_time_nanoseconds(total i64, quantum i64, rounding_mode string) i64 {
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
	return rounded
}

fn temporal_plain_date_time_round_day_offset(total i64, rounding_mode string) int {
	if total == 0 {
		return 0
	}
	half_cmp := temporal_duration_compare_twice_remainder(total, temporal_nanoseconds_per_day)
	return match rounding_mode {
		'ceil', 'expand' {
			1
		}
		'halfCeil', 'halfExpand' {
			if half_cmp >= 0 {
				1
			} else {
				0
			}
		}
		'halfFloor', 'halfTrunc' {
			if half_cmp > 0 {
				1
			} else {
				0
			}
		}
		else {
			0
		}
	}
}

fn (mut runtime Runtime) temporal_plain_date_time_rounded_result_fields(date TemporalPlainDateParts, time_nanoseconds i64, day_offset int) !TemporalZonedDateTimeBagFields {
	result_date := temporal_plain_date_add_days(date, day_offset)
	if !temporal_plain_date_in_range(result_date) {
		runtime.throw_js_error('RangeError',
			'Temporal.PlainDateTime.prototype.round result is out of range')
		return TemporalZonedDateTimeBagFields{}
	}
	result_time := temporal_plain_time_parts_from_day_nanoseconds(time_nanoseconds)
	return TemporalZonedDateTimeBagFields{
		year:        result_date.year
		month:       result_date.month
		day:         result_date.day
		hour:        result_time.hour
		minute:      result_time.minute
		second:      result_time.second
		millisecond: result_time.millisecond
		microsecond: result_time.microsecond
		nanosecond:  result_time.nanosecond
	}
}
