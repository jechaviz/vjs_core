module veloscript_core

struct TemporalIsoWeekParts {
	week int
	year int
}

fn temporal_iso_day_of_week(date TemporalPlainDateParts) int {
	epoch_day := temporal_plain_date_epoch_day(date)
	return temporal_positive_mod(epoch_day, 7) + 1
}

fn temporal_iso_days_in_year(year int) int {
	return if temporal_plain_date_is_leap_year(year) { 366 } else { 365 }
}

fn temporal_iso_week_of_year(date TemporalPlainDateParts) TemporalIsoWeekParts {
	day_of_year := temporal_plain_date_day_of_year(date.year, date.month, date.day)
	day_of_week := temporal_iso_day_of_week(date)
	mut week := (day_of_year - day_of_week + 10) / 7
	mut year := date.year
	if week < 1 {
		year--
		week = temporal_iso_weeks_in_year(year)
	} else {
		weeks_this_year := temporal_iso_weeks_in_year(year)
		if week > weeks_this_year {
			year++
			week = 1
		}
	}
	return TemporalIsoWeekParts{
		week: week
		year: year
	}
}

fn temporal_iso_weeks_in_year(year int) int {
	jan_first := TemporalPlainDateParts{
		year:  year
		month: 1
		day:   1
	}
	day := temporal_iso_day_of_week(jan_first)
	if day == 4 || (day == 3 && temporal_plain_date_is_leap_year(year)) {
		return 53
	}
	return 52
}

fn temporal_positive_mod(value int, modulo int) int {
	mut result := value % modulo
	if result < 0 {
		result += modulo
	}
	return result
}
