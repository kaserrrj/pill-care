# 모듈 ⑧ useRef와 커스텀 훅

## 목표
- ref가 state와 어떻게 다른지(바뀌어도 다시 그리지 않음) 표로 설명할 수 있다
- ref로 DOM 요소를 잡아 포커스 등 브라우저 기능을 쓸 수 있다
- 반복되는 state + effect 로직을 **커스텀 훅**으로 뽑아낼 수 있다
- 커스텀 훅이 **로직은 공유하지만 state는 공유하지 않는다**는 걸 안다
- 결과물: `useNow`, `useTodayData`, "지금 드세요" 표시

## 건너뛰기 체크
1. `ref.current += 1`을 하면 화면이 다시 그려질까?
2. 렌더링 중에 `inputRef.current.focus()`를 부르면 왜 안 될까?
3. 두 컴포넌트가 같은 커스텀 훅 `useNow()`를 쓰면 시각 state를 공유할까?

## 원리 1: ref는 렌더링과 상관없는 주머니
`useRef(초기값)`은 `{ current: 초기값 }` 객체 하나를 돌려줘요. React가 이 객체를 **렌더링 사이에 계속 같은 것으로** 유지해 줘요(state처럼 보관). 하지만 `current`를 바꿔도 React에게 알리지 않아요(트리거 없음).
| | state (`useState`) | ref (`useRef`) |
|---|---|---|
| 렌더링 사이 값 유지 | ✅ | ✅ |
| 바꾸면 다시 렌더링 | ✅ (set 함수로) | ❌ (`ref.current = x`, 알림 없음) |
| 값 바꾸는 법 | set 함수 (다음 렌더링에 반영, 스냅숏) | 바로 대입 (즉시 바뀜) |
| 렌더링 중에 읽기 | ✅ | ❌ 권장 안 함 (언제 바뀔지 React가 모름) |
| 쓰는 곳 | **화면에 보이는 값** | **화면엔 안 보이지만 기억할 값**: 타이머 ID, DOM 요소, 이전 값 |

- 판단 기준: "이 값이 바뀌면 **화면이 달라져야** 하나?" → 예: state, 아니오: ref.
- ref는 React가 추적하지 않는 **탈출구**(escape hatch)예요. 공식 문서도 ref·effect를 "탈출구" 장에 묶어 둬요. 자주 쓰면 설계를 다시 보라는 신호예요.

### 원리 2: DOM ref는 커밋 때 채워진다
`<input ref={inputRef} />`로 넘기면 React가 **커밋 단계에서** 실제 input 요소를 `inputRef.current`에 넣어 줘요.
```mermaid
sequenceDiagram
  participant C as 컴포넌트
  participant R as React
  participant D as DOM
  C->>R: 렌더: useRef(null) → { current: null }
  Note over C: 이 시점엔 아직 null!<br/>(렌더링 중 .focus() 불가)
  R->>D: 커밋: <input> 생성
  R->>C: inputRef.current = <input> 요소
  Note over C: 이벤트 핸들러·effect에선 사용 가능
  C->>D: 버튼 클릭 → inputRef.current?.focus()
  R->>C: 화면에서 사라지면 current = null
```
- 그래서 DOM ref는 **이벤트 핸들러나 effect 안**에서만 써요. 렌더링 중엔 아직 null이거나 이전 요소예요.
- 타입: `useRef<HTMLInputElement>(null)`. 처음엔 null이라 쓸 때 `?.`(옵셔널 체이닝).
- jQuery의 `$('#name').focus()`와 하는 일은 같아요. 다르게 쓰는 이유는 React가 DOM의 주인이라 id로 찾는 대신 **React가 건네준 요소**를 쓰기 때문이에요. 포커스·스크롤·크기 재기·외부 라이브러리 연결 정도에만 쓰고, 내용·스타일 변경은 state로 해요.

