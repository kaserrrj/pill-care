# 모듈 ① Vite로 시작하기와 JSX

## 목표
- `frontend/`에 Vite + React + TypeScript 프로젝트를 만들고 개발 서버를 띄운다
- 브라우저가 React 앱을 **어떤 순서로** 띄우는지 그림으로 설명할 수 있다
- JSX가 HTML이 아니라 **객체를 만드는 JS 식**이라는 걸 이해하고, JSX 문법 규칙을 안다
- `shared/`의 타입을 `@shared`로 가져다 쓸 수 있다

## 건너뛰기 체크
1. `<h1 className="t">{name}</h1>`는 실행될 때 무엇으로 바뀔까?
2. JSX 안에서 `class` 대신 `className`을 쓰는 이유는?
3. `npm run dev`와 `npm run build`는 각각 무엇을 할까?

## 원리 1: React 앱이 화면에 뜨기까지
Spring MVC + JSP는 **서버가 HTML을 완성해서** 보내 줘요. React(이번 단계 방식)는 반대로, 서버는 **거의 빈 HTML과 JS 파일**만 주고 **브라우저 안에서 JS가 화면을 만들어요**. 이런 앱을 SPA(Single Page Application)라고 해요.

```mermaid
sequenceDiagram
  participant B as 브라우저
  participant V as Vite 개발 서버
  B->>V: GET / (주소창에 localhost:5173)
  V-->>B: index.html (<div id="root"></div> + script 한 줄)
  B->>V: GET /src/main.tsx
  V-->>B: TS·JSX를 JS로 바꿔서 응답
  B->>V: import 된 App.tsx, react 등 요청
  V-->>B: 각각 변환해서 응답
  Note over B: main.tsx 실행<br/>createRoot(#root).render(<App/>)
  Note over B: App 함수 호출 → 화면 설명(객체) 생성<br/>→ React가 실제 DOM을 만들어 #root 안에 넣음
```
1. `index.html`에는 내용이 거의 없어요. `<div id="root"></div>` 빈 상자와 `<script type="module" src="/src/main.tsx">` 한 줄이 전부예요.
2. `main.tsx`가 `createRoot(document.getElementById('root')!)`로 그 빈 상자를 React에게 맡기고, `.render(<App />)`로 첫 화면을 그려요.
3. 그 뒤로 `#root` 안쪽은 **React가 주인**이에요. jQuery처럼 `$('#root').html(...)`로 직접 고치면 React가 모르는 변경이라 엉켜요.

| 비교 | JSP / Thymeleaf | React SPA |
|---|---|---|
| HTML을 만드는 곳 | 서버 (요청마다) | 브라우저 (JS 실행) |
| 화면 이동 | 새 HTML 페이지 요청 | JS가 화면만 바꿈 (모듈 ⑩) |
| 서버가 주는 것 | 완성된 HTML | 빈 HTML + JS + 데이터(JSON, 6단계 API) |
| 데이터 바뀌면 | 페이지 새로고침 또는 jQuery로 DOM 수정 | state를 바꾸면 React가 다시 그림 (모듈 ③) |

### 원리 2: JSX는 함수 호출로 바뀌는 "식"이다
브라우저는 JSX를 몰라요. Vite가 파일을 보낼 때 JSX를 **함수 호출**로 바꿔요. 이번 모듈의 연습 파일이 실제로 어떻게 바뀌는지 개발 서버에서 꺼내 본 결과예요(줄여서 옮김).

```tsx
// 내가 쓴 코드
<h1>{today} 복용 약</h1>
```
```js
// Vite가 바꿔서 브라우저에 보낸 코드 (개발 모드)
_jsxDEV("h1", { children: [today, " 복용 약"] }, ...)
```
그리고 그 함수가 돌려주는 건 **평범한 JS 객체**예요(Node에서 직접 호출해 본 결과).
```js
jsx('h1', { className: 'title', children: '오늘 복용' })
// → { $$typeof: Symbol(react.transitional.element), type: 'h1', key: null,
//     props: { className: 'title', children: '오늘 복용' }, ... }
```
- 이 객체를 **React 엘리먼트**라고 불러요. "h1을 이런 속성으로 그려 줘"라는 **설명서**일 뿐, 아직 화면(DOM)이 아니에요.
- 그래서 JSX는 **값**이에요. 변수에 담고, 삼항 연산자로 고르고, 배열에 넣고, 함수에서 return 할 수 있어요.
- `class` 대신 `className`인 이유: JSX 속성은 결국 JS 객체의 키(`{ className: ... }`)가 되고, DOM 속성 이름도 `element.className`이라 그걸 따랐어요. `for`도 JS 예약어라 `htmlFor`예요.

