# 모듈 ⑦ useEffect: 실행 시점과 정리

## 목표
- effect가 렌더링의 **어느 시점에** 실행되는지 타임라인으로 설명할 수 있다
- 의존성 배열(없음 / `[]` / `[a, b]`)에 따라 언제 다시 실행되는지 안다
- **정리 함수(cleanup)** 가 언제 불리는지, 왜 필요한지 안다
- 서버에서 데이터를 불러오며 **로딩·에러·경쟁 상태**를 처리할 수 있다
- "effect가 필요 없는 경우"를 구별할 수 있다
- 결과물: **가짜 API**와 데이터를 불러오는 **오늘 복용 화면**

## 건너뛰기 체크
1. `useEffect(() => { ... })`와 `useEffect(() => { ... }, [])`와 `useEffect(() => { ... }, [date])`는 각각 언제 실행될까?
2. 개발 모드에서 `[]` effect의 로그가 두 번 찍히는 이유는?
3. 날짜를 빠르게 두 번 바꿨더니 **먼저 바꾼 날짜**의 데이터가 화면에 남았다. 원인과 해결은?

## 원리 1: effect는 "화면에 반영된 뒤" 바깥 세계와 맞추는 곳
모듈 ②에서 렌더링 중에는 부수 효과(서버 요청, 타이머, `document.title` 변경)를 하면 안 된다고 했죠. 그럼 그런 일은 어디서 할까요?
- **사용자 행동 때문에** 하는 일 → 이벤트 핸들러(모듈 ④). 예: 등록 버튼 → 저장.
- **화면이 보이는 것 자체 때문에** 하는 일 → **effect**. 예: 오늘 화면이 보이면 → 오늘 데이터 불러오기, 시계가 보이면 → 1초 타이머.

```mermaid
sequenceDiagram
  participant R as React
  participant C as 컴포넌트
  participant D as DOM / 화면
  participant E as effect
  R->>C: ① 렌더 (함수 호출, JSX 계산)
  C-->>R: JSX (effect는 "예약"만 됨)
  R->>D: ② 커밋 (DOM 수정)
  D->>D: ③ 브라우저 페인트 (사용자가 화면을 봄)
  R->>E: ④ effect 실행 (타이머 시작, 서버 요청…)
  Note over E: effect 안에서 setState 하면<br/>→ ① 렌더부터 다시
```
- effect는 **렌더링 중이 아니라 커밋·페인트 뒤**에 실행돼요. 그래서 effect 안에서는 DOM이 이미 만들어져 있고, 화면을 그리는 걸 막지 않아요.
- 이름처럼 effect는 **"React 바깥 시스템과의 동기화"** 예요. 바깥 시스템 = 타이머, 서버, 브라우저 API(document.title, localStorage), 다른 라이브러리(차트, 지도). React 안의 값끼리 맞추는 데는 쓰지 않아요(원리 4).

Spring으로 비유하면 `@PostConstruct`(빈이 준비된 뒤 실행) + `@PreDestroy`(정리)와 비슷해요. 다만 effect는 **의존 값이 바뀔 때마다** 정리 → 다시 실행을 반복한다는 점이 달라요.

### 원리 2: 의존성 배열 — 언제 다시 실행하나
| 쓰는 법 | 실행 시점 | 예 |
|---|---|---|
| `useEffect(fn)` (배열 없음) | **매 렌더링 뒤** | 거의 안 씀 |
| `useEffect(fn, [])` | 처음 화면에 나타난 뒤 **한 번** | 화면 진입 시 구독 시작 |
| `useEffect(fn, [date])` | 처음 + **date가 바뀐 렌더링 뒤마다** | 날짜가 바뀌면 다시 불러오기 |

- React는 렌더링마다 배열의 각 값을 **이전 렌더링의 값과 `Object.is`로** 비교해서, 하나라도 다르면 effect를 다시 실행해요(모듈 ③의 비교와 같은 방식).
- 규칙: **effect 안에서 읽는 props·state는 전부 배열에 넣어요.** 빼면 effect가 옛날 값(스냅숏)을 계속 써요. Oxlint가 `react-hooks(exhaustive-deps): React Hook useEffect has a missing dependency: 'date'`로 알려 줘요. 경고를 끄지 말고 코드를 고쳐요.
- 객체·배열·함수를 렌더링 중에 새로 만들어 의존성에 넣으면 **매번 다른 값**이라 effect가 매번 돌아요. 원시값(문자열·숫자)을 넣거나, 그 값을 effect 안에서 만들어요.

