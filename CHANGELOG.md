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

## 롤백 · 0.2 상태로 복귀 (2026-12-24)

- 사용자 요청으로 쪼꼬미가 진행한 0.3~0.3.5 작업(파스텔·도트 그래픽 교체, BGM 교체, 모바일 최적화)을 전부 롤백했다.
- 기준 커밋 85efda7a750b0557e170bfb5dcef81c14bb89215 상태로 워킹트리를 되돌렸고, 그 과정에서 새로 생긴 game/walk.ogg, game/bell.ogg와 import 파일을 제거했다. 원래 수채화 원화 12장과 walk.wav, bell.wav, tools/music.cjs 원본으로 복귀했다.
- 이유: 사용자가 그래픽·BGM 변경 결과를 원하지 않아 제일 처음 상태로 되돌리라고 요청했다.

## 0.4 · 대흥역의 가을 저녁

- Muse 복귀본 9fa05c1에서 시작했다. game/pixel, pixel.gd, ink.gd, town.gd에 거리와 캐릭터를 같은 픽셀 그림체로 다시 만들었다. 간판 뭉개짐과 붕어빵 수레 위 김의 위치도 보정했다.
- street.gd에 픽셀 화면과 창문 조명을 적용했다. 글자와 조작부는 따로 그려 세로 화면 가독성을 유지한다. game/fonts, export_presets.cfg에 갈무리와 라이선스를 추가하고 구 원화를 배포 대상에서 제외했다.
- tests/route.gd는 변경된 시작 시각과 캐릭터 원화를 검사한다. 기존 음악, 도장, 이동 규칙과 DB는 유지했다.

## 0.5 · 대흥역의 사계절

- game/street.gd, ink.gd, town.gd에서 작은 주인공과 넓은 거리 구도를 위해 주인공·주민·차량 배율을 줄였다. 몸짓과 골목 소품, 전선 위 새, 시간대별 생활 조명을 보강했다.
- game/weather.gd에 팔레트와 디더링, 수관 색, 꽃잎, 반딧불이, 낙엽, 눈과 비, 반사와 무지개를 추가했다. 눈길에서 차 주변이 네모로 가려지던 문제는 차량 원화의 투명도로 보정했다.
- 촬영을 위해 걷기 UI를 자동으로 숨기고 수첩에 계절·날씨·저녁 7시와 풍경 보기를 넣었다. tests/route.gd, gallery.cjs, seasons.cjs에 회귀 검사와 터치 시나리오를 추가했다. DB와 소리는 변경하지 않았다.

## 인수인계 도구 보완 (2026-12-25)

- tools/sync.cjs: 비공개 저장소에서도 pull과 push가 저장된 로그인으로 동작하게 했다. rollback은 최근 버전 목록에서 번호로 고르며 game과 tests만 되돌려 문서와 도구를 보존한다. 확인 창을 닫아 남은 잠금은 자동 정리하고, 반영 후 빌드가 실패하면 다음 조치를 안내한다.
- AGENTS.md, CLAUDE.md: Claude Code도 같은 규칙을 읽게 하고 중단 대비 기록 규칙을 추가했다. .gitignore에 AI 도구의 로컬 설정과 .env.*를 추가했다.
- 이유: Codex와 Claude Code를 번갈아 쓰기 위해서다. 게임 소스와 DB 변경 없음.

## 0.6 · 만화풍 도트와 가벼운 거리 (2026-12-25)

