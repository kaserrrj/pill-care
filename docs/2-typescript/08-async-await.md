# 모듈 ⑧ async/await와 에러 처리

## 목표
- `async`/`await`로 비동기 코드를 위에서 아래로 읽히게 쓸 수 있다
- 순차 실행과 동시 실행(`Promise.all`)의 차이를 시간으로 확인한다
- `try/catch`로 **예상한 실패와 예상 못 한 실패**를 나눠 처리한다

## 건너뛰기 체크
1. `await a(); await b();`와 `await Promise.all([a(), b()])`의 차이는?
2. `async` 함수 안에서 `throw` 하면 호출한 쪽에서는 어떻게 받을까?

## 원리: await = "여기서 잠깐 빠졌다가, 끝나면 다음 줄부터 이어서"
```mermaid
sequenceDiagram
  participant Main as loadToday()
  participant EL as 이벤트 루프
  participant API as getMedications()
  Main->>API: 호출 (Promise 받음)
  Main-->>EL: await → 함수에서 잠시 빠져나옴<br/>(콜 스택 비움, 다른 일 가능)
  API-->>EL: 300ms 뒤 resolve
  EL->>Main: 마이크로태스크로 다음 줄부터 재개
```
- `async` 함수는 **항상 Promise를 돌려줘요**. `return x`는 `resolve(x)`, `throw e`는 `reject(e)`와 같아요.
- `await`는 스레드를 멈추는 게 아니에요(JS 스레드는 하나뿐, 모듈 ⑦). 함수를 **잠시 빠져나와** 콜 스택을 비우고, Promise가 끝나면 그다음 줄이 마이크로태스크로 이어서 실행돼요.
- 결국 `then` 체인을 읽기 좋게 쓴 문법이에요. 동작 원리는 모듈 ⑦과 같아요.

순차 vs 동시 (각 API 300ms):
```
순차 await       getMedications ████████ → getTodayRecords ████████   ≈ 600ms
Promise.all      getMedications ████████
                 getTodayRecords ████████                             ≈ 300ms
```

### Java에서 스레드를 따로 빼서 돌리는 것과 뭐가 다른가
위 그림만 보면 "getMedications를 다른 스레드에 맡기고 메인은 딴 일 하는 것"과 비슷해 보여요. 결과적으로 **메인이 안 막힌다**는 점은 같아요. 차이는 **기다리는 동안 누가, 몇 명이 붙잡혀 있느냐**예요.
```mermaid
sequenceDiagram
  participant M as Java 메인 스레드
  participant W as 작업 스레드 (새로 만듦)
  participant N as 네트워크
  M->>W: executor.submit(getMedications)
  M->>M: 다른 일 계속
  W->>N: 요청 보냄
  Note over W: 응답 올 때까지 이 스레드는<br/>블로킹 상태로 잠듦 (스레드 1개 점유)
  N-->>W: 300ms 뒤 응답
  W-->>M: future.get()으로 결과 전달
```
```mermaid
sequenceDiagram
  participant J as JS 스레드 (하나뿐)
  participant O as OS / Node (libuv)
  participant N as 네트워크
  J->>O: 요청 맡김 (await)
  J->>J: 다른 콜백 처리 (함수는 잠시 빠져나옴)
  O->>N: 요청 보냄
  Note over O: 잠든 스레드 없음<br/>OS가 "응답 오면 알려 줘"로 등록만 해 둠
  N-->>O: 300ms 뒤 응답
  O-->>J: 큐에 넣음 → 같은 JS 스레드가 await 다음 줄부터 이어서
```
| | Java: 스레드를 따로 뺌 | JS: async/await |
|---|---|---|
| 기다리는 동안 | 작업 스레드가 **잠든 채 자리 차지** | 아무 스레드도 안 잠듦. OS에 등록만 |
| 동시에 1000개 기다리기 | 스레드 1000개(스레드당 메모리 약 1MB 내외, 전환 비용) 또는 스레드 풀 크기만큼만 | 스레드 1개로 충분 (아래 실습 1번: 약 100ms) |
| 이어서 실행되는 곳 | 작업 스레드 (메인과 **동시에** 실행됨) | **같은 JS 스레드** (한 번에 하나씩) |
| 공유 변수 | 동시에 건드릴 수 있어 `synchronized`, 락, `ConcurrentHashMap` 필요 | 동시에 실행될 일이 없어 락 불필요 (모듈 ⑦ run-to-completion) |
| CPU 계산 여러 개 | 코어 여러 개로 **진짜 병렬** → 빨라짐 | 한 스레드가 차례로 → **안 빨라짐** (아래 실습 2번) |
| 비슷한 것 | | WebFlux(Netty) 이벤트 루프, **Java 21 가상 스레드** |

