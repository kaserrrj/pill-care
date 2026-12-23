# 모듈 ④ 이벤트와 폼

## 목표
- 이벤트 핸들러를 **넘기는 것**과 **호출하는 것**의 차이를 안다
- 이벤트 전파(버블링)와 `stopPropagation`, `preventDefault`를 쓸 수 있다
- **제어 컴포넌트**(value + onChange)로 입력값을 state에 두고, 검사·제출할 수 있다
- 자식(폼)이 부모에게 **콜백 props**로 결과를 알리는 구조를 만들 수 있다
- 결과물: **약 등록 폼** `MedicationForm` (약 + 먹을 시각·한 번에 몇 정을 한 번에 받음)

## 건너뛰기 체크
1. `onClick={save()}`와 `onClick={save}`와 `onClick={() => save(id)}`는 각각 언제 실행될까?
2. `<form onSubmit={...}>`에서 `e.preventDefault()`를 빼면 무슨 일이 생길까?
3. 입력칸에 `value={name}`만 주고 `onChange`를 안 주면 어떻게 될까?

## 원리 1: 핸들러는 "넘기는" 것이다
JSX의 `onClick`에는 **함수 자체**를 넘겨요. React가 클릭이 일어났을 때 그 함수를 대신 불러요.
| 코드 | 의미 | 결과 |
|---|---|---|
| `onClick={handleClick}` | 함수를 넘김 | ✅ 클릭할 때 실행 |
| `onClick={() => mark(id)}` | 인자를 넣어 부르는 **새 함수**를 넘김 | ✅ 클릭할 때 실행 (인자 필요할 때) |
| `onClick={handleClick()}` | **지금 호출한 결과**를 넘김 | ❌ 렌더링할 때 바로 실행. 그 안에서 set을 하면 다시 렌더링 → 또 실행 → `Too many re-renders` |

모듈 ③에서 "렌더링 중엔 부수 효과 금지"라고 했죠. **이벤트 핸들러는 부수 효과를 해도 되는 곳**이에요(state 변경, 서버 저장, 페이지 이동). 렌더링이 아니라 사용자의 행동 뒤에 실행되니까요.

