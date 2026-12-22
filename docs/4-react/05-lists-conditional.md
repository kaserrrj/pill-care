# 모듈 ⑤ 리스트·key·조건부 렌더링

## 목표
- 배열을 `map`으로 엘리먼트 목록으로 바꾸고, `filter`로 골라 그릴 수 있다
- **key**가 무엇이고 왜 데이터의 고유값을 써야 하는지 안다 (원리는 모듈 ⑥에서 더 깊이)
- 조건부 렌더링 세 가지(early return, `&&`, 삼항)를 상황에 맞게 고를 수 있다
- 결과물: **오늘 복용 체크 목록** `TodayDoseList` + 복용 일정 계산 `dosesOn`

## 건너뛰기 체크
1. `{list.length && <Badge />}`에서 목록이 비어 있으면 화면에 무엇이 보일까?
2. 목록 key로 배열 index를 쓰면 언제 문제가 될까?
3. "처리한 항목 숨기기"를 켰을 때 보여 줄 목록을 state로 따로 두면 어떤 문제가 생길까?

## 원리 1: 목록 = 데이터 배열을 엘리먼트 배열로 바꾸기
JSX의 `{ }`에 **엘리먼트 배열**을 넣으면 React가 차례로 그려요(모듈 ①). 그래서 목록은 "데이터 배열 → `map` → 엘리먼트 배열"이에요.
```mermaid
flowchart LR
  A["schedules<br/>(MedicationSchedule[])"] -->|"dosesOn(…, date)<br/>그날 먹을 항목 계산"| B["doses<br/>(PlannedDose[])"]
  B -->|"filter<br/>(숨기기 켜면)"| C["visible"]
  C -->|"map(d => &lt;li key={d.key}&gt;)"| D["&lt;li&gt; 엘리먼트 배열"]
  D --> E["&lt;ul&gt; 안에 그려짐"]
```
- `for`문은 JSX `{ }` 안에 못 쓰니까(문이라서) **`map`(식)** 을 써요. Java Stream의 `map → collect`와 같은 모양이에요.
- 데이터를 고르고(`filter`), 정렬하고(`sort`), 계산하는 건 **JSX 바깥**에서 끝내고, JSX 안에서는 `map`만 하는 게 읽기 쉬워요.

### 원리 2: key는 형제 사이의 이름표
목록이 다시 그려질 때 React는 **이전 목록과 새 목록의 항목을 짝지어야** 해요. 그래야 바뀐 항목만 고치고, 각 항목이 가진 state(입력값, 체크 상태)를 올바른 항목에 붙여 둘 수 있어요. 그 짝짓기 기준이 **key**예요.
```mermaid
flowchart LR
  subgraph OLD["이전 렌더링"]
    O1["key=12-08:00 오메가3"]
    O2["key=13-09:00 비타민D"]
  end
  subgraph NEW["새 렌더링 (맨 앞에 하나 추가)"]
    N0["key=14-08:00 아목시실린 (새로 생김)"]
    N1["key=12-08:00 오메가3"]
    N2["key=13-09:00 비타민D"]
  end
  O1 -.->|"같은 key → 같은 항목, 그대로 유지"| N1
  O2 -.->|"같은 key"| N2
```
- key 규칙: **① 형제 사이에서 유일**, **② 렌더링이 바뀌어도 같은 항목이면 같은 값**(안정적).
- 좋은 key: DB id, 또는 조합한 고유값(`${scheduleId}-${time}`). 이 자료의 `PlannedDose.key`가 그거예요.
- 나쁜 key: **index**(맨 앞에 추가·삭제·정렬하면 번호가 밀려서 엉뚱한 항목과 짝지어짐), **`Math.random()`**(매번 달라서 매번 새 항목으로 봄 → state 전부 초기화). index가 괜찮은 경우는 "절대 순서가 안 바뀌고 추가·삭제도 없는 고정 목록"뿐이에요.
- key는 **props로 전달되지 않아요.** React만 쓰는 특별한 속성이라 컴포넌트 안에서 `props.key`로 읽을 수 없어요. 필요하면 `id`를 따로 넘겨요.

