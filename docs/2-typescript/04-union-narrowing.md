# 모듈 ④ 유니온과 타입 좁히기

## 목표
- "A 또는 B" 타입(유니온)을 만들고, 코드 흐름으로 **좁혀서** 안전하게 쓸 수 있다
- 판별 유니온으로 "종류마다 모양이 다른 값"(예: 복용 스케줄)을 표현한다
- `never`로 "빠뜨린 경우"를 컴파일 때 잡는다

## 건너뛰기 체크
1. `type T = 'A' | 'B'`와 Java `enum`의 차이는?
2. `switch`에서 새 경우를 추가했는데 `case`를 빠뜨리면 컴파일 에러가 나게 하려면?

## 원리: 좁히기(narrowing) = 코드 흐름을 따라가며 후보를 지우기
```mermaid
flowchart TD
  A["s: DoseSchedule<br/>DAILY | WEEKLY | INTERVAL"] --> B{"s.kind === ?"}
  B -->|"'DAILY'"| C["s: DAILY<br/>s.times 사용 가능"]
  B -->|"'WEEKLY'"| D["s: WEEKLY<br/>s.days, s.time"]
  B -->|"'INTERVAL'"| E["s: INTERVAL<br/>s.everyHours"]
  B -->|"그 외"| F["s: never<br/>(남은 후보 없음)"]
```
- TS는 `if`, `switch`, `return`을 따라가며 "여기서는 이 타입만 남았다"를 계산해요. 이걸 **좁히기**라고 해요.
- 좁히는 도구는 실행되는 JS 코드예요: `typeof x === 'number'`, `'ml' in x`, `x.kind === 'DAILY'`, `x instanceof Error`. 타입은 지워지니까(모듈 ①) **실행 중 확인은 JS 값으로** 해야 해요.
- 모든 후보를 다 지우면 남는 타입이 `never`(있을 수 없는 값)예요. `default`에서 `never`에 넣어 보면 빠뜨린 경우가 있을 때 에러가 나요.

## 해설
### 좁히는 도구 정리
| 도구 | 언제 | 예 |
|---|---|---|
| `typeof x === '...'` | 기본 타입 구분 | `'string'`, `'number'`, `'boolean'`, `'undefined'`, `'function'`, `'object'` |
| `x === null`, `x !== undefined` | 없음 제외 | `if (count !== null)` |
| `'속성' in x` | 객체 모양 구분 | `'ml' in x` |
| `x.kind === '...'` | 판별 유니온 | `s.kind === 'DAILY'` |
| `x instanceof 클래스` | 클래스 인스턴스 | `e instanceof Error` |
| `Array.isArray(x)` | 배열 | `typeof []`은 `'object'`라 이걸 써요 |

함정 두 가지:
- `typeof null`은 `'object'`예요(JS의 오래된 버그). null은 `=== null`로 확인해요.
- `if (count)`처럼 **참·거짓으로 좁히면 `0`과 `''`도 걸러져요.** 남은 알약이 0개인데 "정보 없음"이 나오는 버그가 흔해요. null만 빼려면 `if (count !== null)`처럼 명시해요.
```ts
function showCount(count: number | null) {
  if (count) return `${count}개`;    // showCount(0) → '정보 없음' ❗
  return '정보 없음';
}
function showCount2(count: number | null) {
  if (count !== null) return `${count}개`; // showCount2(0) → '0개' ✅
  return '정보 없음';
}
```

### 리터럴 유니온 vs enum
TS에도 `enum`이 있지만 이 프로젝트는 **리터럴 유니온**을 써요.
- `'BEFORE_MEAL' | 'AFTER_MEAL'`은 타입만 있어서 실행 때 지워져요. JSON에 그대로 문자열로 들어가니 서버(Spring의 enum 이름)와 맞추기도 쉬워요.
- `enum`은 실행 코드가 생기는 문법이라 Node의 `.ts` 바로 실행에서 안 돼요(`erasableSyntaxOnly`가 막아요).
- 값 목록이 필요하면 `as const` 배열에서 타입을 뽑아요(따라치기 2번).

### 판별 유니온 (discriminated union)
"**종류마다 가진 데이터가 다른 값**"을 안전하게 표현하는 방법이에요. 복용 스케줄이 대표적이에요.
- 매일: 시각 목록(`times`)이 필요
- 요일: 요일 목록(`days`)과 시각(`time`)이 필요
- N시간마다: 간격(`everyHours`)만 필요

