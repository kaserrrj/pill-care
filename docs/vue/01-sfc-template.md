# 모듈 ① .vue 파일과 템플릿 문법

## 목표
- `.vue` 파일의 세 칸(script, template, style)이 각각 무슨 일을 하는지 안다
- `v-if`, `v-for`, `:속성`, `@이벤트`, `v-model`이 섞인 화면을 읽을 수 있다
- 템플릿이 브라우저에 가기 전에 무엇으로 바뀌는지 설명할 수 있다

## 건너뛰기 체크
1. `:disabled="a"`와 `disabled="a"`는 무엇이 다를까?
2. `v-if`와 `v-show`는 무엇이 다를까?
3. `v-for`에 `:key`를 왜 붙일까?

## 원리 1: 화면 하나가 파일 하나
Vue는 화면 조각(컴포넌트)을 `.vue` 파일 하나에 담아요. 이걸 **SFC**(Single File Component)라고 해요.

| 칸 | 하는 일 | JSP로 치면 |
|---|---|---|
| `<script setup>` | 화면이 쓰는 값과 함수 | 페이지 아래쪽 JS |
| `<template>` | 화면 모양 | HTML과 `<c:if>`, `<c:forEach>` |
| `<style scoped>` | 이 파일에만 적용되는 CSS | 페이지별 CSS |

브라우저는 `.vue`를 몰라요. Vite가 JS와 CSS로 바꿔서 보내 줘요.

```mermaid
flowchart LR
  F["Lab01.vue"] --> C["Vite + Vue 컴파일러"]
  C --> S["script → setup 함수"]
  C --> T["template → 렌더 함수"]
  C --> Y["style → CSS"]
  S --> A["createApp(App)<br/>.mount('#app')"]
  T --> A
  A --> D["#app 안에 화면이 생김"]
```

시작 순서는 React와 같아요. `index.html`의 빈 `<div id="app">`을 `main.js`가 찾아서 `App.vue`를 붙여요. 처음 보는 프로젝트도 **`main.js` → `App.vue` → 그 안에서 import한 파일** 순서로 따라가면 돼요.

## 원리 2: 템플릿은 함수로 바뀐다
템플릿은 HTML처럼 보이지만 실제로는 **화면 설명을 만드는 함수**(렌더 함수)가 돼요. 아래는 이번 연습 파일이 바뀐 결과를 줄여서 옮긴 거예요.

```html
<h1>{{ pageTitle }}</h1>
<button v-if="ticket.status !== '완료'" @click="finish(ticket)">완료 처리</button>
```
```js
_createElementVNode("h1", null, _toDisplayString(pageTitle))

ticket.status !== '완료'
  ? _createElementBlock("button", { onClick: $event => finish(ticket) }, "완료 처리")
  : _createCommentVNode("v-if", true)   // 빈 주석만 남김
```

여기서 세 가지를 알 수 있어요.
- `v-if`는 결국 **삼항 연산자**예요. React에서 `조건 ? <A/> : null`로 쓰던 것과 같아요.
- 조건이 거짓이면 버튼이 숨겨지는 게 아니라 **아예 만들어지지 않아요.**
- `"..."` 안은 JS **식**이에요. 값이 나오는 것만 쓸 수 있어서 `if`문이나 `const` 선언은 못 넣어요.

## 원리 3: script는 한 번, 템플릿은 여러 번
React는 state가 바뀌면 컴포넌트 함수 **전체**가 다시 실행돼요. Vue의 `<script setup>`은 화면이 만들어질 때 **한 번만** 실행되고, 값이 바뀌면 **템플릿 쪽만** 다시 계산해요.

```mermaid
flowchart LR
  A["script setup<br/>한 번 실행"] --> B["렌더 함수 실행"]
  B --> C["이전 결과와 비교"]
  C --> D["바뀐 DOM만 고침"]
  D -. "ref 값이 바뀌면" .-> B
```

그래서 "바뀌면 화면도 바뀌어야 하는 값"은 Vue가 알아챌 수 있게 `ref()`로 감싸요. 이번 모듈에서는 이것만 기억하면 돼요.

- script에서는 `keyword.value`
- template에서는 `keyword` (`.value`를 Vue가 대신 붙여 줘요)

어떻게 알아채는지는 모듈 ②에서 다뤄요.

## 원리 4: key는 줄마다 붙이는 이름표
목록이 바뀌면 Vue는 이전 줄과 새 줄을 짝지어서 바뀐 곳만 고쳐요. 이때 `:key`가 같은 줄끼리 짝이 돼요.

