# 모듈 ⑫ 차트와 렌더링 최적화

## 목표
- Recharts로 날짜별 달성률 **막대그래프**를 그릴 수 있다
- 컴포넌트가 **언제 다시 렌더링되는지** 규칙으로 말할 수 있다
- `memo` / `useMemo` / `useCallback`이 각각 무엇을 기억하는지, 왜 **참조가 같아야** 효과가 있는지 안다
- "먼저 측정하고 최적화"하는 순서와 **React Compiler**가 무엇을 대신해 주는지 안다
- 결과물: **주간·월간 달성률 그래프**와 자주 놓치는 시간대가 보이는 통계 화면

## 건너뛰기 체크
1. 부모 컴포넌트의 state가 바뀌면, props가 그대로인 자식도 다시 렌더링될까?
2. `memo`로 감싼 자식에 `onPick={() => ...}`를 넘기면 왜 memo가 소용없을까?
3. 모든 컴포넌트를 `memo`로 감싸면 왜 안 좋을까?

## 원리 1: 다시 렌더링되는 규칙
컴포넌트가 다시 렌더링되는 이유는 세 가지뿐이에요.
1. **자기 state**가 바뀜 (set 함수, reducer의 dispatch)
2. **부모가 다시 렌더링됨** → 자식도 기본적으로 전부 다시 (props가 같아도!)
3. 꺼내 쓰는 **Context 값**이 바뀜 (모듈 ⑨)

```mermaid
flowchart TB
  S["StatsPage<br/>state: memo 입력값 바뀜 (1)"] --> T["탭 버튼들<br/>다시 렌더링 (2)"]
  S --> C["AdherenceChart<br/>다시 렌더링 (2)<br/>← 데이터는 그대로인데!"]
  S --> L["메모 입력칸<br/>다시 렌더링 (2)"]
  C --> R["Recharts 내부 수십 개 컴포넌트<br/>전부 다시 (2)"]
```
- 메모 입력칸에 한 글자 칠 때마다 그래프 전체가 다시 렌더링돼요. 모듈 ③에서 말했듯 렌더링은 "계산"이고 DOM은 바뀐 곳만 고치니까 대부분은 **괜찮아요**.
- 문제가 되는 건 렌더링 자체가 **무거울 때**예요: 큰 목록, 차트, 무거운 계산. 이 모듈의 실험실에서 30ms짜리 계산이 키 입력마다 돌면 입력이 버벅이는 걸 느낄 수 있어요.

### 원리 2: 먼저 측정한다
"느릴 것 같아서" 최적화하면 코드만 복잡해져요. **느린 걸 확인하고** 고쳐요.
- 크롬 확장 **React Developer Tools** → Profiler 탭 → ● 녹화 → 화면 조작 → ■ 정지. 어떤 컴포넌트가 몇 ms 걸려 렌더링됐는지, **왜**(props 변경, 부모 렌더링, state) 렌더링됐는지 보여 줘요.
- Components 탭 설정(⚙) → "Highlight updates when components render" 켜면 렌더링되는 영역이 번쩍여요.
- 이 자료처럼 `console.log('XX 렌더링')`을 넣는 것도 가장 간단한 측정이에요.
- 측정은 **배포 빌드에 가깝게**: 개발 모드는 StrictMode 두 번 렌더링, 개발용 검사 때문에 실제보다 느려요(`npm run build && npm run preview`로 확인).

### 원리 3: memo · useMemo · useCallback — 무엇을 기억하나
| 도구 | 기억하는 것 | 다시 계산하는 조건 | 쓰는 곳 |
|---|---|---|---|
| `memo(Component)` | 컴포넌트의 **렌더링 결과** | props 중 하나라도 `Object.is`로 다를 때 | 무거운 자식 (차트) |
| `useMemo(() => 값, [deps])` | **계산 결과 값** | deps 중 하나라도 다를 때 | 무거운 계산, memo 자식에 넘길 객체·배열 |
| `useCallback(fn, [deps])` | **함수 객체** | deps 중 하나라도 다를 때 | memo 자식에 넘길 함수 |

셋이 같이 쓰이는 이유가 핵심이에요. `memo`는 props를 **참조로**(모듈 ③ 원리 4) 비교해요.
```mermaid
flowchart LR
  subgraph NO["❌ 렌더링마다 새로 만듦"]
    P1["부모 렌더링"] --> N1["rates = dailyRates(...)<br/>새 배열 #301"]
    P1 --> F1["onPick = () => ...<br/>새 함수 #302"]
    N1 --> M1{"memo 비교<br/>#300 === #301?"}
    M1 -->|"다름"| X1["자식 다시 렌더링<br/>(memo가 소용없음)"]
  end
  subgraph YES["✅ useMemo·useCallback"]
    P2["부모 렌더링"] --> N2["useMemo → 지난번 배열 #300 그대로"]
    P2 --> F2["useCallback → 지난번 함수 #200 그대로"]
    N2 --> M2{"memo 비교<br/>#300 === #300?"}
    M2 -->|"같음"| X2["자식 건너뜀"]
  end
```
- 내용이 같아도 **새 배열·새 객체·새 함수**면 다른 값이에요. 그래서 memo 자식에게 넘기는 값은 useMemo/useCallback으로 **같은 참조를 유지**해야 해요.
- 원시값(숫자, 문자열)은 값으로 비교하니 걱정 없어요.

