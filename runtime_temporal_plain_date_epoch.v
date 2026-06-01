module veloscript_core

fn temporal_plain_date_add_days(date TemporalPlainDateParts, days int) TemporalPlainDateParts {
	return temporal_plain_date_from_epoch_day(temporal_plain_date_epoch_day(date) + days)
}

fn temporal_plain_date_from_epoch_day(epoch_day int) TemporalPlainDateParts {
	mut year := temporal_floor_div_int(epoch_day, 146097) * 400 + 1
	for temporal_plain_date_days_before_year(year + 400) <= epoch_day {
		year += 400
	}
	for temporal_plain_date_days_before_year(year + 1) <= epoch_day {
		year++
	}
	mut day_of_year := epoch_day - temporal_plain_date_days_before_year(year) + 1
	mut month := 1
	for {
		days_in_month := temporal_plain_date_days_in_month(year, month)
		if day_of_year <= days_in_month {
			break
		}
		day_of_year -= days_in_month
		month++
	}
	return TemporalPlainDateParts{
		year:  year
		month: month
		day:   day_of_year
	}
}

fn temporal_plain_date_compare(left TemporalPlainDateParts, right TemporalPlainDateParts) int {
	left_day := temporal_plain_date_epoch_day(left)
	right_day := temporal_plain_date_epoch_day(right)
	if left_day < right_day {
		return -1
	}
	if left_day > right_day {
		return 1
	}
	return 0
}