```mermaid
flowchart LR
  A["JSX<br/>&lt;h1&gt;{today}&lt;/h1&gt;"] -->|"Vite(빌드 도구)가 변환"| B["jsx('h1', {children: today})"]
  B -->|"실행"| C["React 엘리먼트 (객체)<br/>{type:'h1', props:{...}}"]
  C -->|"React DOM이 처음 한 번"| D["진짜 DOM<br/>document.createElement('h1')"]
```

### 원리 3: 선언형 UI — "어떻게"가 아니라 "무엇을"
jQuery·WebSquare 방식(명령형)은 **화면을 바꾸는 순서**를 적어요. React 방식(선언형)은 **지금 데이터일 때 화면이 어떤 모양인지**만 적어요.

```js
// 명령형 (jQuery): 바뀔 때마다 무엇을 어떻게 고칠지 직접 적음
$('#count').text(count);
if (count === total) $('#done').show(); else $('#done').hide();
```
```tsx
// 선언형 (React): count가 무엇이든 "이 모양"이라고만 적음. 바뀐 부분 고치기는 React가 함
<p>{count} / {total} {count === total && <strong>다 드셨어요!</strong>}</p>
```
- 명령형은 상태가 늘수록 "어느 순서로 무엇을 고쳤나"를 추적하기 어려워져요(숨겼던 걸 다시 보여 줬나? 두 번 붙였나?).
- 선언형은 **같은 데이터 → 항상 같은 화면**이라 예측하기 쉬워요. 이게 4단계 전체를 관통하는 생각이에요: **UI = f(state)**.

### 원리 4: Vite 개발 서버와 빌드는 하는 일이 다르다
```mermaid
flowchart TB
  subgraph DEV["npm run dev (개발)"]
    D1["브라우저가 파일 요청"] --> D2["그 파일 하나만<br/>TS·JSX → JS 변환해서 응답"]
    D2 --> D3["파일 저장하면 바뀐 모듈만<br/>교체 (HMR, 새로고침 없음)"]
  end
  subgraph BUILD["npm run build (배포용)"]
    B1["tsc -b<br/>타입 검사만"] --> B2["vite build<br/>모든 파일을 묶고(번들) 줄여서"]
    B2 --> B3["dist/ 폴더<br/>index.html + assets/*.js"]
  end
```
- **개발 서버**: 미리 다 묶지 않고, 브라우저가 요청하는 파일만 그때그때 바꿔 줘요(브라우저가 `import`를 직접 이해하는 ES 모듈 방식). 그래서 시작이 빨라요. 저장하면 바뀐 부분만 바꿔 끼우는 **HMR**(Hot Module Replacement) 덕에 입력해 둔 값도 유지돼요.
- **빌드**: 배포용으로 파일을 하나(또는 몇 개)로 묶고 공백·주석을 빼서 작게 만들어요. 7단계에서 이 `dist/`를 Nginx 같은 웹 서버에 올려요.
- **Vite는 타입 검사를 하지 않아요.** 타입만 지우고 실행해요(2단계 ①의 type stripping과 같은 생각). 그래서 빌드 스크립트가 `tsc -b && vite build`로 타입 검사를 먼저 해요. 개발 중엔 VS Code 빨간 줄과 `npx tsc -b`로 확인해요.

## 해설: JSX 기본 문법 표
새 프레임워크의 첫 모듈이라 JSX 문법 규칙을 한 번에 모았어요. 따라치기 파일에 전부 들어 있어요.