순번(index)을 key로 쓰면 맨 앞에 한 줄을 추가했을 때 모든 줄의 번호가 밀려서, 입력하던 글자가 **다른 줄에 붙어요.** 그래서 DB의 PK처럼 변하지 않는 id를 써요. 맨 아래 "더 깊이"에서 직접 볼 수 있어요.

## 해설: 템플릿 문법 표
기존 코드를 읽을 때 옆에 두고 보세요.

| 문법 | 뜻 | 예 |
|---|---|---|
| `{{ 식 }}` | 글자로 보여 주기 | `{{ ticket.title }}` |
| `:속성="식"` | 속성에 JS 값 넣기. `v-bind:속성`의 줄임 | `:disabled="keyword === ''"` |
| `@이벤트="..."` | 이벤트 연결. `v-on:이벤트`의 줄임 | `@click="finish(ticket)"` |
| `v-model="값"` | 입력창과 값을 양쪽으로 연결 | `<input v-model="keyword" />` |
| `v-if` / `v-else-if` / `v-else` | 조건에 맞는 것만 만들기. 바로 붙어 있어야 짝이 됨 | `<p v-if="...">` |
| `v-show="식"` | 만들어 두고 `display`만 바꾸기 | `<p v-show="open">` |
| `v-for="a in 목록"` | 반복 | `<li v-for="t in tickets" :key="t.id">` |
| `:class="{ 이름: 조건 }"` | 조건이 참일 때만 class 붙이기 | `:class="{ done: isDone }"` |
| `<template v-if>` | 태그를 남기지 않고 여러 줄 묶기. React의 `<>...</>` | `<template v-for="...">` |
| `v-html="문자열"` | HTML로 넣기. **사용자 입력에는 금지**(XSS) | 공지 본문 등 |

**자주 보는 수식어** (점 뒤에 붙는 것)

| 수식어 | 뜻 |
|---|---|
| `@submit.prevent` | `event.preventDefault()`. 폼 제출 새로고침 막기 |
| `@click.stop` | `event.stopPropagation()`. 부모로 클릭이 안 번지게 |
| `@keyup.enter` | Enter 키일 때만 |
| `v-model.trim` / `.number` | 앞뒤 공백 제거 / 숫자로 바꾸기 |

**`v-if`와 `v-show` 고르기**: 자주 껐다 켜면 `v-show`, 거의 안 바뀌거나 처음부터 필요 없으면 `v-if`예요.

**`v-for`와 `v-if`를 한 태그에 같이 쓰지 않기**: Vue 3은 `v-if`를 먼저 봐서 반복 변수를 못 찾아요. Vue 2는 순서가 반대라, 버전을 올린 프로젝트에서 문제가 되는 곳이에요. 안쪽 태그로 `v-if`를 옮기거나 목록을 미리 걸러요.

## 따라치기

### 1. 프로젝트 만들기
```bash
cd /c/dev/pill-care/playground
npm create vue@latest vue-app -- --bare --prettier
cd vue-app
npm install
npm run dev
```
- `Ok to proceed? (y)`가 나오면 `y`를 눌러요. create-vue를 처음 받을 때만 물어요.
- `--bare`: 예시 화면 없이 뼈대만. `--prettier`: 코드 정렬 도구만 추가.
- `--ts`를 안 붙였으니 JavaScript 프로젝트예요.
- `http://localhost:5173/`에서 `You did it!`이 보이면 성공이에요.
- VS Code 확장 **Vue - Official**(`Vue.volar`)을 설치하면 `.vue` 파일 색과 자동완성이 나와요.