- tools/art.py, game/toon, game/cells.gd 추가. 사자, 토끼, 주민 3명을 큰 표정과 납작한 색으로 새로 그리고, 건물·소품·차 원화를 화면 도트와 1:1로 다시 구웠다. 뭉개짐과 점무늬가 사라졌다.
- game/street.gd: 정수 배율 화면, 세로 화면은 인물에 가까운 구도, 고해상도 휴대폰에서 버튼과 글자 확대. 바닥은 한 번만 그린다. 간판을 가리던 느낌표 위치 조정.
- game/town.gd, ink.gd, pixel.gd: 지하철 출구와 붕어빵 수레를 줄여 간판이 보이게 하고 골목 바닥색을 차도와 구분했다. 원과 불빛을 그림으로 바꿔 그리기 호출을 줄였다.
- game/weather.gd: 64색 변환과 점무늬를 없애고 밤 불빛을 더하기 합성으로 바꿨다. 비 반사를 약하게 했다.
- game/export_presets.cfg: 굽기 전 원화를 배포에서 제외했다. tools/sync.cjs 허용 경로에 tools/art.py를 추가했다.
- 이유: 소유자가 도트풍을 유지한 생활 만화 느낌, 릴스 감성, 웹과 모바일의 부드러운 실행을 요청했다. 게임 규칙과 DB 변경 없음.
- 인수인계 방식 변경: 소유자가 배치 파일을 누르지 않고, 작업한 AI가 GitHub 문서 읽기, PC 작업, Tomcat 적용, 기록, 푸시까지 한다. AGENTS.md를 새 순서로 다시 쓰고 tools/sync.cjs에 push --yes를 추가했다.

## 0.7 · 만화 연출과 대흥역 거리 (2026-12-25)

- tools/cast.py 추가. 사자와 토끼를 72×84 칸으로 새로 그리고 표정 8종, 생활 동작, 대화 컷인, 주민 6종을 만들었다. game/toon/cast.png 교체, bust.png 추가.
- tools/art.py: 도트 밀도를 1.5배로 올리고 배경 색을 바래게 했다. 소나무, 겨울 가로수, 식당, 빌라, 아파트, 방음벽, 변압기를 추가했다.
- game/stage.gd 추가: 집중선, 효과 글자, 감정 표시, 릴스 자막 여백. game/street.gd: 컷인, 표정 연결, 시작 줌인, 릴스 찍기 버튼과 R 키, 차에 놀라기.
- game/ink.gd, town.gd, pixel.gd, weather.gd: 우산과 생활 동작, 서 있는 주민, 새 거리 요소, 회색 보도블록, 겨울 나무 색 수정. 어긋나 있던 지붕 소품과 겹친 문을 정리했다.
- tests/route.gd에 표정, 컷인, 릴스 모드 검사를 추가했다. tools/sync.cjs 허용 경로에 cast.py 추가.
- 이유: 소유자가 만화 연출 전체와 90년대 가족 만화 느낌, 실제 대흥역 분위기를 요청했다. 게임 규칙과 DB 변경 없음.

## 0.8 · 배경 그림체 통일 (2026-12-25)

- tools/art.py를 다시 썼다. 외부 원화(game/pixel)를 줄여 쓰던 방식을 버리고 가게, 집, 소품, 차, 나무, 시작 화면을 모두 코드로 그린다. game/pixel은 보존만 하고 배포에서 제외한다.
- 유리와 간판은 알파 250으로 저장하고 street.gd 셰이더가 밤에 빛나게 한다. 나뭇잎과 담쟁이는 회색으로 저장하고 town.gd LEAF의 계절 색을 곱한다.
- town.gd: 골목 바닥, 보호구역, 역 기둥, 계절 나무, 가게 장식. street.gd: 거리 소품 배치, 시작 화면. weather.gd: 맑은 날 전체 화면 처리를 끄고 나뭇잎 셰이더를 없앴다.
- PATCH_NOTES.md 추가. 이유: 인물만 만화풍이라 배경과 따로 놀던 문제를 없애고, 소유자가 준 대흥역 영상 두 편의 분위기를 반영했다. 규칙과 DB 변경 없음.

## 0.9 · 인물 연기 (2026-12-25)

- tools/cast.py: 8컷 걷기와 눌림·늘어남(Cel.sx, sy), 표정 4종 추가(BULGE, PALE, HUGE, CRY), 가게 주인 컷인 npc. cast.png는 10칸 × 15줄, bust.png는 12칸 × 3줄로 바뀌었다.
- game/ink.gd pose_cell과 FRAMES 배치 변경, street.gd FACES에 가게 주인(100번대) 추가, town.gd 주민 8컷 걷기. 대사와 도장 규칙은 그대로다.
- tests/route.gd에 새 칸 검사를 추가했다.

## 1.0 · 만화 장면 (2026-12-25)

