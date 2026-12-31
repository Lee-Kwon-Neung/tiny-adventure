# 타이니 어드벤쳐 | Tiny Adventure

**3.3 · 서울 산책 — 대흥역과 먹골역의 사계절**
사자나 토끼를 골라 동네를 걷는다. 붕어빵을 나눠 먹고 대흥역, 분식집, 편의점, 문구점, 경의선숲길, 언덕 계단에 들러 도장 일곱 개를 모아 보자. 집에서는 말하는 강아지 토비와 놀고 산책도 나간다. 현재 세션에서만 유지한다. 걸으면 지붕 너머로 옥상과 산이 조금씩 다르게 움직이고, 가게 유리창에는 길 건너 풍경이 비친다. 사자와 토끼의 발걸음과 표정은 계절 옷마다 따로 그렸다. 대흥역 앞 슈퍼와 이발소 2층에서는 동네 사람들이 일하고, 길가 가판대는 계절에 따라 달라진다. 주택가의 장독대와 반지하 창, 대흥역 유리 차양, 먹골역 장미 아치는 장소마다 다르게 그렸다. 비가 그치면 잠시 햇살이 들고 눈밭에는 두 친구가 다른 간격으로 발자국을 남긴다.

## 산책하기

Tomcat을 실행한 PC는 http://localhost:8080/adventure/ 로 접속한다. 같은 집 와이파이에서는 localhost 자리에 PC의 내부망 IPv4 주소를 쓴다. WebGL 2가 필요하다. 시작 화면에서 캐릭터를 누르거나 1 / 2를 누른다. WASD, 방향키 또는 드래그로 걷고, Shift를 누르고 있으면 뛴다(휴대폰은 "뛰기" 단추). 가게 앞에서 오른쪽 아래 버튼이나 E를 누른다. 사람, 나무, 가게 등 무엇이든 톡 누르면 반응한다(F는 바로 앞). 대화는 화면 터치 또는 스페이스로 넘긴다. 수첩(M)에서 방향, 소리, 시간대와 캐릭터를 바꾼다.

## 풍경만 보기

5초 동안 쉬거나 H를 누르면 조작부가 사라진다. 화면을 터치하거나 이동하면 다시 나타난다. 수첩에서 계절과 날씨를 각각 고를 수 있다. 자동일 때는 걷는 화면에서 시간이 흐르고 계절은 2분마다 바뀐다.

"녹화"나 R 키를 누르면 게임 화면과 소리를 영상으로 찍는다(웹에서만, 한 번에 90초). 수첩의 "릴스 찍기"는 노을빛과 3초 줌인으로 시작한다. "그만 찍기"를 누르면 미리 보고 저장한다.

비 오는 저녁을 담으려면 수첩에서 날씨를 '비', 시간을 '저녁 7시'로 맞춘 뒤 '풍경만 보기'를 누른다. 비가 충분히 내린 뒤 맑음으로 바꾸면 무지개가 잠시 나타난다. 세로 화면에서 토끼와 붕어빵 가게를 함께 담기 좋다.

## 만들기

game/project.godot을 Godot 4.5.1 표준판으로 연다. F6 대신 F5로 전체 장면을 실행한다. GDScript가 화면과 조작을 담당한다. HTML은 내보낼 때 생성된다. 소스는 game/에만 수정하고 Tomcat이나 build/를 직접 편집하지 않는다.

