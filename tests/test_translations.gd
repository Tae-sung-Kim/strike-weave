extends GutTest
# 번역표(translations/strings.csv): 모든 키가 한국어·영어를 다 갖고, 형식 자리(%d %s)가 언어마다 같아야 한다.

const CSV_PATH: String = "res://translations/strings.csv"
const FORMAT: String = "%[0-9.]*[dsf%]"


func _rows() -> Array[PackedStringArray]:
	var rows: Array[PackedStringArray] = []
	var file: FileAccess = FileAccess.open(CSV_PATH, FileAccess.READ)
	file.get_csv_line()  # 머리줄
	while not file.eof_reached():
		var row: PackedStringArray = file.get_csv_line()
		if row.size() > 1:
			rows.append(row)
	return rows


func _formats(text: String) -> PackedStringArray:
	var regex: RegEx = RegEx.create_from_string(FORMAT)
	var out: PackedStringArray = []
	for m in regex.search_all(text):
		out.append(m.get_string())
	return out


func test_every_key_has_ko_and_en_with_same_formats() -> void:
	var rows: Array[PackedStringArray] = _rows()
	assert_gt(rows.size(), 10)
	for row in rows:
		assert_eq(row.size(), 3, "열 수: %s" % row[0])
		assert_ne(row[1].strip_edges(), "", "ko 비었음: %s" % row[0])
		assert_ne(row[2].strip_edges(), "", "en 비었음: %s" % row[0])
		assert_eq(_formats(row[1]), _formats(row[2]), "형식 자리 다름: %s" % row[0])


func test_translation_loaded_with_newlines() -> void:
	var before: String = TranslationServer.get_locale()
	TranslationServer.set_locale("en")
	assert_eq(TranslationServer.translate("MENU_START"), "Start")
	assert_true(TranslationServer.translate("RESULT_BODY").contains("\n"), "\n이 줄바꿈으로")
	TranslationServer.set_locale("ko")
	assert_eq(TranslationServer.translate("MENU_START"), "시작")
	TranslationServer.set_locale(before)
