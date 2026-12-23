# 모듈 ⑪ 메인 달력과 날짜 처리

## 목표
- **날짜**(달력의 하루)와 **시각**(시간선 위의 한 순간)을 구별하고, 각각 어떤 문자열로 주고받는지 안다
- JS `Date`의 함정(시간대, 0부터 시작하는 월, 바뀌는 객체)을 알고 피할 수 있다
- date-fns로 한 달 달력 격자를 계산할 수 있다
- 보고 있는 달을 **주소(`?month=`)** 에 두고, 날짜 상세를 **경로(`/calendar/:date`)** 로 만들 수 있다
- 결과물: 날짜별 복용 상태가 색으로 보이는 **메인 달력**과 **날짜 상세** 화면

## 건너뛰기 체크
1. `new Date('2027-01-12').getDate()`는 한국에서 12, 뉴욕에서 11이 나와요. 왜일까?
2. 복용 "예정일"과 "실제로 먹은 시각"은 각각 어떤 모양의 문자열로 서버와 주고받는 게 좋을까?
3. 1월 31일에 1개월을 더하면 며칠이 되어야 할까?

## 원리 1: 날짜와 시각은 다른 것이다
| | 날짜 (달력의 하루) | 시각 (한 순간) |
|---|---|---|
| 뜻 | "1월 12일" — 사람이 달력에서 보는 칸 | "1월 12일 08:00 한국 시간" — 지구 어디서 봐도 같은 순간 |
| 시간대 | **없음** | **있음** (같은 순간도 서울 08:00, 뉴욕 전날 18:00) |
| 이 앱에서 | 복용 예정일, 스케줄 시작·종료일, 달력 칸 | 먹어야 했던 시각(scheduledAt), 실제로 먹은 시각(takenAt) |
| 주고받는 모양 | `'2027-01-12'` | `'2027-01-12T08:00:00+09:00'` (ISO 8601 + 시간대) |
| Java 대응 | `LocalDate` | `OffsetDateTime` / `Instant` |
| DB(3단계) | `DATE` | `TIMESTAMPTZ` |

2단계·3단계에서 정한 약속(날짜는 `'YYYY-MM-DD'`, 시각은 시간대 붙은 ISO)이 바로 이 구분이에요. 둘을 섞으면 "자정 근처 기록이 전날로 집계되는" 버그가 생겨요.

### 원리 2: JS `Date`의 함정
JS의 `Date`는 이름과 달리 **항상 "순간"(밀리초)** 이고, 날짜만 담는 타입이 없어요. 그래서 함정이 많아요(더 깊이 실습에서 직접 확인).
| 함정 | 예 | 결과 |
|---|---|---|
| 날짜만 넣으면 **UTC 자정** | `new Date('2027-01-12')` | 뉴욕에선 1월 **11일** 19시 |
| 월이 **0부터** | `new Date(2027, 1, 1)` | **2월** 1일 |
| **바뀌는 객체** | `d.setDate(d.getDate() + 1)` | 같은 Date를 쓰는 다른 곳도 바뀜 (모듈 ③ 불변성 위반) |
| `toISOString()`은 **항상 UTC** | 서울 1/12 08:00 → `'2027-01-11T23:00:00.000Z'` | `.slice(0, 10)` 하면 **전날**이 나옴 |
| 날짜 계산을 직접 | 1/31 + 30일 = 2월 말? | 윤년, 달마다 다른 일수, 서머타임을 직접 처리해야 함 |

해결은 두 가지예요.
- 날짜 문자열 → Date는 **로컬 자정으로** 읽기: `parse('2027-01-12', 'yyyy-MM-dd', new Date())` 또는 `new Date('2027-01-12T00:00:00')`.
- 계산·형식은 **라이브러리**에 맡기기.

### 원리 3: 왜 date-fns인가 (그리고 Temporal)
JS 표준에 새 날짜 API **Temporal**이 들어왔어요(Java의 `java.time`과 아주 비슷: `PlainDate`, `ZonedDateTime`, `Instant`). 하지만 2026-12 기준 지원 현황이 이래요(caniuse 확인).
| 브라우저 | Temporal |
|---|---|
| Chrome·Edge 144+ | ✅ |
| Firefox 139+ | ✅ |
| Safari (Mac) 27.3+ | ✅ |
| **iOS Safari** | ❌ 아직 없음 |

