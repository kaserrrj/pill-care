# 모듈 ⑦ 이벤트 루프와 Promise

## 목표
- 콜 스택, 태스크 큐, 마이크로태스크 큐로 **실행 순서를 예측**할 수 있다
- Promise가 무엇인지, `then`/`catch`/`finally` 체인이 어떻게 흐르는지 안다
- Promise를 직접 만들어 "나중에 오는 값"을 다룰 수 있다

## 건너뛰기 체크
1. `setTimeout(f, 0)`과 `Promise.resolve().then(g)` 중 무엇이 먼저 실행될까?
2. 300ms 타이머를 걸었는데 800ms 뒤에 실행되는 경우는 언제일까?

## 원리: 스레드 하나가 일을 꺼내 처리하는 구조

### 식당으로 비유하면
직원(스레드)이 **한 명**뿐인 식당이에요.
| 식당 | JS | 예 |
|---|---|---|
| 직원이 지금 하고 있는 일 | **콜 스택**(지금 실행 중인 코드) | `console.log`, 계산, 함수 호출 |
| 주방에 맡긴 요리 | **기다리는 일은 바깥에 맡김** (Node·브라우저) | 타이머, 서버 요청, 파일 읽기 |
| "지금 하던 손님 마무리 메모" | **마이크로태스크 큐** (급한 메모함) | `Promise.then`, `await` 다음 줄 |
| 다 된 요리 벨 / 새 손님 | **태스크 큐** (일반 대기줄) | `setTimeout` 콜백, 응답 도착 콜백 |

직원은 **하던 일을 끝까지** 하고 → **급한 메모함을 전부** 처리하고 → **대기줄에서 한 건** 꺼내요. 요리를 기다리며 서 있지 않으니 혼자서도 손님을 많이 받아요. 대신 직원이 한 손님에게 30분을 붙잡혀 있으면(무거운 동기 코드) 그동안 **식당 전체가 멈춰요**.

### 한 바퀴의 규칙 (이것만 외우면 돼요)
```mermaid
flowchart TD
  A["① 지금 하던 코드(동기)를<br/>끝까지 실행"] --> B["② 마이크로태스크 큐를<br/>빌 때까지 전부 실행<br/>(then, await 다음 줄)"]
  B --> C{"태스크 큐에<br/>대기 중인 게 있나?"}
  C -->|"있음"| D["③ 태스크 하나만 꺼내 실행<br/>(setTimeout 콜백 등)"]
  D --> B
  C -->|"없음"| E["새 일이 올 때까지 대기<br/>(타이머·응답 도착)"]
  E --> C
```
1. 지금 실행 중인 **동기 코드를 끝까지** 실행해요(콜 스택이 빌 때까지).
2. **마이크로태스크 큐를 완전히 비워요**(Promise의 then, await 다음 줄).
3. **태스크 큐에서 하나** 꺼내 실행하고, 다시 2번으로.

### 아래 따라치기 퀴즈(1번)를 한 줄씩 따라가 보기
```ts
console.log('1');                          // A
setTimeout(() => console.log('5'), 0);     // B
Promise.resolve().then(() => console.log('3')); // C
queueMicrotask(() => console.log('4'));    // D
console.log('2');                          // E
```
| 단계 | 하는 일 | 마이크로태스크 큐 | 태스크 큐 | 출력 |
|---|---|---|---|---|
| ① 동기 | A 실행 | | | `1` |
| ① 동기 | B: 타이머를 바깥에 맡김 → 0ms 뒤 콜백이 태스크 큐로 | | `5번` | |
| ① 동기 | C: then 콜백을 마이크로 큐에 넣음 | `3번` | `5번` | |
| ① 동기 | D: 마이크로 큐에 넣음 | `3번`, `4번` | `5번` | |
| ① 동기 | E 실행. 동기 코드 끝 | `3번`, `4번` | `5번` | `2` |
| ② 마이크로 | 마이크로 큐를 전부 비움 | (비었음) | `5번` | `3`, `4` |
| ③ 태스크 | 태스크 하나 꺼냄 | | (비었음) | `5` |

`setTimeout(..., 0)`이 코드상 두 번째 줄인데도 **마지막**에 나오는 이유가 이 표예요. 0ms여도 "태스크 큐"에 들어가서, 동기 코드와 마이크로태스크가 다 끝난 뒤에야 차례가 와요.

<details><summary>전체 구조 그림 (참고)</summary>