#### 1. 판별 유니온이 없으면: 전부 선택(?)으로 만든 타입
```ts
type LooseSchedule = {
  kind: string;
  times?: string[];
  days?: number[];
  time?: string;
  everyHours?: number;
};
const weird: LooseSchedule = { kind: 'DAILY', everyHours: 6 }; // 말이 안 되는데 통과
```
문제가 세 가지예요.
1. "매일인데 간격이 있고 시각은 없는" **말이 안 되는 조합**도 통과해요.
2. `kind`가 `string`이라 `'DALY'` 같은 오타도 통과해요.
3. 쓸 때마다 `s.times?.join(...) ?? '시각 없음'`처럼 **모든 필드를 의심**해야 해요. 실무에서 DTO에 nullable 필드가 잔뜩 붙는 상황과 같아요.

#### 2. 판별 유니온으로: 경우마다 모양을 따로 정의
```ts
type DoseSchedule =
  | { kind: 'DAILY'; times: string[] }
  | { kind: 'WEEKLY'; days: number[]; time: string }
  | { kind: 'INTERVAL'; everyHours: number };
```
- 세 모양 중 **정확히 하나**예요. 각 모양 안의 필드는 모두 필수라 `?`가 없어요.
- 모든 모양에 공통으로 있는 `kind`가 **판별 속성**(이름표)이에요. 값이 `'DAILY'` 같은 **리터럴 타입**이라서, `kind`만 보면 어느 모양인지 딱 정해져요.
- 그래서 말이 안 되는 조합은 만들 때부터 막혀요.
  ```
  { kind: 'DAILY', everyHours: 6 }
  → ❌ 'everyHours' does not exist in type '{ kind: "DAILY"; times: string[]; }'
  ```

판별 속성이 되려면 세 가지 조건이 있어요.
1. **모든 경우에 같은 이름**으로 있어야 해요(`kind`, `type`, `status` 등 이름은 자유).
2. 값이 **리터럴 타입**이어야 해요(`string`이면 구분이 안 돼요).
3. 경우마다 **값이 달라야** 해요.

#### 3. 좁혀지는 흐름: kind를 확인하면 나머지 필드가 열린다
```mermaid
flowchart TD
  S["s: DoseSchedule<br/>(아직 어느 모양인지 모름 → s.times 못 씀)"] --> Q1{"s.kind === 'INTERVAL'?"}
  Q1 -->|"예"| I["s: INTERVAL 모양<br/>s.everyHours ✅"]
  Q1 -->|"아니오"| R["s: DAILY | WEEKLY<br/>(INTERVAL은 후보에서 빠짐)"]
  R --> Q2{"s.kind === 'DAILY'?"}
  Q2 -->|"예"| D["s: DAILY 모양<br/>s.times ✅"]
  Q2 -->|"아니오"| W["s: WEEKLY 모양<br/>(남은 게 하나뿐) s.days, s.time ✅"]
```
```ts
function hoursText(s: DoseSchedule): string {
  if (s.kind === 'INTERVAL') {
    return `${s.everyHours}시간마다`; // s: INTERVAL
  }
  // 여기선 s: DAILY | WEEKLY 만 남음
  if (s.kind === 'DAILY') {
    return s.times.join(', ');
  }
  return `${s.days.join(',')} ${s.time}`; // s: WEEKLY
}
```
- 확인하기 전에 `s.times`를 쓰면 `Property 'times' does not exist on type 'DoseSchedule'` 에러예요. INTERVAL 모양에는 `times`가 없으니까요.
- `if`로 하나씩 지워도 되고, 경우가 많으면 `switch (s.kind)`가 읽기 좋아요(아래 따라치기).
- 실행 중 확인은 `s.kind === 'INTERVAL'`이라는 **진짜 JS 비교**예요. 타입은 지워져도 `kind` 값은 객체 안에 남아 있어서(모듈 ①) 실행 중에도 구분할 수 있어요. 판별 속성을 **값으로** 두는 이유가 이거예요.

#### 4. never로 빠짐없이 처리했는지 검사
`switch`의 모든 case를 지나면 남는 후보가 없어서 `s`의 타입이 `never`(있을 수 없는 값)가 돼요. `default`에서 `const unreachable: never = s;`라고 써 두면 이렇게 동작해요.
- 지금은 모든 경우를 처리했으니 → 남는 게 없어서 통과
- 나중에 `{ kind: 'AS_NEEDED' }`를 추가했는데 case를 빠뜨리면 → `default`에 AS_NEEDED가 남아서 `never`에 못 넣으니 ❌ 에러

