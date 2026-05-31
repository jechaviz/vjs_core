module veloscript_core

fn (mut runtime Runtime) temporal_duration_unary_value(parts TemporalDurationParts, operation string) !Value {
	result := match operation {
		'abs' { temporal_duration_abs_parts(parts) }
		'negated' { temporal_duration_negated_parts(parts) }
		else { TemporalDurationParts{} }
	}

	return runtime.temporal_duration_object(result, runtime.current_temporal_duration_prototype())
}

fn temporal_duration_abs_parts(parts TemporalDurationParts) TemporalDurationParts {
	return temporal_duration_parts_from_numbers([
		temporal_abs(parts.years),
		temporal_abs(parts.months),
		temporal_abs(parts.weeks),
		temporal_abs(parts.days),
		temporal_abs(parts.hours),
		temporal_abs(parts.minutes),
		temporal_abs(parts.seconds),
		temporal_abs(parts.milliseconds),
		temporal_abs(parts.microseconds),
		temporal_abs(parts.nanoseconds),
	])
}

fn temporal_duration_negated_parts(parts TemporalDurationParts) TemporalDurationParts {
	return temporal_duration_parts_from_numbers([
		-parts.years,
		-parts.months,
		-parts.weeks,
		-parts.days,
		-parts.hours,
		-parts.minutes,
		-parts.seconds,
		-parts.milliseconds,
		-parts.microseconds,
		-parts.nanoseconds,
	])
}
