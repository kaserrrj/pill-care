# 모듈 ② 컴포넌트와 props

## 목표
- 컴포넌트가 "엘리먼트를 돌려주는 함수"이고, **React가 대신 호출한다**는 걸 이해한다
- props로 값을 내려 주고, `children`으로 안쪽 내용을 넘길 수 있다
- props 타입을 interface로 적고, 선택 props·기본값을 쓸 수 있다
- 컴포넌트를 **순수 함수**로 써야 하는 이유를 설명할 수 있다

## 건너뛰기 체크
1. `<MedicationCard medication={m} />`를 쓰면 `MedicationCard` 함수는 **누가, 언제** 호출할까?
2. 자식 컴포넌트가 받은 props를 직접 고치면 왜 안 될까?
3. 아래에서 `children`에 들어가는 건 무엇일까? `<Card title="약">타이레놀 500mg</Card>`

## 원리 1: 컴포넌트는 React가 호출하는 함수다
모듈 ①에서 JSX가 `{ type, props }` 객체가 된다고 했어요. type 자리에 **함수**가 들어가면 그게 컴포넌트예요.

```tsx
<MedicationCard medication={tylenol} times={['08:00']} />
// ↓ 변환
jsx(MedicationCard, { medication: tylenol, times: ['08:00'] })
// ↓ 결과 객체
{ type: MedicationCard /* 함수 자체 */, props: { medication: ..., times: [...] } }
```
- 이 시점엔 `MedicationCard` 함수가 **아직 실행되지 않았어요**. "이 함수를 이 props로 불러 줘"라는 설명서만 생긴 거예요.
- React가 화면을 만들 때 type이 함수면 `MedicationCard(props)`를 **직접 호출**하고, 돌려받은 JSX를 다시 풀어요. 태그(`'div'` 같은 문자열)만 남을 때까지 반복해요.

```mermaid
flowchart TB
  A["&lt;PropsLab /&gt;<br/>type: PropsLab 함수"] -->|"React가 PropsLab() 호출"| B["section, h1,<br/>&lt;MedicationCard/&gt; ×2"]
  B -->|"MedicationCard(props) 호출"| C["&lt;Card title=...&gt;<br/>children: p, MealBadge"]
  C -->|"Card(props) 호출"| D["article, h3, div, footer"]
  C -->|"MealBadge(props) 호출"| E["span"]
  D --> F["문자열 태그만 남음 → 진짜 DOM으로"]
  E --> F
```
그래서 컴포넌트를 `MedicationCard({...})`처럼 **직접 호출하면 안 돼요.** 그러면 React가 "이건 컴포넌트"라는 걸 몰라서 state(모듈 ③)를 붙일 자리를 만들지 못해요. 항상 `<MedicationCard ... />`로 써요.

Java로 비유하면 컴포넌트는 **프레임워크가 호출하는 콜백**이에요. Spring이 `@GetMapping` 메서드를 직접 부르듯, React가 컴포넌트 함수를 불러요. 우리는 "불렸을 때 무엇을 돌려줄지"만 적어요.

### 원리 2: props는 위에서 아래로만 흐른다 (단방향 데이터 흐름)
```mermaid
flowchart TB
  P["PropsLab<br/>(데이터 주인: sampleMedications)"] -->|"medication, times"| M1["MedicationCard (타이레놀)"]
  P -->|"medication, times"| M2["MedicationCard (오메가3)"]
  M1 -->|"title, children, footer"| C1["Card"]
  M1 -->|"timing"| B1["MealBadge"]
  M1 -.->|"❌ 위로는 못 보냄"| P
```
- props는 **함수의 인자**예요. 부모가 정해서 넘기고, 자식은 **읽기만** 해요.
- 자식이 부모의 데이터를 바꾸고 싶으면? 부모가 "바꾸는 함수"를 props로 내려 주고 자식은 그 함수를 **호출만** 해요(모듈 ④의 `onSubmit`, ⑨의 `onMark`). 데이터의 주인은 언제나 한 곳이에요.
- 이 규칙 덕분에 "이 값이 왜 이렇지?"를 따라갈 때 **위쪽으로만** 찾으면 돼요. jQuery처럼 아무 데서나 DOM을 고치는 구조보다 추적이 쉬워요.