### 원리 4: 최적화에도 비용이 있다 — 그리고 React Compiler
memo·useMemo도 **비교하고 기억하는 비용**이 있고, deps를 잘못 적으면 **옛날 값이 보이는 버그**가 생겨요. 그래서 "전부 memo"가 아니라 측정해서 필요한 곳만 써요.

그런데 이 일을 사람이 판단하는 게 번거로워서, React 팀이 **React Compiler**(2025-10 v1.0)를 만들었어요. **빌드할 때** 코드를 분석해서 memo·useMemo·useCallback에 해당하는 처리를 **자동으로** 넣어 줘요.
```mermaid
flowchart LR
  A["내가 쓴 코드<br/>(memo·useMemo 없이)"] -->|"빌드 시 React Compiler"| B["컴포넌트 안의 JSX·계산·함수를<br/>입력이 같으면 재사용하도록 변환"]
  B --> C["props·state가 안 바뀐 부분은<br/>다시 렌더링·계산 안 함"]
```
- 조건: 코드가 **React 규칙을 지켜야** 해요(렌더링 중 순수, props·state 불변, 훅 규칙). 앞 모듈들에서 Oxlint가 낸 `purity`, `immutability`, `globals`, `set-state-in-effect`, `static-components` 경고가 바로 **컴파일러가 최적화를 못 하는 코드**를 알려 주는 규칙들이에요. 규칙을 지키는 습관이 그대로 성능으로 이어져요.
- create-vite에는 이미 `react-compiler-ts` 템플릿이 있을 정도로 자리를 잡았어요. 이 자료는 **원리를 먼저 손으로** 익히려고 기본 템플릿에서 시작했고, 더 깊이 실습에서 켜 봐요.
- 컴파일러를 켜도 memo·useMemo를 아는 건 필요해요. 남의 코드·옛 코드에 잔뜩 있고, 컴파일러가 최적화를 포기한 곳을 직접 고쳐야 할 때가 있어요.

### 원리 5: 차트 라이브러리를 React 방식으로
Recharts는 차트를 **컴포넌트 조합**으로 표현해요. 데이터 배열을 주고 "x축은 label, 막대 높이는 rate"라고 **선언**하면 SVG를 그려 줘요(모듈 ① 원리 3의 선언형).
```tsx
<BarChart data={[{ label: '1/12', rate: 100 }, ...]}>
  <XAxis dataKey="label" />   {/* 각 항목의 label을 x축 글자로 */}
  <YAxis domain={[0, 100]} /> {/* y축 0~100 고정 */}
  <Bar dataKey="rate" />      {/* 각 항목의 rate를 막대 높이로 */}
</BarChart>
```
- 화면 계산(달성률)은 `domain/stats.ts`의 순수 함수가 하고, 차트 컴포넌트는 **그리기만** 해요. 8단계 앱에서 다른 차트 라이브러리를 써도 계산 함수는 그대로예요.
- `ResponsiveContainer`는 부모 너비를 재서 차트 크기를 맞춰요. 높이는 꼭 정해 줘야 해요(안 주면 0이라 안 보여요).

## 따라치기

### 1. 설치
```bash
npm install recharts@3
```

