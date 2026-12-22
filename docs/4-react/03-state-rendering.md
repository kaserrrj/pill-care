# 모듈 ③ state와 렌더링

## 목표
- 일반 변수로는 화면이 안 바뀌고 **state**여야 바뀌는 이유를 설명할 수 있다
- 렌더링의 3단계(**트리거 → 렌더 → 커밋**)를 그림으로 설명할 수 있다
- state가 **스냅숏**이라는 것, 그래서 `setCount(count + 1)` 세 번이 +1인 이유를 안다
- 객체·배열 state를 **새로 만들어서** 바꿀 수 있다
- 훅의 규칙(최상위에서만 호출)을 지켜야 하는 이유를 안다

## 건너뛰기 체크
1. 버튼 클릭에서 `setCount(count + 1)`을 세 번 부르면 count는 몇이 될까? `setCount(c => c + 1)` 세 번이면?
2. `setCount(5)`를 부른 **바로 다음 줄**에서 `console.log(count)`를 찍으면 무엇이 나올까?
3. `doses[0].taken = true; setDoses(doses);`는 왜 화면이 안 바뀔까?

## 원리 1: 렌더링 = 컴포넌트 함수를 다시 호출하는 것
컴포넌트는 함수라서(모듈 ②), 화면을 바꾸려면 **함수를 다시 불러 새 JSX를 받아야** 해요. 그런데 일반 지역 변수는 두 가지 문제가 있어요.
1. 함수를 다시 부르면 지역 변수는 **처음 값으로 다시 만들어져요**(`let count = 0`이 또 실행).
2. 변수를 바꿔도 React는 **바뀐 줄 몰라서** 함수를 다시 부르지 않아요.

`useState`는 이 두 가지를 해결해요.
- 값을 **React가 컴포넌트 바깥에 보관**해서, 함수를 다시 불러도 이전 값을 돌려줘요.
- set 함수를 부르면 React에게 **"다시 그려 줘"(트리거)** 를 요청해요.

```mermaid
sequenceDiagram
  participant U as 사용자
  participant R as React
  participant C as PillCounter 함수
  participant D as DOM
  Note over R: React 안의 보관함: [count = 0]
  R->>C: 1차 호출 (첫 렌더링)
  C-->>R: useState(0) → 0 / JSX "state: 0알"
  R->>D: 커밋: 버튼 만들기
  U->>D: 클릭
  D->>C: onClick → setCount(0 + 1)
  C->>R: "count를 1로, 다시 그려 줘" (트리거)
  Note over R: 보관함: [count = 1]
  R->>C: 2차 호출 (다시 렌더링)
  C-->>R: useState(0) → 1 (초기값은 무시) / JSX "state: 1알"
  R->>D: 커밋: 바뀐 글자 "0" → "1"만 교체
```

### 원리 2: 트리거 → 렌더 → 커밋 (주방 비유)
React 공식 문서의 비유를 빌리면, React는 식당의 **주방**이고 컴포넌트는 **요리사**예요.
| 단계 | 식당 | React |
|---|---|---|
| ① 트리거 | 손님이 주문 | 첫 화면(`createRoot().render`) 또는 **state 변경**(set 함수) |
| ② 렌더 | 요리사가 요리 | React가 컴포넌트 함수를 호출해 JSX를 받음. 자식 컴포넌트도 차례로 호출 |
| ③ 커밋 | 접시를 테이블에 | React가 이전 결과와 **비교해서 달라진 DOM만** 고침 (비교 방법은 모듈 ⑥) |
| (이후) 페인트 | 손님이 봄 | 브라우저가 화면에 그림 |

```mermaid
flowchart LR
  T["① 트리거<br/>setCount(1)"] --> R["② 렌더<br/>PillCounter() 다시 호출<br/>→ 새 JSX"]
  R --> C["③ 커밋<br/>이전 JSX와 비교<br/>바뀐 글자만 DOM 수정"]
  C --> P["브라우저 페인트"]
```
- **렌더 ≠ DOM 수정**이에요. 렌더는 "계산"이고, DOM은 커밋에서 **바뀐 곳만** 고쳐요. 그래서 렌더링이 자주 일어나도 생각보다 비싸지 않아요(그래도 많아지면 모듈 ⑫).
- 부모가 다시 렌더링되면 **자식도 기본적으로 다시 렌더링**돼요(props가 안 바뀌어도). 막는 방법은 모듈 ⑫의 `memo`.