- 한 줄로: **Java 스레드는 "기다리는 사람을 한 명 더 고용"하는 것**, **JS async는 "기다리지 않고 벨이 울리면 다시 오는 것"** 이에요(모듈 ⑦ 식당 비유).
- 그래서 JS는 **I/O가 많은 일(API 호출, DB 조회 대기)** 에 강하고, **계산이 많은 일**은 약해요. 계산을 정말 병렬로 돌리려면 Node의 `worker_threads`(진짜 스레드)를 따로 써요. 이 과정에서는 쓸 일이 없어요.
- JDK 21의 **가상 스레드**는 Java가 같은 문제를 다른 방식으로 푼 거예요. 코드는 블로킹처럼 쓰지만, 기다리는 동안 JVM이 진짜 스레드를 놓아줘요. "기다릴 때 OS 스레드를 붙잡지 않는다"는 목표가 async/await와 같아요.

확인해 보기 `src/08-vs-thread.ts` (선택):
```ts
// 스레드 없이 "기다리기" 1000개를 동시에: 기다리는 시간만 겹쳐요
const sleep = (ms: number) => new Promise<void>((resolve) => setTimeout(resolve, ms));

let t = Date.now();
await Promise.all(Array.from({ length: 1000 }, () => sleep(100))); // 100ms 대기 1000개
console.log(`1. 대기 1000개: ${Date.now() - t}ms`); // 약 100ms (스레드 1000개가 아님!)

// 반면 CPU 계산은 겹쳐지지 않아요: 한 스레드가 차례로 계산
function heavy(): number {
  let sum = 0;
  for (let i = 0; i < 30_000_000; i++) sum += i;
  return sum;
}
t = Date.now();
heavy();
const one = Date.now() - t;

t = Date.now();
await Promise.all([1, 2, 3].map(async () => heavy())); // async로 감싸도 계산은 한 스레드에서 순서대로
console.log(`2. 계산 1개 ${one}ms, 계산 3개(Promise.all) ${Date.now() - t}ms`); // 약 3배
```
```bash
node src/08-vs-thread.ts
```
```
1. 대기 1000개: 105ms
2. 계산 1개 73ms, 계산 3개(Promise.all) 208ms
```
(ms는 PC마다 달라요.) 1번은 1000개를 기다려도 **100ms 한 번**이에요. 2번은 async로 감싸도 계산 3개가 **약 3배** 걸려요. "async = 다른 스레드에서 돈다"가 아니라는 증거예요.

