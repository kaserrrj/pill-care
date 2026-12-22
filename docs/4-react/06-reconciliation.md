# 모듈 ⑥ 가상 DOM과 재조정

## 목표
- React가 이전 렌더링 결과와 새 결과를 **어떻게 비교(재조정)** 하는지 세 가지 규칙으로 설명할 수 있다
- state가 컴포넌트 코드가 아니라 **화면 트리의 자리**에 붙는다는 걸 실험으로 확인한다
- key가 비교의 이름표라는 것, index key가 왜 버그를 만드는지 직접 재현한다
- key를 **일부러 바꿔서** state를 초기화하는 방법을 안다

## 건너뛰기 체크
1. `{isMorning ? <DoseMemo name="아침" /> : <DoseMemo name="저녁" />}`에서 전환하면 DoseMemo의 입력값은 남을까, 사라질까?
2. 목록 맨 앞에 항목을 추가했더니 입력해 둔 메모가 다른 항목으로 옮겨 갔다. 원인은?
3. `<div><Memo/></div>`를 `<section><Memo/></section>`로 바꿔 그리면 Memo의 state는?

## 원리 1: "가상 DOM"이란 렌더 결과 트리를 메모리에 두는 것
렌더링(모듈 ③)이 만드는 건 DOM이 아니라 **엘리먼트 객체 트리**예요(모듈 ①). React는 이걸 메모리에 두고, 다음 렌더링 결과와 **비교**해서 달라진 부분만 진짜 DOM에 반영해요. 흔히 이걸 "가상 DOM"이라고 불러요.
```mermaid
flowchart LR
  S["state 변경"] --> R["렌더<br/>새 엘리먼트 트리 (메모리)"]
  OLD["이전 엘리먼트 트리 (메모리)"] --> CMP{"재조정<br/>(비교)"}
  R --> CMP
  CMP -->|"바뀐 것만"| DOM["진짜 DOM 수정 (커밋)"]
```
- 진짜 DOM을 고치는 건 비싸요(브라우저가 배치 계산·다시 그리기를 해야 함). 메모리의 객체 비교는 상대적으로 싸요. 그래서 "계산은 자주, DOM 수정은 최소"가 돼요.
- React 내부에서는 컴포넌트 **자리**마다 **Fiber**라는 노드를 하나씩 둬요. 이 노드에 그 자리의 state, effect(⑦), 이전 props가 저장돼요. 렌더링할 때 새 엘리먼트를 이 노드들과 맞춰 보는 게 재조정이에요.
- 요즘 React 공식 문서는 "가상 DOM"이라는 말보다 **렌더 트리**, **UI 트리**라는 말을 써요. 같은 이야기예요.

### 원리 2: 비교 규칙 세 가지
두 트리를 완벽하게 비교하는 건 너무 느려서(요소 n개면 n³ 수준), React는 **단순한 규칙**으로 빠르게(n 수준) 비교해요.
```mermaid
flowchart TB
  Q1{"같은 자리의<br/>type이 같나?<br/>(div=div, DoseMemo=DoseMemo)"}
  Q1 -->|"다름"| A1["① 통째로 버리고 새로 만듦<br/>그 아래 state 전부 초기화"]
  Q1 -->|"같음"| Q2{"key도 같나?"}
  Q2 -->|"다름"| A1
  Q2 -->|"같음 (또는 둘 다 없음)"| A2["② 유지<br/>DOM·state 그대로, 바뀐 props만 반영"]
  A2 --> A3["자식들로 내려가 같은 규칙 반복<br/>③ 형제 목록은 key로 짝지음"]
```
| 규칙 | 예 | 결과 |
|---|---|---|
| ① type이 다르면 교체 | `<div>` → `<section>`, `<DoseMemo>` → `<MedicationCard>` | 그 아래 DOM·state 전부 버리고 새로 |
| ② type·key가 같으면 유지 | `<DoseMemo name="아침">` → `<DoseMemo name="저녁">` | 같은 컴포넌트로 보고 props(name)만 바꿈. **state 유지** |
| ③ 형제 목록은 key로 짝 | `[a, b]` → `[new, a, b]` | key가 같은 것끼리 짝지음. key가 없으면 **순서(index)** 로 짝지음 |

