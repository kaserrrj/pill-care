# 모듈 ② 개발 도구

> 이 모듈을 먼저 끝내 두면, 이후 모듈 ③④는 전부 VS Code(편집 + 터미널)와 Fork로 진행해요.

## 목표
Node(nvm), JDK 21, VS Code + 확장(ESLint·Prettier, Java·Spring), Bruno 설치하고 하나씩 동작 확인. 웹·앱·백엔드를 **전부 VS Code 하나로** 개발해요.

## 해설
| 도구 | 하는 일 | Java 쪽으로 치면 |
|---|---|---|
| Node.js | 브라우저 밖에서 JS/TS를 실행. React 개발 서버·빌드 도구가 Node 위에서 돌아요 | JVM |
| npm | 라이브러리 설치·관리 (Node에 포함) | Maven/Gradle 의존성 관리 |
| nvm | Node 버전을 여러 개 깔고 바꿔 쓰기 | SDKMAN, 여러 JDK 전환 |
| ESLint | 코드의 실수·나쁜 패턴 검사 | Checkstyle, SonarLint |
| Prettier | 코드 모양(들여쓰기, 따옴표) 자동 정리 | IDE 자동 포맷 |
| Extension Pack for Java | VS Code에서 Java 자동완성·디버깅·Gradle/Maven·JUnit 실행 | IDE의 Java 지원 |
| Spring Boot Extension Pack | Spring Boot 프로젝트 생성(Initializr), application.yml 자동완성, 실행 중인 앱 관리 | IDE의 Spring 지원 |
| Bruno | API 요청 보내보기. 요청을 **파일로** 저장해서 Git에 같이 커밋 가능 | Postman |

**왜 nvm으로 Node를 까나**: 프로젝트마다 요구하는 Node 버전이 달라요. 처음부터 nvm으로 깔면 나중에 버전 바꿀 때 지우고 다시 깔 필요가 없어요.

**Node 버전**: 짝수 버전이 LTS(장기 지원)가 돼요. 지금 LTS는 **v26(Lithium)**, 최신은 v26.15.0 (2026-12-07)이에요.

## 따라치기

### 1. 한 번에 설치 (PowerShell, 관리자)
```powershell
# -e: 정확히 이 ID만. 각 줄 설치가 끝나면 다음 줄
winget install -e --id CoreyButler.NVMforWindows      # nvm (Windows판)
winget install -e --id Microsoft.VisualStudioCode
winget install -e --id EclipseAdoptium.Temurin.21.JDK # 무료 OpenJDK 21 배포판
winget install -e --id Bruno.Bruno
```
> ID를 못 찾는다고 나오면 `winget search 이름`으로 정확한 ID를 확인하세요.
> 설치가 끝나면 **PowerShell을 닫고 관리자로 다시 열어요.** 환경변수(PATH)는 새 창부터 적용돼요.

### 2. Node 설치 (PowerShell, 관리자)
```powershell
nvm version            # nvm 설치 확인
nvm install lts        # 현재 LTS(26.x) 설치
nvm list               # 설치된 버전 목록. 표시된 번호 확인
nvm use 26.15.0        # 위에서 본 번호로 (관리자 권한 필요)
node -v                # v26.x.x
npm -v
```
> 기존에 Node를 다른 방법으로 깐 적이 있으면 먼저 지워야 nvm이 제대로 동작해요. 지금 PC는 깨끗하니 괜찮아요.

### 3. JDK 확인

**Temurin과 Oracle JDK, 뭐가 다른가요?**
둘 다 같은 오픈소스 코드(**OpenJDK**)로 만든 JDK라서 기능과 성능은 사실상 같아요. 차이는 **누가 빌드했고, 어떤 라이선스로 배포하느냐**예요.

| | Eclipse Temurin | Oracle JDK |
|---|---|---|
| 만든 곳 | Eclipse 재단 Adoptium 프로젝트 | Oracle |
| 소스 | OpenJDK | OpenJDK (+ Oracle 빌드) |
| 라이선스 | GPLv2 + Classpath Exception (오픈소스) | JDK 21은 2026년 9월까지 NFTC(무료), 그 이후 업데이트는 **OTN 라이선스** |
| 회사·상용 사용 | 무료 | 21의 최신 업데이트를 회사에서 쓰려면 **유료 구독** 필요 |
| 보안 업데이트 | 무료로 계속 제공 | 구독자에게 제공 |

