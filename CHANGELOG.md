# 개발 이력

## 0.1 · 대흥역 산책 초안

- game/street.gd, ink.gd, town.gd에 캐릭터 선택, 도로, 출구 4곳, 도장 5개, 낮밤 변화, 터치와 키보드를 구현했다. 별도 게임으로 시작해 기존 숲을 보존했다.
- tools/lan.cjs와 export_presets.cfg에 단일 스레드 웹 설정과 로컬 네트워크 음향 호환 처리를 추가했다. tools/music.cjs로 오리지널 배경음과 종소리를 만들었다.
- tools/sync.cjs와 배치 5종으로 빌드, 로컬 백업 및 수동 Git 인수인계를 분리했다.
- 0.1 그림체 수정. game/ink.gd와 game/town.gd에서 사자·토끼와 주민, 가로수, 자동차의 선화를 다시 그리고 배경 채도를 조정했다. 조작과 산책 규칙은 유지했다.
- 0.1 골목 선화 개편. game/ink.gd, town.gd, street.gd의 산책 인물 비율과 카메라 구도를 조절하고 가게별 진열장, 난간, 실외기, 커튼, 가로수 그늘을 더했다. 거리 배경과 간판이 더 잘 보이도록 방문 아이콘도 옮겼다.
- v0.1.2 배포 직후 이전 게임이 열리는 현상을 재현했다. tools/lan.cjs에서 리소스별 버전 주소를 생성하고 tools/sync.cjs와 tools/verify.cjs로 실제 Tomcat 응답과 빌드를 대조한다. game/street.gd에 시작 버전 표시와 선택 카드 크기 조정을 적용했다.

## 0.2 · 대흥역 가을 산책

- 동네와 등장인물을 구분하기 쉽게 game/art 원화 12장, game/fonts 개구체와 OFL, ink.gd의 사자와 토끼 동작, town.gd의 상가와 소품, 주민과 차량을 변경했다.
- street.gd의 시간별 빛, 시차와 가림, 손글씨 카드, 수첩과 말풍선을 수정했다. 세로 화면의 캐릭터 크기와 음식 위치, 깨진 수첩 구분자도 보정했다.
- tests/route.gd에 시간, 이미지 범위와 방향 검사를 추가하고 tests/gallery.cjs로 Chrome에서 화면을 기록한다. 산책 규칙, 저장 방식과 DB는 그대로다.

## 0.3 · 가족 일상 애니메이션풍 그래픽 + 모바일 최적화 (2026-12-23, Muse 작업, push 미실행)

- 이유: 사용자가 아따맘마풍(따뜻한 가족 일상 애니메이션 느낌: 평평한 파스텔 색, 진한 갈색 굵은 외곽선, 단순한 둥근 형태, 한 단계 평면 그림자)으로 그래픽 교체를 요청하고 시안 이미지를 승인함. 저작권 캐릭터/장면은 베끼지 않고 느낌만 적용. 모바일 인게임 렉 개선도 함께 요청함.
- game/art 원화 12장(blocks, bun, cars, details, homes, lion, locals, paving, props, road, shops, sky)을 같은 크기·같은 배치·같은 투명도로 스타일만 교체. shops/homes/blocks/props/details/cars/locals/lion/bun 9장은 이미지 편집 후 원본 크기로 리사이즈하고 원본 알파 채널을 재적용해 ink.gd FRAMES, town.gd CROPS/DETAILS_RECT/OBJECTS 좌표가 그대로 맞음. sky/paving/road 3장은 프로그램 변환(평활화+포스터라이즈+파스텔 보정). 원본 백업은 저장소 밖 workspace/github/tiny-adventure-art-backup/ (클라우드 작업본 기준, 로컬 PC에는 없음).
- 모바일 최적화: 원화 12장을 256색 팔레트로 양자화해 art 총용량 약 28MB → 약 2.8MB. game/street.gd에서 주인공·차량·주민·UI 캔버스 다시 그리기를 30fps로 제한(애니메이션 시트 자체가 12fps)하고 화면 밖 차량·주민은 다시 그리지 않음. 오디오는 이미 QOA 압축(compress/mode=2)이라 변경 없음.
- 테스트: Godot 4.5.1 헤드리스 웹 내보내기 성공, index.pck 약 33.5MB → 약 11.9MB. 헤드리스 Chrome(390×844, 1080×700)에서 실제 화면 스크린샷 확인, 페이지 오류 없음. 실기기(Android/iPhone) 테스트와 장시간 성능·음량 청취는 미완료.
- 인수인계: main push는 규칙대로 소유자가 직접 실행. 웹 게시(gh-pages)는 별도 작업. 다음 단계는 실기기에서 렉·화질 확인, 필요하면 채도가 강한 일부 색(파란 건물, 노란 은행나무) 파스텔 조정.