### 2. 통계 계산 `src/domain/stats.ts`
```ts
// 모듈 ⑫ 통계 계산 (순수 함수). 화면은 결과만 그려요
import { eachDayOfInterval, format, subDays } from 'date-fns';
import type { IntakeRecord, MedicationSchedule } from '@shared';
import { dosesOn } from './doses.ts';
import { fromDateString, toDateString } from './date.ts';

export interface DailyRate {
  date: string; // 'YYYY-MM-DD'
  label: string; // 그래프 x축 글자: '1/12'
  planned: number;
  taken: number;
  rate: number; // 0~100. 먹을 약이 없던 날은 null 대신 제외
}

// 기간의 시작일: end 포함 days일
export function rangeStart(end: string, days: number): string {
  return toDateString(subDays(fromDateString(end), days - 1));
}

export function dailyRates(from: string, to: string, schedules: MedicationSchedule[], intakes: IntakeRecord[]): DailyRate[] {
  // 날짜별 TAKEN 개수를 먼저 한 번에 세 둠 (날짜마다 intakes 전체를 다시 훑지 않게)
  const takenByDate = new Map<string, number>();
  for (const r of intakes) {
    if (r.status !== 'TAKEN') continue;
    const d = r.scheduledAt.slice(0, 10);
    takenByDate.set(d, (takenByDate.get(d) ?? 0) + 1);
  }
  return eachDayOfInterval({ start: fromDateString(from), end: fromDateString(to) })
    .map((day) => {
      const date = toDateString(day);
      const planned = dosesOn(schedules, date).length;
      const taken = Math.min(takenByDate.get(date) ?? 0, planned);
      return { date, label: format(day, 'M/d'), planned, taken, rate: planned === 0 ? 0 : Math.round((taken / planned) * 100) };
    })
    .filter((d) => d.planned > 0);
}

// 기간 전체 달성률
export function overallRate(rates: DailyRate[]): number {
  const planned = rates.reduce((sum, d) => sum + d.planned, 0);
  const taken = rates.reduce((sum, d) => sum + d.taken, 0);
  return planned === 0 ? 0 : Math.round((taken / planned) * 100);
}

// 시간대별로 놓친(MISSED) 횟수: 자주 놓치는 시간대 찾기 (건너뜀은 일부러 안 먹은 거라 빼요)
export function missedByTime(intakes: IntakeRecord[]): { time: string; count: number }[] {
  const counts = new Map<string, number>();
  for (const r of intakes) {
    if (r.status !== 'MISSED') continue; // 놓침만 셈 (건너뜀은 일부러 안 먹은 것)
    const time = r.scheduledAt.slice(11, 16);
    counts.set(time, (counts.get(time) ?? 0) + 1);
  }
  return [...counts].map(([time, count]) => ({ time, count })).sort((a, b) => a.time.localeCompare(b.time));
}
```
- `Map`으로 날짜별 TAKEN 개수를 **먼저 한 번** 세 둬요. 날짜(30개)마다 기록 전체를 다시 훑으면 30 × 기록 수만큼 돌아요. 렌더링 최적화 이전에 **계산 방법**부터 가볍게 하는 게 기본이에요.
- `Math.min(taken, planned)`: 데이터가 이상해도 100%를 넘지 않게.
- 먹을 약이 없던 날은 `filter`로 빼서 그래프에 0% 막대가 생기지 않게 해요.

### 3. 차트 컴포넌트 `src/components/AdherenceChart.tsx`
```tsx
// 모듈 ⑫ 날짜별 달성률 막대그래프 (Recharts)
import { memo } from 'react';
import { Bar, BarChart, CartesianGrid, Cell, ResponsiveContainer, Tooltip, XAxis, YAxis } from 'recharts';
import type { DailyRate } from '../domain/stats.ts';

const color = (rate: number) => (rate === 100 ? '#27ae60' : rate >= 50 ? '#f1c40f' : '#e74c3c');

// memo: props(data)가 이전과 같으면(Object.is) 다시 렌더링하지 않고 지난 결과를 재사용
export const AdherenceChart = memo(function AdherenceChart({ data }: { data: DailyRate[] }) {
  console.log('AdherenceChart 렌더링', data.length); // memo 효과를 콘솔로 확인
  return (
    // 부모 너비에 맞춰 크기 조절. 높이는 꼭 정해 줘야 해요
    <ResponsiveContainer width="100%" height={240}>
      <BarChart data={data}>
        <CartesianGrid strokeDasharray="3 3" vertical={false} />
        <XAxis dataKey="label" />
        <YAxis domain={[0, 100]} unit="%" width={48} />
        <Tooltip formatter={(v) => [`${String(v)}%`, '달성률']} />
        <Bar dataKey="rate">
          {/* 막대마다 색을 다르게: Cell을 데이터 순서대로 */}
          {data.map((d) => (
            <Cell key={d.date} fill={color(d.rate)} />
          ))}
        </Bar>
      </BarChart>
    </ResponsiveContainer>
  );
});
```
- `memo(function AdherenceChart(...) {...})`: 이름 있는 함수를 넘겨야 DevTools·에러 메시지에 이름이 보여요.
- `Cell`: 막대마다 색을 다르게(100% 초록, 50% 이상 노랑, 그 밑 빨강).

