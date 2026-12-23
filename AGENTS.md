# Codex · Muse 공통 지침

- 이 저장소는 기존 duo-forest와 분리한다. 먼저 DEV_STATUS.md와 CHANGELOG.md의 최근 항목을 읽고 필요한 부분만 조사한다. main 하나를 사용하고 두 AI가 동시에 수정하지 않는다.
- 모든 게임 구현은 Godot 4.5.1 GDScript로 한다. HTML은 Godot 실행용으로 한정한다. 펫·서버·멀티플레이 확장은 사용자 요청 후 진행한다.
- 완료한 작업마다 CHANGELOG.md에 변경 내용, 이유와 파일을 적는다. DEV_STATUS.md에 현재 상태, 중간 결과, 실패, 실제 테스트, 미완료 사항과 다음 단계를 남긴다. 플레이 변화는 README.md, 설계는 GAME_DESIGN.md, 지리 변경은 WORLD_MAP.md를 부분 갱신한다. DB 변경은 DATABASE.md에 데이터 유지와 이전 방안을 적는다.
- 확인하지 않은 사항은 테스트 미완료로 기록한다. 현재 PC에서는 check.bat 후 apply.bat로 로컬 반영한다. 클라우드에서는 기준 커밋과 수정 파일, 테스트 결과를 돌려준다.
- push, pull, rollback은 소유자가 직접 실행한다. AI는 자동 전송과 강제 초기화를 하지 않는다. 공개 프로젝트에 인증 파일, 개인 사진, 실제 거주 상세 정보, 저장 데이터, 개발 도구 및 빌드 결과를 넣지 않는다.