스케줄 종류를 추가했을 때 **고쳐야 할 함수를 컴파일러가 전부 찾아 줘요.** 화면, 알림, 통계 함수가 각각 switch를 갖고 있어도 하나도 빠뜨리지 않아요(아래 "never 검사 직접 보기"에서 해 봐요).

#### never 자세히 보기
**`never`는 TS에 정해진 타입 이름**이에요(`string`, `number`처럼 예약어). 뜻은 "**가능한 값이 하나도 없음**"이에요. 직접 값을 만들 수 없고, 주로 두 곳에 나타나요.

**① 좁히기로 후보가 다 빠진 자리**: if/else의 마지막 else, switch의 default
```
k: 'DAILY' | 'INTERVAL'
   ├─ if (k === 'DAILY')     → 여기선 k: 'DAILY'
   ├─ if (k === 'INTERVAL')  → 여기선 k: 'INTERVAL'
   └─ 그 아래(else 자리)       → k: never  (남은 후보 없음)
```
never는 "else 블록"이라는 문법이 아니라, 그 자리에 남은 **변수 `k`의 타입**이에요. TS가 좁히기를 계산해서 자동으로 붙여 줘요. 우리는 `const check: never = k;`라고 적어서 "**여기엔 아무것도 남으면 안 된다**"고 못 박는 거예요.

**② 항상 throw 하는 함수의 반환 타입**: 정상적으로 돌아오는 값이 절대 없으니까
```ts
function fail(message: string): never { throw new Error(message); }
```

**왜 에러로 알려 주나**: `never` 자리에는 never만 넣을 수 있어요(값이 없는 타입이니까).
- 모든 경우를 처리했으면 → `k`도 never → never에 never를 넣으니 ✅
- `Kind`에 `'WEEKLY'`를 추가하고 처리를 빼먹으면 → `k`가 `'WEEKLY'`로 남아요 → `Type '"WEEKLY"' is not assignable to type 'never'` ❌
- 에러 문구 안의 `'WEEKLY'`가 곧 **"빠뜨린 경우"** 예요.

**`return check` 대신 `return k`라고 써도 될까?** 실행 동작은 같아요. 모든 경우를 처리했다면 그 줄에는 실제로 도달하지 않으니까요. 차이는 **경우를 빠뜨렸을 때** 나요. `Kind`에 `'WEEKLY'`를 추가했다고 해 볼게요.
```ts
// A. never 변수를 거침
const check: never = k; // ❌ 'WEEKLY'를 never에 넣을 수 없음 → 빠뜨린 걸 알려 줌
return check;

// B. 바로 return k
return k;               // 에러 없음 → 'WEEKLY'가 그대로 반환됨 (반환 타입이 string이라 통과)
```
B는 실제로 `npm run check`가 조용히 통과하고, 실행하면 `'WEEKLY'`라는 글자가 그대로 화면에 나가요(확인함). 그러니까 **빠뜨림을 잡는 건 `const check: never = k;` 줄**이에요. `return check`는 함수 모양을 맞추려고 붙인 것뿐이에요. 그래서 실무에서는 이 두 줄을 아래 `assertNever(k)` 한 줄로 써요.

**실무 패턴: `assertNever` 함수.** 완전성 검사를 함수 하나로 만들어 switch마다 `default: return assertNever(x);`로 써요. 컴파일 때는 빠뜨린 경우를 잡고, 서버가 모르는 값(`'WEEKLY'`)을 보내는 것처럼 실행 중에 예상 못 한 값이 오면 에러로 알려 줘요.