### 원리 3: state는 스냅숏이다
렌더링 한 번은 그 순간의 state로 찍은 **사진**이에요. 그 렌더링 안의 `count`, 그 안에서 만든 이벤트 핸들러가 보는 `count`는 **사진 속 값으로 고정**돼요.
```tsx
// count가 0인 렌더링에서 만든 onClick
onClick={() => {
  setCount(count + 1); // setCount(0 + 1)
  setCount(count + 1); // setCount(0 + 1)  ← count는 여전히 0
  setCount(count + 1); // setCount(0 + 1)
  console.log(count);  // 0  ← set 했다고 이 변수가 바로 바뀌지 않음
}}
```
- set 함수는 변수를 바꾸는 게 아니라 **"다음 렌더링에서는 이 값으로"** 라고 예약하는 거예요.
- 그리고 React는 이벤트 핸들러가 **끝날 때까지 기다렸다가** 예약된 변경을 모아 **한 번만** 다시 렌더링해요(**배칭**, batching). 식당 직원이 주문을 하나 받을 때마다 주방에 뛰어가지 않고 테이블 주문을 다 받고 가는 것과 같아요.

**갱신 함수**: 직전 값을 기준으로 계산하고 싶으면 값 대신 함수를 넘겨요.
```tsx
setCount((c) => c + 1); // "대기열의 직전 값 c를 받아 c + 1로"
```
| 호출 | 대기열 | 결과 |
|---|---|---|
| `setCount(count + 1)` ×3 (count=0) | `1로 바꾸기` → `1로 바꾸기` → `1로 바꾸기` | 1 |
| `setCount(c => c + 1)` ×3 | `c→c+1`(0→1) → `c→c+1`(1→2) → `c→c+1`(2→3) | 3 |
| `setCount(count + 5)` 후 `setCount(c => c + 1)` | `5로` → `c→c+1`(5→6) | 6 |

이전 값에 기대는 변경(토글, 증가, 목록에 추가)은 **갱신 함수**를 습관으로 쓰면 안전해요.

### 원리 4: 같은 객체면 "안 바뀜"으로 본다 — 불변성
React는 새 state가 이전과 **같은지 `Object.is`로** 비교해요. 객체·배열은 **참조(주소)** 를 비교하니까, 안쪽을 고치고 같은 배열을 넘기면 "안 바뀜"으로 보고 다시 그리지 않아요.
```mermaid
flowchart LR
  subgraph BAD["❌ 직접 수정"]
    A1["doses (주소 #100)"] -->|"doses[0].taken = true"| A2["doses (여전히 #100)"]
    A2 --> A3["Object.is(#100, #100) = true<br/>→ 안 바뀜, 다시 안 그림"]
  end
  subgraph GOOD["✅ 새로 만들기"]
    B1["doses (#100)"] -->|"map + {...d, taken}"| B2["새 배열 (#200)"]
    B2 --> B3["Object.is(#100, #200) = false<br/>→ 다시 그림"]
  end
```
| 하고 싶은 것 | ❌ 직접 수정 | ✅ 새로 만들기 |
|---|---|---|
| 객체 필드 하나 | `form.name = 'x'` | `{ ...form, name: 'x' }` |
| 배열에 추가 | `list.push(x)` | `[...list, x]` |
| 배열에서 삭제 | `list.splice(i, 1)` | `list.filter((m) => m.id !== id)` |
| 배열 항목 하나 수정 | `list[i].taken = true` | `list.map((d) => d.id === id ? { ...d, taken: true } : d)` |
| 정렬 | `list.sort()` (원본 변경) | `[...list].sort()` 또는 `list.toSorted()` |

Java로 치면 state 객체를 **불변 객체(record)** 처럼 다루는 거예요. 고치지 않고, 바뀐 복사본을 만들어 교체해요.