index key가 실제로 어떻게 망가지는지는 모듈 ⑥에서 실험해요.

### 원리 3: 조건부 렌더링 세 가지
| 방법 | 언제 | 예 |
|---|---|---|
| **early return** | 컴포넌트 전체가 다른 모양일 때 (빈 목록, 로딩, 에러) | `if (doses.length === 0) return <p>없어요</p>;` |
| **`&&`** | 있을 때만 보이고, 없으면 아무것도 | `{allDone && <strong>다 드셨어요!</strong>}` |
| **삼항 `? :`** | 둘 중 하나 | `{status ? <span>✅</span> : <button>먹었어요</button>}` |

**`0 &&` 함정**: `&&`는 왼쪽이 거짓이면 **왼쪽 값 자체**를 돌려줘요. `false`·`null`은 안 그려지지만 **`0`은 그려져요**(모듈 ① 표). 그래서 `{count && ...}`는 count가 0일 때 화면에 `0`이 찍혀요. `{count > 0 && ...}`처럼 **비교식으로 boolean을** 만들어요.

**early return과 훅**: early return은 **모든 훅 호출보다 아래**에 있어야 해요. 모듈 ③의 "훅은 호출 순서로 구분"을 떠올려 보면, early return이 훅보다 위에 있으면 어떤 렌더링에선 훅이 덜 불려서 순서가 깨져요. 따라치기 코드에서 `useState` 두 줄이 `if (doses.length === 0) return`보다 위에 있는 이유예요.

### 원리 4: 화면에 보일 목록은 state가 아니라 계산
"처리한 항목 숨기기"를 켜면 목록이 줄어요. 줄어든 목록을 `visibleDoses` state로 따로 두고 싶어지는데, 그러면:
- 항목을 체크할 때마다 `statusByKey`와 `visibleDoses` **둘 다** 바꿔야 해요.
- 하나라도 빠뜨리면 "체크했는데 안 숨겨짐" 같은 버그가 생겨요.

대신 **원본 state(`statusByKey`, `hideDone`) + 원본 데이터(`doses`)** 에서 렌더링할 때마다 계산해요.
```tsx
const visible = hideDone ? doses.filter((d) => statusByKey[d.key] === undefined) : doses;
const doneCount = doses.filter((d) => statusByKey[d.key] === 'TAKEN').length;
```
```mermaid
flowchart LR
  S1["state: statusByKey"] --> V["렌더링 중 계산<br/>visible, doneCount"]
  S2["state: hideDone"] --> V
  P["props: doses"] --> V
  V --> UI["화면"]
```
이게 모듈 ④ 원리 4("계산할 수 있는 건 state로 두지 않는다")의 목록 버전이에요. 계산이 무거워지면 모듈 ⑫의 `useMemo`로 결과를 기억해 둘 수 있어요(먼저 측정하고).

### 덤: 계산 로직은 React 바깥에 (domain/)
`dosesOn`(그날 먹을 항목 계산)은 React를 전혀 import 하지 않는 **순수 TS 함수**로 `src/domain/`에 둬요.
- 2단계 점검 과제와 같은 함수라 TS 지식 그대로예요. 점검에서 만든 걸 가져와도 돼요.
- 화면과 분리돼 있으니 8단계 React Native 앱에서도 그대로 써요.
- 테스트하기 쉬워요(React 없이 입력 → 출력만 확인).

## 따라치기

