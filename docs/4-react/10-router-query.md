# 모듈 ⑩ 라우팅과 서버 데이터

## 목표
- SPA에서 **새로고침 없이 화면이 바뀌는 원리**(History API)를 설명할 수 있다
- React Router 8로 주소별 화면, 공통 레이아웃(`Outlet`), 메뉴(`NavLink`), 코드로 이동(`useNavigate`)을 만들 수 있다
- **서버 상태**와 **클라이언트 상태**가 어떻게 다른지 말할 수 있다
- TanStack Query로 데이터를 불러오고(`useQuery`), 저장한 뒤 캐시를 새로 고칠(`useMutation` + `invalidateQueries`) 수 있다
- 결과물: 메뉴가 있는 앱 뼈대 (오늘 / 달력 / 통계 / 내 약 / 약 등록)

## 건너뛰기 체크
1. `<a href="/medications">`와 `<Link to="/medications">`는 눌렀을 때 무엇이 다를까?
2. 오늘 화면 → 내 약 → 오늘 화면으로 돌아오면, 모듈 ⑧ 방식(useEffect로 불러오기)에서는 무슨 일이 일어날까?
3. 약을 등록한 뒤 약 목록이 자동으로 최신이 되게 하려면 무엇을 해야 할까?

## 원리 1: SPA 라우팅 — 서버에 묻지 않고 주소만 바꾸기
JSP에서 링크를 누르면 브라우저가 서버에 **새 HTML**을 요청해요. SPA에서는 JS가 **주소창만 바꾸고**(History API) 그 주소에 맞는 컴포넌트를 그려요. 서버 요청이 없어서 화면 전환이 즉시예요.
```mermaid
sequenceDiagram
  participant U as 사용자
  participant L as Link 컴포넌트
  participant H as 브라우저 History API
  participant R as React Router
  participant P as 화면
  U->>L: 클릭
  L->>L: 기본 동작(페이지 이동) 막기 (preventDefault)
  L->>H: history.pushState("/medications")<br/>주소창만 바뀜, 서버 요청 없음
  H->>R: 주소 바뀜 알림
  R->>R: 주소와 Route 목록 비교 → MedicationsPage
  R->>P: Outlet 자리에 MedicationsPage 렌더링
  U->>H: 뒤로가기
  H->>R: popstate 이벤트 → 이전 주소의 화면
```
- `<Link>`는 결국 `<a>` 태그를 그리지만, 클릭을 가로채서 `pushState`만 해요(모듈 ④의 `preventDefault`). 일반 `<a href>`를 쓰면 페이지 전체를 새로 받아서 **state가 전부 날아가요**.
- 그럼 `/calendar`에서 **새로고침**하면? 브라우저가 서버에 `/calendar`를 요청해요. Vite 개발 서버는 모르는 주소에도 `index.html`을 줘서 괜찮지만, 7단계 배포 때는 웹 서버(Nginx)에 "모르는 주소는 index.html로" 설정이 필요해요. 그때 다시 나와요.

### 원리 2: 주소는 상태다 — 중첩 라우트와 URL의 세 부분
라우트는 **트리**예요. 부모 라우트가 공통 틀(메뉴)을 그리고, 자식 라우트가 그 안의 `<Outlet />` 자리에 들어가요.
```mermaid
flowchart TB
  R["Route element=Layout<br/>(메뉴 + &lt;Outlet/&gt;)"] --> I["index → TodayPage<br/>/"]
  R --> C["calendar → CalendarPage<br/>/calendar"]
  R --> S["stats → StatsPage<br/>/stats"]
  R --> M["medications → MedicationsPage<br/>/medications"]
  R --> N["medications/new → NewMedicationPage<br/>/medications/new"]
  R --> X["* → NotFoundPage<br/>그 외 모든 주소"]
```
주소에는 화면이 기억해야 할 **상태**를 담을 수 있어요.
| 부분 | 예 | 읽는 법 | 쓰는 곳 |
|---|---|---|---|
| 경로 파라미터 | `/calendar/2027-01-12` | `useParams()` → `{ date }` | "무엇을" 보나 (모듈 ⑪ 날짜 상세) |
| 검색 파라미터 | `/calendar?month=2027-01` | `useSearchParams()` | 보는 방식 (어느 달, 필터, 정렬) |
| 이동 state | `navigate('/x', { state })` | `useLocation().state` | 이번 이동에만 따라가는 값 (주소창엔 안 보임) |

화면 상태를 `useState` 대신 **주소**에 두면 새로고침·뒤로가기·링크 공유를 해도 같은 화면이 나와요. "어느 달을 보고 있나"가 대표적이에요(모듈 ⑪).

