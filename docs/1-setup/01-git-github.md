# 모듈 ① Git과 GitHub

## 목표
- Git 설치, 이름·이메일 설정
- GitHub에 **공개 저장소** `pill-care` 만들기
- SSH 키로 인증하고 clone → 첫 커밋 → push
- `.gitignore`로 올리면 안 되는 파일 막기

## 이미 알면 건너뛰기
아래가 전부 설명 없이 되면 체크포인트만 확인하고 넘어가세요.
- `ssh -T git@github.com` 결과가 무슨 뜻인지 안다
- `.gitignore`에 이미 커밋된 파일을 넣어도 안 지워지는 이유를 안다

## 해설

### 공개 저장소에서 꼭 지킬 것
공개 저장소는 **전 세계 누구나** 코드를 봐요. 커밋 기록도 전부 보여서, 비밀번호나 API 키를 한 번 커밋하면 나중에 지워도 기록에 남아요. 봇이 GitHub를 실시간으로 훑어서 키를 수집하기도 해요.
그래서 이 프로젝트는 처음부터 이렇게 해요.
- 비밀값은 전부 `.env` 파일에만 쓰고, `.env`는 `.gitignore`로 막아요.
- 대신 `.env.example`(값은 비운 견본)을 커밋해서 어떤 설정이 필요한지만 알려요.
- 나중에 나올 식약처 API 키, AI API 키, JWT 비밀키도 전부 같은 규칙이에요.
- 실수로 올렸다면: 파일을 지우는 것보다 **키를 먼저 폐기·재발급**하는 게 우선이에요.

참고로 비공개 저장소도 GitHub 무료 요금제에서 개수 제한 없이 무료예요. 여기서는 포트폴리오로 보여주기 좋아서 공개로 가요.

### SSH 인증이 뭐냐
GitHub는 push할 때 "너 누구야?"를 확인해요. 방법은 두 가지예요.
- **HTTPS + 토큰**: 비밀번호 대신 긴 토큰 문자열을 써요. 만료되면 다시 만들어야 해요.
- **SSH 키**: 내 PC에 **개인 키**(절대 공유 금지)를, GitHub에 **공개 키**를 등록해요. 한 번 해두면 계속 써요. → 이걸로 가요.

## 따라치기

### 1. Git 설치 (PowerShell, 관리자)
```powershell
# winget: Windows 11 기본 패키지 관리자
winget install --id Git.Git -e
# 설치 후 PowerShell을 닫았다가 새로 열고 확인
git --version
```
설치되면 시작 메뉴에 **Git Bash**가 생겨요. 여기부터는 Git Bash에서 해요.

### 2. 이름·이메일 설정 (Git Bash)
```bash
# 커밋에 찍히는 작성자 정보. GitHub 계정 이메일과 같게 해야 잔디(기여 그래프)에 잡혀요
git config --global user.name "본인 이름 또는 닉네임"
git config --global user.email "GitHub에 등록한 이메일"

# 이메일을 공개하기 싫으면 GitHub Settings > Emails 의 noreply 주소를 써도 돼요
# 예: 46737073+kaserrrj@users.noreply.github.com

# 새 저장소의 기본 브랜치 이름을 main으로
git config --global init.defaultBranch main

# Windows는 줄바꿈이 CRLF, 리눅스·맥은 LF. 커밋할 때 LF로 맞춰 주는 설정
git config --global core.autocrlf true

# 설정 확인
git config --global --list
```

### 3. SSH 키 만들고 GitHub에 등록 (Git Bash)
```bash
# ed25519: 지금 GitHub가 권장하는 키 방식. -C 뒤는 키에 붙는 메모(이메일 관례)
ssh-keygen -t ed25519 -C "GitHub 이메일"
# 저장 위치 물으면 엔터(기본값 ~/.ssh/id_ed25519)
# passphrase(키 비밀번호)는 넣는 걸 권장. 회사 PC면 특히

# 공개 키 내용 출력 → 전체 복사
cat ~/.ssh/id_ed25519.pub
```
GitHub 웹 → 오른쪽 위 프로필 → **Settings → SSH and GPG keys → New SSH key** → Title은 `회사PC` 같은 이름, Key에 붙여넣기 → 저장.