### 4. 통계 화면 `src/pages/StatsPage.tsx`
```tsx
// 모듈 ⑫ 통계 화면: 주간·월간 달성률 그래프 + 자주 놓치는 시간대
import { useMemo, useState } from 'react';
import { useIntakes, useSchedules } from '../api/queries.ts';
import { todayString } from '../domain/date.ts';
import { dailyRates, missedByTime, overallRate, rangeStart } from '../domain/stats.ts';
import { AdherenceChart } from '../components/AdherenceChart.tsx';

const PERIODS = { week: { label: '주간', days: 7 }, month: { label: '월간', days: 30 } } as const;
type Period = keyof typeof PERIODS;

export function StatsPage() {
  const [period, setPeriod] = useState<Period>('week');
  const [memo, setMemo] = useState(''); // 그래프와 상관없는 state (memo 실험용)
  const [today] = useState(todayString);
  const from = rangeStart(today, PERIODS[period].days);

  const schedules = useSchedules();
  const intakes = useIntakes(from, today);

  // useMemo: 의존 값이 그대로면 지난 계산 결과(같은 배열 객체)를 재사용
  //  → AdherenceChart의 props가 "같은 객체"로 유지돼 memo가 효과를 냄
  const rates = useMemo(
    () => (schedules.data && intakes.data ? dailyRates(from, today, schedules.data, intakes.data) : []),
    [from, today, schedules.data, intakes.data],
  );

  if (schedules.error || intakes.error) return <p className="error">불러오기 실패</p>;

  const missed = intakes.data ? missedByTime(intakes.data) : [];
  const worst = missed.reduce<{ time: string; count: number } | null>((a, b) => (a && a.count >= b.count ? a : b), null);

  return (
    <section>
      <h1>복용 통계</h1>
      <div role="tablist">
        {(Object.keys(PERIODS) as Period[]).map((p) => (
          <button key={p} role="tab" aria-selected={p === period} onClick={() => setPeriod(p)} disabled={p === period}>
            {PERIODS[p].label}
          </button>
        ))}
      </div>
      {intakes.isPending ? (
        <p>불러오는 중…</p>
      ) : (
        <>
          <p className="summary">
            최근 {PERIODS[period].days}일 달성률 <strong>{overallRate(rates)}%</strong>
            {worst && ` · 가장 자주 놓치는 시간 ${worst.time} (${worst.count}번)`}
          </p>
          <AdherenceChart data={rates} />
        </>
      )}
      <label>
        메모 (입력해도 그래프는 다시 그리지 않아요. 콘솔 확인)
        <input value={memo} onChange={(e) => setMemo(e.target.value)} />
      </label>
    </section>
  );
}
```
- `useMemo(... , [from, today, schedules.data, intakes.data])`: Query 캐시가 같은 데이터를 주는 동안은 `schedules.data`가 **같은 참조**라서(캐시가 같은 객체를 돌려줌) rates도 같은 배열로 유지돼요 → `AdherenceChart`의 memo가 효과를 내요.
- `useMemo`가 **early return(`if (error) return`)보다 위**에 있어요. 훅 규칙(모듈 ③⑤).
- 탭 버튼에 `role="tab"`, `aria-selected`: 화면 낭독기가 "탭, 선택됨"으로 읽어요.

### 5. 실험실 `src/lab/12-memo.tsx`
```tsx
// 모듈 ⑫ 렌더링 최적화 실험실: 주소 /lab/memo
import { memo, useCallback, useState } from 'react';

function slowSquare(n: number): number {
  const until = performance.now() + 30; // 일부러 30ms 걸리는 계산
  while (performance.now() < until) {
    /* 바쁜 대기 */
  }
  return n * n;
}

// memo 안 한 자식: 부모가 렌더링되면 무조건 같이 렌더링
function PlainRow({ label }: { label: string }) {
  console.log('PlainRow 렌더링');
  return <li>{label}</li>;
}

// memo 한 자식: props가 이전과 같으면 건너뜀
const MemoRow = memo(function MemoRow({ label, onPick }: { label: string; onPick: () => void }) {
  console.log('MemoRow 렌더링');
  return (
    <li>
      {label} <button onClick={onPick}>선택</button>
    </li>
  );
});

export function MemoLab() {
  const [text, setText] = useState('');
  const [n, setN] = useState(3);
  const [picked, setPicked] = useState(0);

  // ❌ 매 렌더링마다 새 함수 → MemoRow 입장에선 props가 바뀜 → memo가 소용없음
  const pickInline = () => setPicked((p) => p + 1);
  // ✅ useCallback: 의존 값이 그대로면 같은 함수 객체를 재사용
  const pickStable = useCallback(() => setPicked((p) => p + 1), []);

  const squared = slowSquare(n); // 글자 하나 칠 때마다 30ms씩 다시 계산됨 (useMemo로 감싸 보기: 과제)

  return (
    <section>
      <h1>memo 실험 (콘솔을 열고 입력칸에 글자를 쳐 보세요)</h1>
      <input value={text} onChange={(e) => setText(e.target.value)} placeholder="여기에 입력" />
      <p>
        {n}² = {squared} <button onClick={() => setN((v) => v + 1)}>n + 1</button> · 선택 {picked}회
      </p>
      <ul>
        <PlainRow label="memo 없음" />
        <MemoRow label="memo + 매번 새 함수" onPick={pickInline} />
        <MemoRow label="memo + useCallback" onPick={pickStable} />
      </ul>
    </section>
  );
}
```
`src/App.tsx`의 `<Routes>` 안에 연습장 주소를 하나 추가해요(라우터가 생겼으니 이제 App을 바꿔 끼우지 않고 주소로 열어요).
```tsx
import { MemoLab } from './lab/12-memo.tsx';
// ...
              <Route path="lab/memo" element={<MemoLab />} />
              <Route path="*" element={<NotFoundPage />} />
```