### 원리 3: 정리 함수 — 다음 실행 전과 사라질 때
effect가 함수를 return 하면 그게 **정리 함수**예요.
```mermaid
flowchart LR
  M["화면에 나타남"] --> E1["effect 실행<br/>(타이머 시작)"]
  E1 -->|"의존 값 바뀜"| C1["cleanup<br/>(이전 타이머 정리)"]
  C1 --> E2["effect 다시 실행<br/>(새 타이머)"]
  E2 -->|"화면에서 사라짐"| C2["cleanup<br/>(마지막 정리)"]
```
- **정리 안 하면?** 시계 화면을 숨겨도 타이머가 계속 돌고, 사라진 컴포넌트에 setState를 시도해요. 화면을 여러 번 열고 닫으면 타이머가 쌓여요(메모리 누수).
- **StrictMode의 일부러 한 번 더**: 개발 모드에서 React는 컴포넌트를 처음 붙일 때 **effect 실행 → cleanup → effect 실행**을 해요(따라치기 콘솔에서 확인). 정리 함수를 제대로 짰다면 결과가 같아야 해요. "왜 두 번?"이 아니라 "**정리를 빼먹지 않았나** 시험하는 장치"로 받아들이면 돼요. 배포 빌드에선 한 번만 실행해요.

| effect에서 하는 일 | 정리 함수에서 할 일 |
|---|---|
| `setInterval` / `setTimeout` | `clearInterval` / `clearTimeout` |
| `addEventListener` | `removeEventListener` |
| 서버 요청 | 결과 무시 플래그(`ignore = true`) 또는 `AbortController.abort()` |
| 외부 라이브러리 생성(차트 등) | `destroy()` |

### 원리 4: 데이터 불러오기와 경쟁 상태
effect로 서버 데이터를 불러올 때 필요한 것들이에요.
1. **로딩·에러·성공 세 상태**를 화면에 보여 주기.
2. **경쟁 상태(race condition)** 막기: 날짜를 A → B로 빨리 바꾸면 요청 A, B가 동시에 나가요. A가 더 늦게 도착하면 B 화면에 **A의 데이터**가 덮어써져요.
```mermaid
sequenceDiagram
  participant C as 화면
  participant S as 서버
  C->>S: 요청 A (1/6, 느림)
  Note over C: 사용자가 1/7로 바꿈<br/>→ effect A의 cleanup: ignoreA = true
  C->>S: 요청 B (1/7, 빠름)
  S-->>C: 응답 B → ignoreB=false → 화면 1/7 ✅
  S-->>C: 응답 A (늦게 도착) → ignoreA=true → 버림 ✅
  Note over C: ignore가 없으면 여기서<br/>1/7 화면에 1/6 데이터가 덮임 ❌
```
effect마다 자기만의 `ignore` 변수를 갖고(클로저), cleanup에서 `true`로 바꿔요. "**낡은 effect의 결과는 버린다**"는 뜻이에요. 더 깊이 실습에서 직접 재현해요.

솔직히 말하면 effect로 데이터를 불러오는 건 **손이 많이 가요**(캐시도 없고, 화면을 다시 열면 또 요청). 그래서 실무에선 모듈 ⑩의 **TanStack Query** 같은 라이브러리를 써요. 여기서 직접 해 보는 이유는 라이브러리가 **안에서 무엇을 대신해 주는지** 알기 위해서예요.

### 원리 5: effect가 필요 없는 경우
effect는 "바깥과 맞추기"용이에요. React 안의 값만 다루는데 effect를 쓰고 있다면 대부분 필요 없어요.
| 하고 싶은 것 | ❌ effect로 | ✅ 대신 |
|---|---|---|
| props·state로 계산되는 값 | effect에서 setState로 복사 | **렌더링 중에 계산** (모듈 ④⑤) |
| 버튼 클릭 결과로 저장·알림 | state 바뀐 걸 effect가 감지해서 저장 | **이벤트 핸들러에서 바로** |
| props가 바뀌면 state 초기화 | effect에서 setState(초기값) | **key로 초기화** (모듈 ⑥ 더 깊이) |
| 무거운 계산 결과 기억 | effect + state | `useMemo` (모듈 ⑫) |

effect로 계산 값을 복사하면 **렌더링이 한 번 더** 일어나고, 그 사이 한 번은 **옛날 값으로** 그려져요(더 깊이 실습 3에서 확인). Oxlint도 `react(set-state-in-effect)`로 알려 줘요.

## 따라치기

