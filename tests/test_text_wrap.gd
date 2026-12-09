extends GutTest


func test_wraps_only_between_words() -> void:
	var font: Font = ThemeDB.fallback_font
	var text: String = "같은 적을 이어 맞힐수록 대미지 +7% (최대 +20%)"
	var out: String = TextWrap.wrap_words(text, font, 16, 120.0)
	assert_true(out.contains("\n"), "좁으면 줄이 나뉨")
	assert_eq(out.replace("\n", " "), text, "단어는 그대로, 줄바꿈만 들어감")
	for line in out.split("\n"):
		assert_true(line == "" or text.contains(line), "줄은 원문의 연속 부분")


func test_short_text_unchanged_and_long_word_alone() -> void:
	var font: Font = ThemeDB.fallback_font
	assert_eq(TextWrap.wrap_words("짧은 글", font, 16, 500.0), "짧은 글")
	assert_eq(TextWrap.wrap_words("엄청나게긴한단어 뒤", font, 16, 10.0), "엄청나게긴한단어\n뒤")
