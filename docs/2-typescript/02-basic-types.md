# 모듈 ② 기본 타입과 타입 추론

## 목표
- 기본 타입, 배열·튜플, 함수 타입을 쓸 수 있다
- 타입을 **언제 직접 적고 언제 추론에 맡기는지** 안다
- `any`와 `unknown`의 차이를 설명할 수 있다

## 건너뛰기 체크
1. `let a = 'x'`와 `const b = 'x'`의 타입은 각각 뭘까?
2. 서버에서 받은 JSON을 `any`가 아니라 `unknown`으로 받는 이유는?

## 원리: 타입 추론은 "값을 보고 붙이는 이름표"
```mermaid
flowchart TD
  A["let memo = '식후 30분'"] --> B["값이 문자열 → memo: string<br/>(let은 나중에 바뀔 수 있어 넓게)"]
  C["const unit = 'mg'"] --> D["절대 안 바뀜 → unit: 'mg'<br/>(값 그 자체가 타입 = 리터럴 타입)"]
  E["function f(x) { ... }"] --> F["매개변수는 값이 없어 추론 불가<br/>→ 직접 적어야 함 (strict에서 에러)"]
```
- TS는 **값이 있는 곳**(변수 초기값, 함수 return)에서 타입을 알아내요. 그래서 대부분의 변수엔 타입을 안 적어도 돼요.
- **함수 매개변수**는 값이 들어오기 전이라 추론할 수 없어요. 여기는 꼭 적어요.
- 규칙 하나로 정리: **경계(함수 매개변수, 외부에서 들어오는 값)는 적고, 안쪽은 추론에 맡긴다.**

### 원리 2: 타입은 "들어갈 수 있는 값의 집합"
```mermaid
flowchart TD
  U["unknown<br/>(모든 값)"] --> SN["string | null"]
  U --> N["number"]
  SN --> S["string"]
  S --> T["'BEFORE_MEAL' | 'AFTER_MEAL'"]
  T --> A["'AFTER_MEAL'<br/>(값 하나)"]
  N --> F["500<br/>(값 하나)"]
  A --> NV["never<br/>(빈 집합)"]
  F --> NV
```
위로 갈수록 큰 집합이에요. 대입 규칙은 하나예요. **작은 집합의 값은 큰 집합 변수에 넣을 수 있고, 반대는 안 돼요.**
```ts
// 타입 = "들어갈 수 있는 값의 집합"

// ── 1. 작은 집합 → 큰 집합에는 넣을 수 있어요 ──
const fiveHundred: 500 = 500; // 값 하나짜리 집합 {500}
const dose: number = fiveHundred; // {500} ⊂ number → OK
// const back: 500 = dose; // ❌ number 전체를 {500}에 넣을 수는 없음

type Timing = 'BEFORE_MEAL' | 'AFTER_MEAL'; // 값 2개짜리 집합
const t: Timing = 'AFTER_MEAL';
const s: string = t; // Timing ⊂ string → OK
// const t2: Timing = s; // ❌ string 전체를 2개짜리에 넣을 수 없음

function toLabel(maybe: string | null): string {
  const asIs: string | null = s; // string ⊂ string | null → OK
  // const sure: string = maybe; // ❌ null이 섞인 더 큰 집합을 string에 넣을 수 없음
  return maybe ?? asIs ?? '';
}

// ── 2. 양 끝: unknown = 전체 집합, never = 빈 집합 ──
const anyValue: unknown = dose; // 무엇이든 unknown에 넣을 수 있음
// const n: number = anyValue; // ❌ 전체 집합을 number로 줄일 수는 없음 (확인 필요)

// ── 3. 넓히기(widening): let은 넓게, const는 좁게 ──
let a = 'mg'; // string (나중에 다른 문자열이 올 수 있으니)
const b = 'mg'; // 'mg'
const obj = { unit: 'mg' }; // { unit: string } (객체 속성은 바뀔 수 있으니 넓게)
const fixed = { unit: 'mg' } as const; // { readonly unit: 'mg' }
a = 'ml';
console.log(dose, s, toLabel(null), anyValue, a, b, obj.unit, fixed.unit);
```
- `500`, `'AFTER_MEAL'`처럼 **값 하나도 타입**이 될 수 있어요(리터럴 타입). `const`로 선언한 값이 이 타입이 돼요.
- `A | B`는 합집합이라 더 커져요. 그래서 `string | null`을 `string`에 바로 못 넣고 null을 걸러야 해요(모듈 ④ 좁히기 = 집합을 줄이는 과정).
- `unknown`은 전체 집합이라 뭐든 넣을 수 있지만, 꺼내 쓰려면 확인해서 줄여야 해요. `never`는 빈 집합이에요(모듈 ④).
- `any`는 이 그림 밖에 있어요. 어디에나 넣을 수 있고 어디로나 꺼낼 수 있어서, 이 규칙 자체를 꺼 버려요.

