class_name SkillInfo
extends RefCounted
# 스킬 정보 글자(툴팁용): 이름, 종류·태그, 대미지 배율·쿨타임·범위, 박힌 룬. 글자는 번역 키(translations/strings.csv).


## skill이 null이면 빈 글자(툴팁 없음). rune은 박힌 룬(없으면 null).
static func text(skill: SkillData, rune: ElementData = null) -> String:
	if skill == null:
		return ""
	var kind: String = TranslationServer.translate("DETAIL_RANGED" if skill.range_type == SkillData.RangeType.RANGED else "DETAIL_MELEE")
	var lines: PackedStringArray = [skill.title()]
	var tags: String = skill.tag_text(" · ")
	lines.append("%s · %s" % [kind, tags] if tags != "" else kind)
	if skill.element_locked and skill.element != null:
		lines.append(TranslationServer.translate("DETAIL_FIXED_ELEMENT") % skill.element.name_text())
	if skill.is_exclusive():
		lines.append(TranslationServer.translate("DETAIL_EXCLUSIVE"))
	elif skill.fused:
		lines.append(TranslationServer.translate("DETAIL_FUSED"))
	if skill.block_counter:
		lines.append(TranslationServer.translate("DETAIL_BLOCK_COUNTER"))
	var stats: PackedStringArray = []
	if skill.damage_multiplier > 0.0:
		stats.append("%s ×%.2f" % [TranslationServer.translate("DETAIL_DAMAGE"), skill.damage_multiplier])
	stats.append("%s %s" % [TranslationServer.translate("DETAIL_COOLDOWN"), TranslationServer.translate("DETAIL_SECONDS") % skill.cooldown])
	if skill.area > 0.0:
		stats.append("%s %d" % [TranslationServer.translate("DETAIL_AREA"), roundi(skill.area)])
	lines.append(" · ".join(stats))
	if rune != null:
		lines.append("%s %s" % [TranslationServer.translate("DETAIL_RUNE"), rune.name_text()])
	return "\n".join(lines)