| 규칙 | 예 | 이유 |
|---|---|---|
| return 하는 JSX는 **최상위 요소 하나** | `<section>...</section>` 또는 `<>...</>` | 함수는 값 하나만 돌려줄 수 있어서. `<>`(Fragment)는 DOM에 흔적이 안 남는 묶음 |
| 모든 태그는 **닫아야** 함 | `<input />`, `<br />` | HTML은 봐주지만 JSX는 XML처럼 엄격 |
| `{ }` 안에는 JS **식**(값이 나오는 것) | `{med.name}`, `{a ? 'x' : 'y'}`, `{list.map(...)}` | `if`, `for` 같은 **문**은 못 넣음 → 삼항·`&&`·`map` 사용 |
| `class` → `className`, `for` → `htmlFor` | `<label htmlFor="memo">` | JS 예약어·DOM 속성 이름과 맞춤 |
| 속성 이름은 **camelCase** | `onClick`, `tabIndex`, `maxLength` | DOM 프로퍼티 이름 규칙 (예외: `aria-*`, `data-*`는 하이픈 그대로) |
| `style`은 **객체** | `style={{ color: 'red', fontWeight: 'bold' }}` | 바깥 `{}`는 "JS 시작", 안쪽 `{}`는 객체 |
| 문자열 속성은 `" "`, 그 외는 `{ }` | `name="memo"`, `width={120}`, `disabled={true}` | `width="120"`은 문자열 |
| 주석 | `{/* 주석 */}` | JSX 안에서 `//`는 글자로 보임 |
| 안 그려지는 값 | `true`, `false`, `null`, `undefined` | 조건부 렌더링에 씀. **`0`은 그려짐** (모듈 ⑤ 함정) |
| 소문자 태그 = HTML, **대문자 = 컴포넌트** | `<div>` vs `<MedicationCard>` | 소문자면 문자열 `'div'`, 대문자면 함수를 type으로 넘김 |

## 따라치기

### 1. 프로젝트 만들기
1단계에서 만든 `frontend/` 폴더에는 `.gitkeep`만 있어요. create-vite는 **비어 있지 않은 폴더**에서는 멈추니까 먼저 지워요.
```bash
cd /c/dev/pill-care        # 저장소 루트 (MSYS2 터미널 기준 경로)
rm frontend/.gitkeep
npm create vite@latest frontend -- --template react-ts --no-immediate --no-eslint --no-devtools
cd frontend
npm install
npm run dev
```
- `--template react-ts`: React + TypeScript 템플릿. `--no-immediate`: 설치·실행을 묻지 않고 파일만 만들기.
- `--no-eslint`: 린터는 Oxlint(기본). `--no-devtools`: Vite DevTools는 안 넣음. 옵션 없이 실행하면 중간에 `Which linter to use?`·`Add Vite DevTools?`를 물어요. 그때는 각각 **Oxlint**, **No**를 고르면 같아요(ESLint를 고르면 TypeScript가 6으로 묶여요).
- `npm create vite@latest frontend -- ...`의 `--`: 그 뒤 옵션을 npm이 아니라 create-vite에게 넘기라는 표시예요.
- 터미널에 `Local: http://localhost:5173/`이 나오면 Ctrl+클릭. Vite·React 로고와 Count 버튼이 보이면 성공이에요.
- **개발 서버 터미널은 켜 둔 채로**, 다른 명령은 VS Code 터미널 옆 `+`로 새 터미널을 열어서 쳐요.

### 2. 생긴 파일 둘러보기
| 파일 | 하는 일 |
|---|---|
| `index.html` | 빈 `#root` 상자 + `main.tsx`를 부르는 script. Vite에서는 이 파일이 **시작점** |
| `src/main.tsx` | `createRoot(#root).render(<App />)`: React에게 #root를 맡김 |
| `src/App.tsx` | 첫 화면 컴포넌트 (이제 우리가 갈아엎을 곳) |
| `vite.config.ts` | Vite 설정. `react()` 플러그인이 JSX 변환·HMR 담당 |
| `tsconfig.json` | 두 설정을 묶는 껍데기 (`references`) |
| `tsconfig.app.json` | `src/`(브라우저 코드)용 TS 설정. `"jsx": "react-jsx"`, `noEmit` 등 |
| `tsconfig.node.json` | `vite.config.ts`(Node에서 실행)용 TS 설정 |
| `.oxlintrc.json` | 린터(Oxlint) 설정. 훅 규칙(`rules-of-hooks`) 검사 포함 |
| `package.json` | `dev`/`build`/`lint`/`preview` 스크립트, 의존성 |

