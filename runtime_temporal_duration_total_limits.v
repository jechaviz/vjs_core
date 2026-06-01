module veloscript_core

import math

fn (mut runtime Runtime) temporal_duration_validate_total_relative_to(value Value, relative_to TemporalPlainDateParts, unit string, parts TemporalDurationParts) ! {
	if value.kind == .undefined {
		return
	}
	runtime.temporal_duration_validate_total_plain_date_target(relative_to, unit, parts)!
	if runtime.throwing {
		return
	}
	if value.kind == .str {
		runtime.temporal_duration_validate_total_relative_to_string(value.text, relative_to, unit,
			parts)!
		return
	}
	if value.kind == .object && value.text == temporal_zoned_date_time_name {
		epoch_value := value.hidden['epochNanoseconds'] or { return }
		if epoch_value.kind == .bigint {
			runtime.temporal_duration_validate_total_zoned_epoch_text(epoch_value.text,
				relative_to, unit, parts)!
			return
		}
		epoch_nanoseconds := temporal_zoned_date_time_epoch_nanoseconds(value) or { return }
		runtime.temporal_duration_validate_total_zoned_epoch(epoch_nanoseconds, relative_to, unit,
			parts)!
	}
}

fn (mut runtime Runtime) temporal_duration_validate_total_plain_date_target(relative_to TemporalPlainDateParts, unit string, parts TemporalDurationParts) ! {
	target := temporal_duration_date_target(relative_to, parts)
	if !temporal_plain_date_in_range(target) {
		runtime.throw_js_error('RangeError',
			'Temporal.Duration.prototype.total target PlainDate out of range')
		return
	}
	time_days := temporal_duration_total_time_extra_days(parts)
	mut time_target := target
	if time_days == 0 {
		time_target = target
	} else {
		time_target = temporal_plain_date_add_days(target, time_days)
	}
	if !temporal_plain_date_in_range(time_target) {
		runtime.throw_js_error('RangeError',
			'Temporal.Duration.prototype.total target PlainDateTime out of range')
		return
	}
	if temporal_duration_total_unit_needs_day_length(unit)
		&& temporal_duration_total_time_remainder_positive(parts)
		&& temporal_plain_date_compare_to(time_target, temporal_plain_date_max_year, temporal_plain_date_max_month, temporal_plain_date_max_day) == 0 {
		runtime.throw_js_error('RangeError',
			'Temporal.Duration.prototype.total target PlainDateTime out of range')
		return
	}
}

fn (mut runtime Runtime) temporal_duration_validate_total_relative_to_string(text string, relative_to TemporalPlainDateParts, unit string, parts TemporalDurationParts) ! {
	string_parts := parse_temporal_relative_to_string(text) or { return }
	if string_parts.has_instant {
		epoch_nanoseconds := temporal_relative_to_epoch_nanoseconds(string_parts)
		runtime.temporal_duration_validate_total_zoned_epoch(epoch_nanoseconds, relative_to, unit,
			parts)!
		return
	}
	if temporal_duration_sign(parts) != 0
		&& temporal_relative_to_plain_datetime_below_instant_min(string_parts) {
		runtime.throw_js_error('RangeError',
			'Temporal.Duration.prototype.total relativeTo DateTime out of range')
		return
	}
}

fn (mut runtime Runtime) temporal_duration_validate_total_zoned_epoch(epoch_nanoseconds f64, relative_to TemporalPlainDateParts, unit string, parts TemporalDurationParts) ! {
	if temporal_duration_sign(parts) == 0 && !temporal_duration_total_unit_needs_day_length(unit) {
		return
	}
	if !is_finite_number(epoch_nanoseconds)
		|| temporal_abs(epoch_nanoseconds) > temporal_instant_limit_nanoseconds {
		runtime.throw_js_error('RangeError',
			'Temporal.Duration.prototype.total relativeTo instant out of range')
		return
	}
	if temporal_duration_total_unit_needs_day_length(unit)
		&& epoch_nanoseconds > temporal_duration_total_max_day_relative_epoch_nanoseconds() {
		runtime.throw_js_error('RangeError',
			'Temporal.Duration.prototype.total relativeTo ZonedDateTime out of range')
		return
	}
	if temporal_duration_sign(parts) == 0 {
		return
	}
	target := epoch_nanoseconds + temporal_duration_target_nanosecond_delta(parts, relative_to)
	if !is_finite_number(target) || temporal_abs(target) > temporal_instant_limit_nanoseconds {
		runtime.throw_js_error('RangeError',
			'Temporal.Duration.prototype.total target ZonedDateTime out of range')
		return
	}
}

fn (mut runtime Runtime) temporal_duration_validate_total_zoned_epoch_text(epoch_text string, relative_to TemporalPlainDateParts, unit string, parts TemporalDurationParts) ! {
	runtime.temporal_duration_validate_total_zoned_epoch(epoch_text.f64(), relative_to, unit, parts)!
	if runtime.throwing {
		return
	}
	runtime.temporal_duration_validate_total_zoned_time_target_text(epoch_text, parts)!
}

fn (mut runtime Runtime) temporal_duration_validate_total_zoned_time_target_text(epoch_text string, parts TemporalDurationParts) ! {
	clock := temporal_duration_signed_clock_nanoseconds(parts)
	if clock.sign == 0 {
		return
	}
	delta := if clock.sign < 0 { '-' + clock.digits } else { clock.digits }
	target := bigint_decimal_add_text(epoch_text, delta)
	limit := temporal_instant_limit_nanoseconds_text()
	if bigint_decimal_compare_text(target, limit) > 0
		|| bigint_decimal_compare_text(target, '-' + limit) < 0 {
		runtime.throw_js_error('RangeError',
			'Temporal.Duration.prototype.total target ZonedDateTime out of range')
		return
	}
}

fn temporal_duration_total_unit_needs_day_length(unit string) bool {
	return unit in ['year', 'month', 'week', 'day']
}

fn temporal_instant_limit_nanoseconds_text() string {
	return '8640000000000000000000'
}

fn temporal_duration_total_max_day_relative_epoch_nanoseconds() f64 {
	return temporal_instant_limit_nanoseconds - temporal_day_nanoseconds_f64
}

fn temporal_relative_to_epoch_nanoseconds(parts TemporalRelativeToStringParts) f64 {
	return f64(temporal_relative_to_unix_epoch_second(parts)) * 1000000000.0 + f64(parts.nanosecond)
}

fn temporal_relative_to_unix_epoch_second(parts TemporalRelativeToStringParts) i64 {
	return temporal_relative_to_epoch_second(parts) - temporal_instant_boundary_second(1970, 1, 1)
}

fn temporal_relative_to_plain_datetime_below_instant_min(parts TemporalRelativeToStringParts) bool {
	return temporal_plain_date_compare_to(parts.date, temporal_instant_min_year,
		temporal_instant_min_month, temporal_instant_min_day) < 0
}

fn temporal_duration_total_time_extra_days(parts TemporalDurationParts) int {
	time_seconds := temporal_duration_time_total_seconds(parts)
	if time_seconds == 0 {
		return 0
	}
	return int(math.floor(time_seconds / 86400.0))
}

fn temporal_duration_total_time_remainder_positive(parts TemporalDurationParts) bool {
	time_seconds := temporal_duration_time_total_seconds(parts)
	if time_seconds == 0 {
		return false
	}
	whole_days := math.floor(time_seconds / 86400.0)
	return time_seconds - whole_days * 86400.0 > 0
}