- tools/scene.py 추가. 가게 안 다섯 곳(game/toon/rooms.png)과 클로즈업 네 장(food.png)을 그린다. python tools/art.py가 배경, 인물, 장면을 한 번에 굽는다.
- game/street.gd: 컷인 배경을 가게 안 그림으로 바꾸고 둘째 줄에 클로즈업을 띄운다. 대사, 순서, 도장 규칙은 그대로다.
- 이유: 소유자가 고른 아이디어 9가지(배경 통일, 수채 색, 움직임, 망가지는 표정, 주민 컷인, 가게 안, 음식, 시작 화면, 밤 골목)를 0.8~1.0으로 나눠 모두 반영했다.

## 1.1 · 음악과 효과음 (2026-12-25)

- game/sound.gd 추가. 상태(시작 화면, 대화, 완주, 비, 밤, 낮)를 보고 곡을 고르고 두 플레이어로 교차 전환한다. 효과음은 sfx.wav 한 장에서 잘라 쓰며 자리표는 game/sfx.gd다.
- tools/music.py: 악보와 편곡. fluidsynth와 FluidR3_GM.sf2(MIT)로 game/sound/bgm_*.ogg를 굽는다. tools/sfx.py: 파형 계산으로 효과음을 굽는다(numpy만 필요).
- 멜로디는 모두 새로 썼다. 기존 게임 음악의 멜로디나 음원은 쓰지 않는다.
- 옛 walk.wav, bell.wav, tools/music.cjs는 보존만 하고 배포에서 뺐다.

## 1.2 · 두 배 촘촘한 원화와 네 컷 만화 (2026-12-25)

- tools/cast.py HD=2: 좌표와 코드는 그대로 두고 모든 원화를 두 배로 굽는다. ink.gd HD, FINE과 짝이다. 바닥 무늬만 옛 크기다(한 장이 너무 커지지 않게).
- game/street.gd fine: 거리 화면(SubViewport)을 두 배 크기로 그린다. watch_speed가 초당 33장 아래로 3초 이어지면 1로 내린다.
- bust.png는 여섯 줄. 위 세 줄 평소, 아래 세 줄 말하는 입. cast.png 15~17줄은 새 주민.
- game/comic.gd: 네 컷 만화. GAGS 표만 고치면 내용이 바뀐다. 대사 뒤에 한 번 더 누르는 단계가 늘었다.

## 1.3 · 지도에 맞춘 대흥역 (2026-12-25)

- game/street.gd: 가게 배열과 줄 위치, 이동 한계(y -922~898), 장소 7곳. game/town.gd greenway()가 숲길 바닥을, bank가 남쪽 소나무와 산울타리를 그린다.
- 이유: 숲길이 세로 방향으로 잘못 놓여 있었다. 구글 지도는 방향과 위치를 눈으로 확인하는 데만 썼고 지도 그림이나 데이터는 넣지 않았다.
- tools/art.py: 백범빌딩(shop20), stairs, bench, stone, pampas, lamp, shelter, flyer. tools/scene.py: 숲길, 언덕 전망, 빈 승강장(rooms 5~7)과 클로즈업 2장. tools/cast.py: 이웃 2명 컷인(bust 8~11칸).
- 장소를 늘리려면 PLACES, TALES, spots, FACES, KEEPERS, SOUNDS 옆의 손님 배열들과 comic.gd GAGS, tests/route.gd 경로를 함께 늘린다.

## 1.4~1.6 · 반응, 콩트, 행복 (2026-12-25)

- game/life.gd 추가. REACT와 SHOP 표가 누르기 반응, play_* 함수가 콩트, walk_together가 짝꿍, cheer와 run_dance가 행복과 춤을 맡는다.
- game/street.gd: 짧게 누르고 떼면 life.poke, 끌면 걷기. F 키는 바로 앞을 건드린다. pencil 셰이더가 인물 선을 떨리게 한다.
- game/stage.gd face_cut: 점눈 0.5초 뒤 표정이 터지는 얼굴 컷. life.take()가 부른다. 네 컷 만화에도 같은 박자를 넣었다.
- tools/cast.py: 표정 5종(bust 12~16칸)과 동작 20종(cast 20~23줄), 혼자 뛰는 아저씨 18줄, 콩이 19줄, 고양이·가게 주인 추가 칸.
- tools/music.py day(1), day(2): 낮 음악 위에 얹는 두 층. game/sound.gd가 AudioStreamSynchronized로 함께 튼다. tools/sfx.py 효과음 52가지.
- 행복 게이지도 도장처럼 저장하지 않는다. DB와 저장 데이터는 그대로다.