React Router v8의 바뀐 점: 예전 `react-router-dom` 패키지가 없어지고 **`react-router` 하나**에서 전부 import 해요. 옛 자료의 `import ... from 'react-router-dom'`은 `'react-router'`로 바꿔 읽으면 돼요. 이 자료는 라우터의 가장 단순한 사용법인 **선언형 모드**(`<BrowserRouter>` + `<Routes>`)를 써요.

### 원리 3: 서버 상태는 클라이언트 상태와 다르다
| | 클라이언트 상태 | 서버 상태 |
|---|---|---|
| 예 | 숨기기 체크, 입력 중인 폼, 열린 메뉴 | 약 목록, 스케줄, 복용 기록 |
| 원본 위치 | 브라우저 메모리 (내 것) | **서버 DB** (나는 복사본만 가짐) |
| 가져오는 법 | 즉시 | **비동기** (로딩·에러) |
| 낡을 수 있나 | 아니오 | **예** (다른 기기·가족이 바꿀 수 있음) |
| 필요한 처리 | useState·useReducer | 캐시, 중복 요청 합치기, 다시 불러오기 시점, 저장 후 갱신 |

모듈 ⑦⑧에서 useEffect로 직접 만든 걸 돌아보면, 서버 상태에 필요한 것들이 **빠져 있었어요**.
- 오늘 → 내 약 → 오늘로 오면 **또 요청**하고 `불러오는 중…`이 또 보여요(캐시 없음).
- 오늘 화면과 달력이 같은 스케줄을 **각자 따로** 요청해요(중복).
- 체크를 저장해도 달력·통계는 **옛날 데이터**를 들고 있어요(갱신 없음).

이걸 대신 해 주는 게 **TanStack Query**예요. 공식 문서도 "데이터 불러오기는 프레임워크나 라이브러리를 쓰라"고 권해요.

### 원리 4: TanStack Query의 캐시 — 주소(queryKey)와 신선도(staleTime)
```mermaid
flowchart TB
  C1["컴포넌트 A<br/>useQuery(['schedules'])"] --> Q{"캐시에<br/>['schedules'] 있나?"}
  C2["컴포넌트 B<br/>useQuery(['schedules'])"] --> Q
  Q -->|"없음"| F["queryFn 실행 (요청 1번만)<br/>→ 결과를 캐시에 저장"]
  Q -->|"있음 + 신선(fresh)"| R1["캐시 값 바로 사용<br/>요청 안 함"]
  Q -->|"있음 + 낡음(stale)"| R2["캐시 값 바로 보여 주고<br/>뒤에서 다시 요청 → 오면 교체"]
  F --> D["두 컴포넌트 모두 같은 데이터"]
```
- **queryKey = 캐시의 주소**. `['intakes', '2027-01-01', '2027-01-31']`처럼 배열로 적어요. 같은 key면 같은 데이터로 보고 **요청을 한 번만** 해요. key에 쓰인 값(날짜)이 바뀌면 다른 데이터로 보고 새로 요청해요(⑦의 의존성 배열과 같은 역할).
- **staleTime = 신선한 기간**. 이 자료는 30초로 설정했어요. 30초 안에는 캐시만 쓰고, 지나면 "낡음"으로 표시해 두었다가 **화면에 다시 쓰일 때**(화면 진입, 브라우저 탭으로 돌아옴) 뒤에서 새로 받아요. 이미 있는 값을 먼저 보여 주니 `불러오는 중…`이 다시 안 떠요.
- **`isPending`**(처음이라 데이터가 아예 없음) vs **`isFetching`**(데이터는 있고 뒤에서 새로 받는 중)을 구분해요. 앞은 로딩 화면, 뒤는 작은 표시만.
- `gcTime`(기본 5분): 아무 화면도 안 쓰는 캐시를 지우기 전까지 기다리는 시간.

### 원리 5: 저장(mutation) 후 캐시 무효화
```mermaid
sequenceDiagram
  participant P as 약 등록 화면
  participant M as useMutation
  participant S as 서버
  participant QC as QueryClient 캐시
  participant L as 약 목록 화면
  P->>M: create.mutate(input)
  M->>S: createMedication(input)
  S-->>M: 새 약
  M->>QC: invalidateQueries(['medications'])<br/>"이 캐시는 낡았음"
  P->>L: navigate('/medications')
  L->>QC: useQuery(['medications'])
  QC-->>L: 일단 옛 목록 → 뒤에서 다시 요청 → 새 목록
```
- 저장 뒤 캐시를 직접 고치지 않고 **"낡았다"고 표시(무효화)** 만 해요. 그러면 그 데이터를 쓰는 화면이 알아서 새로 받아요. 서버가 진실의 원천이니까요(모듈 ⑨ 원리 1의 서버 버전).
- key가 **배열 앞부분으로 매칭**돼서 `invalidateQueries({ queryKey: ['intakes'] })` 하나로 오늘·달력·통계의 복용 기록 캐시가 **한꺼번에** 무효화돼요. 모듈 ⑨ 직접 해보기 "생각해 보기"(달력이 오늘 체크 상태를 보려면?)의 답이에요.

