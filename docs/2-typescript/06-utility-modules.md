# 모듈 ⑥ 유틸리티 타입과 모듈, shared/

## 목표
- `Partial`, `Pick`, `Omit`, `Record` 등으로 **기존 타입에서 새 타입을 만들 수** 있다
- `import` / `export` / `import type`을 구분해서 쓸 수 있다
- 약·스케줄·복용 기록 예시 타입을 **`shared/src` 한 곳**에 두고 import 한다 (웹·앱 공용)

## 건너뛰기 체크
1. 등록 폼 입력 타입을 `Medication`을 복사해서 새로 만들면 어떤 문제가 생길까?
2. `import type`과 그냥 `import`의 차이는?

## 원리: 타입 하나에서 여러 모양을 파생시킨다
```mermaid
flowchart TD
  M["Medication<br/>id, userId, name, itemSeq?, strength?, memo?, createdAt"] -->|"Omit#lt;'id' #124; 'userId' #124; 'createdAt'#gt;"| C["CreateMedicationInput<br/>(등록 폼)"]
  C -->|"Partial"| U["UpdateMedicationInput<br/>(수정: 바꿀 것만)"]
  M -->|"Pick#lt;'id' #124; 'name'#gt;"| S["MedSummary<br/>(목록 한 줄)"]
  M -->|"Readonly"| R["FrozenMed"]
```
- 원본(`Medication`)을 고치면 파생 타입이 **자동으로 따라 바뀌어요**. 복사해서 따로 만들면 한쪽만 고쳐서 어긋나는 일이 생겨요.
- 유틸리티 타입은 TS가 기본으로 주는 "타입을 받아 타입을 돌려주는 제네릭"이에요(모듈 ⑤의 응용).

### 원리 2: 유틸리티 타입은 어떻게 만들어져 있나 (매핑된 타입)
`Partial`, `Pick` 같은 건 마법이 아니라 **모듈 ⑤의 `keyof`, `T[K]`를 조합한 평범한 제네릭 타입**이에요. TS 기본 라이브러리(`lib.es5.d.ts`)에 몇 줄로 정의돼 있어요. 핵심 문법은 **매핑된 타입(mapped type)** 하나예요.
```ts
type MyPartial<T> = { [K in keyof T]?: T[K] };
//                    ───────────── ─  ────
//                    T의 키를 하나씩 K로 돌며   ? 붙이고   값 타입은 원래 그대로
```
Java로 치면 "필드 목록을 for문으로 돌면서 새 클래스를 찍어 내는" 걸 **타입 수준에서** 하는 거예요. `Medication`에 적용하면 이렇게 계산돼요.
```mermaid
flowchart LR
  A["keyof Medication<br/>'id' | 'userId' | 'name' | 'itemSeq' | 'strength' | 'memo' | 'createdAt'"] --> B["K = 'id' → id?: number<br/>K = 'name' → name?: string<br/>... 키마다 반복"]
  B --> C["MyPartial#lt;Medication#gt;<br/>{ id?: number; name?: string; ... }"]
```
| 유틸리티 | 정의(개념) | 읽는 법 |
|---|---|---|
| `Partial<T>` | `{ [K in keyof T]?: T[K] }` | 모든 키에 `?` |
| `Readonly<T>` | `{ readonly [K in keyof T]: T[K] }` | 모든 키에 `readonly` |
| `Pick<T, K>` | `{ [P in K]: T[P] }` | 고른 키만 돌기 |
| `Record<K, V>` | `{ [P in K]: V }` | 키 목록을 돌며 값은 전부 V |
| `Exclude<U, X>` | U에서 X에 해당하는 것 빼기 | 유니온 거르기 |
| `Omit<T, K>` | `Pick<T, Exclude<keyof T, K>>` | **남길 키 = 전체 키 − 뺄 키**를 계산해서 Pick |

`Omit`이 `keyof T`를 쓰기 때문에, 판별 유니온에 `Omit`을 쓰면 **모든 경우에 공통인 키만** 남아요(아래 "자주 막히는 곳"의 `takenAt` 사라짐). 정의를 알면 이유가 보여요.