Java로 치면 상속 관계에서 자식 객체를 부모 타입 변수에 넣을 수 있는 것(업캐스팅)과 같은 방향이에요. TS는 클래스가 아니라 **값의 범위**로 판단한다는 점이 달라요.

### 넓히기(widening)와 `as const`
- `let a = 'mg'` → `string`: let은 나중에 다른 문자열이 올 수 있어서 **넓게** 추론해요.
- `const b = 'mg'` → `'mg'`: 바뀔 일이 없으니 **좁게**.
- `const obj = { unit: 'mg' }` → `{ unit: string }`: 변수는 const여도 **속성은 바뀔 수 있어서** 넓게 추론해요.
- `{ unit: 'mg' } as const` → `{ readonly unit: 'mg' }`: "이 값 그대로 고정"이라는 표시예요. 모듈 ④에서 값 목록으로 유니온 타입을 뽑을 때 써요.

## 해설
| 타입 | 예 | 메모 |
|---|---|---|
| `string` | `'타이레놀'` | 작은따옴표·큰따옴표·백틱 모두 |
| `number` | `500`, `0.5` | 정수·실수 구분 없음 (Java의 int/double 대신 하나) |
| `boolean` | `true` | |
| `string[]` | `['08:00']` | `Array<string>`과 같아요 |
| `[number, number]` | `[120, 80]` | 튜플: 길이·자리 고정 (혈압처럼) |
| `null` / `undefined` | | strict에서는 `string`에 `null`을 못 넣어요. 필요하면 `string \| null` |
| `any` | | 검사를 **끄는** 타입. 쓰지 않는 게 원칙 |
| `unknown` | | "아직 모름". **확인하기 전엔 못 씀** → 안전한 any |
| `void` | | 함수가 돌려주는 값이 없음 |

- `?.` (옵셔널 체이닝): 값이 `undefined`/`null`이면 멈추고 `undefined`를 돌려줘요. Java의 `Optional.map`을 짧게 쓴 느낌.
- `??` (널 병합): 왼쪽이 `null`/`undefined`일 때만 오른쪽 값. (`||`는 `0`, `''`도 걸러서 다름)

### `??`와 `||`는 언제 다르나
둘 다 "왼쪽이 없으면 오른쪽"이지만 **"없다"의 기준**이 달라요.
| 식 | 결과 | 이유 |
|---|---|---|
| `0 \|\| 10` | `10` | `\|\|`는 **falsy**(`0`, `''`, `false`, `null`, `undefined`, `NaN`)면 오른쪽 |
| `0 ?? 10` | `0` | `??`는 **`null`/`undefined`일 때만** 오른쪽 |
| `'' \|\| '메모 없음'` | `'메모 없음'` | 빈 문자열도 falsy |
| `'' ?? '메모 없음'` | `''` | 빈 문자열은 null이 아님 |

남은 알약 0개, 빈 메모처럼 **0이나 ''가 의미 있는 값이면 `??`** 를 써요. 기본값 넣기는 거의 항상 `??`가 맞아요.