### 원리 2: async/await는 then 체인을 다시 쓴 것
같은 일을 하는 두 함수예요. 아래 실습 `08-deeper.ts`의 1·2번이에요.
```ts
async function load() {            //   function loadThen() {
  console.log('시작');             //     console.log('시작');
  await sleep(10);                 //     return sleep(10).then(() => {
  console.log('재개');             //       console.log('재개');
  return '완료';                   //       return '완료';
}                                  //     });
                                   //   }
```
- `await` 아래 줄들이 통째로 `.then(() => { ... })` 안으로 들어간 모양이에요. 그래서 원리는 모듈 ⑦과 같아요.
- **첫 `await` 전까지는 동기**로 실행돼요. `load()`를 부르면 '시작'은 바로 찍히고, `await`를 만나는 순간 Promise를 돌려주며 호출한 쪽으로 돌아가요.
- 호출하는 쪽에서 `await`를 안 붙이면 결과가 아니라 **Promise 객체**를 받고 바로 다음 줄로 가요. "왜 값이 `Promise { <pending> }`이지?"의 원인이에요.

### 원리 3: 에러가 흐르는 길
```mermaid
flowchart LR
  A["getMedication() 안에서<br/>throw new ApiError(404)"] -->|"async라서"| B["반환한 Promise가<br/>rejected 상태"]
  B -->|"await가 풀면서"| C["호출한 줄에서<br/>다시 throw"]
  C --> D{"try/catch 안인가?"}
  D -->|"예"| E["catch (e: unknown)"]
  D -->|"아니오"| F["이 async 함수의 Promise도 rejected<br/>→ 그 호출자로 전파"]
  F -->|"끝까지 아무도 안 잡으면"| G["unhandled rejection<br/>Node 프로세스 종료 (모듈 ⑦)"]
```
- Java의 예외가 호출 스택을 타고 올라가는 것과 같은 모양이에요. 다만 비동기에서는 **`await`가 있는 곳에서만** 예외가 "다시 던져져요". `await` 없이 Promise를 넘기면 try/catch를 그냥 지나쳐요(아래 실습 3번, 아주 흔한 버그예요).
- 그래서 try 안에서 Promise를 돌려줄 때는 `return await f()`로 써요. `return f()`면 그 함수의 catch가 실패를 못 잡아요.

### Java와 비교
| Java | TS/JS | 차이 |
|---|---|---|
| `CompletableFuture<T>` | `Promise<T>` | 거의 같은 개념 |
| `.thenApply(...)`, `.exceptionally(...)` | `.then(...)`, `.catch(...)` | 이름만 달라요 |
| `future.join()` (스레드를 **막고** 기다림) | `await` (스레드를 **안 막고** 함수만 잠시 빠짐) | 핵심 차이 |
| `CompletableFuture.allOf(...)` | `Promise.all([...])` | 같은 역할 |
| `ExecutorService`로 스레드 여러 개 | 없음. I/O 대기만 겹치고 JS 코드는 한 스레드 | CPU 계산은 Promise.all로 빨라지지 않아요 |

마지막 줄이 중요해요. `Promise.all`이 빠른 건 **기다리는 시간이 겹치기** 때문이에요. 무거운 계산 두 개를 Promise.all로 묶어도 한 스레드에서 차례로 돌아서 빨라지지 않아요.

## 해설
| 상황 | 쓰는 것 |
|---|---|
| 앞의 결과가 있어야 다음 호출 가능 | `await` 차례로 |
| 서로 상관없는 호출 여러 개 | `await Promise.all([...])` (하나라도 실패하면 전체 실패) |
| 일부 실패해도 나머지는 살리기 | `Promise.allSettled` (결과마다 `status` 확인) |
| 제일 먼저 끝난 것 하나 | `Promise.race` / `Promise.any` |

타입 표기:
- `async function f(): Promise<Medication[]>`: async 함수의 반환 타입은 **항상 `Promise<...>`** 로 적어요. 함수 안에서는 `Medication[]`을 return 하지만, 호출한 쪽이 받는 건 Promise예요.
- `const meds = await getMedications()` → `meds`는 `Medication[]`. **`await`가 Promise 껍데기를 벗겨 줘요.**
- `await`는 `async` 함수 안(또는 ES 모듈 최상위)에서만 쓸 수 있어요.

