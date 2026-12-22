# 모듈 ⑨ 상태 끌어올리기·useReducer·Context

## 목표
- 두 컴포넌트가 같은 state를 써야 할 때 **공통 부모로 끌어올릴** 수 있다
- 상태 변경 규칙이 여러 개면 **useReducer**로 한 곳에 모을 수 있다
- 멀리 있는 컴포넌트에 값을 내려 줄 때 **Context**를 쓸 수 있고, 남용하면 안 되는 이유를 안다
- "이 state를 어디에 둘까"를 흐름도로 판단할 수 있다
- 결과물: 복용 체크를 **서버에 저장**하는 오늘 화면, 요약 컴포넌트 `TodaySummary`

## 건너뛰기 체크
1. 목록(`TodayDoseList`)과 요약(`TodaySummary`)이 같은 체크 상태를 보여야 한다. state를 어디에 둬야 할까?
2. `dispatch({ type: 'marked', ... })`와 `setStatusByKey({...})`의 차이는 뭘까?
3. 로그인 사용자 정보를 10단계 아래 컴포넌트까지 props로 넘기는 대신 쓸 수 있는 방법은?

## 원리 1: 상태 끌어올리기 — 진실의 원천은 하나
모듈 ⑤에서 체크 상태(`statusByKey`)는 `TodayDoseList` **안**에 있었어요. 이제 위쪽에 "오늘 3 / 6 복용 (50%)" 요약을 따로 보여 주려면, 요약 컴포넌트도 같은 상태가 필요해요. 그런데 형제끼리는 props를 주고받을 수 없어요(모듈 ②: 위→아래만).
```mermaid
flowchart TB
  subgraph BEFORE["⑤: 목록이 상태를 가짐"]
    P1["TodayPage"] --> L1["TodayDoseList<br/>state: statusByKey"]
    P1 --> S1["TodaySummary<br/>❓ 상태를 볼 방법 없음"]
  end
  subgraph AFTER["⑨: 공통 부모로 끌어올림"]
    P2["TodayBoard<br/>state: statusByKey"] -->|"statusByKey, onMark, onUndo"| L2["TodayDoseList<br/>(props로 받고 요청만)"]
    P2 -->|"statusByKey"| S2["TodaySummary"]
    L2 -.->|"onMark(dose, 'TAKEN') 호출"| P2
  end
```
방법은 3단계예요.
1. 자식에서 state를 **지운다**.
2. 공통 부모에 state를 **만든다**.
3. 부모가 자식에게 **값(props)과 바꾸는 함수(콜백 props)** 를 내려 준다.

이제 `statusByKey`의 주인은 한 곳(`TodayBoard`)뿐이에요. 이걸 **진실의 원천(single source of truth)** 이라고 해요. 목록과 요약이 서로 다른 값을 보여 줄 수가 없어요.

`TodayDoseList`는 상태를 props로 받고 바꿀 때 부모에게 요청만 해요. 이런 컴포넌트를 **제어되는(controlled) 컴포넌트**라고 해요(모듈 ④의 제어 입력과 같은 뜻). 반대로 "처리한 항목 숨기기"는 목록만 쓰는 화면 상태라 목록 안에 그대로 둬요. **필요한 만큼만** 끌어올려요.

### 원리 2: useReducer — "무슨 일이 일어났나"만 알리기
상태를 바꾸는 방법이 여러 가지(체크, 취소, 서버 값으로 초기화)가 되면 `setStatusByKey(...)` 코드가 핸들러마다 흩어져요. useReducer는 **바꾸는 규칙을 한 함수(reducer)에 모아요.**
```mermaid
flowchart LR
  H["이벤트 핸들러<br/>handleMark"] -->|"dispatch({ type: 'marked', key, status })<br/>'무슨 일이 일어났다'"| R["reducer(state, action)<br/>'그러면 상태는 이렇게 된다'"]
  S["현재 state"] --> R
  R -->|"새 state"| N["다시 렌더링"]
```
| | useState | useReducer |
|---|---|---|
| 핸들러가 하는 일 | **어떻게** 바꿀지 직접 계산 | **무슨 일**이 일어났는지만 알림(action) |
| 바꾸는 규칙 위치 | 핸들러마다 흩어짐 | reducer 함수 한 곳 |
| 테스트 | 컴포넌트를 띄워야 함 | reducer는 **순수 함수**라 입력→출력만 확인 (더 깊이 실습) |
| 어울리는 곳 | 값 하나, 단순 토글 | 바꾸는 방법이 여러 개, 다음 상태가 이전 상태에 많이 기댐 |

- reducer 규칙: **순수 함수**(모듈 ②). 이전 state를 고치지 않고 새 객체를 돌려줘요(모듈 ③). 서버 요청 같은 부수 효과는 reducer 밖(핸들러)에서.
- action은 **판별 유니온**(2단계 ④)으로 적어서 `switch (action.type)`에서 타입이 좁혀지고, `never` 검사로 빠뜨린 경우를 잡아요.
- Java로 치면 "커맨드 객체를 받아 상태를 바꾸는 한 메서드"예요. Redux도 같은 생각이에요.