`src/main.tsx`는 이렇게 생겼어요(템플릿 그대로, 주석만 추가해서 읽어 보기).
```tsx
import { StrictMode } from 'react'
import { createRoot } from 'react-dom/client'
import './index.css' // CSS도 import 하면 Vite가 <style>로 넣어 줌
import App from './App.tsx'

// #root 요소를 찾아 React에게 맡기고(createRoot), 첫 화면을 그림(render)
// '!'는 "null 아님" 단언(2단계 ④): index.html에 #root가 반드시 있으니까
createRoot(document.getElementById('root')!).render(
  // StrictMode: 개발 모드에서만 일부 함수를 일부러 두 번 실행해 실수를 드러내 줌 (모듈 ②⑦)
  <StrictMode>
    <App />
  </StrictMode>,
)
```

### 3. 템플릿 정리
연습에 방해되는 예시 파일을 지워요.
```bash
rm -r src/assets src/App.css public/icons.svg
```
`src/index.css`는 내용을 전부 지우고 아래로 바꿔요(꾸미기는 이 단계 목표가 아니라 최소만).
```css
/* 아주 기본만. 꾸미기는 이 단계의 목표가 아니에요 */
:root {
  font-family: system-ui, 'Malgun Gothic', sans-serif;
  line-height: 1.5;
  color: #222;
  background: #fafafa;
}
body {
  margin: 0;
}
#root {
  max-width: 720px;
  margin: 0 auto;
  padding: 16px;
}
button {
  cursor: pointer;
}
```

### 4. `shared/` 타입 연결 (`@shared`)
2단계에서 만든 `shared/src`의 타입을 `import ... from '@shared'`로 쓰게 해요. **TS(빨간 줄 검사)** 와 **Vite(실제 실행)** 두 곳에 알려 줘야 해요.

`tsconfig.app.json`을 아래로 통째로 바꿔요. 템플릿에서 달라진 곳은 `paths`와 맨 아래 `include` 두 군데예요.
- `paths`: `'@shared'`라고 쓰면 `../shared/src/index.ts`를 뜻함
- `include`: shared 파일도 타입 검사 대상에
```json
{
  "compilerOptions": {
    "tsBuildInfoFile": "./node_modules/.tmp/tsconfig.app.tsbuildinfo",
    "target": "es2023",
    "lib": ["ES2023", "DOM"],
    "module": "esnext",
    "types": ["vite/client"],
    "allowArbitraryExtensions": true,
    "skipLibCheck": true,

    /* Bundler mode */
    "moduleResolution": "bundler",
    "allowImportingTsExtensions": true,
    "verbatimModuleSyntax": true,
    "moduleDetection": "force",
    "noEmit": true,
    "jsx": "react-jsx",

    /* shared/ 공용 타입 연결 */
    "paths": {
      "@shared": ["../shared/src/index.ts"]
    },

    /* Linting */
    "noUnusedLocals": true,
    "noUnusedParameters": true,
    "erasableSyntaxOnly": true,
    "noFallthroughCasesInSwitch": true
  },
  "include": ["src", "../shared/src"]
}
```
`vite.config.ts`는 아래로 바꿔요.
```ts
import react from '@vitejs/plugin-react'
import { defineConfig } from 'vite'

// https://vite.dev/config/
export default defineConfig({
  plugins: [react()],
  resolve: {
    // tsconfig.app.json의 paths(@shared)를 Vite도 똑같이 읽게 함
    tsconfigPaths: true,
  },
})
```
> `shared/src/index.ts`가 `'./medication.ts'`처럼 확장자를 붙여 import 해도 괜찮아요. 템플릿 설정에 `allowImportingTsExtensions`가 이미 켜져 있어요.