에러 처리 원칙:
- `catch (e: unknown)`: 무엇이 던져질지 모르니 `instanceof`로 좁혀요.
- **예상한 실패**(404, 입력 오류)는 처리해서 사용자에게 안내하고, **예상 못 한 실패**는 `throw e`로 다시 던져요. 다 삼키면 버그가 조용히 숨어요(Java에서 `catch (Exception e) {}`가 나쁜 것과 같아요).
- 에러를 구분하려고 `ApiError` 같은 **에러 클래스**를 만들어요. 상태 코드 같은 정보를 실어 보낼 수 있어요.

## 따라치기 `src/08-async-await.ts`
```ts
// ms만큼 기다리는 도우미
const sleep = (ms: number) => new Promise<void>((resolve) => setTimeout(resolve, ms));

interface Medication {
  id: number;
  name: string;
}
interface IntakeRecord {
  medicationId: number;
  takenAt: string;
}

// ── 1. 직접 만든 에러 클래스: 어떤 실패인지 구분하려고 ──
class ApiError extends Error {
  status: number;
  constructor(status: number, message: string) {
    super(message);
    this.name = 'ApiError';
    this.status = status;
  }
}

// 가짜 API (나중에 진짜 fetch로 바뀔 자리)
async function getMedications(): Promise<Medication[]> {
  await sleep(300);
  return [
    { id: 1, name: '타이레놀' },
    { id: 2, name: '오메가3' },
  ];
}
async function getTodayRecords(): Promise<IntakeRecord[]> {
  await sleep(300);
  return [{ medicationId: 1, takenAt: '2026-12-23T08:05:00' }];
}
async function getMedication(id: number): Promise<Medication> {
  await sleep(100);
  if (id === 404) throw new ApiError(404, `약 ${id}번이 없어요`); // async 안의 throw = reject
  return { id, name: `약${id}` };
}

// ── 2. async/await: Promise를 동기 코드처럼 읽히게 ──
async function loadToday() {
  // 순서대로: 300 + 300 = 약 600ms
  let t = Date.now();
  const meds = await getMedications();
  const records = await getTodayRecords();
  console.log(`순차: ${Date.now() - t}ms`);

  // 동시에: 둘은 서로 기다릴 이유가 없음 → 약 300ms
  t = Date.now();
  const [meds2, records2] = await Promise.all([getMedications(), getTodayRecords()]);
  console.log(`동시(Promise.all): ${Date.now() - t}ms`);

  const takenIds = new Set(records2.map((r) => r.medicationId));
  for (const m of meds2) {
    console.log(`${takenIds.has(m.id) ? '✅' : '⬜'} ${m.name}`);
  }
  return meds.length + records.length;
}

// ── 3. try / catch / finally ──
async function showMedication(id: number) {
  try {
    const m = await getMedication(id);
    console.log('조회 성공:', m.name);
  } catch (e: unknown) {
    if (e instanceof ApiError && e.status === 404) {
      console.log('안내 메시지:', e.message); // 예상한 실패: 사용자에게 안내
    } else {
      throw e; // 예상 못 한 실패: 위로 다시 던지기
    }
  } finally {
    console.log('로딩 표시 끄기');
  }
}

// ── 4. 일부가 실패해도 나머지 결과는 받기: allSettled ──
async function loadMany(ids: number[]) {
  const results = await Promise.allSettled(ids.map((id) => getMedication(id)));
  for (const r of results) {
    if (r.status === 'fulfilled') console.log('성공', r.value.name);
    else console.log('실패', r.reason instanceof Error ? r.reason.message : r.reason);
  }
}

// ── 5. 최상위 await: ES 모듈(type: module)에서는 함수 밖에서도 await 가능 ──
const total = await loadToday();
console.log('불러온 개수 합계:', total);
await showMedication(1);
await showMedication(404);
await loadMany([1, 404, 3]);
```
```bash
node src/08-async-await.ts
npm run check
```
실행 결과 (ms는 조금씩 달라요):
```
순차: 603ms
동시(Promise.all): 301ms
✅ 타이레놀
⬜ 오메가3
불러온 개수 합계: 3
조회 성공: 약1
로딩 표시 끄기
안내 메시지: 약 404번이 없어요
로딩 표시 끄기
성공 약1
실패 약 404번이 없어요
성공 약3
```
> `class ApiError`에서 `constructor(public status: number)`처럼 줄여 쓰는 문법(매개변수 프로퍼티)은 Node의 `.ts` 바로 실행에서 안 돼서, 필드를 따로 선언했어요.

