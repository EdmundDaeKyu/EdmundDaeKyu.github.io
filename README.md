# 포트폴리오 사이트

게임 기획 포트폴리오. GitHub Pages로 `https://edmunddaekyu.github.io/`에 올라간다.

## 구성

| 경로 | 내용 |
|---|---|
| `index.html` | 홈 — 소개와 여섯 섹션(01 게임 · 02 기획 역량 · 03 전투 · 04 역기획서 · 05 고찰 · 06 AI 활용). 손으로 쓴 페이지 |
| `combat/index.html` | 전투 — Edgerunners 보스전(Unity 버티컬 슬라이스, 진행 중) 개요: 핵심 질문, 기둥, 핵심 루프, 캐릭터 디자인, 역할, 진행 상태, 크레딧. 손으로 쓴 페이지 |
| `combat/plan.html` | 보스전 기획서 덱(15장) — 전투의 핵심, 캐릭터 디자인, 보스 설계. 원본은 `src/decks/bossfight/`(설명은 `notes/`), `build_decks.pl`의 `@DECKS`에 `'fight'` 묶음으로 적는다. 그림은 `assets/img/bossplan_*.webp`. `tools/build_decks.pl`이 만든다(손으로 고치지 않는다) |
| `combat/rules.html` · `boss-ai.html` · `patterns.html` · `tuning.html` | 전투의 하위 페이지 — 전투 규칙(대응 체계 · 주도권 · 리볼버 견제 · 칼날 판정), 보스 AI(FSM), 패턴 목록, 조정 기록 · 도구. 손으로 쓴 페이지 |
| `combat/p02.html` · `p18.html` · `sandevistan.html` | 대표 패턴 상세 — 3연격, 전류 폭발, 산데비스탄. 손으로 쓴 페이지 |
| `assets/css/combat.css` | 전투 페이지 공통 스타일(`site.css` 위에 얹는다) |
| `edgerunners/index.html` | Edgerunners 게임 — 소개, 플레이 링크, 장면, 한 판의 흐름, 조작 |
| `edgerunners/plan/index.html` | 기획서 탭 첫 화면 = 개요 기획서. 왼쪽에 모든 기획서 · 작업 내역의 장 목차. `tools/build_decks.pl`이 만든다 (`plan/overview.html`은 이 페이지로 보내는 옛 주소) |
| `edgerunners/summary.html` · `assets/pdf/edgerunners_summary.pdf` | 기획 요약 PDF(14쪽)와 그 인쇄용 페이지. 장 목록은 `build_decks.pl`의 `@SUMMARY` |
| `edgerunners/plan/<덱>.html` | 기획서 한 벌. `tools/build_decks.pl`이 만든다(손으로 고치지 않는다) |
| `edgerunners/log/index.html` | Edgerunners 작업 내역 — 개발 과정 덱. 역시 `tools/build_decks.pl`이 만든다 |
| `analysis/index.html` | 역기획서 목록 — 리그 오브 레전드 1 · 2편, 엘든 링 림그레이브, 원신 몬드, 클래시로얄. `tools/build_decks.pl`이 만든다 |
| `analysis/<덱>.html` | 역기획서 한 벌. `tools/build_decks.pl`이 만든다(손으로 고치지 않는다) |
| `essays/index.html` · `essays/<글>.html` | 고찰 — 짧은 칼럼(프래그마타 · 연운, 연재 「세계의 상태와 서사」). 본문은 `src/essays/<글>.html`, 제목 · 요약 · 순서는 `build_decks.pl`의 `@ESSAYS`. `tools/build_decks.pl`이 만든다 |
| `essays/fun.html` | 고찰에 싣는 발표 자료 덱 — 「내가 생각하는 게임의 재미, 그리고 중요한 부분」. 원본은 `src/decks/fun/`, `build_decks.pl`의 `@DECKS`에 `'talk'` 묶음으로 적는다 |
| `essays/feel.html` | 고찰에 싣는 발표 자료 덱 — 「좋은 전투 손맛의 특징 — 1부」(세키로 · 팬텀 블레이드 제로). 원본은 `src/decks/feel/`. 7 · 9번 장의 그림을 누르면 플레이 영상(`assets/video/`)이 재생된다 |
| `ai/index.html` | AI 활용 — 단계별 역할 분담, 인수인계 문서, 검증 규칙, 기획용 도구. 손으로 쓴 페이지 |
| `assets/` | 글꼴(페이퍼로지), 스타일, 슬라이드 보기 스크립트, 그림(WebP), 덱에 붙는 영상(MP4) |
| `src/decks/<덱>/` | 덱 원본. claude.ai Slides 덱의 `deck.json`과 `slides/*.html`, 장마다 붙는 설명 `notes/<장 id>.md` |
| `tools/NOTES_FORMAT.md` | 장별 설명을 쓰는 형식(칸 · 소제목 · 도식) |