### 원리 3: 컴포넌트는 순수 함수여야 한다
**순수 함수** = 같은 입력이면 항상 같은 결과, 그리고 바깥 세계를 바꾸지 않음. React는 컴포넌트를 이렇게 가정해요.
- **같은 props → 같은 JSX**: React는 필요할 때 컴포넌트를 몇 번이고 다시 부르거나, 결과를 재사용하거나(모듈 ⑫ memo), 순서를 바꿔 부를 수 있어요. 순수해야 이게 안전해요.
- **렌더링 중에 하면 안 되는 것**: 바깥 변수 바꾸기, props·state 객체 직접 고치기, 서버 요청, `document.title` 바꾸기, 타이머 걸기. 이런 **부수 효과**는 이벤트 핸들러(④)나 effect(⑦)에서 해요.
- **StrictMode의 두 번 호출**: `main.tsx`의 `<StrictMode>`는 개발 모드에서 컴포넌트를 **일부러 두 번** 호출해요. 순수하면 두 번 불러도 결과가 같으니 티가 안 나고, 순수하지 않으면 이상한 결과가 바로 보여요(더 깊이 실습). 배포 빌드에서는 한 번만 불러요.
- **Oxlint도 잡아 줘요**: 렌더링 중에 `new Date()`를 부르면 `Cannot call impure function during render`(순수하지 않은 함수 호출) 경고가 나와요. 지금 시각은 부를 때마다 달라서 "같은 입력 → 같은 결과"가 깨지거든요. 시각은 모듈 ⑦⑧에서 state + effect로 다뤄요.

### 원리 4: 화면은 컴포넌트 트리다
앱 전체는 컴포넌트가 컴포넌트를 품는 **트리**예요. 이번 단계가 끝나면 이런 모양이 돼요.
```mermaid
flowchart TB
  App --> Layout
  Layout --> Nav["메뉴 (NavLink×4)"]
  Layout --> Today["TodayPage"]
  Layout --> Cal["CalendarPage"]
  Layout --> Stats["StatsPage"]
  Layout --> Meds["MedicationsPage"]
  Today --> Sum["TodaySummary"]
  Today --> List["TodayDoseList"]
  List --> Badge1["MealBadge ×N"]
  Stats --> Chart["AdherenceChart"]
```
- 트리로 보면 **데이터를 어디에 둘지**(⑨), **어디까지 다시 그려지는지**(⑫)를 판단하기 쉬워요.
- 컴포넌트 나누는 기준: ① 두 번 이상 쓰이는 모양(MealBadge), ② 혼자 이해할 수 있는 덩어리(TodayDoseList), ③ 너무 길어진 함수. Java에서 메서드를 추출하는 기준과 비슷해요.

## 해설: props 타입 패턴
| 하고 싶은 것 | 코드 | 메모 |
|---|---|---|
| props 타입 정하기 | `interface CardProps { title: string }` + `function Card({ title }: CardProps)` | 인자 자리에서 바로 구조 분해 |
| 짧으면 인라인 | `function MealBadge({ timing }: { timing: MealTiming })` | props 하나짜리 |
| 선택 props | `highlight?: boolean` | 안 넘기면 `undefined` |
| 기본값 | `{ highlight = false }: Props` | 구조 분해 기본값 (JS 문법) |
| 안쪽 내용 받기 | `children: ReactNode` | 여는·닫는 태그 사이 JSX. `ReactNode` = 그릴 수 있는 모든 것(JSX, 문자열, 숫자, null, 배열) |
| JSX를 다른 props로 | `footer?: ReactNode` | children이 아닌 "두 번째 슬롯" |
| 함수 넘기기 | `onSubmit: (input: X) => void` | 모듈 ④부터 |
| 문자열 리터럴 유니온 | `timing: MealTiming` | `'BEFORE_MEAL' \| ...`이라 오타면 빨간 줄 |