이 앱은 휴대폰에서도 볼 거라(8단계 앱도 같은 계산 함수를 씀) 이번 단계는 **date-fns**를 써요.
- 함수 하나씩 import (`format`, `addMonths`…) → 쓴 것만 번들에 들어가요.
- `Date`를 받아 **항상 새 Date를 돌려줘요**(원본을 안 고침).
- 날짜 계산 로직은 `src/domain/date.ts`에 모아 둬서, 나중에 Temporal로 바꿀 때 이 파일만 고치면 돼요(로드맵의 "교체 가능한 구조"와 같은 생각).

### 원리 4: 달력 격자 계산
한 달 달력은 "1일이 속한 주의 일요일"부터 "말일이 속한 주의 토요일"까지를 7칸씩 자른 거예요.
```mermaid
flowchart LR
  M["'2027-01'"] --> F["1일<br/>2027-01-01 (금)"]
  F --> S["startOfWeek(startOfMonth)<br/>→ 2026-12-27 (일)"]
  F --> E["endOfWeek(endOfMonth)<br/>→ 2027-02-06 (토)"]
  S --> D["eachDayOfInterval<br/>42일 목록"]
  E --> D
  D --> W["7개씩 자르기<br/>→ 6주 × 7일"]
```
- 격자 모양은 **데이터 없이** 날짜만으로 계산돼요. 그래서 데이터를 불러오는 중에도 달력 칸은 바로 그리고, 색만 나중에 칠해요.
- 칸마다 색은 `dayStatus(날짜, 오늘, 스케줄, 기록)`으로 계산: 먹을 약 없음 / 미래 / 다 먹음 / 일부 / 못 먹음. 오늘은 아직 끝나지 않았으니 0개여도 "못 먹음"이 아니라 "일부"로 봐요.
- 복용 기록은 **격자의 첫날~마지막 날**로 한 번에 요청해요. queryKey가 `['intakes', '2026-12-27', '2027-02-06']`이 되고, 달을 넘기면 다른 key라 새로 요청, 돌아오면 캐시(모듈 ⑩).

### 원리 5: 어떤 상태를 주소에 두나
| 상태 | 위치 | 이유 |
|---|---|---|
| 보고 있는 달 | 검색 파라미터 `?month=2027-01` | 새로고침·뒤로가기·공유해도 같은 달. "다음 달" 버튼은 주소만 바꿈 |
| 상세로 본 날짜 | 경로 `/calendar/2027-01-12` | "무엇을" 보는지라 경로가 자연스러움. 달력 칸이 그냥 링크가 됨 |
| 오늘 날짜 | 계산 (`todayString()`) | 바깥 세계(시계)에서 옴 |

`useState`로 달을 들고 있으면 날짜 상세에 갔다가 뒤로 오면 **이번 달로 초기화**돼요(화면이 사라졌다 다시 생기니까, 모듈 ⑥). 주소에 두면 그대로 남아요.

## 따라치기

### 1. 설치
```bash
npm install date-fns@4
```

### 2. 날짜 도우미 `src/domain/date.ts`
```ts
// 모듈 ⑪ 날짜 도우미: 직접 계산하지 않고 date-fns에 맡겨요
import { format, formatISO, parse } from 'date-fns';

// 날짜만: 'YYYY-MM-DD' (시간대 없음. "그 사람 달력의 하루")
export function toDateString(d: Date): string {
  return format(d, 'yyyy-MM-dd'); // 주의: date-fns 형식은 yyyy(연도), dd(일). YYYY·DD는 다른 뜻
}

// 날짜 문자열 → 그날 0시의 Date (로컬 시간대)
export function fromDateString(date: string): Date {
  return parse(date, 'yyyy-MM-dd', new Date());
}

// 날짜 + 'HH:mm' → 시간대 붙은 ISO 8601. 예) '2027-01-12T08:00:00+09:00'
export function toScheduledAt(date: string, time: string): string {
  return formatISO(parse(`${date} ${time}`, 'yyyy-MM-dd HH:mm', new Date()));
}

export function todayString(): string {
  return toDateString(new Date());
}
```
- `formatISO`는 **로컬 시간대 오프셋**을 붙여요(한국이면 `+09:00`). `toISOString()`(항상 UTC `Z`)과 다르게 날짜 부분이 로컬 날짜라서 `.slice(0, 10)`으로 날짜를 꺼내도 안전해요.
- 형식 문자: `yyyy`(연), `MM`(월), `dd`(일), `HH`(24시), `mm`(분). 대문자 `YYYY`·`DD`는 다른 뜻이라 date-fns가 에러를 내요(더 깊이 6번).

### 3. 가짜 서버·API가 새 도우미를 쓰게
모듈 ⑦에서 `fakeServer.ts` 안에 임시로 만든 `toDateString`·`toScheduledAt`(`+09:00` 고정)을 지우고 `domain/date.ts`에서 가져와요.