### 원리 3: Context — 멀리 있는 자손에게 바로 전달
로그인 사용자, 화면 테마, 언어처럼 **앱 곳곳에서 쓰는 값**을 props로 전달하면, 중간 컴포넌트들이 쓰지도 않는 props를 계속 넘겨야 해요(**props drilling**).
```mermaid
flowchart TB
  subgraph DRILL["props drilling"]
    A1["App (user)"] -->|"user"| B1["Layout"] -->|"user"| C1["TodayPage"] -->|"user"| D1["TodayBoard"] -->|"user"| E1["TodaySummary ← 여기서만 씀"]
  end
  subgraph CTX["Context"]
    A2["App<br/>&lt;CurrentUserProvider user={...}&gt;"] --> B2["Layout"] --> C2["TodayPage"] --> D2["TodayBoard"] --> E2["TodaySummary<br/>useCurrentUser()"]
    A2 -.->|"Context로 바로"| E2
  end
```
세 단계로 써요.
1. **만들기**: `createContext<CurrentUser | null>(null)` — 기본값(Provider 밖에서 꺼낼 때).
2. **제공하기**: `<CurrentUserContext value={user}>...</CurrentUserContext>` — 이 아래 트리 전체가 받을 수 있어요. (React 19부터 `.Provider` 없이 Context를 바로 써요. 옛 자료의 `<X.Provider value>`와 같아요.)
3. **꺼내 쓰기**: `use(CurrentUserContext)` 또는 `useContext(CurrentUserContext)` — 가장 가까운 위쪽 Provider의 값.

주의할 점:
- Context 값이 바뀌면 그 Context를 꺼내 쓰는 **모든 컴포넌트가 다시 렌더링**돼요. 자주 바뀌는 값(입력 중인 글자, 체크 상태)을 Context에 넣으면 넓은 범위가 계속 다시 그려져요.
- 데이터의 흐름이 props처럼 눈에 보이지 않아서, 남용하면 "이 값이 어디서 왔지?"를 추적하기 어려워져요.
- 그래서 **잘 안 바뀌고 넓게 쓰이는 값**(로그인 사용자, 테마, 언어)에만 써요. 서버 데이터는 모듈 ⑩의 캐시 라이브러리가 더 잘 맞아요.

Spring으로 치면 `SecurityContextHolder`(어디서든 현재 사용자를 꺼냄)와 비슷한 역할이에요. 다만 React Context는 **트리 범위**라서, Provider 아래에서만 보이고 Provider를 여러 개 겹치면 가까운 것이 이겨요.

### 원리 4: 이 state를 어디에 둘까 (판단 흐름도)
```mermaid
flowchart TD
  Q0{"서버에서 온 데이터인가?<br/>(약 목록, 복용 기록)"} -->|"예"| A0["서버 상태 캐시<br/>TanStack Query (모듈 ⑩)"]
  Q0 -->|"아니오"| Q1{"다른 값에서<br/>계산할 수 있나?"}
  Q1 -->|"예"| A1["state 아님<br/>렌더링 중 계산 (④⑤)"]
  Q1 -->|"아니오"| Q2{"한 컴포넌트만 쓰나?"}
  Q2 -->|"예"| A2["그 컴포넌트의 useState<br/>(숨기기 체크, 입력값)"]
  Q2 -->|"아니오"| Q3{"가까운 형제·자식끼리?"}
  Q3 -->|"예"| A3["공통 부모로 끌어올리기<br/>(statusByKey)"]
  Q3 -->|"아니오, 앱 곳곳에서"| Q4{"자주 바뀌나?"}
  Q4 -->|"거의 안 바뀜"| A4["Context<br/>(로그인 사용자, 테마)"]
  Q4 -->|"자주 바뀜"| A5["끌어올리기 + props,<br/>또는 상태 관리 라이브러리<br/>(이 단계 범위 밖)"]
```
| 이 앱의 값 | 위치 | 이유 |
|---|---|---|
| 약 목록·스케줄·복용 기록 | 서버 (⑨: 불러와서 props, ⑩: Query 캐시) | 원본은 서버 DB |
| 오늘 체크 상태 | `TodayBoard`의 reducer | 목록·요약이 같이 씀 |
| 처리한 항목 숨기기 | `TodayDoseList`의 useState | 목록만 씀 |
| 달성률, 보이는 목록 | 계산 | 다른 값에서 나옴 |
| 로그인 사용자 | Context | 앱 곳곳, 거의 안 바뀜 |

