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


func _tres_in(dir: String) -> Array[Resource]:
	var out: Array[Resource] = []
	for file in DirAccess.get_files_at(dir):
		if file.ends_with(".tres"):
			out.append(load(dir.path_join(file)))
	return out


## 데이터의 이름(display_name)과 스킬·룬 태그가 모두 번역표에 있다(번역 결과가 키 그대로면 빠진 것).
func test_data_names_and_tags_translated() -> void:
	var keys: PackedStringArray = []
	for dir in ["res://data/skills", "res://data/elements", "res://data/enemies", "res://data/weapons"]:
		for res in _tres_in(dir):
			if "display_name" in res and res.display_name != "":
				keys.append(res.display_name)
			if res is SkillData:
				for tag in (res as SkillData).combo_tags():
					keys.append("TAG_" + String(tag).to_upper())
			if res is ComboTable:
				for rule in (res as ComboTable).reactions:
					keys.append(rule.display_name)
	assert_gt(keys.size(), 20)
	var before: String = TranslationServer.get_locale()
	for locale in ["ko", "en"]:
		TranslationServer.set_locale(locale)
		for key in keys:
			assert_ne(TranslationServer.translate(key), key, "%s 번역 없음: %s" % [locale, key])
	TranslationServer.set_locale(before)


func test_skill_title_and_tags_follow_locale() -> void:
	var skill: SkillData = (load("res://data/skills/slash.tres") as SkillData).with_element(load("res://data/elements/fire.tres"))
	var before: String = TranslationServer.get_locale()
	TranslationServer.set_locale("en")
	assert_eq(skill.title(), "Fire Slash")
	assert_eq(skill.tag_text(" · "), "Slash", "이름 앞 룬(Fire)과 겹치는 태그는 뺀다")
	assert_eq(skill.list_text(), "Fire Slash")
	TranslationServer.set_locale("ko")
	assert_eq(skill.title(), "불 베기")
	TranslationServer.set_locale(before)