## 따라치기

### 1. 설치
```bash
cd frontend
npm install react-router@8 @tanstack/react-query@5
```

### 2. 서버 데이터 훅 `src/api/queries.ts`
```ts
// 모듈 ⑩ 서버 데이터는 TanStack Query로: "무엇을(queryKey) 어떻게 가져오나(queryFn)"만 적으면
// 캐시·로딩·에러·재요청·중복 요청 합치기를 라이브러리가 맡아요.
import { useMutation, useQuery, useQueryClient } from '@tanstack/react-query';
import type { IntakeStatus } from '@shared';
import type { NewMedication } from '../domain/newMedication.ts';
import { createMedication, deleteIntake, getIntakes, getMedications, getSchedules, saveIntake } from './api.ts';

// queryKey는 캐시의 "주소". 배열 앞부분이 같으면 한꺼번에 무효화할 수 있어요
export const keys = {
  medications: ['medications'] as const,
  schedules: ['schedules'] as const,
  intakesAll: ['intakes'] as const,
  intakes: (from: string, to: string) => ['intakes', from, to] as const,
};

export function useMedications() {
  return useQuery({ queryKey: keys.medications, queryFn: getMedications });
}

export function useSchedules() {
  return useQuery({ queryKey: keys.schedules, queryFn: getSchedules });
}

export function useIntakes(from: string, to: string) {
  return useQuery({ queryKey: keys.intakes(from, to), queryFn: () => getIntakes(from, to) });
}

export function useCreateMedication() {
  const queryClient = useQueryClient();
  return useMutation({
    mutationFn: (input: NewMedication) => createMedication(input),
    // 성공하면 약 목록·일정 캐시를 "낡음"으로 표시 → 보고 있는 화면이 있으면 자동으로 다시 가져옴
    // (일정도 새로 생겼으니 오늘 화면에 바로 나오게)
    onSuccess: () => {
      queryClient.invalidateQueries({ queryKey: keys.medications });
      queryClient.invalidateQueries({ queryKey: keys.schedules });
    },
  });
}

// 복용 체크·취소. status가 null이면 취소(기록 삭제)
export interface IntakeChange {
  scheduleId: number;
  date: string;
  time: string;
  status: IntakeStatus | null;
}

export function useChangeIntake() {
  const queryClient = useQueryClient();
  return useMutation({
    mutationFn: async ({ scheduleId, date, time, status }: IntakeChange): Promise<void> => {
      if (status === null) await deleteIntake(scheduleId, date, time);
      else await saveIntake(scheduleId, date, time, status);
    },
    // ['intakes'로 시작하는 모든 캐시] = 오늘 화면, 달력, 통계가 다 새로 고쳐짐
    onSuccess: () => queryClient.invalidateQueries({ queryKey: keys.intakesAll }),
  });
}
```
- `keys` 객체: queryKey를 한 곳에서 만들어 오타를 막아요. `as const`는 배열을 읽기 전용 튜플로(2단계 ⑥).
- `useQuery({ queryKey, queryFn })`: 모듈 ⑧ `useTodayData`가 하던 일(로딩·에러·데이터 + 캐시)을 대신해요.
- `useChangeIntake`의 `mutationFn`: 체크면 저장, `status: null`이면 삭제. 성공하면 `['intakes'...]` 전부 무효화.