### 덤: 낙관적 업데이트
체크 버튼을 누르면 서버 저장(0.5초)을 기다리지 않고 **화면부터 바꾸고**, 저장이 실패하면 **되돌려요**. 사용자는 기다림을 못 느끼고, 실패하면 알 수 있어요.
```mermaid
sequenceDiagram
  participant U as 사용자
  participant B as TodayBoard
  participant S as 서버
  U->>B: 먹었어요 클릭
  B->>B: dispatch(marked) → 화면 즉시 ✅
  B->>S: saveIntake(...)
  alt 성공
    S-->>B: OK (화면 그대로)
  else 실패
    S-->>B: 에러
    B->>B: dispatch(undone) → 되돌림 + 에러 메시지
  end
```

## 따라치기

### 0. 정리
모듈 ⑤의 `src/lab/05-list.tsx`는 이번에 `TodayDoseList`의 props가 바뀌어서 타입 에러가 나요. 역할이 오늘 화면으로 넘어갔으니 지워요.
```bash
git rm src/lab/05-list.tsx
```

### 1. reducer `src/domain/intakeReducer.ts`
```ts
// 모듈 ⑨ 오늘 복용 상태를 바꾸는 규칙을 한 곳에 모은 reducer
import type { IntakeRecord, IntakeStatus } from '@shared';

// 상태: 복용 항목 key('스케줄ID-HH:mm') → 상태
export type StatusByKey = Record<string, IntakeStatus>;

// 일어날 수 있는 일(액션) 목록. 판별 유니온이라 type으로 좁혀져요
export type IntakeAction =
  | { type: 'marked'; key: string; status: IntakeStatus }
  | { type: 'undone'; key: string }
  | { type: 'reset'; records: IntakeRecord[] };

// 서버 기록 → 화면용 상태 (useReducer의 세 번째 인자 init 함수로도 씀)
export function fromRecords(records: IntakeRecord[]): StatusByKey {
  const result: StatusByKey = {};
  for (const r of records) result[`${r.scheduleId}-${r.scheduledAt.slice(11, 16)}`] = r.status;
  return result;
}

// reducer = (지금 상태, 일어난 일) → 다음 상태. 순수 함수: 새 객체를 돌려주고 기존 것은 안 바꿈
export function intakeReducer(state: StatusByKey, action: IntakeAction): StatusByKey {
  switch (action.type) {
    case 'marked':
      return { ...state, [action.key]: action.status };
    case 'undone': {
      const { [action.key]: _removed, ...rest } = state;
      return rest;
    }
    case 'reset':
      return fromRecords(action.records);
    default: {
      const never: never = action;
      return never;
    }
  }
}
```
- `fromRecords`: 서버의 `IntakeRecord[]`(scheduledAt이 ISO 문자열)를 화면용 `'스케줄ID-HH:mm'` 키로 바꿔요. `slice(11, 16)`은 `'2027-01-11T08:00:00+09:00'`에서 `08:00`을 잘라내요.
- `React`를 import 하지 않는 순수 TS라 `domain/`에 둬요.

### 2. Context 세 파일
Fast Refresh(저장하면 state를 유지한 채 바꿔 끼우는 기능)는 **컴포넌트만 export 하는 파일**에서 잘 동작해요. 그래서 Context 객체, Provider 컴포넌트, 꺼내 쓰는 훅을 파일로 나눠요(한 파일에 두면 Oxlint가 `only-export-components` 경고를 내요).

`src/context/CurrentUserContext.ts`
```ts
// 모듈 ⑨ 로그인한 사용자 정보를 앱 어디서나 꺼내 쓰게 하는 Context
// (컴포넌트가 아닌 것만 있는 파일: Fast Refresh 규칙 때문에 Provider 컴포넌트와 파일을 나눠요)
import { createContext } from 'react';

export interface CurrentUser {
  id: number;
  nickname: string;
}

// 1) 만들기: Provider 바깥에서 꺼내면 기본값 null
export const CurrentUserContext = createContext<CurrentUser | null>(null);
```
`src/context/CurrentUserProvider.tsx`
```tsx
import type { ReactNode } from 'react';
import { CurrentUserContext, type CurrentUser } from './CurrentUserContext.ts';

// 2) 제공하기: 이 컴포넌트 아래 트리 전체가 value를 받을 수 있음
export function CurrentUserProvider({ user, children }: { user: CurrentUser; children: ReactNode }) {
  return <CurrentUserContext value={user}>{children}</CurrentUserContext>; // React 19부터 .Provider 없이 바로
}
```
`src/hooks/useCurrentUser.ts`
```ts
import { use } from 'react';
import { CurrentUserContext, type CurrentUser } from '../context/CurrentUserContext.ts';

// 3) 꺼내 쓰기: 커스텀 훅으로 감싸 null 검사를 한 곳에서
export function useCurrentUser(): CurrentUser {
  const user = use(CurrentUserContext); // useContext(CurrentUserContext)와 같음
  if (user === null) throw new Error('CurrentUserProvider 안에서만 쓸 수 있어요');
  return user;
}
```
`use`는 React 19에 생긴 API로, `useContext`와 같은 일을 하면서 조건문 안에서도 부를 수 있어요(훅 규칙의 예외). 이 자료에선 습관대로 최상위에서 불러요.