### 실행 결과 (실제 확인)
**통계 화면** (`통계` 메뉴):
```
복용 통계
[주간] [월간]
최근 7일 달성률 60% · 가장 자주 놓치는 시간 08:00 (1번)
(막대그래프: 12/15 ~ 12/21, 100%는 초록, 50%는 노랑)
메모 (입력해도 그래프는 다시 그리지 않아요. 콘솔 확인) [      ]
```
| 한 것 | 결과 |
|---|---|
| `월간` | `최근 30일 달성률 70% · 가장 자주 놓치는 시간 08:00 (5번)`, 막대 30개 내외 |
| 메모 칸에 `abc` 입력 | 콘솔에 `AdherenceChart 렌더링`이 **안 찍힘** (memo + useMemo 효과) |
| 막대에 마우스 | 툴팁 `달성률 100%` |

**memo 실험실** (주소 `/lab/memo`, 콘솔 열고 입력칸에 `a` 한 글자):
```
PlainRow 렌더링
PlainRow 렌더링
MemoRow 렌더링      ← "memo + 매번 새 함수" 줄 (memo가 소용없음)
MemoRow 렌더링
                    ← "memo + useCallback" 줄은 안 찍힘
```
(두 번씩은 StrictMode.) 그리고 글자를 빠르게 치면 살짝 버벅여요. 키마다 `slowSquare`(30ms)가 다시 돌기 때문이에요(직접 해보기 과제 1).

## 더 깊이 (선택 실습): React Compiler 켜 보기
원리 4의 컴파일러를 실제로 켜서, **memo를 하나도 안 쓴 코드**가 어떻게 되는지 봐요. 실습이 끝나면 되돌려도 돼요(브랜치에서 해 보는 걸 권해요: `git switch -c try-compiler`).
```bash
npm install -D @rolldown/plugin-babel @babel/core babel-plugin-react-compiler
```
`vite.config.ts`
```ts
import babel from '@rolldown/plugin-babel'
import react, { reactCompilerPreset } from '@vitejs/plugin-react'
import { defineConfig } from 'vite'

// https://vite.dev/config/
export default defineConfig({
  plugins: [react(), babel({ presets: [reactCompilerPreset()] })],
  resolve: {
    tsconfigPaths: true,
  },
})
```
개발 서버를 다시 켜고 `/lab/memo`에서 입력칸에 `a`를 쳐 보면(실제 확인):
```
(콘솔에 아무것도 안 찍힘)
```
| 줄 | 컴파일러 끔 | 컴파일러 켬 |
|---|---|---|
| `PlainRow` (memo 없음) | 키마다 렌더링 | **렌더링 안 됨** |
| `MemoRow` + 매번 새 함수 | 키마다 렌더링 | **렌더링 안 됨** (함수를 컴파일러가 기억) |
| `slowSquare(n)` 30ms 계산 | 키마다 실행 → 버벅임 | n이 안 바뀌면 **재사용** → 부드러움 |

- memo·useCallback·useMemo를 **하나도 안 쓴 줄까지** 최적화됐어요. 컴파일러가 "이 JSX는 label이 안 바뀌면 같다", "이 계산은 n이 안 바뀌면 같다"를 분석해서 넣어 줬기 때문이에요.
- 브라우저 개발자 도구 → Sources에서 `12-memo.tsx`를 열면 `_c(…)`, `$[0]` 같은 **캐시 배열** 코드가 보여요. 그게 컴파일러가 넣은 기억 장치예요.
- `@vitejs/plugin-react` 6 문서에는 Rust로 다시 짠 **실험적** 컴파일러 옵션(`react({ compiler: true })`)도 있어요. 이 자료는 안정판인 Babel 방식으로 확인했어요.
- 되돌리기: `git switch main && git branch -D try-compiler` 또는 패키지 제거 후 `vite.config.ts` 원래대로.

## 직접 해보기
과제마다 **상황 → 만들 것 → 순서 → 힌트 → 확인** 순서예요. 시작 코드의 `TODO`만 채우면 돼요. 정답은 맨 아래 **정답 보기**를 눌러야 보여요. 먼저 직접 해 보고 비교하세요.

### 과제 1. 무거운 계산을 useMemo로 (15분)
**상황**: 실험실(`/lab/memo`)의 `slowSquare(n)`(30ms)이 글자를 칠 때마다 다시 돌아서 입력이 끈적해요. `n`이 바뀔 때만 계산하게 해요.

> 더 깊이에서 React Compiler를 켰다면 이 과제 동안은 잠깐 꺼 주세요(컴파일러가 대신 해 줘서 차이가 안 보여요).