```mermaid
flowchart TB
  subgraph Engine["JS 엔진 (스레드 1개)"]
    CS["콜 스택<br/>지금 실행 중인 코드"]
  end
  subgraph Host["Node / 브라우저가 대신 기다려 줌"]
    API["타이머, 네트워크, 파일 I/O"]
  end
  MQ["마이크로태스크 큐<br/>Promise.then, queueMicrotask, await 이후"]
  TQ["태스크 큐 (매크로태스크)<br/>setTimeout, I/O 완료 콜백"]
  CS -->|"setTimeout(f, ms) 등록"| API
  API -->|"시간·응답이 오면"| TQ
  CS -->|"Promise 완료 시 then 등록"| MQ
  MQ -->|"② 전부"| CS
  TQ -->|"③ 하나씩"| CS
```
</details>

그래서:
- `setTimeout(f, 0)`은 "0ms 뒤 실행"이 아니라 "**최소** 0ms 뒤 태스크 큐에 넣기"예요. 앞의 동기 코드와 마이크로태스크가 다 끝나야 차례가 와요.
- 동기 코드가 오래 돌면(무거운 반복문) 그동안 **아무것도** 못 해요. 화면이 멈추고 타이머도 밀려요.

Java와 비교하면: Spring MVC는 요청마다 스레드를 주고 I/O에서 그 스레드가 기다려요(블로킹). JS는 스레드가 하나라 기다리지 않고 "끝나면 불러 줘"라고 맡겨 둬요. 실무에서 써 본 **WebFlux(Netty)의 이벤트 루프와 같은 아이디어**예요. WebFlux에서 이벤트 루프 스레드를 블로킹하면 안 되는 것처럼, JS에서도 콜 스택을 오래 붙잡으면 안 돼요.

> 참고: Node의 이벤트 루프는 내부적으로 타이머·I/O 등 단계(phase)가 더 나뉘어 있어요. 이 단계에선 위 3줄 규칙으로 충분하고, 더 궁금하면 아래 링크의 Node 공식 문서를 보세요.

### 원리 2: 그럼 기다리는 일은 누가 하나 (엔진과 런타임)
"스레드가 하나"인 건 **JS 코드를 실행하는 엔진(V8)** 이야기예요. 기다리는 일은 엔진 바깥의 **런타임**이 맡아요.
```mermaid
flowchart TB
  subgraph Runtime["Node 런타임"]
    subgraph V8["V8 엔진 (JS 실행, 스레드 1개)"]
      CS["콜 스택"]
    end
    LU["libuv (Node의 비동기 담당)<br/>이벤트 루프 + 큐"]
    TP["스레드 풀 (기본 4개)<br/>파일 읽기, 암호화, DNS"]
  end
  OS["운영체제<br/>네트워크 소켓 대기 (epoll, IOCP)"]
  CS -->|"fs.readFile, fetch 요청"| LU
  LU -->|"파일 I/O"| TP
  LU -->|"네트워크"| OS
  TP -->|"끝나면 콜백을 큐에"| LU
  OS -->|"응답 오면 큐에"| LU
  LU -->|"콜 스택이 비면 꺼내서 실행"| CS
```
- **JS 코드는 한 줄씩 한 스레드에서** 실행되지만, 파일·네트워크 대기는 OS와 libuv 스레드 풀이 **병렬로** 처리해요. 결과만 큐를 통해 JS 스레드로 돌아와요.
- 브라우저도 구조는 같아요. V8(크롬) 엔진에 libuv 대신 브라우저의 Web API(타이머, fetch, DOM 이벤트)가 붙어요.
- 왜 JS를 한 스레드로 만들었나: JS는 원래 브라우저에서 화면(DOM)을 조작하는 언어였어요. 스레드 여러 개가 동시에 같은 버튼을 고치면 충돌하니까, **화면을 만지는 코드는 한 줄로 세운** 거예요. 대신 기다리는 일은 맡겨 두는 구조가 됐어요.