### 원리 3: 커스텀 훅 — 로직을 함수로 뽑기
모듈 ⑦의 `TodayPage`에는 "불러오기 + 로딩 + 에러 + ignore" 코드가 길게 섞여 있었어요. 다른 화면(달력, 통계)에서도 같은 걸 또 써야 해요. 이걸 함수로 뽑은 게 **커스텀 훅**이에요.
```mermaid
flowchart LR
  subgraph BEFORE["⑦ TodayPage (모두 한 곳에)"]
    B1["useState ×4<br/>useEffect (load, ignore)"]
    B2["화면 그리기"]
  end
  subgraph AFTER["⑧ 뽑은 뒤"]
    H["useTodayData(date)<br/>useState + useEffect"] --> P["TodayPage<br/>const today = useTodayData(date)<br/>화면 그리기만"]
    N["useNow(30초)<br/>useState + setInterval"] --> P
  end
```
- 규칙: **이름이 `use`로 시작**하고, 안에서 다른 훅을 불러요. 그래서 커스텀 훅도 훅 규칙(최상위에서만, 모듈 ③)을 따라야 해요. `use`로 시작해야 린터가 규칙을 검사해 줘요.
- 훅 안에 훅이 아무것도 없으면 그냥 **일반 함수**로 두세요(`use`를 붙이지 않음). 예: `dosesOn`.
- 커스텀 훅은 **컴포넌트 안에 코드를 붙여 넣는 것**과 같아요. `useTodayData(date)`를 부르면 그 안의 `useState`·`useEffect`가 **부른 컴포넌트의 것**이 돼요.

### 원리 4: 로직은 공유, state는 각자
그래서 두 컴포넌트가 같은 훅을 써도 **state는 따로**예요.
```mermaid
flowchart TB
  U["useNow 코드 (한 벌)"]
  U -->|"ClockA가 호출"| A["ClockA의 state·타이머<br/>(1초마다)"]
  U -->|"ClockB가 호출"| B["ClockB의 state·타이머<br/>(3초마다)"]
```
- 같은 **데이터**를 여러 컴포넌트가 함께 봐야 하면 커스텀 훅만으로는 안 돼요. 상태 끌어올리기·Context(모듈 ⑨)나 서버 상태 캐시(모듈 ⑩)가 필요해요.
- Java로 치면 커스텀 훅은 **유틸 클래스의 정적 메서드**가 아니라, 호출한 객체마다 **필드가 새로 생기는 믹스인**에 가까워요.

### 커스텀 훅이 돌려줄 모양 정하기
`useTodayData`는 로딩·에러·성공을 **판별 유니온**(2단계 ④)으로 돌려줘요.
```ts
type LoadState<T> = { status: 'loading' } | { status: 'error'; message: string } | { status: 'success'; data: T };
```
`loading: boolean`, `error: string | null`, `data: T | null`을 따로 두면 "loading이 true인데 data도 있음" 같은 **말이 안 되는 조합**이 생길 수 있어요. 판별 유니온이면 `status === 'success'`로 좁힌 뒤에만 `data`를 쓸 수 있어서 TS가 실수를 막아 줘요.

## 따라치기