| 한 것 | 고치기 전 | 고친 뒤 |
|---|---|---|
| 입력칸에 `abcdef` | 끈적, `slowSquare` 매 글자 실행 | 부드러움, 0번 |
| `n + 1` 클릭 | 실행 | 실행 (`16`) |

**순서**: `slowSquare` 첫 줄에 `console.log('slowSquare 계산', n);` → 세어 보기 → `useMemo`로 감싸기 → 다시 세기.

**힌트**
- 모양: `useMemo(() => 계산, [의존 값])`. 통계 화면의 `rates`와 같아요.
- 계산 안에서 읽는 바깥 값만 의존성에. `text`를 넣으면?

<details><summary>정답 보기</summary>

```tsx
import { memo, useCallback, useMemo, useState } from 'react';

const squared = useMemo(() => slowSquare(n), [n]); // n이 바뀔 때만 다시 계산
```
`text`를 넣으면 글자마다 다시 계산해서 고치기 전과 같아져요. (개발 모드에선 `n + 1` 한 번에 로그가 2번 찍힐 수 있어요. StrictMode라 정상.)
</details>

**확인**: 표의 "고친 뒤"대로 로그가 찍히면 성공.

### 과제 2. 약별 달성률 그래프 (40분)
**상황**: "어떤 약을 자주 빼먹나"를 보려고 **약별** 달성률 막대그래프를 추가해요. 계산을 먼저 순수 함수로 확인해요.

| 2027-01-11(월) ~ 01-13(수) | 먹어야 했던 (planned) | 먹은 (taken) | rate |
|---|---|---|---|
| 오메가3 (id 2, 매일 08:00) | 3 | 2 | 67 |
| 비타민D (id 3, 월·수·금 09:00) | 2 | 2 | 100 |

기간 밖 기록은 세지 않고, rate는 `Math.round`한 정수예요.

**시작 코드** `src/lab/tasks/12-task.ts` (위 표가 확인용 데이터)
```ts
// 모듈 ⑫ 직접 해보기 과제 2: 약별 달성률 (순수 함수)
import type { IntakeRecord, MedicationSchedule } from '@shared';
import { eachDayOfInterval } from 'date-fns';
import { dosesOn } from '../../domain/doses.ts';
import { fromDateString, toDateString } from '../../domain/date.ts';

export interface MedicationRate {
  medicationId: number;
  planned: number; // 기간 동안 먹어야 했던 횟수
  taken: number; // 그중 먹은 횟수
  rate: number; // 0~100
}

export function rateByMedication(
  from: string,
  to: string,
  schedules: MedicationSchedule[],
  intakes: IntakeRecord[],
): MedicationRate[] {
  const days = eachDayOfInterval({ start: fromDateString(from), end: fromDateString(to) }).map(toDateString);
  // TODO 1: days를 돌며 dosesOn(schedules, day)로 약(medicationId)별 planned 세기 (Map<number, number>)
  // TODO 2: intakes 중 TAKEN이고 날짜가 from~to 안인 것을 scheduleId → medicationId로 바꿔 taken 세기
  //         (scheduleId로 스케줄을 찾으려면 schedules.find(...))
  // TODO 3: 약마다 { medicationId, planned, taken, rate } 만들기 (planned가 0인 약은 빼기)
  console.log(days, schedules, intakes, dosesOn); // 다 만들면 이 줄은 지워요
  return [];
}

// 확인용: node src/lab/tasks/12-task.ts
// 2027-01-11(월)~01-13(수) 3일. 오메가3(매일 08시)는 3번 중 2번, 비타민D(월·수·금 09시)는 2번 중 2번 먹음
const schedules: MedicationSchedule[] = [
  { id: 12, medicationId: 2, schedule: { kind: 'DAILY', times: ['08:00'] }, mealTiming: 'AFTER_MEAL', doseQty: 2, startDate: '2026-12-01' },
  { id: 13, medicationId: 3, schedule: { kind: 'WEEKLY', days: [1, 3, 5], time: '09:00' }, mealTiming: 'ANYTIME', doseQty: 1, startDate: '2026-12-01' },
];
const at = (d: string, t: string) => `${d}T${t}:00+09:00`;
const intakes: IntakeRecord[] = [
  { id: 1, userId: 1, scheduleId: 12, scheduledAt: at('2027-01-11', '08:00'), status: 'TAKEN', takenAt: at('2027-01-11', '08:05') },
  { id: 2, userId: 1, scheduleId: 12, scheduledAt: at('2027-01-12', '08:00'), status: 'MISSED' },
  { id: 3, userId: 1, scheduleId: 12, scheduledAt: at('2027-01-13', '08:00'), status: 'TAKEN', takenAt: at('2027-01-13', '08:10') },
  { id: 4, userId: 1, scheduleId: 13, scheduledAt: at('2027-01-11', '09:00'), status: 'TAKEN', takenAt: at('2027-01-11', '09:00') },
  { id: 5, userId: 1, scheduleId: 13, scheduledAt: at('2027-01-13', '09:00'), status: 'TAKEN', takenAt: at('2027-01-13', '09:00') },
  { id: 6, userId: 1, scheduleId: 12, scheduledAt: at('2027-01-20', '08:00'), status: 'TAKEN', takenAt: at('2027-01-20', '08:00') }, // 기간 밖
];
const expected = [
  { medicationId: 2, planned: 3, taken: 2, rate: 67 },
  { medicationId: 3, planned: 2, taken: 2, rate: 100 },
];
const actual = rateByMedication('2027-01-11', '2027-01-13', schedules, intakes).sort((a, b) => a.medicationId - b.medicationId);
const ok = JSON.stringify(actual) === JSON.stringify(expected);
console.log(ok ? '✅ 통과' : '❌ 다름', actual);
```

