# 모듈 ⑤ Vue Router와 Pinia

## 목표
- 주소를 보고 어느 화면 파일인지 찾아갈 수 있다
- 여러 화면이 같이 쓰는 값이 어디에 있고 누가 바꾸는지 찾을 수 있다
- Vuex로 된 예전 코드를 Pinia와 짝지어 읽을 수 있다

## 건너뛰기 체크
1. `/tickets/101`에서 `101`을 화면에서 꺼내는 방법은?
2. 메뉴로는 잘 가는데 새로고침하면 404가 나오는 이유는?
3. `const { tickets } = useTicketStore()`는 무엇이 문제일까?

## 원리 1: 주소가 바뀌어도 서버에 가지 않는다
메뉴를 누르면 라우터가 **주소창 글자만 바꾸고** 그 주소에 맞는 컴포넌트를 `<RouterView />` 자리에 끼워요. HTML을 새로 받지 않아요.

```mermaid
flowchart LR
  L["RouterLink 클릭<br/>/tickets/101"] --> R["라우터가 routes에서<br/>맞는 줄 찾기"]
  R --> G["가드 beforeEach<br/>로그인했나? 권한은?"]
  G --> V["RouterView 자리에<br/>TicketDetailView"]
```

**새로고침은 달라요.** 이때는 브라우저가 진짜로 서버에 `/tickets/101`을 달라고 해요. 서버에 그런 파일은 없으니, 서버가 "모르는 주소면 `index.html`을 주기"로 설정돼 있어야 해요. 빠져 있으면 404가 나요. 개발 서버는 이걸 알아서 해 줘서, **배포한 뒤에야** 드러나는 문제예요.

| 방식 | 주소 모양 | 서버 설정 |
|---|---|---|
| `createWebHistory()` | `/tickets/101` | 필요 |
| `createWebHashHistory()` | `/#/tickets/101` | 필요 없음 |

## 원리 2: 같은 화면끼리 이동하면 컴포넌트를 다시 쓴다
`/tickets/101`에서 `/tickets/102`로 가면 컴포넌트가 같아요. Vue는 새로 만들지 않고 **번호만 바꿔서 그대로 써요.** 그래서 `onMounted`가 다시 실행되지 않아요.

"다음 글을 눌렀는데 주소만 바뀌고 내용은 그대로"인 버그가 여기서 나와요. 번호로 조회하는 화면은 `onMounted` 대신 `watch(() => props.id, 조회, { immediate: true })`로 써요. 모듈 ⑥에서 직접 써 봐요.

## 원리 3: 스토어는 화면 밖에 있는 하나뿐인 값
컴포넌트 안의 `ref`는 화면이 사라지면 같이 사라져요. 목록과 상세가 같은 데이터를 보려면 화면 **밖**에 둬야 해요. 이걸 스토어라고 하고, Vue의 공식 도구가 **Pinia**예요.

```mermaid
flowchart TB
  S["ticket 스토어<br/>tickets, waitingCount, finish()"]
  A["App.vue 메뉴<br/>접수 1건"] --- S
  B["목록 화면"] --- S
  C["상세 화면"] --- S
```
- `useTicketStore()`를 여러 화면에서 불러도 **같은 하나**가 와요.
- 브라우저 메모리에 있는 값이라 **새로고침하면 처음으로** 돌아가요. 로그인 정보처럼 남아야 하면 `localStorage`에 따로 저장하거나 서버에서 다시 받아요.
- 모든 값을 스토어에 넣지는 않아요. 한 화면만 쓰는 검색어 같은 건 그 화면의 `ref`로 충분해요.

## 원리 4: 스토어를 구조 분해하면 연결이 끊긴다
스토어는 `reactive` 객체와 비슷해서 모듈 ②의 함정이 그대로 있어요.

```js
const store = useTicketStore()
const { tickets, waitingCount } = store              // ❌ 연결이 끊김
const { tickets, waitingCount } = storeToRefs(store) // ✅ 값은 storeToRefs로
const { finish } = store                             // ✅ 함수는 바로 꺼내도 됨
```

## 해설

### 라우터 문법 표
| 코드 | 뜻 |
|---|---|
| `{ path: '/tickets/:id', component: ... }` | `:id` 자리에 아무 값이나 |
| `component: () => import('@/views/X.vue')` | 그 화면에 갈 때 파일을 받음(지연 로딩) |
| `props: true` | `:id`를 컴포넌트의 props로 넘김 |
| `route.params.id` | 주소 속 값. **항상 문자열** |
| `route.query.status` | `?status=접수` 부분 |
| `router.push('/tickets')` | 코드로 이동. `replace`는 뒤로 가기 기록을 안 남김 |
| `meta: { requiresAuth: true }` | 화면에 붙이는 메모. 가드에서 읽음 |
| `children: [...]` | 화면 안의 화면. 부모 화면에도 `<RouterView />`가 있음 |