### 훅의 규칙: 왜 if 안에서 useState를 못 쓰나
React는 컴포넌트마다 state를 **호출 순서대로 번호를 매겨** 보관해요(1번째 useState, 2번째 useState...). 이름으로 찾지 않아요.
```tsx
function Bad({ showMemo }: { showMemo: boolean }) {
  const [name, setName] = useState('');      // 1번 칸
  if (showMemo) {
    const [memo, setMemo] = useState('');    // showMemo에 따라 2번 칸이 생겼다 없어졌다
  }
  const [dose, setDose] = useState(0);       // 어떨 땐 2번, 어떨 땐 3번 → 값이 뒤섞임
}
```
그래서 규칙은 두 개예요: **① 컴포넌트(또는 커스텀 훅) 최상위에서만, ② 조건·반복·early return보다 위에서** 호출해요. 템플릿의 Oxlint `react/rules-of-hooks`가 어기면 에러로 알려 줘요.

## 따라치기 `src/lab/03-state.tsx`
```tsx
// 모듈 ③ state 연습장
import { useState } from 'react';

// ── 1. 일반 변수 vs state ──
function BrokenCounter() {
  let count = 0; // 렌더링(함수 호출)마다 0으로 다시 만들어짐
  return (
    <button
      onClick={() => {
        count += 1; // 값은 바뀌지만 React는 모름 → 다시 그리지 않음
        console.log('BrokenCounter count =', count);
      }}
    >
      일반 변수: {count}
    </button>
  );
}

function PillCounter() {
  // [현재 값, 바꾸는 함수] = useState(처음 값)
  const [count, setCount] = useState(0);
  console.log('PillCounter 렌더링, count =', count); // 언제 다시 호출되는지 콘솔로 확인
  return <button onClick={() => setCount(count + 1)}>state: {count}알</button>;
}

// ── 2. state는 스냅숏: 한 번의 클릭 안에서 count는 고정 ──
function SnapshotDemo() {
  const [count, setCount] = useState(0);
  return (
    <div>
      <p>현재 {count}</p>
      <button
        onClick={() => {
          setCount(count + 1); // 0 + 1
          setCount(count + 1); // 여전히 0 + 1
          setCount(count + 1); // 여전히 0 + 1
          console.log('클릭 안에서 count =', count); // 아직 0 (이번 렌더링의 값)
        }}
      >
        +3 (값으로)
      </button>
      <button
        onClick={() => {
          setCount((c) => c + 1); // 갱신 함수: 대기열의 "직전 값"을 받아 계산
          setCount((c) => c + 1);
          setCount((c) => c + 1);
        }}
      >
        +3 (갱신 함수로)
      </button>
    </div>
  );
}

// ── 3. 객체·배열 state는 "새로 만들어서" 교체 ──
interface Dose {
  time: string;
  taken: boolean;
}

function DoseToggles() {
  const [doses, setDoses] = useState<Dose[]>([
    { time: '08:00', taken: false },
    { time: '20:00', taken: false },
  ]);

  function toggle(time: string) {
    // ❌ doses[0].taken = true; setDoses(doses);  → 같은 배열이라 React가 "안 바뀜"으로 봄
    // ✅ map으로 새 배열, 바꿀 항목만 새 객체(...펼치기)
    setDoses((prev) => prev.map((d) => (d.time === time ? { ...d, taken: !d.taken } : d)));
  }

  return (
    <ul>
      {doses.map((d) => (
        <li key={d.time}>
          <button onClick={() => toggle(d.time)}>
            {d.time} {d.taken ? '✅ 먹음' : '⬜ 아직'}
          </button>
        </li>
      ))}
    </ul>
  );
}

export function StateLab() {
  return (
    <section>
      <h1>state 연습</h1>
      <h2>1. 일반 변수 vs state</h2>
      <BrokenCounter /> <PillCounter />
      <h2>2. 스냅숏과 갱신 함수</h2>
      <SnapshotDemo />
      <h2>3. 배열 state 바꾸기</h2>
      <DoseToggles />
    </section>
  );
}
```
`App.tsx`에서 `StateLab`으로 바꿔 끼우고, 브라우저 콘솔(F12)을 열어 둔 채로 버튼을 눌러요.