`src/api/fakeServer.ts` (바뀐 전체)
```ts
// 가짜 서버: 6단계 백엔드가 생기기 전까지 "네트워크 너머의 서버" 역할.
// 메모리에만 저장하므로 새로고침하면 처음 데이터로 돌아가요.
import type { IntakeRecord, Medication, MedicationSchedule } from '@shared';
import { sampleMedications, sampleSchedules } from '../data/sample.ts';
import { dosesOn } from '../domain/doses.ts';
import { toDateString, toScheduledAt } from '../domain/date.ts'; // 모듈 ⑪: 날짜 함수는 domain/date.ts로 옮김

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

seedIntakes(70);

// 약·스케줄 데이터를 같이 쓰는 api 파일에서 쓰도록
export type { IntakeRecord, Medication, MedicationSchedule };
```
`src/api/api.ts`는 import만 바꿔요.
```ts
import { db, respond } from './fakeServer.ts';
import { toDateString, toScheduledAt } from '../domain/date.ts';
```
`src/pages/TodayPage.tsx`도 두 곳만 바꿔요.
```tsx
import { todayString } from '../domain/date.ts';   // fakeServer의 toDateString 대신
// ...
  const [date] = useState(todayString);              // 초기값 함수를 그대로 넘김
```

### 4. 달력 계산 `src/domain/calendar.ts`
```ts
// 모듈 ⑪ 달력 계산: 화면과 상관없는 순수 함수
import { eachDayOfInterval, endOfMonth, endOfWeek, startOfMonth, startOfWeek } from 'date-fns';
import type { IntakeRecord, MedicationSchedule } from '@shared';
import { dosesOn } from './doses.ts';
import { fromDateString, toDateString } from './date.ts';

// 'YYYY-MM' → 달력 칸(일요일 시작, 앞뒤 달 날짜 포함)을 주 단위로 자른 2차원 배열
export function monthGrid(month: string): string[][] {
  const first = fromDateString(`${month}-01`);
  const days = eachDayOfInterval({
    start: startOfWeek(startOfMonth(first)), // 1일이 속한 주의 일요일
    end: endOfWeek(endOfMonth(first)), // 말일이 속한 주의 토요일
  }).map(toDateString);
  const weeks: string[][] = [];
  for (let i = 0; i < days.length; i += 7) weeks.push(days.slice(i, i + 7));
  return weeks;
}

// 하루의 복용 상태 (달력 칸 색)
export type DayStatus = 'NONE' | 'FUTURE' | 'ALL' | 'PARTIAL' | 'MISSED';

export function dayStatus(
  date: string,
  today: string,
  schedules: MedicationSchedule[],
  intakes: IntakeRecord[],
): { status: DayStatus; taken: number; planned: number } {
  const planned = dosesOn(schedules, date).length;
  if (planned === 0) return { status: 'NONE', taken: 0, planned };
  if (date > today) return { status: 'FUTURE', taken: 0, planned };
  const taken = intakes.filter((r) => r.status === 'TAKEN' && r.scheduledAt.startsWith(date)).length;
  // 오늘은 아직 끝나지 않았으니 0개여도 '못 먹음'이 아니라 '일부'로
  const status = taken >= planned ? 'ALL' : taken === 0 && date < today ? 'MISSED' : 'PARTIAL';
  return { status, taken, planned };
}
```

