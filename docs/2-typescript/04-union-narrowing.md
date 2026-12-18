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
공통 필드(`kind`) 하나에 서로 다른 리터럴 값을 두고, 나머지 필드는 경우마다 다르게. Java라면 `sealed interface` + `record` 여러 개 + `switch` 패턴 매칭과 비슷한 설계예요.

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