| 누른 것 | 화면 | 콘솔 |
|---|---|---|
| 처음 열었을 때 | `일반 변수: 0`, `state: 0알` | `PillCounter 렌더링, count = 0` **두 번** (StrictMode) |
| `일반 변수` 두 번 | 계속 `0` | `BrokenCounter count = 1`, `= 2` (값은 바뀌는데 화면은 그대로) |
| `state` 한 번 | `state: 1알` | `PillCounter 렌더링, count = 1` 두 번 |
| `+3 (값으로)` | `현재 1` | `클릭 안에서 count = 0` |
| 이어서 `+3 (갱신 함수로)` | `현재 4` | |
| `08:00` | `08:00 ✅ 먹음` | |

`npm run lint`를 하면 `BrokenCounter`에 경고가 나와요. **일부러 틀린 예**라서 정상이에요.
```
warning react(immutability): Cannot reassign variable after render completes ...  Consider using state instead
```
린터가 "state를 쓰라"고 이미 답을 알려 주고 있어요.

## 더 깊이 (선택 실습 `src/lab/03-deeper.tsx`)
> 보는 법: 파일을 만든 뒤 `App.tsx`에서 지금 연습장 대신 `StateDeeperLab`을 import 해서 보여 주세요(끝나면 원래대로).
```tsx
// 모듈 ③ 더 깊이: state가 붙는 자리, 같은 값으로 set, 초기값 함수
import { useState } from 'react';

// ── 1. 같은 컴포넌트를 두 번 쓰면 state도 두 개 (자리마다 따로) ──
function Counter({ label }: { label: string }) {
  const [n, setN] = useState(0);
  return (
    <button onClick={() => setN(n + 1)}>
      {label}: {n}
    </button>
  );
}

// ── 2. 같은 값으로 set 하면 다시 그리지 않아요 (Object.is 비교) ──
function SameValue() {
  const [meds, setMeds] = useState<string[]>(['타이레놀']);
  console.log('SameValue 렌더링');
  return (
    <p>
      <button onClick={() => setMeds(meds)}>같은 배열로 set</button>
      <button onClick={() => setMeds([...meds])}>내용 같은 새 배열로 set</button> {meds.join(', ')}
    </p>
  );
}

// ── 3. 초기값이 무거운 계산이면 함수로 넘기기 ──
function makeInitialList(): string[] {
  console.log('makeInitialList 실행 (무거운 계산이라고 가정)');
  return ['08:00', '20:00'];
}
function LazyInit() {
  const [a] = useState(makeInitialList()); // ❌ 렌더링마다 실행 (결과는 첫 번째 것만 씀)
  const [b] = useState(makeInitialList); // ✅ 함수 자체를 넘김: 첫 렌더링에만 실행
  const [, force] = useState(0);
  return (
    <p>
      {a.length + b.length}개 <button onClick={() => force((x) => x + 1)}>다시 그리기</button>
    </p>
  );
}

export function StateDeeperLab() {
  return (
    <section>
      <h2>1. 자리마다 따로</h2>
      <Counter label="아침" /> <Counter label="저녁" />
      <h2>2. 같은 값으로 set</h2>
      <SameValue />
      <h2>3. 초기값 함수</h2>
      <LazyInit />
    </section>
  );
}
```
| 해 본 것 | 결과 (실제 확인) | 알 수 있는 것 |
|---|---|---|
| `아침` 두 번 | `아침: 2 저녁: 0` | state는 컴포넌트 **정의**가 아니라 **화면에 놓인 자리**마다 따로 있어요. 같은 함수라도 두 번 쓰면 보관함이 두 개 |
| `같은 배열로 set` | 콘솔 아무것도 없음 | 이전과 같은 값(같은 참조)이면 React가 렌더링을 **건너뛰어요** |
| `내용 같은 새 배열로 set` | `SameValue 렌더링` ×2 | 내용이 같아도 **새 배열**이면 다른 값으로 봐요(내용 비교가 아니라 참조 비교) |
| 처음 열었을 때 | `makeInitialList 실행` ×4 | ❌ 줄과 ✅ 줄이 각각 실행 × StrictMode 2번 |
| `다시 그리기` | `makeInitialList 실행` ×2 | ✅ 줄(함수 넘김)은 다시 실행 안 되고, ❌ 줄만 매번 실행돼요. 결과는 버려지는데 계산은 매번 함 |