직접 만들어 확인해 보기 `src/06-how-utility.ts` (선택):
```ts
// 유틸리티 타입을 직접 만들어 보며 원리 이해하기
import type { Medication } from '../../../shared/src/index.ts';

// ── 1. 매핑된 타입: [K in keyof T] = "T의 키를 하나씩 돌며" ──
type MyPartial<T> = { [K in keyof T]?: T[K] }; // 모든 키에 ? 붙이기
type MyReadonly<T> = { readonly [K in keyof T]: T[K] }; // 모든 키에 readonly
type MyPick<T, K extends keyof T> = { [P in K]: T[P] }; // 고른 키만 돌기
type MyRecord<K extends string | number, V> = { [P in K]: V }; // 키 목록을 돌며 값은 V

const p1: MyPartial<Medication> = { name: '타이레놀' }; // Partial<Medication>과 같음
const p2: MyPick<Medication, 'id' | 'name'> = { id: 1, name: '오메가3' };
const p3: MyRecord<'MON' | 'TUE', number> = { MON: 1, TUE: 2 };
const p4: MyReadonly<{ a: number }> = { a: 1 };
// p4.a = 2; // ❌ readonly
console.log('1.', p1, p2, p3, p4);

// ── 2. 유니온을 거르는 타입: Exclude / Extract / NonNullable ──
type Status = 'TAKEN' | 'SKIPPED' | 'MISSED';
type NotTaken = Exclude<Status, 'TAKEN'>; // 'SKIPPED' | 'MISSED'
type OnlyTaken = Extract<Status, 'TAKEN' | 'LATE'>; // 'TAKEN' (양쪽에 다 있는 것)
type Memo = NonNullable<string | null | undefined>; // string
const s1: NotTaken = 'MISSED';
const s2: OnlyTaken = 'TAKEN';
const s3: Memo = '식후';
console.log('2.', s1, s2, s3);

// ── 3. Omit = Pick + Exclude ──
type MyOmit<T, K extends keyof T> = Pick<T, Exclude<keyof T, K>>; // 남길 키 = 전체 키 - 뺄 키
const o: MyOmit<Medication, 'id' | 'userId' | 'createdAt'> = { name: '비타민D', strength: '25mcg' };
console.log('3.', o);

// ── 4. Partial은 한 겹만 ──
interface Settings {
  alarm: { enabled: boolean; minutesBefore: number };
}
const patch: Partial<Settings> = { alarm: { enabled: false, minutesBefore: 10 } }; // alarm 안은 여전히 필수
// const bad: Partial<Settings> = { alarm: { enabled: false } }; // ❌ minutesBefore 없음
console.log('4.', patch);

// ── 5. Readonly는 컴파일 때만: 실행 중에도 막으려면 Object.freeze ──
const frozen = Object.freeze({ name: '타이레놀' }); // 타입도 Readonly로 추론
console.log('5.', Object.isFrozen(frozen));
```
```
1. { name: '타이레놀' } { id: 1, name: '오메가3' } { MON: 1, TUE: 2 } { a: 1 }
2. MISSED TAKEN 식후
3. { name: '비타민D', strength: '25mcg' }
4. { alarm: { enabled: false, minutesBefore: 10 } }
5. true
```
기억할 함정 두 가지:
- **`Partial`은 한 겹만**이에요. 안쪽 객체(`alarm`)의 속성은 여전히 필수예요(4번).
- **`Readonly`는 컴파일 때만** 막아요. 타입은 실행 때 지워지니까(모듈 ①) 실제로 값이 안 바뀌게 하려면 `Object.freeze`를 써요(5번). 이것도 한 겹만 얼려요.

### 원리 3: 값 공간과 타입 공간
TS 코드에는 **두 세계**가 섞여 있어요. 이걸 구분하면 `typeof`, `import type`이 이해돼요.
| | 값 공간 (실행 때 남음) | 타입 공간 (컴파일 후 지워짐) |
|---|---|---|
| 만드는 문법 | `const`, `let`, `function`, `class` | `type`, `interface` |
| 쓰는 자리 | `=` 오른쪽, 함수 인자, `console.log(...)` | `:` 뒤, `<...>` 안, `type X =` 오른쪽 |
| 예 | `MAX_NAME_LENGTH`, `makeMed` | `Medication`, `MealTiming` |