```bash
# 연결 테스트. 처음엔 "Are you sure you want to continue connecting?" → yes
ssh -T git@github.com
# 성공: "Hi kaserrrj! You've successfully authenticated, but GitHub does not provide shell access."
# (shell access 없다는 말은 정상이에요)
```
> 회사망에서 22번 포트가 막혀 있으면 실패할 수 있어요. 그때는 GitHub 문서의 "Using SSH over the HTTPS port"(443 포트로 SSH)를 쓰거나 저한테 에러를 붙여주세요.

### 4. GitHub에 공개 저장소 만들기 (웹)
GitHub 오른쪽 위 **+ → New repository**
- Repository name: `pill-care`
- Description: `약 복용 관리 앱으로 공부하는 풀스택 학습 저장소`
- **Public** 선택
- **Add a README file 체크 안 함**, .gitignore·license도 None (우리가 직접 만들어요)

만들고 나면 **저한테 "만들었어"라고 알려주세요.** 이 자료(docs 폴더)를 저장소에 올려 둘게요.

### 5. clone, 첫 커밋 (Git Bash)
```bash
# 작업 폴더 만들기. 경로에 한글·공백이 없으면 도구들이 덜 말썽 부려요
mkdir -p /c/dev && cd /c/dev

# SSH 주소로 clone (HTTPS 주소 아님!)
git clone git@github.com:kaserrrj/pill-care.git
cd pill-care
```

`.gitignore`와 `.gitattributes`는 둘 다 **저장소 맨 위 폴더(루트)**에 만들어요: `C:\dev\pill-care\.gitignore`, `C:\dev\pill-care\.gitattributes` (`docs` 폴더와 같은 위치).

> **메모장 주의**: 그냥 저장하면 `.gitignore.txt`가 돼요. 저장 창에서 **파일 형식: 모든 파일**로 바꾸고 파일 이름에 `.gitignore`를 입력하세요. Git Bash에서 `ls -a`로 이름 끝에 `.txt`가 없는지 확인해요. (VS Code는 모듈 ③에서 설치해요)

`.gitignore` 만들기 (= **무엇을 올리지 않을지**):
```gitignore
# ===== 비밀값: 절대 커밋 금지 =====
.env
.env.*
# 견본 파일은 예외로 커밋 (주석은 꼭 줄 맨 앞에. 줄 끝 주석은 규칙으로 인식돼요)
!.env.example

# ===== Node (frontend, app) =====
node_modules/
dist/
build/
.expo/
npm-debug.log*

# ===== Java (backend) =====
backend/**/build/
backend/**/target/
.gradle/
*.class

# ===== IDE =====
.idea/
*.iml
.vscode/*
# 편집기 공용 설정은 커밋
!.vscode/settings.json
!.vscode/extensions.json

# ===== OS =====
Thumbs.db
.DS_Store
```
`.gitattributes` 만들기 (= **올리는 파일을 어떻게 다룰지**). 파일 종류별로 Git이 어떻게 처리할지 정하는 규칙 파일이고, 여기서는 줄바꿈 통일에 써요.
- Windows는 줄 끝을 `CRLF`(\r\n), 리눅스·맥은 `LF`(\n)로 저장해요.
- 안 맞추면 내용은 그대로인데 모든 줄이 "변경됨"으로 잡히거나, 나중에 Docker·Jenkins(리눅스)에서 셸 스크립트가 `\r` 때문에 실행이 안 돼요.
- `* text=auto eol=lf`: 텍스트 파일은 전부 LF로 통일
- `*.bat`, `*.cmd`: Windows 전용 스크립트라 CRLF 유지
- `*.png`, `*.jpg`는 `binary`: Git이 줄바꿈을 건드리면 이미지가 깨지니 손대지 않게
```gitattributes
* text=auto eol=lf
*.bat text eol=crlf
*.cmd text eol=crlf
*.png binary
*.jpg binary
```

