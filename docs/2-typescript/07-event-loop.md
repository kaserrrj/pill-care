# 모듈 ⑦ 이벤트 루프와 Promise

## 목표
- 콜 스택, 태스크 큐, 마이크로태스크 큐로 **실행 순서를 예측**할 수 있다
- Promise가 무엇인지, `then`/`catch`/`finally` 체인이 어떻게 흐르는지 안다
- Promise를 직접 만들어 "나중에 오는 값"을 다룰 수 있다

## 건너뛰기 체크
1. `setTimeout(f, 0)`과 `Promise.resolve().then(g)` 중 무엇이 먼저 실행될까?
2. 300ms 타이머를 걸었는데 800ms 뒤에 실행되는 경우는 언제일까?

## 원리: 스레드 하나가 일을 꺼내 처리하는 구조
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
  EL(("이벤트 루프"))
  EL -->|"① 콜 스택이 비면<br/>마이크로태스크를 전부 실행"| MQ
  EL -->|"② 그다음 태스크 1개"| TQ
  MQ --> CS
  TQ --> CS
```
한 바퀴의 규칙만 기억하면 돼요.
1. 지금 실행 중인 **동기 코드를 끝까지** 실행해요(콜 스택이 빌 때까지).
2. **마이크로태스크 큐를 완전히 비워요**(Promise의 then, await 다음 줄).
3. **태스크 큐에서 하나** 꺼내 실행하고, 다시 2번으로.

그래서:
- `setTimeout(f, 0)`은 "0ms 뒤 실행"이 아니라 "**최소** 0ms 뒤 태스크 큐에 넣기"예요. 앞의 동기 코드와 마이크로태스크가 다 끝나야 차례가 와요.
- 동기 코드가 오래 돌면(무거운 반복문) 그동안 **아무것도** 못 해요. 화면이 멈추고 타이머도 밀려요.

Java와 비교하면: Spring MVC는 요청마다 스레드를 주고 I/O에서 그 스레드가 기다려요(블로킹). JS는 스레드가 하나라 기다리지 않고 "끝나면 불러 줘"라고 맡겨 둬요. 실무에서 써 본 **WebFlux(Netty)의 이벤트 루프와 같은 아이디어**예요. WebFlux에서 이벤트 루프 스레드를 블로킹하면 안 되는 것처럼, JS에서도 콜 스택을 오래 붙잡으면 안 돼요.

> 참고: Node의 이벤트 루프는 내부적으로 타이머·I/O 등 단계(phase)가 더 나뉘어 있어요. 이 단계에선 위 3줄 규칙으로 충분하고, 더 궁금하면 아래 링크의 Node 공식 문서를 보세요.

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