### 문맥 추론: 콜백 매개변수는 안 적어도 되는 이유
```ts
const times = ['08:00', '20:00'];             // string[]
const hours = times.map((t) => Number(t.slice(0, 2))); // t: string, hours: number[]
```
"매개변수는 꼭 적는다"의 예외예요. `times.map`이 "string 하나씩 넘겨줄게"라고 이미 정해 두었기 때문에, 그 자리에 넣는 화살표 함수의 `t`는 **들어갈 자리(문맥)를 보고** string으로 추론돼요. 그래서 `map`, `filter`, `find`, 이벤트 핸들러(React) 같은 콜백에서는 타입을 거의 안 적어요. 반대로 혼자 선언하는 함수(`function f(t)`)는 문맥이 없어서 적어야 해요.

### 자주 쓰는 배열 메서드
`map`처럼 콜백을 받는 배열 메서드는 앞으로 계속 나와요(React에서 목록 그리기는 `map`, 삭제는 `filter`, 하나 고르기는 `find`). **무엇을 돌려주는지**로 구분하면 외우기 쉬워요. 모두 위의 문맥 추론 덕분에 콜백 매개변수 타입은 안 적어도 돼요.

| 메서드 | 하는 일 | 돌려주는 것 (TS 타입) | Java Stream |
|---|---|---|---|
| `map` | 하나씩 바꾸기 | 길이가 같은 새 배열 (`U[]`) | `map` |
| `filter` | 조건에 맞는 것만 남기기 | 새 배열, 없으면 `[]` (`T[]`) | `filter` |
| `find` | 조건에 맞는 첫 번째 찾기 | 요소 하나 또는 `undefined` (`T \| undefined`) | `filter` + `findFirst` |
| `some` | 하나라도 맞는지 | `boolean` | `anyMatch` |
| `every` | 전부 맞는지 | `boolean` | `allMatch` |
| `reduce` | 하나의 값으로 합치기 | 합계 등 아무 값 | `reduce` |
| `forEach` | 하나씩 실행만 하기 | 없음 (`void`) | `forEach` |

- Java Stream과 달리 `.stream()`도 `.collect()`도 없어요. 배열에서 바로 부르고, `map`·`filter`는 바로 새 배열을 돌려줘요(지연 실행이 아님). 그래서 `filter(...).map(...)`처럼 이어 쓰면 중간 배열이 하나 생겨요.
- `find`가 `T | undefined`를 돌려주는 게 중요해요. 못 찾을 수 있으니 TS가 `?.`나 `if`로 확인하라고 해요(Java의 `Optional`과 같은 역할).

확인해 보기 `src/02-array-methods.ts` (선택):
```ts
// 자주 쓰는 배열 메서드: "무엇을 돌려주는지"로 구분해요
const meds = [
  { id: 1, name: '타이레놀', count: 2, active: true },
  { id: 2, name: '오메가3', count: 1, active: false },
  { id: 3, name: '비타민D', count: 1, active: true },
];

// map: 하나씩 바꾸기 → 길이가 같은 새 배열 (string[])
const names = meds.map((m) => m.name);
console.log('1. map', names);

// filter: 조건에 맞는 것만 → 새 배열 (없으면 [])
const active = meds.filter((m) => m.active);
console.log('2. filter', active.length);

// find: 조건에 맞는 첫 번째 → 요소 하나 또는 undefined
const omega = meds.find((m) => m.id === 2);
console.log('3. find', omega?.name); // undefined일 수 있어서 ?. 필요
console.log(
  '3. find(없음)',
  meds.find((m) => m.id === 99),
);

// some / every: true/false
console.log(
  '4. some',
  meds.some((m) => m.count >= 2),
);
console.log(
  '5. every',
  meds.every((m) => m.active),
);

// reduce: 하나의 값으로 합치기 (0에서 시작해 count를 더함)
const total = meds.reduce((sum, m) => sum + m.count, 0);
console.log('6. reduce', total);

// forEach: 하나씩 실행만, 돌려주는 것 없음
meds.forEach((m) => console.log('7. forEach', m.name));

// 이어 쓰기: 복용 중인 약 이름만
console.log(
  '8. filter+map',
  meds.filter((m) => m.active).map((m) => m.name),
);

// 흔한 실수 1: { }를 쓰면 return도 직접
const wrong = meds.map((m) => {
  m.name;
});
console.log('9. return 빠짐', wrong);

// 흔한 실수 2: sort는 원본을 바꿈, toSorted는 새 배열
const byCount = meds.toSorted((a, b) => a.count - b.count);
console.log(
  '10. toSorted',
  byCount.map((m) => m.id),
  '원본',
  meds.map((m) => m.id),
);
```
```bash
node src/02-array-methods.ts
```
```
1. map [ '타이레놀', '오메가3', '비타민D' ]
2. filter 2
3. find 오메가3
3. find(없음) undefined
4. some true
5. every false
6. reduce 4
7. forEach 타이레놀
7. forEach 오메가3
7. forEach 비타민D
8. filter+map [ '타이레놀', '비타민D' ]
9. return 빠짐 [ undefined, undefined, undefined ]
10. toSorted [ 2, 3, 1 ] 원본 [ 1, 2, 3 ]
```

