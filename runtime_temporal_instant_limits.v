module veloscript_core

const temporal_instant_limit_nanoseconds = 8640000000000000000000.0
const temporal_day_nanoseconds_f64 = 86400000000000.0

fn temporal_zoned_date_time_epoch_nanoseconds(value Value) ?f64 {
	epoch := value.hidden['epochNanoseconds'] or { return none }
	if epoch.kind != .bigint {
		return none
	}
	return epoch.text.f64()
}

fn temporal_duration_target_nanosecond_delta(parts TemporalDurationParts, relative_to TemporalPlainDateParts) f64 {
	calendar_days := temporal_duration_calendar_days(parts, relative_to)
	time_seconds := temporal_duration_time_total_seconds(parts)
	return calendar_days * temporal_day_nanoseconds_f64 + time_seconds * 1000000000.0
}
