# AI 공통 작업 규칙 (Codex · Claude · Muse)

여러 AI가 한 프로젝트를 번갈아 개발한다. 동시에 작업하지 않는다. 소유자는 배치 파일을 누르지 않으며, 적용과 업로드는 작업한 AI가 끝까지 한다.

## 순서

1. **읽기**: GitHub main의 DEV_STATUS.md 맨 위 "지금 상태"와 CHANGELOG.md 마지막 항목을 먼저 읽는다. https://github.com/Lee-Kwon-Neung/tiny-adventure
2. **비교**: PC 소스와 GitHub main의 최신 커밋이 같은지 본다. `node tools/sync.cjs pull`을 실행하면 된다. 파일이 이미 같으면 Git 기록만 맞추고, GitHub가 앞서 있고 PC에 수정이 없으면 최신을 받는다. 양쪽에 서로 다른 수정이 있으면 덮어쓰지 말고 소유자에게 묻는다.
3. **작업**: PC의 TinyAdventure 폴더에서 필요한 파일만 고친다. 전체 소스 재분석은 하지 않는다.
4. **적용**: `node tools/sync.cjs apply`로 빌드해 Tomcat /adventure/에 반영하고 화면을 확인한다.
5. **기록**: 아래 문서에서 바뀐 부분만 고친다.
6. **푸시**: `node tools/sync.cjs push --yes`로 main에 올린다. 비밀정보나 허용하지 않은 파일이 있으면 도구가 멈춘다. 강제 푸시는 하지 않는다. 푸시 권한이 없으면 소유자에게 그 사실을 바로 알린다.

작업이 길면 큰 단위가 끝날 때마다 5번과 6번을 해서, 사용량이 끊겨도 다음 AI가 이어갈 수 있게 한다.

## 기록

- DEV_STATUS.md: "지금 상태"를 최신으로 고친다. 된 것, 테스트 결과, 못 한 것, 다음 할 일. 확인하지 않은 것은 테스트 미완료로 적는다.
- CHANGELOG.md: 바꾼 내용, 이유, 주요 파일을 끝에 덧붙인다.
- PATCH_NOTES.md: 버전을 올릴 때마다 달라진 점을 플레이어 눈높이로 맨 위에 적는다. 시작 화면의 버전 표시도 함께 올린다.
- 해당할 때만: 설계 GAME_DESIGN.md, 사용법 README.md, 지도 WORLD_MAP.md, DB와 설정 DATABASE.md.

## 지킬 것

- 게임은 Godot 4.5.1 GDScript로 만든다. HTML은 내보내기 결과물이므로 직접 고치지 않는다. main 하나만 쓴다.
- 기능 추가, 펫, 서버, 멀티플레이는 소유자가 요청할 때만 한다.
- 기존 duo 게임, MariaDB, 저장 데이터는 건드리지 않는다. 기존 데이터를 지우는 변경은 먼저 묻는다.
- 공개 저장소다. 비밀번호, API 키, DB 접속 정보, 개인 사진, 실제 거주 정보, 개발 도구, 빌드 결과를 올리지 않는다.
- 새 파일은 tools/sync.cjs의 audit 허용 경로에 맞춘다. 그림은 game 아래 영문 이름 png, 한 파일 25 MB 이하.
- 최근 로그에 "Restore game to …" 커밋이 있으면 game과 tests만 그 버전으로 되돌린 상태이므로 문서보다 소스를 우선한다.