자주 하는 실수:
- **`{ }`를 쓰면 `return`도 직접 써야 해요.** 9번처럼 `map((m) => { m.name; })`은 `[undefined, undefined, undefined]`가 되고, TS도 에러를 안 내요(결과 타입이 `void[]`가 될 뿐). `(m) => m.name` 또는 `(m) => { return m.name; }`로 써요.
- **`sort`는 원본을 바꿔요.** 원본을 지키려면 `toSorted`를 써요(10번). 같은 짝으로 `reverse`/`toReversed`도 있어요. React state 배열은 원본을 바꾸면 안 되니 이 차이가 4단계에서 중요해져요.
- **`forEach`는 `await`를 기다려 주지 않아요.** `forEach(async ...)` 다음 줄이 먼저 실행돼요. 순서대로 기다리려면 `for...of`, 동시에 하려면 `await Promise.all(meds.map(async ...))`를 써요(모듈 ⑧).
- `reduce`는 시작값(`0`)을 꼭 넣어요. 빼면 첫 요소가 시작값이 되어 타입이 꼬이고, 빈 배열이면 에러가 나요.

우선 `map`, `filter`, `find` 세 개부터 손에 익히면 돼요.

### 템플릿 문자열의 타입
`` `${name} ${mg}mg` ``는 안에 무엇을 넣든 결과가 항상 `string`이에요. `${}` 안에는 number, boolean도 넣을 수 있고 자동으로 문자열로 바뀌어요. 객체를 넣으면 `[object Object]`가 되니 객체는 속성을 꺼내서 넣어요.