### 5. JSX 연습장 `src/lab/01-jsx.tsx`
```tsx
// 모듈 ① JSX 연습장. 화면에 보이는 것과 코드를 나란히 비교해 보세요.
import { MAX_NAME_LENGTH, type Medication } from '@shared';

// 컴포넌트 바깥: 렌더링할 때마다 새로 만들 필요 없는 값
const med: Medication = {
  id: 1,
  userId: 1,
  name: '타이레놀',
  strength: '500mg',
  createdAt: '2027-01-06T09:00:00+09:00',
};

export function JsxLab() {
  const today = '2027-01-06'; // 일반 JS 값 (날짜 계산은 모듈 ⑪에서)
  const doseQty = 1; // 한 번에 몇 정 (스케줄 정보라 Medication에는 없어요. 모듈 ②)
  const isMany = doseQty >= 2;

  // return 뒤의 ( ... ) 안이 JSX. 결국 "화면 설명 객체"를 만드는 JS 식이에요.
  return (
    <section className="lab">
      {/* 1. 중괄호 {} 안에는 JS "식"(값이 나오는 것)을 넣어요 */}
      <h1>{today} 복용 약</h1>
      <p>
        {med.name} {med.strength} (이름은 최대 {MAX_NAME_LENGTH}자)
      </p>

      {/* 2. 속성 이름: class 대신 className, for 대신 htmlFor */}
      <label htmlFor="memo">메모</label>
      <input id="memo" defaultValue={med.memo ?? ''} />

      {/* 3. style은 문자열이 아니라 객체, 속성 이름은 camelCase */}
      <p style={{ color: isMany ? 'crimson' : 'seagreen', fontWeight: 'bold' }}>
        한 번에 {doseQty}정
      </p>

      {/* 4. 배열을 넣으면 차례로 그려요 (key는 모듈 ⑤에서) */}
      <ul>{['아침', '점심', '저녁'].map((t) => <li key={t}>{t}</li>)}</ul>

      {/* 5. 렌더링 안 되는 값: true, false, null, undefined */}
      <p>
        [{true}][{false}][{null}][{undefined}][{0}]
      </p>
    </section>
  );
}
```
`src/App.tsx`는 전부 지우고 연습장을 보여 주게 바꿔요.
```tsx
import { JsxLab } from './lab/01-jsx.tsx';

// 지금은 연습장 컴포넌트를 하나씩 바꿔 끼우며 봐요 (라우팅은 모듈 ⑩)
export default function App() {
  return <JsxLab />;
}
```
저장하면 브라우저가 알아서 바뀌어요(HMR). 화면 결과:
```
2027-01-06 복용 약
타이레놀 500mg (이름은 최대 200자)
메모 [입력칸]
한 번에 1정          ← 초록색 굵은 글씨
• 아침 • 점심 • 저녁
[][][][][0]          ← true/false/null/undefined는 안 보이고 0만 보임
```
검사도 해 봐요(개발 서버와 다른 터미널에서).
```bash
npx tsc -b        # 타입 검사. 아무 출력 없으면 통과
npm run lint      # Oxlint 검사
```

### 6. 저장소에 올리기
`frontend/.gitignore`가 템플릿에 들어 있어서 `node_modules/`, `dist/`는 자동으로 빠져요.
```bash
cd ..             # 저장소 루트
git add frontend
git commit -m "feat(frontend): Vite React 프로젝트 생성, @shared 연결"
git push
```
Fork에서는 `frontend/` 아래 파일들을 Stage → 메시지 입력 → Commit → Push.