**순서**
1. TODO 1 → 2 → 3 → `node src/lab/tasks/12-task.ts`가 `✅ 통과`
2. 함수와 `MedicationRate`를 `src/domain/stats.ts`로(확인용 코드 빼고)
3. `src/components/MedicationRateChart.tsx`를 `AdherenceChart` 본떠 만들기(x축 약 이름, 막대 `rate`)
4. `StatsPage`에서 `useMedications()`로 이름을 붙여 넘기기

**힌트**
- planned: `days`마다 `dosesOn(schedules, day)`의 각 dose → `Map`에서 `get(k) ?? 0` 하고 `+1`.
- taken: 기록엔 약 id가 없어요. `schedules.find((s) => s.id === r.scheduleId)?.medicationId`. 날짜는 `r.scheduledAt.slice(0, 10)`을 `from`·`to`와 문자열 비교.
- `TAKEN`만 세요. `SKIPPED`·`MISSED`는 planned에만 들어가요.
- 이름 붙이기: `rates.map((r) => ({ ...r, name }))` + `<XAxis dataKey="name" />`. 렌더링마다 새 배열이니 `useMemo`가 필요한지 측정해 보고 정해요.

<details><summary>정답 보기</summary>

```ts
// TODO 1~3 자리
const planned = new Map<number, number>();
for (const day of days) {
  for (const dose of dosesOn(schedules, day)) {
    planned.set(dose.medicationId, (planned.get(dose.medicationId) ?? 0) + 1);
  }
}

const taken = new Map<number, number>();
for (const r of intakes) {
  const day = r.scheduledAt.slice(0, 10);
  if (r.status !== 'TAKEN' || day < from || day > to) continue;
  const medicationId = schedules.find((s) => s.id === r.scheduleId)?.medicationId;
  if (medicationId === undefined) continue; // 지워진 스케줄
  taken.set(medicationId, (taken.get(medicationId) ?? 0) + 1);
}

// planned에 있는 약만 → 0으로 나눌 일이 없음
return [...planned].map(([medicationId, p]) => {
  const t = taken.get(medicationId) ?? 0;
  return { medicationId, planned: p, taken: t, rate: Math.round((t / p) * 100) };
});
```
```tsx
// src/components/MedicationRateChart.tsx
import { memo } from 'react';
import { Bar, BarChart, CartesianGrid, ResponsiveContainer, Tooltip, XAxis, YAxis } from 'recharts';
import type { MedicationRate } from '../domain/stats.ts';

export type NamedRate = MedicationRate & { name: string };

export const MedicationRateChart = memo(function MedicationRateChart({ data }: { data: NamedRate[] }) {
  return (
    <ResponsiveContainer width="100%" height={240}>
      <BarChart data={data}>
        <CartesianGrid strokeDasharray="3 3" vertical={false} />
        <XAxis dataKey="name" />
        <YAxis domain={[0, 100]} unit="%" width={48} />
        <Tooltip formatter={(v) => [`${String(v)}%`, '달성률']} />
        <Bar dataKey="rate" fill="#3498db" />
      </BarChart>
    </ResponsiveContainer>
  );
});
```
```tsx
// StatsPage: rates 계산 아래 (early return보다 위)
const meds = useMedications();
const medRates = useMemo(() => {
  if (!schedules.data || !intakes.data || !meds.data) return [];
  return rateByMedication(from, today, schedules.data, intakes.data).map((r) => ({
    ...r,
    name: meds.data.find((m) => m.id === r.medicationId)?.name ?? '(삭제된 약)',
  }));
}, [from, today, schedules.data, intakes.data, meds.data]);

// JSX: <AdherenceChart …/> 아래
<h2>약별 달성률</h2>
<MedicationRateChart data={medRates} />
```
</details>

**확인**: Node 결과 `✅ 통과`, 통계 화면에 약마다 막대가 나오고 `주간`↔`월간`에 따라 높이가 바뀌면 성공.