### 1. 그날 먹을 항목 계산 `src/domain/doses.ts`
```ts
// "그날 먹어야 할 복용 항목" 계산. 화면과 상관없는 순수 TS 함수라 React 없이도 테스트할 수 있어요.
// (2단계 점검에서 만든 dosesOn이 있으면 그걸 써도 돼요)
import type { MealTiming, MedicationSchedule } from '@shared';

export interface PlannedDose {
  key: string; // 화면 목록의 key로 쓸 고유값: 스케줄ID + 시각
  scheduleId: number;
  medicationId: number;
  time: string; // 'HH:mm'
  mealTiming: MealTiming;
  doseQty: number; // 한 번에 몇 정
}

// 'YYYY-MM-DD' → 요일(0=일 ~ 6=토). 'T00:00:00'을 붙여야 로컬 자정으로 읽어요(모듈 ⑪)
function weekdayOf(date: string): number {
  return new Date(`${date}T00:00:00`).getDay();
}

function timesOf(s: MedicationSchedule, date: string): string[] {
  const sch = s.schedule;
  switch (sch.kind) {
    case 'DAILY':
      return sch.times;
    case 'WEEKLY':
      return sch.days.includes(weekdayOf(date)) ? [sch.time] : [];
    case 'INTERVAL': {
      // 단순화: 08:00부터 everyHours 간격으로, 그날 안에서만
      const result: string[] = [];
      for (let h = 8; h < 24; h += sch.everyHours) result.push(`${String(h).padStart(2, '0')}:00`);
      return result;
    }
    default: {
      const never: never = sch; // 새 kind가 추가되면 여기서 컴파일 에러
      return never;
    }
  }
}

export function dosesOn(schedules: MedicationSchedule[], date: string): PlannedDose[] {
  return schedules
    .filter((s) => s.startDate <= date && (s.endDate === undefined || date <= s.endDate)) // 'YYYY-MM-DD'는 문자열 비교로 순서 비교 가능
    .flatMap((s) =>
      timesOf(s, date).map((time) => ({
        key: `${s.id}-${time}`,
        scheduleId: s.id,
        medicationId: s.medicationId,
        time,
        mealTiming: s.mealTiming,
        doseQty: s.doseQty,
      })),
    )
    .sort((a, b) => a.time.localeCompare(b.time)); // 시각 순
}
```
- `PlannedDose`는 화면용 타입이라 `shared/`가 아니라 여기 둬요. 서버와 주고받지 않으니까요.
- `'YYYY-MM-DD'`는 자릿수가 고정이라 **문자열 비교 = 날짜 비교**예요(`'2027-01-04' <= '2027-01-06'`). 날짜 처리는 모듈 ⑪에서 제대로.
- `INTERVAL`은 "08:00부터 N시간마다 그날 안에서만"으로 단순화했어요. 3단계 설계에서 다르게 정했다면 그대로 바꿔요.

### 2. 오늘 복용 체크 목록 `src/components/TodayDoseList.tsx`
```tsx
// 모듈 ⑤ 오늘 복용 체크 목록: 리스트·key·조건부 렌더링
import { useState } from 'react';
import type { IntakeStatus, Medication } from '@shared';
import type { PlannedDose } from '../domain/doses.ts';
import { MealBadge } from './MealBadge.tsx';

interface TodayDoseListProps {
  doses: PlannedDose[];
  medications: Medication[];
}

export function TodayDoseList({ doses, medications }: TodayDoseListProps) {
  // 항목 key → 상태. 아직 체크 안 한 항목은 들어 있지 않음
  const [statusByKey, setStatusByKey] = useState<Record<string, IntakeStatus>>({});
  const [hideDone, setHideDone] = useState(false);

  // ── 조건부 렌더링 ①: 일찍 return ──
  if (doses.length === 0) {
    return <p className="empty">오늘은 먹을 약이 없어요 🎉</p>;
  }

  function mark(key: string, status: IntakeStatus) {
    setStatusByKey((prev) => ({ ...prev, [key]: status }));
  }

  // 화면에 보여 줄 목록은 state가 아니라 "계산"으로 (필터 결과를 state로 또 두지 않기)
  const visible = hideDone ? doses.filter((d) => statusByKey[d.key] === undefined) : doses;
  const doneCount = doses.filter((d) => statusByKey[d.key] === 'TAKEN').length;

  return (
    <section>
      <p>
        {doneCount} / {doses.length} 복용
        {/* ── 조건부 렌더링 ②: && (왼쪽이 true일 때만) ── */}
        {doneCount === doses.length && <strong> · 오늘 다 드셨어요!</strong>}
      </p>
      <label>
        <input type="checkbox" checked={hideDone} onChange={(e) => setHideDone(e.target.checked)} /> 처리한 항목 숨기기
      </label>

      <ul className="dose-list">
        {visible.map((d) => {
          const med = medications.find((m) => m.id === d.medicationId);
          const status = statusByKey[d.key];
          return (
            // key: 형제 사이에서 이 항목을 구별하는 이름표. 배열 index가 아니라 데이터의 고유값으로
            <li key={d.key} className={status ? `done ${status.toLowerCase()}` : undefined}>
              <span className="time">{d.time}</span> {med?.name ?? '(삭제된 약)'} {d.doseQty}정 <MealBadge timing={d.mealTiming} />
              {/* ── 조건부 렌더링 ③: 삼항 연산자 (둘 중 하나) ── */}
              {status ? (
                <span className="status">
                  {status === 'TAKEN' ? '✅ 먹음' : '⏭ 건너뜀'}{' '}
                  <button onClick={() => setStatusByKey(({ [d.key]: _removed, ...rest }) => rest)}>취소</button>
                </span>
              ) : (
                <span className="actions">
                  <button onClick={() => mark(d.key, 'TAKEN')}>먹었어요</button>
                  <button onClick={() => mark(d.key, 'SKIPPED')}>건너뛰기</button>
                </span>
              )}
            </li>
          );
        })}
      </ul>
    </section>
  );
}
```
읽는 포인트:
- `useState<Record<string, IntakeStatus>>({})`: 항목 key → 상태. 아직 체크 안 한 항목은 키가 없어요(`undefined`).
- `setStatusByKey(({ [d.key]: _removed, ...rest }) => rest)`: 객체에서 키 하나를 **빼고 나머지로 새 객체**를 만드는 구조 분해 문법이에요. `delete prev[key]`는 원본을 고치니까(모듈 ③ 불변성) 안 써요.
- `med?.name ?? '(삭제된 약)'`: 약을 못 찾으면 `undefined`라 대체 글자(2단계 ②의 `?.`, `??`).