## 1.7 · 만화 셀화 (2026-12-25)

- 이유: 소유자가 "그래픽적으로 아따맘마처럼"을 가장 원했고, 도트를 버리는 방향인지 확인한 뒤 계속하기로 했다. 정해진 에피소드는 원하지 않는다.
- tools/cast.py: OS=3배로 크게 그리고 settle()로 줄여 매끈하게 만든다. grow()는 자리마다 선 굵기가 변하고 pen()은 양 끝이 가늘다. pastel()이 색을 맑게 바꾼다. opencv-python이 필요하다.
- tools/art.py: pieces()가 날리는 조각과 비둘기, pave()가 이음매 없는 보도와 도로(paving.png, road.png)를 만든다.
- game/ink.gd: 글꼴을 Jua(OFL)로 바꾸고 bold(), piece()를 추가했다. 거리와 원화는 LINEAR 필터로 그린다.
- game/life.gd play_around: 화면 안의 아무나 무작위로 반응하고 주인공과 짝꿍이 얼굴 놀이를 한다. 콩트는 드물게(25~45초 간격), 출연자는 무작위.
- Galmuri 글꼴은 보존만 하고 배포에서 뺐다. 도트 버전은 커밋 13dcced(1.6)에 있다.

## 1.8 · 먹골 (2026-12-25)

- 이유: 소유자가 옆 마을 먹골, 더 만화 같은 그림, 네모로 깨지는 글자와 멈추는 주민 수정을 요청했다.
- 네모 글자: Jua 글꼴에 … ♪ — 가 없었다. tools/art.py extra_font()가 직접 그린 기호 글꼴 game/fonts/Extra.ttf를 만들고 street.gd가 대체 글꼴로 잇는다. tests/route.gd glyphs()가 모든 .gd 글자를 검사한다.
- 멈추는 주민: 다리 그림이 초당 8번만 바뀌어 걸음과 어긋났고, 학생은 제자리에서 뛰었다. street.gd stroll()이 간 거리로 걸음을 정한다. 콩트에서 서 있는 사람도 숨 쉬듯 움직인다.
- game/towns.gd 추가: 마을마다 다른 장소, 대사, 얼굴, 가게 주인, 주민 동선, 차, 네 컷 만화. comic.gd의 GAGS도 여기로 옮겼다.
- game/street.gd: furnish()가 마을을 새로 놓고 lay_daeheung(), lay_mokgol()이 배치를 맡는다. travel(), arrive(), ride(), draw_trip()이 이동 장면이다. mood_back()은 감정 배경.
- game/town.gd: base()는 또렷한 바닥(보도, 도로, 횡단보도), ground()와 ground2()는 한 번만 굽는 자잘한 바닥이다. 느린 기기에서는 base도 함께 굽는다. gate()는 옆 동네 안내판.
- 그림: atlas.png 4096×3024로 넓힘, cast2.png(새 이웃), bust2.png(먹골 주인), rooms2.png, food2.png 추가. paving.png와 road.png는 두 배 크기.
- 저장 구조와 DB는 그대로다. 두 마을 도장은 따로 모으며 저장하지 않는다.

## 1.9~2.1 · 소리, 움직임, 지하철 (2026-12-25)