`useRoute()`는 **지금 주소 정보**, `useRouter()`는 **이동하는 도구**예요. 이름이 한 글자 차이라 자주 헷갈려요.

### 가드: 화면에 들어가기 전 검사
```js
router.beforeEach((to) => {
  if (to.meta.requiresAuth && !isLoggedIn()) return '/login' // 다른 곳으로 보내기
  // 아무것도 return 하지 않으면 통과, false면 취소
})
```
예전 코드는 `(to, from, next) => { next() }`로 돼 있어요. `next()`가 "통과", `next('/login')`이 "보내기"예요. Vue Router 5.0.3부터는 이 방식을 쓰면 경고가 나와요. "로그인했는데 자꾸 로그인 화면으로 간다" 같은 문제는 가드부터 봐요.

### Vuex를 만났을 때
| Vuex | Pinia | 뜻 |
|---|---|---|
| `state` | `ref` 또는 `state` | 값 |
| `getters` | `computed` 또는 `getters` | 계산한 값 |
| `mutations` + `commit('이름')` | 없음. 바로 바꿈 | 값을 바꾸는 유일한 통로 |
| `actions` + `dispatch('이름')` | 함수 또는 `actions` | 서버 요청 등 |
| `modules` + `'ticket/load'` | 스토어를 여러 개 만듦 | 나누기 |

`this.$store.dispatch('ticket/load')`를 보면 `store` 폴더에서 `ticket` 모듈의 `actions`에 있는 `load`를 찾아요. `mapState`, `mapActions`는 이걸 `this.이름`으로 쓰게 해 주는 도우미예요.

## 따라치기
파일이 서로를 import해서, 9번까지 다 만들기 전에는 브라우저에 `Failed to resolve import`가 떠요. 정상이니 끝까지 만들고 확인하세요.

### 1. 설치
```bash
cd /c/dev/pill-care/playground/vue-app
npm install vue-router pinia
```

### 2. 스토어 `src/stores/ticket.js`
```js
import { computed, ref } from 'vue'
import { defineStore } from 'pinia'

// 'ticket'은 스토어 이름표. 개발자 도구에서도 이 이름으로 보여요
export const useTicketStore = defineStore('ticket', () => {
  // 값
  const tickets = ref([
    { id: 101, title: '로그인이 안 돼요', requester: '영업팀', status: '접수' },
    { id: 102, title: '엑셀 다운로드 컬럼 추가', requester: '회계팀', status: '처리중' },
    { id: 103, title: '비밀번호 초기화', requester: '인사팀', status: '완료' },
  ])

  // 계산한 값
  const waitingCount = computed(() => tickets.value.filter((t) => t.status === '접수').length)

  // 바꾸는 함수
  function finish(id) {
    const ticket = tickets.value.find((t) => t.id === id)
    ticket.status = '완료'
  }

  // return에 적은 것만 밖에서 쓸 수 있어요
  return { tickets, waitingCount, finish }
})
```

### 3. 주소표 `src/router/index.js`
```js
import { createRouter, createWebHistory } from 'vue-router'
import TicketListView from '@/views/TicketListView.vue'

export const router = createRouter({
  history: createWebHistory(),
  routes: [
    { path: '/', redirect: '/tickets' },
    { path: '/tickets', component: TicketListView },
    // :id를 props로 넘기고, 이 화면에 갈 때 파일을 받아요
    {
      path: '/tickets/:id',
      component: () => import('@/views/TicketDetailView.vue'),
      props: true,
    },
    // 위에서 못 찾은 모든 주소
    { path: '/:pathMatch(.*)*', component: () => import('@/views/NotFoundView.vue') },
  ],
})

// 화면을 옮길 때마다 실행돼요. 로그인 검사 같은 걸 여기에 둬요
router.beforeEach((to, from) => {
  console.log(`이동: ${from.fullPath} → ${to.fullPath}`)
})
```

### 4. 앱에 붙이기 `src/main.js`
```js
import { createPinia } from 'pinia'
import { createApp } from 'vue'
import App from './App.vue'
import { router } from './router'

createApp(App).use(createPinia()).use(router).mount('#app')
```

