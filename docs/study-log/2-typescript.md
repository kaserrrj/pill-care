### ① TS 시작과 실행 환경

- 한 것: TS 개념, 타입 표기 문법, 자주 쓰는 타입 학습. playground/ts 연습장 세팅(typescript 7, tsconfig), tsc로 타입 검사·JS 변환 실습
- 새로 안 것 (1~3줄): 타입스크립트 개념 학습,문법학습,기본 데이터타입은 java와 흡사하나 숫자는 number로만 씀 ,tsc는 타입스크립트컴파일러
- "타입은 컴파일 때만 존재한다"를 내 말로: 타입스크립트의 타입은 컴파일때만 존재하며 js파일로 변환시 타입은 없어진다 즉 컴파일환경이랑 실제 실행환경이랑 소스 다름 그리고 타입에 오류가있어도 node로실행은 가능
- 막혔던 점과 해결:
  - `npm tsc -v`가 npm 버전을 보여 줌 → 설치된 도구 실행은 `npx tsc -v`
  - 저장소 루트에서 npm install 함 → 루트에 생긴 파일 지우고 playground/ts에서 재설치
  - `npm run check` → Missing script → package.json을 src/에 만들어서 생긴 문제. playground/ts/package.json에 scripts 추가