### 5. 달력 화면 `src/pages/CalendarPage.tsx`
```tsx
// 모듈 ⑪ 메인 달력: 주소 ?month=2027-01 이 "지금 보는 달"
import { addMonths, format } from 'date-fns';
import { Link, useSearchParams } from 'react-router';
import { useIntakes, useSchedules } from '../api/queries.ts';
import { dayStatus, monthGrid } from '../domain/calendar.ts';
import { fromDateString, todayString } from '../domain/date.ts';

const WEEKDAYS = ['일', '월', '화', '수', '목', '금', '토'];

export function CalendarPage() {
  const [searchParams, setSearchParams] = useSearchParams();
  const today = todayString();
  // 보는 달을 useState가 아니라 주소에 둠 → 새로고침·뒤로가기·링크 공유해도 같은 달
  const month = searchParams.get('month') ?? today.slice(0, 7);

  const weeks = monthGrid(month);
  const from = weeks[0][0];
  const to = weeks[weeks.length - 1][6];
  const schedules = useSchedules();
  const intakes = useIntakes(from, to); // 달이 바뀌면 queryKey가 바뀌어 새로 요청 (이전 달은 캐시에 남음)

  function move(diff: number) {
    const next = addMonths(fromDateString(`${month}-01`), diff);
    setSearchParams({ month: format(next, 'yyyy-MM') }); // 주소가 바뀌면 → 다시 렌더링
  }

  const error = schedules.error ?? intakes.error;
  return (
    <section>
      <h1>
        <button onClick={() => move(-1)} aria-label="이전 달">◀</button> {month.replace('-', '년 ')}월{' '}
        <button onClick={() => move(1)} aria-label="다음 달">▶</button>
      </h1>
      {error && <p className="error">{error.message}</p>}
      <table className="calendar">
        <thead>
          <tr>{WEEKDAYS.map((w) => <th key={w}>{w}</th>)}</tr>
        </thead>
        <tbody>
          {weeks.map((week) => (
            <tr key={week[0]}>
              {week.map((date) => {
                const inMonth = date.startsWith(month);
                // 데이터가 아직 없으면 칸만 그리고 색은 빼요 (달력 모양은 데이터 없이도 계산 가능)
                const day =
                  schedules.data && intakes.data ? dayStatus(date, today, schedules.data, intakes.data) : null;
                return (
                  <td key={date} className={`${inMonth ? '' : 'other-month'} ${date === today ? 'today' : ''}`}>
                    <Link to={`/calendar/${date}`} className={`day ${day ? `day-${day.status.toLowerCase()}` : ''}`}>
                      <span>{Number(date.slice(8))}</span>
                      {day && day.planned > 0 && day.status !== 'FUTURE' && (
                        <small>
                          {day.taken}/{day.planned}
                        </small>
                      )}
                    </Link>
                  </td>
                );
              })}
            </tr>
          ))}
        </tbody>
      </table>
      <p className="legend">
        <span className="day-all">다 먹음</span> <span className="day-partial">일부</span>{' '}
        <span className="day-missed">못 먹음</span>
      </p>
    </section>
  );
}
```
- 달력은 표 모양 데이터라 `<table>`을 써요. 주(`<tr>`)의 key는 그 주 첫날, 칸(`<td>`)의 key는 날짜 — 둘 다 고유하고 안정적이에요(모듈 ⑤).
- 칸 전체가 `<Link>`라서 누르면 날짜 상세로 가요.
- `aria-label="이전 달"`: 글자 없는 버튼(◀)에 화면 낭독기용 이름. 테스트 도구도 이 이름으로 버튼을 찾아요.

### 6. 날짜 상세 `src/pages/DayDetailPage.tsx`
```tsx
// 모듈 ⑪ 날짜 상세: 주소 /calendar/2027-01-12 의 날짜 부분을 useParams로 읽음
import { format } from 'date-fns';
import { ko } from 'date-fns/locale';
import { Link, useParams } from 'react-router';
import { useIntakes, useMedications, useSchedules } from '../api/queries.ts';
import { dosesOn } from '../domain/doses.ts';
import { fromDateString, todayString } from '../domain/date.ts';
import { fromRecords } from '../domain/intakeReducer.ts';
import { MealBadge } from '../components/MealBadge.tsx';

const LABEL = { TAKEN: '✅ 먹음', SKIPPED: '⏭ 건너뜀', MISSED: '❌ 놓침' } as const;

// 기록이 없을 때: 지난날이면 '기록 없음', 오늘·미래면 '예정'
function statusText(status: keyof typeof LABEL | undefined, date: string): string {
  if (status) return LABEL[status];
  return date < todayString() ? '기록 없음' : '예정';
}

export function DayDetailPage() {
  const { date = '' } = useParams(); // 주소의 :date 자리 값 (항상 문자열 또는 undefined)
  const valid = /^\d{4}-\d{2}-\d{2}$/.test(date); // 주소는 사용자가 아무렇게나 칠 수 있으니 검사
  const meds = useMedications();
  const schedules = useSchedules();
  const intakes = useIntakes(date, date);

  if (!valid) return <p className="error">날짜 형식이 아니에요: {date}</p>;
  if (!meds.data || !schedules.data || !intakes.data) return <p>불러오는 중…</p>;

  const statusByKey = fromRecords(intakes.data);
  const doses = dosesOn(schedules.data, date);
  return (
    <section>
      <Link to={`/calendar?month=${date.slice(0, 7)}`}>← 달력</Link>
      <h1>{format(fromDateString(date), 'M월 d일 (EEE)', { locale: ko })}</h1>
      {doses.length === 0 && <p>먹을 약이 없던 날이에요.</p>}
      <ul className="dose-list">
        {doses.map((d) => (
          <li key={d.key}>
            <span className="time">{d.time}</span> {meds.data.find((m) => m.id === d.medicationId)?.name} {d.doseQty}정{' '}
            <MealBadge timing={d.mealTiming} />
            <span className="status">{statusText(statusByKey[d.key], date)}</span>
          </li>
        ))}
      </ul>
    </section>
  );
}
```
- `format(..., 'M월 d일 (EEE)', { locale: ko })`: `1월 12일 (화)`. 요일 이름은 locale(한국어)로.
- 주소는 사용자가 아무거나 칠 수 있으니 형식부터 검사해요(서버 API의 입력 검증과 같은 생각).