### 3. 연습장 `src/lab/05-list.tsx`
```tsx
// 모듈 ⑤ 리스트 연습장: 예시 데이터로 오늘 목록 그리기
import { sampleMedications, sampleSchedules } from '../data/sample.ts';
import { dosesOn } from '../domain/doses.ts';
import { TodayDoseList } from '../components/TodayDoseList.tsx';

const DATE = '2027-01-06'; // 수요일: 비타민D(월·수·금)와 항생제(1/4~1/10)가 모두 나오는 날

export function ListLab() {
  const doses = dosesOn(sampleSchedules, DATE);
  return (
    <section>
      <h1>{DATE} 복용 체크</h1>
      <TodayDoseList doses={doses} medications={sampleMedications} />
      <h2>약이 없는 날</h2>
      <TodayDoseList doses={[]} medications={sampleMedications} />
    </section>
  );
}
```
`src/index.css`에 추가:
```css
/* 모듈 ⑤ 복용 목록 */
.dose-list {
  list-style: none;
  padding: 0;
}
.dose-list li {
  display: flex;
  gap: 8px;
  align-items: center;
  padding: 8px;
  border-bottom: 1px solid #eee;
}
.dose-list .time {
  font-variant-numeric: tabular-nums;
  font-weight: bold;
}
.dose-list .actions,
.dose-list .status {
  margin-left: auto;
}
.dose-list li.done {
  color: #888;
}
.dose-list li.taken {
  background: #eefaf3;
}
```
`App.tsx`에서 `ListLab`으로 바꿔 끼워요.

### 실행 결과 (실제 확인)
2027-01-06(수)은 타이레놀(매일 08·20시), 오메가3(매일 08시), 비타민D(월·수·금 09시), 아목시실린(1/4~1/10, 8시간마다)이 모두 나오는 날이에요.
```
2027-01-06 복용 체크
0 / 6 복용
☐ 처리한 항목 숨기기
08:00 타이레놀 1정   [식후]      먹었어요 건너뛰기
08:00 오메가3 2정    [식후]      먹었어요 건너뛰기
08:00 아목시실린 1정 [식전]      먹었어요 건너뛰기
09:00 비타민D 1정    [아무때나]  먹었어요 건너뛰기
16:00 아목시실린 1정 [식전]      먹었어요 건너뛰기
20:00 타이레놀 1정   [식후]      먹었어요 건너뛰기

약이 없는 날
오늘은 먹을 약이 없어요 🎉
```
| 한 것 | 결과 |
|---|---|
| 첫 줄 `먹었어요` | `1 / 6 복용`, 그 줄이 `✅ 먹음 취소`로 바뀌고 연한 초록 |
| 둘째 줄 `건너뛰기` | `⏭ 건너뜀 취소` (복용 수는 그대로 1) |
| `처리한 항목 숨기기` 체크 | 처리한 두 줄이 사라지고 4줄만 |
| `취소` | 다시 `먹었어요 건너뛰기` |
| 6개 다 `먹었어요` | `6 / 6 복용 · 오늘 다 드셨어요!` |