### 3. 오늘 데이터 훅에 복용 기록 추가 `src/hooks/useTodayData.ts`
오늘 이미 저장된 기록도 같이 불러와야 새로고침해도 체크가 남아요(가짜 서버는 메모리라 **페이지 새로고침**하면 초기화되지만, 다른 화면에 갔다 오는 건 유지돼요).
```ts
// 커스텀 훅: 오늘 화면에 필요한 데이터(약, 스케줄, 오늘 복용 기록)를 불러오기
import { useEffect, useState } from 'react';
import type { IntakeRecord, Medication, MedicationSchedule } from '@shared';
import { getIntakes, getMedications, getSchedules } from '../api/api.ts';

export interface TodayData {
  medications: Medication[];
  schedules: MedicationSchedule[];
  intakes: IntakeRecord[];
}

type LoadState<T> = { status: 'loading' } | { status: 'error'; message: string } | { status: 'success'; data: T };

export function useTodayData(date: string): LoadState<TodayData> & { reload: () => void } {
  const [state, setState] = useState<LoadState<TodayData>>({ status: 'loading' });
  const [version, setVersion] = useState(0);

  useEffect(() => {
    let ignore = false;
    Promise.all([getMedications(), getSchedules(), getIntakes(date, date)]).then(
      ([medications, schedules, intakes]) => {
        if (!ignore) setState({ status: 'success', data: { medications, schedules, intakes } });
      },
      (e: unknown) => {
        if (!ignore) setState({ status: 'error', message: e instanceof Error ? e.message : String(e) });
      },
    );
    return () => {
      ignore = true;
    };
  }, [date, version]);

  const reload = () => {
    setState({ status: 'loading' });
    setVersion((v) => v + 1);
  };

  return { ...state, reload };
}
```

### 4. 상태를 내보낸 목록 `src/components/TodayDoseList.tsx`
```tsx
// 모듈 ⑨ 오늘 복용 체크 목록: 상태를 부모로 올린 뒤의 모습 (props로 받고, 바꿀 땐 부모에게 알림)
import { useState } from 'react';
import type { IntakeStatus, Medication } from '@shared';
import type { PlannedDose } from '../domain/doses.ts';
import type { StatusByKey } from '../domain/intakeReducer.ts';
import { MealBadge } from './MealBadge.tsx';

interface TodayDoseListProps {
  doses: PlannedDose[];
  medications: Medication[];
  statusByKey: StatusByKey; // ⑤에선 자기 state였던 것 → 이제 부모가 내려 줌
  onMark: (dose: PlannedDose, status: IntakeStatus) => void; // 바꾸고 싶으면 부모에게 요청
  onUndo: (dose: PlannedDose) => void;
  nowHHmm?: string;
}

export function TodayDoseList({ doses, medications, statusByKey, onMark, onUndo, nowHHmm }: TodayDoseListProps) {
  // "처리한 항목 숨기기"는 이 목록만 쓰는 화면 상태라 여기 그대로 둬요
  const [hideDone, setHideDone] = useState(false);

  if (doses.length === 0) {
    return <p className="empty">오늘은 먹을 약이 없어요 🎉</p>;
  }

  const visible = hideDone ? doses.filter((d) => statusByKey[d.key] === undefined) : doses;

  return (
    <section>
      <label>
        <input type="checkbox" checked={hideDone} onChange={(e) => setHideDone(e.target.checked)} /> 처리한 항목 숨기기
      </label>
      <ul className="dose-list">
        {visible.map((d) => {
          const med = medications.find((m) => m.id === d.medicationId);
          const status = statusByKey[d.key];
          const isDue = !status && nowHHmm !== undefined && d.time <= nowHHmm;
          return (
            <li key={d.key} className={status ? `done ${status.toLowerCase()}` : undefined}>
              <span className="time">{d.time}</span> {med?.name ?? '(삭제된 약)'} {d.doseQty}정 <MealBadge timing={d.mealTiming} />
              {isDue && <strong className="due">지금 드세요</strong>}
              {status ? (
                <span className="status">
                  {status === 'TAKEN' ? '✅ 먹음' : status === 'SKIPPED' ? '⏭ 건너뜀' : '❌ 놓침'}{' '}
                  <button onClick={() => onUndo(d)}>취소</button>
                </span>
              ) : (
                <span className="actions">
                  <button onClick={() => onMark(d, 'TAKEN')}>먹었어요</button>
                  <button onClick={() => onMark(d, 'SKIPPED')}>건너뛰기</button>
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
⑧ 버전과 비교: `statusByKey` state·`mark` 함수·요약 문구가 **빠지고**, props `statusByKey`·`onMark`·`onUndo`가 **생겼어요**.

### 5. 요약 컴포넌트 `src/components/TodaySummary.tsx`
```tsx
// 모듈 ⑨ 목록과 "형제"인 요약 컴포넌트. 같은 상태가 필요해서 상태를 공통 부모로 올렸어요
import type { PlannedDose } from '../domain/doses.ts';
import type { StatusByKey } from '../domain/intakeReducer.ts';
import { useCurrentUser } from '../hooks/useCurrentUser.ts';

