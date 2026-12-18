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
  M["Medication<br/>id, name, doseMg, memo?, createdAt"] -->|"Omit#lt;'id' #124; 'createdAt'#gt;"| C["CreateMedicationInput<br/>(등록 폼)"]
  C -->|"Partial"| U["UpdateMedicationInput<br/>(수정: 바꿀 것만)"]
  M -->|"Pick#lt;'id' #124; 'name'#gt;"| S["MedSummary<br/>(목록 한 줄)"]
  M -->|"Readonly"| R["FrozenMed"]
```
- 원본(`Medication`)을 고치면 파생 타입이 **자동으로 따라 바뀌어요**. 복사해서 따로 만들면 한쪽만 고쳐서 어긋나는 일이 생겨요.
- 유틸리티 타입은 TS가 기본으로 주는 "타입을 받아 타입을 돌려주는 제네릭"이에요(모듈 ⑤의 응용).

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
```json
{
  "name": "@pill-care/shared",
  "private": true,
  "type": "module"
}
```
> 이게 없으면 `A top-level 'export' modifier cannot be used ... in a CommonJS module` 에러가 나요(아래 "자주 막히는 곳").

### 2) `shared/src/medication.ts`
필드는 **예시**예요. 3단계 화면·DB 설계(`docs/3-design`)에서 테이블과 대조하며 확정하니, 지금은 그대로 따라 쳐요.
```ts
// 약 한 개의 정보. 웹(React)과 앱(React Native)이 같이 써요.
// 필드는 예시예요. 3단계 화면·DB 설계에서 테이블과 대조해 확정해요.
export interface Medication {
  id: number;
  userId: number; // 누구의 약인지 (가족 공유 대비, 처음부터 넣어 둠)
  name: string;
  doseMg: number;
  memo?: string;
  createdAt: string; // ISO 날짜·시각 문자열 (JSON으로 주고받기 쉬움)
}

// 등록 폼 입력값: 서버가 정하는 id, userId(로그인 정보), createdAt은 뺀다
export type CreateMedicationInput = Omit<Medication, 'id' | 'userId' | 'createdAt'>;

// 수정 입력값: 바꿀 것만 보낸다
export type UpdateMedicationInput = Partial<CreateMedicationInput>;

// 값도 export 할 수 있어요 (타입과 달리 실행 때 남음)
export const MAX_DOSE_MG = 4000;
```
### 3) `shared/src/schedule.ts` (모듈 ④의 판별 유니온)
```ts
// 복용 스케줄 (모듈 ④의 판별 유니온). 필드는 3단계 설계에서 확정해요.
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
  startDate: string; // 'YYYY-MM-DD'
  endDate?: string; // 없으면 계속 복용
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
import { MAX_DOSE_MG } from '../../../shared/src/index.ts'; // 값은 일반 import

const input: CreateMedicationInput = { name: '타이레놀', doseMg: 500 };
// const bad: CreateMedicationInput = { id: 1, name: 'x', doseMg: 1 }; // ❌ id는 빠진 타입

const patch: UpdateMedicationInput = { memo: '식후' }; // 전부 선택이라 일부만 OK

// ── 자주 쓰는 유틸리티 타입 ──
type MedSummary = Pick<Medication, 'id' | 'name'>; // 골라내기
type FrozenMed = Readonly<Medication>; // 전부 readonly
type FullMed = Required<Medication>; // memo까지 필수
type Weekday = 'MON' | 'TUE' | 'WED' | 'THU' | 'FRI' | 'SAT' | 'SUN';
type CountByDay = Record<Weekday, number>; // 키 7개가 모두 있어야 함

const summary: MedSummary = { id: 1, name: input.name };
const counts: CountByDay = { MON: 3, TUE: 3, WED: 2, THU: 3, FRI: 3, SAT: 1, SUN: 0 };

function create(i: CreateMedicationInput, id: number): FrozenMed {
  if (i.doseMg > MAX_DOSE_MG) throw new Error('1회 용량이 너무 커요');
  return { ...i, id, userId: 1, createdAt: new Date().toISOString() };
}
const saved = create(input, 1);
// saved.name = '다른 약';  // ❌ Readonly

const full: FullMed = { ...saved, memo: saved.memo ?? '' };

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
