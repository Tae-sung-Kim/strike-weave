#!/bin/sh
# 새 class_name은 import 전까지 전역 클래스 캐시에 없어서 거짓 "Could not find type" 오류가 난다.
# 캐시보다 새로운 .gd가 있을 때만 import한다(약 3초). verify.sh, test.sh가 프로젝트 루트에서 부른다.
cache=.godot/global_script_class_cache.cfg
if [ ! -f "$cache" ] || [ -n "$(find . -name '*.gd' -newer "$cache" -not -path './addons/*' -not -path './.godot/*' 2>/dev/null | head -1)" ]; then
	godot --headless --import >/dev/null 2>&1
	touch "$cache"
fi