- 타입을 값 자리에 쓰면 에러예요: `console.log(Medication)` → `only refers to a type`(모듈 ①).
- 반대로 **값에서 타입을 뽑을 때**는 타입 자리에서 `typeof 값`을 써요.
  ```ts
  const MEAL_TIMINGS = ['BEFORE_MEAL', 'AFTER_MEAL'] as const; // 값
  type MealTimings = typeof MEAL_TIMINGS;                      // 값 → 타입 (readonly ['BEFORE_MEAL', 'AFTER_MEAL'])
  type Created = ReturnType<typeof create>;                    // 함수(값)의 타입을 뽑아서 → 반환 타입
  ```
  `ReturnType<create>`가 안 되고 `ReturnType<typeof create>`인 이유예요. `create`는 값이라 타입 자리에 바로 못 넣어요.
- 타입 자리의 `typeof`(컴파일 때, TS 타입)와 실행 코드의 `typeof x === 'string'`(실행 때, JS 분류 문자열)은 **이름만 같은 다른 기능**이에요.
- `import type`은 "타입 공간의 것만 가져온다"는 표시라서, 컴파일 후 그 줄이 통째로 지워져요(아래 원리 4).

### 모듈과 shared/ 구조
```mermaid
flowchart LR
  subgraph shared["shared/src (타입의 원본, 한 곳)"]
    I["index.ts<br/>모아서 export"]
    MED["medication.ts"]
    SCH["schedule.ts"]
    INT["intake.ts"]
    MED --> I
    SCH --> I
    INT --> I
  end
  I --> P["playground (지금)"]
  I --> W["frontend React (4단계)"]
  I --> A["app React Native (8단계)"]
```
- 로드맵의 확장성 포인트 "타입 정의는 한 곳에"가 이거예요. 웹과 앱이 같은 타입을 import 하니, 약에 필드 하나를 추가하면 두 쪽 모두 컴파일 에러로 알려 줘요.
- `export`가 붙은 것만 다른 파일에서 쓸 수 있어요. 파일 하나가 모듈 하나(Java의 패키지 + public 비슷).
- **named export**(`export interface X`, `import { X } from ...`)만 써요. `export default`도 있지만 이름을 가져오는 쪽에서 마음대로 바꿀 수 있어 검색·자동완성이 불편해요. React 컴포넌트에서 default를 보게 되면 그때 다시 다뤄요.
- Node에는 옛 모듈 방식(CommonJS, `require`/`module.exports`)도 있어요. 이 프로젝트는 표준인 **ES 모듈(`import`/`export`)** 만 쓰고, 그래서 package.json에 `"type": "module"`을 둬요.
- `import type { X }`: 타입만 가져온다는 표시. 실행 코드에서 **완전히 지워져요**. tsconfig의 `verbatimModuleSyntax`가 이걸 강제해서, 지워질 import와 남을 import가 코드에 그대로 보여요.

### 원리 4: import 하면 실제로 무슨 일이 일어나나
```mermaid
flowchart TD
  A["import { MAX_NAME_LENGTH } from '../../../shared/src/index.ts'"] --> B["① 경로 계산<br/>지금 파일 기준 상대 경로 → 실제 파일"]
  B --> C["② 형식 결정<br/>가장 가까운 package.json의 type: module → ES 모듈"]
  C --> D{"③ 이미 불러온 적 있나?<br/>(모듈 캐시)"}
  D -->|"처음"| E["④ 파일 최상위 코드를 한 번 실행<br/>export 목록을 만들어 캐시에 저장"]
  D -->|"있음"| F["캐시에 있는 같은 모듈을 재사용<br/>(다시 실행 안 함)"]
  E --> G["⑤ 가져온 이름을 연결<br/>(읽기 전용 바인딩)"]
  F --> G
```
여기서 나오는 성질 세 가지예요.
1. **모듈은 한 번만 실행되고 상태가 공유돼요.** 여러 파일에서 import 해도 같은 객체를 봐요. Java의 static 필드나 싱글톤과 비슷해요. 3단계 이후 "API 주소 설정", "로그인 토큰 보관" 같은 걸 모듈에 두면 앱 전체가 같은 값을 봐요.
2. **import 한 이름은 읽기 전용이에요.** `count = 10`은 `Cannot assign to 'count' because it is an import` 에러예요. 바꾸려면 그 모듈이 내보낸 함수(`increase()`)를 불러요.
3. **`import type`과 타입만 있는 export는 실행 전에 지워져요.** 그래서 `shared/`의 interface들은 웹·앱 번들 크기를 늘리지 않아요.