### 1. effect 실험실 `src/lab/07-effect.tsx`
```tsx
// 모듈 ⑦ useEffect 실행 시점 실험실. 브라우저 콘솔(F12)을 열고 보세요.
import { useEffect, useState } from 'react';

function Clock({ label }: { label: string }) {
  const [now, setNow] = useState(() => new Date());
  console.log(`[${label}] 렌더링`);

  // 1) 의존성 배열 []: 화면에 처음 나타난 뒤 한 번 실행, 사라질 때 정리
  useEffect(() => {
    console.log(`[${label}] effect 실행: 타이머 시작`);
    const id = setInterval(() => setNow(new Date()), 1000);
    return () => {
      console.log(`[${label}] cleanup: 타이머 정리`); // 정리 안 하면 화면이 사라져도 타이머가 계속 돌아요
      clearInterval(id);
    };
  }, [label]);

  return <p>{label}: {now.toLocaleTimeString('ko-KR')}</p>;
}

function DocumentTitle({ count }: { count: number }) {
  // 2) 의존성 [count]: count가 바뀐 렌더링 뒤에만 다시 실행
  useEffect(() => {
    console.log(`문서 제목을 '남은 약 ${count}개'로`);
    document.title = `남은 약 ${count}개`;
  }, [count]);
  return null; // 화면에 그리는 건 없음. "바깥 세계(브라우저 탭 제목) 맞추기"만
}

export function EffectLab() {
  const [show, setShow] = useState(true);
  const [count, setCount] = useState(3);
  const [other, setOther] = useState(0);
  return (
    <section>
      <h1>useEffect 실험</h1>
      <button onClick={() => setShow((v) => !v)}>시계 {show ? '숨기기' : '보이기'}</button>
      {show && <Clock label="시계" />}
      <DocumentTitle count={count} />
      <button onClick={() => setCount((c) => c - 1)}>약 하나 먹기 (count {count})</button>
      <button onClick={() => setOther((o) => o + 1)}>상관없는 state 바꾸기 ({other})</button>
    </section>
  );
}
```

### 2. 가짜 서버 `src/api/fakeServer.ts`
6단계 백엔드가 생기기 전까지 "네트워크 너머의 서버"를 흉내 내요. 응답 지연(0.5초)과 실패 확률을 조절할 수 있어요.
```ts
// 가짜 서버: 6단계 백엔드가 생기기 전까지 "네트워크 너머의 서버" 역할.
// 메모리에만 저장하므로 새로고침하면 처음 데이터로 돌아가요.
import type { IntakeRecord, Medication, MedicationSchedule } from '@shared';
import { sampleMedications, sampleSchedules } from '../data/sample.ts';
import { dosesOn } from '../domain/doses.ts';

export const fakeConfig = {
  delayMs: 500, // 응답 지연 (네트워크 흉내)
  failRate: 0, // 0~1. 0.5면 절반 확률로 실패 (에러 화면 연습용)
};

export function sleep(ms: number): Promise<void> {
  return new Promise((resolve) => setTimeout(resolve, ms));
}

// 모든 가짜 API가 거치는 관문: 기다렸다가, 가끔 실패하고, 복사본을 돌려줌
export async function respond<T>(make: () => T): Promise<T> {
  await sleep(fakeConfig.delayMs);
  if (Math.random() < fakeConfig.failRate) throw new Error('서버 응답 실패 (가짜)');
  return structuredClone(make()); // 진짜 서버처럼 "새 객체"를 받게 (원본 공유 금지)
}

// ── 메모리 DB ──
export const db = {
  medications: [...sampleMedications],
  schedules: [...sampleSchedules],
  intakes: [] as IntakeRecord[],
  nextId: 1000,
};

// 오늘 이전 날짜의 복용 기록을 그럴듯하게 만들어 둠 (달력·통계 연습용)
function seedIntakes(days: number) {
  const today = new Date();
  for (let i = days; i >= 1; i--) {
    const d = new Date(today.getFullYear(), today.getMonth(), today.getDate() - i);
    const date = toDateString(d);
    for (const dose of dosesOn(db.schedules, date)) {
      const roll = (d.getDate() * 7 + dose.scheduleId * 3 + Number(dose.time.slice(0, 2))) % 10; // 매번 같은 결과가 나오는 가짜 난수
      const base = { id: db.nextId++, userId: 1, scheduleId: dose.scheduleId, scheduledAt: toScheduledAt(date, dose.time) };
      if (roll < 7) db.intakes.push({ ...base, status: 'TAKEN', takenAt: base.scheduledAt });
      else if (roll < 8) db.intakes.push({ ...base, status: 'SKIPPED' });
      else db.intakes.push({ ...base, status: 'MISSED' });
    }
  }
}

// Date → 'YYYY-MM-DD' (로컬 기준). 모듈 ⑪에서 date-fns로 바꿔요
export function toDateString(d: Date): string {
  return `${d.getFullYear()}-${String(d.getMonth() + 1).padStart(2, '0')}-${String(d.getDate()).padStart(2, '0')}`;
}

// 날짜+시각 → 시간대 붙은 ISO 문자열. 지금은 한국 시간(+09:00) 고정, 모듈 ⑪에서 제대로
export function toScheduledAt(date: string, time: string): string {
  return `${date}T${time}:00+09:00`;
}

seedIntakes(70);

// 약·스케줄 데이터를 같이 쓰는 api 파일에서 쓰도록
export type { IntakeRecord, Medication, MedicationSchedule };
```
- `respond<T>`: 모든 가짜 API가 거치는 관문. **제네릭**(2단계 ⑤)이라 어떤 모양의 데이터든 `Promise<T>`로 감싸 줘요.
- `structuredClone`: 깊은 복사. 진짜 서버는 매번 **새 JSON**을 주니까, 화면 코드가 메모리 DB를 직접 고치는 실수를 막아요.
- `seedIntakes(70)`: 오늘 기준 70일 전까지 복용 기록을 만들어 둬요(달력·통계 모듈에서 씀). 나머지 연산(`%`)으로 만든 **항상 같은** 가짜 난수라 새로고침해도 같은 결과예요.