- NFTC(No-Fee Terms and Conditions): Oracle이 LTS 버전을 **다음 LTS가 나오고 1년 뒤까지만** 무료로 주는 조건이에요. JDK 25(LTS)가 2025년 9월에 나와서 JDK 21의 무료 기간은 2026년 9월에 끝났어요.
- 그래서 개인 공부든 회사든 **Temurin 같은 OpenJDK 배포판을 쓰면 라이선스 걱정이 없어요.** (같은 부류: Amazon Corretto, Microsoft Build of OpenJDK, Azul Zulu)
- 회사 서버에서 Oracle JDK를 쓰고 있다면 라이선스를 확인해 볼 만한 포인트예요.

```powershell
java -version          # openjdk version "21.x.x" ... Temurin
echo $env:JAVA_HOME    # 비어 있으면 아래처럼 설정
```
JAVA_HOME이 비어 있으면: 시작 → "시스템 환경 변수 편집" → 환경 변수 → 시스템 변수 새로 만들기 → `JAVA_HOME` = `C:\Program Files\Eclipse Adoptium\jdk-21...` (실제 폴더명).
Spring Boot 4.x도 Java 17 이상이면 돼서 21이면 충분해요. VS Code의 Java 확장도 이 JDK를 써요.

### 4. VS Code 확장과 공용 설정
VS Code 실행 → `파일 → 폴더 열기` → `C:\dev\pill-care`.