3번은 모듈 ⑦에서 `useState(() => toDateString(new Date()))`처럼 써요.

## 직접 해보기
과제마다 **상황 → 만들 것 → 순서 → 힌트 → 확인** 순서예요. 시작 코드의 `TODO`만 채우면 돼요. 정답은 맨 아래 **정답 보기**를 눌러야 보여요. 먼저 직접 해 보고 비교하세요.

**시작 코드** `src/lab/tasks/03-task.tsx` (`App.tsx`에서 `Task03`을 보여 주세요)
```tsx
// 모듈 ③ 직접 해보기
import { useState } from 'react';

// ── 과제 1·2: 남은 알약 ──
function PillStock() {
  const [stock, setStock] = useState(10);

  const isEmpty = false; // TODO: stock으로 계산
  const isLow = false; // TODO: 1~3개일 때 true

  function takeOne() {
    // TODO: 1 줄이기
  }

  function refillTwo() {
    // TODO(과제 2): setStock을 두 번 불러서 2 늘리기
  }

  console.log(setStock, isLow); // 다 만들면 이 줄은 지워요
  return (
    <div>
      <p>남은 알약: {stock}알</p>
      <button onClick={takeOne} disabled={isEmpty}>
        1알 먹기
      </button>
      <button onClick={refillTwo}>+2알 보충</button>
    </div>
  );
}

export function Task03() {
  return <PillStock />;
}
```

### 과제 1. 남은 알약 세기 (20분)
**상황**: 약통에 10알. 먹을 때마다 1씩 줄고, 3알 이하면 알려 주고, 0이면 못 먹게 막아요.

| 남은 수 | 글자 | `1알 먹기` |
|---|---|---|
| 10 ~ 4 | `남은 알약: 7알` | 누름 가능 |
| 3 ~ 1 | `남은 알약: 2알 (곧 떨어져요)` | 누름 가능 |
| 0 | `다 먹었어요. 재처방 받으세요` | 비활성 |

**순서**
1. `takeOne`: 1 줄이기
2. `isEmpty`, `isLow`를 `stock`으로 계산 (**state 추가 금지**)
3. `<p>` 글자를 표대로
4. `console.log` 줄 지우기

**힌트**
- "곧 떨어짐"은 `stock`만 알면 계산돼요. 따로 state로 두면 둘을 같이 바꿔야 하고, 빠뜨리면 어긋나요(모듈 ④ 원리 4).
- 글자는 삼항 하나(`isEmpty ? … : …`) + `&&` 하나로 돼요.

<details><summary>정답 보기</summary>

```tsx
const isEmpty = stock === 0;
const isLow = stock >= 1 && stock <= 3;

function takeOne() {
  setStock(stock - 1);
}

// return 안의 <p>
<p>{isEmpty ? '다 먹었어요. 재처방 받으세요' : <>남은 알약: {stock}알{isLow && ' (곧 떨어져요)'}</>}</p>
```
`<>…</>`(Fragment)는 글자와 `{}`를 하나로 묶는 빈 껍데기예요.
</details>

**확인**: 7번째 클릭(남은 3)부터 `(곧 떨어져요)`가 붙고, 10번째에 문장이 바뀌며 버튼이 비활성이 되면 성공.

### 과제 2. 한 번에 2알 보충 (10분)
**상황**: `setStock`을 두 번 불러서 2를 늘리고 싶은데, 그냥 쓰면 1만 늘어요.

**순서**
1. 일부러 `setStock(stock + 1)`을 두 번 쓰고 눌러 봐요. 몇 늘었나요?
2. 원리 3의 표를 보고 이유를 한 줄 적어요.
3. 2가 늘도록 고쳐요.