## 0.3.1 · 캐릭터 선택 UI 사라짐 긴급 수정 (2026-12-23, Muse 작업, push는 메인 에이전트)

- 증상: 웹 버전 첫 화면에 캐릭터 선택 카드와 산책 UI/버튼/주인공이 전혀 보이지 않고 배경만 나옴. 사용자 실기기에서 발견.
- 원인: 0.3 모바일 최적화에서 추가한 `var view_half=screen/world_scale*.5+260`이 Vector2에 숫자를 더하는 잘못된 연산이라 `_process`가 매 프레임 그 지점에서 중단됨. 그 뒤의 `queue_redraw()`(UI 다시 그리기), 차량·주민 갱신, 조명 갱신이 실행되지 않아, 화면 크기가 정해지기 전(screen=0) 처음 그린 빈 UI만 남음. 세션 저장이나 화면 스케일 문제 아님. 이전 street.gd로 빌드하면 선택 화면이 정상인 것으로 분리 확인함.
- 수정: game/street.gd 한 줄을 `screen/world_scale*.5+Vector2(260,260)`으로 고침. 30fps 다시 그리기 제한과 화면 밖 생략은 유지.
- 캐시 무효화: 웹 내보내기 후 반드시 `node tools/lan.cjs`를 실행할 것. index.html에 tinyBuild 버전이 박히고 index.js/index.pck/index.wasm을 `?v=<해시>`로 불러오며, pageshow 때 최신 빌드와 다르면 `?build=<해시>`로 자동 이동해 캐시를 지우지 않아도 최신 버전이 열림. 이번 빌드 tinyBuild=f21cd79f2d3f450e. lan.cjs 없이 내보낸 build/를 그대로 게시하면 캐시 무효화가 빠짐.
- 테스트: Godot 4.5.1 헤드리스 웹 내보내기 + lan.cjs 적용 후, 헤드리스 Chrome 390×844에서 캐릭터 선택 카드(사자/토끼) 확인, 토끼 카드 터치 후 산책 화면(주인공, 수첩 버튼, 조이스틱, 장소 버튼) 확인. 1080×700에서 사자 선택 후 산책 화면 확인. 콘솔 오류 없음(SwiftShader ReadPixels 성능 경고만).
- 미완료: 실기기(Android/iPhone) 확인, 장시간 성능. main push와 gh-pages 게시는 메인 에이전트가 진행.

## 0.3.2 · BGM 뭉개짐 수정 + 도트 그래픽 + 모바일 성능 (2026-12-23, Muse 작업, push는 메인 에이전트)