- 파일 하나에 컴포넌트 하나, **이름은 PascalCase**, 파일 이름도 같게(`MedicationCard.tsx`).
- 이 자료는 `export function` (이름 있는 export)을 써요. `export default`는 import 하는 쪽이 이름을 마음대로 바꿀 수 있어서 검색이 어려워요(App.tsx만 템플릿대로 default).
- props 이름은 **쓰는 쪽 입장**에서: `onSubmit`, `highlight`, `times`. 받는 쪽 구현을 드러내는 이름(`setList` 같은)은 피해요.

## 따라치기

### 1. 예시 데이터 `src/data/sample.ts`
`shared`의 타입으로 화면 연습용 데이터를 만들어요. 3단계에서 내 설계로 필드를 바꿨다면 거기에 맞춰 고쳐요.
```ts
// 화면 연습용 예시 데이터. 모듈 ⑦부터는 가짜 API(src/api)가 이 역할을 맡아요.
import type { Medication, MedicationSchedule } from '@shared';

export const sampleMedications: Medication[] = [
  { id: 1, userId: 1, name: '타이레놀', strength: '500mg', memo: '두통 있을 때', createdAt: '2027-01-02T09:00:00+09:00' },
  { id: 2, userId: 1, name: '오메가3', strength: '1000mg', createdAt: '2027-01-02T09:05:00+09:00' },
  { id: 3, userId: 1, name: '비타민D', strength: '25mcg', createdAt: '2027-01-03T10:00:00+09:00' },
  { id: 4, userId: 1, name: '아목시실린', strength: '250mg', memo: '항생제, 끝까지 먹기', createdAt: '2027-01-04T08:00:00+09:00' },
];

export const sampleSchedules: MedicationSchedule[] = [
  { id: 11, medicationId: 1, schedule: { kind: 'DAILY', times: ['08:00', '20:00'] }, mealTiming: 'AFTER_MEAL', doseQty: 1, startDate: '2027-01-01' },
  { id: 12, medicationId: 2, schedule: { kind: 'DAILY', times: ['08:00'] }, mealTiming: 'AFTER_MEAL', doseQty: 2, startDate: '2026-12-01' },
  { id: 13, medicationId: 3, schedule: { kind: 'WEEKLY', days: [1, 3, 5], time: '09:00' }, mealTiming: 'ANYTIME', doseQty: 1, startDate: '2026-12-01' },
  { id: 14, medicationId: 4, schedule: { kind: 'INTERVAL', everyHours: 8 }, mealTiming: 'BEFORE_MEAL', doseQty: 1, startDate: '2027-01-04', endDate: '2027-01-10' },
];
```

### 2. 가장 작은 컴포넌트 `src/components/MealBadge.tsx`
```tsx
import type { MealTiming } from '@shared';

// 값 → 화면 글자 매핑은 컴포넌트 바깥 상수로 (렌더링마다 새로 만들 필요 없음)
const LABEL: Record<MealTiming, string> = {
  BEFORE_MEAL: '식전',
  AFTER_MEAL: '식후',
  ANYTIME: '아무때나',
};

// props가 하나여도 객체로 받아요. { timing }은 구조 분해
export function MealBadge({ timing }: { timing: MealTiming }) {
  return <span className={`badge badge-${timing.toLowerCase()}`}>{LABEL[timing]}</span>;
}
```
`Record<MealTiming, string>`(2단계 ⑥)이라서 `MealTiming`에 새 값이 생기면 여기서 빨간 줄이 나요. 빠뜨릴 수가 없어요.