### 5. 뼈대 `src/App.vue`
```html
<script setup>
import { RouterLink, RouterView } from 'vue-router'
</script>

<template>
  <nav>
    <RouterLink to="/tickets">요청 목록</RouterLink>
  </nav>
  <!-- 주소에 맞는 화면이 이 자리에 들어와요 -->
  <RouterView />
</template>
```

### 6. 한 줄에 상세 링크 추가 `src/components/TicketRow.vue`
```html
<script setup>
import { RouterLink } from 'vue-router'

const props = defineProps({
  ticket: { type: Object, required: true },
})
const emit = defineEmits(['finish'])

function onClick() {
  emit('finish', props.ticket.id)
}
</script>

<template>
  <li>
    <RouterLink :to="`/tickets/${ticket.id}`">{{ ticket.title }}</RouterLink>
    ({{ ticket.requester }}) - {{ ticket.status }}
    <button v-if="ticket.status !== '완료'" @click="onClick">완료 처리</button>
  </li>
</template>
```

### 7. 목록 화면 `src/views/TicketListView.vue`
```html
<script setup>
import { storeToRefs } from 'pinia'
import { computed, ref } from 'vue'
import SearchBox from '@/components/SearchBox.vue'
import TicketRow from '@/components/TicketRow.vue'
import { useTicketStore } from '@/stores/ticket'

const store = useTicketStore()
const { tickets } = storeToRefs(store) // 연결을 유지한 채 꺼내기

const keyword = ref('') // 이 화면만 쓰는 값이라 스토어에 넣지 않아요
const filtered = computed(() => tickets.value.filter((t) => t.title.includes(keyword.value)))
</script>

<template>
  <h1>요청 접수 목록</h1>
  <SearchBox v-model="keyword" />
  <ul>
    <TicketRow
      v-for="ticket in filtered"
      :key="ticket.id"
      :ticket="ticket"
      @finish="store.finish"
    />
  </ul>
</template>
```

### 8. 상세 화면 `src/views/TicketDetailView.vue`
```html
<script setup>
import { computed } from 'vue'
import { RouterLink, useRouter } from 'vue-router'
import { useTicketStore } from '@/stores/ticket'

const props = defineProps({
  id: { type: String, required: true }, // 주소에서 온 값은 항상 문자열
})
const store = useTicketStore()
const router = useRouter()

// 스토어의 id는 숫자라서 Number로 바꿔 비교해요
const ticket = computed(() => store.tickets.find((t) => t.id === Number(props.id)))
</script>

<template>
  <template v-if="ticket">
    <h1>{{ ticket.title }}</h1>
    <p>{{ ticket.requester }} / {{ ticket.status }}</p>
    <RouterLink :to="`/tickets/${ticket.id + 1}`">다음 요청</RouterLink>
  </template>
  <p v-else>{{ id }}번 요청이 없어요.</p>
  <p><button @click="router.push('/tickets')">목록으로</button></p>
</template>
```

### 9. 없는 주소 `src/views/NotFoundView.vue`
```html
<template>
  <h1>없는 화면이에요</h1>
</template>
```

### 10. 확인
| 해 볼 것 | 보여야 하는 것 |
|---|---|
| `http://localhost:5173/` 열기 | `/tickets`로 바뀌고 목록이 보임 |
| 첫 줄 완료 처리 → 제목 클릭 | 상세에도 `완료`. 같은 스토어라서 |
| 다음 요청을 계속 누르기 | 102, 103, 그다음 `104번 요청이 없어요.` |
| 새로고침 후 목록 보기 | 첫 줄이 다시 `접수`. 스토어는 메모리라서 |
| `/abc`로 가기 | `없는 화면이에요` |

## 직접 해보기 (30분)

### 과제 1. 메뉴에 대기 건수
메뉴를 `요청 목록 (접수 1)`처럼 바꿔요. 목록에서 완료 처리하면 숫자도 줄어야 해요.

**힌트**: `App.vue`에서 스토어를 불러요. `waitingCount`는 이미 있어요.

<details><summary>정답 보기</summary>

`src/App.vue`
```html
<script setup>
import { RouterLink, RouterView } from 'vue-router'
import { useTicketStore } from '@/stores/ticket'

const store = useTicketStore()
</script>

<template>
  <nav>
    <RouterLink to="/tickets">요청 목록 (접수 {{ store.waitingCount }})</RouterLink>
  </nav>
  <RouterView />
</template>
```
</details>

### 과제 2. 새로고침해도 남는 상태 필터
**상황**: 필터를 `ref`에 두면 새로고침하거나 주소를 복사해 보내면 사라져요. 주소에 넣으면 남아요.