- BGM 원인: tools/music.cjs가 22050Hz 모노로 합성하고 게임 import가 QOA 손실 압축(compress/mode=2)이라 고음이 뭉개짐. 웹 단일 스레드 오디오 경로도 영향 가능.
- BGM 수정: music.cjs를 44100Hz 스테레오(코드음 좌우 패닝, 피크 0.5 정규화)로 다시 쓰고 ffmpeg libvorbis q6으로 game/walk.ogg(234KB)·game/bell.ogg(37KB) 생성. 기존 walk.wav/bell.wav와 .import 삭제. street.gd 재생 경로를 .ogg로 바꾸고 볼륨 -11/-12dB → -15dB(소스 피크 상승분 보정, 체감 음량 비슷하게 유지). walk.ogg.import loop=true로 반복 틈 제거.
- 도트 그래픽: 사용자 시안(픽셀아트 동네 골목) 느낌으로 원화 12장을 같은 크기·배치·투명도 유지한 채 픽셀화. 가게/집/소품 등 4px 블록, 사자·토끼·주민 3px 블록(캐릭터 크기·포즈 그대로), 하늘·포장·도로 6px 블록, 160색 양자화, 알파 임계값으로 가장자리 또렷하게. 간판 글자(은하슈퍼, 동네사진관, 붕어빵 등) 읽히는 수준 유지, 실제 브랜드 로고 없음(별빛 편의점 등 일반 가게). street.gd 텍스처 필터를 LINEAR_WITH_MIPMAPS → NEAREST_WITH_MIPMAPS로 바꿔 도트가 뭉개지지 않게 함. 0.3 원화 백업은 저장소 밖 workspace/github/tiny-adventure-art-backup-v03/.
- 모바일 성능: Engine.max_fps=30(애니메이션 12fps라 충분), 화면 밖 정적 오브젝트(가게·나무·역 등)를 redraw 틱마다 visible=false로 숨겨 캔버스 그리기 생략, 도트 양자화로 art 약 2.8MB → 약 1.6MB, index.pck 약 11.9MB → 약 6.3MB.
- 테스트: Godot 4.5.1 헤드리스 웹 내보내기 성공, tools/lan.cjs 캐시 해시 적용. 헤드리스 Chrome 390×844에서 선택 화면(사자/토끼 카드)과 토끼 산책 화면 스크린샷 확인, 콘솔 오류 없음. BGM은 파일 스펙(44100Hz 스테레오 Vorbis)만 확인, 실제 청취는 미완료.
- 미완료: 실기기(Android/iPhone) BGM 청취·렉·도트 화질 확인, 장시간 플레이. main push와 gh-pages 게시는 메인 에이전트가 진행. 다음 단계는 게시 후 버전 링크로 사용자 실기기 확인, 여전히 렉이면 텍스처 해상도 축소나 효과 축소 검토.

## 0.3.3 · 밝은 칩튠 BGM + 더 강한 도트 + 모바일 성능 추가 (2026-12-24, Muse 작업, push는 메인 에이전트)