### 3. children을 받는 껍데기 `src/components/Card.tsx`
```tsx
import type { ReactNode } from 'react';

interface CardProps {
  title: string;
  children: ReactNode; // 여는 태그와 닫는 태그 사이에 넣은 JSX가 여기로 와요
  footer?: ReactNode; // 선택 props: 없으면 undefined
}

// 껍데기(테두리·제목)만 책임지는 컴포넌트. 안의 내용은 쓰는 쪽이 결정
export function Card({ title, children, footer }: CardProps) {
  return (
    <article className="card">
      <h3>{title}</h3>
      <div>{children}</div>
      {footer && <footer>{footer}</footer>}
    </article>
  );
}
```

### 4. 조합하기 `src/components/MedicationCard.tsx`
```tsx
import type { Medication, MealTiming } from '@shared';
import { Card } from './Card.tsx';
import { MealBadge } from './MealBadge.tsx';

// props 타입: 이 컴포넌트를 쓰려면 무엇을 넘겨야 하는지 적은 "계약서"
interface MedicationCardProps {
  medication: Medication;
  mealTiming: MealTiming;
  doseQty: number; // 한 번에 몇 정 (스케줄 정보)
  times: string[];
  highlight?: boolean; // 선택 props
}

export function MedicationCard({ medication, mealTiming, doseQty, times, highlight = false }: MedicationCardProps) {
  // props는 읽기 전용. medication.name = '...' 처럼 바꾸면 안 돼요(아래 '순수 함수' 참고)
  return (
    <Card
      title={medication.name}
      footer={medication.memo && <small>메모: {medication.memo}</small>}
    >
      <p className={highlight ? 'highlight' : undefined}>
        {medication.strength ?? '함량 모름'} · {doseQty}정 · <MealBadge timing={mealTiming} /> · {times.join(', ')}
      </p>
    </Card>
  );
}
```
- `<Card ...> ... </Card>` 사이의 `<p>...</p>`가 `Card`의 `children`으로 들어가요.
- `doseQty`(한 번에 몇 정)는 약(`Medication`)이 아니라 복용 일정(`MedicationSchedule`)의 정보라 props로 따로 받아요. 같은 약도 일정마다 개수가 다를 수 있어서예요(3단계 설계).
- `medication.strength ?? '함량 모름'`: 함량은 모를 수도 있는 선택 필드라, 없을 때 보여 줄 글자를 정해 둬요.
- `className={highlight ? 'highlight' : undefined}`: `undefined`면 class 속성 자체가 안 붙어요.

### 5. 연습장 `src/lab/02-props.tsx`
```tsx
// 모듈 ② props 연습장: 같은 컴포넌트를 다른 props로 여러 번 써 보기
import { MedicationCard } from '../components/MedicationCard.tsx';
import { sampleMedications } from '../data/sample.ts';

export function PropsLab() {
  const [tylenol, omega] = sampleMedications;
  return (
    <section>
      <h1>오늘 먹을 약</h1>
      {/* 같은 함수(컴포넌트)를 다른 인자(props)로 두 번 호출하는 것과 같아요 */}
      <MedicationCard medication={tylenol} mealTiming="AFTER_MEAL" doseQty={1} times={['08:00', '20:00']} highlight />
      <MedicationCard medication={omega} mealTiming="AFTER_MEAL" doseQty={2} times={['08:00']} />
    </section>
  );
}
```
- `highlight`만 쓰면 `highlight={true}`와 같아요(HTML의 `disabled`처럼).

`src/index.css` 맨 아래에 추가해요.
```css
/* 모듈 ② 카드·배지 */
.card {
  background: #fff;
  border: 1px solid #ddd;
  border-radius: 8px;
  padding: 12px 16px;
  margin-bottom: 12px;
}
.card h3 {
  margin: 0 0 4px;
}
.badge {
  padding: 2px 8px;
  border-radius: 999px;
  font-size: 0.8em;
  background: #eee;
}
.badge-before_meal {
  background: #fff3cd;
}
.badge-after_meal {
  background: #d1f2eb;
}
.highlight {
  font-weight: bold;
}
```
`src/App.tsx`에서 연습장을 바꿔 끼워요.
```tsx
import { PropsLab } from './lab/02-props.tsx';

// 지금은 연습장 컴포넌트를 하나씩 바꿔 끼우며 봐요 (라우팅은 모듈 ⑩)
export default function App() {
  return <PropsLab />;
}
```
화면 결과:
```
오늘 먹을 약
┌ 타이레놀
│ 500mg · 1정 · [식후] · 08:00, 20:00     ← 굵게 (highlight)
└ 메모: 두통 있을 때
┌ 오메가3
└ 1000mg · 2정 · [식후] · 08:00           ← memo가 없어서 footer 없음
```
```bash
npx tsc -b && npm run lint
```

