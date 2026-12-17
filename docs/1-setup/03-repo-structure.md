# 모듈 ③ 저장소 구조

> 모듈 ②에서 설치한 VS Code로 `C:\dev\pill-care`를 열고, 명령은 VS Code 터미널(Git Bash)에서 쳐요. 커밋은 명령어든 Fork든 편한 쪽으로 하세요.

## 목표
- 한 저장소(모노레포)에 웹·서버·앱 폴더를 나누고, 루트 README로 저장소 소개하기

## 해설
### 왜 한 저장소인가
웹(React), 서버(Spring), 앱(React Native)을 저장소 3개로 나눌 수도 있어요. 혼자 공부하는 지금은 한 저장소가 나아요.
- 기능 하나(예: 약 등록)를 서버·웹·앱에 걸쳐 만들 때 **커밋 하나**로 묶여요.
- 2단계에서 만들 타입 정의를 웹과 앱이 같이 쓰기 쉬워요(`shared/`).
- 포트폴리오로 보여줄 때 링크가 하나예요.

### 빈 폴더는 Git에 안 올라가요
Git은 **파일**만 추적해요. 빈 폴더를 올리려면 안에 아무 파일이나 하나 둬야 해서, 관례로 빈 파일 `.gitkeep`을 넣어요. 나중에 진짜 코드가 생기면 지워도 돼요.

## 따라치기 (VS Code 터미널, `/c/dev/pill-care`에서)
```bash
cd /c/dev/pill-care
git pull                 # 최신 docs/ 받아오기 (Fork: Pull 버튼)

# -p: 중간 폴더까지 한 번에 만들고, 이미 있으면 그냥 넘어감
mkdir -p frontend backend app shared docs/study-log   # bruno/는 모듈 ②에서 이미 생김

# 빈 폴더마다 .gitkeep 넣기
for d in frontend backend app shared; do touch "$d/.gitkeep"; done
```

완성 모양:
```
pill-care/
├─ frontend/      # 3~4단계: React(TypeScript), Vue 비교
├─ backend/       # 5단계: Spring Boot API
├─ app/           # 7단계: React Native(Expo)
├─ shared/        # 2단계~: 웹·앱 공용 타입
├─ bruno/         # API 요청 모음 (모듈 ②에서 생성)
├─ docs/
│  ├─ 1-setup/    # 이 자료
│  └─ study-log/  # 내 학습 기록
├─ compose.yaml   # 모듈 ④: PostgreSQL + Redis
├─ .env.example   # 모듈 ④: 설정 견본 (값은 비움)
├─ .gitignore
├─ .gitattributes
└─ README.md
```

루트 `README.md`를 VS Code에서 새 파일로 만들어요(탐색기에서 루트 선택 → 새 파일). `Ctrl+Shift+V`로 미리보기가 돼요. 아래를 복사해서 내 말로 고쳐 보세요.
```markdown
# pill-care 💊

약 복용 관리 앱을 만들면서 웹·백엔드·앱을 끝까지 공부하는 저장소입니다.

## 기능 (목표)
- 약 이름 검색 등록 (식약처 공공 API)
- 복용 체크와 알림, 날짜별 복용 달력
- 주간·월간 달성률 그래프, 병용금기 경고
- 사진으로 약 자동 등록 (AI)

## 기술
| 영역 | 기술 |
|---|---|
| 웹 | TypeScript, React, Vue(비교) |
| 서버 | Java 21, Spring Boot, PostgreSQL, Redis |
| 앱 | React Native (Expo) |
| 배포 | Docker, Jenkins, GitHub Actions |

## 폴더
- `frontend/` 웹, `backend/` API 서버, `app/` 모바일 앱, `shared/` 공용 타입
- `docs/` 학습 자료와 기록

## 로컬 실행
`.env.example`을 `.env`로 복사해 값을 채운 뒤 `docker compose up -d`
```

```bash
git add .
git status               # 무엇이 올라가는지 꼭 눈으로 확인하는 습관
git commit -m "chore: 저장소 폴더 구조와 README"
git push
```
> 🍴 Fork: Local Changes → 전체 Stage → 메시지 입력 → Commit → Push

## 직접 해보기
- 학습 기록 파일을 `docs/study-log/1-setup.md`에 두고 모듈 ①② 기록을 채워 커밋해 보세요. 자료 폴더(`docs/1-setup/`) 안에 만들어 뒀다면 기록 위치로 옮겨요:
  ```bash
  git mv docs/1-setup/study-log/1-setup.md docs/study-log/1-setup.md   # 이동도 Git 기록에 남김
  ```

## 체크포인트
- [ ] GitHub 웹에서 폴더 5개와 README가 보이고, README가 첫 화면에 예쁘게 나온다

## 링크
- GitHub README 안내: https://docs.github.com/ko/repositories/managing-your-repositorys-settings-and-features/customizing-your-repository/about-readmes
- Markdown 문법(GitHub 공식): https://docs.github.com/ko/get-started/writing-on-github/getting-started-with-writing-and-formatting-on-github/basic-writing-and-formatting-syntax

## 학습 기록 틀
- **저장 파일**: `docs/study-log/1-setup.md` (1단계 모듈 4개 기록을 이 파일 하나에 순서대로 이어서 써요)
- **파일 안 제목**: `### ③ 저장소 구조` (아래 틀 첫 줄 그대로)
- 파일을 처음 만들 때는 맨 위에 `# 1단계 개발 환경 세팅 학습 기록` 한 줄을 넣어요.
- 커밋 메시지 예: `docs: 1단계 ③ 학습 기록`
```markdown
### ③ 저장소 구조
- 폴더를 이렇게 나눈 이유 (내 말로):
- 빈 폴더에 .gitkeep을 넣는 이유:
```
