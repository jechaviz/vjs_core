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