### 7. 라우트 추가 `src/App.tsx`
```tsx
// 모듈 ⑩ 앱의 뼈대: 서버 데이터 캐시(QueryClient) + 사용자 Context + 주소별 화면(Routes)
import { QueryClient, QueryClientProvider } from '@tanstack/react-query';
import { BrowserRouter, Route, Routes } from 'react-router';
import { CurrentUserProvider } from './context/CurrentUserProvider.tsx';
import { Layout } from './pages/Layout.tsx';
import { TodayPage } from './pages/TodayPage.tsx';
import { CalendarPage } from './pages/CalendarPage.tsx';
import { DayDetailPage } from './pages/DayDetailPage.tsx';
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
              <Route path="calendar/:date" element={<DayDetailPage />} />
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
`src/index.css`에 추가:
```css
/* 모듈 ⑪ 달력 */
.calendar {
  width: 100%;
  border-collapse: collapse;
  table-layout: fixed;
}
.calendar td {
  border: 1px solid #eee;
  height: 56px;
  padding: 0;
  vertical-align: top;
}
.calendar .day {
  display: flex;
  flex-direction: column;
  min-height: 56px;
  box-sizing: border-box;
  padding: 4px;
  color: inherit;
  text-decoration: none;
}
.calendar .other-month {
  opacity: 0.35;
}
.calendar .today span {
  font-weight: bold;
  text-decoration: underline;
}
.day-all {
  background: #c8f2d4;
}
.day-partial {
  background: #fff1b8;
}
.day-missed {
  background: #ffd3d3;
}
.legend span {
  padding: 2px 6px;
  border-radius: 4px;
}
```

### 실행 결과 (실제 확인)
`달력` 메뉴를 누르면 이번 달이 나와요(작업 환경에서 2026-12 기준으로 확인한 모양).
```
◀ 2026년 12월 ▶
 일   월   화   수   목   금   토
 29   30   1    2    3    4    5        ← 29·30은 11월이라 흐리게
           1/1  1/2  1/1  2/2  0/1      ← 먹은 수/먹을 수, 칸 색: 초록·노랑·빨강
 ...
 20   21   22 ...                       ← 오늘(21)은 밑줄, 내일부터는 색 없음
[다 먹음] [일부] [못 먹음]
```
| 한 것 | 결과 |
|---|---|
| `◀` | 주소 `/calendar?month=2026-11`, 지난달. 0.5초 뒤 색이 칠해짐 |
| `▶`로 돌아옴 | **바로** 색까지 보임 (캐시) |
| 15일 칸 클릭 | 주소 `/calendar/2026-11-15`, `11월 15일 (일)` 상세 |
| `← 달력` | 보던 달(11월)로 돌아옴 |
| 오늘 칸 클릭 | 아직 안 먹은 항목은 `예정` |
| 주소창에 `/calendar/abc` | `날짜 형식이 아니에요: abc` |
| 오늘 화면에서 체크 → 달력 | 오늘 칸 숫자가 바뀌어 있음 (⑩의 `['intakes']` 무효화 덕분) |

## 더 깊이 (선택 실습 `src/lab/11-dates.ts`)
원리 2의 함정을 직접 확인해요. React와 상관없는 TS라 Node로 실행해요.
```ts
// 모듈 ⑪ 더 깊이: JS Date의 함정과 date-fns
// 실행: node src/lab/11-dates.ts
//       TZ=America/New_York node src/lab/11-dates.ts   (시간대를 바꿔 실행해 비교)
import { addMonths, format, formatISO, parse } from 'date-fns';

console.log('실행 시간대:', Intl.DateTimeFormat().resolvedOptions().timeZone);

// 1. 'YYYY-MM-DD'만 넣으면 UTC 자정으로 읽어요 (시간대에 따라 날짜가 바뀜)
const a = new Date('2027-01-12');
console.log('1. new Date("2027-01-12") → 로컬 날짜:', a.getDate(), '일');