### 원리 3: state는 코드가 아니라 "트리의 자리"에 붙는다
```tsx
{isMorning ? <DoseMemo name="아침 약" /> : <DoseMemo name="저녁 약" />}
```
코드로 보면 서로 다른 두 줄이에요. 하지만 React가 보는 건 **결과 트리**예요. 둘 다 "ul의 첫 번째 자식, type DoseMemo"라서 **같은 자리**예요. 그래서 전환해도 state(입력해 둔 메모)가 그대로 남아요.
```mermaid
flowchart LR
  subgraph T1["isMorning = true"]
    U1["ul"] --> D1["DoseMemo<br/>props: 아침 약<br/>state: 'X'"]
  end
  subgraph T2["isMorning = false"]
    U2["ul"] --> D2["DoseMemo<br/>props: 저녁 약<br/>state: 'X' (유지!)"]
  end
  D1 -.->|"같은 자리·같은 type → 유지"| D2
```
- "아침 약 메모가 저녁 약에 그대로 보이는" 버그가 이렇게 생겨요.
- 다른 컴포넌트로 취급하게 하려면 **key를 다르게** 주면 돼요(`key="am"` / `key="pm"`). 규칙 ②에서 key가 다르면 ①로 가니까요.

### 원리 4: index key가 버그를 만드는 과정
메모를 가진 항목 3개에서 **맨 앞에 하나를 추가**할 때, key가 index면:
| 자리 | 이전 (key=index) | 새 렌더링 (key=index) | React의 판단 |
|---|---|---|---|
| 0 | 타이레놀 (메모: `메모A`) | **새 약 4** | key 0 = key 0 → 같은 항목! state(`메모A`) 유지, name만 바꿈 |
| 1 | 오메가3 | 타이레놀 | key 1 = key 1 → 유지 |
| 2 | 비타민D | 오메가3 | key 2 = key 2 → 유지 |
| 3 | | 비타민D | key 3 새로 생김 → 새 항목 (빈 메모) |

결과: `메모A`가 **새 약 4**에 붙어 있어요. 데이터는 맞는데 state가 엇갈렸어요. key가 고유값(이름, id)이면 "타이레놀=타이레놀"로 짝지어져서 메모가 따라가요. 실험 1에서 직접 확인해요.

이 버그는 **항목에 state가 있을 때**(입력칸, 펼침 여부, 체크박스 비제어) 드러나요. state 없는 단순 글자 목록에선 눈에 안 띄어서 더 위험해요. 처음부터 고유 key를 쓰는 습관이 답이에요.

## 따라치기 `src/lab/06-reconcile.tsx`
```tsx
// 모듈 ⑥ 재조정(reconciliation) 실험실
import { useState } from 'react';

// 자기 state(메모 입력값)를 가진 작은 컴포넌트
function DoseMemo({ name }: { name: string }) {
  const [memo, setMemo] = useState('');
  return (
    <li>
      {name} <input value={memo} onChange={(e) => setMemo(e.target.value)} placeholder="메모" />
    </li>
  );
}

// ── 실험 1. key를 index로 쓰면 state가 엉뚱한 항목에 붙어요 ──
function KeyExperiment() {
  const [names, setNames] = useState(['타이레놀', '오메가3', '비타민D']);
  const addFirst = () => setNames((prev) => [`새 약 ${prev.length + 1}`, ...prev]); // 맨 앞에 추가
  return (
    <div className="columns">
      <div>
        <h3>❌ key = index</h3>
        <ul>
          {names.map((n, i) => (
            <DoseMemo key={i} name={n} />
          ))}
        </ul>
      </div>
      <div>
        <h3>✅ key = 고유값</h3>
        <ul>
          {names.map((n) => (
            <DoseMemo key={n} name={n} />
          ))}
        </ul>
      </div>
      <button onClick={addFirst}>맨 앞에 약 추가</button>
    </div>
  );
}

// ── 실험 2. 같은 자리 + 같은 타입이면 state가 유지돼요 ──
function PositionExperiment() {
  const [isMorning, setIsMorning] = useState(true);
  return (
    <div>
      <button onClick={() => setIsMorning((v) => !v)}>아침/저녁 전환</button>
      {/* 두 경우 모두 "같은 자리의 DoseMemo" → React는 같은 컴포넌트로 보고 state(메모)를 유지 */}
      <ul>{isMorning ? <DoseMemo name="아침 약" /> : <DoseMemo name="저녁 약" />}</ul>
      {/* key가 다르면 다른 컴포넌트로 봄 → 전환할 때마다 메모가 초기화 */}
      <ul>{isMorning ? <DoseMemo key="am" name="아침 약(key)" /> : <DoseMemo key="pm" name="저녁 약(key)" />}</ul>
    </div>
  );
}

// ── 실험 3. 타입이 바뀌면 그 아래 state는 전부 버려져요 ──
function TypeExperiment() {
  const [asSection, setAsSection] = useState(false);
  const child = <DoseMemo name="감싸는 태그가 바뀌는 약" />;
  return (
    <div>
      <button onClick={() => setAsSection((v) => !v)}>div ↔ section</button>
      {asSection ? <section><ul>{child}</ul></section> : <div><ul>{child}</ul></div>}
    </div>
  );
}

export function ReconcileLab() {
  return (
    <section>
      <h1>재조정 실험</h1>
      <p>각 실험에서 입력칸에 메모를 먼저 적고 버튼을 눌러 보세요.</p>
      <h2>1. key</h2>
      <KeyExperiment />
      <h2>2. 같은 자리</h2>
      <PositionExperiment />
      <h2>3. 타입 변경</h2>
      <TypeExperiment />
    </section>
  );
}
```
`src/index.css`에 추가:
```css
/* 모듈 ⑥ 실험 */
.columns {
  display: grid;
  grid-template-columns: 1fr 1fr;
  gap: 8px;
}
```
`App.tsx`에서 `ReconcileLab`으로 바꿔 끼워요. **버튼을 누르기 전에 결과를 먼저 예측**해서 적고 해 보세요.