| 주소 | 목록 |
|---|---|
| `/tickets` | 전체 3건 |
| `/tickets?status=접수` | 접수 1건 |

**순서** (`TicketListView.vue`)
1. `전체`, `접수`, `완료` 링크 세 개 놓기
2. `useRoute()`로 `route.query.status` 읽기
3. `filtered`에 상태 조건 추가. `status`가 없으면 전체

**힌트**
- 링크는 `:to="{ query: { status: '접수' } }"`. 전체는 `:to="{ query: {} }"`.
- `route`는 바뀌면 `computed`도 다시 계산돼요. 구조 분해는 하지 마세요.

**확인**: `접수`를 누르고 새로고침해도 1건 그대로면 성공.

<details><summary>정답 보기</summary>

script에 추가하고 `filtered`를 바꿔요.
```js
import { RouterLink, useRoute } from 'vue-router'

const route = useRoute()

const filtered = computed(() =>
  tickets.value.filter(
    (t) =>
      t.title.includes(keyword.value) && (!route.query.status || t.status === route.query.status),
  ),
)
```
template의 `<SearchBox>` 아래에 추가해요.
```html
<p>
  <RouterLink :to="{ query: {} }">전체</RouterLink> |
  <RouterLink :to="{ query: { status: '접수' } }">접수</RouterLink> |
  <RouterLink :to="{ query: { status: '완료' } }">완료</RouterLink>
</p>
```
</details>

## 자주 막히는 곳
- **화면이 텅 비고 에러도 없음**: `App.vue`에 `<RouterView />`가 없거나, `children`이 있는 부모 화면에 `<RouterView />`가 없어요.
- **`"getActivePinia()" was called but there was no active Pinia`**: `main.js`에서 `createPinia()`를 붙이기 전에 스토어를 불렀어요. 라우터 파일 맨 위에서 `useTicketStore()`를 부르는 경우가 많아요. 가드 함수 **안에서** 불러요.
- **상세 조회가 항상 "없음"**: `'101' === 101`은 거짓이에요. 주소에서 온 값은 문자열이에요.
- **`No match found for location with path`**: `routes`에 그 주소가 없어요.

## 더 깊이 (선택): Pinia의 다른 모양
Options API처럼 칸을 나눠 쓰는 방식도 있어요. 기존 코드에서 많이 보여요.
```js
export const useTicketStore = defineStore('ticket', {
  state: () => ({ tickets: [] }),
  getters: {
    waitingCount: (state) => state.tickets.filter((t) => t.status === '접수').length,
  },
  actions: {
    finish(id) {
      this.tickets.find((t) => t.id === id).status = '완료' // this가 스토어예요
    },
  },
})
```
쓰는 쪽 코드는 똑같아요.

## 체크포인트
- [ ] 건너뛰기 체크 3개에 답할 수 있다
- [ ] 주소 → `router/index.js` → 화면 파일 순서로 찾아갈 수 있다
- [ ] 스토어 값은 `storeToRefs`, 함수는 바로 꺼낸다는 걸 안다
- [ ] 과제 1~2 완료
- [ ] 커밋: `feat(playground): Vue Router, Pinia`

## 버전과 링크 (2026-12-28 확인)
Vue Router 5.7, Pinia 4.1. Vue Router 4와 5는 이 모듈에서 쓴 부분이 같아요. 연습 화면과 과제 정답은 Chromium에서 눌러 보며 확인했어요.

- 주소에서 값 꺼내기: https://router.vuejs.org/guide/essentials/dynamic-matching.html
- history 방식과 서버 설정: https://router.vuejs.org/guide/essentials/history-mode.html
- 네비게이션 가드: https://router.vuejs.org/guide/advanced/navigation-guards.html
- Vue Router 4 → 5: https://router.vuejs.org/guide/migration/v4-to-v5.html
- Pinia 핵심 개념: https://pinia.vuejs.org/core-concepts/
- Vuex(지금은 Pinia를 권한다는 안내 포함): https://vuex.vuejs.org/

## 학습 기록 틀
- **저장 파일**: `docs/study-log/vue.md` (이어서 쓰기)
- 커밋 메시지 예: `docs: Vue ⑤ 학습 기록`
```markdown
### ⑤ Vue Router와 Pinia
- 새로고침하면 404가 나는 이유:
- 스토어에 둘 값과 화면에 둘 값의 기준:
- 구조 분해하면 안 되는 것:
- 막혔던 점과 해결:
```