확인해 보기 (선택): `src/mod/counter.ts`, `src/mod/a.ts`, `src/06-module-once.ts`
```ts
// src/mod/counter.ts
// 모듈 최상위 코드는 처음 import 될 때 딱 한 번 실행돼요
console.log('  [counter.ts 실행됨]');
export let count = 0;
export function increase() {
  count += 1;
}
```
```ts
// src/mod/a.ts
import { increase } from './counter.ts';
increase();
```
```ts
// src/06-module-once.ts
// 같은 모듈을 여러 곳에서 import 해도 실행은 한 번, 상태는 공유돼요
import './mod/a.ts'; // a.ts 안에서 counter를 import → increase() 1번
import { count, increase } from './mod/counter.ts'; // 이미 실행된 counter를 재사용

increase(); // 2번째
console.log('count =', count); // 2 (a.ts와 같은 counter 모듈을 보고 있음)
// count = 10; // ❌ import 한 변수는 읽기 전용 (바꾸려면 모듈이 준 함수로)
```
```bash
node src/06-module-once.ts
```
```
  [counter.ts 실행됨]
count = 2
```
`[counter.ts 실행됨]`이 **한 번만** 찍히고 count가 2인 게 핵심이에요. a.ts와 06-module-once.ts가 같은 counter 모듈을 공유해요.

컴파일하면 import 줄이 어떻게 되는지(실제로 `tsc`로 변환해 본 결과):
```ts
// TS (06-utility-modules.ts)
import type { CreateMedicationInput, Medication, UpdateMedicationInput } from '../../../shared/src/index.ts';
import { MAX_NAME_LENGTH } from '../../../shared/src/index.ts';
```
```js
// JS 결과: import type 줄은 사라지고, 값 import만 남음 (.ts → .js 로 바뀜)
import { MAX_NAME_LENGTH } from '../../../shared/src/index.js';
```
`verbatimModuleSyntax`를 켠 이유가 이거예요. **어떤 import가 지워지고 어떤 게 남는지 코드만 봐도 알 수 있게** 해요. 한 줄에 섞어 쓸 수도 있어요: `import { type Medication, MAX_NAME_LENGTH } from '...'`.

> 순환 import 주의: a가 b를, b가 다시 a를 import 하면 한쪽이 아직 실행이 덜 된 상태로 값을 받아 `undefined`가 될 수 있어요. `shared/`는 타입과 상수만 두고 다른 폴더를 import 하지 않게 해서 이런 꼬임을 피해요.

## 해설: 자주 쓰는 유틸리티 타입
| 타입 | 결과 | 쓰는 곳 |
|---|---|---|
| `Partial<T>` | 모든 속성 선택(`?`) | 수정 API 입력 |
| `Required<T>` | 모든 속성 필수 | |
| `Readonly<T>` | 모든 속성 readonly | 상태 객체 |
| `Pick<T, K>` | K 속성만 | 목록 요약 |
| `Omit<T, K>` | K 속성만 빼고 | 등록 입력(서버가 정하는 id 제외) |
| `Record<K, V>` | 키 K, 값 V인 객체 | 요일별 개수 |
| `ReturnType<typeof f>` | 함수 반환 타입 | |
| `Parameters<typeof f>` | 함수 매개변수 튜플 | |

## 따라치기
### 1) shared 패키지 표시
`shared/.gitkeep`을 지우고 `shared/package.json`을 만들어요. 이 폴더도 ES 모듈이라는 표시예요.

**설명용** (주석이 있어서 이대로 복사하면 안 돼요):
```jsonc
{
  // 패키지 이름. @이름/ 은 "범위(scope)" 표시로, 우리 프로젝트 소속이라는 뜻 (Java의 groupId 느낌)
  // 4단계 이후 웹·앱이 이 이름으로 shared를 가져다 쓸 수 있게 미리 정해 둬요
  "name": "@pill-care/shared",

  // npm 공개 저장소에 실수로 올리는(publish) 걸 막는 안전장치. 우리만 쓰는 내부 패키지라서 true
  "private": true,

  // 이 폴더의 .ts/.js 파일을 ES 모듈(import/export)로 다루라는 표시
  // 없으면 Node·TS가 옛 방식(CommonJS, require)으로 보고 export 문에서 에러를 내요
  "type": "module"
}
```