### 3. 앱 뼈대 `src/App.tsx`
```tsx
// 모듈 ⑩ 앱의 뼈대: 서버 데이터 캐시(QueryClient) + 사용자 Context + 주소별 화면(Routes)
import { QueryClient, QueryClientProvider } from '@tanstack/react-query';
import { BrowserRouter, Route, Routes } from 'react-router';
import { CurrentUserProvider } from './context/CurrentUserProvider.tsx';
import { Layout } from './pages/Layout.tsx';
import { TodayPage } from './pages/TodayPage.tsx';
import { CalendarPage } from './pages/CalendarPage.tsx';
import { StatsPage } from './pages/StatsPage.tsx';
import { MedicationsPage } from './pages/MedicationsPage.tsx';
import { NewMedicationPage } from './pages/NewMedicationPage.tsx';
import { NotFoundPage } from './pages/NotFoundPage.tsx';

// 캐시 저장소는 앱 전체에 하나. 컴포넌트 바깥에서 만들어야 렌더링마다 새로 생기지 않아요
const queryClient = new QueryClient({
  defaultOptions: {
    queries: { staleTime: 30_000 }, // 받아 온 데이터를 30초 동안은 "신선"하다고 보고 다시 요청 안 함
  },
});

const DEMO_USER = { id: 1, nickname: '나' };

export default function App() {
  return (
    <QueryClientProvider client={queryClient}>
      <CurrentUserProvider user={DEMO_USER}>
        <BrowserRouter>
          <Routes>
            {/* 부모 Route(Layout) 안에 자식 Route들 → Layout의 <Outlet/> 자리에 그려짐 */}
            <Route element={<Layout />}>
              <Route index element={<TodayPage />} />
              <Route path="calendar" element={<CalendarPage />} />
              <Route path="stats" element={<StatsPage />} />
              <Route path="medications" element={<MedicationsPage />} />
              <Route path="medications/new" element={<NewMedicationPage />} />
              <Route path="*" element={<NotFoundPage />} />
            </Route>
          </Routes>
        </BrowserRouter>
      </CurrentUserProvider>
    </QueryClientProvider>
  );
}
```
- `QueryClient`는 **컴포넌트 바깥**에서 한 번 만들어요. 안에서 만들면 렌더링마다 캐시가 새로 생겨요(모듈 ⑥ 더 깊이 "안에서 정의" 함정과 같은 이유).
- `<Route element={<Layout />}>`에 `path`가 없으면 "주소는 안 먹고 틀만 그리는" 부모 라우트예요.
- `index`: 부모 주소(`/`) 그대로일 때의 자식.
- `path="*"`: 위에서 안 맞은 모든 주소(404).

### 4. 공통 틀 `src/pages/Layout.tsx`
```tsx
// 모듈 ⑩ 모든 화면이 공유하는 틀: 위쪽 메뉴 + 아래에 현재 주소의 화면(Outlet)
import { NavLink, Outlet } from 'react-router';

const MENU = [
  { to: '/', label: '오늘' },
  { to: '/calendar', label: '달력' },
  { to: '/stats', label: '통계' },
  { to: '/medications', label: '내 약' },
];

export function Layout() {
  return (
    <>
      <nav className="nav">
        {MENU.map((m) => (
          // NavLink는 현재 주소와 맞으면 class="active"를 붙여 줌. end: '/'가 모든 주소에 맞지 않게
          <NavLink key={m.to} to={m.to} end={m.to === '/'}>
            {m.label}
          </NavLink>
        ))}
      </nav>
      <main>
        <Outlet />
      </main>
    </>
  );
}
```
`src/index.css`에 추가:
```css
/* 모듈 ⑩ 메뉴 */
.nav {
  display: flex;
  gap: 16px;
  padding: 8px 0 16px;
  border-bottom: 1px solid #ddd;
  margin-bottom: 16px;
}
.nav a {
  text-decoration: none;
  color: #555;
}
.nav a.active {
  color: #000;
  font-weight: bold;
  border-bottom: 2px solid #2e86de;
}
.notice {
  color: seagreen;
}
```