### 3. API 함수 `src/api/api.ts`
화면은 이 파일의 함수만 불러요. 안쪽이 가짜인지 진짜인지 모르게요.
```ts
// 화면이 부르는 API 함수 모음. 화면은 이 파일만 알고, 안쪽이 가짜인지 진짜인지 몰라요.
// 6단계에서 함수 안쪽만 fetch('/api/...')로 바꾸면 화면 코드는 그대로예요.
import type { IntakeRecord, IntakeStatus, Medication, MedicationSchedule } from '@shared';
import type { NewMedication } from '../domain/newMedication.ts';
import { db, respond, toDateString, toScheduledAt } from './fakeServer.ts';

export function getMedications(): Promise<Medication[]> {
  return respond(() => db.medications);
}

export function getSchedules(): Promise<MedicationSchedule[]> {
  return respond(() => db.schedules);
}

// from~to 기간(포함)의 복용 기록. 날짜는 'YYYY-MM-DD'
export function getIntakes(from: string, to: string): Promise<IntakeRecord[]> {
  return respond(() => db.intakes.filter((r) => r.scheduledAt.slice(0, 10) >= from && r.scheduledAt.slice(0, 10) <= to));
}

// 약과 일정을 한 번에 등록 (설계의 POST /api/medications). 일정은 오늘부터 매일
export function createMedication({ medication, schedule }: NewMedication): Promise<Medication> {
  return respond(() => {
    const med: Medication = { ...medication, id: db.nextId++, userId: 1, createdAt: new Date().toISOString() };
    db.medications.push(med);
    db.schedules.push({
      id: db.nextId++,
      medicationId: med.id,
      schedule: { kind: 'DAILY', times: schedule.times },
      mealTiming: schedule.mealTiming,
      doseQty: schedule.doseQty,
      startDate: toDateString(new Date()),
    });
    return med;
  });
}

// 복용 체크 저장. 같은 스케줄·같은 시각 기록이 있으면 덮어써요(서버의 upsert 흉내)
export function saveIntake(scheduleId: number, date: string, time: string, status: IntakeStatus): Promise<IntakeRecord> {
  return respond(() => {
    const scheduledAt = toScheduledAt(date, time);
    const base = { id: db.nextId++, userId: 1, scheduleId, scheduledAt };
    const record: IntakeRecord =
      status === 'TAKEN' ? { ...base, status, takenAt: new Date().toISOString() } : { ...base, status };
    db.intakes = db.intakes.filter((r) => !(r.scheduleId === scheduleId && r.scheduledAt === scheduledAt));
    db.intakes.push(record);
    return record;
  });
}

// 체크 취소 = 기록 삭제
export function deleteIntake(scheduleId: number, date: string, time: string): Promise<void> {
  return respond(() => {
    const scheduledAt = toScheduledAt(date, time);
    db.intakes = db.intakes.filter((r) => !(r.scheduleId === scheduleId && r.scheduledAt === scheduledAt));
  });
}
```
```mermaid
flowchart LR
  P["화면 (TodayPage)"] -->|"getMedications()"| A["api.ts<br/>(화면이 아는 유일한 창구)"]
  A -->|"지금"| F["fakeServer.ts<br/>메모리 DB + 지연"]
  A -.->|"6단계에서 교체"| B["fetch('/api/medications')<br/>Spring Boot"]
```
3단계·로드맵의 "확장성 설계 포인트"와 같은 생각이에요. 6단계에서 `api.ts` 함수 안쪽만 `fetch`로 바꾸면 화면 코드는 그대로예요.