### 실행 결과 (실제 확인)
**실험 1**: 양쪽 목록의 `타이레놀` 칸에 `메모A`를 적고 `맨 앞에 약 추가`
| ❌ key = index | ✅ key = 고유값 |
|---|---|
| 새 약 4 `메모A` ← 엉뚱한 곳 | 새 약 4 (빈칸) |
| 타이레놀 (빈칸) | 타이레놀 `메모A` ← 제자리 |
| 오메가3 | 오메가3 |
| 비타민D | 비타민D |

**실험 2**: 위 칸에 `X`, 아래 칸에 `Y`를 적고 `아침/저녁 전환`
| 줄 | 전환 후 |
|---|---|
| key 없음 | `저녁 약 [X]` ← 이름만 바뀌고 메모 유지 |
| key 있음 | `저녁 약(key) [ ]` ← 새로 시작 |

**실험 3**: 메모를 적고 `div ↔ section`
- 메모가 **사라져요**. DoseMemo 자체는 그대로인데, 감싸는 태그 type이 바뀌어서(규칙 ①) 그 아래 전체가 새로 만들어졌어요.

## 더 깊이 (선택 실습 `src/lab/06-deeper.tsx`)
> 보는 법: 파일을 만든 뒤 `App.tsx`에서 지금 연습장 대신 `ReconcileDeeperLab`을 import 해서 보여 주세요(끝나면 원래대로).
원리 2의 규칙에서 나오는 두 가지 실전 패턴이에요.
```tsx
// 모듈 ⑥ 더 깊이: 컴포넌트 안에서 컴포넌트를 정의하면? / key로 일부러 초기화하기
import { useState } from 'react';

// ── 1. ❌ 컴포넌트 안에서 컴포넌트를 정의 ──
function Outer() {
  const [n, setN] = useState(0);

  // 렌더링될 때마다 "새 함수" InnerMemo가 만들어짐 → type이 매번 달라짐 → 매번 새 컴포넌트로 봄
  function InnerMemo() {
    const [memo, setMemo] = useState('');
    return <input value={memo} onChange={(e) => setMemo(e.target.value)} placeholder="안쪽 정의" />;
  }

  return (
    <p>
      <InnerMemo /> <button onClick={() => setN(n + 1)}>부모 다시 그리기 ({n})</button>
    </p>
  );
}

// ── 2. ✅ key를 바꿔 일부러 state 초기화 ──
function MemoBox({ medName }: { medName: string }) {
  const [memo, setMemo] = useState('');
  return (
    <p>
      {medName} 메모: <input value={memo} onChange={(e) => setMemo(e.target.value)} />
    </p>
  );
}

function PickAndReset() {
  const [med, setMed] = useState('타이레놀');
  return (
    <div>
      {['타이레놀', '오메가3'].map((m) => (
        <button key={m} onClick={() => setMed(m)} disabled={m === med}>
          {m}
        </button>
      ))}
      {/* key 없이: 약을 바꿔도 같은 자리라 메모가 남음 (다른 약에 이전 메모가 보이는 버그) */}
      <MemoBox medName={med} />
      {/* key={med}: 약이 바뀌면 다른 컴포넌트로 보고 메모를 새로 시작 */}
      <MemoBox key={med} medName={med} />
    </div>
  );
}

export function ReconcileDeeperLab() {
  return (
    <section>
      <h2>1. 안쪽에서 정의한 컴포넌트</h2>
      <Outer />
      <h2>2. key로 초기화</h2>
      <PickAndReset />
    </section>
  );
}
```
실제 결과:
| 해 본 것 | 결과 | 이유 |
|---|---|---|
| 1. `안쪽 정의` 칸에 `abc` → `부모 다시 그리기` | **입력이 사라짐** (포커스도 빠짐) | `Outer`가 렌더링될 때마다 `function InnerMemo`가 **새 함수 객체**로 다시 만들어져요. type이 이전 함수와 다른 객체라 규칙 ①(type 다름 → 교체) |
| 2. 두 칸에 `간 수치 확인` → `오메가3` 클릭 | 위(key 없음): `오메가3 메모: 간 수치 확인` ← 다른 약에 메모가 남음 / 아래(key={med}): 빈칸 | key가 바뀌면 다른 컴포넌트로 봐서 state를 새로 시작 |