export function TodaySummary({ doses, statusByKey }: { doses: PlannedDose[]; statusByKey: StatusByKey }) {
  const user = useCurrentUser(); // props로 안 받아도 Context에서 바로 꺼냄
  const taken = doses.filter((d) => statusByKey[d.key] === 'TAKEN').length;
  const rate = doses.length === 0 ? 100 : Math.round((taken / doses.length) * 100);
  return (
    <p className="summary">
      {user.nickname}님, 오늘 {taken} / {doses.length} 복용 ({rate}%)
      {doses.length > 0 && taken === doses.length && <strong> · 오늘 다 드셨어요!</strong>}
    </p>
  );
}
```

### 6. 상태를 가진 부모 `src/pages/TodayPage.tsx`
```tsx
// 모듈 ⑨ 오늘 복용 화면: 상태는 여기(공통 부모)에, 규칙은 reducer에
import { useReducer, useState } from 'react';
import type { IntakeStatus } from '@shared';
import { deleteIntake, saveIntake } from '../api/api.ts';
import { toDateString } from '../api/fakeServer.ts';
import { dosesOn, type PlannedDose } from '../domain/doses.ts';
import { fromRecords, intakeReducer } from '../domain/intakeReducer.ts';
import { TodayDoseList } from '../components/TodayDoseList.tsx';
import { TodaySummary } from '../components/TodaySummary.tsx';
import { useTodayData, type TodayData } from '../hooks/useTodayData.ts';
import { useNow } from '../hooks/useNow.ts';

export function TodayPage() {
  const [date] = useState(() => toDateString(new Date()));
  const today = useTodayData(date);

  if (today.status === 'loading') return <p>불러오는 중…</p>;
  if (today.status === 'error')
    return (
      <p className="error">
        불러오기 실패: {today.message} <button onClick={today.reload}>다시 시도</button>
      </p>
    );
  // 데이터가 준비된 뒤에만 보드를 그려요. key={date}: 날짜가 바뀌면 보드 state를 새로 시작
  return <TodayBoard key={date} date={date} data={today.data} />;
}

function TodayBoard({ date, data }: { date: string; data: TodayData }) {
  // useReducer(reducer, 초기 인자, init 함수): 처음 한 번 fromRecords(data.intakes)로 초기 상태를 만듦
  const [statusByKey, dispatch] = useReducer(intakeReducer, data.intakes, fromRecords);
  const [saveError, setSaveError] = useState<string | null>(null);
  const nowHHmm = useNow(30_000).toTimeString().slice(0, 5);
  const doses = dosesOn(data.schedules, date);

  // 낙관적 업데이트: 화면부터 바꾸고 서버에 저장. 실패하면 되돌림
  async function handleMark(dose: PlannedDose, status: IntakeStatus) {
    dispatch({ type: 'marked', key: dose.key, status });
    setSaveError(null);
    try {
      await saveIntake(dose.scheduleId, date, dose.time, status);
    } catch {
      dispatch({ type: 'undone', key: dose.key });
      setSaveError('저장하지 못했어요. 다시 눌러 주세요.');
    }
  }

  async function handleUndo(dose: PlannedDose) {
    const before = statusByKey[dose.key];
    dispatch({ type: 'undone', key: dose.key });
    try {
      await deleteIntake(dose.scheduleId, date, dose.time);
    } catch {
      if (before) dispatch({ type: 'marked', key: dose.key, status: before });
      setSaveError('취소하지 못했어요.');
    }
  }

  return (
    <section>
      <h1>
        {date} 오늘 복용 <small>(지금 {nowHHmm})</small>
      </h1>
      <TodaySummary doses={doses} statusByKey={statusByKey} />
      {saveError && <p className="error">{saveError}</p>}
      <TodayDoseList
        doses={doses}
        medications={data.medications}
        statusByKey={statusByKey}
        onMark={handleMark}
        onUndo={handleUndo}
        nowHHmm={nowHHmm}
      />
    </section>
  );
}
```
읽는 포인트:
- **화면을 둘로 나눴어요.** `TodayPage`는 불러오기만, `TodayBoard`는 데이터가 준비된 뒤의 화면. 이렇게 하면 `useReducer`의 초기값을 **불러온 데이터로** 만들 수 있어요(불러오기 전엔 TodayBoard가 아예 없으니까).
- `useReducer(intakeReducer, data.intakes, fromRecords)`: 세 번째 인자 init 함수 → 첫 렌더링에 `fromRecords(data.intakes)`로 초기 상태(모듈 ③의 초기값 함수와 같은 생각).
- `key={date}`: 날짜가 바뀌면 보드를 새로 시작(모듈 ⑥ 더 깊이). effect로 "날짜 바뀌면 reducer 초기화"를 할 필요가 없어요.
- `handleMark`의 `dispatch → await save → 실패 시 dispatch(undone)`: 낙관적 업데이트.

### 7. `src/App.tsx`
```tsx
import { CurrentUserProvider } from './context/CurrentUserProvider.tsx';
import { TodayPage } from './pages/TodayPage.tsx';