### 1. ref 실험실 `src/lab/08-ref.tsx`
```tsx
// 모듈 ⑧ useRef 실험실
import { useRef, useState } from 'react';

// ── 1. ref는 바뀌어도 다시 그리지 않는 "주머니" ──
function RefVsState() {
  const [stateCount, setStateCount] = useState(0);
  const refCount = useRef(0); // { current: 0 } 객체 하나를 렌더링 사이에 계속 유지
  return (
    <p>
      <button onClick={() => setStateCount((c) => c + 1)}>state +1</button>
      <button
        onClick={() => {
          refCount.current += 1; // 값은 바뀌지만 다시 그리지 않음
          console.log('ref 값', refCount.current);
        }}
      >
        ref +1
      </button>
      {/* 화면에 ref.current를 그리는 건 권장 안 함: 언제 갱신될지 알 수 없어요. 여기선 비교용으로만 */}
      <span> state: {stateCount}</span>
    </p>
  );
}

// ── 2. DOM 요소 잡기: 버튼을 누르면 입력칸에 포커스 ──
function FocusInput() {
  const inputRef = useRef<HTMLInputElement>(null); // 처음엔 null, 그린 뒤 React가 input 요소를 넣어 줌
  return (
    <p>
      <input ref={inputRef} placeholder="약 이름" />
      <button onClick={() => inputRef.current?.focus()}>입력칸으로</button>
    </p>
  );
}

// ── 3. 타이머 ID처럼 "화면엔 안 보이지만 기억해야 하는 값" ──
function Stopwatch() {
  const [startedAt, setStartedAt] = useState<number | null>(null);
  const [now, setNow] = useState<number | null>(null);
  const intervalRef = useRef<number | null>(null);

  function start() {
    const t = Date.now();
    setStartedAt(t);
    setNow(t);
    if (intervalRef.current !== null) clearInterval(intervalRef.current);
    intervalRef.current = setInterval(() => setNow(Date.now()), 100);
  }
  function stop() {
    if (intervalRef.current !== null) clearInterval(intervalRef.current);
    intervalRef.current = null;
  }
  const seconds = startedAt !== null && now !== null ? ((now - startedAt) / 1000).toFixed(1) : '0.0';
  return (
    <p>
      <button onClick={start}>시작</button> <button onClick={stop}>정지</button> {seconds}초
    </p>
  );
}

export function RefLab() {
  return (
    <section>
      <h1>useRef 실험</h1>
      <RefVsState />
      <FocusInput />
      <Stopwatch />
    </section>
  );
}
```
`App.tsx`에서 `EffectLab` 대신 `RefLab`을 보여 줘요(아래 5번의 App 참고). 결과(실제 확인):
| 한 것 | 결과 |
|---|---|
| `ref +1` 두 번 | 화면 그대로, 콘솔 `ref 값 1`, `ref 값 2` |
| `state +1` | 화면 `state: 1` (이때 ref는 2인 채로 유지) |
| `입력칸으로` | 약 이름 칸에 커서 |
| `시작` → 0.6초 → `정지` | `0.6초`에서 멈춤 |

### 2. 지금 시각 훅 `src/hooks/useNow.ts`
```ts
// 커스텀 훅: "지금 시각"을 주기적으로 갱신해 주는 훅
import { useEffect, useState } from 'react';

export function useNow(intervalMs = 60_000): Date {
  const [now, setNow] = useState(() => new Date());
  useEffect(() => {
    const id = setInterval(() => setNow(new Date()), intervalMs);
    return () => clearInterval(id);
  }, [intervalMs]);
  return now;
}
```
모듈 ⑦ 실험실의 시계 effect를 그대로 훅으로 옮긴 거예요. `intervalMs`를 인자로 받아 의존성에 넣었어요.

### 3. 오늘 데이터 훅 `src/hooks/useTodayData.ts`
```ts
// 커스텀 훅: TodayPage에 있던 "불러오기 + 로딩 + 에러" 로직을 그대로 옮겨 온 것
import { useEffect, useState } from 'react';
import type { Medication, MedicationSchedule } from '@shared';
import { getMedications, getSchedules } from '../api/api.ts';

interface TodayData {
  medications: Medication[];
  schedules: MedicationSchedule[];
}

// 돌려주는 값의 모양: 셋 중 하나 (2단계 ④ 판별 유니온)
type LoadState<T> = { status: 'loading' } | { status: 'error'; message: string } | { status: 'success'; data: T };

export function useTodayData(date: string): LoadState<TodayData> & { reload: () => void } {
  const [state, setState] = useState<LoadState<TodayData>>({ status: 'loading' });
  const [version, setVersion] = useState(0); // reload 할 때마다 1씩 올려 effect를 다시 돌림

  useEffect(() => {
    let ignore = false;
    // 시작할 때의 setState는 effect 본문이 아니라 Promise 콜백 안에서 (아래 then)
    Promise.all([getMedications(), getSchedules()]).then(
      ([medications, schedules]) => {
        if (!ignore) setState({ status: 'success', data: { medications, schedules } });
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
    setState({ status: 'loading' }); // 이벤트 핸들러 안의 setState는 OK
    setVersion((v) => v + 1);
  };

  return { ...state, reload };
}
```
⑦의 `TodayPage`와 달라진 점:
- **effect 안에서 바로 `setState`를 부르지 않아요.** 결과가 도착한 `then` 콜백 안에서만 불러요. 처음 상태는 `useState`의 초기값 `'loading'`이에요.
- `reload`: 버튼에서 부르는 **이벤트 핸들러용** 함수. 여기서 `'loading'`으로 바꾸고 `version`을 올려 effect를 다시 돌려요(⑦ 직접 해보기 과제 2의 답 중 하나).
- 돌려주는 값: `{ ...state, reload }`. 판별 유니온에 함수 하나를 붙였어요.

