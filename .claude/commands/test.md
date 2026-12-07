---
model: haiku
description: GUT 테스트를 헤드리스로 실행하고 실패를 정리한다
allowed-tools: Bash(.claude/test.sh:*)
---
1. `.claude/test.sh`를 실행한다. 특정 파일만 돌리려면 `.claude/test.sh -gtest=res://tests/test_xxx.gd`.
2. 실패한 테스트를 정리한다: 테스트 이름 / 기대값과 실제값 / 추정 원인 / 수정 방법.
3. 테스트가 틀렸는지 코드가 틀렸는지 먼저 판단해서 말한다. 테스트를 통과시키려고 테스트를 고치지 않는다.
4. 모두 통과하면 통과 수만 알린다.