`TodayDoseList`를 두 번 썼는데(약 있는 날, 없는 날) 둘의 state는 따로예요(모듈 ③ 더 깊이 "자리마다 따로").

## 더 깊이 (선택 실습 `src/lab/05-deeper.tsx`)
> 보는 법: 파일을 만든 뒤 `App.tsx`에서 지금 연습장 대신 `ListDeeperLab`을 import 해서 보여 주세요(끝나면 원래대로).
```tsx
// 모듈 ⑤ 더 깊이: 조건부 렌더링 함정과 key 경고
const missed: string[] = [];
const meds = ['타이레놀', '오메가3', '타이레놀'];

export function ListDeeperLab() {
  return (
    <section>
      <h2>1. 0 && 함정</h2>
      {/* ❌ missed.length가 0이면 false가 아니라 0이 그려져요 */}
      <p>A: {missed.length && <span>놓친 약 {missed.length}개</span>}</p>
      {/* ✅ 비교식으로 boolean을 만들기 */}
      <p>B: {missed.length > 0 && <span>놓친 약 {missed.length}개</span>}</p>

      <h2>2. 중복 key</h2>
      <ul>
        {meds.map((m) => (
          <li key={m}>{m}</li> // '타이레놀'이 두 번 → 콘솔 경고
        ))}
      </ul>

      <h2>3. key 없는 목록</h2>
      <ul>
        {meds.map((m) => (
          <li>{m}</li> // key를 빼먹음 → 콘솔 경고 + 린트 경고
        ))}
      </ul>
    </section>
  );
}
```
실제 결과:
```
A: 0        ← 함정
B:          ← 아무것도 안 그려짐 (의도대로)
```
콘솔(빨간 에러로 나오지만 앱은 계속 돌아가요):
```
Encountered two children with the same key, `타이레놀`. Keys should be unique so that components maintain their identity across updates. Non-unique keys may cause children to be duplicated and/or omitted ...
Each child in a list should have a unique "key" prop. See https://react.dev/link/warning-keys ...
```
`npm run lint`:
```
warning react(jsx-key): Missing "key" prop for element in iterator.
```
- 중복 key는 린터가 못 잡아요(실행해 봐야 값이 같은지 아니까). **콘솔을 항상 열어 두는** 습관이 필요해요.
- 같은 약을 하루에 두 번 먹는 경우가 바로 "약 이름 key"가 중복되는 상황이에요. 그래서 `PlannedDose.key`를 `스케줄ID-시각`으로 만들었어요.

## 직접 해보기
과제마다 **상황 → 만들 것 → 순서 → 힌트 → 확인** 순서예요. 시작 코드의 `TODO`만 채우면 돼요. 정답은 맨 아래 **정답 보기**를 눌러야 보여요. 먼저 직접 해 보고 비교하세요.

### 과제 1. 아침·점심·저녁으로 묶기 (30분)
**상황**: 오늘 약을 시간대 제목 아래에 묶어서 보여 줘요. 항목이 없는 시간대는 제목도 안 보여요.

| 시각 | 시간대 |
|---|---|
| `00:00` ~ `11:59` | `아침` |
| `12:00` ~ `17:59` | `점심` |
| `18:00` ~ `23:59` | `저녁` |

2027-01-06 샘플 데이터의 기대 화면:
```text
아침  08:00 / 08:00 / 08:00 / 09:00
점심  16:00
저녁  20:00
```