## 따라치기 `src/02-basic-types.ts`
```ts
// ── 1. 기본 타입: 변수 이름 뒤에 ": 타입" ──
const name: string = '오메가3';
const mg: number = 1000; // 정수·소수 구분 없이 number 하나
const taken: boolean = false;

// ── 2. 타입 추론: 값을 보고 TS가 알아서 붙여 줘요 ──
let memo = '식후 30분'; // 마우스를 올리면 let memo: string
// memo = 30;           // ❌ string 자리에 number

const unit = 'mg'; // const는 바뀌지 않으니 타입이 'mg' 그 자체(리터럴 타입)

// ── 3. 배열과 튜플 ──
const times: string[] = ['08:00', '13:00', '19:00'];
const bp: [number, number] = [120, 80]; // 튜플: 길이와 자리별 타입이 고정

// ── 4. 함수: 매개변수에는 꼭, 반환은 추론에 맡겨도 됨 ──
function totalPerDay(doseMg: number, count: number) {
  return doseMg * count; // 반환 타입 number로 추론
}
const log = (msg: string): void => console.log(`[복용] ${msg}`);

// 선택 매개변수(?)와 기본값
function label(med: string, memo?: string) {
  return memo ? `${med} (${memo})` : med; // memo는 string | undefined
}

// ── 5. any와 unknown ──
const fromServer: unknown = JSON.parse('{"name":"비타민D"}');
// fromServer.name;            // ❌ unknown은 확인 전엔 못 씀
if (typeof fromServer === 'object' && fromServer !== null && 'name' in fromServer) {
  console.log('서버 값:', fromServer.name); // 확인했으니 OK
}

// ── 6. null과 undefined (strict 모드) ──
let nextDose: string | null = null; // "없음"을 직접 표현
nextDose = '19:00';

// ── 7. noUncheckedIndexedAccess: 배열 칸은 없을 수도 있다 ──
const first = times[0]; // string | undefined
console.log(first?.slice(0, 2)); // ?. 로 안전하게

log(`${name} ${mg}${unit}, 하루 ${totalPerDay(mg, 1)}mg, 먹음: ${taken}`);
log(label(name, memo));
log(`혈압 ${bp[0]}/${bp[1]}, 다음 복용 ${nextDose}, 총 ${times.length}회`);
```
```bash
cd /c/dev/pill-care/playground/ts
node src/02-basic-types.ts
npm run check
```
실행 결과:
```
서버 값: 비타민D
08
[복용] 오메가3 1000mg, 하루 1000mg, 먹음: false
[복용] 오메가3 (식후 30분)
[복용] 혈압 120/80, 다음 복용 19:00, 총 3회
```
그다음 `// ❌`가 붙은 줄의 `//`를 하나씩 지우고 `npm run check`로 에러 문구를 읽어 본 뒤 다시 주석 처리해요. VS Code에서 변수에 **마우스를 올리면** 추론된 타입이 보여요. `memo`, `unit`, `first`에 꼭 올려 보세요.

## 직접 해보기
- `function nextDoseTime(times: string[], now: string): string | undefined`를 만들어 보세요. `times`(정렬된 'HH:mm' 배열) 중 `now`보다 늦은 첫 시각을 돌려줘요. 문자열 `'09:00' < '13:00'` 비교가 되는 걸 이용하세요.
- 반환 타입을 지우고 마우스를 올려서 TS가 같은 타입을 추론하는지 확인해요.

## 자주 막히는 곳
- **`Parameter 'x' implicitly has an 'any' type`**: 매개변수 타입을 안 적었어요. `strict`가 켜져 있어서 에러예요.
- **`Object is possibly 'undefined'`** (`times[0].slice` 등): `noUncheckedIndexedAccess` 때문이에요. `?.`를 쓰거나 `if (first) {...}`로 확인하고 써요.
- **`any`로 에러를 없애고 싶어짐**: 에러가 사라지는 게 아니라 검사가 꺼지는 거예요. 모르는 값은 `unknown`으로 받고 확인해서 좁혀요.

## 체크포인트
- [ ] 위 실행 결과가 똑같이 나오고 `npm run check` 통과
- [ ] `memo`는 `string`, `unit`은 `'mg'`인 이유를 설명할 수 있다
- [ ] `unknown` 값을 쓰기 전에 무엇을 해야 하는지 말할 수 있다
- [ ] `map`·`filter`·`find`가 각각 무엇을 돌려주는지(`find`는 왜 `?.`가 필요한지) 말할 수 있다
- [ ] `nextDoseTime` 과제를 커밋했다 (`feat(playground): 기본 타입 연습`)

## 링크 (2026-12-17 확인, TypeScript 7.0.2)
- 핸드북 Everyday Types: https://www.typescriptlang.org/docs/handbook/2/everyday-types.html
- 핸드북 The Basics: https://www.typescriptlang.org/docs/handbook/2/basic-types.html
- strict 옵션 묶음: https://www.typescriptlang.org/tsconfig/#strict

## 학습 기록 틀
- **저장 파일**: `docs/study-log/2-typescript.md` (①에 이어서)
- **파일 안 제목**: `### ② 기본 타입과 타입 추론`
- 커밋 메시지 예: `docs: 2단계 ② 학습 기록`
```markdown
### ② 기본 타입과 타입 추론
- 타입을 직접 적는 곳 / 추론에 맡기는 곳 (내 말로):
- any와 unknown 차이:
- 막혔던 점과 해결:
```