## 더 깊이 (선택 실습 `src/lab/01-deeper.tsx`)
JSX가 정말 "객체를 만드는 식"인지 직접 확인해요.
```tsx
// 모듈 ① 더 깊이: JSX는 "객체를 만드는 식"이다
import { createElement } from 'react';

// 1. JSX로 만든 것과 createElement로 만든 것은 같은 모양의 객체
// createElement(태그 또는 컴포넌트, props, 안에 들어갈 내용)
//   → 화면이 아니라 { type, props } "화면 설명 객체"를 돌려줌. React가 이걸 보고 진짜 DOM을 만듦
// JSX는 빌드할 때 이런 함수 호출로 바뀌어요(요즘은 jsx() 함수, 하는 일은 같음)
// 실무에서는 거의 안 써요. 화면은 JSX로 쓰고, 여기서는 "JSX = 함수 호출 = 객체" 확인용
const byJsx = <h2 className="title">오늘 복용</h2>;
const byCall = createElement('h2', { className: 'title' }, '오늘 복용');
console.log('1. JSX 결과:', byJsx);
console.log('1. type·props 같나?', byJsx.type === byCall.type, JSON.stringify(byJsx.props) === JSON.stringify(byCall.props));

// 2. 식이니까 변수에 담고, 조건에 따라 고르고, 배열에 넣을 수 있어요
const isMorning = new Date().getHours() < 12;
const greeting = isMorning ? <p>좋은 아침이에요</p> : <p>오늘 하루 수고했어요</p>;

// 3. 소문자로 시작하면 HTML 태그, 대문자로 시작하면 컴포넌트
function Pill() {
  return <span>💊</span>;
}
const asComponent = <Pill />; // type: Pill 함수
const asTag = createElement('pill'); // type: 'pill' 문자열 → 브라우저가 모르는 <pill> 태그
console.log('3. type 비교:', typeof asComponent.type, typeof asTag.type);

export function DeeperLab() {
  return (
    <section>
      {byJsx}
      {byCall}
      {greeting}
      {asComponent}
      {asTag}
    </section>
  );
}
```
`App.tsx`에서 `JsxLab` 대신 `DeeperLab`을 import 해서 보여 주고, 브라우저 콘솔(F12 → Console)을 봐요.
```
1. JSX 결과: {$$typeof: Symbol(react.transitional.element), type: 'h2', key: null, props: {…}, …}
1. type·props 같나? true true
3. type 비교: function string
⛔ The tag <pill> is unrecognized in this browser. If you meant to render a React component, start its name with an uppercase letter.
```
| 번호 | 알 수 있는 것 |
|---|---|
| 1 | JSX는 `createElement`(지금은 `jsx`)를 부르는 **문법 설탕**이에요. 결과는 type·props를 가진 객체 |
| 2 | JSX는 값이라 `if` 대신 삼항으로 골라 변수에 담을 수 있어요 |
| 3 | 첫 글자가 대문자면 함수(컴포넌트), 소문자면 태그 이름 문자열. 컴포넌트 이름을 소문자로 쓰면 React가 위 경고를 내요 |

**개발자 도구로 변환 결과 보기**: F12 → Sources(소스) 탭 → `localhost:5173/src/lab/01-jsx.tsx`를 열면, 원리 2에서 본 `_jsxDEV("h1", ...)` 코드를 직접 볼 수 있어요. Network 탭에서 새로고침하면 파일이 **하나씩** 요청되는 것도 보여요(원리 4의 개발 서버 방식).

**빌드 결과 보기**:
```bash
npm run build     # dist/ 생성
npm run preview   # dist/를 http://localhost:4173 으로 띄움
```
`dist/assets/index-xxxx.js` 하나로 묶인 걸 볼 수 있어요(파일 이름의 xxxx는 내용이 바뀌면 바뀌는 해시값이라, 브라우저 캐시를 안전하게 쓸 수 있어요).

## 직접 해보기
과제마다 **상황 → 만들 것 → 순서 → 힌트 → 확인** 순서예요. 시작 코드의 `TODO`만 채우면 돼요. 정답은 맨 아래 **정답 보기**를 눌러야 보여요. 먼저 직접 해 보고 비교하세요.