## 더 깊이 (선택 실습 `src/lab/02-deeper.tsx`)
> 보는 법: 파일을 만든 뒤 `App.tsx`에서 지금 연습장 대신 `PropsDeeperLab`을 import 해서 보여 주세요(끝나면 원래대로).
순수하지 않은 컴포넌트가 StrictMode에서 어떻게 드러나는지, props를 고치려 하면 어떻게 되는지 봐요.
```tsx
// 모듈 ② 더 깊이: 순수하지 않은 컴포넌트와 StrictMode

// ── 1. 렌더링 중에 바깥 변수를 바꾸는(순수하지 않은) 컴포넌트 ──
let guestCount = 0; // 컴포넌트 바깥 변수
function ImpureTicket() {
  guestCount += 1; // ❌ 렌더링할 때마다 바깥 값을 바꿈 (부수 효과)
  return <li>대기번호 {guestCount}</li>;
}

// ✅ 같은 기능을 순수하게: 번호를 props로 받음
function PureTicket({ no }: { no: number }) {
  return <li>대기번호 {no}</li>;
}

// ── 2. props를 고치려고 하면? ──
function FrozenProps(props: { label: string }) {
  try {
    (props as { label: string }).label = '바꿔 보기'; // props 객체 자체를 고치기
  } catch (e) {
    console.log('2. props 수정 시도 →', e instanceof Error ? e.message : e);
  }
  return <li>{props.label}</li>;
}

export function PropsDeeperLab() {
  return (
    <section>
      <h2>1. 순수하지 않은 컴포넌트 (개발 모드에서 번호가 이상하게 나와요)</h2>
      <ul>
        <ImpureTicket />
        <ImpureTicket />
        <ImpureTicket />
      </ul>
      <h2>순수한 버전</h2>
      <ul>
        <PureTicket no={1} />
        <PureTicket no={2} />
        <PureTicket no={3} />
      </ul>
      <h2>2. props 고치기</h2>
      <ul>
        <FrozenProps label="원래 값" />
      </ul>
    </section>
  );
}
```
화면과 콘솔 결과:
```
1. 순수하지 않은 컴포넌트
대기번호 2
대기번호 4
대기번호 6        ← 1, 2, 3을 기대했는데!
순수한 버전
대기번호 1
대기번호 2
대기번호 3
2. props 고치기
원래 값

(콘솔) 2. props 수정 시도 → Cannot assign to read only property 'label' of object '#<Object>'   ← 두 번 찍힘
```
| 관찰 | 이유 |
|---|---|
| 2, 4, 6 | StrictMode가 각 컴포넌트를 **두 번씩** 불러서 `guestCount`가 두 번씩 올라가요. 순수했다면 몇 번을 불러도 같은 결과였을 거예요 |
| props 수정이 에러 | React가 개발 모드에서 props 객체를 **얼려(freeze)** 둬요. 배포 빌드에선 에러 없이 조용히 무시되거나 엉뚱하게 동작하니, 처음부터 안 고치는 습관이 중요해요 |
| 콘솔이 두 번 | 이것도 StrictMode의 두 번 호출이에요 |

`npm run lint`를 돌리면 Oxlint가 두 곳을 미리 짚어 줘요.
```
warning react(globals): Cannot reassign variables declared outside of the component/hook
warning react(immutability): This value cannot be modified
```
`main.tsx`에서 `<StrictMode>`를 잠깐 빼고 새로고침하면 1, 2, 3으로 나와요. **버그가 사라진 게 아니라 숨은 것**이에요(다시 넣어 두세요).

