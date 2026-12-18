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