**실제로 만들 파일** (이걸 복사하세요):
```json
{
  "name": "@pill-care/shared",
  "private": true,
  "type": "module"
}
```
- `package.json`은 **순수 JSON**이라 주석을 넣으면 npm이 읽다가 에러가 나요. 그래서 설명은 위처럼 따로 봐요(`tsconfig.json`은 주석을 허용하는 예외예요).
- `version`, `scripts`, `dependencies`가 없는 이유: 배포도 안 하고, 실행할 스크립트도, 설치할 라이브러리도 없는 **타입 모음 폴더**라서 이 세 줄이면 충분해요. playground의 package.json(모듈 ①)은 tsc를 설치하고 실행해야 해서 `devDependencies`, `scripts`가 있었던 거예요.
> 이게 없으면 `A top-level 'export' modifier cannot be used ... in a CommonJS module` 에러가 나요(아래 "자주 막히는 곳").

### 2) `shared/src/medication.ts`
3단계 화면·DB 설계(`docs/3-design`)에서 테이블과 대조해 확정한 모양이에요. 그대로 따라 쳐요.
```ts
// 약 한 개의 정보. 웹(React)과 앱(React Native)이 같이 써요.
// 3단계 화면·DB 설계에서 확정 (medication 테이블과 같은 모양, 컬럼은 snake_case → 속성은 camelCase)
export interface Medication {
  id: number;
  userId: number; // 누구의 약인지 (가족 공유 대비, 처음부터 넣어 둠)
  name: string;
  itemSeq?: string; // 식약처 품목기준코드: 검색·사진으로 고른 약만 있음 (병용 주의 확인용)
  strength?: string; // 함량 '5mg', '25mcg' (단위가 여러 가지라 글자, 모르면 비움)
  memo?: string;
  createdAt: string; // ISO 날짜·시각 문자열 (JSON으로 주고받기 쉬움)
}

// 등록 폼 입력값: 서버가 정하는 id, userId(로그인 정보), createdAt은 뺀다
export type CreateMedicationInput = Omit<Medication, 'id' | 'userId' | 'createdAt'>;

// 수정 입력값: 바꿀 것만 보낸다
export type UpdateMedicationInput = Partial<CreateMedicationInput>;

// 값도 export 할 수 있어요 (타입과 달리 실행 때 남음)
export const MAX_NAME_LENGTH = 200; // 약 이름 최대 길이 (DB varchar(200)과 같게)
```
### 3) `shared/src/schedule.ts` (모듈 ④의 판별 유니온)
```ts
// 복용 스케줄 (모듈 ④의 판별 유니온). 3단계 설계에서 확정
export type MealTiming = 'BEFORE_MEAL' | 'AFTER_MEAL' | 'ANYTIME';

export type DoseSchedule =
  | { kind: 'DAILY'; times: string[] } // 매일 정해진 시각 'HH:mm'
  | { kind: 'WEEKLY'; days: number[]; time: string } // 요일 (0=일 ~ 6=토)
  | { kind: 'INTERVAL'; everyHours: number }; // N시간마다

// 약 하나와 스케줄 하나를 잇는 정보
export interface MedicationSchedule {
  id: number;
  medicationId: number;
  schedule: DoseSchedule;
  mealTiming: MealTiming;
  doseQty: number; // 한 번에 몇 정 (0.5정도 가능)
  startDate: string; // 'YYYY-MM-DD'
  endDate?: string; // 'YYYY-MM-DD' 처방 기간으로 계산, 없으면 계속 복용
}
```
### 4) `shared/src/intake.ts`: 판별 유니온 + 교차 타입 응용
```ts
// 복용 기록. "TAKEN이면 takenAt 필수"를 판별 유니온으로 표현해요.
interface IntakeBase {
  id: number;
  userId: number;
  scheduleId: number;
  scheduledAt: string; // 먹어야 했던 시각 (ISO)
}

export type IntakeRecord =
  | (IntakeBase & { status: 'TAKEN'; takenAt: string }) // 먹었으면 실제 시각 필수
  | (IntakeBase & { status: 'SKIPPED' | 'MISSED' }); // 건너뜀·놓침은 takenAt 없음

export type IntakeStatus = IntakeRecord['status']; // 'TAKEN' | 'SKIPPED' | 'MISSED'
```
- `IntakeBase & { ... }`: 공통 필드에 상태별 필드를 붙였어요(모듈 ③의 `&`).
- `IntakeRecord['status']`: 유니온 각 경우의 `status`를 모은 타입이에요(모듈 ⑤의 `T[K]`).
- `IntakeBase`는 `export`를 안 붙여서 이 파일 안에서만 써요.