- BGM: 사용자 피드백(BGM이 공포스럽고 더 도트같았으면)으로 tools/music.cjs를 완전히 새로 작곡. C장조 I-V-vi-IV 밝은 진행, 네모파(듀티 25%) 멜로디 + 삼각파 베이스 + 16분 아르페지오 좌우 패닝 + 노이즈 하이햇/스네어 + 킥. 16마디 23초 루프, 44100Hz 스테레오, ffmpeg libvorbis q4로 game/walk.ogg(351KB), 종소리도 칩튠 아르페지오로 교체 game/bell.ogg(26KB). 단조/불협화음 없음.
- 도트 강화: 0.3 원화 백업에서 다시 픽셀화. 가게/집/소품/세부/차량 6px 블록·96색, 사자/토끼/주민 4px 블록·96색(캐릭터 크기·포즈 유지), 하늘/포장/도로 10px 블록·64색. 이전(4/3/6px, 160색)보다 블록 크고 색 단순해짐. 간판 글자(동네사진관, 붕어빵 등) 읽히는 수준 유지. art 약 1.6MB → 약 0.92MB.
- 모바일 성능 추가: town.gd 하늘 타일 5→3장, ground() 전면 베이스 박스와 도로 위 반투명 오버레이 2종 제거(화면 전체 오버드로 감소), 포장 타일 56→30장(1024px 타일), 바닥 얼룩 420→140개·꽃 270→110개, glow 단계 5→3. street.gd 조명 갱신 9회/초→3회/초 + 갱신 범위 축소, 화면 밖 정적 오브젝트 숨김 여백 축소(+320/+420→+180/+260), 밤 램프 글로우 9→4단계, 떨어지는 잎 17→10개. ink.gd oval 분할 32→20. Engine.max_fps=30과 다시 그리기 30fps 제한은 유지(낮추면 움직임이 끊겨 보임).
- 테스트: Godot 4.5.1 헤드리스 웹 내보내기 성공, index.pck 약 6.3MB → 약 5.8MB, tools/lan.cjs 캐시 해시 적용(tinyBuild=99ac9facd82160f0). 헤드리스 Chrome 390×844 선택 화면→토끼 산책 화면 스크린샷 확인, 콘솔 오류 없음. 스크린샷 workspace/tiny-adventure-chiptune-title.png, tiny-adventure-chiptune-walk.png (클라우드 작업본 기준).
- 미완료: 실기기(Android/iPhone) BGM 청취·렉·도트 화질 확인, 장시간 플레이. main push와 gh-pages 게시는 메인 에이전트가 진행. 여전히 렉이면 다음 단계는 캔버스 해상도 스케일 하향이나 ground 정적 레이어 분리 검토.

## 0.3.4 · 따뜻한 생활 BGM 교체 (2026-12-24, Muse 작업, push는 메인 에이전트)

- 이유: 사용자가 0.3.3 칩튠 BGM도 무섭다고 피드백해, 아따맘마 같은 따뜻한 일상 애니메이션 느낌의 생활 BGM으로 교체 요청. 저작권 곡은 베끼지 않고 느낌만 적용한 오리지널 곡.
- 곡 구성: tools/music.cjs를 새로 작곡. 96BPM, 16마디 40초 루프, Cmaj7-Fmaj7-C/E-G6-Fmaj7-C/E-Dm7-G7sus4 밝은 장조 진행. 부드러운 피아노 멜로디를 플루트풍 사인이 약하게 받치고, 나일론 기타풍 아르페지오, 디튠 현악 패드, 둥근 베이스, 고역을 눌러 부드럽게 만든 셰이커/브러시와 둥근 킥으로 가벼운 리듬 구성. 칩튠 네모파와 노이즈 하이햇/스네어는 제거. 작은 방 울림 딜레이를 루프 경계까지 감싸 적용.
- 파일: ffmpeg libvorbis q5로 game/walk.ogg(546KB, 40초), game/bell.ogg(29KB, 2.6초) 생성. 종소리는 피아노+부드러운 차임의 C-E-G-C 아르페지오로 교체. 둘 다 44100Hz 스테레오. 평균 음량은 기존과 비슷하게 맞춤(walk mean -24.4dB, 기존 -24.5dB / bell mean -24.1dB, 기존 -24.2dB). street.gd 볼륨 -15dB 유지, 중간 WAV 삭제.
- 테스트: Godot 4.5.1 헤드리스 웹 내보내기 성공, index.pck 약 6.0MB, tools/lan.cjs 캐시 해시 적용(tinyBuild=f6c6ed36100e08d2). 헤드리스 Chrome 390×844 선택 화면→토끼 산책 화면 스크린샷 확인, 콘솔 오류 없음(SwiftShader ReadPixels 성능 경고만). 스크린샷 workspace/tiny-adventure-daily-title.png, tiny-adventure-daily-walk.png (클라우드 작업본 기준).
- 미완료: 실기기(Android/iPhone) BGM·종소리 실제 청취와 체감 음량 확인, 장시간 플레이. main push와 gh-pages 게시는 메인 에이전트가 진행. 다음 단계는 버전 붙은 링크(?build=f6c6ed36100e08d2)로 사용자 실기기 청취 확인.