**시작 코드** `src/lab/tasks/01-task.tsx` (`App.tsx`에서 `JsxLab` 대신 `Task01`을 보여 주세요)
```tsx
// 모듈 ① 직접 해보기

// ── 과제 1: 메모가 있을 때만 "메모: ..." 한 줄 ──
function MemoLine({ memo }: { memo?: string }) {
  // TODO: memo가 있으면 <p>메모: {memo}</p>, 없거나 빈 문자열이면 아무것도 안 그리기
  return <p>(여기를 바꾸세요) {memo}</p>;
}

// ── 과제 2: 한 번에 먹는 개수 (많으면 빨간 경고) ──
const MANY_QTY = 3; // 한 번에 이만큼 이상이면 "많이 먹는 것"

function DoseAmount({ doseQty }: { doseQty: number }) {
  const text = `${doseQty}정`; // TODO: 0.5면 '반 정'
  const isMany = false; // TODO: doseQty와 MANY_QTY로 계산
  const warningStyle = {}; // TODO: 빨간 글씨, 굵게 (style 객체)
  console.log(isMany, warningStyle, MANY_QTY); // 다 만들면 이 줄은 지워요
  return <p>{text}</p>; // TODO: isMany면 warningStyle을 적용하고 뒤에 ' ⚠ 확인 필요'
}

export function Task01() {
  return (
    <section>
      <h2>과제 1</h2>
      <MemoLine memo="두통 있을 때" />
      <MemoLine />
      <MemoLine memo="" />
      <h2>과제 2</h2>
      <DoseAmount doseQty={1} />
      <DoseAmount doseQty={0.5} />
      <DoseAmount doseQty={3} />
    </section>
  );
}
```

### 과제 1. 메모가 있을 때만 보이기 (10분)
**상황**: 메모가 없는 약은 메모 줄이 아예 안 보여야 해요.

| `memo` | 화면 |
|---|---|
| `'두통 있을 때'` | `메모: 두통 있을 때` |
| 없음 / `''` | (안 보임) |

**순서**: `MemoLine`의 `return`을 JSX 식 하나로 바꿔요.

**힌트**
- `왼쪽 && 오른쪽`은 왼쪽이 거짓이면 왼쪽 값을 돌려줘요. 원리 3의 `{count === total && <strong>…</strong>}` 모양.
- `''`(빈 문자열)은 화면에 아무것도 안 그려요.

<details><summary>정답 보기</summary>

```tsx
function MemoLine({ memo }: { memo?: string }) {
  return memo && <p>메모: {memo}</p>;
}
```
`memo`가 `undefined`나 `''`면 그 값이 그대로 나와서 아무것도 안 보여요.
</details>

**확인**: 과제 1 아래에 `메모: 두통 있을 때` 한 줄만 보이면 성공.

### 과제 2. 한 번에 먹는 개수 (15분)
**상황**: 한 번에 먹는 개수(`doseQty`, 정)를 보여 줘요. 0.5는 `반 정`으로, 3정 이상이면 빨간 경고를 붙여요.

| `doseQty` | 화면 |
|---|---|
| 1 | `1정` |
| 0.5 | `반 정` |
| 3 | **3정 ⚠ 확인 필요** (빨간 굵은 글씨) |

**순서**
1. `text`: 0.5면 `'반 정'`
2. `isMany` 계산 (`MANY_QTY` 이상)
3. `warningStyle`에 빨간색·굵게
4. `isMany`일 때만 style과 ` ⚠ 확인 필요`
5. `console.log` 줄 지우기

**힌트**
- CSS `font-weight` → JS 객체에선 `fontWeight` (camelCase).
- `style={조건 ? 객체 : undefined}`: `undefined`면 style 속성이 아예 안 붙어요.
- 뒤에 붙는 글자는 과제 1의 `&&`.

<details><summary>정답 보기</summary>

```tsx
function DoseAmount({ doseQty }: { doseQty: number }) {
  const text = doseQty === 0.5 ? '반 정' : `${doseQty}정`;
  const isMany = doseQty >= MANY_QTY;
  const warningStyle = { color: 'red', fontWeight: 'bold' };
  return (
    <p style={isMany ? warningStyle : undefined}>
      {text}
      {isMany && ' ⚠ 확인 필요'}
    </p>
  );
}
```
</details>

**확인**: `1정`, `반 정`이 보통 글씨, `3정 ⚠ 확인 필요`만 빨간 굵은 글씨면 성공.

### 생각해 보기 (선택)
JSX `{ }` 안에 `if`문을 넣으면 왜 에러가 날까요? 원리 2 "JSX는 함수 호출로 바뀐다"를 떠올려 보세요.

<details><summary>정답 보기</summary>

`<p>{if (a) {…}}</p>`는 `jsx('p', { children: if (a) {…} })`가 되는데, 함수 인자 자리에는 **값이 나오는 식**만 올 수 있어요. `if`는 값을 만들지 않는 **문**이라 들어갈 수 없어요. 그래서 삼항·`&&`를 써요.
</details>