### 원리 2: 이벤트는 위로 올라간다 (버블링)
클릭은 클릭한 요소에서 시작해 **부모, 조부모… 문서 끝까지** 차례로 전달돼요. 카드 전체에 클릭(상세 보기)을 걸고 그 안에 삭제 버튼을 두면, 삭제를 누를 때 카드 클릭도 같이 실행되는 이유예요.
```mermaid
flowchart BT
  BTN["button 삭제<br/>① onClick 실행"] -->|"버블링"| DIV["div 카드<br/>② onClick 실행"]
  DIV --> SEC["section"]
  SEC --> ROOT["#root<br/>(React가 실제 리스너를 다는 곳)"]
  BTN -.->|"e.stopPropagation()이면 여기서 멈춤"| X["✋"]
```
- `e.stopPropagation()`: 위로 올라가는 걸 멈춰요. "삭제 버튼 클릭은 카드 클릭이 아님"을 표현할 때.
- `e.preventDefault()`: **브라우저의 기본 동작**을 막아요. 폼 제출 시 새로고침, 링크 클릭 시 페이지 이동 같은 것. 전파와는 별개예요.
- React는 요소마다 리스너를 다는 대신 **루트(#root) 한 곳**에서 받아서 나눠 줘요(이벤트 위임). 그래서 핸들러가 받는 `e`는 브라우저 이벤트를 감싼 **SyntheticEvent**예요. 쓰는 법은 브라우저 이벤트와 거의 같아요(`e.target`, `e.preventDefault()`).

### 원리 3: 제어 컴포넌트 — 입력값의 주인을 정한다
입력칸의 값을 **누가 들고 있느냐**에 따라 두 방식이 있어요.
```mermaid
flowchart LR
  subgraph CTRL["제어 컴포넌트 (이번 모듈)"]
    K1["키 입력"] --> H1["onChange<br/>setValues(...)"]
    H1 --> S1["state 변경"]
    S1 --> R1["다시 렌더링<br/>value={values.name}"]
    R1 --> I1["입력칸에 표시"]
  end
  subgraph UNC["비제어 (더 깊이 실습)"]
    K2["키 입력"] --> I2["브라우저가 직접 입력칸 값 변경<br/>(React는 모름)"]
    I2 --> F2["제출할 때<br/>FormData로 꺼냄"]
  end
```
- **제어**: `value={state}` + `onChange={setState}`. 화면에 보이는 값 = 항상 state. 한 글자마다 검사, 다른 칸에 따라 바뀌기, 입력 막기(숫자만) 같은 걸 자유롭게 할 수 있어요. 대신 키 입력마다 렌더링돼요(보통 문제없음).
- **비제어**: value를 안 주고(또는 `defaultValue`만) 브라우저에 맡겨요. 제출할 때 한 번에 읽어요. 코드가 짧아요.
- `value`만 주고 `onChange`를 안 주면 **입력이 안 돼요.** React가 매 렌더링마다 value를 state 값으로 되돌리니까요(콘솔에 경고도 나와요).

이 자료는 폼에 **제어 방식**을 기본으로 써요. 검사 메시지를 바로 보여 주고, 4단계 뒤로 갈수록 "입력값 → 계산 → 화면" 흐름이 같은 패턴이라 익혀 두면 좋아요.

### 원리 4: 계산할 수 있는 건 state로 두지 않는다
폼에서 가장 흔한 실수는 **state를 너무 많이 두는 것**이에요.
| 이 값 | state로? | 이유 |
|---|---|---|
| 입력값 `name`, `strength`, `doseQty`, `times`, `mealTiming`, `memo` | ✅ | 사용자가 바꾸는 원본 |
| 제출 시도 여부 `submitted` | ✅ | 사용자의 행동 기록, 다른 데서 계산 불가 |
| 에러 메시지 `errors` | ❌ **계산** | 입력값만 있으면 `validate(values)`로 언제든 나옴 |
| 제출 가능 여부 `hasError` | ❌ **계산** | `errors`에서 나옴 |

에러를 state로 따로 두면, 입력값을 바꿀 때마다 에러 state도 **잊지 않고** 같이 바꿔야 해요. 하나라도 빠뜨리면 화면과 데이터가 어긋나요. 렌더링할 때마다 계산하면 그런 일이 없어요. "**state는 최소한으로, 나머지는 렌더링 중에 계산**" — 모듈 ⑤⑦⑨에서도 계속 나와요.

## 해설
### 이벤트 핸들러 이름과 타입
| 상황 | 쓰는 이름 | 타입 |
|---|---|---|
| 컴포넌트 안의 처리 함수 | `handleSubmit`, `handleChange` | |
| 부모에게 받는 콜백 props | `onSubmit`, `onMark` (on + 동사) | `(input: X) => void` |
| 클릭 | `onClick` | `MouseEvent<HTMLButtonElement>` |
| 입력 변경 | `onChange` | `ChangeEvent<HTMLInputElement>` |
| 폼 제출 | `onSubmit` | `FormEvent<HTMLFormElement>` |

핸들러를 JSX 안에 화살표 함수로 바로 쓰면 TS가 `e`의 타입을 **문맥으로 추론**해요(2단계 ②). 핸들러를 따로 빼서 선언할 때만 위 타입을 적어요.

### 입력칸 종류별 값
| 입력 | 값 읽기 | 메모 |
|---|---|---|
| `<input>` / `<textarea>` | `e.target.value` | **항상 문자열**. `type="number"`여도 `'500'` |
| `<input type="checkbox">` | `e.target.checked` | `value`가 아니라 `checked={...}`로 제어 |
| `<select>` | `e.target.value` | `<select value={...}>`로 제어 |

입력값은 항상 문자열이고 빈칸은 `''`예요. 그래서 폼 전용 타입 `FormValues`(몇 정·시각도 문자열로)를 두고, **제출할 때** 정리해서 API가 받는 모양으로 바꿔요. 화면용 모양과 API용 모양을 나누는 거예요(3단계 "화면 데이터와 테이블 모양이 다른 이유"와 같은 생각).

| 폼 칸 (문자열) | 제출할 때 | 보내는 값 |
|---|---|---|
| 이름·함량·메모 | 공백 정리, 빈칸은 필드째 뺌 | `medication`: `CreateMedicationInput` (2단계 ⑥, 필수는 `name` 하나) |
| 한 번에 몇 정 `'2'` | `Number()` | `schedule.doseQty`: `2` |
| 먹을 시각 `'20:00, 08:00'` | 쉼표로 나눠 정렬 | `schedule.times`: `['08:00', '20:00']` |
| 식사 | 그대로 | `schedule.mealTiming` |

약만 저장하면 "언제 먹는지"가 없어서 오늘 화면에 안 나와요. 그래서 설계(`design/api.md`)의 `POST /api/medications`처럼 **약과 일정을 한 번에** 보내요. 일정은 우선 "매일 이 시각들"만 받고, 요일마다·N시간마다는 6단계에서 화면을 붙여요.

## 따라치기

### 1. 보내는 모양 `src/domain/newMedication.ts`
```ts
// 약 등록 때 한 번에 보내는 값 = POST /api/medications 요청 모양 (약 + 먹는 일정)
import type { CreateMedicationInput, MealTiming } from '@shared';

export interface NewMedication {
  medication: CreateMedicationInput;
  // 지금은 "매일 이 시각들"만 받아요. 요일마다·N시간마다는 6단계 화면에서
  schedule: { times: string[]; doseQty: number; mealTiming: MealTiming };
}
```

### 2. 약 등록 폼 `src/components/MedicationForm.tsx`
```tsx
// 모듈 ④ 약 등록 폼 (제어 컴포넌트 방식): 약 + 먹는 일정을 한 번에 받아요
import { useState, type FormEvent } from 'react';
import { MAX_NAME_LENGTH, type MealTiming } from '@shared';
import type { NewMedication } from '../domain/newMedication.ts';

interface MedicationFormProps {
  // 부모에게 "등록 버튼 눌렸어요 + 입력값(약 + 일정)"을 알리는 콜백 props
  onSubmit: (input: NewMedication) => void;
}

// 입력창 값은 항상 문자열. 비어 있으면 ''로 들고 있다가 제출할 때 정리해요
interface FormValues {
  name: string;
  strength: string; // 함량 '500mg' (선택)
  doseQty: string; // 한 번에 몇 정 (숫자 칸도 값은 문자열)
  times: string; // 먹을 시각들 '08:00, 20:00'
  mealTiming: MealTiming;
  memo: string;
}

const EMPTY: FormValues = { name: '', strength: '', doseQty: '1', times: '', mealTiming: 'AFTER_MEAL', memo: '' };

// 함량 = 숫자 + 단위. 예) 500mg, 0.5mg, 25mcg, 5mL, 1000IU
const STRENGTH_PATTERN = /^\d+(\.\d+)?\s?(mg|mcg|g|mL|IU)$/;
const TIME_PATTERN = /^([01]\d|2[0-3]):[0-5]\d$/; // 00:00 ~ 23:59

// '08:00, 20:00' → ['08:00', '20:00'] (빈칸은 버림)
function parseTimes(text: string): string[] {
  return text
    .split(',')
    .map((t) => t.trim())
    .filter((t) => t !== '');
}

// 검사 함수는 컴포넌트 바깥의 순수 함수로: 값 → 에러 메시지 목록
function validate(v: FormValues): Partial<Record<keyof FormValues, string>> {
  const errors: Partial<Record<keyof FormValues, string>> = {};
  const name = v.name.trim();
  if (name === '') errors.name = '약 이름을 입력하세요';
  else if (name.length > MAX_NAME_LENGTH) errors.name = `약 이름은 ${MAX_NAME_LENGTH}자 이하`;
  const strength = v.strength.trim();
  // 함량은 선택: 비어 있으면 통과, 적었으면 모양 검사
  if (strength !== '' && !STRENGTH_PATTERN.test(strength)) errors.strength = '함량은 500mg처럼 숫자+단위 (mg, mcg, g, mL, IU)';
  const qty = Number(v.doseQty); // Number('')는 0이라 아래에서 걸러져요
  if (!(qty > 0) || !Number.isInteger(qty * 2)) errors.doseQty = '0.5 단위 숫자 (예: 1, 0.5, 2)';
  const times = parseTimes(v.times);
  if (times.length === 0) errors.times = '먹을 시각을 하나 이상 (예: 08:00, 20:00)';
  else if (!times.every((t) => TIME_PATTERN.test(t))) errors.times = '시각은 08:00처럼 HH:mm';
  return errors;
}

export function MedicationForm({ onSubmit }: MedicationFormProps) {
  const [values, setValues] = useState<FormValues>(EMPTY);
  const [submitted, setSubmitted] = useState(false); // 한 번 제출 시도한 뒤부터 에러 표시

  // 에러는 state로 따로 두지 않고 "values에서 계산" (중복 state 줄이기)
  const errors = validate(values);
  const hasError = Object.keys(errors).length > 0;

  // 입력창 하나에 핸들러 하나씩 만들지 않고, name 속성으로 어느 칸인지 구분
  function handleChange(e: React.ChangeEvent<HTMLInputElement | HTMLTextAreaElement | HTMLSelectElement>) {
    const { name, value } = e.target;
    setValues((prev) => ({ ...prev, [name]: value }));
  }

  function handleSubmit(e: FormEvent<HTMLFormElement>) {
    e.preventDefault(); // 브라우저 기본 동작(페이지 새로고침 + 서버로 전송)을 막음
    setSubmitted(true);
    if (hasError) return;
    onSubmit({
      medication: {
        name: values.name.trim(),
        ...(values.strength.trim() && { strength: values.strength.trim() }), // 빈 칸은 아예 안 보냄
        ...(values.memo.trim() && { memo: values.memo.trim() }),
      },
      schedule: {
        times: [...new Set(parseTimes(values.times))].sort(), // 중복 빼고 시각 순
        doseQty: Number(values.doseQty), // 제출할 때 숫자로
        mealTiming: values.mealTiming,
      },
    });
    setValues(EMPTY); // 등록 후 비우기
    setSubmitted(false);
  }

  return (
    <form onSubmit={handleSubmit} noValidate>
      <div>
        <label htmlFor="name">약 이름</label>
        {/* value + onChange = 제어 컴포넌트: 화면 값의 주인은 React state */}
        <input id="name" name="name" value={values.name} onChange={handleChange} />
        {submitted && errors.name && <p className="error">{errors.name}</p>}
      </div>
      <div>
        <label htmlFor="strength">함량 (선택)</label>
        <input id="strength" name="strength" placeholder="예: 500mg" value={values.strength} onChange={handleChange} />
        {submitted && errors.strength && <p className="error">{errors.strength}</p>}
      </div>
      <div>
        <label htmlFor="doseQty">한 번에 몇 정</label>
        <input id="doseQty" name="doseQty" type="number" step="0.5" min="0.5" value={values.doseQty} onChange={handleChange} />
        {submitted && errors.doseQty && <p className="error">{errors.doseQty}</p>}
      </div>
      <div>
        <label htmlFor="times">먹을 시각 (매일)</label>
        <input id="times" name="times" placeholder="08:00, 20:00" value={values.times} onChange={handleChange} />
        {submitted && errors.times && <p className="error">{errors.times}</p>}
      </div>
      <div>
        <label htmlFor="mealTiming">식사</label>
        <select id="mealTiming" name="mealTiming" value={values.mealTiming} onChange={handleChange}>
          <option value="BEFORE_MEAL">식전</option>
          <option value="AFTER_MEAL">식후</option>
          <option value="ANYTIME">아무때나</option>
        </select>
      </div>
      <div>
        <label htmlFor="memo">메모</label>
        <textarea id="memo" name="memo" value={values.memo} onChange={handleChange} />
      </div>
      <button type="submit">등록</button>
    </form>
  );
}
```
읽는 포인트:
- `[name]: value`: **계산된 속성 이름**(JS). `name`이 `'strength'`면 `{ ...prev, strength: value }`가 돼요. 입력칸의 `name` 속성과 `FormValues`의 키 이름을 맞춰 둔 덕분이에요.
- `Partial<Record<keyof FormValues, string>>`: "FormValues의 키마다 에러 문자열이 **있을 수도**" (2단계 ⑥ 유틸리티 타입).
- `...(조건 && { memo })`: 조건이 거짓이면 `...''`(아무것도 안 펼침), 참이면 memo 필드를 추가해요. `memo?: string`이라 빈 문자열 대신 **필드 자체를 빼는** 게 타입 의도에 맞아요.
- `Number(values.doseQty)`: 숫자 칸도 값은 문자열이라 제출할 때 숫자로 바꿔요. `Number('')`는 `0`이라 `qty > 0` 검사에 걸려요. `Number.isInteger(qty * 2)`는 "0.5 단위"(반 정까지)만 통과시켜요.
- `parseTimes`·`TIME_PATTERN`: `'08:00, 20:00'`을 쉼표로 나눠 시각마다 `HH:mm` 모양인지 봐요. `new Set`으로 같은 시각을 빼고 `.sort()`로 시각 순으로 맞춰요(`'08:00'`처럼 두 자리라 글자 순 = 시각 순).
- `<select>`도 `value` + `onChange`로 제어해요. 그래서 `handleChange`의 이벤트 타입에 `HTMLSelectElement`가 들어가요.
- `STRENGTH_PATTERN`: 정규식으로 "숫자(소수 가능) + 단위" 모양만 통과시켜요. `500mg`, `0.5mg`, `25 mcg`는 통과, `1000`, `오백`은 에러. 함량은 선택이라 **비어 있으면 검사하지 않아요.**
- 이름 길이는 `MAX_NAME_LENGTH`(200, DB 컬럼 `varchar(200)`과 같은 값)로 검사해요. 상수를 `shared`에 두어 화면과 백엔드가 같은 숫자를 써요.
- `noValidate`: 브라우저 기본 검사 말풍선을 끄고 우리 검사만 써요.
- `<button type="submit">`: 폼 안의 버튼은 기본이 submit이지만 명시해 두면 읽기 쉬워요. 폼 안에 **제출이 아닌** 버튼을 두려면 `type="button"`을 꼭 적어요.

### 3. 연습장 `src/lab/04-events.tsx`
```tsx
// 모듈 ④ 이벤트 연습장
import { useState, type MouseEvent } from 'react';
import { MedicationForm } from '../components/MedicationForm.tsx';
import type { NewMedication } from '../domain/newMedication.ts';

// ── 1. 이벤트 전파(버블링): 안쪽 → 바깥쪽 순서로 올라가요 ──
function BubblingDemo() {
  return (
    <div className="box" onClick={() => console.log('3. 카드(바깥) 클릭')}>
      카드 영역
      <button
        onClick={(e: MouseEvent<HTMLButtonElement>) => {
          console.log('1. 삭제 버튼 클릭');
          e.stopPropagation(); // 이 줄을 지우면 "카드 클릭"도 같이 찍혀요
          console.log('2. 전파 멈춤');
        }}
      >
        삭제
      </button>
    </div>
  );
}

// ── 2. 핸들러를 "넘기기" vs "호출하기" ──
function PassVsCall() {
  const [n, setN] = useState(0);
  return (
    <p>
      {/* ✅ 함수를 넘김: 클릭할 때 실행 */}
      <button onClick={() => setN(n + 1)}>+1</button>
      {/* ❌ onClick={setN(n + 1)} 는 렌더링 중에 바로 실행 → 무한 렌더링 에러 */}
      <span> {n}</span>
    </p>
  );
}

export function EventsLab() {
  const [registered, setRegistered] = useState<NewMedication[]>([]);
  return (
    <section>
      <h1>이벤트와 폼</h1>
      <h2>1. 버블링</h2>
      <BubblingDemo />
      <h2>2. 넘기기 vs 호출하기</h2>
      <PassVsCall />
      <h2>3. 약 등록 폼</h2>
      {/* 자식(폼)이 onSubmit으로 알려 주면, 부모가 목록에 추가 */}
      <MedicationForm onSubmit={(input) => setRegistered((prev) => [...prev, input])} />
      <pre>{JSON.stringify(registered, null, 2)}</pre>
    </section>
  );
}
```
`src/index.css`에 추가:
```css
/* 모듈 ④ 폼 */
form div {
  margin-bottom: 8px;
}
label {
  display: block;
  font-size: 0.9em;
}
.error {
  color: crimson;
  margin: 2px 0;
  font-size: 0.85em;
}
.box {
  border: 1px dashed #999;
  padding: 8px;
}
```
`App.tsx`에서 `EventsLab`으로 바꿔 끼워요.

### 실행 결과 (실제 확인)
| 한 것 | 결과 |
|---|---|
| `삭제` 클릭 | 콘솔 `1. 삭제 버튼 클릭`, `2. 전파 멈춤` (3번은 안 찍힘) |
| 아무것도 안 쓰고 `등록` | 이름 밑에 `약 이름을 입력하세요`, 시각 밑에 `먹을 시각을 하나 이상 (예: 08:00, 20:00)` (함량은 선택이라 에러 없음) |
| 이름 `오메가3`, 함량 `1000` | 함량 밑에 `함량은 500mg처럼 숫자+단위 (mg, mcg, g, mL, IU)` (입력하는 즉시 바뀜) |
| 몇 정 `0.3`, 시각 `8시` | `0.5 단위 숫자 (예: 1, 0.5, 2)`, `시각은 08:00처럼 HH:mm` |
| 함량 `1000mg`, 몇 정 `2`, 시각 `20:00, 08:00`, 메모 `아침` → `등록` | 폼이 비워지고 아래에 JSON 표시 |
| 이름 `비타민C`, 시각 `09:00`만 → `등록` | JSON의 `medication`이 `{ "name": "비타민C" }` (빈 함량·메모는 필드가 없음) |
```json
[
  {
    "medication": {
      "name": "오메가3",
      "strength": "1000mg",
      "memo": "아침"
    },
    "schedule": {
      "times": ["08:00", "20:00"],
      "doseQty": 2,
      "mealTiming": "AFTER_MEAL"
    }
  }
]
```
(화면의 JSON은 배열을 줄마다 펼쳐 보여 줘요. 위는 줄여 적은 것)
빈칸으로 둔 필드는 `""`가 아니라 **아예 없는** 걸 확인해요. `strength?: string`이라 "모름"은 빈 문자열 대신 필드를 빼는 게 타입 의도에 맞아요. `doseQty`는 따옴표 없는 **숫자**, `times`는 시각 순으로 정렬돼 있어요.

```mermaid
sequenceDiagram
  participant U as 사용자
  participant F as MedicationForm (자식)
  participant L as EventsLab (부모)
  U->>F: 입력 (onChange마다 setValues)
  U->>F: 등록 클릭 → onSubmit 이벤트
  F->>F: preventDefault, validate
  F->>L: props.onSubmit({ medication, schedule })
  L->>L: setRegistered([...prev, input])
  Note over L: 부모 다시 렌더링 → JSON 갱신
  F->>F: setValues(EMPTY) → 폼 비움
```
폼은 "**무엇을** 입력받았는지"만 알리고, "**그걸로 뭘 할지**"(목록에 추가, 서버 저장)는 부모가 정해요. 모듈 ⑩에서 이 폼을 **한 글자도 안 고치고** 서버 저장 화면에 그대로 써요.

## 더 깊이 (선택 실습 `src/lab/04-deeper.tsx`): React 19 폼 액션
> 보는 법: 파일을 만든 뒤 `App.tsx`에서 지금 연습장 대신 `FormActionLab`을 import 해서 보여 주세요(끝나면 원래대로).
React 19부터 `<form action={함수}>`에 함수를 바로 넣을 수 있어요. state 없이 **비제어 입력 + FormData**로 같은 폼을 만들어 비교해 봐요.
```tsx
// 모듈 ④ 더 깊이: React 19 폼 액션 (비제어 입력 + FormData + useActionState)
import { useActionState } from 'react';

interface FormState {
  message: string;
  ok: boolean;
}

const sleep = (ms: number) => new Promise((r) => setTimeout(r, ms));

// 액션: (이전 상태, 폼 데이터) → 다음 상태. async여도 돼요
async function registerAction(_prev: FormState, formData: FormData): Promise<FormState> {
  const name = String(formData.get('name') ?? '').trim(); // input의 name 속성으로 꺼냄
  const strength = String(formData.get('strength') ?? '').trim();
  if (!name) return { ok: false, message: '약 이름을 입력하세요' };
  await sleep(500); // 서버 저장 흉내
  return { ok: true, message: `${name} ${strength} 등록 완료`.replace('  ', ' ') };
}

export function FormActionLab() {
  // [마지막 결과 상태, form에 넣을 액션, 진행 중 여부]
  const [state, formAction, isPending] = useActionState(registerAction, { ok: false, message: '' });
  return (
    // onSubmit + preventDefault 대신 action. 제출되면 React가 FormData를 만들어 액션을 부름
    <form action={formAction}>
      <h2>폼 액션 버전 (state 없이)</h2>
      {/* value/onChange 없음 = 비제어 입력. 값은 브라우저(DOM)가 들고 있음 */}
      <input name="name" placeholder="약 이름" />
      <input name="strength" placeholder="함량 (예: 500mg)" />
      <button disabled={isPending}>{isPending ? '저장 중…' : '등록'}</button>
      {state.message && <p className={state.ok ? 'notice' : 'error'}>{state.message}</p>}
    </form>
  );
}
```
실제로 해 본 결과:
| 한 것 | 결과 |
|---|---|
| 함량만 `500mg` 넣고 등록 | `약 이름을 입력하세요` 표시, **그리고 함량 칸이 비워짐** |
| 이름·함량 넣고 등록 | 버튼이 `저장 중…`(비활성) → 0.5초 뒤 `타이레놀 500mg 등록 완료`, 입력칸 비워짐 |

| 비교 | 제어 폼 (따라치기) | 폼 액션 (더 깊이) |
|---|---|---|
| 입력값 주인 | React state | 브라우저 DOM |
| 값 읽는 때 | 매 입력 | 제출할 때 한 번 (`FormData`) |
| 실시간 검사 | 쉬움 | 어려움 (제출해야 검사) |
| 진행 중 표시 | 직접 state 관리 | `isPending` 기본 제공 |
| 제출 후 | 직접 비움 | **자동으로 비워짐 (실패해도!)** |

표의 마지막 줄이 함정이에요. 액션이 끝나면 React가 비제어 입력을 초기화해서, **검사 실패여도 사용자가 친 값이 사라져요.** 실무에선 실패 시 입력값을 state로 돌려주고 `defaultValue`로 다시 채우는 식으로 보완해요. 이 단계에서는 제어 폼을 쓰고, 폼 액션은 "이런 방식도 있다" 정도로 알아 두면 돼요.

## 직접 해보기
과제마다 **상황 → 만들 것 → 순서 → 힌트 → 확인** 순서예요. 시작 코드의 `TODO`만 채우면 돼요. 정답은 맨 아래 **정답 보기**를 눌러야 보여요. 먼저 직접 해 보고 비교하세요.

**시작 코드** `src/lab/tasks/04-task.tsx` (`App.tsx`에서 `Task04`를 보여 주세요)
```tsx
// 모듈 ④ 직접 해보기
import { useState } from 'react';
import type { MealTiming } from '@shared';

// ── 과제 1: 식전·식후 고르기 (제어 select) ──
const OPTIONS: { value: MealTiming; label: string }[] = [
  { value: 'BEFORE_MEAL', label: '식전' },
  { value: 'AFTER_MEAL', label: '식후' },
  { value: 'ANYTIME', label: '아무때나' },
];

function MealTimingSelect({ value, onChange }: { value: MealTiming; onChange: (v: MealTiming) => void }) {
  // TODO: <select value={value} onChange={...}> 안에 OPTIONS를 <option>으로
  console.log(value, onChange, OPTIONS); // 다 만들면 이 줄은 지워요
  return <select />;
}

// ── 과제 2: 이름 20자 제한 + 글자 수 ──
const MAX_NAME = 20;

function NameInput() {
  const [name, setName] = useState('');
  // TODO: 글자 수, 에러 메시지를 name에서 계산 (state 추가 금지)
  console.log(MAX_NAME); // 다 만들면 이 줄은 지워요
  return <input value={name} onChange={(e) => setName(e.target.value)} />;
}

export function Task04() {
  const [timing, setTiming] = useState<MealTiming>('AFTER_MEAL');
  return (
    <section>
      <h2>과제 1</h2>
      <MealTimingSelect value={timing} onChange={setTiming} />
      <p>고른 값: {timing}</p>
      <h2>과제 2</h2>
      <NameInput />
    </section>
  );
}
```

### 과제 1. 식전·식후 고르기 (20분)
**상황**: 폼 안의 식사 칸처럼 식전/식후를 고르는 칸을, 다른 화면에서도 쓰게 **따로 떼어** 만들어요. 값은 부모(`Task04`)가 들고 있어요(제어 컴포넌트).

| 한 것 | 아래 글자 |
|---|---|
| 처음 | `고른 값: AFTER_MEAL` (선택칸 `식후`) |
| `식전` 고름 | `고른 값: BEFORE_MEAL` |
| `아무때나` 고름 | `고른 값: ANYTIME` |

**순서**
1. `<select value={value}>` 안에 `OPTIONS.map`으로 `<option>`
2. `onChange`에서 고른 값을 부모의 `onChange`로
3. `console.log` 줄 지우기

**힌트**
- 원리 3 그림 그대로: `value`는 부모가 준 값, 바뀌면 `onChange`로 알림. 이 컴포넌트엔 state가 없어요.
- `e.target.value`는 그냥 `string`이라 타입 에러가 나요. 값은 `OPTIONS`에서만 오니 `as MealTiming`으로 알려 줘요(2단계 ④).

<details><summary>정답 보기</summary>

```tsx
function MealTimingSelect({ value, onChange }: { value: MealTiming; onChange: (v: MealTiming) => void }) {
  return (
    <select value={value} onChange={(e) => onChange(e.target.value as MealTiming)}>
      {OPTIONS.map((o) => (
        <option key={o.value} value={o.value}>
          {o.label}
        </option>
      ))}
    </select>
  );
}
```
</details>

**확인**: 표대로 `고른 값`이 바뀌면 성공.

### 과제 2. 이름 20자 제한 (15분)
**상황**: 입력하면서 글자 수를 보여 주고, 20자를 넘으면 에러를 보여 줘요.

| 입력 | 옆 | 아래 |
|---|---|---|
| (비어 있음) | `(0/20)` | |
| `타이레놀` | `(4/20)` | |
| 21자 이상 | `(21/20)` | 빨간 `이름은 20자 이하` |

**순서**: 글자 수·에러를 `name`으로 **계산**(state 추가 금지) → input 옆에 `(n/20)` → 에러면 `<p className="error">`.

**힌트**: `MedicationForm`의 `errors`가 state가 아니라 계산인 것과 같은 이유예요(원리 4).

<details><summary>정답 보기</summary>

```tsx
function NameInput() {
  const [name, setName] = useState('');
  const error = name.length > MAX_NAME ? `이름은 ${MAX_NAME}자 이하` : null;
  return (
    <div>
      <input value={name} onChange={(e) => setName(e.target.value)} /> ({name.length}/{MAX_NAME})
      {error && <p className="error">{error}</p>}
    </div>
  );
}
```
</details>

**확인**: 칠 때마다 숫자가 바로 바뀌고, 21번째 글자에서 에러가 나오면 성공.

### 과제 3 (선택). 이벤트 순서 실험 (10분)
따라치기 `BubblingDemo`로 콘솔 순서를 예측하고 확인해요.

| 실험 | 콘솔 순서 (예측 → 확인) |
|---|---|
| 그대로 (stopPropagation 있음) | 1, 2 |
| `stopPropagation` 줄 지움 | ? |
| 카드 `onClick` → `onClickCapture` | ? |

**힌트**: 이벤트는 위에서 아래로 내려가는 **캡처** 단계를 먼저 지나고, 아래에서 위로 올라오는 **버블** 단계를 지나요. `Capture` 핸들러는 내려가는 길에 실행돼요.

<details><summary>정답 보기</summary>

| 실험 | 콘솔 순서 |
|---|---|
| stopPropagation 지움 | 1, 2, 3 (버튼 → 카드로 올라감) |
| onClickCapture | 3, 1, 2 (카드가 내려가는 길에 먼저. stopPropagation은 이미 지나간 캡처를 못 막음) |
</details>

## 자주 막히는 곳
- **등록 누르면 화면이 깜빡이고 다 사라짐** → `e.preventDefault()`를 빼먹어서 브라우저가 페이지를 새로 불렀어요.
- **입력칸에 글자가 안 쳐짐** → `value`만 주고 `onChange`를 안 줬거나, `handleChange`에서 키 이름이 틀려서 state가 안 바뀌어요(`name` 속성 확인).
- **콘솔 `A component is changing an uncontrolled input to be controlled`** → `value={undefined}`로 시작했다가 문자열이 됐어요. 초기값을 `''`로.
- **`Too many re-renders`** → `onClick={setN(n + 1)}`. 화살표 함수로 감싸요.
- **`e.target.value`가 숫자일 거라 생각** → 항상 문자열. `Number()` 변환, 빈 문자열 처리(`Number('') === 0` 주의).
- **폼 안의 "취소" 버튼을 눌렀는데 제출됨** → `type="button"`을 안 적어서 기본값 submit.

## 체크포인트
- [ ] 약 등록 폼이 검사 메시지를 보여 주고, 통과하면 부모 목록에 추가된다 (빈 함량·메모는 필드 없이)
- [ ] 핸들러 넘기기 vs 호출하기 차이를 설명할 수 있다
- [ ] 제어 컴포넌트 흐름(입력 → onChange → state → 렌더링 → value)을 그릴 수 있다
- [ ] 에러를 state로 두지 않은 이유를 말할 수 있다
- [ ] 커밋: `feat(frontend): 약 등록 폼 (제어 컴포넌트)`

## 링크 (2026-12-21 확인)
- 이벤트에 응답하기: https://ko.react.dev/learn/responding-to-events
- State를 사용해 Input 다루기: https://ko.react.dev/learn/reacting-to-input-with-state
- State 구조 선택하기 (중복 state 피하기): https://ko.react.dev/learn/choosing-the-state-structure
- `<input>` 참고서 (제어 입력): https://ko.react.dev/reference/react-dom/components/input
- `<form>` 참고서 (action): https://ko.react.dev/reference/react-dom/components/form
- useActionState: https://ko.react.dev/reference/react/useActionState
- 🎥 생활코딩 React 2022 "이벤트"(한국어): https://opentutorials.org/module/5950/31267 · "생성 기능 구현"(폼 제출): https://opentutorials.org/module/5950/31269

## 학습 기록 틀
- **저장 파일**: `docs/study-log/4-react.md`
- **파일 안 제목**: `### ④ 이벤트와 폼`
- 커밋 메시지 예: `docs: 4단계 ④ 학습 기록`
```markdown
### ④ 이벤트와 폼
- 제어 컴포넌트 흐름 (내 말로):
- preventDefault와 stopPropagation의 차이:
- state로 두지 않고 계산한 값과 이유:
- 막혔던 점과 해결:
```