## 0.3.5 · 메이플풍 마을 BGM + 진짜 도트 강화 (2026-12-24, Muse 작업, push는 메인 에이전트)

- 이유: 사용자 피드백 "BGM 이상해 끊겨들려, 메이플처럼 제대로 만들어줘. 도트도 제대로 100배 도트감성으로, 캐릭터도 그렇고 인스타 대흥감성으로 100배 더 좋게". 저작권 곡/장면은 베끼지 않고 느낌만 적용한 오리지널.
- BGM: tools/music.cjs를 새로 작곡. G장조 132BPM 24마디 43.64초 루프, A(후렴 훅)-A′(변주)-B(고음 후렴+턴어라운드), 진행 G-C-Em-D / G-C-Am-D / G-C-Em-D / Em-C-Am-D / C-D-G-Em / C-Am-D-D. 피아노 멜로디+디튠 현악 패드+피아노 8분 아르페지오+글로켄슈필 벨+루트-5도 바운스 베이스+가벼운 킥/스네어/하이햇. 끊김 방지: 멜로디 음 길이+1박 레가토, 패드는 마디보다 0.8박 길게 크로스페이드, 리버브 잔향이 루프 경계를 감싸 첫 마디로 이어짐, 마지막 마디 D(V) 하행 턴어라운드가 첫 마디 G(I)로 해결. 종소리는 G장조 피아노+글로켄슈필 아르페지오(D5-G5-B5-D6).
- 파일: game/walk.ogg 788KB(43.636초), game/bell.ogg 37KB(2.6초), 44100Hz 스테레오 Vorbis. 평균 음량 기존과 동일(walk -24.4dB, bell -24.1dB). 루프 검증: silencedetect(-45dB) 무음 구간 0건, 가장 조용한 100ms도 -28.8dB, 경계 샘플 점프 28(-61.4dBFS, 곡 중간 중앙값 175보다 작음), 경계 걸친 100ms RMS -24.0dB로 곡 평균 수준. 중간 WAV 삭제.
- 도트: 0.3 백업에서 재변환하되 블록 축소 시 어두운 픽셀(간판 글자·외곽선)과 채도 높은 픽셀을 우선해 색이 탁해지지 않게 함. 건물 7px·56색(8px은 간판 뭉개짐), 소품 8px·56/48색, 세부 6px·56색, 사자·토끼·주민 6px·48색(캐릭터 크기·포즈 그대로), 하늘·포장 10px·48/40색, 도로 12px·32색. 채도 ×1.3, 대비 ×1.1, 따뜻한 햇살 색감(적색↑ 청색↓), 하늘은 파스텔 유지, 실루엣·내부 경계 어두운 갈색 외곽선 강조, 알파 0/255 임계값. 크기·배치·투명 영역 원본 동일이라 코드 좌표 수정 없음. art 약 848KB → 약 563KB. 간판은 대부분 읽히는 수준, 동네사진관·목욕탕·붕어빵은 형태만 알아보는 수준.
- 테스트: Godot 4.5.1 헤드리스 웹 내보내기 성공, index.pck 약 5.8MB, tools/lan.cjs 캐시 해시 적용(tinyBuild=3318aa036f4a8ec5). 헤드리스 Chrome 390×844 선택 화면→토끼 산책 화면 스크린샷 확인, 콘솔 오류 없음(SwiftShader ReadPixels 성능 경고만). 스크린샷 workspace/tiny-adventure-maple-title.png, tiny-adventure-maple-walk.png (클라우드 작업본 기준).
- 미완료: 실기기(Android/iPhone) BGM 청취·루프 체감·렉·도트 화질 확인, 장시간 플레이. main push와 gh-pages 게시는 메인 에이전트가 진행. 다음 단계는 버전 붙은 링크(?build=3318aa036f4a8ec5)로 사용자 실기기 확인.