- 이유: 소유자가 그림·움직임·동네·소리 제안을 모두 적용하되 무겁지 않게 해 달라고 했다. 네이버 지도는 도구에서 접속이 막혀 구글 거리뷰로 확인했다(화면은 저장소에 넣지 않음).
- tools/music.py: MuseScore General(MIT)로 바꾸고 class Real이 VCSL(CC0) 녹음 악기를 연주한다. hall()은 울림. 새 곡 rose(먹골 낮), metro(역 안). tools/sfx.py: esc(), kit()으로 CC0 녹음을 잘라 쓴다. 출처는 SOUND_CREDITS.md.
- game/sound.gd: hit()에 자리를 주면 좌우로 들린다. surround()가 지글지글, 물소리, 지나가는 차를 맡는다.
- tools/cast.py: move.png(주인공 7줄×2, 16칸)와 worker()(cast2.png 8~11줄). hero()의 step은 소수도 받는다. c.sway, c.tilt, c.look이 갈기·귀·눈길.
- game/ink.gd animal(): 걷기, 달리기, 미끄러짐, 방향, 숨쉬기를 move.png에서 고른다. snap()은 표정이 바뀔 때의 탄력. 42번은 빨개지기.
- game/street.gd: indoor와 lay_station(), run_metro(), board(), go_down(), go_up(), find_offer(). 달리기 pace, 카메라 lead와 kick, turn_page(), draw_iris(), rush().
- game/town.gd: station_hall()(역 단면), metro(), psd(), turnstile(). 숲길 두 색, 버스 차로, 모자이크 보도.
- 바람은 leaf_mats 셰이더 여섯 장(자리마다 박자가 다름), 물결은 tide 셰이더. 사각형 하나라 가볍다.
- tools/art.py: places21()(출구, 분식, 역 소품), homelife()(창문 속 살림), 가게 31~34. atlas.png 4096×3606.

## 2.2 · 탈것과 계단 (2026-12-25)

- 이유: 소유자가 옆 동네는 걸어서 못 가고 버스나 지하철로만(차 안 5초 이상) 가게, 계단 오르내리기를 자연스럽게 해 달라고 했다.
- game/climb.gd 추가: 계단 네 곳(exit 출구, out 길~대합실, hall 대합실~승강장, hill 언덕). at()이 칸마다 높이를 정하고 follow()가 짝꿍을 몇 칸 뒤에 세운다. 자리에 lift(띄운 높이), tiny(크기), crop(턱에 가림), dim(그늘)을 ink.gd에 더했다.
- game/trip.gd 추가: 버스와 전철의 타기, 차 안, 내리기를 단계(stage)로 진행하고 차 안을 그린다. RIDE가 차 안 시간. street.gd의 travel(), arrive(), draw_trip()은 없앴다.
- game/town.gd: flight()와 rail()(옆에서 본 계단), stairwells()(굴과 바닥 구멍), big_bus(), bus_leaf(), metro_doors()(문짝을 열차와 나눠 탄 사람 앞에서 닫힘).
- 옛 계단은 사람보다 앞에 그려져 주인공을 가렸다. 이제 계단은 뒤, 앞 난간만 앞이다.
- tools/art.py ride(): 차 안 두 장과 큰 버스, 문짝을 game/toon/ride.png로 굽는다. 이것만 구우려면 tools에서 python -c "import art; art.ride()".
- 승강장 의자는 문을 막지 않게 앞쪽으로 옮기고 노선도는 뺐다.

## 2.3 둘이 사는 집 (2026-12-27)

- 이유: 한 바퀴 돌고 나면 다시 켤 이유가 약하다는 점을 두고 낸 일곱 가지 제안 중 소유자가 6번(둘이 사는 집)만 골랐다.
- 새 파일 game/nest.gd(집, 물건, 꾸미기, 저절로 노는 둘, 저장), game/nestcells.gd, game/toon/home.png, game/toon/lounge.png. 그림은 tools/scene.py nest().
- street.gd: 우리 집 건물과 문, "우리 집" 단추, mode "home", 손가락 넘기기. life.gd: 물건 찾기(found), 온 동네 춤 때 반짝이 공, 집 누르기 반응. town.gd: 집 그리기. sound.gd: 집 음악.
- tests/route.gd: 물건 스물일곱 가지로 모든 놀이를 끝까지 돌리는 home() 추가. 시험 화면을 780×1688로 고정.

## 2.3.1 집에서 나오면 갇히던 문제 (2026-12-27)

- 원인: 나오는 자리 PORCH(505,-222)가 2번 출구 벽(x 283~517) 안이었다. 시험은 나온 것만 보고 걸을 수 있는지는 보지 않았다.
- street.gd: PORCH를 (542,-206)으로 옮김. attempt()는 이미 벽 안에 있으면 걸어 나올 수 있게 둔다.
- nest.gd leave(): 화면이 바뀌는 중에는 나가기를 받지 않는다(집 안에서 멈출 수 있었다).
- tests/route.gd: 나온 자리에서 세 방향으로 걷기, 벽 안에서 빠져나오기 확인 추가.

