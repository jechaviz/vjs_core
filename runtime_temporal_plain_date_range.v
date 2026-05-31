module veloscript_core

const temporal_plain_date_min_year = -271821
const temporal_plain_date_min_month = 4
const temporal_plain_date_min_day = 19
const temporal_plain_date_max_year = 275760
const temporal_plain_date_max_month = 9
const temporal_plain_date_max_day = 13
const temporal_instant_min_year = -271821
const temporal_instant_min_month = 4
const temporal_instant_min_day = 20
const temporal_instant_max_year = 275760
const temporal_instant_max_month = 9
const temporal_instant_max_day = 13

fn temporal_plain_date_parts_valid(parts TemporalPlainDateParts) bool {
	if parts.month < 1 || parts.month > 12 {
		return false
	}
	return parts.day >= 1 && parts.day <= temporal_plain_date_days_in_month(parts.year, parts.month)
}

fn temporal_plain_date_in_range(parts TemporalPlainDateParts) bool {
	return
		temporal_plain_date_compare_to(parts, temporal_plain_date_min_year, temporal_plain_date_min_month, temporal_plain_date_min_day) >= 0
		&& temporal_plain_date_compare_to(parts, temporal_plain_date_max_year, temporal_plain_date_max_month, temporal_plain_date_max_day) <= 0
}

fn temporal_plain_date_compare_to(parts TemporalPlainDateParts, year int, month int, day int) int {
	return temporal_plain_date_compare_values(parts.year, parts.month, parts.day, year, month, day)
}

fn temporal_plain_date_compare_values(year int, month int, day int, other_year int, other_month int, other_day int) int {
	if year != other_year {
		return if year < other_year { -1 } else { 1 }
	}
	if month != other_month {
		return if month < other_month { -1 } else { 1 }
	}
	if day != other_day {
		return if day < other_day { -1 } else { 1 }
	}
	return 0
}