### 4. 오늘 화면 정리 `src/pages/TodayPage.tsx`
```tsx
// 모듈 ⑧ 오늘 복용 화면: 로직은 커스텀 훅으로 빼고, 화면은 "보여 주기"만
import { useState } from 'react';
import { toDateString } from '../api/fakeServer.ts';
import { dosesOn } from '../domain/doses.ts';
import { TodayDoseList } from '../components/TodayDoseList.tsx';
import { useTodayData } from '../hooks/useTodayData.ts';
import { useNow } from '../hooks/useNow.ts';

export function TodayPage() {
  const [date] = useState(() => toDateString(new Date()));
  const today = useTodayData(date); // 훅 안의 state·effect가 이 컴포넌트에 "복사되어" 붙어요
  const now = useNow(30_000); // 30초마다 다시 렌더링 → '지금 드세요' 표시가 갱신
  const nowHHmm = now.toTimeString().slice(0, 5); // 'HH:mm'

  if (today.status === 'loading') return <p>불러오는 중…</p>;
  if (today.status === 'error')
    return (
      <p className="error">
        불러오기 실패: {today.message} <button onClick={today.reload}>다시 시도</button>
      </p>
    );

  const { medications, schedules } = today.data; // 여기서는 status가 'success'로 좁혀져 data가 있음
  const doses = dosesOn(schedules, date);
  return (
    <section>
      <h1>
        {date} 오늘 복용 <small>(지금 {nowHHmm})</small>
      </h1>
      <TodayDoseList doses={doses} medications={medications} nowHHmm={nowHHmm} />
    </section>
  );
}
```
`TodayDoseList`에 `nowHHmm`을 받아 "지금 드세요"를 보여 주는 부분을 추가해요. 바뀐 곳은 `nowHHmm` props, `isDue` 계산, `{isDue && ...}` 세 군데예요.
```tsx
// 모듈 ⑤ 오늘 복용 체크 목록: 리스트·key·조건부 렌더링
import { useState } from 'react';
import type { IntakeStatus, Medication } from '@shared';
import type { PlannedDose } from '../domain/doses.ts';
import { MealBadge } from './MealBadge.tsx';

interface TodayDoseListProps {
  doses: PlannedDose[];
  medications: Medication[];
  nowHHmm?: string; // 'HH:mm'. 주면 시간이 지난 항목을 강조 (모듈 ⑧)
}

export function TodayDoseList({ doses, medications, nowHHmm }: TodayDoseListProps) {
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
          const isDue = !status && nowHHmm !== undefined && d.time <= nowHHmm; // 시각이 지났는데 아직 체크 안 함
          return (
            // key: 형제 사이에서 이 항목을 구별하는 이름표. 배열 index가 아니라 데이터의 고유값으로
            <li key={d.key} className={status ? `done ${status.toLowerCase()}` : undefined}>
              <span className="time">{d.time}</span> {med?.name ?? '(삭제된 약)'} {d.doseQty}정 <MealBadge timing={d.mealTiming} />
              {isDue && <strong className="due">지금 드세요</strong>}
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
`src/index.css`에 추가:
```css
/* 모듈 ⑧ */
.due {
  color: #d35400;
  font-size: 0.85em;
}
```

### 5. `src/App.tsx`
```tsx
import { RefLab } from './lab/08-ref.tsx';
import { TodayPage } from './pages/TodayPage.tsx';