// 로그인은 6단계에서. 지금은 가짜 사용자로 감싸 둬요
const DEMO_USER = { id: 1, nickname: '나' };

export default function App() {
  return (
    <CurrentUserProvider user={DEMO_USER}>
      <TodayPage />
    </CurrentUserProvider>
  );
}
```

### 실행 결과 (실제 확인)
```
2026-12-21 오늘 복용 (지금 08:00)
나님, 오늘 0 / 2 복용 (0%)
☐ 처리한 항목 숨기기
08:00 오메가3 2정 [식후] 지금 드세요   먹었어요 건너뛰기
09:00 비타민D 1정 [아무때나]           먹었어요 건너뛰기
```
| 한 것 | 결과 |
|---|---|
| 첫 줄 `먹었어요` | **즉시** 요약 `1 / 2 복용 (50%)` + 목록 `✅ 먹음 취소` (서버 응답 전) |
| 둘째 줄 `건너뛰기` | `⏭ 건너뜀 취소`, 요약은 그대로 1/2 |
| 둘째 줄 `취소` | 다시 `먹었어요 건너뛰기` |
| `failRate: 1`로 바꾸고 `먹었어요` | 잠깐 ✅ → 0.5초 뒤 되돌아가고 `저장하지 못했어요. 다시 눌러 주세요.` |

목록과 요약이 **항상 같은 숫자**를 보여 주는 걸 확인해요. 진실의 원천이 하나라서요.

## 더 깊이 (선택 실습 `src/lab/09-reducer.test.ts`)
reducer는 React 없이 테스트할 수 있어요. 2단계처럼 Node로 바로 실행해요.
```ts
// 모듈 ⑨ 더 깊이: reducer는 순수 함수라 React 없이 테스트할 수 있어요
// 실행: node src/lab/09-reducer.test.ts   (frontend 폴더에서. Node가 타입만 지우고 실행)
import { fromRecords, intakeReducer, type StatusByKey } from '../domain/intakeReducer.ts';

// 아주 작은 검사 도우미 (6단계에서 JUnit처럼 진짜 테스트 도구를 써요)
function expectEqual(name: string, actual: unknown, expected: unknown) {
  const ok = JSON.stringify(actual) === JSON.stringify(expected);
  console.log(`${ok ? '✅' : '❌'} ${name}`, ok ? '' : { actual, expected });
}

const start: StatusByKey = {};

// 1. 체크하면 그 key에 상태가 생김
const s1 = intakeReducer(start, { type: 'marked', key: '12-08:00', status: 'TAKEN' });
expectEqual('체크하면 상태가 생김', s1, { '12-08:00': 'TAKEN' });

// 2. 원래 객체는 그대로 (불변)
expectEqual('원본은 그대로', start, {});
expectEqual('새 객체를 돌려줌', s1 !== start, true);

// 3. 취소하면 key가 빠짐
const s2 = intakeReducer(s1, { type: 'undone', key: '12-08:00' });
expectEqual('취소하면 key가 빠짐', s2, {});