- game/street.gd — 이동, 충돌, 대화, 수첩, 입력과 시간
- game/ink.gd, town.gd — 선화, 캐릭터와 거리 장식
- game/toon/, cells.gd — 게임이 실제로 쓰는 만화 그림과 위치표. tools/art.py(배경), cast.py(인물, `cast.py toby`는 강아지 토비), scene.py(가게 안과 음식)가 만든다.
- `game/street_art.gd`가 창가와 가판대 그림을 배치한다. 생활 원화만 다시 그릴 때는 `python tools/art.py street`를 실행한다.
- 캐릭터 그림은 Python에서 Pillow, NumPy, OpenCV를 준비하고 `python tools/cast.py all` 및 `python tools/cast.py toby`로 만든다. 전체 배경까지 다시 그릴 때는 fontTools를 추가하고 `python tools/art.py` 다음 `python tools/cast.py toby` 순서로 실행한다. 저장소에 완성된 PNG가 있으므로 일반 실행과 웹 내보내기는 이 과정이 필요 없다.
- game/recorder.gd — 영상 녹화와 저장 창
- game/stage.gd — 집중선, 효과 글자, 릴스 자막 여백
- game/pixel/ — 옛 원화 8장. 보존만 하고 쓰지 않는다. [원화 제작 기록](ART_PROMPTS.md)
- game/weather.gd — 계절과 강수, 반사와 조명
- game/pixel.gd — 원과 불빛 무늬. 기존 game/art는 0.2 보존용이다.
- game/life.gd — 누르기 반응, 콩트, 짝꿍, 행복 게이지와 춤
- game/comic.gd — 이야기 끝의 네 컷 만화
- game/sound.gd, sound/, sfx.gd — 배경음 여섯 곡과 효과음. tools/music.py와 tools/sfx.py가 만든다. 악기 소리는 [FluidR3 GM](https://packages.debian.org/fluid-soundfont-gm)(MIT, Frank Wen)을 썼고 멜로디는 새로 썼다. 옛 tools/music.cjs와 walk.wav, bell.wav는 보존용이다.
- tools/lan.cjs — Godot 4.5.1 단일 스레드용 웹 내보내기 후처리. 192.168.x.x의 HTTP 데모에서는 엔진의 HTTPS 요구 항목만 별도 처리하고 AudioWorklet이 없으면 엔진의 기존 오디오 경로를 쓴다. 이 경로는 브라우저에 따라 지원되지 않을 수 있다. 외부 서비스나 로그인은 HTTPS를 사용한다.
- tests/route.gd — game 폴더에서 Godot 콘솔 실행 파일에 --headless --log-file ../build/route.log --script ../tests/route.gd 옵션을 준다.
- tests/scene.cjs — Tomcat을 먼저 실행하고 Playwright와 Chrome을 준비한다. node tests/scene.cjs phone screens 또는 node tests/scene.cjs desk screens로 화면을 기록한다.

## Windows 인수인계

이 PC에서 Godot과 웹 템플릿은 사용자 문서의 Codex/DuoStudio/Godot 폴더에 배치했다. 다른 PC에서는 같은 버전, 같은 위치, _sc_ 파일, editor_data/export_templates/4.5.1.stable/web_nothreads_release.zip과 Node.js, Git, GitHub CLI가 필요하다. Tomcat 10.1의 webapps/adventure에만 배포한다. GitHub에는 엔진, 웹 빌드, 개인 설정을 올리지 않는다.

**평소에는 AI가 적용과 업로드까지 하므로 아래 배치 파일을 누를 필요가 없다.** 순서는 [AGENTS.md](AGENTS.md)에 있다. 배치 파일은 직접 하고 싶을 때나 복구할 때 쓴다.

1. 시작 전 check.bat로 변경 확인. 로컬 변경이 없을 때 pull.bat로 최신 커밋을 받고 빌드한다. 이미 최신이면 필요 시 apply.bat를 별도로 실행한다.
2. 개발 후 apply.bat로 빌드하고 화면을 확인한다. 기존 배포본 백업 위치는 .git/deploy-backups다.
3. 소유자가 push.bat에서 파일을 검토한다. 첫 YES는 로컬 커밋, 두 번째 YES는 GitHub 업로드다. 두 번째 확인 문구에 공개 또는 비공개가 표시된다. 이미 커밋했다면 업로드만 확인한다.
4. rollback.bat는 최근 게임 버전 목록에서 번호를 고르면 game과 tests만 그 버전으로 되돌리는 새 로컬 커밋을 만들고 빌드한다. 문서와 도구는 유지한다. 원격 전송은 별도다.

공개 저장소의 임의 코드는 다운로드 전에 검토한다. 업데이트 중 오류가 나면 변경 상태를 확인하고 재빌드한다. 강제 덮어쓰기를 사용하지 않는다. 게임 코드 재료와 실제 배포본의 버전은 별도로 확인한다.

[기획](GAME_DESIGN.md) · [지도와 출처](WORLD_MAP.md) · [인수인계](DEV_STATUS.md) · [패치 노트](PATCH_NOTES.md) · [변경 이력](CHANGELOG.md)

화면 전체에 [갈무리11](https://github.com/quiple/galmuri)과 굵은 글꼴을 쓴다. [글꼴 라이선스](game/fonts/LICENSE.txt)와 [Godot 라이선스](https://godotengine.org/license/)를 참조한다.
- v0.1.2부터 시작 카드의 버전을 확인할 수 있다. apply.bat는 배포 후 Tomcat 8080의 실제 응답을 검증한다. 이미 실행 중인 탭은 새 링크로 다시 연다.