// 지금은 연습장 컴포넌트를 하나씩 바꿔 끼우며 봐요 (라우팅은 모듈 ⑩)
export default function App() {
  return (
    <>
      <RefLab />
      <hr />
      <TodayPage />
    </>
  );
}
```
결과: 위에 ref 실험실, 아래에 `2027-01-11 오늘 복용 (지금 08:00)`처럼 제목에 지금 시각이 나오고, 시각이 지났는데 체크 안 한 항목에 주황색 `지금 드세요`가 붙어요. 30초마다 다시 계산돼요. `fakeConfig.failRate`를 `1`로 바꾸면 `불러오기 실패: 서버 응답 실패 (가짜) [다시 시도]`가 보여요.

`TodayPage`가 "무엇을 보여 줄지"만 남아서 훨씬 짧아졌어요. 불러오는 방법이 바뀌어도(⑩) 화면 코드는 거의 그대로예요.

## 더 깊이 (선택 실습 `src/lab/08-deeper.tsx`)
```tsx
// 모듈 ⑧ 더 깊이: ref를 props로 넘기기(React 19) / 커스텀 훅은 로직을 공유하지 state를 공유하지 않는다
import { useRef, type Ref } from 'react';
import { useNow } from '../hooks/useNow.ts';

// ── 1. 내 컴포넌트가 ref를 받기: React 19부터 ref는 그냥 props (forwardRef 불필요) ──
function LabeledInput({ label, ref }: { label: string; ref?: Ref<HTMLInputElement> }) {
  return (
    <label>
      {label} <input ref={ref} />
    </label>
  );
}

function FocusFromParent() {
  const nameRef = useRef<HTMLInputElement>(null);
  return (
    <div>
      <LabeledInput label="약 이름" ref={nameRef} />
      <button onClick={() => nameRef.current?.focus()}>약 이름 칸으로</button>
    </div>
  );
}

// ── 2. 같은 훅을 두 컴포넌트에서: 각자 자기 state·타이머를 가짐 ──
function ClockA() {
  const now = useNow(1000);
  return <p>A(1초): {now.toLocaleTimeString('ko-KR')}</p>;
}
function ClockB() {
  const now = useNow(3000);
  return <p>B(3초): {now.toLocaleTimeString('ko-KR')}</p>;
}

export function RefDeeperLab() {
  return (
    <section>
      <h2>1. ref를 props로</h2>
      <FocusFromParent />
      <h2>2. 같은 훅, 다른 state</h2>
      <ClockA />
      <ClockB />
    </section>
  );
}
```
`App.tsx`에서 `RefLab` 대신 `RefDeeperLab`을 보여 주세요. 실제 결과:
| 해 본 것 | 결과 | 알 수 있는 것 |
|---|---|---|
| `약 이름 칸으로` | 자식 컴포넌트 안의 input에 포커스 | React 19부터 **`ref`는 함수 컴포넌트의 일반 props**예요. 예전(18 이하)엔 `forwardRef`로 감싸야 했어요. 옛 자료에서 `forwardRef`를 보면 이 차이예요 |
| 2초 기다리기 | A는 2초 흐르고 B는 그대로(3초마다) | 같은 `useNow` 훅이지만 **각자 state·타이머**를 가져요(원리 4) |

## 직접 해보기
과제마다 **상황 → 만들 것 → 순서 → 힌트 → 확인** 순서예요. 시작 코드의 `TODO`만 채우면 돼요. 정답은 맨 아래 **정답 보기**를 눌러야 보여요. 먼저 직접 해 보고 비교하세요.

### 과제 1. 새로고침해도 남는 "숨기기" (30분)
**상황**: `처리한 항목 숨기기`가 새로고침하면 꺼져요. `localStorage`에 저장하는 **커스텀 훅**을 만들어요.

```tsx
// 바꾸기 전
const [hideDone, setHideDone] = useState(false);
// 바꾼 뒤 (쓰는 쪽은 이 한 줄만 바뀜)
const [hideDone, setHideDone] = useLocalStorage('hideDone', false);
```

| 한 것 | 결과 |
|---|---|
| 처음 | 체크 안 됨 |
| 체크 → 새로고침 | **체크 유지** |
| F12 → Application → Local Storage | 키 `hideDone`, 값 `true` |
| 그 값을 지우고 새로고침 | 체크 안 됨 |

**시작 코드** `src/hooks/useLocalStorage.ts`
```ts
// 모듈 ⑧ 직접 해보기 과제 1: localStorage에 저장되는 useState
import { useState } from 'react';