### 과제 3 (선택). 기간 탭을 주소로 (15분)
**상황**: `월간`을 보다 새로고침하면 `주간`으로 돌아가요. 보는 방식은 주소에 두면 유지돼요(모듈 ⑪ 원리 5).

| 주소 | 탭 |
|---|---|
| `/stats` | 주간 |
| `?period=month` | 월간 |
| `?period=year` | 주간 (잘못된 값) |

**순서**: `useState<Period>('week')` 지우기 → `useSearchParams()`로 읽기 → 잘못된 값이면 `'week'` → 탭 클릭은 `setSearchParams({ period: p })`.

**힌트**: `raw === 'month' ? 'month' : 'week'`도 되고 `raw in PERIODS`로 검사해도 돼요. 기간이 하나 늘면 어느 쪽이 덜 고쳐도 될까요?

<details><summary>정답 보기</summary>

```tsx
import { useSearchParams } from 'react-router';

const [searchParams, setSearchParams] = useSearchParams();
const raw = searchParams.get('period');
const period: Period = raw === 'month' ? 'month' : 'week';

// 탭 버튼
onClick={() => setSearchParams({ period: p })}
```
기간이 늘어날 수 있다면 `PERIODS`에 있는지로 검사하는 쪽이 `PERIODS`만 고치면 돼서 좋아요.
</details>

**확인**: 세 주소의 탭이 표와 같으면 성공.

## 자주 막히는 곳
- **차트가 안 보임(높이 0)** → `ResponsiveContainer`에 `height`를 숫자로 주거나, 부모에 높이를 줘요.
- **memo 했는데 계속 렌더링** → 넘기는 props 중에 렌더링마다 새로 만드는 객체·배열·함수가 있어요. 원리 3의 그림. React DevTools Profiler의 "Why did this render?"로 어느 props인지 확인.
- **useMemo deps를 빠뜨려 옛날 값** → Oxlint `exhaustive-deps` 경고를 따라 deps를 채워요.
- **`npm run build`에서 `(!) Some chunks are larger than 500 kB`** → Recharts가 커서 나오는 **경고**예요(에러 아님). 화면별로 나눠 불러오기(코드 분할)는 7단계 배포에서 다뤄요.
- **컴파일러를 켰더니 이상하게 동작** → 렌더링 중 바깥 값 변경, props 수정처럼 규칙을 어긴 코드가 있어요. 앞 모듈 실험실의 일부러 틀린 예(02-deeper, 03-state의 BrokenCounter)는 컴파일러가 최적화를 건너뛰거나 결과가 달라질 수 있어요.

## 체크포인트
- [ ] 통계 화면에 주간·월간 그래프와 놓치는 시간대가 나온다
- [ ] 메모 입력 중에 그래프가 다시 렌더링되지 않는 걸 콘솔로 확인했다
- [ ] 다시 렌더링되는 세 가지 이유를 말할 수 있다
- [ ] memo가 소용없어지는 경우를 "참조 비교"로 설명할 수 있다
- [ ] React Compiler가 무엇을 해 주는지, 왜 규칙(순수성)이 중요한지 말할 수 있다
- [ ] 커밋: `feat(frontend): 달성률 그래프와 렌더링 최적화`

## 링크 (2026-12-21 확인)
- memo 참고서: https://ko.react.dev/reference/react/memo
- useMemo 참고서: https://ko.react.dev/reference/react/useMemo
- useCallback 참고서: https://ko.react.dev/reference/react/useCallback
- React Compiler 소개: https://react.dev/learn/react-compiler/introduction · 설치: https://react.dev/learn/react-compiler/installation
- React Compiler v1.0 발표: https://react.dev/blog/2025/10/07/react-compiler-1
- React Developer Tools: https://react.dev/learn/react-developer-tools
- Recharts 공식(예제·API): https://recharts.github.io/
- 🎥 영상(React Conf 2024 공식, 영어): Lauren Tan, "Forget About Memo" https://www.youtube.com/watch?v=lvhPq5chokM (memo를 왜 손으로 안 해도 되게 됐나)
- 🎥 영상(React Conf 2021 공식, 영어): Xuan Huang, "React without memo" https://www.youtube.com/watch?v=lGEMwh32soc (컴파일러 아이디어의 시작, 선택)

## 학습 기록 틀
- **저장 파일**: `docs/study-log/4-react.md`
- **파일 안 제목**: `### ⑫ 차트와 렌더링 최적화`
- 커밋 메시지 예: `docs: 4단계 ⑫ 학습 기록`
```markdown
### ⑫ 차트와 렌더링 최적화
- 다시 렌더링되는 세 가지 이유:
- memo가 효과를 내려면 필요한 것:
- React Compiler를 켜 보고 달라진 점 (선택):
- 막혔던 점과 해결:
```