### 더 깊이 (선택 실습 `src/08-deeper.ts`)
```ts
const sleep = (ms: number) => new Promise<void>((resolve) => setTimeout(resolve, ms));

// ── 1. async 함수는 첫 await 전까지는 "동기"로 실행돼요 ──
async function load(): Promise<string> {
  console.log('1-b. load 시작 (아직 동기)');
  await sleep(10); // 여기서 함수를 빠져나감
  console.log('1-d. await 이후 재개');
  return '완료';
}
console.log('1-a. 호출 전');
const pending = load(); // await 없이 부르면 Promise만 받고 바로 다음 줄로
console.log('1-c. 호출 직후:', pending instanceof Promise); // true
await pending;

// ── 2. 같은 함수를 then으로 쓰면 (async/await가 해 주는 일) ──
function loadThen(): Promise<string> {
  console.log('2-a. loadThen 시작');
  return sleep(10).then(() => {
    console.log('2-b. then 안에서 재개');
    return '완료';
  });
}
console.log('2-c. 결과:', await loadThen());

// ── 3. await를 빼먹으면 try/catch가 못 잡아요 ──
async function failLater(): Promise<never> {
  await sleep(10);
  throw new Error('저장 실패');
}

async function saveWrong(): Promise<string> {
  try {
    return failLater(); // ❗ await 없이 Promise를 그대로 return → 이 try 밖에서 실패
  } catch {
    return '여기 안 옴';
  }
}
async function saveRight(): Promise<string> {
  try {
    return await failLater(); // await 해야 실패가 이 try 안에서 터짐
  } catch (e: unknown) {
    return `잡음: ${e instanceof Error ? e.message : e}`;
  }
}
console.log('3-a.', await saveRight());
await saveWrong().catch((e: unknown) => {
  console.log('3-b. saveWrong의 catch를 지나쳐 바깥에서 잡힘:', e instanceof Error ? e.message : e);
});

// ── 4. 시간 제한: 먼저 끝나는 쪽을 택하는 Promise.race ──
function withTimeout<T>(p: Promise<T>, ms: number): Promise<T> {
  const timeout = new Promise<never>((_, reject) => {
    setTimeout(() => reject(new Error(`${ms}ms 초과`)), ms);
  });
  return Promise.race([p, timeout]);
}
const slow = sleep(300).then(() => '느린 응답');
try {
  console.log(await withTimeout(slow, 100));
} catch (e: unknown) {
  console.log('4.', e instanceof Error ? e.message : e); // 4. 100ms 초과
}
```
```bash
node src/08-deeper.ts
```
```
1-a. 호출 전
1-b. load 시작 (아직 동기)
1-c. 호출 직후: true
1-d. await 이후 재개
2-a. loadThen 시작
2-b. then 안에서 재개
2-c. 결과: 완료
3-a. 잡음: 저장 실패
3-b. saveWrong의 catch를 지나쳐 바깥에서 잡힘: 저장 실패
4. 100ms 초과
```
| 번호 | 알 수 있는 것 |
|---|---|
| 1 | 1-b가 1-c보다 먼저 찍혀요. 첫 await 전까지는 동기예요 |
| 2 | then으로 쓴 버전도 똑같이 동작해요 |
| 3 | `return failLater()`는 try 안에 있어도 실패를 못 잡아요. `return await`여야 잡아요 |
| 4 | `Promise.race`로 시간 제한을 걸 수 있어요(제네릭 `withTimeout<T>`, 모듈 ⑤). 실제 fetch에서는 `AbortController`로 요청 자체를 취소하는 방법을 4단계에서 써요 |