`npm run lint`도 1번을 잡아 줘요.
```
warning react(static-components): Cannot create components during render
  help: Components created during render will reset their state each time they are created. Declare components outside of render
```
- **규칙: 컴포넌트는 항상 파일 최상위에 정의**해요. 함수 안에 함수 컴포넌트를 만들지 않아요.
- **key로 초기화**는 "선택한 대상이 바뀌면 폼을 새로 시작"할 때 자주 써요. 모듈 ⑨에서 날짜가 바뀌면 오늘 보드를 새로 시작하는 `<TodayBoard key={date} ... />`가 이 패턴이에요. effect로 "props가 바뀌면 state 초기화"를 하는 것보다 간단하고 정확해요(모듈 ⑦의 "Effect가 필요 없을 수도 있어요").

## 직접 해보기
과제마다 **상황 → 만들 것 → 순서 → 힌트 → 확인** 순서예요. 시작 코드의 `TODO`만 채우면 돼요. 정답은 맨 아래 **정답 보기**를 눌러야 보여요. 먼저 직접 해 보고 비교하세요.

이번 과제는 **예측 → 실행 → 이유 적기** 실험이에요. 표의 `?`를 먼저 채우고 실행하세요. 틀려도 이유를 적으면 돼요.

### 실험 1. 맨 뒤에 추가하면? (15분)
**상황**: 실험 1에서 `key={i}`일 때 **맨 앞에** 추가하면 메모가 엉뚱한 약으로 옮겨 갔어요. **맨 뒤에** 추가하면요?

**할 것**: `addFirst`가 맨 뒤에 추가하도록 바꾸고, ❌ 쪽(`key={i}`) 목록을 봐요.

| | 예측 | 실제 |
|---|---|---|
| 첫 약 메모에 `아침` → 맨 뒤에 추가 → `아침`은 어느 약 옆? | ? | ? |

**힌트**
- `[새것, ...prev]`의 `...prev` 위치를 바꾸면 뒤에 붙어요.
- 뒤에 붙이면 **원래 있던 항목들의 index가 바뀌나요?**

<details><summary>정답 보기</summary>

```tsx
const addLast = () => setNames((prev) => [...prev, `새 약 ${prev.length + 1}`]);
```
결과: `아침`은 그대로 타이레놀 옆에 있어요(버그 없음). 기존 항목의 index(0, 1, 2)가 안 바뀌니 key도 그대로고, React는 같은 컴포넌트로 보고 state를 유지해요. 새 항목만 key 3으로 새로 생겨요.

결론: index key는 **순서가 바뀌거나 앞·중간에 끼워 넣을 때** 문제예요. "항상 버그"는 아니지만, 나중에 정렬·삭제가 생기면 바로 터지니 고유값을 쓰는 게 안전해요.
</details>

### 실험 2. 버그가 안 보이는 index key (15분)
**상황**: 모듈 ⑤ `TodayDoseList`의 key를 `index`로 바꾸고 숨기기를 켰다 꺼도 버그가 안 보여요. 왜일까요?

| | 예측 | 실제 |
|---|---|---|
| 첫 항목 `먹었어요` → 숨기기 켬 → 끔. 체크가 다른 약으로 옮겨 가나? | ? | ? |

**순서**: `map((d, index) => …)`, `key={index}`로 바꾸고 실행 → 이유 적기 → key 원래대로.

**힌트**: 실험 1의 메모는 각 줄 **안의 state**였어요. 체크 상태는 각 `<li>` 안에 있나요, 목록 전체를 가진 `TodayDoseList`의 `statusByKey`(약 key로 찾는 객체)에 있나요?

<details><summary>정답 보기</summary>

옮겨 가지 않아요. 체크 상태는 `<li>`가 아니라 부모의 `statusByKey[d.key]`에 **약의 고유 key로** 저장돼 있어서, `<li>`가 몇 번째 자리에 그려지든 `d.key`로 다시 찾아요. `<li>` 자체엔 잃어버릴 state가 없어요.