### 4. 데이터를 불러오는 오늘 화면 `src/pages/TodayPage.tsx`
```tsx
// 모듈 ⑦ 오늘 복용 화면: 가짜 API에서 데이터를 불러와 보여주기
import { useEffect, useState } from 'react';
import type { Medication, MedicationSchedule } from '@shared';
import { getMedications, getSchedules } from '../api/api.ts';
import { toDateString } from '../api/fakeServer.ts';
import { dosesOn } from '../domain/doses.ts';
import { TodayDoseList } from '../components/TodayDoseList.tsx';

export function TodayPage() {
  const [date] = useState(() => toDateString(new Date())); // 초기값 함수: 첫 렌더링에서 한 번만 계산
  const [medications, setMedications] = useState<Medication[]>([]);
  const [schedules, setSchedules] = useState<MedicationSchedule[]>([]);
  const [loading, setLoading] = useState(true);
  const [error, setError] = useState<string | null>(null);

  useEffect(() => {
    let ignore = false; // 이 effect가 "낡은 것"이 됐는지 표시 (cleanup에서 true)

    async function load() {
      setLoading(true);
      setError(null);
      try {
        // 두 요청을 동시에 보내고 둘 다 올 때까지 기다림 (2단계 ⑧ Promise.all)
        const [meds, schs] = await Promise.all([getMedications(), getSchedules()]);
        if (ignore) return; // 그사이 화면이 사라졌거나 date가 바뀌었으면 결과 버림
        setMedications(meds);
        setSchedules(schs);
      } catch (e) {
        if (!ignore) setError(e instanceof Error ? e.message : String(e));
      } finally {
        if (!ignore) setLoading(false);
      }
    }

    load();
    return () => {
      ignore = true;
    };
  }, [date]); // date가 바뀌면 다시 불러옴

  if (loading) return <p>불러오는 중…</p>;
  if (error) return <p className="error">불러오기 실패: {error}</p>;

  // 오늘 목록은 state가 아니라 받아 온 데이터에서 계산 (effect로 따로 setState 하지 않기)
  const doses = dosesOn(schedules, date);
  return (
    <section>
      <h1>{date} 오늘 복용</h1>
      <TodayDoseList doses={doses} medications={medications} />
    </section>
  );
}
```
읽는 포인트:
- `useState(() => toDateString(new Date()))`: 초기값 **함수**(모듈 ③ 더 깊이). 오늘 날짜를 첫 렌더링에 한 번만 정해요. 렌더링 중에 `new Date()`를 직접 부르지 않으니 순수성도 지켜요.
- `Promise.all`: 약 목록과 스케줄을 **동시에** 요청(2단계 ⑧). 따로 await 하면 0.5초 + 0.5초.
- `if (ignore) return`: 원리 4의 경쟁 상태 방지.
- `doses`는 state가 아니라 받아 온 데이터에서 **계산**(원리 5).

### 5. App에 두 개 같이 띄우기 `src/App.tsx`
```tsx
import { EffectLab } from './lab/07-effect.tsx';
import { TodayPage } from './pages/TodayPage.tsx';

// 지금은 연습장 컴포넌트를 하나씩 바꿔 끼우며 봐요 (라우팅은 모듈 ⑩)
export default function App() {
  return (
    <>
      <EffectLab />
      <hr />
      <TodayPage />
    </>
  );
}
```

### 실행 결과 (실제 확인, 콘솔 열고)
처음 열었을 때 콘솔:
```
[시계] 렌더링
[시계] 렌더링                      ← StrictMode 렌더 두 번
[시계] effect 실행: 타이머 시작
문서 제목을 '남은 약 3개'로
[시계] cleanup: 타이머 정리         ← StrictMode의 "붙였다 떼기" 시험
[시계] effect 실행: 타이머 시작
문서 제목을 '남은 약 3개'로
```
그 뒤:
| 한 것 | 콘솔 | 알 수 있는 것 |
|---|---|---|
| 가만히 1초 | `[시계] 렌더링` ×2 (매초) | 타이머의 setNow → 다시 렌더링. effect는 다시 안 돌아요(`[label]`이 그대로라서) |
| `시계 숨기기` | `[시계] cleanup: 타이머 정리` | 화면에서 사라질 때 정리 |
| `약 하나 먹기` | `문서 제목을 '남은 약 2개'로` | count가 바뀐 렌더링 뒤에만 실행 (브라우저 탭 제목 확인) |
| `상관없는 state 바꾸기` | (아무것도 없음) | 의존 값이 그대로면 effect 실행 안 함 |

아래쪽 오늘 화면은 `불러오는 중…`이 0.5초 보였다가 오늘 목록으로 바뀌어요. `fakeServer.ts`의 `failRate: 0`을 `1`로 바꾸고 저장하면 `불러오기 실패: 서버 응답 실패 (가짜)`가 보여요(확인 후 다시 `0`).

> 오늘(실제 날짜)이 2027-01-01 이전이면 타이레놀·아목시실린은 시작 전이라 안 나와요. 예시 데이터의 `startDate`를 앞당기면 보여요.