**힌트**: 값 대신 **함수**를 넘기면 React가 대기열의 직전 값을 넣어 줘요(`+3 (갱신 함수로)` 버튼).

<details><summary>정답 보기</summary>

```tsx
function refillTwo() {
  setStock((s) => s + 1);
  setStock((s) => s + 1);
}
```
이유: 이 클릭 안에서 `stock`은 스냅숏이라 계속 같은 값이에요. `setStock(stock + 1)` 두 번은 "5 → 6으로 바꾸기"를 두 번 예약할 뿐이에요.
</details>

**확인**: 고치기 전엔 1, 고친 뒤엔 2가 늘면 성공.

### 과제 3 (선택). 전부 먹음 (10분)
따라치기 `DoseToggles`에 `전부 먹음` 버튼을 추가해요. 누르면 모든 항목이 `✅ 먹음`.

**힌트**: `toggle`처럼 `map`으로 **새 배열**, 항목마다 `{ ...d, taken: true }`.

<details><summary>정답 보기</summary>

```tsx
function markAll() {
  setDoses((prev) => prev.map((d) => ({ ...d, taken: true })));
}

// return 안 <ul> 위에
<button onClick={markAll}>전부 먹음</button>
```
</details>

## 자주 막히는 곳
- **set 하고 바로 다음 줄에서 새 값을 기대** → 이전 값이에요(스냅숏). 새 값이 필요하면 계산해서 변수에 담아 쓰고, 그 값을 set 해요.
- **`Too many re-renders`** 에러 → 렌더링 중에 set을 불렀어요. 흔히 `onClick={setCount(1)}`처럼 **함수를 넘기지 않고 호출**한 경우(모듈 ④).
- **`push` 후 set 했는데 화면이 안 바뀜** → 같은 배열이라서. `[...prev, x]`.
- **`useState<Dose[]>([])` 타입을 빼먹음** → 빈 배열은 `never[]`로 추론돼서 나중에 항목을 넣을 때 빨간 줄. 빈 값으로 시작하면 제네릭으로 타입을 적어요(2단계 ⑤).
- **콘솔 로그가 두 번** → StrictMode. 정상이에요.
- **훅을 if 안에서** → Oxlint `rules-of-hooks` 에러. 최상위로 올려요.

## 체크포인트
- [ ] 연습장의 표대로 결과가 나오고, 각 결과의 이유를 말할 수 있다
- [ ] 트리거 → 렌더 → 커밋 그림을 보지 않고 그릴 수 있다
- [ ] `setCount(count + 1)` ×3 = 1인 이유를 "스냅숏"과 "대기열"로 설명할 수 있다
- [ ] 배열 state의 추가·삭제·수정을 새 배열로 쓸 수 있다
- [ ] 커밋: `feat(frontend): state와 렌더링 연습`

## 링크 (2026-12-21 확인)
- State: 컴포넌트의 기억 저장소: https://ko.react.dev/learn/state-a-components-memory
- 렌더링 그리고 커밋: https://ko.react.dev/learn/render-and-commit
- 스냅샷으로서의 State: https://ko.react.dev/learn/state-as-a-snapshot
- State 업데이트 큐: https://ko.react.dev/learn/queueing-a-series-of-state-updates
- 객체 State 업데이트하기: https://ko.react.dev/learn/updating-objects-in-state
- 배열 State 업데이트하기: https://ko.react.dev/learn/updating-arrays-in-state
- useState API 참고서: https://ko.react.dev/reference/react/useState
- 🎥 생활코딩 React 2022 "state"(한국어): https://opentutorials.org/module/5950/31268

## 학습 기록 틀
- **저장 파일**: `docs/study-log/4-react.md`
- **파일 안 제목**: `### ③ state와 렌더링`
- 커밋 메시지 예: `docs: 4단계 ③ 학습 기록`
```markdown
### ③ state와 렌더링
- 일반 변수로는 화면이 안 바뀌는 이유:
- 트리거 → 렌더 → 커밋 (내 말로):
- 스냅숏 때문에 헷갈렸던 예:
- 막혔던 점과 해결:
```