### 2. 연습 화면 `src/lab/Lab01.vue`
```html
<script setup>
// ① script: 이 화면이 쓰는 값과 함수. 화면이 만들어질 때 한 번 실행돼요
import { ref } from 'vue'

// ref(처음 값): "바뀌면 화면도 바뀌어야 하는 값". script에서는 .value로 읽고 써요 (자세한 건 모듈 ②)
const keyword = ref('')
const showDone = ref(true)
const tickets = ref([
  { id: 101, title: '로그인이 안 돼요', requester: '영업팀', status: '접수', urgent: true },
  {
    id: 102,
    title: '엑셀 다운로드 컬럼 추가',
    requester: '회계팀',
    status: '처리중',
    urgent: false,
  },
  { id: 103, title: '비밀번호 초기화', requester: '인사팀', status: '완료', urgent: false },
])

const pageTitle = '요청 접수 목록' // 바뀌지 않는 값은 그냥 상수로

function finish(ticket) {
  ticket.status = '완료' // 배열 안 객체를 고쳐도 화면이 따라 바뀌어요
}

function search() {
  console.log('검색어:', keyword.value) // script 안이라 .value가 필요해요
}
</script>

<template>
  <!-- ② template: 화면 모양. ref도 여기서는 .value 없이 써요 -->
  <h1>{{ pageTitle }}</h1>

  <!-- @submit.prevent: 제출할 때 새로고침을 막고 search 실행 -->
  <form @submit.prevent="search">
    <!-- v-model: 입력창과 keyword를 양쪽으로 연결 -->
    <input v-model="keyword" placeholder="검색어" />
    <!-- :disabled : 따옴표 안이 글자가 아니라 JS 식 -->
    <button :disabled="keyword === ''">검색</button>
  </form>
  <p>입력 중: {{ keyword || '(없음)' }}</p>

  <label><input v-model="showDone" type="checkbox" /> 안내 보기</label>
  <!-- v-show: 요소는 두고 display만 바꿈 -->
  <p v-show="showDone">완료된 요청은 회색으로 보여요.</p>

  <!-- v-if / v-else: 조건에 맞는 쪽만 화면에 만듦 -->
  <p v-if="tickets.length === 0">접수된 요청이 없어요.</p>
  <ul v-else>
    <!-- v-for: 하나씩 반복. :key에는 겹치지 않는 id -->
    <li v-for="ticket in tickets" :key="ticket.id" :class="{ done: ticket.status === '완료' }">
      <strong v-if="ticket.urgent">[긴급]</strong>
      {{ ticket.title }} ({{ ticket.requester }}) - {{ ticket.status }}
      <button v-if="ticket.status !== '완료'" @click="finish(ticket)">완료 처리</button>
    </li>
  </ul>
</template>

<!-- ③ style: scoped를 붙이면 이 파일의 화면에만 적용 -->
<style scoped>
.done {
  color: gray;
}
</style>
```

### 3. 화면에 연결 `src/App.vue`
전부 지우고 이렇게 바꿔요. import한 컴포넌트는 등록 없이 태그로 바로 써요.
```html
<script setup>
import Lab01 from './lab/Lab01.vue'
</script>

<template>
  <Lab01 />
</template>
```

### 4. 눌러 보면서 확인
| 해 볼 것 | 보여야 하는 것 |
|---|---|
| 입력창이 비어 있을 때 | 검색 버튼이 안 눌림 |
| `excel` 입력 | `입력 중: excel`이 같이 바뀜 |
| 검색 누르기 | 콘솔(F12)에 `검색어: excel`, 새로고침 안 됨 |
| 안내 보기 끄기 | 문장이 사라짐. 개발자 도구 Elements에는 `display: none`으로 남아 있음 (`v-show`) |
| 첫 줄 완료 처리 | 회색 글씨가 되고 버튼이 없어짐. Elements에 `<!--v-if-->`만 남음 (`v-if`) |

## 직접 해보기 (20분)
공지 목록 화면 하나를 세 번에 나눠 완성해요. `src/lab/tasks/Task01.vue`를 만들고, `App.vue`에서 `./lab/tasks/Task01.vue`를 import해 보여 주세요.

```html
<script setup>
import { ref } from 'vue'

const notices = ref([
  { id: 1, title: '서버 점검 안내', views: 120, isNew: true },
  { id: 2, title: '연말 휴무 안내', views: 45, isNew: false },
])

// 과제 2에서 사용: 누른 공지의 조회수를 1 올려요
function read(notice) {
  // TODO
}
</script>

<template>
  <h2>공지 목록</h2>
  <!-- TODO 과제 1: notices를 반복해서 보여 주기, 새 글이면 [새 글] 붙이기 -->
  <!-- TODO 과제 2: 제목 옆에 "읽기" 버튼 -->
  <!-- TODO 과제 3: 공지가 없으면 "공지가 없어요" -->
</template>
```

**완성 화면**
```
공지 목록
• [새 글] 서버 점검 안내 (조회 120) [읽기]
• 연말 휴무 안내 (조회 45) [읽기]
```

### 과제 1. 목록 보여 주기
`notices`를 한 줄씩 보여 주고, `isNew`가 참인 줄에만 `[새 글]`을 붙여요.

**힌트**: 반복은 `<li>`에 `v-for`와 `:key`, `[새 글]`은 그 안쪽 태그에 `v-if`.

### 과제 2. 읽기 버튼
"읽기"를 누르면 그 줄의 조회수가 1 올라가요.

**힌트**: `@click`에서 `read`에 반복 변수를 넘겨요. `read`가 받는 건 배열 안의 객체라 `.value`가 필요 없어요.

### 과제 3. 비었을 때
공지가 없으면 목록 대신 `공지가 없어요`를 보여 줘요.