**시작 코드** ① `src/domain/period.ts` (순수 함수라 `domain/`에)
```ts
// 모듈 ⑤ 직접 해보기: 시각 → 시간대 (React와 상관없는 순수 함수)
export type Period = '아침' | '점심' | '저녁';
export const PERIODS: Period[] = ['아침', '점심', '저녁'];

export function periodOf(time: string): Period {
  // TODO: '00:00'~'11:59' 아침, '12:00'~'17:59' 점심, 나머지 저녁
  console.log(time); // 다 만들면 이 줄은 지워요
  return '아침';
}
```
② `src/lab/tasks/05-task.tsx` (`App.tsx`에서 `Task05`를 보여 주세요)
```tsx
// 모듈 ⑤ 직접 해보기: 시간대별 묶음
import type { PlannedDose } from '../../domain/doses.ts';
import { dosesOn } from '../../domain/doses.ts';
import { sampleSchedules } from '../../data/sample.ts';

import { PERIODS } from '../../domain/period.ts';

// ── 2단계: 묶어서 그리기 ──
function GroupedDoses({ doses }: { doses: PlannedDose[] }) {
  // TODO: PERIODS를 map → 그 시간대의 doses를 filter → 비어 있으면 제목도 안 그리기
  console.log(PERIODS); // 다 만들면 이 줄은 지워요
  return (
    <ul>
      {doses.map((d) => (
        <li key={d.key}>{d.time}</li>
      ))}
    </ul>
  );
}

export function Task05() {
  return <GroupedDoses doses={dosesOn(sampleSchedules, '2027-01-06')} />;
}
```

**순서**
1. `periodOf` 완성
2. `GroupedDoses`에서 `PERIODS.map`으로 시간대마다 제목 + 목록
3. 그 안에서 `doses.filter`로 이 시간대 것만, 0개면 `null`
4. `console.log` 줄 지우기

**힌트**
- `HH:mm` 문자열은 자릿수가 같아서 **문자열 비교**(`'08:00' < '12:00'`)가 곧 시간 비교예요.
- `map` 안에서 변수를 쓰려면 화살표 함수 본문을 `{ …; return …; }`로.
- `map`이 두 번이니 key도 두 군데: 바깥은 시간대 이름, 안쪽은 `d.key`.

<details><summary>정답 보기</summary>

```ts
// src/domain/period.ts
export function periodOf(time: string): Period {
  if (time < '12:00') return '아침';
  if (time < '18:00') return '점심';
  return '저녁';
}
```
```tsx
// src/lab/tasks/05-task.tsx (import에 periodOf 추가)
import { PERIODS, periodOf } from '../../domain/period.ts';

function GroupedDoses({ doses }: { doses: PlannedDose[] }) {
  return (
    <div>
      {PERIODS.map((period) => {
        const items = doses.filter((d) => periodOf(d.time) === period);
        if (items.length === 0) return null; // 비어 있으면 제목도 안 그림
        return (
          <section key={period}>
            <h3>{period}</h3>
            <ul>
              {items.map((d) => (
                <li key={d.key}>{d.time}</li>
              ))}
            </ul>
          </section>
        );
      })}
    </div>
  );
}
```
</details>

**확인**: 화면이 기대 화면과 같고, 콘솔에 key 경고가 없으면 성공. (더 해 보기: 샘플에서 16:00을 지우면 `점심` 제목이 사라지나요?)

### 과제 2. 남은 것 모두 먹음 (20분)
**상황**: 아직 **처리 안 한 것만** 한 번에 `먹음`으로 바꾸는 버튼을 `TodayDoseList` 위에 둬요.

| 지금 | 버튼 누른 뒤 |
|---|---|
| 08:00 타이레놀 `건너뜀`, 나머지 미처리 | 타이레놀은 `건너뜀` 그대로, 나머지 전부 `먹음` |
| 전부 처리됨 | 버튼 **안 보임** |

**순서**
1. 처리 안 한 항목을 고르는 식 (숨기기 체크와 같은 조건)
2. 0개면 버튼을 안 그림
3. 누르면 `statusByKey`를 **새 객체**로 만들어 저장

