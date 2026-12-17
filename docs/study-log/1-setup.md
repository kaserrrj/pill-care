### ① Git과 GitHub

- 한 것: git,git gui,레파지토리 생성,git설정파일 추가 ,ssh키 인증
- 새로 안 것 (1~3줄): .gitattributes 역활을 배움 흔히 윈도우 맥 의 줄끝이 다르기때문에 커밋시 변경이 없어도 변경이 뜨는경우가 있는데 그걸 방지하는 파일
- 막혔던 점과 해결: 없음
- 공개 저장소에서 비밀값을 막는 방법을 내 말로: .env파일로만 비번 관리, git에 key올리지 않기,gitignore가 .env를 안올려서 키 push를 막는역활을함

### ② 개발 도구

- 설치한 버전: node / java / VS Code
- nvm을 쓰는 이유 (내 말로): 프로젝트 별로 노드버전이 달라서 변경쉽게하려고
- Temurin과 Oracle JDK 차이 (내 말로): 오라클은 무료 라이센스 끝나서 업데이트하려면 유료 Temurin은 무료
- ESLint와 Prettier 차이: ESLint는 오류찾기 Prettier는 들여쓰기
- 막혔던 점과 해결: - nvm 명령 인식 안 됨 → 설치 전에 연 터미널이라 PATH가 안 바뀜. 터미널·VS Code 재시작
  - PowerShell에서 npm 실행 막힘 → 실행 정책. Set-ExecutionPolicy -Scope CurrentUser RemoteSigned
  - code 명령 못 찾음 → VS Code 재시작으로 해결