### 원리 3: 끝까지 실행(run-to-completion)
콜 스택에 올라간 함수는 **중간에 다른 콜백이 끼어들지 않고 끝까지** 실행돼요. 타이머가 시간이 됐어도 지금 함수가 끝날 때까지 기다려요(따라치기 9번이 그 예).
- 좋은 점: 변수 두 줄을 읽고 쓰는 사이에 다른 코드가 값을 바꾸는 일이 없어요. Java처럼 `synchronized`나 락이 필요 없어요.
- 대가: 한 콜백이 오래 걸리면 **전부 멈춰요**. 무거운 계산(큰 배열 정렬, 이미지 처리)은 잘게 나누거나 Worker로 따로 돌려요(React·RN에서 화면이 버벅이는 흔한 원인).
- `await`는 예외예요. 함수가 거기서 **스스로 빠져나가는** 거라서 그 틈에 다른 콜백이 실행될 수 있어요(모듈 ⑧).

### 마이크로태스크가 끝없이 생기면
"마이크로태스크 큐를 **완전히** 비운 뒤 태스크 하나"라는 규칙 때문에, then 안에서 계속 새 then을 만들면 큐가 영영 안 비어서 **setTimeout이 영원히 실행되지 않아요**(굶주림, starvation). 반복 작업은 Promise로 무한히 잇지 말고 `setTimeout`으로 끊어서 다른 일이 끼어들 틈을 줘요.

## 해설: Promise
**Promise = 나중에 값(또는 에러)이 들어올 상자.** 상태는 셋 중 하나예요.
```mermaid
stateDiagram-v2
  [*] --> pending: new Promise
  pending --> fulfilled: resolve(값)
  pending --> rejected: reject(에러)
  fulfilled --> [*]: then(값 => ...)
  rejected --> [*]: catch(에러 => ...)
```
- 한 번 fulfilled/rejected가 되면 바뀌지 않아요.
- `then`의 콜백은 **항상 마이크로태스크로** 실행돼요. 이미 끝난 Promise라도 바로 실행되지 않고 현재 동기 코드가 끝난 뒤예요.
- `then`에서 `return`한 값은 다음 `then`으로, `throw`하면 가장 가까운 `catch`로 가요.
- 타입으로는 `Promise<string[]>`처럼 "들어올 값의 타입"을 적어요(모듈 ⑤의 제네릭). Java의 `CompletableFuture<T>`와 같은 자리예요.

### 처리 안 한 실패(unhandled rejection)
reject 됐는데 어디에서도 `catch`하지 않으면 Node는 **프로세스를 에러로 종료**해요(브라우저는 콘솔에 빨간 에러). Promise를 만들면 끝에 반드시 `catch`(또는 모듈 ⑧의 `try/catch`)가 있어야 해요.

## 따라치기 `src/07-event-loop.ts`
**실행 전에** 1번 퀴즈 부분의 출력 순서를 종이에 먼저 적어 보세요.
```ts
// ── 1. 실행 순서 퀴즈: 실행 전에 출력 순서를 먼저 적어 보세요 ──
console.log('1. 동기: 시작');

setTimeout(() => console.log('5. 매크로태스크: setTimeout 0ms'), 0);

Promise.resolve().then(() => console.log('3. 마이크로태스크: then'));

queueMicrotask(() => console.log('4. 마이크로태스크: queueMicrotask'));

console.log('2. 동기: 끝');

// ── 2. Promise 직접 만들기: "나중에 값이 오는 상자" ──
// 서버에서 약 목록을 받아오는 척하는 함수 (ms 뒤에 성공)
function fakeFetchMeds(ms: number): Promise<string[]> {
  return new Promise((resolve) => {
    setTimeout(() => resolve(['타이레놀', '오메가3']), ms);
  });
}

// 실패하는 Promise
function fakeFail(ms: number): Promise<never> {
  return new Promise((_, reject) => {
    setTimeout(() => reject(new Error('네트워크 오류')), ms);
  });
}

// ── 3. then / catch / finally 체인 ──
fakeFetchMeds(100)
  .then((meds) => meds.length) // then에서 return한 값이 다음 then으로
  .then((count) => console.log(`6. 약 ${count}개 받음`))
  .catch((e: unknown) => console.log('실패:', e))
  .finally(() => console.log('7. 로딩 끝 (성공이든 실패든)'));

fakeFail(200).catch((e: unknown) => {
  // catch로 받는 값은 unknown: Error인지 확인하고 써요
  console.log('8. 잡은 에러:', e instanceof Error ? e.message : e);
});

// ── 4. 동기 코드가 오래 걸리면 타이머도 밀려요 ──
const start = Date.now();
setTimeout(() => console.log(`9. 300ms 타이머가 실제로는 ${Date.now() - start}ms 뒤 실행`), 300);
setTimeout(() => {
  const until = Date.now() + 500;
  while (Date.now() < until) {} // 0.5초 동안 콜 스택을 막음
}, 250);
```
```bash
node src/07-event-loop.ts
npm run check
```
실행 결과 (9번의 ms는 PC마다 조금씩 달라요):
```
1. 동기: 시작
2. 동기: 끝
3. 마이크로태스크: then
4. 마이크로태스크: queueMicrotask
5. 매크로태스크: setTimeout 0ms
6. 약 2개 받음
7. 로딩 끝 (성공이든 실패든)
8. 잡은 에러: 네트워크 오류
9. 300ms 타이머가 실제로는 751ms 뒤 실행
```
9번이 300ms가 아니라 ~750ms인 이유: 250ms에 실행된 타이머가 콜 스택을 0.5초 막았기 때문이에요(250 + 500). 위 그림의 "콜 스택이 비어야 다음 태스크"를 그대로 보여 줘요.

