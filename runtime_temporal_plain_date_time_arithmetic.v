module veloscript_core

fn (mut runtime Runtime) temporal_plain_date_time_add_or_subtract_value(receiver Value, args []Value, operation string) !Value {
	value := if args.len > 0 { args[0] } else { undefined_value() }
	duration_value := runtime.to_temporal_duration_parts(value)!
	if runtime.throwing {
		return undefined_value()
	}
	duration := if operation == 'subtract' {
		temporal_duration_negated_parts(duration_value)
	} else {
		duration_value
	}
	date := TemporalPlainDateParts{
		year:  temporal_plain_date_time_hidden_int(receiver, 'year')
		month: temporal_plain_date_time_hidden_int(receiver, 'month')
		day:   temporal_plain_date_time_hidden_int(receiver, 'day')
	}
	time := TemporalPlainTimeParts{
		hour:        temporal_plain_date_time_hidden_int(receiver, 'hour')
		minute:      temporal_plain_date_time_hidden_int(receiver, 'minute')
		second:      temporal_plain_date_time_hidden_int(receiver, 'second')
		millisecond: temporal_plain_date_time_hidden_int(receiver, 'millisecond')
		microsecond: temporal_plain_date_time_hidden_int(receiver, 'microsecond')
		nanosecond:  temporal_plain_date_time_hidden_int(receiver, 'nanosecond')
	}
	fields := runtime.temporal_plain_date_time_add_duration_fields(date, time, duration)!
	if runtime.throwing {
		return undefined_value()
	}
	return runtime.temporal_plain_date_time_object_from_fields(fields,
		temporal_calendar_id_value(receiver))
}

fn (mut runtime Runtime) temporal_plain_date_time_add_duration_fields(date TemporalPlainDateParts, time TemporalPlainTimeParts, duration TemporalDurationParts) !TemporalZonedDateTimeBagFields {
	date_after_units := temporal_duration_date_target(date, duration)
	clock_days, clock_remainder := temporal_plain_date_time_clock_delta(duration)
	base_time := temporal_plain_time_day_nanoseconds(time)
	applied_time := base_time + clock_remainder
	overflow_days := temporal_floor_div_i64(applied_time, temporal_nanoseconds_per_day)
	time_remainder := applied_time - overflow_days * temporal_nanoseconds_per_day
	result_date := temporal_plain_date_add_days(date_after_units, clock_days + int(overflow_days))
	if !temporal_plain_date_in_range(result_date) {
		runtime.throw_js_error('RangeError',
			'Temporal.PlainDateTime arithmetic result is out of range')
		return TemporalZonedDateTimeBagFields{}
	}
	result_time := temporal_plain_time_parts_from_day_nanoseconds(time_remainder)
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

fn temporal_plain_date_time_clock_delta(duration TemporalDurationParts) (int, i64) {
	sign := temporal_duration_sign(duration)
	if sign == 0 {
		return 0, 0
	}
	total := temporal_duration_clock_total_nanoseconds(duration)
	days_text, remainder := temporal_decimal_div_mod_i64(total, temporal_nanoseconds_per_day)
	days := int(bigint_decimal_integer_to_f64(days_text)) * sign
	return days, i64(sign) * remainder
}