**힌트**: `<ul>` 바로 앞에 `<p v-if="...">`, `<ul>`에는 `v-else`.

**확인**: 읽기를 누르면 120이 121이 돼요. `ref([...])`를 `ref([])`로 바꾸면 `공지가 없어요`만 보여요(확인 후 되돌리기).

<details><summary>정답 보기 (과제 1~3)</summary>

```js
function read(notice) {
  notice.views++
}
```
```html
<template>
  <h2>공지 목록</h2>
  <p v-if="notices.length === 0">공지가 없어요</p>
  <ul v-else>
    <li v-for="notice in notices" :key="notice.id">
      <strong v-if="notice.isNew">[새 글]</strong>
      {{ notice.title }} (조회 {{ notice.views }})
      <button @click="read(notice)">읽기</button>
    </li>
  </ul>
</template>
```
</details>

## 자주 막히는 곳
- **한글을 치면 마지막 글자가 늦게 반영됨**: `v-model`은 한글처럼 조합하는 글자가 완성된 뒤에 값을 바꿔요. 고장이 아니에요. 치는 즉시 필요하면 `:value="keyword" @input="keyword = $event.target.value"`로 써요.
- **script에서 값을 바꿨는데 화면이 그대로**: `.value`를 빠뜨렸는지 보세요. `const`로 만든 ref에 `keyword = '...'`라고 쓰면 에러가 나요.
- **화면에 `ticket.title`이라는 글자가 그대로 나옴**: `{{ }}`가 없거나, 속성 앞에 `:`이 없는 거예요.
- **`v-else`에서 에러**: `v-if` 태그와 `v-else` 태그 사이에 다른 태그가 끼어 있어요.
- **`Missing script: "dev"`**: `playground/vue-app` 폴더가 아니에요.

## 더 깊이 (선택, 10분): key를 잘못 쓰면
`src/lab/Lab01Deeper.vue`를 만들어 `App.vue`에 연결해요.
```html
<script setup>
import { ref } from 'vue'

const items = ref([
  { id: 1, name: '첫째' },
  { id: 2, name: '둘째' },
])

function addFirst() {
  const id = items.value.length + 1
  items.value.unshift({ id, name: `새 항목 ${id}` }) // 맨 앞에 추가
}
</script>

<template>
  <button @click="addFirst">맨 앞에 추가</button>
  <h3>key = index</h3>
  <p v-for="(item, index) in items" :key="index">{{ item.name }} <input /></p>
  <h3>key = id</h3>
  <p v-for="item in items" :key="item.id">{{ item.name }} <input /></p>
</template>
```
두 목록의 **첫째** 옆 입력창에 각각 `A`를 쓰고 "맨 앞에 추가"를 눌러요.

| 목록 | `A`가 있는 줄 |
|---|---|
| key = index | 새 항목 3 (엉뚱한 줄로 옮겨 감) |
| key = id | 첫째 (그대로) |

index를 쓰면 Vue는 "0번 줄은 그대로, 이름만 바뀌었네"라고 판단해서 입력창을 재사용해요.

## 체크포인트
- [ ] 건너뛰기 체크 3개에 답할 수 있다
- [ ] `v-if`와 `v-show`의 차이를 개발자 도구에서 직접 봤다
- [ ] 처음 보는 `.vue` 파일에서 버튼을 누르면 어떤 함수가 실행되는지 찾을 수 있다
- [ ] 과제 1~3 완료
- [ ] 커밋: `feat(playground): Vue 연습 프로젝트, 템플릿 문법`

## 버전과 링크 (2026-12-28 확인)
Vue 3.5, create-vue 3.20261210.1, Vite 8.4. 연습 화면, 과제 정답, 더 깊이 실습은 모두 Chromium에서 눌러 보며 확인했어요.

- 템플릿 문법(한국어): https://ko.vuejs.org/guide/essentials/template-syntax.html
- 리스트 렌더링(한국어): https://ko.vuejs.org/guide/essentials/list.html
- 폼 입력과 한글 조합(한국어): https://ko.vuejs.org/guide/essentials/forms.html
- 싱글 파일 컴포넌트(한국어): https://ko.vuejs.org/guide/scaling-up/sfc.html

## 학습 기록 틀
- **저장 파일**: `docs/study-log/vue.md` (새로 만들고 맨 위에 `# Vue 3 학습 기록`)
- 커밋 메시지 예: `docs: Vue ① 학습 기록`
```markdown
### ① .vue 파일과 템플릿 문법
- .vue 파일의 세 칸이 하는 일:
- v-if와 v-show의 차이 (내 말로):
- React(JSX)와 다르다고 느낀 점 하나:
- 막혔던 점과 해결:
```