## 직접 해보기
과제마다 **상황 → 만들 것 → 순서 → 힌트 → 확인** 순서예요. 시작 코드의 `TODO`만 채우면 돼요. 정답은 맨 아래 **정답 보기**를 눌러야 보여요. 먼저 직접 해 보고 비교하세요.

**시작 코드** `src/lab/tasks/02-task.tsx` (`App.tsx`에서 `Task02`를 보여 주세요)
```tsx
// 모듈 ② 직접 해보기
import { Card } from '../../components/Card.tsx';

// ── 과제 1: 복용 시각 글자 ──
function TimesText({ times }: { times: string[] }) {
  const text = times.join(', '); // TODO: 비어 있으면 '필요할 때'
  return <span>{text}</span>;
}

// ── 과제 2: 복용 개수 ──
// TODO: props 타입(interface DoseCountProps)을 만들고 taken, total을 받기
function DoseCount() {
  return <p>? / ? 복용</p>; // TODO: '1 / 3 복용', 다 먹었으면 뒤에 ' ✅'
}

export function Task02() {
  return (
    <section>
      <h2>과제 1</h2>
      <Card title="타이레놀">
        <TimesText times={['08:00', '20:00']} />
      </Card>
      <Card title="두통약">
        <TimesText times={[]} />
      </Card>
      <h2>과제 2</h2>
      {/* TODO: DoseCount를 0/3, 1/3, 3/3 세 번 */}
      <DoseCount />
    </section>
  );
}
```

### 과제 1. 시각이 없으면 "필요할 때" (10분)
**상황**: 두통약처럼 시각이 없는 약(`times`가 `[]`)은 빈칸 대신 `필요할 때`로 보여요.

| `times` | 화면 |
|---|---|
| `['08:00', '20:00']` | `08:00, 20:00` |
| `[]` | `필요할 때` |

**힌트**
- `[].join(', ')`의 결과는 `''`이고, `''`는 거짓 같은 값이에요.
- `??`는 `null`/`undefined`일 때만, `||`는 거짓 같은 값이면 오른쪽을 써요(2단계 ②).

<details><summary>정답 보기</summary>

```tsx
const text = times.join(', ') || '필요할 때';
```
`??`를 쓰면 `''`는 null이 아니라서 그대로 빈칸이 나와요.
</details>

**확인**: 두통약 카드에 `필요할 때`가 보이면 성공.

### 과제 2. 복용 개수 컴포넌트 (15분)
**상황**: "몇 개 중 몇 개 먹었나"를 보여 주는 작은 컴포넌트를 만들어요.

| props | 화면 |
|---|---|
| `taken={0} total={3}` | `0 / 3 복용` |
| `taken={1} total={3}` | `1 / 3 복용` |
| `taken={3} total={3}` | `3 / 3 복용 ✅` |

**순서**
1. `interface DoseCountProps`에 `taken`, `total`(number)
2. 인자 자리에서 구조 분해로 받기
3. 다 먹었을 때만 ` ✅`
4. `Task02`에서 표의 세 경우로 쓰기

**힌트**
- 타입 자리: `function MedicationCard({ medication }: MedicationCardProps)`처럼 중괄호 뒤에 `: 타입`.
- ✅는 모듈 ①의 `&&`로. 조건은 `taken === total`.

<details><summary>정답 보기</summary>

```tsx
interface DoseCountProps {
  taken: number;
  total: number;
}

function DoseCount({ taken, total }: DoseCountProps) {
  return (
    <p>
      {taken} / {total} 복용{taken === total && ' ✅'}
    </p>
  );
}

// Task02 안
<DoseCount taken={0} total={3} />
<DoseCount taken={1} total={3} />
<DoseCount taken={3} total={3} />
```
</details>

**확인**: 세 줄이 표와 같고, `<DoseCount />`처럼 props를 빼면 VS Code에 빨간 줄이 생기면 성공.