export function useLocalStorage<T>(key: string, initialValue: T): [T, (value: T) => void] {
  // TODO 1: 처음 한 번만 localStorage.getItem(key)를 읽어서, 있으면 JSON.parse, 없으면 initialValue
  //         (힌트: useState에 "함수"를 넘기면 첫 렌더링에만 실행돼요)
  const [value, setValue] = useState<T>(initialValue);

  // TODO 2: value가 바뀔 때마다 localStorage.setItem(key, JSON.stringify(value))
  //         (어떤 훅? 의존성 배열에는 무엇이?)
  console.log(key); // 다 만들면 이 줄은 지워요

  return [value, setValue];
}
```

**순서**
1. TODO 2(저장)부터 → Local Storage에 값이 생기는지 확인
2. TODO 1(처음 읽기) → 새로고침해도 유지
3. `TodayDoseList`의 `useState(false)`를 훅으로 바꾸기
4. `console.log` 줄 지우기

**힌트**
- 저장 = 바깥 세계(localStorage)에 맞추기 → effect. 의존성은 `key`, `value`.
- `useState(읽기())`는 렌더링마다 읽어요. `useState(() => 읽기())`는 첫 렌더링에만(모듈 ③ 초기값 함수).
- `getItem`은 없으면 `null`. 있으면 `JSON.parse(…) as T`.

<details><summary>정답 보기</summary>

```ts
import { useEffect, useState } from 'react';

export function useLocalStorage<T>(key: string, initialValue: T): [T, (value: T) => void] {
  const [value, setValue] = useState<T>(() => {
    const saved = localStorage.getItem(key);
    return saved === null ? initialValue : (JSON.parse(saved) as T);
  });

  useEffect(() => {
    localStorage.setItem(key, JSON.stringify(value));
  }, [key, value]);

  return [value, setValue];
}
```
</details>

**확인**: 표의 네 줄이 맞으면 성공.

### 과제 2. 틀린 칸으로 커서 옮기기 (20분)
**상황**: 등록 폼에서 에러가 나면 틀린 칸에 커서가 자동으로 가게 해요.
(이름·함량만 봐요. 시각 칸은 `08:00`으로 채워 둔 채로 해 보세요)

| 입력 | 제출하면 커서 |
|---|---|
| 이름 비어 있음, 함량 `500mg` | 이름 칸 |
| 이름 `타이레놀`, 함량 `오백` | 함량 칸 |
| 둘 다 틀림 | 이름 칸 (위 칸 먼저) |
| 둘 다 맞음 | (등록됨) |

**순서**
1. `useRef<HTMLInputElement>(null)` 두 개 (`nameRef`, `strengthRef`)
2. 각 `<input>`에 `ref={…}`
3. `handleSubmit`의 `if (hasError) return;` **앞**에서 틀린 칸에 `focus()`

**힌트**
- 따라치기 `입력칸으로` 버튼: `inputRef.current?.focus()`.
- `errors`는 이미 렌더링 중에 계산돼 있어요: `if (errors.name) … else if (errors.strength) …`.

<details><summary>정답 보기</summary>

```tsx
import { useRef, useState, type FormEvent } from 'react';

// MedicationForm 안
const nameRef = useRef<HTMLInputElement>(null);
const strengthRef = useRef<HTMLInputElement>(null);