// 2. 시각을 붙이면(시간대 없이) 로컬 시각으로 읽어요
const b = new Date('2027-01-12T00:00:00');
console.log('2. new Date("2027-01-12T00:00:00") → 로컬 날짜:', b.getDate(), '일');

// 3. 월은 0부터 (0 = 1월)
const c = new Date(2027, 1, 1);
console.log('3. new Date(2027, 1, 1) →', format(c, 'yyyy-MM-dd'), '(2월!)');

// 4. Date는 바뀌는(mutable) 객체: setDate가 원본을 고쳐요
const d = new Date(2027, 0, 31);
const e = d;
e.setDate(e.getDate() + 1);
console.log('4. 원본 d도 바뀜:', format(d, 'yyyy-MM-dd'));

// 5. date-fns는 항상 새 Date를 돌려줘요 (원본 그대로)
const jan31 = new Date(2027, 0, 31);
const plus1 = addMonths(jan31, 1);
console.log('5. 1/31 + 1개월 =', format(plus1, 'yyyy-MM-dd'), '/ 원본', format(jan31, 'yyyy-MM-dd'));

// 6. 형식 문자: yyyy-MM-dd (YYYY·DD는 다른 뜻이라 에러)
try {
  console.log(format(jan31, 'YYYY-MM-DD'));
} catch (err) {
  console.log('6. YYYY-MM-DD 형식 →', err instanceof Error ? err.message.slice(0, 60) + '…' : err);
}

// 7. 날짜+시각 → 시간대 붙은 ISO (서버에 보낼 모양)
console.log('7. formatISO →', formatISO(parse('2027-01-12 08:00', 'yyyy-MM-dd HH:mm', new Date())));
console.log('   toISOString →', parse('2027-01-12 08:00', 'yyyy-MM-dd HH:mm', new Date()).toISOString(), '(항상 UTC, Z)');
```
```bash
node src/lab/11-dates.ts
TZ=America/New_York node src/lab/11-dates.ts
```
실제 결과 (서울 / 뉴욕):
| 번호 | 서울 (Asia/Seoul) | 뉴욕 (America/New_York) |
|---|---|---|
| 1. `new Date("2027-01-12")` | 12일 | **11일** ← UTC 자정 = 뉴욕 전날 저녁 |
| 2. `...T00:00:00` 붙임 | 12일 | 12일 ← 로컬 자정으로 읽음 |
| 3. `new Date(2027, 1, 1)` | 2027-02-01 | 2027-02-01 |
| 4. setDate 후 원본 | 2027-02-01 (원본도 바뀜) | 같음 |
| 5. 1/31 + 1개월 | 2027-02-28, 원본 그대로 | 같음 |
| 6. `'YYYY-MM-DD'` | 에러: ``Use `yyyy` instead of `YYYY` ``… | 같음 |
| 7. `formatISO` | `2027-01-12T08:00:00+09:00` | `2027-01-12T08:00:00-05:00` |
| 7. `toISOString` | `2027-01-11T23:00:00.000Z` ← **날짜가 11일** | `2027-01-12T13:00:00.000Z` |

- 1번은 한국에선 우연히 맞아서 **버그를 못 보고 지나가요.** 해외 사용자나 서버(보통 UTC)에서 터져요.
- 7번의 서울 `toISOString`이 핵심이에요. 한국 시각 1월 12일 08시 이전 기록을 `toISOString().slice(0, 10)`으로 날짜를 꺼내면 **전날**로 집계돼요. 그래서 이 앱은 `formatISO`(로컬 오프셋)를 써요.
- 6번은 date-fns가 에러를 던지기 전에 같은 안내를 콘솔에 한 줄 더 찍어요.
- MSYS2 터미널에서 `TZ=...`가 안 먹으면 PowerShell에서 `$env:TZ="America/New_York"; node src/lab/11-dates.ts`로 해 보세요.

## 직접 해보기
과제마다 **상황 → 만들 것 → 순서 → 힌트 → 확인** 순서예요. 시작 코드의 `TODO`만 채우면 돼요. 정답은 맨 아래 **정답 보기**를 눌러야 보여요. 먼저 직접 해 보고 비교하세요.

### 과제 1. "오늘" 버튼 (15분)
**상황**: 다른 달을 보고 있을 때만 `오늘` 버튼이 보이고, 누르면 이번 달로 돌아와요.

오늘이 2027-01-12일 때:

| 주소 | 버튼 | 누르면 |
|---|---|---|
| `/calendar` | 안 보임 | |
| `?month=2027-01` | 안 보임 | |
| `?month=2026-11` | `오늘` | `?month=2027-01` |

**순서**: "이번 달인가"를 `month`와 `today`로 계산 → 아니면 `▶` 뒤에 버튼 → 누르면 `setSearchParams`.

**힌트**
- `today.slice(0, 7)`은 `'2027-01'`. 바로 위 `month` 계산에도 같은 식이 있어요.
- state 없이 **주소만** 바꾸면 화면이 따라와요(원리 5). `move` 함수 참고.

<details><summary>정답 보기</summary>

```tsx
const isThisMonth = month === today.slice(0, 7);

