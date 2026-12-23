# 0.2 개발 현황

- 기존 프로젝트와 독립된 Godot 소스, 공개 GitHub 원격, Tomcat /adventure/ 데모, 수동 배치 5종 구성. 최초 공개 업로드는 소유자가 push.bat로 진행한다.
- Godot 4.5.1 웹 내보내기 성공. 엔진 기본 로그 쓰기 오류를 명시적 로그 경로로 해결했다. 단일 스레드와 스트림 오디오로 내부망 Chrome에서 실행했다. 이전 ScriptProcessorNode 사용 경고가 나온다.
- 격리된 Chrome에서 PC 사자와 모바일 크기 토끼 선택, 붕어빵 대화 화면을 확인했다. tests/route.gd에서 두 캐릭터 각각 도장 5개와 수첩 완료를 확인했다. check.bat, apply.bat 실행 성공.
- 테스트 미완료 — 실제 안드로이드와 iPhone, 장시간 성능, 실제 소리 청취, GitHub 송수신과 복구. 저장 서버, DB 변경 없음. 현재 저장은 세션 한정이다.
- 다음에는 실기기에서 조작과 음량을 확인하고 사용자의 실제 거리 자료를 받아 가게 외관과 골목을 다듬는다.
- 그림체 수정 후 Tomcat 재배포. PC 및 모바일 크기 Chrome에서 선택과 대화 화면을 확인했고 tests/route.gd에서 두 캐릭터 모두 도장 5개를 모았다. 실기기 테스트는 미완료다.
- 산책 캐릭터 배율 0.83 → 0.59. 선택 화면 크기 유지. apply.bat 성공, 내부망 Tomcat에서 Chrome 1080×700 및 390×844 선택·대화 확인. route.gd 두 캐릭터 5곳 완주 통과. 실기기와 GitHub 업로드는 미완료.
- v0.1.2 같은 Chrome 탭에서 배포 전후 게임 패키지 비교. 기존 주소와 버전 링크에서 최신 패키지 일치 및 사자 산책 확인. 실물 휴대폰 및 사용자의 열린 탭은 테스트 미완료.
- 0.2 작업 중간 기록 — 산책 동선과 도장 판정을 고정한 채 사자·토끼 24컷 및 상가 원화, Gaegu 글꼴을 도입했다. 배포 전 동선과 화면을 다시 검증한다.

## 0.2 로컬 배포 완료

- game/art 원화와 street.gd, town.gd, ink.gd 적용. 구성과 50개 세부 요소는 GAME_DESIGN.md에 정리했다. 산책, 방문, 도장, 시간 조작과 세션 저장 유지. DB 변경 없음.
- 첫 화면 확인 후 세로 화면 확대, 얼굴을 가린 붕어빵 축소, 수첩 구분자 누락 수정. 거리 경계와 원경 사이에 난간과 가로수를 추가했다.
- Godot 4.5.1 tests/route.gd 두 캐릭터 모두 5곳 방문 완료. 7개 시간 기준색, 캐릭터 24컷 경계, 방향과 정지 검사 통과.
- check.bat와 apply.bat 성공. Tomcat 빌드 22cb23e57169aa13 검증. tests/scene.cjs로 Chrome 1080×700 사자와 390×844 터치 에뮬레이션 토끼의 선택, 산책과 대화 확인. tests/gallery.cjs로 수첩, 시간대 전환과 북쪽 원경 확인. 기존 ScriptProcessorNode 경고는 남았다.
- 다음 확인 항목은 약 33.5 MB인 index.pck의 실물 안드로이드와 iPhone 첫 로딩, 장시간 메모리와 음량이다. GitHub 업로드와 실기기 테스트 미완료. 배포 시 소유자가 직접 push.bat를 실행한다.

## 0.3 그래픽 교체 + 모바일 최적화 (2026-12-23, Muse, 기준 커밋 85efda7)

- 현재 상태: game/art 12장을 가족 일상 애니메이션풍(평평한 파스텔, 진한 갈색 굵은 외곽선, 평면 그림자)으로 교체 완료. 크기·배치·알파를 원본과 동일하게 유지해 코드 좌표(FRAMES/CROPS/DETAILS_RECT/OBJECTS) 수정 없음. 산책 규칙·저장·DB 변경 없음.
- 중간 결과/실패: 프로그램 변환만으로는 시안 느낌이 약해 9장은 이미지 편집+알파 재적용으로 교체. paving은 채도 보정으로 분홍빛이 강해져 보정을 약하게 다시 처리함. road는 평평한 회색 질감이 됨(차선은 코드로 그림).
- 성능: 원화 256색 양자화로 art 약 28MB → 약 2.8MB, index.pck 약 33.5MB → 약 11.9MB. street.gd 다시 그리기 30fps 제한 + 화면 밖 차량·주민 생략.
- 실제 테스트: Godot 4.5.1 헤드리스 웹 내보내기 성공. 헤드리스 Chrome 모바일/데스크톱 크기 스크린샷으로 제목·산책 화면과 간판 글자 확인, 페이지 오류 없음.
- 미완료: 실기기(Android/iPhone) 렉·화질·음량, 장시간 플레이, GitHub push(소유자 직접), gh-pages 웹 게시(별도 작업).
- 다음 단계: 소유자가 로컬에서 check.bat/apply.bat로 확인 후 push.bat 실행. 실기기에서 여전히 렉이 있으면 텍스처 VRAM 압축(ETC2/ASTC)이나 해상도 축소를 검토.

## 0.3.1 UI 사라짐 수정 (2026-12-23, Muse)