## 2.4 빌라로 이사, 영상 녹화 (2026-12-27)

- 이유: 소유자가 집을 붕어빵에서 떨어진 빌라로 옮기고 동영상을 녹화할 수 있게 해 달라고 했다.
- street.gd: VILLA(-1430,-683)와 PORCH. 옛 자리에는 동네사진관을 되돌렸다. "녹화" 단추, rec_hud(), R 키와 "릴스 찍기"가 녹화를 시작한다. town.gd: 빌라(17번)에 문과 문패. nest.gd house(): 주황 지붕 대신 빌라 단면. home.png의 myhouse 그림은 이제 쓰지 않는다.
- 새 파일 game/recorder.gd: 다 그린 순간(frame_post_draw) 게임 화면을 다른 캔버스로 옮겨 MediaRecorder로 담는다. 막대와 저장 창은 HTML이라 찍히지 않는다. mp4(H.264)를 먼저 쓰고 안 되면 webm.
- tools/lan.cjs: 스피커로 가는 소리를 녹화용으로 한 갈래 더 뽑는 tinyTap을 index.html에 넣는다.
- tests/route.gd: 처음 자리에서 빌라까지 걸어가기 추가.

## 2.4.1 평소엔 걷고, Shift로 뛰기 (2026-12-27)

- 이유: 소유자 요청. 1.1초 넘게 걸으면 저절로 뛰던 것을 없앴다.
- street.gd: held를 없애고 running(), run_on, touched와 뛰기 단추를 넣었다. climb.gd: held 정리. tests/route.gd: 걷기와 뛰기 거리 확인.

## 2.5 토비와 집 그래픽 (2026-12-30)

- 이유: 소유자 요청. 키우는 강아지 토비(말하는 반려견, 애교쟁이 말투)와 산책, 상호작용. 그 밖에는 기능 없이 그래픽 디테일만 올린다.
- 새 파일 game/toby.gd(집과 거리의 토비 전부), game/toon/toby.png와 game/tobycells.gd(`python tools/cast.py toby`로 굽는다).
- nest.gd: 토비 단추 다섯, 누르기와 문지르기, 방 그리기 순서에 토비와 살림 넣기, sunlight() 창 모양 햇살, 냉장고 자석.
- street.gd, town.gd, life.gd: 산책 중인 토비(kind "toby"), 누르기 반응.
- ink.gd: sway()와 supple()로 머리와 귀가 늦게 따라오게, blinking() 불규칙한 깜빡임, 볼 빨개짐. weather.gd: 노을을 조금 더 진하게.
- tests/route.gd: 토비 놀기 전부가 끝나는지, 단추를 연달아 눌러도 멈추지 않는지, 산책 나갔다 버티고 돌아오는지 확인.

## 2.6 날씨와 바람, 콩이와 수다 (2026-12-30)

- 이유: 2.5와 같은 소유자 요청의 뒤쪽 절반(콩이 수다, 날씨 반응, 웅덩이, 눈 발자국, 바람, 음식, 거리감).
- toby.gd: GOSSIP과 gossip(), dressed() 우비, 비·눈·더위 반응(sky_at).
- weather.gd: 눈(SNOWY), 발자국(prints), 물웅덩이(POOL). 웅덩이는 바닥 층이 화면 투명도를 낮춰 표시하고 floor_pass가 그 자리에만 비춘다. 그래서 위에 선 사람은 가려지지 않는다. 웅덩이가 있을 때만 scene_pixels.transparent_bg를 켠다. depth()는 먼 곳 공기색과 앞쪽 가지.
- street.gd: wetland 세 층, hang_mats, hang_on(). town.gd: laundry(), swing(). ink.gd: breeze_at(), steamy().
- tools/scene.py: 음식 다시 그림(`python tools/scene.py food`), 앞쪽 가지(`… near`) → game/toon/near.png.
- tests/route.gd: 우비, 웅덩이 남기, 느린 기기에서 꺼짐, 눈 발자국, 다시 마르기, 콩이 수다.

## 2.7 빛, 하늘, 젖은 도로, 계절 옷 (2026-12-30)

