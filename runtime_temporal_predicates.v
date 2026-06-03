module veloscript_core

fn temporal_calendar_day_unit_name(unit string) bool {
	return match unit {
		'year', 'month', 'week', 'day' { true }
		else { false }
	}
}

fn temporal_calendar_total_unit_name(unit string) bool {
	return match unit {
		'year', 'month', 'week' { true }
		else { false }
	}
}

fn temporal_calendar_year_month_unit_name(unit string) bool {
	return unit == 'year' || unit == 'month'
}

fn temporal_calendar_balancing_unit_name(unit string) bool {
	return match unit {
		'month', 'week', 'day' { true }
		else { false }
	}
}

fn temporal_time_unit_name(unit string) bool {
	return match unit {
		'hour', 'minute', 'second', 'millisecond', 'microsecond', 'nanosecond' { true }
		else { false }
	}
}

fn temporal_instant_compare_string_coercible_kind(kind ValueKind) bool {
	return match kind {
		.object, .func, .native_func { true }
		else { false }
	}
}

fn temporal_now_requires_time_zone(name string) bool {
	return match name {
		'plainDateISO', 'plainDateTimeISO', 'plainTimeISO', 'zonedDateTimeISO' { true }
		else { false }
	}
}

fn temporal_offset_mode_prefers_given_offset(mode string) bool {
	return mode == 'use' || mode == 'prefer'
}

fn temporal_zoned_date_time_with_rejected_object_name(name string) bool {
	return match name {
		temporal_plain_date_name, temporal_plain_date_time_name, temporal_plain_time_name,
		temporal_plain_month_day_name, temporal_plain_year_month_name,
		temporal_zoned_date_time_name {
			true
		}
		else {
			false
		}
	}
}

fn temporal_zoned_date_time_calendar_object_name(name string) bool {
	return match name {
		temporal_plain_date_name, temporal_plain_date_time_name, temporal_plain_month_day_name,
		temporal_plain_year_month_name, temporal_zoned_date_time_name {
			true
		}
		else {
			false
		}
	}
}