### 5. 오늘 화면을 Query로 `src/pages/TodayPage.tsx`
```tsx
// 모듈 ⑩ 오늘 복용 화면: useEffect 대신 TanStack Query 훅으로 데이터 가져오기
import { useState } from 'react';
import type { IntakeStatus } from '@shared';
import { useChangeIntake, useIntakes, useMedications, useSchedules } from '../api/queries.ts';
import { toDateString } from '../api/fakeServer.ts';
import { dosesOn, type PlannedDose } from '../domain/doses.ts';
import { fromRecords } from '../domain/intakeReducer.ts';
import { TodayDoseList } from '../components/TodayDoseList.tsx';
import { TodaySummary } from '../components/TodaySummary.tsx';
import { useNow } from '../hooks/useNow.ts';

export function TodayPage() {
  const [date] = useState(() => toDateString(new Date()));
  const meds = useMedications();
  const schedules = useSchedules();
  const intakes = useIntakes(date, date);
  const change = useChangeIntake();
  const nowHHmm = useNow(30_000).toTimeString().slice(0, 5);

  // 세 요청 중 하나라도 실패/로딩이면 그에 맞게
  const error = meds.error ?? schedules.error ?? intakes.error;
  if (error) return <p className="error">불러오기 실패: {error.message}</p>;
  if (!meds.data || !schedules.data || !intakes.data) return <p>불러오는 중…</p>;

  const doses = dosesOn(schedules.data, date);
  // 서버 기록이 "원본". 화면용 상태는 거기서 계산만 (⑨의 reducer 대신 캐시가 상태를 들고 있음)
  const statusByKey = fromRecords(intakes.data);
  // 저장 중인 항목은 결과를 기다리지 않고 미리 보여 주기 (mutation의 variables 사용)
  if (change.isPending && change.variables) {
    const v = change.variables;
    const key = `${v.scheduleId}-${v.time}`;
    if (v.status === null) delete statusByKey[key];
    else statusByKey[key] = v.status;
  }

  const handleMark = (d: PlannedDose, status: IntakeStatus) =>
    change.mutate({ scheduleId: d.scheduleId, date, time: d.time, status });
  const handleUndo = (d: PlannedDose) => change.mutate({ scheduleId: d.scheduleId, date, time: d.time, status: null });

  return (
    <section>
      <h1>
        {date} 오늘 복용 <small>(지금 {nowHHmm})</small>
        {intakes.isFetching && <small> · 새로고침 중…</small>}
      </h1>
      <TodaySummary doses={doses} statusByKey={statusByKey} />
      {change.isError && <p className="error">저장하지 못했어요: {change.error.message}</p>}
      <TodayDoseList
        doses={doses}
        medications={meds.data}
        statusByKey={statusByKey}
        onMark={handleMark}
        onUndo={handleUndo}
        nowHHmm={nowHHmm}
      />
    </section>
  );
}
```
⑨에서 달라진 점:
- `useTodayData`와 `TodayBoard`의 reducer가 **없어졌어요**. 복용 기록의 원본은 서버이고, 그 복사본은 Query 캐시가 들고 있으니 화면용 상태를 따로 둘 필요가 없어요. 화면 상태(`statusByKey`)는 캐시 데이터에서 **계산**해요(원리 4 "state를 어디에 둘까" 흐름도의 첫 줄).
- 즉시 반영은 `change.isPending && change.variables`로 해요. 저장 중인 요청의 **입력값**(variables)을 보고 그 항목만 미리 바꿔 보여 줘요. 저장이 끝나면 무효화 → 새 기록을 받아 자연스럽게 이어져요. 실패하면 variables가 사라지니 원래대로 돌아가요(따로 되돌리는 코드가 필요 없어요).
- `src/hooks/useTodayData.ts`는 더는 안 쓰지만, 모듈 ⑧ 복습용으로 남겨 둬도 돼요(지워도 돼요). `intakeReducer.ts`는 `fromRecords`를 계속 쓰니 남겨요.

### 6. 약 목록·등록·404
`src/pages/MedicationsPage.tsx`
```tsx
// 모듈 ⑩ 약 목록 화면
import { Link, useLocation } from 'react-router';
import { useMedications } from '../api/queries.ts';

export function MedicationsPage() {
  const { data, isPending, error } = useMedications();
  // 등록 화면이 navigate(..., { state })로 넘긴 값. 주소창에는 안 보이고 이 이동에만 따라옴
  const createdName = (useLocation().state as { createdName?: string } | null)?.createdName;
  if (isPending) return <p>불러오는 중…</p>;
  if (error) return <p className="error">{error.message}</p>;
  return (
    <section>
      <h1>내 약</h1>
      {createdName && <p className="notice">✅ {createdName} 등록했어요</p>}
      {/* <a href>가 아니라 <Link to>: 페이지를 새로 받지 않고 화면만 바꿈 */}
      <Link to="/medications/new">+ 약 등록</Link>
      <ul>
        {data.map((m) => (
          <li key={m.id}>
            {m.name} {m.strength} {m.memo && <small>({m.memo})</small>}
          </li>
        ))}
      </ul>
    </section>
  );
}
```
`src/pages/NewMedicationPage.tsx` — 모듈 ④의 폼을 **한 글자도 안 고치고** 그대로 써요.
```tsx
// 모듈 ⑩ 약 등록 화면: ④의 폼 + 저장(mutation) + 저장 후 이동
import { useNavigate } from 'react-router';
import { useCreateMedication } from '../api/queries.ts';
import { MedicationForm } from '../components/MedicationForm.tsx';

export function NewMedicationPage() {
  const navigate = useNavigate();
  const create = useCreateMedication();
  return (
    <section>
      <h1>약 등록</h1>
      <MedicationForm
        onSubmit={(input) =>
          create.mutate(input, {
            onSuccess: (med) => navigate('/medications', { state: { createdName: med.name } }),
          })
        }
      />
      {create.isPending && <p>저장 중…</p>}
      {create.isError && <p className="error">저장 실패: {create.error.message}</p>}
    </section>
  );
}
```
`src/pages/NotFoundPage.tsx`
```tsx
import { Link } from 'react-router';

export function NotFoundPage() {
  return (
    <p>
      없는 화면이에요. <Link to="/">오늘 화면으로</Link>
    </p>
  );
}
```
달력·통계는 다음 모듈에서 채울 자리만 만들어 둬요.