### Promise 더 깊이 (선택 실습 `src/07-deeper.ts`)
```ts
// ── 1. new Promise의 실행 함수(executor)는 "바로" 실행돼요 ──
console.log('1-a. 시작');
const p = new Promise<string>((resolve) => {
  console.log('1-b. executor 안: 동기로 바로 실행'); // 나중이 아니라 지금!
  resolve('값');
});
p.then((v) => console.log('1-d. then:', v)); // then 콜백만 마이크로태스크
console.log('1-c. new Promise 다음 줄');

// ── 2. then은 "새 Promise"를 돌려줘요: 체인의 각 칸은 다른 Promise ──
const p1 = Promise.resolve(1);
const p2 = p1.then((n) => n + 1);
console.log('2. p1 === p2 ?', p1 === p2); // false

// ── 3. 에러는 다음 catch까지 then을 건너뛰어요 (Java의 예외 전파와 같은 모양) ──
Promise.resolve('약 목록')
  .then(() => {
    throw new Error('파싱 실패');
  })
  .then(() => console.log('3. 여기는 건너뜀'))
  .catch((e: unknown) => {
    console.log('3. catch:', e instanceof Error ? e.message : e);
    return '기본 목록'; // catch에서 값을 돌려주면 체인이 "정상"으로 복구
  })
  .then((v) => console.log('3. 복구 후 then:', v));

// ── 4. then 안에서 Promise를 return 하면 "풀어서" 다음으로 넘겨요 ──
Promise.resolve(1)
  .then((n) => new Promise<number>((r) => setTimeout(() => r(n * 10), 50)))
  .then((v) => console.log('4. 풀린 값:', v)); // Promise<number>가 아니라 10
```
```bash
node src/07-deeper.ts
```
```
1-a. 시작
1-b. executor 안: 동기로 바로 실행
1-c. new Promise 다음 줄
2. p1 === p2 ? false
1-d. then: 값
3. catch: 파싱 실패
3. 복구 후 then: 기본 목록
4. 풀린 값: 10
```
| 번호 | 알 수 있는 것 |
|---|---|
| 1 | `new Promise(실행함수)`의 실행 함수는 **즉시 동기로** 실행돼요. 비동기가 되는 건 `then` 콜백뿐이에요 |
| 2 | `then`은 매번 **새 Promise**를 만들어요. 그래서 `.then().then()` 체인이 가능해요 |
| 3 | throw 하면 다음 `catch`까지 then을 **건너뛰어요**. catch에서 값을 return 하면 체인이 정상으로 돌아와요(Java의 try/catch 후 계속 진행과 같은 모양) |
| 4 | then에서 Promise를 return 하면 **풀어서(기다려서)** 그 값을 다음으로 넘겨요. `Promise<Promise<T>>`는 생기지 않아요 |

출력 순서도 규칙대로예요. 동기(1-a, 1-b, 1-c, 2)가 먼저 다 나오고, 그다음 마이크로태스크(1-d, 3), 50ms 타이머가 끝난 뒤 4가 나와요.