```bash
git status                  # 새 파일 2개가 Untracked로 보임
git add .gitignore .gitattributes
git commit -m "chore: gitignore, gitattributes 추가"
git push -u origin main     # -u: 다음부턴 git push만 쳐도 됨
```
GitHub 웹에서 파일 2개가 보이면 성공이에요.

### 6. .gitignore 동작 확인
```bash
echo "SECRET=abc" > .env
git status        # .env가 목록에 안 나오면 정상 (무시되고 있음)
git check-ignore -v .env   # 어떤 규칙 때문에 무시되는지 보여줌
rm .env
```

### 7. (선택) GUI 도구 Fork로 커밋하기
커밋·push는 GUI 도구 **Fork**로 해도 돼요. 다만 명령어 기본(`status`, `add`, `commit`, `push`, `pull`)은 한 번씩 손으로 쳐 보고 넘어가요. 나중에 Jenkins, Docker 안에서는 GUI 없이 명령어만 쓰거든요.
```powershell
winget install -e --id Fork.Fork     # 무료 평가판, 기간 제한 없이 사용 가능(정식은 유료 라이선스)
```
- 처음 실행 시 이름·이메일은 2번에서 설정한 값이 그대로 보여야 해요.
- **File → Preferences → Git → SSH Client**를 **OpenSSH**로 두면 3번에서 만든 `~/.ssh/id_ed25519` 키를 그대로 써요.
- 이미 clone한 저장소는 **File → Open Repository**로 `C:\dev\pill-care`를 열면 돼요.
- 화면과 명령의 대응: 왼쪽 Unstaged → **Stage**(= `git add`), 메시지 입력 → **Commit**(= `git commit`), 위쪽 **Push / Pull** 버튼.
- Fork 공식 사이트: https://git-fork.com/

## 직접 해보기
- 커밋 메시지 규칙을 하나 정해 보세요. 이 자료는 `종류: 내용` 형식(feat, fix, docs, chore)을 써요.
- `.gitignore`에 이미 커밋된 파일을 나중에 추가하면 어떻게 되는지 찾아보고, 해결 명령(`git rm --cached`)을 기록에 적어 보세요.

## 체크포인트
- [ ] `ssh -T git@github.com` 결과에 내 아이디가 나온다
- [ ] GitHub에 공개 저장소 `pill-care`가 있고 `.gitignore`, `.gitattributes`가 올라가 있다
- [ ] `.env`를 만들어도 `git status`에 안 나온다

## 사용 버전과 링크 (2026-12-17 확인)
- Git for Windows 최신(winget 설치), 키 방식 ed25519
- Git 공식 책(한국어): https://git-scm.com/book/ko/v2
- GitHub SSH 키 생성·등록: https://docs.github.com/ko/authentication/connecting-to-github-with-ssh
- 443 포트로 SSH: https://docs.github.com/ko/authentication/troubleshooting-ssh/using-ssh-over-the-https-port
- 언어별 .gitignore 모음(GitHub 공식): https://github.com/github/gitignore
- 키가 노출됐을 때: https://docs.github.com/ko/code-security/secret-scanning
- 영상: 세팅 단계는 문서 화면 따라가기가 더 정확해서 생략했어요.

## 학습 기록 틀 (docs/study-log/1-setup.md에 복사)
```markdown
### ① Git과 GitHub
- 한 것:
- 새로 안 것 (1~3줄):
- 막혔던 점과 해결:
- 공개 저장소에서 비밀값을 막는 방법을 내 말로:
```
