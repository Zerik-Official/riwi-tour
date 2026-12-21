## Helpers of the day, month and year selectors of the birth date.
class_name BirthDate
extends RefCounted

## Youngest age the year selector offers. The backend decides the real minimum age.
const YOUNGEST_AGE: int = 10
## Number of years the year selector covers.
const YEARS_SHOWN: int = 80


## Returns the number of days of [param month] (1 to 12) in [param year].
static func days_in_month(year: int, month: int) -> int:
	match month:
		2:
			return 29 if _is_leap_year(year) else 28
		4, 6, 9, 11:
			return 30
		_:
			return 31


## Returns the years of the selector, from the most recent to the oldest, for a visit made in [param current_year].
static func selectable_years(current_year: int) -> Array[int]:
	var years: Array[int] = []
	for offset: int in YEARS_SHOWN:
		years.append(current_year - YOUNGEST_AGE - offset)
	return years


## Returns the date as [code]YYYY-MM-DD[/code], or an empty string when a part is missing or the date does not exist.
static func to_iso(year: int, month: int, day: int) -> String:
	if year <= 0 or month < 1 or month > 12 or day < 1 or day > days_in_month(year, month):
		return ""
	return "%04d-%02d-%02d" % [year, month, day]


static func _is_leap_year(year: int) -> bool:
	return (year % 4 == 0 and year % 100 != 0) or year % 400 == 0