## 더 깊이 (선택 실습 `src/lab/07-deeper.tsx`)
> 보는 법: 파일을 만든 뒤 `App.tsx`에서 지금 연습장 대신 `EffectDeeperLab`을 import 해서 보여 주세요(끝나면 원래대로).
경쟁 상태와 "effect가 필요 없는" 경우를 직접 재현해요.
```tsx
// 모듈 ⑦ 더 깊이: 경쟁 상태(race condition)와 "effect가 필요 없는" 경우
import { useEffect, useState } from 'react';

const sleep = (ms: number) => new Promise((r) => setTimeout(r, ms));

// 날짜마다 응답 시간이 다른 가짜 API: 앞 날짜일수록 느림
async function fetchCount(date: string): Promise<string> {
  await sleep(date === '1/6' ? 1500 : 300);
  return `${date}의 복용 기록 ${date === '1/6' ? 3 : 5}건`;
}

// ── 1. ❌ ignore 없이: 늦게 도착한 옛날 응답이 화면을 덮어씀 ──
function NoIgnore({ date }: { date: string }) {
  const [text, setText] = useState('');
  useEffect(() => {
    fetchCount(date).then(setText);
  }, [date]);
  return <p>❌ ignore 없음: {text}</p>;
}

// ── 2. ✅ ignore 플래그: 낡은 effect의 응답은 버림 ──
function WithIgnore({ date }: { date: string }) {
  const [text, setText] = useState('');
  useEffect(() => {
    let ignore = false;
    fetchCount(date).then((t) => {
      if (!ignore) setText(t);
    });
    return () => {
      ignore = true;
    };
  }, [date]);
  return <p>✅ ignore 있음: {text}</p>;
}

// ── 3. effect가 필요 없는 경우: 다른 state에서 계산되는 값 ──
function DerivedWithEffect({ taken, total }: { taken: number; total: number }) {
  const [rate, setRate] = useState(0);
  // ❌ props에서 계산되는 값을 effect로 state에 복사 → 렌더링이 한 번 더, 한 박자 늦게 갱신
  useEffect(() => {
    setRate(Math.round((taken / total) * 100));
  }, [taken, total]);
  console.log('DerivedWithEffect 렌더링 rate =', rate);
  return <p>❌ effect로 계산: {rate}%</p>;
}

function DerivedInRender({ taken, total }: { taken: number; total: number }) {
  const rate = Math.round((taken / total) * 100); // ✅ 렌더링 중에 계산하면 끝
  console.log('DerivedInRender 렌더링 rate =', rate);
  return <p>✅ 렌더링 중 계산: {rate}%</p>;
}

export function EffectDeeperLab() {
  const [date, setDate] = useState('1/7');
  const [taken, setTaken] = useState(1);
  return (
    <section>
      <h2>1·2. 빠르게 날짜 바꾸기: 1/6(느림) 누르고 바로 1/7(빠름)</h2>
      <button onClick={() => setDate('1/6')}>1/6</button> <button onClick={() => setDate('1/7')}>1/7</button> 선택: {date}
      <NoIgnore date={date} />
      <WithIgnore date={date} />
      <h2>3. 계산 값</h2>
      <button onClick={() => setTaken((t) => Math.min(t + 1, 4))}>하나 더 먹기 ({taken}/4)</button>
      <DerivedWithEffect taken={taken} total={4} />
      <DerivedInRender taken={taken} total={4} />
    </section>
  );
}
```
실제 결과:
| 해 본 것 | 0.5초 뒤 | 2초 뒤 |
|---|---|---|
| `1/6`(1.5초 걸림) 누르고 바로 `1/7`(0.3초) | 둘 다 `1/7의 복용 기록 5건` | ❌ `1/6의 복용 기록 3건` ← 선택은 1/7인데!<br/>✅ `1/7의 복용 기록 5건` |

`하나 더 먹기` 클릭 후 콘솔:
```
DerivedWithEffect 렌더링 rate = 25    ← taken은 2인데 옛날 값으로 한 번 그림
DerivedWithEffect 렌더링 rate = 25
DerivedInRender 렌더링 rate = 50
DerivedInRender 렌더링 rate = 50
DerivedWithEffect 렌더링 rate = 50    ← effect의 setRate로 렌더링 한 번 더
DerivedWithEffect 렌더링 rate = 50
```
- 경쟁 상태는 **네트워크가 느린 환경**에서만 드러나서 개발 PC에선 잘 안 보여요. 그래서 처음부터 `ignore`를 습관으로 넣어요.
- effect로 계산 값을 복사하면 화면이 **한 박자 늦고**, 렌더링이 **더 많이** 일어나요. Oxlint가 `react(set-state-in-effect)` 경고로 이 줄을 짚어 줘요.