`src/pages/CalendarPage.tsx`
```tsx
// 모듈 ⑪에서 채워요
export function CalendarPage() {
  return <h1>달력 (모듈 ⑪)</h1>;
}
```
`src/pages/StatsPage.tsx`
```tsx
// 모듈 ⑫에서 채워요
export function StatsPage() {
  return <h1>통계 (모듈 ⑫)</h1>;
}
```

### 실행 결과 (실제 확인)
| 한 것 | 결과 |
|---|---|
| `/` 열기 | 메뉴 `오늘 달력 통계 내 약`(오늘이 굵게), 0.5초 뒤 오늘 목록 |
| `먹었어요` | **즉시** `1 / 2 복용 (50%)`, 제목 옆에 잠깐 `· 새로고침 중…` (저장 후 다시 받는 중) |
| `내 약` | 주소 `/medications`, 약 4개 목록 |
| `+ 약 등록` → 이름 `루테인`, 함량 `20mg`, 시각 `21:00` → 등록 | `저장 중…` → 주소가 `/medications`로 바뀌고 `✅ 루테인 등록했어요`, 목록 맨 아래 `루테인 20mg` |
| 다시 `오늘` | `불러오는 중…` 없이 **바로** 목록(캐시), 0.5초쯤 뒤 맨 아래에 `21:00 루테인 1정 식후` 카드가 생김 (일정 캐시도 무효화했으니까) |
| 주소창에 `/nope` | `없는 화면이에요. 오늘 화면으로` |
| 브라우저 뒤로가기 | 이전 화면으로 (새로고침 없음) |

## 더 깊이 (선택 실습): 캐시 들여다보기
TanStack Query 공식 개발 도구로 캐시가 어떻게 움직이는지 눈으로 봐요.
```bash
npm install -D @tanstack/react-query-devtools@5
```
`src/App.tsx`에서 import 하나와 `</CurrentUserProvider>` 바로 아래 한 줄을 추가해요.
```tsx
import { ReactQueryDevtools } from '@tanstack/react-query-devtools';
// ...
      </CurrentUserProvider>
      {/* 개발 모드에서만 보이는 캐시 들여다보기 창 (배포 빌드엔 자동으로 빠짐) */}
      <ReactQueryDevtools initialIsOpen={false} />
    </QueryClientProvider>
```
화면 오른쪽 아래 TanStack 로고 버튼을 누르면 캐시 목록이 나와요(실제 확인).
```
Fresh 3 | Fetching 0 | Paused 0 | Stale 0 | Inactive 0
1  ["schedules"]
1  ["intakes","2026-12-21","2026-12-21"]
1  ["medications"]
```
해 볼 것:
| 해 볼 것 | 볼 것 |
|---|---|
| 30초 기다리기 | Fresh → **Stale**(주황)로 바뀜. staleTime이 지남 |
| `내 약`으로 이동 | `["intakes",...]`, `["schedules"]`가 **Inactive**(쓰는 화면이 없음). 5분 지나면 사라짐(gcTime) |
| `먹었어요` | Mutations 탭에 기록, `["intakes",...]`가 잠깐 **Fetching**(무효화 → 다시 받기) |
| 항목 클릭 → Data | 캐시에 든 실제 JSON |
| 앞 숫자 | 그 key를 지금 쓰는 컴포넌트 수 (observers) |

브라우저 개발자 도구 Network 탭은 가짜 서버라 비어 있어요. 6단계에서 진짜 API로 바꾸면 거기 요청이 보여요.

## 직접 해보기
과제마다 **상황 → 만들 것 → 순서 → 힌트 → 확인** 순서예요. 시작 코드의 `TODO`만 채우면 돼요. 정답은 맨 아래 **정답 보기**를 눌러야 보여요. 먼저 직접 해 보고 비교하세요.

### 과제 1. 메뉴에 약 개수 (15분)
**상황**: 메뉴에 `내 약 (4)`처럼 개수를 보여 줘요. 목록 화면처럼 `Layout`에서도 `useMedications()`를 불러요.

| 상황 | 메뉴 |
|---|---|
| 불러오는 중 | `내 약` |
| 샘플 4개 | `내 약 (4)` |
| 약 하나 등록 후 | `내 약 (5)` (새로고침 없이) |

**순서**: `Layout`에서 `const meds = useMedications();` → `MENU.map` 안에서 `/medications`일 때만 개수 붙이기 → 하나 등록해 보기.

**힌트**
- 처음엔 `meds.data`가 `undefined`. 있을 때만 붙여요(모듈 ① 과제 1의 `&&`).
- 등록이 성공하면 `['medications']`를 무효화하죠. 그 key를 보는 **모든 곳**이 새로 받아요(원리 5).

<details><summary>정답 보기</summary>

