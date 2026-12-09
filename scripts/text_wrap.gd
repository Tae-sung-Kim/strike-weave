class_name TextWrap
extends RefCounted
# 순수 함수: 한국어 글자를 단어(띄어쓰기) 단위로만 줄바꿈한다. Godot의 자동 줄바꿈은 한글을 음절 사이에서 끊어 "대/미지"처럼 단어가 갈라져서 직접 줄을 나눈다.


## text를 width(px)를 넘지 않게 단어 단위로 줄바꿈해 "\n"으로 이은 글자를 돌려준다. 한 단어가 width보다 길면 그 단어만 한 줄을 차지한다.
static func wrap_words(text: String, font: Font, font_size: int, width: float) -> String:
	var lines: PackedStringArray = []
	var current: String = ""
	for word in text.split(" ", false):
		var candidate: String = word if current == "" else current + " " + word
		if current != "" and font.get_string_size(candidate, HORIZONTAL_ALIGNMENT_LEFT, -1, font_size).x > width:
			lines.append(current)
			current = word
		else:
			current = candidate
	if current != "":
		lines.append(current)
	return "\n".join(lines)