## 직접 해보기: 오늘 복용 목록 불러오기
모듈 ⑥에서 만든 `shared/src` 타입을 import 해서 `src/08-today.ts`를 만들어요.
- 가짜 API 2개: `fetchSchedules(): Promise<MedicationSchedule[]>`, `fetchIntakes(date: string): Promise<IntakeRecord[]>` (sleep으로 지연)
- `async function loadTodayStatus(date: string)`: 둘을 **동시에** 불러와서, 오늘 먹을 항목마다 "먹음 / 안 먹음"을 출력
- `fetchIntakes`가 가끔 실패하게(`Math.random() < 0.3`이면 `ApiError(500)`) 만들고, 실패하면 "기록을 못 불러왔어요, 스케줄만 보여 줄게요"로 처리해 보세요. 힌트: `allSettled`
- 모듈 ⑤의 `ApiResponse<T>`로 결과를 감싸서 돌려주는 버전도 만들어 보면 좋아요.

## 자주 막히는 곳
- **`await`를 빼먹음**: 값 대신 `Promise { <pending> }`이 찍히거나, `Property 'length' does not exist on type 'Promise<...>'` 에러가 나요.
- **`forEach` 안에서 `await`**: `forEach`는 기다려 주지 않아요. `for...of` 안에서 `await` 하거나 `Promise.all(list.map(...))`을 써요.
- **최상위 `await` 에러**: `package.json`의 `"type": "module"`이 있어야 함수 밖에서 `await`를 쓸 수 있어요.
- **`ERR_UNSUPPORTED_TYPESCRIPT_SYNTAX` / `This syntax is not allowed when 'erasableSyntaxOnly' is enabled`**: `constructor(public status: number)` 같은 매개변수 프로퍼티나 `enum`을 썼어요. 필드를 따로 선언하고 constructor에서 대입해요.
- **`catch` 안에서 아무것도 안 함**: 에러가 사라져서 원인을 못 찾아요. 최소한 `console.error(e)` 후 다시 throw.

## 체크포인트
- [ ] 위 실행 결과(순차 ~600ms, 동시 ~300ms)를 직접 확인했다
- [ ] `await`가 스레드를 멈추는 게 아닌 이유를 모듈 ⑦ 그림으로 설명할 수 있다
- [ ] 직접 해보기를 커밋: `feat(playground): 오늘 복용 목록 비동기 로딩`

## 링크 (2026-12-17 확인)
- MDN async function: https://developer.mozilla.org/ko/docs/Web/JavaScript/Reference/Statements/async_function
- MDN Promise.all / allSettled: https://developer.mozilla.org/ko/docs/Web/JavaScript/Reference/Global_Objects/Promise/allSettled
- TS 핸드북 함수 타입(`Promise<T>` 반환): https://www.typescriptlang.org/docs/handbook/2/everyday-types.html#functions
- 한국어 해설(javascript.info) async/await: https://ko.javascript.info/async-await
- 🎥 모듈 ⑦의 Philip Roberts 영상을 한 번 더 보면 await 흐름이 그림으로 연결돼요.

## 학습 기록 틀
- **저장 파일**: `docs/study-log/2-typescript.md`
- **파일 안 제목**: `### ⑧ async/await와 에러 처리`
- 커밋 메시지 예: `docs: 2단계 ⑧ 학습 기록`
```markdown
### ⑧ async/await와 에러 처리
- await가 하는 일을 내 말로:
- 순차 vs Promise.all 결과(ms):
- 예상한 실패 / 예상 못 한 실패를 어떻게 나눴나:
- 막혔던 점과 해결:
```