```tsx
import { useMedications } from '../api/queries.ts';

export function Layout() {
  const meds = useMedications(); // 목록 화면과 같은 queryKey → 같은 캐시
  return (
    <>
      <nav className="nav">
        {MENU.map((m) => (
          <NavLink key={m.to} to={m.to} end={m.to === '/'}>
            {m.label}
            {m.to === '/medications' && meds.data && ` (${meds.data.length})`}
          </NavLink>
        ))}
      </nav>
      <main>
        <Outlet />
      </main>
    </>
  );
}
```
</details>

**확인**: 표의 세 줄이 맞으면 성공.

**생각해 보기**: 약 목록 화면에서는 `Layout`과 `MedicationsPage`가 둘 다 `useMedications()`를 불러요. 요청은 몇 번 나갈까요? (Devtools의 observers 숫자도 봐요.)

<details><summary>정답 보기</summary>

한 번이에요. 같은 queryKey를 보는 컴포넌트가 둘(observers 2)이어도 캐시는 하나라서, 동시에 요청이 필요하면 하나로 합쳐요. 모듈 ⑦의 `useEffect` 방식이었다면 컴포넌트마다 따로 두 번 불렀을 거예요.
</details>

### 과제 2. 주소로 약 하나 강조 (30분)
**상황**: `/medications?highlight=2`로 들어오면 그 약만 **굵게**. 주소에 담으니 새로고침·공유해도 같아요.

| 주소 | 화면 |
|---|---|
| `/medications` | 전부 보통 |
| `?highlight=2` | 오메가3만 굵게 |
| `?highlight=abc` | 전부 보통 |
| `?highlight=-1` | 전부 보통 |

**시작 코드** 먼저 글자 → id 변환을 순수 함수로. `src/lab/tasks/10-task.ts`
```ts
// 모듈 ⑩ 직접 해보기 과제 2: 주소의 ?highlight= 값을 약 id로 바꾸기 (순수 함수)
export function parseHighlight(raw: string | null): number | null {
  // TODO: raw가 null이면 null
  // TODO: 숫자로 바꿀 수 없거나(NaN) 0 이하이면 null
  // TODO: 아니면 그 숫자
  console.log(raw); // 다 만들면 이 줄은 지워요
  return null;
}

// 확인용: node src/lab/tasks/10-task.ts
const cases: [string | null, number | null][] = [
  [null, null],
  ['2', 2],
  ['abc', null],
  ['-1', null],
];
for (const [input, expected] of cases) {
  const actual = parseHighlight(input);
  console.log(actual === expected ? '✅' : '❌', JSON.stringify(input), '→', actual, `(기대 ${expected})`);
}
```

**순서**
1. `parseHighlight` 완성 → `node src/lab/tasks/10-task.ts` 네 줄 ✅
2. **함수만** `src/domain/highlight.ts`로 옮기기(확인용 코드는 빼요. 옮기면 화면 열 때마다 콘솔에 찍혀요)
3. `MedicationsPage`에서 `useSearchParams()`로 읽어서 `parseHighlight`에
4. `m.id`가 같으면 굵게
5. (더 해 보기) 오늘 화면의 약 이름을 `<Link to={`/medications?highlight=${…}`}>`로

**힌트**
- `Number('abc')`는 `NaN`. `NaN`은 `===`로 못 비교해서 `Number.isNaN(x)`.
- `const [searchParams] = useSearchParams(); searchParams.get('highlight')` → `string | null`.

<details><summary>정답 보기</summary>

```ts
// src/domain/highlight.ts
export function parseHighlight(raw: string | null): number | null {
  if (raw === null) return null;
  const id = Number(raw);
  if (Number.isNaN(id) || id <= 0) return null;
  return id;
}
```
```tsx
// MedicationsPage
import { Link, useLocation, useSearchParams } from 'react-router';
import { parseHighlight } from '../domain/highlight.ts';

export function MedicationsPage() {
  const [searchParams] = useSearchParams();
  const highlightId = parseHighlight(searchParams.get('highlight'));
  // …
  <li key={m.id} style={{ fontWeight: m.id === highlightId ? 'bold' : undefined }}>
```
</details>

**확인**: 네 줄 ✅, 화면이 표대로면 성공.

### 과제 3. 등록 화면 취소 버튼 (15분)
**상황**: 등록 화면에서 `취소`를 누르면 **이전 화면**으로 돌아가요.

| 한 것 | 결과 |
|---|---|
| 약 목록 → `+ 약 등록` → `취소` | 약 목록으로 돌아감 |
| 이름을 입력하고 `취소` | 등록 **안 됨** (목록 개수 그대로) |

**순서**: `MedicationForm`에 선택 props `onCancel?: () => void` → 있을 때만 `취소` 버튼 → `NewMedicationPage`에서 `onCancel={() => navigate(-1)}`.

