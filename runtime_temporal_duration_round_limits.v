module veloscript_core

fn (mut runtime Runtime) temporal_duration_validate_round_relative_to_string(text string, relative_to TemporalPlainDateParts, parts TemporalDurationParts, options TemporalDurationRoundOptions) ! {
	string_parts := parse_temporal_relative_to_string(text) or { return }
	if string_parts.has_instant {
		epoch_nanoseconds := temporal_relative_to_epoch_nanoseconds(string_parts)
		runtime.temporal_duration_validate_round_string_epoch(epoch_nanoseconds, relative_to,
			parts, options)!
		return
	}
	if temporal_duration_sign(parts) != 0
		&& temporal_relative_to_plain_datetime_below_instant_min(string_parts) {
		runtime.throw_js_error('RangeError',
			'Temporal.Duration.prototype.round relativeTo DateTime out of range')
	}
}

fn (mut runtime Runtime) temporal_duration_validate_round_string_epoch(epoch_nanoseconds f64, relative_to TemporalPlainDateParts, parts TemporalDurationParts, options TemporalDurationRoundOptions) ! {
	if temporal_duration_sign(parts) == 0 && !temporal_duration_round_unit_needs_day_length(options) {
		return
	}
	if !is_finite_number(epoch_nanoseconds)
		|| temporal_abs(epoch_nanoseconds) > temporal_instant_limit_nanoseconds {
		runtime.throw_js_error('RangeError',
			'Temporal.Duration.prototype.round relativeTo instant out of range')
		return
	}
	if temporal_duration_round_unit_needs_day_length(options)
		&& epoch_nanoseconds > temporal_duration_total_max_day_relative_epoch_nanoseconds() {
		runtime.throw_js_error('RangeError',
			'Temporal.Duration.prototype.round relativeTo ZonedDateTime out of range')
		return
	}
	if temporal_duration_sign(parts) == 0 {
		return
	}
	target := epoch_nanoseconds + temporal_duration_target_nanosecond_delta(parts, relative_to)
	if !is_finite_number(target) || temporal_abs(target) > temporal_instant_limit_nanoseconds {
		runtime.throw_js_error('RangeError',
			'Temporal.Duration.prototype.round target ZonedDateTime out of range')
	}
}

fn temporal_duration_round_unit_needs_day_length(options TemporalDurationRoundOptions) bool {
	return options.largest_unit in ['year', 'month', 'week', 'day']
		|| options.smallest_unit in ['year', 'month', 'week', 'day']
}