### 5) `shared/src/index.ts`
```ts
// 바깥에서는 shared/src/index.ts 하나만 보면 되게 모아서 내보내기
export * from './medication.ts';
export * from './schedule.ts';
export * from './intake.ts';
```
### 6) 가져다 쓰기 `playground/ts/src/06-utility-modules.ts`
```ts
// type만 가져올 땐 import type → 실행 코드에서 완전히 지워져요
import type {
  CreateMedicationInput,
  Medication,
  UpdateMedicationInput,
} from '../../../shared/src/index.ts';
import { MAX_NAME_LENGTH } from '../../../shared/src/index.ts'; // 값은 일반 import

const input: CreateMedicationInput = { name: '타이레놀', strength: '500mg' };
// const bad: CreateMedicationInput = { id: 1, name: 'x' }; // ❌ id는 빠진 타입

const patch: UpdateMedicationInput = { memo: '식후' }; // 전부 선택이라 일부만 OK

// ── 자주 쓰는 유틸리티 타입 ──
type MedSummary = Pick<Medication, 'id' | 'name'>; // 골라내기
type FrozenMed = Readonly<Medication>; // 전부 readonly
type FullMed = Required<Medication>; // ?가 붙은 prescriptionId·itemSeq·strength·memo까지 필수
type Weekday = 'MON' | 'TUE' | 'WED' | 'THU' | 'FRI' | 'SAT' | 'SUN';
type CountByDay = Record<Weekday, number>; // 키 7개가 모두 있어야 함

const summary: MedSummary = { id: 1, name: input.name };
const counts: CountByDay = { MON: 3, TUE: 3, WED: 2, THU: 3, FRI: 3, SAT: 1, SUN: 0 };

function create(i: CreateMedicationInput, id: number): FrozenMed {
  if (i.name.length > MAX_NAME_LENGTH) throw new Error('약 이름이 너무 길어요');
  return { ...i, id, userId: 1, createdAt: new Date().toISOString() };
}
const saved = create(input, 1);
// saved.name = '다른 약';  // ❌ Readonly

const full: FullMed = {
  ...saved,
  prescriptionId: saved.prescriptionId ?? 0,
  itemSeq: saved.itemSeq ?? '',
  strength: saved.strength ?? '',
  memo: saved.memo ?? '',
};

// ReturnType / Parameters: 함수에서 타입 뽑기
type Created = ReturnType<typeof create>; // Readonly<Medication>
type CreateArgs = Parameters<typeof create>; // [CreateMedicationInput, number]

const args: CreateArgs = [input, 2];
const again: Created = create(...args);
console.log(summary, counts.WED, patch, full.memo === '', again.id);
```
```bash
cd /c/dev/pill-care/playground/ts
node src/06-utility-modules.ts
npm run check        # tsconfig의 include에 ../../shared/src가 있어서 shared도 같이 검사돼요
```
실행 결과:
```
{ id: 1, name: '타이레놀' } 2 { memo: '식후' } true 2
```
### 7) 스케줄·복용 기록 써 보기 `src/06-shared-usage.ts`
```ts
// shared 타입을 가져와 예시 데이터 만들기
import type { IntakeRecord, IntakeStatus, MedicationSchedule } from '../../../shared/src/index.ts';

const schedule: MedicationSchedule = {
  id: 10,
  medicationId: 1,
  schedule: { kind: 'DAILY', times: ['08:00', '20:00'] },
  mealTiming: 'AFTER_MEAL',
  doseQty: 1,
  startDate: '2026-12-22',
};

const records: IntakeRecord[] = [
  {
    id: 1,
    userId: 1,
    scheduleId: 10,
    scheduledAt: '2026-12-22T08:00:00+09:00',
    status: 'TAKEN',
    takenAt: '2026-12-22T08:10:00+09:00',
  },
  { id: 2, userId: 1, scheduleId: 10, scheduledAt: '2026-12-22T20:00:00+09:00', status: 'MISSED' },
  // { id: 3, userId: 1, scheduleId: 10, scheduledAt: '...', status: 'TAKEN' }, // ❌ TAKEN인데 takenAt 없음
];

for (const r of records) {
  // status로 좁히면 TAKEN일 때만 takenAt을 쓸 수 있어요
  const when = r.status === 'TAKEN' ? r.takenAt.slice(11, 16) : '-';
  const s: IntakeStatus = r.status;
  console.log(schedule.schedule.kind, s, when);
}
```
```
DAILY TAKEN 08:10
DAILY MISSED -
```
`// ❌` 줄을 풀어 보면 "TAKEN인데 takenAt이 없다"를 컴파일 때 잡아 줘요. 3단계 DB 설계의 `CHECK ((status='TAKEN') = (taken_at IS NOT NULL))`와 같은 규칙을 타입으로 표현한 거예요.