**힌트**
- `navigate(-1)` = 브라우저 뒤로 가기.
- 폼 안 `<button>`은 `type`을 안 적으면 **submit**이에요(모듈 ④). 취소는 `type="button"`.

<details><summary>정답 보기</summary>

```tsx
// MedicationForm
interface MedicationFormProps {
  onSubmit: (input: NewMedication) => void;
  onCancel?: () => void;
}

export function MedicationForm({ onSubmit, onCancel }: MedicationFormProps) {
  // …
  <button type="submit">등록</button>
  {onCancel && (
    <button type="button" onClick={onCancel}>
      취소
    </button>
  )}
```
```tsx
// NewMedicationPage
<MedicationForm onSubmit={…그대로…} onCancel={() => navigate(-1)} />
```
`navigate('/medications')`는 늘 목록으로 가지만, `-1`은 들어오기 **직전 화면**으로 가요.
</details>

**확인**: 표의 두 줄이 맞으면 성공.

## 자주 막히는 곳
- **`Cannot find module 'react-router-dom'`** → v8에는 없어요. `'react-router'`에서 import.
- **`useNavigate() may be used only in the context of a <Router> component`** → `BrowserRouter` 바깥에서 라우터 훅을 썼어요. App의 감싸는 순서 확인.
- **`No QueryClient set, use QueryClientProvider to set one`** → `QueryClientProvider` 바깥에서 `useQuery`를 썼어요.
- **메뉴의 `오늘`이 항상 굵게** → `NavLink to="/"`는 모든 주소의 앞부분과 맞아요. `end`를 붙여요.
- **`<a href>`로 이동했더니 state가 초기화되고 캐시도 날아감** → 페이지 전체를 새로 받았어요. `<Link to>`.
- **등록했는데 목록이 그대로** → `onSuccess`의 `invalidateQueries`를 빠뜨렸거나 queryKey가 달라요(`['medication']` vs `['medications']`). `keys` 객체를 쓰는 이유예요.
- **`data`가 `undefined`일 수 있다는 빨간 줄** → `isPending`/`error`로 먼저 return 하면 그 아래에선 좁혀져요(2단계 ④). 여러 쿼리를 합칠 땐 `!a.data || !b.data`로 검사.

## 체크포인트
- [ ] 메뉴로 다섯 화면을 오가고, 뒤로가기·없는 주소가 동작한다
- [ ] 약 등록 → 목록에 바로 반영, 오늘 화면으로 돌아오면 로딩 없이 캐시로 보이고 새 약 카드가 생긴다
- [ ] `<Link>`가 `<a>`와 다른 점을 History API로 설명할 수 있다
- [ ] 서버 상태와 클라이언트 상태의 차이 세 가지를 말할 수 있다
- [ ] queryKey·staleTime·invalidate가 각각 무슨 일을 하는지 말할 수 있다
- [ ] 커밋: `feat(frontend): 라우팅과 TanStack Query로 서버 데이터 관리`

## 링크 (2026-12-21 확인)
- React Router 공식 문서: https://reactrouter.com/home · 선언형 모드 시작하기: https://reactrouter.com/start/declarative/installation
- React Router v8 발표(바뀐 점): https://remix.run/blog/react-router-v8
- TanStack Query 개요: https://tanstack.com/query/latest/docs/framework/react/overview
- 중요한 기본값(staleTime, gcTime, 다시 불러오는 시점): https://tanstack.com/query/latest/docs/framework/react/guides/important-defaults
- Query Keys: https://tanstack.com/query/latest/docs/framework/react/guides/query-keys
- Mutations / 무효화: https://tanstack.com/query/latest/docs/framework/react/guides/invalidations-from-mutations
- Devtools: https://tanstack.com/query/latest/docs/framework/react/devtools
- React 공식: 데이터 불러오기는 라이브러리 권장 (useEffect 참고서의 "Fetching data with Effects" 절): https://ko.react.dev/reference/react/useEffect#fetching-data-with-effects
- 🎥 라우터·Query의 공식 영상 강의는 확인하지 못했어요. 위 공식 문서(영어)를 기준으로 봐 주세요.

## 학습 기록 틀
- **저장 파일**: `docs/study-log/4-react.md`
- **파일 안 제목**: `### ⑩ 라우팅과 서버 데이터`
- 커밋 메시지 예: `docs: 4단계 ⑩ 학습 기록`
```markdown
### ⑩ 라우팅과 서버 데이터
- SPA에서 화면이 바뀌는 원리 (내 말로):
- 서버 상태를 라이브러리에 맡긴 이유:
- queryKey와 invalidate가 하는 일:
- 막혔던 점과 해결:
```