게임 웹 빌드는 이 저장소에 넣지 않는다.
따로 `edgerunners-play` 저장소에 올려 `https://edmunddaekyu.github.io/edgerunners-play/`에서 돌린다.
빌드가 수십 MB라 여기에 커밋하면 저장소가 금방 커진다.

## 기획서를 고친 뒤

1. claude.ai 덱에서 고쳤다면 그 덱의 `deck.json`과 `slides/*.html`을 `src/decks/<덱>/`에 덮어쓴다.
2. 새 그림이 생겼으면 `tools/images.tsv`에 `blob id → 그림 이름`을 적고, 그림을 WebP로 만든다.

   ```bash
   G="<Godot 4.7 실행 파일>"
   "$G" --headless --script tools/to_webp.gd -- <원본 폴더> assets/img 1920 <그림 이름> …
   ```

3. 장마다 설명을 `src/decks/<덱>/notes/<장 id>.md`에 쓴다. 형식은 `tools/NOTES_FORMAT.md`에 있다.
   설명 파일이 없는 장은 슬라이드의 발표자 노트를 한 문단으로 보여 준다.
4. 페이지를 다시 만든다.

   ```bash
   perl tools/build_decks.pl
   ```

## 요약 PDF를 다시 만들 때

```bash
perl tools/build_decks.pl
node tools/make_pdf.js     # Playwright 필요. 끝에 tools/shrink_pdf.py(PyMuPDF)로 그림 용량을 줄인다
```

## 역기획서를 더하거나 고친 뒤

1. claude.ai 덱의 `deck.json`과 `slides/*.html`을 `src/decks/<덱>/`에 넣고, `tools/build_decks.pl`의 `@DECKS`에 `'study'` 묶음으로 한 줄을 더한다(마지막 칸은 카드에 붙는 게임 이름).
2. 그림은 위와 같이 `tools/images.tsv`에 짝을 적고 WebP로 만든다. 이름은 `<덱>_<번호>`로 맞췄다.
3. 림그레이브는 Keynote PDF라 장마다 1920×1080 그림 한 장(`limgrave_<번호>.webp`)으로 옮겼다. 원본을 고치면 PDF에서 다시 뽑는다.
4. 홈(`index.html`)의 역기획서 카드는 손으로 쓴 것이라 덱을 더하면 함께 고친다.
5. `perl tools/build_decks.pl`

## 발표 자료 덱을 고찰에 더하거나 고친 뒤

1. claude.ai 덱의 `deck.json`, `deck.css`(형식 v5 덱의 공유 스타일), `slides/*.html`을 `src/decks/<덱>/`에 넣고, `tools/build_decks.pl`의 `@DECKS`에 `'talk'` 묶음으로 한 줄을 더한다(끝의 세 칸은 카드 이름 · 날짜 · 부제).
2. `deck.css`가 있는 덱은 빌드가 선택자를 `.slide-frame.v5` 안으로 좁혀 페이지 머리에 싣는다. 사이트 스타일과 이름이 겹치는 클래스(`.card` 등)는 `scoped_css`에서 먼저 되돌린다.
3. 그림은 `tools/images.tsv`에 짝을 적는다. 다른 덱에 이미 있는 그림은 같은 이름을 다시 쓴다.
   영상이 붙은 그림(`data-video`)은 영상을 H.264 MP4로 `assets/video/`에 넣고 `tools/videos.tsv`에 짝을 적는다.
4. 홈(`index.html`)의 고찰 카드는 손으로 쓴 것이라 함께 고친다.
5. `perl tools/build_decks.pl`

## 전투 페이지를 고칠 때