## 직접 해보기
과제마다 **상황 → 만들 것 → 순서 → 힌트 → 확인** 순서예요. 시작 코드의 `TODO`만 채우면 돼요. 정답은 맨 아래 **정답 보기**를 눌러야 보여요. 먼저 직접 해 보고 비교하세요.

### 과제 1. 놓친 약 개수를 탭 제목에 (20분)
**상황**: 다른 탭에 있어도 알 수 있게 **브라우저 탭 제목**에 놓친 개수를 띄워요. 탭 제목(`document.title`)은 React 바깥이라 effect로 맞춰요.

| 한 것 | 탭 제목 |
|---|---|
| 처음 (`dueCount` 2) | `(2) 약 먹을 시간` |
| `하나 먹기` 1번 | `(1) 약 먹을 시간` |
| 1번 더 (0) | `pill-care` |
| 새로고침 후 `숨기기` | `pill-care` (사라지면 원래대로) |

**시작 코드** `src/lab/tasks/07-task.tsx` (`App.tsx`에서 `Task07`을 보여 주세요)
```tsx
// 모듈 ⑦ 직접 해보기 과제 1: 놓친 약 개수를 브라우저 탭 제목에
import { useEffect, useState } from 'react';

function DueTitle({ dueCount }: { dueCount: number }) {
  // 1) 제목 글자는 렌더링 중에 계산 (effect 아님)
  const title = 'pill-care'; // TODO: dueCount가 1 이상이면 `(${dueCount}) 약 먹을 시간`
  console.log(dueCount); // 다 만들면 이 줄은 지워요

  // 2) 바깥 세계(document.title)에 맞추는 것만 effect에서
  useEffect(() => {
    // TODO: document.title을 title로 바꾸기
    // TODO: 정리 함수에서 'pill-care'로 되돌리기
  }, [title]);

  return <p>지금 탭 제목이 되어야 할 값: {title}</p>;
}

export function Task07() {
  const [count, setCount] = useState(2);
  const [show, setShow] = useState(true);
  return (
    <section>
      <button onClick={() => setCount((c) => Math.max(c - 1, 0))}>하나 먹기 (남은 {count})</button>
      <button onClick={() => setShow((v) => !v)}>{show ? '숨기기' : '보이기'}</button>
      {show && <DueTitle dueCount={count} />}
    </section>
  );
}
```

**순서**
1. `title`을 `dueCount`로 계산 (화면의 `<p>`로 먼저 확인)
2. effect에서 `document.title = title`
3. effect가 정리 함수를 돌려줘서 `'pill-care'`로 되돌리기
4. `console.log` 줄 지우기

**힌트**
- 글자 계산은 바깥과 상관없으니 렌더링 중에(원리 5). effect는 "바깥에 적기"만.
- 정리 함수 자리: 따라치기 `Clock`의 `return () => clearInterval(id);`.
- 정리 함수는 사라질 때뿐 아니라 **다시 실행되기 직전**에도 불려요.

<details><summary>정답 보기</summary>

```tsx
function DueTitle({ dueCount }: { dueCount: number }) {
  const title = dueCount > 0 ? `(${dueCount}) 약 먹을 시간` : 'pill-care';

  useEffect(() => {
    document.title = title;
    return () => {
      document.title = 'pill-care';
    };
  }, [title]);

  return <p>지금 탭 제목이 되어야 할 값: {title}</p>;
}
```
</details>

**확인**: 표의 네 줄이 맞으면 성공.

### 과제 2. 다시 불러오기 버튼 (20분)
**상황**: 불러오기가 실패했을 때 F5 대신 버튼으로 다시 불러와요.

| 한 것 | 화면 |
|---|---|
| `다시 불러오기` 누름 | `불러오는 중…` → 목록 |
| 실패 화면에서 누름 | 다시 시도 |

**순서**
1. 숫자 state `reloadKey`(처음 0)
2. 버튼을 누르면 1 늘리기
3. effect 의존성 배열에 `reloadKey` 추가
4. 실패 화면에도 같은 버튼

**힌트**
- effect는 의존성 값이 바뀌어야 다시 실행돼요. `date`는 안 바뀌니 **버튼이 바꿀 값**이 필요해요.
- 실패 화면을 보려면 `fakeConfig.failRate`를 잠깐 `0.5`로.

<details><summary>정답 보기</summary>