`src/04-never.ts`:
```ts
type Kind = 'DAILY' | 'INTERVAL';

function label(k: Kind): string {
  if (k === 'DAILY') return '매일'; // 여기서 k: 'DAILY'
  if (k === 'INTERVAL') return '간격'; // 여기서 k: 'INTERVAL'
  // 여기까지 온 k는? 후보가 다 빠져서 never
  const check: never = k; // ✅ 남은 게 없으니 통과
  return check;
}

// 항상 throw 하는 함수: 정상적으로 돌아오는 값이 없으니 반환 타입이 never
function fail(message: string): never {
  throw new Error(message);
}

// 완전성 검사를 함수로 만들어 재사용 (실행 중 이상한 값이 오면 에러로 알림)
function assertNever(x: never): never {
  return fail(`처리 안 한 값: ${JSON.stringify(x)}`);
}

function label2(k: Kind): string {
  switch (k) {
    case 'DAILY':
      return '매일';
    case 'INTERVAL':
      return '간격';
    default:
      return assertNever(k); // k가 never가 아니면 여기서 컴파일 에러
  }
}

console.log(label('DAILY'), label2('INTERVAL'));
try {
  label2('WEEKLY' as Kind); // 타입을 속여서 실행 중에 이상한 값이 들어온 상황 흉내
} catch (e) {
  console.log(e instanceof Error ? e.message : e);
}
```
```bash
node src/04-never.ts
```
```
매일 간격
처리 안 한 값: "WEEKLY"
```
`type Kind`에 `| 'WEEKLY'`를 추가하고 `npm run check`를 돌리면 에러 두 개가 나요. `label`의 `const check: never = k`와 `label2`의 `assertNever(k)`예요.
> `as Kind`는 "이 값을 Kind라고 믿어"라고 TS를 속이는 문법(타입 단언)이에요. 여기서는 실행 중 이상한 값을 흉내 내려고만 썼어요. 평소에는 쓰지 않아요.

#### 5. Java로 치면
Java 17+의 `sealed interface` + `record` + `switch` 패턴 매칭과 같은 설계예요.
```java
sealed interface DoseSchedule permits Daily, Weekly, Interval {}
record Daily(List<String> times) implements DoseSchedule {}
record Weekly(List<Integer> days, String time) implements DoseSchedule {}
record Interval(int everyHours) implements DoseSchedule {}

String text = switch (s) {
  case Daily d -> String.join(", ", d.times());
  case Weekly w -> w.days() + " " + w.time();
  case Interval i -> i.everyHours() + "시간마다";
  // case 하나 빠뜨리면 컴파일 에러 (sealed라서) → TS의 never 검사 역할
};
```
차이는 이래요. Java는 **클래스**로 구분해요(`instanceof`). TS는 클래스 없이 `{ ... }` 객체에 든 **`kind` 값**으로 구분해요. JSON으로 주고받기 좋은 모양이에요(서버 JSON에 `"kind": "DAILY"`가 그대로 들어가요).

#### 6. 이 프로젝트에서 쓰는 곳
| 타입 | 판별 속성 | 경우 |
|---|---|---|
| `DoseSchedule` (이 모듈) | `kind` | DAILY / WEEKLY / INTERVAL |
| `ApiResponse<T>` (모듈 ⑤) | `ok` | `true`면 `data`, `false`면 `error` |
| `IntakeRecord` (모듈 ⑥) | `status` | TAKEN이면 `takenAt` 필수 |
| React 화면 상태 (3단계 이후) | `status` | 로딩 중 / 성공(데이터) / 실패(에러) |

> 판별 속성 값이 `true`/`false`(boolean 리터럴)여도 돼요. `ApiResponse`의 `ok`가 그 예예요.