// 4. 서버 기록 → 화면 상태 변환
const s3 = fromRecords([{ id: 1, userId: 1, scheduleId: 13, scheduledAt: '2027-01-11T09:00:00+09:00', status: 'SKIPPED' }]);
expectEqual('서버 기록 변환', s3, { '13-09:00': 'SKIPPED' });
```
```bash
node src/lab/09-reducer.test.ts
```
```
✅ 체크하면 상태가 생김
✅ 원본은 그대로
✅ 새 객체를 돌려줌
✅ 취소하면 key가 빠짐
✅ 서버 기록 변환
```
- 화면을 띄우고 클릭하지 않아도 "체크 → 취소" 규칙을 확인했어요. 상태 변경 규칙을 reducer로 뽑으면 생기는 장점이에요.
- 6단계에서 JUnit5로 서비스 로직을 테스트하는 것과 같은 생각이에요. React 쪽 정식 테스트 도구(Vitest + Testing Library)는 이 단계 범위 밖이라 이름만 알아 두세요.
- reducer의 `undone` 분기를 일부러 `delete state[action.key]; return state;`로 바꿔 보고 다시 실행하면 어떤 줄이 ❌가 될지 예측해 봐요.

## 직접 해보기
과제마다 **상황 → 만들 것 → 순서 → 힌트 → 확인** 순서예요. 시작 코드의 `TODO`만 채우면 돼요. 정답은 맨 아래 **정답 보기**를 눌러야 보여요. 먼저 직접 해 보고 비교하세요.

### 과제 1. reducer에 "모두 먹음" 넣기 (30분)
**상황**: 상태 변경 규칙은 이제 `intakeReducer`에 모여 있어요. 새 규칙 `markedAll`도 거기에 넣어요.

action: `{ type: 'markedAll'; keys: string[] }` (`keys` = 오늘 항목 전체 key)

| 전 상태 | 후 상태 (keys `['12-08:00','13-09:00']`) |
|---|---|
| `{}` | `{ '12-08:00': 'TAKEN', '13-09:00': 'TAKEN' }` |
| `{ '12-08:00': 'SKIPPED' }` | `{ '12-08:00': 'SKIPPED', '13-09:00': 'TAKEN' }` |

**고칠 곳**: `src/domain/intakeReducer.ts`, `src/lab/09-reducer.test.ts`, `src/pages/TodayPage.tsx`의 `TodayBoard`

**순서**
1. **테스트부터**: 아래를 테스트 파일 맨 아래에 붙이고 `?`를 표의 두 번째 줄로 채워요(지금은 타입 에러가 정상).
   ```ts
   // 5. 모두 먹음: 이미 처리한 건 그대로, 나머지만 TAKEN
   const s4 = intakeReducer({ '12-08:00': 'SKIPPED' }, { type: 'markedAll', keys: ['12-08:00', '13-09:00'] });
   expectEqual('모두 먹음', s4, ? );
   ```
2. `IntakeAction`에 한 줄 추가 → `switch`에 빨간 줄
3. `case 'markedAll'` 작성 → `node src/lab/09-reducer.test.ts` 전부 ✅
4. `TodayBoard`에 `모두 먹음` 버튼 (처리 안 한 항목이 없으면 숨김)
5. 버튼 핸들러에서 처리 안 한 항목마다 `saveIntake`

**힌트**
- 빨간 줄은 reducer 끝의 `never` 검사가 "처리 안 한 action이 있다"고 알려 주는 거예요.
- case 안: `state`를 복사 → `keys`마다 아직 없으면 `'TAKEN'` → 복사본 return.
- 여러 개 저장은 `Promise.all(목록.map(…))`(2단계 ⑧).

<details><summary>정답 보기</summary>

```ts
// intakeReducer.ts
export type IntakeAction =
  | { type: 'marked'; key: string; status: IntakeStatus }
  | { type: 'undone'; key: string }
  | { type: 'reset'; records: IntakeRecord[] }
  | { type: 'markedAll'; keys: string[] };

// switch 안
case 'markedAll': {
  const next = { ...state };
  for (const key of action.keys) {
    if (next[key] === undefined) next[key] = 'TAKEN'; // 이미 처리한 건 그대로
  }
  return next;
}
```
```ts
// 09-reducer.test.ts
expectEqual('모두 먹음', s4, { '12-08:00': 'SKIPPED', '13-09:00': 'TAKEN' });
```
```tsx
// TodayBoard 안 (doses 계산 아래)
const pending = doses.filter((d) => statusByKey[d.key] === undefined);

async function handleMarkAll() {
  const targets = pending; // 누른 순간의 목록
  dispatch({ type: 'markedAll', keys: targets.map((d) => d.key) });
  setSaveError(null);
  try {
    await Promise.all(targets.map((d) => saveIntake(d.scheduleId, date, d.time, 'TAKEN')));
  } catch {
    for (const d of targets) dispatch({ type: 'undone', key: d.key }); // 실패하면 되돌림
    setSaveError('저장하지 못했어요. 다시 눌러 주세요.');
  }
}

// JSX: <TodaySummary …/> 아래
{pending.length > 0 && <button onClick={handleMarkAll}>모두 먹음</button>}
```
</details>

**확인**: 테스트 6줄 전부 ✅, 화면에서 `모두 먹음` → 남은 항목이 `먹음`, 요약 숫자도 같이 바뀌고 버튼이 사라지면 성공.

### 과제 2. 닉네임 바꾸기 (20분)
**상황**: 요약 문구 `나님, 오늘…`의 닉네임을 입력칸에서 바꾸면 바로 반영되게 해요.

| 한 것 | 요약 문구 |
|---|---|
| 처음 | `나님, 오늘 …` |
| 닉네임 칸에 `길동` | `길동님, 오늘 …` (치는 즉시) |

**순서**
1. `App`의 `DEMO_USER`를 `useState`로
2. `<CurrentUserProvider user={user}>`
3. `<TodayPage />` 위에 `<input>`, 바꾸면 `setUser`로 **새 객체**
4. `TodaySummary` 맨 위에 `console.log('TodaySummary 렌더링')`

**힌트**
- `prev.nickname = …`처럼 고치면 같은 객체라 다시 안 그려요(모듈 ③). `{ ...prev, nickname }`.
- 지금은 `App` state가 바뀌어 아래 전부가 다시 그려져서, "Context 때문인지 부모 때문인지" 구분이 안 돼요. 모듈 ⑫에서 다시 봐요.

<details><summary>정답 보기</summary>

```tsx
import { useState } from 'react';