- 현재 상태: 0.3에서 캐릭터 선택·산책 UI가 사라지던 버그 수정 완료. 원인은 street.gd `_process`의 `screen/world_scale*.5+260`(Vector2+숫자) 연산 오류로 매 프레임 중단돼 `queue_redraw()`에 도달하지 못한 것. `+Vector2(260,260)`으로 수정, 30fps 제한 유지.
- 빌드/게시 절차 주의: 웹 내보내기 후 `node tools/lan.cjs` 필수. tinyBuild 버전과 `?v=` 해시로 캐시 무효화, pageshow 자동 `?build=` 이동 포함. 이번 빌드 tinyBuild=f21cd79f2d3f450e, build/에 적용 완료 상태로 둠. 다시 내보내면 lan.cjs를 다시 실행해야 함(해시가 바뀜).
- 실제 테스트: 헤드리스 Chrome 390×844 선택 카드→토끼 터치→산책 UI, 1080×700 사자 선택→산책 UI 스크린샷 확인, 콘솔 오류 없음.
- 미완료: 실기기 확인, main push·gh-pages 게시(메인 에이전트 몫). 다음 단계는 게시 후 버전 붙은 링크(`?build=f21cd79f2d3f450e`)로 사용자 실기기 확인.

## 0.3.2 BGM 수정 + 도트 그래픽 + 성능 (2026-12-23, Muse)

- 현재 상태: BGM 44100Hz 스테레오 OGG Vorbis로 교체(원인: 22050Hz 모노+QOA 압축), 원화 12장 도트(픽셀아트) 교체(캐릭터 크기·배치·투명도 유지, 간판 글자 유지, 브랜드 로고 없음), 텍스처 필터 NEAREST_WITH_MIPMAPS, Engine.max_fps=30, 화면 밖 정적 오브젝트 숨김. index.pck 약 6.3MB.
- 빌드/게시 절차 주의: 웹 내보내기 후 `node tools/lan.cjs` 필수. 이번 빌드 tinyBuild는 게시 시점 build/index.html에서 확인. BGM 재생성 시 node tools/music.cjs 후 ffmpeg로 walk/bell OGG 변환하고 중간 WAV는 삭제할 것(게임은 .ogg만 참조).
- 실제 테스트: 헤드리스 내보내기 성공, 헤드리스 Chrome 390×844 선택→토끼 산책 스크린샷 확인, 콘솔 오류 없음. 스크린샷은 workspace/tiny-adventure-pixel-title.png, tiny-adventure-pixel-walk.png (클라우드 작업본 기준).
- 미완료: 실기기 BGM 청취·렉·화질, 장시간 플레이, main push·gh-pages 게시(메인 에이전트 몫). 다음 단계는 버전 붙은 링크로 사용자 실기기 확인.

## 0.3.3 칩튠 BGM + 강한 도트 + 성능 추가 (2026-12-24, Muse)

- 현재 상태: BGM을 밝은 C장조 칩튠(네모파 멜로디/삼각파 베이스/아르페지오/노이즈 퍼커션, 23초 루프, 44100Hz 스테레오 OGG)으로 완전 교체. 원화 도트 강화(건물 6px·캐릭터 4px·배경 10px 블록, 96/64색, 캐릭터 크기 유지, 간판 읽힘). 성능: 오버드로 감소(베이스/오버레이 제거, 하늘·포장 타일 축소), 장식 개수 축소, 조명 갱신 3회/초, 글로우 단계 축소, oval 분할 축소. index.pck 약 5.8MB.
- 빌드/게시 절차 주의: 웹 내보내기 후 `node tools/lan.cjs` 필수. 이번 빌드 tinyBuild=99ac9facd82160f0, build/에 적용 완료 상태로 둠. BGM 재생성 시 node tools/music.cjs 후 ffmpeg libvorbis(walk q4, bell q5)로 변환하고 중간 WAV 삭제.
- 실제 테스트: 헤드리스 내보내기 성공, 헤드리스 Chrome 390×844 선택→토끼 산책 스크린샷 확인, 콘솔 오류 없음.
- 미완료: 실기기 BGM 청취·렉·화질, 장시간 플레이, main push·gh-pages 게시(메인 에이전트 몫). 다음 단계는 버전 붙은 링크(?build=99ac9facd82160f0)로 사용자 실기기 확인.

## 0.3.4 따뜻한 생활 BGM (2026-12-24, Muse)

- 현재 상태: 칩튠 BGM을 따뜻한 일상 애니메이션풍 생활 BGM으로 교체 완료. 96BPM 16마디 40초 루프, 밝은 장조 진행(Cmaj7-Fmaj7-C/E-G6 등), 피아노 멜로디+약한 플루트, 기타 아르페지오, 현악 패드, 둥근 베이스, 부드러운 셰이커/브러시. 네모파 제거. 종소리도 피아노+차임으로 부드럽게 교체. walk.ogg 546KB, bell.ogg 29KB, 44100Hz 스테레오, 평균 음량 기존과 동일 수준(walk -24.4dB, bell -24.1dB). index.pck 약 6.0MB.
- 빌드/게시 절차 주의: 웹 내보내기 후 `node tools/lan.cjs` 필수. 이번 빌드 tinyBuild=f6c6ed36100e08d2, build/에 적용 완료 상태로 둠. BGM 재생성 시 node tools/music.cjs 후 ffmpeg libvorbis q5로 walk/bell OGG 변환하고 중간 WAV 삭제.
- 실제 테스트: 헤드리스 내보내기 성공, 헤드리스 Chrome 390×844 선택→토끼 산책 스크린샷 확인, 콘솔 오류 없음. 오디오는 파일 스펙과 평균 음량만 확인.
- 미완료: 실기기 BGM 청취·체감 음량, 장시간 플레이, main push·gh-pages 게시(메인 에이전트 몫). 다음 단계는 버전 붙은 링크(?build=f6c6ed36100e08d2)로 사용자 실기기 확인.
