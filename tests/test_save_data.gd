extends GutTest
# SaveData: 세이브 파싱·버전 변환.


func test_defaults() -> void:
	assert_eq(SaveData.defaults(), {"version": SaveData.VERSION, "currency": 0})


func test_parse_broken_returns_null() -> void:
	assert_null(SaveData.parse(""))
	assert_null(SaveData.parse("{not json"))
	assert_null(SaveData.parse("[1, 2]"), "최상위가 배열")


func test_roundtrip() -> void:
	var d: Dictionary = {"version": 1, "currency": 42}
	assert_eq(SaveData.migrate(SaveData.parse(SaveData.stringify(d))), d)


func test_migrate_v0_adds_fields_keeps_unknown() -> void:
	var out: Dictionary = SaveData.migrate({"future_key": "x"})
	assert_eq(out["version"], SaveData.VERSION)
	assert_eq(out["currency"], 0)
	assert_eq(out["future_key"], "x")


func test_migrate_sanitizes_currency() -> void:
	assert_eq(SaveData.migrate({"version": 1, "currency": 12.0})["currency"], 12)
	assert_eq(SaveData.migrate({"version": 1, "currency": -5})["currency"], 0)
	assert_eq(SaveData.migrate({"version": 1, "currency": "abc"})["currency"], 0)


func test_migrate_does_not_change_input() -> void:
	var d: Dictionary = {"currency": -1}
	SaveData.migrate(d)
	assert_eq(d, {"currency": -1})
