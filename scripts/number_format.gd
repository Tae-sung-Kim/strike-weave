class_name NumberFormat
extends RefCounted
# 순수 함수: 큰 수를 천 단위 쉼표로 보여 준다(예: 51618 → "51,618").


static func group(value: int) -> String:
	var digits: String = str(absi(value))
	var out: String = ""
	for i in digits.length():
		if i > 0 and (digits.length() - i) % 3 == 0:
			out += ","
		out += digits[i]
	return "-" + out if value < 0 else out