// <h1> 안, ▶ 버튼 뒤
{!isThisMonth && <button onClick={() => setSearchParams({ month: today.slice(0, 7) })}>오늘</button>}
```
</details>

**확인**: 표대로 되고, `오늘`을 누른 뒤 뒤로 가기를 하면 2026-11로 돌아가면 성공(주소라서 방문 기록이 남아요).

### 과제 2. 전날·다음 날 링크 (30분)
**상황**: 날짜 상세 화면에 `‹ 전날` `다음 날 ›` 링크를 둬요. 월말·윤년에서 틀리기 쉬우니 계산을 먼저 순수 함수로 확인해요.

| 지금 주소 | 전날 | 다음 날 |
|---|---|---|
| `/calendar/2027-01-01` | `2026-12-31` | `2027-01-02` |
| `/calendar/2027-02-28` | `2027-02-27` | `2027-03-01` |
| `/calendar/2028-02-28` | `2028-02-27` | `2028-02-29` (윤년) |

**시작 코드** `src/lab/tasks/11-task.ts`
```ts
// 모듈 ⑪ 직접 해보기 과제 2: 전날·다음 날 계산 (순수 함수)
// import { addDays, subDays } from 'date-fns';   ← 필요하면 주석을 풀어요
// import { fromDateString, toDateString } from '../../domain/date.ts';

export function neighborDates(date: string): { prev: string; next: string } {
  // TODO: 'YYYY-MM-DD' → Date → 하루 빼고/더하고 → 다시 'YYYY-MM-DD'
  return { prev: date, next: date };
}

// 확인용: node src/lab/tasks/11-task.ts
const cases: [string, string, string][] = [
  ['2027-01-01', '2026-12-31', '2027-01-02'],
  ['2027-02-28', '2027-02-27', '2027-03-01'],
  ['2028-02-28', '2028-02-27', '2028-02-29'],
];
for (const [input, prev, next] of cases) {
  const r = neighborDates(input);
  const ok = r.prev === prev && r.next === next;
  console.log(ok ? '✅' : '❌', input, '→', r, ok ? '' : `(기대 ${prev}, ${next})`);
}
```

**순서**
1. 위 `import` 두 줄 주석 풀기
2. `neighborDates` 완성 → `node src/lab/tasks/11-task.ts` 세 줄 ✅
3. 함수만 `src/domain/date.ts`로
4. `DayDetailPage`의 `← 달력` 옆에 두 `<Link>`

**힌트**
- `fromDateString` → 그날 0시 `Date`, 끝나면 `toDateString`으로 다시 문자열(원리 2). `new Date('2027-01-01')`은 UTC로 해석돼요.
- `subDays(날짜, 1)`, `addDays(날짜, 1)`. 월말·윤년은 date-fns가 처리해요.

<details><summary>정답 보기</summary>

```ts
import { addDays, subDays } from 'date-fns';

export function neighborDates(date: string): { prev: string; next: string } {
  const d = fromDateString(date);
  return { prev: toDateString(subDays(d, 1)), next: toDateString(addDays(d, 1)) };
}
```
```tsx
// DayDetailPage: statusByKey 계산 아래
const { prev, next } = neighborDates(date);