**힌트**
- 조건: `statusByKey[d.key] === undefined`.
- 갱신 함수 안에서 `{ ...prev }`로 복사하고 복사본에 넣어요. 원본 `prev`는 그대로라 괜찮아요.

<details><summary>정답 보기</summary>

```tsx
// const doneCount = … 아래
const pending = doses.filter((d) => statusByKey[d.key] === undefined);

function markAll() {
  setStatusByKey((prev) => {
    const next = { ...prev };
    for (const d of pending) next[d.key] = 'TAKEN';
    return next;
  });
}

// return 안, <label> 위
{pending.length > 0 && <button onClick={markAll}>모두 먹음</button>}
```
</details>

**확인**: 하나 `건너뛰기` → `모두 먹음` → 그 하나만 `건너뜀`이고 버튼이 사라지면 성공.

### 생각해 보기 (선택)
`건너뛰기` 이유(`부작용`, `깜빡함`, `기타`)도 남기려면, 지금 상태 `Record<string, IntakeStatus>`를 어떤 타입으로 바꿔야 할까요? 타입만 적어 보세요.

<details><summary>정답 예시 (답은 하나가 아니에요)</summary>

```ts
type SkipReason = '부작용' | '깜빡함' | '기타';
type DoseState =
  | { status: 'TAKEN' }
  | { status: 'SKIPPED'; reason: SkipReason };
type StatusByKey = Record<string, DoseState>;
```
판별 유니온으로 "건너뛸 때만 이유가 있다"를 타입이 보장해요(2단계 ⑥의 `IntakeRecord`와 같은 방법).
</details>

## 자주 막히는 곳
- **화면에 `0`이 혼자 찍힘** → `{n && ...}` 함정. `{n > 0 && ...}`.
- **`Each child in a list should have a unique "key" prop`** → key를 `map`이 돌려주는 **가장 바깥 요소**에 달아야 해요. 안쪽 `<span>`에 달면 소용없어요. Fragment로 감쌌다면 `<Fragment key={...}>`(짧은 `<>`에는 key를 못 달아요).
- **`Rendered fewer hooks than expected`** → early return이 `useState`보다 위에 있어요. 훅을 전부 위로.
- **체크한 상태가 엉뚱한 줄로 옮겨감** → key가 index이거나 중복이에요. 모듈 ⑥에서 원리를 봐요.
- **`sort()`로 정렬했더니 원본 props가 바뀜** → `sort`는 원본을 고쳐요. `filter`/`map` 뒤에 쓰면 이미 새 배열이라 괜찮고, 아니면 `toSorted()`.

## 체크포인트
- [ ] 2027-01-06 목록 6개가 시각 순으로 나오고, 체크·건너뛰기·취소·숨기기가 된다
- [ ] key에 index·random을 쓰면 안 되는 이유를 말할 수 있다
- [ ] `0 &&` 함정을 설명하고 고칠 수 있다
- [ ] 보이는 목록을 state로 두지 않은 이유를 말할 수 있다
- [ ] 커밋: `feat(frontend): 오늘 복용 체크 목록`

## 링크 (2026-12-21 확인)
- 리스트 렌더링: https://ko.react.dev/learn/rendering-lists
- 조건부 렌더링: https://ko.react.dev/learn/conditional-rendering
- State 구조 선택하기 (중복·파생 state 피하기): https://ko.react.dev/learn/choosing-the-state-structure
- Fragment에 key 달기: https://ko.react.dev/reference/react/Fragment
- 🎥 공식 영상 중 이 주제만 다룬 것은 찾지 못했어요. 위 문서의 예제 샌드박스(페이지 안에서 바로 실행)로 대신해요.

## 학습 기록 틀
- **저장 파일**: `docs/study-log/4-react.md`
- **파일 안 제목**: `### ⑤ 리스트·key·조건부 렌더링`
- 커밋 메시지 예: `docs: 4단계 ⑤ 학습 기록`
```markdown
### ⑤ 리스트·key·조건부 렌더링
- key가 하는 일 (내 말로):
- 조건부 렌더링 세 가지와 언제 쓰나:
- state로 두지 않고 계산한 값:
- 막혔던 점과 해결:
```