## 따라치기 `src/04-union-narrowing.ts`
```ts
// ── 1. 유니온: "A 또는 B" ──
type MedId = number | string;

function showId(id: MedId) {
  // id.toFixed();          // ❌ string일 수도 있어서 안 됨
  if (typeof id === 'number') {
    return id.toFixed(0); // 여기선 number로 좁혀짐
  }
  return id.toUpperCase(); // 여기선 string만 남음
}

// ── 2. 리터럴 유니온: 정해진 값만 허용 (Java enum 대신 자주 씀) ──
type MealTiming = 'BEFORE_MEAL' | 'AFTER_MEAL' | 'ANYTIME';
const timing: MealTiming = 'AFTER_MEAL';
// const wrong: MealTiming = 'AFTER';   // ❌ 오타를 컴파일 때 잡음

// 값 목록이 필요하면 배열에서 타입을 뽑아요
const MEAL_TIMINGS = ['BEFORE_MEAL', 'AFTER_MEAL', 'ANYTIME'] as const;
type MealTiming2 = (typeof MEAL_TIMINGS)[number]; // 위 MealTiming과 같은 타입

// ── 3. 판별 유니온: 공통 필드(kind) 하나로 모양을 구분 ──
type DoseSchedule =
  | { kind: 'DAILY'; times: string[] } // 매일 정해진 시각
  | { kind: 'WEEKLY'; days: number[]; time: string } // 요일 (0=일 ~ 6=토)
  | { kind: 'INTERVAL'; everyHours: number }; // N시간마다

function describe(s: DoseSchedule): string {
  switch (s.kind) {
    case 'DAILY':
      return `매일 ${s.times.join(', ')}`; // s.times 사용 가능
    case 'WEEKLY':
      return `요일 ${s.days.join(',')} ${s.time}`;
    case 'INTERVAL':
      return `${s.everyHours}시간마다`;
    default: {
      // ── 4. never로 빠짐없이 처리했는지 검사 ──
      const unreachable: never = s; // 새 kind를 추가하고 case를 빼먹으면 여기서 ❌
      return unreachable;
    }
  }
}

// ── 5. in 으로 좁히기 ──
type Pill = { name: string; countPerDose: number };
type Syrup = { name: string; ml: number };
function amount(x: Pill | Syrup) {
  return 'ml' in x ? `${x.ml}ml` : `${x.countPerDose}정`;
}

console.log(showId(7), showId('med-a'), timing, MEAL_TIMINGS.length);
console.log(describe({ kind: 'DAILY', times: ['08:00', '20:00'] }));
console.log(describe({ kind: 'WEEKLY', days: [1, 3, 5], time: '09:00' }));
console.log(describe({ kind: 'INTERVAL', everyHours: 6 }));
console.log(amount({ name: '타이레놀', countPerDose: 1 }), amount({ name: '시럽', ml: 5 }));
const t2: MealTiming2 = 'ANYTIME';
console.log(t2);
```
```bash
node src/04-union-narrowing.ts
npm run check
```
실행 결과:
```
7 MED-A AFTER_MEAL 3
매일 08:00, 20:00
요일 1,3,5 09:00
6시간마다
1정 5ml
ANYTIME
```

### never 검사 직접 보기
`DoseSchedule`의 INTERVAL 줄 끝 `;`를 아래 줄로 옮기면서 한 줄을 추가해 보세요.
```ts
  | { kind: 'INTERVAL'; everyHours: number } // N시간마다
  | { kind: 'AS_NEEDED' }; // 필요할 때만 (예: 진통제)
```
`npm run check` → `default`의 `const unreachable: never = s;`에서 에러가 나요. "AS_NEEDED를 처리 안 했다"는 뜻이에요. `case 'AS_NEEDED': return '필요할 때';`를 추가하면 에러가 사라져요.

### 더 깊이 (선택 실습 `src/04-deeper.ts`)
```ts
// ── 1. 대입으로도 좁혀져요 (제어 흐름 분석) ──
let nextDose: string | null = null;
// console.log(nextDose.length); // ❌ 'nextDose' is possibly 'null' (아직 null)
nextDose = '19:00'; // 대입 직후: TS는 nextDose를 string으로 봄
console.log('1.', nextDose.length); // ✅ 확인 없이 OK

function later(): void {
  // 함수 안에서는 언제 불릴지 모르니 선언한 타입(string | null)으로 돌아가요
  console.log('1. later:', nextDose?.length);
}
later();

// ── 2. 사용자 정의 타입 가드: x is T ──
interface Medication {
  name: string;
  doseMg: number;
}
// 반환 타입 "value is Medication": true를 돌려주면 그 값이 Medication이라고 TS에 알려 줌
function isMedication(value: unknown): value is Medication {
  return (
    typeof value === 'object' &&
    value !== null &&
    'name' in value &&
    typeof value.name === 'string' &&
    'doseMg' in value &&
    typeof value.doseMg === 'number'
  );
}

const fromServer: unknown = JSON.parse('{"name":"타이레놀","doseMg":500}');
const broken: unknown = JSON.parse('{"name":"오메가3","doseMg":"천"}');
for (const v of [fromServer, broken]) {
  if (isMedication(v)) {
    console.log('2. 통과:', v.name, v.doseMg * 2); // 여기선 v: Medication
  } else {
    console.log('2. 형식이 이상한 데이터:', v);
  }
}

// ── 3. 배열 filter와 타입 가드 ──
const raw = [fromServer, broken, null];
const meds = raw.filter(isMedication); // Medication[] 로 좁혀짐
console.log('3.', meds.length, meds[0]?.name);
```
```
1. 5
1. later: 5
2. 통과: 타이레놀 1000
2. 형식이 이상한 데이터: { name: '오메가3', doseMg: '천' }
3. 1 타이레놀
```
**1. 대입으로도 좁혀져요(제어 흐름 분석).** TS는 if뿐 아니라 **대입**도 따라가요. `let nextDose: string | null = null` 직후엔 null로, `nextDose = '19:00'` 직후엔 string으로 봐요. 그래서 바로 다음 줄에서는 확인 없이 `.length`가 돼요. 하지만 다른 함수 안에서는 언제 불릴지 모르니 선언한 타입(`string | null`)으로 돌아가요. 예제에서 null 에러가 "안 나서" 헷갈렸던 이유가 이거예요.