function handleSubmit(e: FormEvent<HTMLFormElement>) {
  e.preventDefault();
  setSubmitted(true);
  if (hasError) {
    if (errors.name) nameRef.current?.focus();
    else if (errors.strength) strengthRef.current?.focus();
    return;
  }
  // …아래는 그대로…
}

// JSX
<input ref={nameRef} id="name" name="name" value={values.name} onChange={handleChange} />
<input ref={strengthRef} id="strength" name="strength" placeholder="예: 500mg" value={values.strength} onChange={handleChange} />
```
</details>

**확인**: 표의 네 줄대로 커서가 가면 성공.

### 생각해 보기 (선택)
`useTodayData(date)`를 달력(한 달 치)에서도 쓰려면 인자와 이름을 어떻게 바꿀까요?

<details><summary>정답 예시</summary>

`useIntakeData(from, to)`처럼 **기간**을 받게 해요. 그러면 오늘은 `(today, today)`, 달력은 `(월초, 월말)`. 모듈 ⑩의 TanStack Query는 이 인자를 `queryKey: ['intakes', from, to]`에 넣어 "주소"로 써서 캐시까지 나눠 줘요.
</details>

## 자주 막히는 곳
- **`Cannot read properties of null (reading 'focus')`** → 렌더링 중에 썼거나, 요소가 아직 화면에 없어요(조건부 렌더링으로 숨겨진 상태). `?.`과 함께 이벤트 핸들러에서.
- **ref 값을 화면에 그렸는데 안 바뀜** → ref는 다시 그리지 않아요. 화면에 보일 값이면 state.
- **커스텀 훅 이름을 `getNow`로** → 안에서 훅을 불러도 린터가 훅으로 안 봐서 규칙 검사를 못 해요. `use`로 시작.
- **훅을 조건부로 호출** (`if (show) useNow()`) → 훅 규칙 위반. 훅은 항상 부르고, 결과를 조건부로 써요.
- **"두 화면이 같은 훅을 쓰는데 데이터가 따로 불러와짐"** → 정상이에요(원리 4). 공유하려면 모듈 ⑨⑩.

## 체크포인트
- [ ] ref 실험실 결과를 설명할 수 있다 (ref +1이 왜 화면에 안 나오나)
- [ ] state vs ref 표를 보지 않고 "언제 무엇을 쓰나" 말할 수 있다
- [ ] `TodayPage`의 불러오기 로직을 `useTodayData`로 옮겼고 화면이 그대로 동작한다
- [ ] "지금 드세요" 표시가 시각에 따라 붙는다
- [ ] 커밋: `refactor(frontend): 오늘 화면 로직을 커스텀 훅으로 분리`

## 링크 (2026-12-21 확인)
- Ref로 값 참조하기: https://ko.react.dev/learn/referencing-values-with-refs
- Ref로 DOM 조작하기: https://ko.react.dev/learn/manipulating-the-dom-with-refs
- 커스텀 Hook으로 로직 재사용하기: https://ko.react.dev/learn/reusing-logic-with-custom-hooks
- useRef 참고서: https://ko.react.dev/reference/react/useRef
- React 19의 ref props 변경(forwardRef 불필요): https://react.dev/blog/2024/12/05/react-19
- 🎥 영상(React Conf 2024 공식, 영어): Lydia Hallie, "What's New in React 19" https://www.youtube.com/watch?v=AJOGzVygGcY (ref props, 폼 액션 등 19 변경점 요약. 선택)

## 학습 기록 틀
- **저장 파일**: `docs/study-log/4-react.md`
- **파일 안 제목**: `### ⑧ useRef와 커스텀 훅`
- 커밋 메시지 예: `docs: 4단계 ⑧ 학습 기록`
```markdown
### ⑧ useRef와 커스텀 훅
- state와 ref를 고르는 기준 (내 말로):
- 커스텀 훅으로 뽑은 것과 이유:
- 같은 훅을 두 곳에서 쓰면 state는?:
- 막혔던 점과 해결:
```
