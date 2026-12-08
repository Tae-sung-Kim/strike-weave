extends GutTest


func test_group_thousands() -> void:
	assert_eq(NumberFormat.group(0), "0")
	assert_eq(NumberFormat.group(999), "999")
	assert_eq(NumberFormat.group(1000), "1,000")
	assert_eq(NumberFormat.group(51618), "51,618")
	assert_eq(NumberFormat.group(1234567), "1,234,567")
	assert_eq(NumberFormat.group(-4500), "-4,500")
