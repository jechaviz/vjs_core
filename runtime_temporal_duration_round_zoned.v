module veloscript_core

fn temporal_duration_round_uses_zoned_time_remainder(parts TemporalDurationParts, options TemporalDurationRoundOptions) bool {
	return options.relative_to.kind == .object
		&& options.relative_to.text == temporal_zoned_date_time_name && options.smallest_unit != ''
		&& temporal_duration_round_unit_rank(options.smallest_unit) > temporal_duration_round_unit_rank('day')
		&& temporal_duration_round_unit_rank(options.largest_unit) <= temporal_duration_round_unit_rank('day')
		&& temporal_duration_has_date_units(parts)
}

fn temporal_duration_round_zoned_time_remainder_parts(parts TemporalDurationParts, options TemporalDurationRoundOptions) TemporalDurationParts {
	clock := TemporalDurationParts{
		hours:        parts.hours
		minutes:      parts.minutes
		seconds:      parts.seconds
		milliseconds: parts.milliseconds
		microseconds: parts.microseconds
		nanoseconds:  parts.nanoseconds
	}
	rounded_clock := temporal_duration_round_total_to_increment(temporal_duration_signed_clock_nanoseconds(clock),
		options)
	clock_largest := temporal_duration_largest_existing_time_unit(clock)
	clock_parts := temporal_duration_parts_from_signed_total(rounded_clock, clock_largest)
	date_parts := temporal_duration_round_zoned_date_remainder_parts(parts, options)
	return TemporalDurationParts{
		years:        date_parts.years
		months:       date_parts.months
		weeks:        date_parts.weeks
		days:         date_parts.days
		hours:        clock_parts.hours
		minutes:      clock_parts.minutes
		seconds:      clock_parts.seconds
		milliseconds: clock_parts.milliseconds
		microseconds: clock_parts.microseconds
		nanoseconds:  clock_parts.nanoseconds
	}
}

fn temporal_duration_round_zoned_date_remainder_parts(parts TemporalDurationParts, options TemporalDurationRoundOptions) TemporalDurationParts {
	date := TemporalDurationParts{
		years:  parts.years
		months: parts.months
		weeks:  parts.weeks
		days:   parts.days
	}
	date_options := TemporalDurationRoundOptions{
		largest_unit:       options.largest_unit
		smallest_unit:      'day'
		rounding_increment: 1
		rounding_mode:      options.rounding_mode
		relative_to:        options.relative_to
		relative_to_date:   options.relative_to_date
		has_relative_to:    options.has_relative_to
	}
	return temporal_duration_round_parts_from_total(temporal_duration_round_total(date, date_options),
		date_options)
}

fn temporal_duration_largest_existing_time_unit(parts TemporalDurationParts) string {
	if parts.hours != 0 {
		return 'hour'
	}
	if parts.minutes != 0 {
		return 'minute'
	}
	if parts.seconds != 0 {
		return 'second'
	}
	if parts.milliseconds != 0 {
		return 'millisecond'
	}
	if parts.microseconds != 0 {
		return 'microsecond'
	}
	return 'nanosecond'
}