### Node에만 있는 것 (선택 실습 `src/07-node-order.ts`)
```ts
// ── 5. Node 전용 순서: process.nextTick > Promise > setTimeout / setImmediate ──
setTimeout(() => console.log('5-d. setTimeout 0'), 0);
setImmediate(() => console.log('5-e. setImmediate'));
Promise.resolve().then(() => console.log('5-c. Promise.then'));
process.nextTick(() => console.log('5-b. process.nextTick'));
console.log('5-a. 동기');
```
```
5-a. 동기
5-b. process.nextTick
5-c. Promise.then
5-d. setTimeout 0
5-e. setImmediate
```
- `process.nextTick`: Node 전용. Promise 마이크로태스크보다도 **먼저** 실행되는 큐예요. 라이브러리 내부에서 주로 쓰고 직접 쓸 일은 드물어요.
- `setImmediate`: Node 전용. 이벤트 루프의 "check" 단계에서 실행돼요.
- **5-d와 5-e의 순서는 보장되지 않아요.** 메인 파일에서 바로 걸면 그때그때 바뀔 수 있다고 Node 공식 문서에 적혀 있어요(작성 중에도 실제로 한 번 바뀌었어요). 순서가 중요하면 둘을 섞어 쓰지 말아요.
- 브라우저와 React Native에서는 이 둘을 쓰지 않으니, **공통 규칙(동기 → 마이크로태스크 → 태스크)** 만 확실히 기억하면 돼요.

## 직접 해보기
- 아래 코드의 출력 순서를 **먼저 예측**하고 실행해서 맞춰 보세요. 틀렸다면 그림의 1→2→3 규칙으로 설명해 봐요.
  ```ts
  setTimeout(() => console.log('A'), 0);
  Promise.resolve()
    .then(() => console.log('B'))
    .then(() => console.log('C'));
  setTimeout(() => Promise.resolve().then(() => console.log('D')), 0);
  console.log('E');
  ```
- `function remindAfter(ms: number, medName: string): Promise<string>`: ms 뒤에 `"${medName} 드실 시간이에요"`로 resolve 되는 Promise를 만들고 `then`으로 출력해요(8단계 앱의 재알림 자리).

## 자주 막히는 곳
- **`catch(e)`의 `e`에서 `.message`를 못 씀**: catch로 오는 값은 `unknown`이에요(JS는 무엇이든 throw 할 수 있어서). `e instanceof Error`로 좁혀서 써요.
- **`new Promise`에서 resolve를 안 부름**: 영원히 pending이라 then이 실행되지 않아요. 에러도 안 나서 찾기 어려워요.
- **`setTimeout(f, 0)`이 바로 실행될 거라 생각함**: 동기 코드와 마이크로태스크가 다 끝난 뒤예요.

## 체크포인트
- [ ] 1번 퀴즈와 직접 해보기 퀴즈의 순서를 **실행 전에** 맞혔다(틀렸으면 이유를 설명할 수 있다)
- [ ] 이벤트 루프 그림을 보지 않고 그려서 학습 기록에 넣었다(손그림 사진이나 mermaid 둘 다 OK)
- [ ] 커밋: `feat(playground): 이벤트 루프와 Promise 연습`

## 링크 (2026-12-17 확인)
- MDN JavaScript 실행 모델(이벤트 루프): https://developer.mozilla.org/docs/Web/JavaScript/EventLoop
- MDN 마이크로태스크 심화: https://developer.mozilla.org/docs/Web/API/HTML_DOM_API/Microtask_guide/In_depth
- MDN Promise 사용하기: https://developer.mozilla.org/ko/docs/Web/JavaScript/Guide/Using_promises
- Node 이벤트 루프 공식 설명(단계별): https://nodejs.org/en/learn/asynchronous-work/event-loop-timers-and-nexttick
- 한국어 해설(javascript.info): https://ko.javascript.info/event-loop
- 🎥 영상(JSConf 공식 채널, 영어, 자막 있음): Philip Roberts, "What the heck is the event loop anyway?" https://www.youtube.com/watch?v=8aGhZQkoFbQ (입문, 그림으로 설명)
- 🎥 영상(JSConf 공식 채널, 영어): Jake Archibald, "In The Loop" https://www.youtube.com/watch?v=cCOL7MC4Pl0 (마이크로태스크·렌더링까지 심화, 선택)

## 학습 기록 틀
- **저장 파일**: `docs/study-log/2-typescript.md`
- **파일 안 제목**: `### ⑦ 이벤트 루프와 Promise`
- 커밋 메시지 예: `docs: 2단계 ⑦ 학습 기록`
```markdown
### ⑦ 이벤트 루프와 Promise
- 이벤트 루프 그림 (직접 그린 것):
- 한 바퀴 규칙을 내 말로:
- 퀴즈에서 틀린 것과 이유:
- 막혔던 점과 해결:
```