- 내용의 출처는 전투 프로젝트의 `Docs/PortfolioSiteHandoff.md`와 그 문서가 가리키는 파일이다. 수치가 문서마다 다르면 `Docs/BossFSM.md` 5 ~ 9장과 수치 표가 맞다.
- 미완성 프로젝트라 수치는 "현재 튜닝값"으로만 쓴다. 기준 날짜(지금 2026.12.24)가 페이지마다 알림 상자에 적혀 있으니 수치를 고치면 날짜도 같이 고친다.
- 머리 메뉴와 전투 탭은 `combat/*.html` 여덟 장에 손으로 들어 있고, `combat/plan.html`은 `tools/build_decks.pl`의 `site_nav` · `combat_tabs`가 만든다. 메뉴나 탭을 바꾸면 양쪽을 함께 고친다.
- 이 PC에서 `perl tools/build_decks.pl`을 돌리면 내용은 같아도 줄 끝 문자(CRLF)가 섞여 만든 페이지 전체가 바뀐 것으로 잡힌다. 메뉴만 바꿀 때는 만든 페이지의 그 줄만 고치는 편이 낫다.

## 전투 페이지에 영상 · 그림을 넣을 때

영상 · 그림이 들어갈 자리는 `hidden`을 붙여 숨겨 두었다(`data-slot`으로 찾는다). 파일을 아래 이름으로 넣고 그 자리의 `hidden`을 지우면 보인다.
영상은 H.264 MP4로 `assets/video/`에, 그림은 WebP로 `assets/img/`에 넣는다. 영상에 `poster`를 붙이면 재생 전 화면이 생긴다.
깃허브는 100MB가 넘는 파일을 받지 않으니, 녹화본은 1080p로 줄이고 재생 정보(moov)를 파일 앞으로 옮겨 넣는다(그래야 다 받기 전에 재생된다).

| 자리(`data-slot`) | 페이지 | 파일 | 내용 |
|---|---|---|---|
| `full` (넣음, 2026.12.27) | `combat/index.html` | `assets/video/combat_full.mp4` · 포스터 `assets/img/combat_full_poster.webp` | 전체 한 판(등장 컷신 → 1페이즈 → 2페이즈 → 클리어), 1080p 30fps |
| `execute` | `combat/rules.html` | `assets/video/combat_execute.mp4` | 체간 무너짐 → 처형, 보스가 쳐내는 장면 |
| `revolver` | `combat/rules.html` | `assets/video/combat_revolver.mp4` | 멀리서 리볼버로 뛰어오는 보스를 멈추는 장면 |
| `blade` | `combat/rules.html` | `assets/video/combat_blade.mp4` | 판정 표시(F2)를 켠 칼날 판정 |
| `phase2` | `combat/rules.html` | `assets/video/combat_phase2.mp4` | 2페이즈 전환 연출 |
| `p02` | `combat/p02.html` | `assets/video/combat_p02.mp4` | 3연격을 패리 3번으로 받기 |
| `p18` | `combat/p18.html` | `assets/video/combat_p18.mp4` | 전류 폭발: 예고 → 뒤로 회피 성공 → 무력화 / 실패 |
| `sande` | `combat/sandevistan.html` | `assets/video/combat_sande.mp4` | 산데비스탄 강습 · 연격 |
| `table` | `combat/tuning.html` | `assets/img/combat_tool_table.webp` | 수치 표(엑셀) 화면 |
| `tools` | `combat/tuning.html` | `assets/img/combat_tool_pattern_test.webp` · `combat_tool_practice.webp` | 패턴 테스트 창 · 연습 모드 화면 |

캐릭터 컨셉 스케치 넉 장은 `assets/img/combat_char_*.webp`로 이미 들어 있다(개요의 캐릭터 디자인, 홈 카드, 산데비스탄 페이지).
전투 스크린샷이 생기면 홈(`index.html`) 전투 카드의 그림과 `combat/index.html` 머리의 그림도 바꿀 수 있다.

## 미리 보기

글꼴을 상대 경로로 불러서, 파일을 그냥 열면 브라우저가 글꼴을 막을 수 있다.
로컬 서버로 열거나 Chrome에 `--allow-file-access-from-files`를 주고 연다.

## 채울 칸

이름 · 한 줄 소개 · 연락처는 홈(`index.html`)에, 이름은 각 페이지의 머리 · 바닥에도 들어 있다.
덱 페이지와 기획서 목록의 머리 · 바닥은 `tools/build_decks.pl` 안에 있으니 거기서 고친다.

## 글꼴

페이퍼로지(Paperlogy) — SIL Open Font License 1.1.
