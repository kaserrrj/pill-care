### ① TS 시작과 실행 환경

- 한 것: TS 개념, 타입 표기 문법, 자주 쓰는 타입 학습. playground/ts 연습장 세팅(typescript 7, tsconfig), tsc로 타입 검사·JS 변환 실습
- 새로 안 것 (1~3줄): 타입스크립트 개념 학습,문법학습,기본 데이터타입은 java와 흡사하나 숫자는 number로만 씀 ,tsc는 타입스크립트컴파일러
- "타입은 컴파일 때만 존재한다"를 내 말로: 타입스크립트의 타입은 컴파일때만 존재하며 js파일로 변환시 타입은 없어진다 즉 컴파일환경이랑 실제 실행환경이랑 소스 다름 그리고 타입에 오류가있어도 node로실행은 가능
- 막혔던 점과 해결:
  - `npm tsc -v`가 npm 버전을 보여 줌 → 설치된 도구 실행은 `npx tsc -v`
  - 저장소 루트에서 npm install 함 → 루트에 생긴 파일 지우고 playground/ts에서 재설치
  - `npm run check` → Missing script → package.json을 src/에 만들어서 생긴 문제. playground/ts/package.json에 scripts 추가

### ② 기본 타입과 타입 추론

- 타입을 직접 적는 곳 / 추론에 맡기는 곳 (내 말로): 함수의 파라메터나 외부에서받는 값은 타입을 직접 적고 변수나 그런 직접 지정하는값은 추론에 맡겨도됨
- any와 unknown 차이: any는 검사를 안하겠다 unknown은 어떤타입이던 받을수있지만 검사로 타입을 줄여나가야함
- 막혔던 점과 해결: 배열을 for in으로 돌려서 값 대신 인덱스('0','1')가 나옴 → 값은 for of

### ③ 객체 타입과 구조적 타이핑

- 구조적 타이핑을 Java와 비교해 내 말로: java는 선언위주 implement하지않으면 사용불가 타입스크립트는 implement안해도 interface에 같은 변수명과 같은 타입이면 통과
- interface와 type을 어떻게 나눠 쓰는지 (내 말로): interface는 보통 객체모양 type는 그외 다양하게
- 막혔던 점과 해결:
  - interface를 console.log로 찍으려 함 → 타입은 실행 시 지워져서 불가. 값을 찍거나 VS Code에서 마우스를 올려 확인
  - 날짜를 Date로 둘지 고민 → JSON은 문자열만 오가서 날짜는 'YYYY-MM-DD', 시각은 시간대 붙은 ISO 8601 문자열로 통일
  - 인덱스 시그니처로 없는 키를 읽으면 undefined인데 에러가 안 남 → ?? 로 기본값

### ④ 유니온과 타입 좁히기

- 좁히기를 내 말로: 타입이 언노운일때 혹은 후보가 여러개일때 에러가 나지않게 if로 타입들을 걸러서 리턴시키는 역활
- enum 대신 리터럴 유니온을 쓰는 이유: 이넘은 설정상 쓸수없을때가 있고(컴파일시 안사라지고 js객체로 만들어져서) 리터럴 유니온은 변환이필요없어서쓴다
- if (count)로 좁힐 때 조심할 점: true false구조라 0은 false로 들어가서 제대로 체크가 안될수있음
- 막혔던 점과 해결: for in 과 for of 차이는 배열의 순서냐 배열의 값을 순회하냐 차이

### ⑤ 제네릭

- 제네릭을 쓰는 이유 (내 말로): 한 함수로 여러개의 타입을 돌려쓰기위해
- Java 제네릭과 같은 점 / 다른 점: 모르겠음
- 막혔던 점과 해결: 같은 점은 <T> 문법과 실행 때 T가 사라지는 것. 다른 점은 TS는 T를 거의 다 추론해서 적을 일이 적고, keyof로 객체의 키 이름까지 타입으로 검사할 수 있다(Java는 필드명 문자열 오타를 못 잡음)

### ⑥ 유틸리티 타입과 모듈, shared/

- 타입을 파생시키는 이유 (내 말로): 원본을 고치면 파생타입한 타입도 자동으로 바뀌어서
- import type을 쓰는 이유: 타입은 실행될 때 사라지므로, import type으로 표시해서 실행 코드에서 그 줄이 확실히 지워지게 한다.
- 판별 유니온으로 "TAKEN이면 takenAt 필수"를 표현한 방법: status 값에 따라 모양을 둘로 나눠 |로 합쳤다
  export type IntakeRecord =
  | (IntakeBase & { status: 'TAKEN'; takenAt: string }) // 먹었으면 실제 시각 필수
  | (IntakeBase & { status: 'SKIPPED' | 'MISSED' }); // 건너뜀·놓침은 takenAt 없음
- 막혔던 점과 해결:유니온에 Omit을 쓰니 takenAt이 사라졌다. 유니온의 keyof는 공통 키만 남기기 때문이다.

### ⑦ 이벤트 루프와 Promise

- 한 바퀴 규칙을 내 말로: 스레드는 하나라서 1 지금 돌고 있는 동기 코드를 끝까지 실행하고 → 2 마이크로태스크 큐(then, await)를 빌 때까지 전부 비우고 → 3 태스크 큐(setTimeout)에서 한 개만 꺼내 실행한다. 이걸 계속 반복한다
- 퀴즈에서 틀린 것과 이유:
  setTimeout(() => console.log('A'), 0);
  Promise.resolve()
  .then(() => console.log('B'))
  .then(() => console.log('C'));
  setTimeout(() => Promise.resolve().then(() => console.log('D')), 0);
  console.log('E');
  동기코드 돌고 then 돌고 settimeout도는 순서
- 막혔던 점과 해결:

### ⑧ async/await와 에러 처리

- await가 하는 일을 내 말로: Promise가 끝날 때까지 그 함수만 멈추고, 메인 스레드는 그동안 다른 일을 한다. 끝나면 결과를 꺼내서 다음 줄부터 이어서 실행한다.
- 순차 vs Promise.all 결과(ms): 순차 약 600ms, Promise.all 약 300ms. 순차는 앞의 것이 끝나야 다음을 시작하고, Promise.all은 동시에 시작해서 기다리는 시간이 겹치기 때문이다.
- 막혔던 점과 해결:await를 안 붙이면 왜 Promise { <pending> }이 나오는지 헷갈렸다 → async 함수는 결과가 아니라 Promise를 먼저 돌려주기 때문이다. await로 꺼내야 한다.