**터미널을 Git Bash로**: 앞으로 VS Code 안의 터미널(Ctrl+`)에서 명령을 쳐요. `Ctrl+Shift+P` → `Terminal: Select Default Profile` → **Git Bash** 선택. 새 터미널을 열면 Git Bash가 떠요. (winget, nvm처럼 관리자 권한이 필요한 명령만 PowerShell 관리자 창에서 해요)

터미널에서:
```bash
code --install-extension dbaeumer.vscode-eslint
code --install-extension esbenp.prettier-vscode
# Java·Spring (6단계 백엔드용). Java 팩 안에 언어 지원, 디버거, 테스트 실행, Maven·Gradle 지원이 들어 있어요
code --install-extension vscjava.vscode-java-pack
code --install-extension vmware.vscode-boot-dev-pack
```
> Java 확장이 JDK를 못 찾으면 오른쪽 아래에 알림이 떠요. 3번에서 JAVA_HOME을 설정했다면 VS Code를 껐다 켜면 돼요. `Ctrl+Shift+P` → `Java: Configure Java Runtime`에서 21이 보이면 정상이에요.
> Spring 프로젝트 만들기는 6단계에서 `Ctrl+Shift+P` → `Spring Initializr: Create a Gradle Project`로 해요. 지금은 설치만.
`.vscode/settings.json` 만들기 (저장소에 커밋해서 어느 PC에서든 같은 설정):
```jsonc
{
  // 저장할 때 Prettier로 자동 정리
  "editor.formatOnSave": true,
  "editor.defaultFormatter": "esbenp.prettier-vscode",
  // 저장할 때 ESLint가 고칠 수 있는 건 자동 수정
  "editor.codeActionsOnSave": { "source.fixAll.eslint": "explicit" },
  // 줄바꿈 LF로 통일 (.gitattributes와 맞춤)
  "files.eol": "\n"
}
```
루트에 `.prettierrc` 만들기:
```json
{
  "singleQuote": true,
  "semi": true,
  "printWidth": 100
}
```
> ESLint 규칙 파일(`eslint.config.js`)은 2단계에서 TypeScript 프로젝트를 만들 때 같이 만들어요. 규칙은 프로젝트마다 붙는 거라 지금은 확장만 깔아 둬요.

**동작 확인**: `test.js`를 만들고 `const a = "hi"   ;` 처럼 엉망으로 쓴 뒤 저장 → `const a = 'hi';`로 바뀌면 Prettier 동작. 확인 후 파일 삭제.

### 5. Bruno로 첫 요청
1. Bruno 실행 → **Create Collection** → 이름 `pill-care`, 위치 `C:\dev\pill-care\bruno`
2. **New Request** → 이름 `github-zen`, GET `https://api.github.com/zen` → 보내기(Ctrl+Enter)
3. 오른쪽에 짧은 영어 문장이 오면 성공
4. `bruno/` 폴더에 `.bru` 파일이 생긴 걸 확인 → 요청이 그냥 텍스트 파일이라 Git으로 관리돼요

```bash
git add .vscode/settings.json .prettierrc bruno/
git commit -m "chore: VS Code 공용 설정, Prettier, Bruno 컬렉션"
git push
```
> 🍴 Fork: Local Changes에서 해당 파일만 Stage → Commit → Push. `.env`가 목록에 없는지 꼭 확인

## 자주 막히는 곳
**`nvm` 명령을 인식하지 못함** (`'nvm'은(는) ... 인식되지 않습니다` / `The term 'nvm' is not recognized`)
- nvm 설치가 PATH 환경변수에 `NVM_HOME`, `NVM_SYMLINK`를 등록하는데, **이미 열려 있던 창에는 반영되지 않아요.** PowerShell·VS Code를 전부 닫고 새로 열면 대부분 해결돼요.
- 그래도 안 되면 `echo $env:NVM_HOME`(PowerShell)으로 값이 있는지 확인하세요. 비어 있으면 설치가 덜 된 거라 nvm을 지우고 다시 설치해요.

**PowerShell에서 `npm -v` 하면 `npm.ps1 파일을 로드할 수 없습니다 ... 스크립트를 실행할 수 없으므로` 오류**
- Windows PowerShell은 기본으로 **스크립트(.ps1) 실행을 막아 둬요.** npm이 `npm.ps1` 스크립트로 실행돼서 걸리는 거예요.
- 내 계정에서만 "내 PC에서 만든 스크립트와 서명된 스크립트는 허용"으로 바꿔요:
  ```powershell
  Set-ExecutionPolicy -Scope CurrentUser RemoteSigned   # 물어보면 Y
  Get-ExecutionPolicy -List                             # CurrentUser가 RemoteSigned면 OK
  ```
- **Git Bash(VS Code 터미널)에서는 이 문제가 없어요.** 앞으로 npm은 VS Code 터미널(Git Bash)에서 치면 돼요.

## 체크포인트
- [ ] `node -v` → v26.x, `java -version` → 21.x
- [ ] VS Code에서 저장하면 Prettier가 따옴표를 바꿔 준다
- [ ] VS Code `Java: Configure Java Runtime` 화면에 JDK 21이 보인다
- [ ] Bruno 요청 파일이 GitHub에 올라가 있다

## 사용 버전과 링크 (2026-12-17 확인)
- Node.js v26.15.0 LTS (nodejs.org/dist 기준), nvm-windows 최신, Temurin JDK 21, VS Code 최신, Bruno 최신
- Node 릴리스 일정: https://nodejs.org/ko/about/previous-releases
- nvm-windows: https://github.com/coreybutler/nvm-windows
- winget: https://learn.microsoft.com/ko-kr/windows/package-manager/winget/
- Temurin: https://adoptium.net/
- Oracle JDK 21 무료 라이선스 종료 안내(Oracle 블로그): https://blogs.oracle.com/java/post/jdk-21-approaches-end-of-permissive-license
- Oracle Java 라이선스 FAQ: https://www.oracle.com/java/technologies/javase/jdk-faqs.html
- VS Code에서 Java: https://code.visualstudio.com/docs/java/java-tutorial
- VS Code에서 Spring Boot: https://code.visualstudio.com/docs/java/java-spring-boot
- VS Code 문서: https://code.visualstudio.com/docs
- ESLint 확장: https://marketplace.visualstudio.com/items?itemName=dbaeumer.vscode-eslint
- Prettier: https://prettier.io/docs/
- Bruno 문서: https://docs.usebruno.com/

## 학습 기록 틀
- **저장 파일**: `docs/study-log/1-setup.md` (1단계 모듈 4개 기록을 이 파일 하나에 순서대로 이어서 써요)
- **파일 안 제목**: `### ② 개발 도구` (아래 틀 첫 줄 그대로)
- 파일을 처음 만들 때는 맨 위에 `# 1단계 개발 환경 세팅 학습 기록` 한 줄을 넣어요.
- 커밋 메시지 예: `docs: 1단계 ② 학습 기록`
```markdown
### ② 개발 도구
- 설치한 버전: node / java / VS Code
- nvm을 쓰는 이유 (내 말로):
- Temurin과 Oracle JDK 차이 (내 말로):
- ESLint와 Prettier 차이:
- 막혔던 점과 해결:
```