```tsx
const [reloadKey, setReloadKey] = useState(0); // "다시 불러와" 신호

useEffect(() => {
  // …지금 코드 그대로…
}, [date, reloadKey]); // reloadKey가 바뀌어도 다시 실행

const reloadButton = <button onClick={() => setReloadKey((k) => k + 1)}>다시 불러오기</button>;

if (loading) return <p>불러오는 중…</p>;
if (error) return <p className="error">불러오기 실패: {error} {reloadButton}</p>;
// 정상 화면의 <h1> 아래에도 {reloadButton}
```
`reloadKey`는 effect 안에서 읽지 않지만 "다시 동기화하라"는 신호로 써요. 모듈 ⑧에서 이걸 `useTodayData`의 `reload`로 정리해요.
</details>

**확인**: 누를 때마다 `불러오는 중…`이 잠깐 보이면 성공.

### 실험 3 (선택). ignore가 없으면? (15분)
`fakeConfig.delayMs`를 `3000`으로, `App`에 `TodayPage` 숨기기 버튼을 만들어요.

| | 예측 | 실제 |
|---|---|---|
| 불러오는 중에 숨기기 (ignore 있음) | ? | ? |
| `if (ignore) return;` 지우고 같은 동작 | ? | ? |

**힌트**: 사라진 컴포넌트의 `setMedications`가 3초 뒤에 불리면? 날짜를 빨리 바꾸는 경우라면 늦게 온 옛 응답이 새 응답을 덮어요(원리 4).

<details><summary>정답 보기</summary>

눈에 보이는 차이는 없어요. React 19는 사라진 컴포넌트의 setState를 조용히 무시해요. 하지만 ignore가 없으면 "이미 없는 화면을 위해" 결과를 처리하고, `date`가 빠르게 바뀌는 경우에는 늦게 도착한 **옛 날짜 응답이 새 날짜 화면을 덮어쓰는** 경쟁 상태 버그가 생겨요. ignore는 그걸 막는 장치예요.
</details>

## 자주 막히는 곳
- **effect가 무한히 돔** → effect 안에서 setState 하는데 그 state가 의존성 배열에 있거나, 의존성에 매 렌더링 새로 만드는 객체·배열이 있어요.
- **`useEffect(async () => ...)`** → effect 함수는 Promise가 아니라 **정리 함수(또는 없음)** 를 돌려줘야 해요. async 함수를 안에 만들고 호출해요(따라치기 `load()`처럼).
- **개발 모드에서 요청이 두 번** → StrictMode. ignore로 첫 번째 결과는 버려지니 화면엔 문제없어요. 배포 빌드에선 한 번.
- **의존성 경고를 끄고 싶음** → 끄지 말고, effect 안에서 쓰는 값이 정말 "바뀌면 다시 실행해야 하는 값"인지 생각해요. 아니라면 그 값을 effect 밖으로 빼거나 계산 방식을 바꿔요.
- **cleanup에서 최신 state를 읽으려 함** → cleanup은 **그 effect가 만들어진 렌더링의 값**(스냅숏)을 봐요.

## 체크포인트
- [ ] 따라치기 콘솔 표의 결과를 **실행 전에** 예측하고 맞췄다
- [ ] 렌더 → 커밋 → 페인트 → effect 타임라인을 그릴 수 있다
- [ ] 의존성 배열 세 가지와 cleanup 시점을 말할 수 있다
- [ ] 경쟁 상태가 무엇이고 ignore로 어떻게 막는지 설명할 수 있다
- [ ] effect가 필요 없는 경우 두 가지를 들 수 있다
- [ ] 커밋: `feat(frontend): 가짜 API와 오늘 복용 데이터 불러오기`

## 링크 (2026-12-21 확인)
- Effect로 동기화하기: https://ko.react.dev/learn/synchronizing-with-effects
- Effect가 필요하지 않을 수도 있습니다: https://ko.react.dev/learn/you-might-not-need-an-effect
- React Effect의 생명주기: https://ko.react.dev/learn/lifecycle-of-reactive-effects
- Effect의 의존성 제거하기: https://ko.react.dev/learn/removing-effect-dependencies
- useEffect 참고서 (데이터 가져오기 예제 포함): https://ko.react.dev/reference/react/useEffect
- 🎥 이 주제의 React 공식 영상은 찾지 못했어요. 위 첫 두 문서가 공식 설명의 핵심이라 꼭 읽어 보세요(문서 안 예제를 바로 실행해 볼 수 있어요).

## 학습 기록 틀
- **저장 파일**: `docs/study-log/4-react.md`
- **파일 안 제목**: `### ⑦ useEffect: 실행 시점과 정리`
- 커밋 메시지 예: `docs: 4단계 ⑦ 학습 기록`
```markdown
### ⑦ useEffect: 실행 시점과 정리
- effect가 실행되는 시점 (내 말로):
- 의존성 배열과 cleanup:
- 경쟁 상태와 막는 법:
- effect를 쓰지 않아도 되는 경우:
- 막혔던 점과 해결:
```