- 이유: 소유자가 그래픽 디테일 완전 업그레이드 14가지를 모두 승인했다. 이 버전은 1~5, 9, 11번.
- ink.gd: drape() 모양 그대로의 그림자(SUN, SHADE는 street.gd update_light가 정한다), heaven() 하늘, dress_step() 계절 옷 판 바꾸기. CAST, MOVE, BUST, CAST2는 이제 상수가 아니라 지금 입은 한 벌만 담는 변수다.
- weather.gd: TONES와 GRADE 시간별 색(맑은 날은 plain, 젖은 날은 floor_pass), 젖은 도로, light_people() 밤 불빛. street.gd의 pencil 셰이더에 테두리 빛.
- 젖은 도로와 웅덩이는 바닥 층이 화면 투명도를 낮춰 표시한다(wetroad .8, puddles .35). 예전의 차·인물 가림 계산(mask_actors, dress)은 없앴다.
- tools/cast.py: SEASON, straw, muffler, quilt, strokes. `python tools/cast.py all`이 세 벌을 모두 굽는다(약 2분). tools/scene.py sky.
- 새 그림: cast_s/_w, move_s/_w, bust_s/_w, cast2_s/_w, sky.png.
- tests/route.gd: 계절 옷과 집 안 옷, 판 크기 확인.

## 2.8 재질, 가게 안, 계절 길, 얼굴, 움직임, 집 불빛 (2026-12-30)

- 이유: 승인받은 그래픽 14가지 가운데 남은 6, 7, 8, 10, 12, 13, 14번.
- tools/art.py: bricks, tiles, planks, stucco, drips, worn_cloth, shutter, depth(가게 안), sheen. cells.gd에 PANES(유리창 자리)가 생겼다. `python tools/art.py peek`은 가게 몇 채 미리 보기, `… title`은 시작 화면만.
- tools/cast.py: 눈빛, 선글라스, 볼, 입 안. 토비 그림 113칸 → 172칸.
- town.gd: inside() 손님, icicles(), 나무 그늘과 낙엽 더미, 주민 흔들림(supple). weather.gd: draw_litter(). ink.gd: 표정 사이 그림(turn_face).
- nest.gd: 저녁 불빛(cozy, glow_in), 텔레비전 빛, alley() 골목.
- street.gd watch_speed: 구운 바닥이 준비된 뒤 살아 있는 바닥을 끈다(2.6).

## 2.9 우리 동네, 한 컷씩 (2026-12-30)

- 목적은 산책, 대화, 네 컷의 작화를 통일하고 등장인물이 날씨와 주변 조명에 어울리게 그리는 것이다. 조작과 게임 규칙은 유지했다.
- tools/cast.py, game/toon의 인물 그림에서 유색 외곽선, 갈기와 귀, 손발, 옷 주름과 음영을 다듬었다. move 세 벌은 뒤에 네 줄을 추가했다. 보폭에 따라 귀가 칸 위로 넘칠 때 끝을 바깥으로 구부린다.
- tools/art.py, town.gd와 배경 그림에 물감 명암, 가로수 잎, 옥상 설비, 처마, 유리 반사, 수레 조명과 산의 원근을 더했다.
- ink.gd, street.gd, life.gd, weather.gd, toby.gd에서 대각선 원화, 방향 전환, 달리기·제동, 반사광, 계절과 물웅덩이 연출을 연결했다. 밤에 한 사람의 광원 방향이 다음 사람에게 전해지던 부분을 고쳤다.
- 자동 내보내기 검사가 끝날 때 타이틀 Ogg 재생이 남아서 실패하던 문제로 headless에서만 기본 재생을 끈다. tests/route.gd에 대각선, 옷, 웅덩이 검사와 테스트 장면 종료 시 실내 대기 작업 정리를 추가했다.

## 3.0 유리창에 비친 서울 (2026-12-30)