## 직접 해보기: 유틸리티 타입·모듈 연습 (`src/06-practice.ts`)
필드를 새로 설계하는 게 아니라, 위 `shared` 타입으로 **파생·import 문법**을 연습해요.
- `CreateScheduleInput`: `MedicationSchedule`에서 `id`를 뺀 타입 (`Omit`)
- `ScheduleSummary`: `id`, `mealTiming`만 고른 타입 (`Pick`)
- `CreateIntakeInput`: `IntakeRecord`에서 `id`, `userId`를 뺀 타입. 판별 유니온에 `Omit`을 쓰면 어떻게 되는지 확인해 보세요(힌트: 아래 "자주 막히는 곳")
- 요일별 복용 횟수 `Record<0 | 1 | 2 | 3 | 4 | 5 | 6, number>` 만들기
- 위 타입들을 `shared/src`가 아니라 `playground`에서 정의하고, `shared`에서는 `import type`으로만 가져오기

## 자주 막히는 곳
- **`A top-level 'export' modifier cannot be used on value declarations in a CommonJS module`**: `shared/package.json`에 `"type": "module"`이 없어요. (실제로 작성 중에 겪은 에러예요.)
- **`Relative import paths need explicit file extensions ... Did you mean '.../index.js'?`**: 확장자를 빼먹었어요. 에러 문구는 `.js`를 권하지만, 우리는 `.ts` 파일을 바로 실행하니까 **`.ts`** 로 적어요(`rewriteRelativeImportExtensions`가 이걸 허용해요). 경로는 `playground/ts/src`에서 세 칸 위가 저장소 루트예요.
- **`... is a type and must be imported using a type-only import`**: 타입을 일반 `import`로 가져왔어요. `import type`으로 바꿔요(`verbatimModuleSyntax`).
- **판별 유니온에 `Omit`을 쓰면 구분이 사라짐**: `Omit<IntakeRecord, 'id' | 'userId'>`는 모든 경우에 **공통인 키만** 남겨서 `takenAt`이 아예 사라져요. 그래서 `{ status: 'TAKEN' }`만 있어도 통과하고, `takenAt`을 넣으면 오히려 에러예요(실제로 확인한 결과). 공통 부분(`IntakeBase`)에 `Omit`을 쓴 뒤 상태별 모양을 다시 `|`로 붙이는 식으로 풀어요.
- **`Omit`에 없는 키를 적어도 에러가 안 남**: `Omit<T, 'idd'>`는 조용히 통과해요. 키 이름 오타를 조심해요(`Pick`은 에러가 나요).

## 체크포인트
- [ ] `shared/src`에 medication·schedule·intake·index 4개 파일을 따라 쳤고 `npm run check` 통과
- [ ] 등록 입력 타입을 복사가 아니라 `Omit`/`Partial`로 만든 이유를 말할 수 있다
- [ ] 커밋: `feat(shared): 약·스케줄·복용 기록 예시 타입` (연습은 `feat(playground): 유틸리티 타입 연습`)

## 링크 (2026-12-17 확인, TypeScript 7.0.2)
- 핸드북 Utility Types: https://www.typescriptlang.org/docs/handbook/utility-types.html
- 핸드북 Modules: https://www.typescriptlang.org/docs/handbook/2/modules.html
- `verbatimModuleSyntax`: https://www.typescriptlang.org/tsconfig/#verbatimModuleSyntax
- Node 모듈 결정 방식(`type: module`): https://nodejs.org/api/packages.html#type

## 학습 기록 틀
- **저장 파일**: `docs/study-log/2-typescript.md`
- **파일 안 제목**: `### ⑥ 유틸리티 타입과 모듈, shared/`
- 커밋 메시지 예: `docs: 2단계 ⑥ 학습 기록`
```markdown
### ⑥ 유틸리티 타입과 모듈, shared/
- 타입을 파생시키는 이유 (내 말로):
- import type을 쓰는 이유:
- 판별 유니온으로 "TAKEN이면 takenAt 필수"를 표현한 방법:
- 막혔던 점과 해결:
```