### 과제 3 (선택). 경고 카드 (10분)
`Card`에 선택 props `tone?: 'normal' | 'warning'`(기본 `'normal'`)을 추가해서 `warning`이면 주황 테두리로.

| 쓰는 법 | 화면 |
|---|---|
| `<Card title="타이레놀">` | 회색 테두리 |
| `<Card title="아목시실린" tone="warning">` | 주황 테두리 |

**힌트**: `` className={`card card-${tone}`} ``, CSS에 `.card-warning { border-color: orange; }`, 기본값은 구조 분해에서 `tone = 'normal'`.

<details><summary>정답 보기</summary>

```tsx
interface CardProps {
  title: string;
  children: ReactNode;
  footer?: ReactNode;
  tone?: 'normal' | 'warning';
}

export function Card({ title, children, footer, tone = 'normal' }: CardProps) {
  return (
    <article className={`card card-${tone}`}>
      <h3>{title}</h3>
      <div>{children}</div>
      {footer && <footer>{footer}</footer>}
    </article>
  );
}
```
```css
.card-warning { border-color: orange; }
```
</details>

## 자주 막히는 곳
- **컴포넌트 이름을 소문자로** → 화면에 안 나오고 콘솔에 `The tag <medicationCard> is unrecognized...`. 대문자로 시작해요.
- **`children` 타입을 `JSX.Element`로** → 문자열이나 여러 요소를 넣으면 빨간 줄. `ReactNode`를 써요.
- **`import type`을 안 씀** → `verbatimModuleSyntax` 때문에 `'MealTiming' is a type and must be imported using a type-only import` 에러(2단계 ⑥). `import type { ... }` 또는 `import { type X }`.
- **`footer={medication.memo && ...}`에서 memo가 빈 문자열이면?** `''`가 그려지지만 빈 글자라 안 보여요. 숫자 `0`이면 `0`이 그려져요(모듈 ⑤).
- **같은 컴포넌트를 두 번 썼는데 콘솔 로그가 네 번** → StrictMode라서 정상이에요.

## 체크포인트
- [ ] `PropsLab`에 카드 두 개가 다른 내용으로 보인다
- [ ] "컴포넌트를 누가 언제 호출하나"를 원리 1의 그림으로 설명할 수 있다
- [ ] props가 읽기 전용이고 위→아래로만 흐르는 이유를 말할 수 있다
- [ ] 더 깊이 실습의 2, 4, 6이 왜 나오는지 설명할 수 있다 (선택)
- [ ] 커밋: `feat(frontend): 약 카드 컴포넌트와 props 연습`

## 링크 (2026-12-21 확인)
- 첫 번째 컴포넌트: https://ko.react.dev/learn/your-first-component
- 컴포넌트 import 및 export 하기: https://ko.react.dev/learn/importing-and-exporting-components
- 컴포넌트에 props 전달하기: https://ko.react.dev/learn/passing-props-to-a-component
- 컴포넌트를 순수하게 유지하기: https://ko.react.dev/learn/keeping-components-pure
- 트리로서의 UI 이해하기: https://ko.react.dev/learn/understanding-your-ui-as-a-tree
- React + TypeScript (props 타입): https://ko.react.dev/learn/typescript
- 🎥 생활코딩 React 2022 "컴포넌트 만들기"(한국어): https://opentutorials.org/module/5950/31265 · "props": https://opentutorials.org/module/5950/31266 (JS 기준이라 타입은 위 자료로 보충)

## 학습 기록 틀
- **저장 파일**: `docs/study-log/4-react.md`
- **파일 안 제목**: `### ② 컴포넌트와 props`
- 커밋 메시지 예: `docs: 4단계 ② 학습 기록`
```markdown
### ② 컴포넌트와 props
- 컴포넌트를 누가 언제 호출하나 (내 말로):
- props가 위→아래로만 흐르면 좋은 점:
- 순수 함수여야 하는 이유:
- 막혔던 점과 해결:
```