한 문장: **index key는 그 항목(또는 그 아래 컴포넌트)이 자기 state를 가질 때 문제가 된다.** (단, input의 입력값·포커스 같은 DOM 상태도 "자기 state"에 들어가요.)
</details>

### 실험 3. key 없이 state 초기화 (15분)
**상황**: 실험 2의 `<ul>{isMorning ? <DoseMemo name="아침 약" /> : <DoseMemo name="저녁 약" />}</ul>`는 전환해도 메모가 남았어요. key 없이 비우는 방법이 하나 더 있어요.

**할 것**: 삼항 한 줄을 아래 두 줄로 바꿔요.
```tsx
{isMorning && <DoseMemo name="아침 약" />}
{!isMorning && <DoseMemo name="저녁 약" />}
```

| | 예측 | 실제 |
|---|---|---|
| 아침 메모 입력 → 전환. 메모가 비워지나? | ? | ? |
| (비교) 원래 삼항 한 줄 | 남음 | 남음 |

**힌트**: 두 줄이면 부모의 자식 자리가 **2개**(`[DoseMemo 또는 false, false 또는 DoseMemo]`), 삼항이면 **1개**예요. "같은 자리 + 같은 타입이면 state 유지"(원리 2·3)를 적용해 보세요.

<details><summary>정답 보기</summary>

비워져요. 아침 약은 **첫 번째 자리**, 저녁 약은 **두 번째 자리**라 React가 서로 다른 컴포넌트로 봐요. 전환하면 첫 자리는 `false`가 되어 아침 DoseMemo가 사라지고(state 버림), 두 번째 자리에 새 DoseMemo가 생겨요. 삼항은 둘 다 첫 번째 자리라 같은 컴포넌트로 보고 state를 유지해요.
</details>

## 자주 막히는 곳
- **입력하다 한 글자마다 포커스가 빠짐** → 컴포넌트를 다른 컴포넌트 안에서 정의했거나, key를 `Math.random()`으로 줬어요. 둘 다 매 렌더링마다 "새 컴포넌트"가 돼요.
- **목록에서 삭제했더니 엉뚱한 항목의 입력값이 사라짐** → index key.
- **다른 대상을 골랐는데 이전 입력값이 남음** → 같은 자리·같은 type이라 state 유지. `key={대상 id}`로 초기화.
- **"가상 DOM이라 무조건 빠르다"** → 비교 자체에도 비용이 있어요. 큰 목록을 자주 다시 그리면 느려질 수 있고, 그때 측정 → 최적화(모듈 ⑫).

## 체크포인트
- [ ] 실험 1~3의 결과를 **실행 전에** 예측했다(틀렸으면 규칙으로 설명할 수 있다)
- [ ] 비교 규칙 세 가지를 그림 없이 말할 수 있다
- [ ] "state는 트리의 자리에 붙는다"를 실험 2로 설명할 수 있다
- [ ] key로 일부러 초기화하는 경우를 하나 들 수 있다
- [ ] 커밋: `feat(frontend): 재조정·key 실험`

## 링크 (2026-12-21 확인)
- State를 보존하고 초기화하기 (이 모듈의 핵심 문서): https://ko.react.dev/learn/preserving-and-resetting-state
- 리스트 렌더링 – key로 순서 유지하기: https://ko.react.dev/learn/rendering-lists#keeping-list-items-in-order-with-key
- 렌더링 그리고 커밋: https://ko.react.dev/learn/render-and-commit
- 트리로서의 UI 이해하기: https://ko.react.dev/learn/understanding-your-ui-as-a-tree
- 🎥 영상(React Conf 2021 공식, 영어): Brian Vaughn, "React Developer Tooling" https://www.youtube.com/watch?v=oxDfrke8rZg (React DevTools로 컴포넌트 트리 보는 법. 크롬 확장 **React Developer Tools**를 깔면 Components 탭에서 이 모듈의 트리와 state를 직접 볼 수 있어요)

## 학습 기록 틀
- **저장 파일**: `docs/study-log/4-react.md`
- **파일 안 제목**: `### ⑥ 가상 DOM과 재조정`
- 커밋 메시지 예: `docs: 4단계 ⑥ 학습 기록`
```markdown
### ⑥ 가상 DOM과 재조정
- 비교 규칙 세 가지 (내 말로):
- 실험 1~3 예측과 실제 결과:
- index key가 버그를 만드는 과정:
- 막혔던 점과 해결:
```