const DEMO_USER = { id: 1, nickname: '나' };

export default function App() {
  const [user, setUser] = useState(DEMO_USER);
  return (
    <CurrentUserProvider user={user}>
      <label>
        닉네임{' '}
        <input value={user.nickname} onChange={(e) => setUser((prev) => ({ ...prev, nickname: e.target.value }))} />
      </label>
      <TodayPage />
    </CurrentUserProvider>
  );
}
```
</details>

**확인**: 표대로 바뀌고, 한 글자마다 콘솔 로그가 찍히면 성공.

### 생각해 보기 (선택)
달력 화면도 오늘 체크 상태를 보여 줘야 해요. 세 방법의 단점을 한 줄씩 적어 보세요.

| 방법 | 단점 |
|---|---|
| reducer를 `App`까지 끌어올림 | ? |
| reducer 결과를 Context에 | ? |
| 달력이 서버에서 다시 불러옴 | ? |

<details><summary>정답 예시</summary>

| 방법 | 단점 |
|---|---|
| App까지 끌어올림 | App이 모든 화면의 데이터를 알게 되고, 바뀔 때마다 앱 전체가 다시 그려져요. 날짜마다 상태를 다 들고 있어야 해요. |
| Context에 | 끌어올림과 같은 문제 + 값이 바뀌면 읽는 곳 전부 다시 그려져요. 서버와 맞추는 일(불러오기·저장·실패)은 여전히 직접 해야 해요. |
| 서버에서 다시 | 같은 데이터를 화면마다 또 요청하고, 한 화면에서 체크한 걸 다른 화면이 언제 다시 불러올지 직접 정해야 해요. |

모듈 ⑩의 답: 서버 데이터는 **서버 상태 캐시**(TanStack Query)에 맡기고, 저장하면 관련 캐시를 무효화해요.
</details>

## 자주 막히는 곳
- **`useCurrentUser`에서 "Provider 안에서만…" 에러** → `App`에서 `CurrentUserProvider`로 감싸지 않았거나, 감싼 범위 **밖**의 컴포넌트에서 썼어요.
- **reducer에서 `state.x = ...; return state;`** → 같은 객체라 화면이 안 바뀌어요(모듈 ③). 새 객체를 돌려줘요.
- **reducer 안에서 서버 요청** → reducer는 순수 함수여야 해요. StrictMode가 reducer도 두 번 부르니 요청이 두 번 나가요. 요청은 핸들러에서.
- **`only-export-components` 경고** → 컴포넌트 파일에서 컴포넌트가 아닌 것(Context 객체, 훅)을 같이 export 했어요. 파일을 나눠요.
- **TodayDoseList에 props가 빠졌다는 에러** (`missing the following properties ... statusByKey, onMark, onUndo`) → 옛 연습장(05-list.tsx)이 남아 있어요. 따라치기 0번.
- **날짜가 바뀌어도 체크 상태가 남음** → `TodayBoard`에 `key={date}`를 빼먹었어요.

## 체크포인트
- [ ] 목록과 요약이 같은 상태를 보여 주고, 체크가 가짜 서버에 저장된다(실패 시 되돌림)
- [ ] 상태 끌어올리기 3단계를 말할 수 있다
- [ ] useState와 useReducer를 언제 쓰는지 표 없이 설명할 수 있다
- [ ] Context를 쓰기 좋은 값과 나쁜 값을 하나씩 들 수 있다
- [ ] "state를 어디에 둘까" 흐름도를 보지 않고 이 앱의 값 3개를 분류할 수 있다
- [ ] 커밋: `feat(frontend): 복용 체크 저장, 상태 끌어올리기·reducer·Context`

## 링크 (2026-12-21 확인)
- 컴포넌트 간 State 공유하기: https://ko.react.dev/learn/sharing-state-between-components
- State 로직을 리듀서로 작성하기: https://ko.react.dev/learn/extracting-state-logic-into-a-reducer
- Context를 사용해 데이터를 깊게 전달하기: https://ko.react.dev/learn/passing-data-deeply-with-context
- Reducer와 Context로 앱 확장하기: https://ko.react.dev/learn/scaling-up-with-reducer-and-context
- use API 참고서: https://ko.react.dev/reference/react/use
- 🎥 이 주제만 다룬 React 공식 영상은 찾지 못했어요. 위 "Reducer와 Context로 앱 확장하기"가 두 기능을 합치는 공식 예제예요.

## 학습 기록 틀
- **저장 파일**: `docs/study-log/4-react.md`
- **파일 안 제목**: `### ⑨ 상태 끌어올리기·useReducer·Context`
- 커밋 메시지 예: `docs: 4단계 ⑨ 학습 기록`
```markdown
### ⑨ 상태 끌어올리기·useReducer·Context
- 끌어올린 state와 이유:
- reducer로 바꿔서 좋아진 점:
- Context에 넣은 값과 넣지 않은 값:
- 막혔던 점과 해결:
```