// JSX
<Link to={`/calendar?month=${date.slice(0, 7)}`}>← 달력</Link> <Link to={`/calendar/${prev}`}>‹ 전날</Link>{' '}
<Link to={`/calendar/${next}`}>다음 날 ›</Link>
```
</details>

**확인**: 세 줄 ✅, 2027-01-01 상세에서 `‹ 전날` → 주소 `2026-12-31`, 제목 `12월 31일 (목)`이면 성공.

### 과제 3 (선택). 월요일 시작 달력 (20분)

| | 첫 칸 | 2027년 1월 첫 줄 |
|---|---|---|
| 지금 | `일` | 12/27(일) ~ 1/2(토) |
| 바꾼 뒤 | `월` | 12/28(월) ~ 1/3(일) |

**순서**: `monthGrid`의 `startOfWeek`·`endOfWeek`에 `{ weekStartsOn: 1 }` → `WEEKDAYS` 순서 맞추기.

**힌트**: 둘 **다** 바꿔야 해요. 하나만 바꾸면 한 주가 6일이나 8일이 돼요.

<details><summary>정답 보기</summary>

```ts
// 매개변수로 받으면 화면에서 고를 수도 있어요 (기본은 일요일 시작)
export function monthGrid(month: string, weekStartsOn: 0 | 1 = 0): string[][] {
  const first = fromDateString(`${month}-01`);
  const days = eachDayOfInterval({
    start: startOfWeek(startOfMonth(first), { weekStartsOn }),
    end: endOfWeek(endOfMonth(first), { weekStartsOn }),
  }).map(toDateString);
  // …자르는 부분 그대로…
}
```
```tsx
const WEEKDAYS = ['월', '화', '수', '목', '금', '토', '일'];
const weeks = monthGrid(month, 1);
```
</details>

**확인**: 첫 줄이 표와 같고 모든 줄이 7칸이면 성공.

### 생각해 보기 (선택)
해외여행 중에 먹은 약은 한국 달력의 어느 날에 찍혀야 할까요? 지금 떠오르는 방법을 적어 두세요. 6단계에서 정해요.

<details><summary>정답 예시</summary>

흔한 방법 두 가지: ① 기록에 시각을 **오프셋 포함**(`2027-01-12T08:00:00+09:00`)으로 저장하고, 달력은 사용자의 "기준 시간대"(예: Asia/Seoul)로 날짜를 계산. ② 스케줄은 "현지 08:00"처럼 벽시계 시각으로 두고, 기록에 그때의 시간대를 함께 저장. 어느 쪽이든 **저장은 정확한 시각, 화면은 정한 시간대로 변환**이 원칙이에요.
</details>

## 자주 막히는 곳
- **달력이 하루씩 밀려 보임** → `new Date('YYYY-MM-DD')`(UTC 자정)를 썼어요. `fromDateString`(로컬 자정)으로.
- **`format(d, 'YYYY-MM-DD')` 에러** → `yyyy-MM-dd`.
- **`Invalid time value`** → `parse`의 형식 문자열과 입력이 안 맞아요(`'2027-1-5'`처럼 0을 안 채움). 입력을 `'2027-01-05'`로.
- **요일이 영어로** → `format(..., 'EEE', { locale: ko })`, import는 `date-fns/locale`.
- **달을 넘겨도 데이터가 안 바뀜** → queryKey에 `from`, `to`가 빠졌어요. key에 쓰인 값이 바뀌어야 새로 요청해요.
- **새로고침하면 체크한 기록이 사라짐** → 가짜 서버가 메모리라 정상이에요. 6단계 진짜 DB에서 해결돼요.

## 체크포인트
- [ ] 달력이 이번 달을 보여 주고, 칸 색과 `먹은 수/먹을 수`가 나온다
- [ ] 이전·다음 달, 날짜 상세, 뒤로 가기가 주소와 함께 동작한다
- [ ] 날짜와 시각의 차이, 각각의 문자열 모양을 말할 수 있다
- [ ] `toISOString().slice(0, 10)`이 왜 위험한지 설명할 수 있다
- [ ] 보는 달을 state가 아니라 주소에 둔 이유를 말할 수 있다
- [ ] 커밋: `feat(frontend): 메인 달력과 날짜 상세`

## 링크 (2026-12-21 확인)
- date-fns 공식: https://date-fns.org/ (함수 목록: https://date-fns.org/docs/Getting-Started)
- date-fns 형식 문자(yyyy vs YYYY): https://github.com/date-fns/date-fns/blob/master/docs/unicodeTokens.md
- MDN Date: https://developer.mozilla.org/ko/docs/Web/JavaScript/Reference/Global_Objects/Date
- MDN Temporal: https://developer.mozilla.org/en-US/docs/Web/JavaScript/Reference/Global_Objects/Temporal
- Temporal 브라우저 지원 현황: https://caniuse.com/temporal
- React Router `useSearchParams`: https://reactrouter.com/api/hooks/useSearchParams
- 🎥 공식 영상은 확인하지 못했어요.

## 학습 기록 틀
- **저장 파일**: `docs/study-log/4-react.md`
- **파일 안 제목**: `### ⑪ 메인 달력과 날짜 처리`
- 커밋 메시지 예: `docs: 4단계 ⑪ 학습 기록`
```markdown
### ⑪ 메인 달력과 날짜 처리
- 날짜와 시각의 차이 (내 말로):
- JS Date 함정 중 가장 놀란 것:
- 달력 격자를 계산하는 순서:
- 막혔던 점과 해결:
```