## 자주 막히는 곳
- **`Operation cancelled`가 뜨고 아무것도 안 생김**: `frontend/`가 비어 있지 않아서예요(`.gitkeep`). 지우고 다시 실행하거나, 대화형으로 뜨는 질문에서 "Ignore files and continue"를 골라요.
- **`Cannot find module '@shared'`**: `tsconfig.app.json`의 `paths`만 하고 `vite.config.ts`의 `tsconfigPaths: true`를 빼먹었거나(브라우저 에러), 그 반대예요(VS Code 빨간 줄). 둘 다 필요해요. 설정을 바꾼 뒤엔 개발 서버를 껐다 켜요(Ctrl+C → `npm run dev`).
- **VS Code에서 린트 경고가 안 보임**: 이 템플릿은 ESLint가 아니라 **Oxlint**를 써요. 1단계에서 깐 ESLint 확장은 여기서 아무것도 안 보여 줘요. 확장 탭에서 **Oxc**(`oxc.oxc-vscode`)를 설치하면 같은 경고가 편집기에 나와요. 터미널 `npm run lint`는 확장 없이도 돼요.
- **`npm run dev`를 `frontend/`가 아닌 루트에서 실행** → `Missing script: "dev"`. `cd frontend` 먼저.
- **화면이 하얗고 아무것도 없음**: 브라우저 콘솔(F12)에 빨간 에러가 있어요. 대부분 import 경로 오타예요.
- **`<input>`을 안 닫음** → `JSX element 'input' has no corresponding closing tag`. `<input />`.

## 체크포인트
- [ ] `npm run dev`로 연습장 화면이 뜨고, 저장하면 새로고침 없이 바뀐다
- [ ] `@shared`에서 `Medication`, `MAX_NAME_LENGTH`를 import 해서 쓸 수 있다
- [ ] 원리 1의 "브라우저가 React 앱을 띄우는 순서"를 보지 않고 말로 설명할 수 있다
- [ ] JSX가 무엇으로 바뀌는지(함수 호출 → 객체) 설명할 수 있다
- [ ] `npx tsc -b`, `npm run lint` 통과
- [ ] 커밋: `feat(frontend): Vite React 프로젝트 생성, @shared 연결`

## 링크 (2026-12-21 확인)
- React 공식(한국어): https://ko.react.dev/learn
- 처음부터 React 앱 만들기(Vite 포함): https://react.dev/learn/build-a-react-app-from-scratch
- JSX로 마크업 작성하기: https://ko.react.dev/learn/writing-markup-with-jsx
- 중괄호가 있는 JSX 안에서 JavaScript 사용하기: https://ko.react.dev/learn/javascript-in-jsx-with-curly-braces
- Vite 시작하기: https://vite.dev/guide/
- Vite 8 발표(Rolldown 번들러): https://vite.dev/blog/announcing-vite8
- React 19.3 릴리스 노트: https://react.dev/blog/2026/09/09/react-19-3
- Oxc VS Code 확장 안내: https://oxc.rs/docs/guide/usage/linter/editors.html
- 🎥 무료 강의(한국어): 생활코딩 React 입문수업 2022 개정판 https://opentutorials.org/module/5950/31262 (설치는 옛 방식인 Create React App이라 **설치 편은 건너뛰고** 컴포넌트·props·state·이벤트 편만 보세요. CRA는 2025-02 공식 중단)

## 학습 기록 틀
- **저장 파일**: `docs/study-log/4-react.md` (첫 모듈이니 파일을 새로 만들고 맨 위에 `# 4단계 React 학습 기록`)
- **파일 안 제목**: `### ① Vite로 시작하기와 JSX`
- 커밋 메시지 예: `docs: 4단계 ① 학습 기록`
```markdown
### ① Vite로 시작하기와 JSX
- 브라우저가 React 앱을 띄우는 순서 (내 말로):
- JSX는 무엇으로 바뀌나:
- JSP/jQuery와 다른 점 하나:
- 막혔던 점과 해결:
```