- 산책에 깊이를 주고 대화와 네 컷의 색을 연결하는 그래픽 패치. 조작과 진행 규칙은 유지했다.
- tools/art.py, game/toon, cells.gd, town.gd에 건물 35종의 붓질과 색, 옥상 6종, 옆벽, 맞은편 가게와 차량 반사, 먼 배경 시차를 추가했다.
- tools/cast.py, ink.gd, street.gd, comic.gd에서 계절별 이동 원화를 동작당 32장으로 교체하고 표정, 발음별 입과 초상화를 통일했다.
- weather.gd와 street.gd에 나뭇잎 사이 빛, 먼지, 귀의 노을빛, 종이 결, 초점과 밝은 부분 번짐을 추가했다. 첫 빌드에서 난 셰이더 오류를 수정했다.
- tests/route.gd에서 새 원화 위치와 모음 분류를 검사한다. 실내에서 인물이 움직이거나 토비와 겹칠 때 들기 검사 좌표가 빗나갈 가능성을 줄였다.

## 3.1 설거지하는 상어 (2026-12-30)

- 소유자 요청: 3.0에서 아쉬운 그림을 고치고, 손그림의 설거지하는 상어를 골목식당 안에서 볼 수 있게 한다.
- tools/cast.py: 선마다 붙던 그늘과 광택(enamel), 옷 주름의 갈색 꺾쇠, 갈기 광택 점을 뺐다. 갈기는 아래쪽만 옅은 그늘, 토끼 귀는 꺾이지 않고 둥글게 휜다. game/toon의 인물과 토비 그림을 모두 다시 구웠다.
- tools/art.py, town.gd, weather.gd: 건물 원화의 푸른 반사광과 마른 붓 결, 화면 전체의 푸른 그늘, 종이 결, 위아래 흐림을 뺐다. 옆벽을 따뜻한 색으로 바꿨다. 밝은 곳 번짐은 노을과 밤에만 계산한다. 느린 기기에서는 유리 반사와 옆벽 창을 그리지 않는다(Town.lite).
- game/diner.gd, game/dinercells.gd, tools/scene.py, game/toon/shark.png, diner.png: 골목식당의 홀과 주방, 상어 32장. street.gd, toby.gd, sound.gd에 연결했다. 대흥 윗길에서 표지판에 가리던 골목식당을 옆 빌라와 자리를 바꿔 문이 보이게 했다.
- tests/route.gd에 골목식당 검사를 추가했다.

## 3.2 창가의 사계절 (2026-12-31)

- 3.1 애니풍을 유지하면서 산책 중 가게와 계절의 차이를 눈에 띄게 했다. 게임 규칙과 상어 그림은 그대로다.
- tools/cast.py, game/toon/move 3벌, ink.gd, life.gd, street.gd에 실제 이동 거리와 연결한 발 디딤, 시선, 눈꺼풀 중간 그림, 회전과 제동 자세를 추가했다.
- tools/art.py, streetlife.png, street_art.gd, town.gd에 7종의 생활 동작, 계절별 진열대, 차양 장식과 간판을 그렸다. 전경에 가려지던 두 인물을 2층으로 옮겼다.
- weather.gd와 town.gd에서 나무 그늘, 가로등, 여름 아지랑이, 겨울 유리창과 야간 실내 빛을 보강했다. tests/route.gd에 원화 크기, 마지막 동작 칸과 이동 거리 검사를 추가했다.

## 3.3 지붕 너머, 숲길까지 (2026-12-31)

- 같은 집과 가로수가 반복되던 곳에 옥상·빌라·상점 소품과 바람에 흔들리는 잎을 그렸다. tools/art.py, game/toon/places.png, game/places.gd, town.gd, diner.gd에 반영했다. 높아진 건물이나 전선이 주인공을 가릴 때는 더 투명하게 보이도록 했다.
- tools/cast.py, game/toon/move 세 벌, acting.png, ink.gd, life.gd, street.gd에서 다리 회전 효과를 실제 무릎과 신발 동작으로 바꾸고 두 친구의 보폭, 선글라스, 귀와 코 동작을 따로 그렸다.
- weather.gd와 거리 그림에 비 갠 뒤의 빛, 우산·유리창 물방울, 바퀴 옆 물보라, 눈 쌓인 지붕과 인물별 신발 자국을 추가했다.
- tests/route.gd에 그림판 크기와 옷별 마지막 칸, 토끼의 보폭을 확인하는 검사를 추가했다. 기존 조작과 도장·이동 규칙, 설거지 상어 원화는 유지했다.