**2. 사용자 정의 타입 가드 `value is T`.** 확인 로직이 길면 함수로 빼요. 반환 타입을 `value is Medication`으로 적으면, 그 함수가 true를 돌려준 if 블록 안에서 TS가 값을 `Medication`으로 좁혀 줘요.
- 서버 JSON처럼 **바깥에서 들어온 `unknown` 값을 검사**하는 정석이에요(모듈 ①의 "TS가 지켜 주지 못하는 곳"을 메우는 방법).
- 주의: TS는 함수 **안의 확인이 맞는지는 검사하지 않아요.** `return true`만 써도 통과해요. 확인 로직을 정확히 쓰는 건 우리 몫이에요.

**3. `filter`와 함께 쓰기.** `raw.filter(isMedication)`의 결과는 `Medication[]`로 좁혀져요. TS 5.5부터는 `list.filter((x) => x !== null)` 같은 간단한 화살표 함수도 알아서 타입 가드로 추론해요.

## 직접 해보기: 유니온·좁히기 연습 (`src/04-practice.ts`)
문법 연습이에요. 실제 필드는 3단계 설계에서 정해요.
- 알림 종류를 판별 유니온으로 만들어 보기: `kind`가 `'DOSE'`(약 이름·시각), `'REFILL'`(남은 개수), `'NOTICE'`(문구) 셋 중 하나. 각 경우 필드는 자유
- `function message(n: 알림타입): string`을 `switch`로 만들고 `default`에 `never` 검사 넣기 → 종류를 하나 추가해서 에러가 나는지 확인
- 위 따라치기의 `DoseSchedule`을 그대로 써서 `function timesOn(s: DoseSchedule, weekday: number): string[]` 만들기: 그 요일에 먹을 시각 목록 (INTERVAL은 `'00:00'`부터 everyHours 간격)
- `function label(x: number | string | null): string`: typeof, `=== null`로 세 경우를 나눠 보기 (0도 제대로 나오는지)

## 자주 막히는 곳
- **`Property 'times' does not exist on type 'DoseSchedule'`**: 좁히기 전이에요. `s.kind`로 먼저 분기해요.
- **`switch` 안에서 `const` 선언 에러**: `default: { ... }`처럼 중괄호로 블록을 만들어요.
- **`as const`를 빼먹음**: `['A', 'B']`만 쓰면 `string[]`이 돼서 `(typeof X)[number]`가 그냥 `string`이 돼요.

## 체크포인트
- [ ] 위 실행 결과가 똑같이 나오고 `npm run check` 통과
- [ ] `AS_NEEDED` 추가 → 에러 → case 추가로 해결하는 과정을 해 봤다
- [ ] 좁히기를 "실행 중 JS 값으로 확인하면 TS가 따라온다"는 흐름으로 설명할 수 있다
- [ ] 연습을 커밋했다 (`feat(playground): 유니온·좁히기 연습`)

## 링크 (2026-12-17 확인, TypeScript 7.0.2)
- 핸드북 Narrowing: https://www.typescriptlang.org/docs/handbook/2/narrowing.html
- 판별 유니온: https://www.typescriptlang.org/docs/handbook/2/narrowing.html#discriminated-unions
- never로 빠짐없이 검사: https://www.typescriptlang.org/docs/handbook/2/narrowing.html#exhaustiveness-checking
- `erasableSyntaxOnly`(enum을 막는 이유): https://www.typescriptlang.org/tsconfig/#erasableSyntaxOnly

## 학습 기록 틀
- **저장 파일**: `docs/study-log/2-typescript.md`
- **파일 안 제목**: `### ④ 유니온과 타입 좁히기`
- 커밋 메시지 예: `docs: 2단계 ④ 학습 기록`
```markdown
### ④ 유니온과 타입 좁히기
- 좁히기를 내 말로:
- enum 대신 리터럴 유니온을 쓰는 이유:
- if (count)로 좁힐 때 조심할 점:
- 막혔던 점과 해결:
```
