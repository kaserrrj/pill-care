# 모듈 ⑥ API 연동과 기존 프로젝트 파악법

## 목표
- 버튼 하나를 골라 화면 → 스토어 → API 함수 → 서버 주소까지 따라갈 수 있다
- 로딩·실패 처리가 어디서 되는지 찾을 수 있다
- 처음 받은 Vue 프로젝트를 어떤 순서로 볼지 안다

## 건너뛰기 체크
1. 개발할 때 `vite.config.js`의 `proxy`는 왜 필요할까?
2. axios에서 401 응답을 한곳에서 처리하려면?
3. `package.json`만 보고 Vue 2 프로젝트인지 알 수 있을까?

## 원리 1: 요청이 지나가는 길
```mermaid
sequenceDiagram
  participant V as 화면 (views)
  participant S as 스토어 (stores)
  participant A as API 함수 (api/ticket.js)
  participant H as 공통 axios (api/http.js)
  participant P as Vite 프록시
  participant B as 백엔드
  V->>S: store.finish(101)
  S->>A: updateStatus(101, '완료')
  A->>H: http.patch('/tickets/101', ...)
  H->>P: PATCH /api/tickets/101
  P->>B: 그대로 전달
  B-->>H: 200 + JSON
  H-->>S: 응답 데이터
  S-->>V: tickets가 바뀌어 화면 갱신
```
프로젝트마다 층 수는 달라요. 스토어 없이 화면에서 API 함수를 바로 부르기도 하고, 화면에 `axios.get(...)`이 그대로 있기도 해요. 순서는 비슷하니 **지금 어느 층을 보고 있는지**만 알면 길을 잃지 않아요.

## 원리 2: 프록시가 필요한 이유
개발 서버는 `5173`, 백엔드는 보통 `8080`처럼 포트가 달라요. 브라우저는 포트만 달라도 **다른 출처**로 보고, 백엔드가 허락(CORS 헤더)하지 않은 응답은 JS가 못 읽게 막아요.

```mermaid
flowchart LR
  B["브라우저"] -- "같은 출처<br/>localhost:5173/api/..." --> V["Vite 개발 서버"]
  V -- "서버끼리라 CORS 없음" --> S["백엔드"]
```
프록시를 두면 브라우저는 자기 출처로만 요청하니 막힐 일이 없어요. 프록시는 **개발할 때만** 있어요. 운영에서는 Nginx 같은 웹 서버가 `/api`를 백엔드로 넘겨 주는 경우가 많아요.

## 원리 3: 인터셉터는 공통 검문소
Spring의 필터와 비슷해요. 모든 요청과 응답이 여기를 지나가요.

- **요청 인터셉터**: 로그인 토큰을 헤더에 넣기
- **응답 인터셉터**: 401이면 로그인 화면으로, 에러 문구 다듬기

axios는 상태 코드가 2xx가 **아니면** 모두 에러로 던져요. 그래서 화면 코드에 에러 처리가 안 보이는데 알림창이 뜬다면 인터셉터가 한 거예요.

## 원리 4: 화면에는 네 가지 상태가 있다
| 상태 | 보여 줄 것 | 빠뜨리면 |
|---|---|---|
| 불러오는 중 | 불러오는 중… | 빈 화면이 깜빡임, 버튼을 두 번 누름 |
| 실패 | 이유와 다시 시도 | 아무 일도 안 일어난 것처럼 보임 |
| 성공, 0건 | 요청이 없어요 | 고장으로 보임 |
| 성공 | 목록 | |

유지보수 요청 중에는 이 네 가지 중 하나가 빠져서 생긴 일이 많아요.

## 따라치기
백엔드 대신 쓸 작은 연습 서버를 띄우고, ⑤의 스토어를 진짜 HTTP 요청으로 바꿔요.

### 1. 설치
```bash
cd /c/dev/pill-care/playground/vue-app
npm install axios
```

### 2. 연습 서버 `mock/server.mjs`
Node 기본 기능만 써요. 내용을 이해할 필요는 없으니 **복사해서 붙여도** 돼요.
```js
import { createServer } from 'node:http'

const tickets = [
  {
    id: 101,
    title: '로그인이 안 돼요',
    requester: '영업팀',
    status: '접수',
    createdAt: '2026-12-21',
  },
  {
    id: 102,
    title: '엑셀 다운로드 컬럼 추가',
    requester: '회계팀',
    status: '처리중',
    createdAt: '2026-12-22',
  },
  {
    id: 103,
    title: '비밀번호 초기화',
    requester: '인사팀',
    status: '완료',
    createdAt: '2026-12-23',
  },
  { id: 104, title: '잠긴 요청', requester: '총무팀', status: '접수', createdAt: '2026-12-24' },
]

function send(res, status, body) {
  res.writeHead(status, { 'Content-Type': 'application/json; charset=utf-8' })
  res.end(JSON.stringify(body))
}

createServer(async (req, res) => {
  console.log(req.method, req.url)
  await new Promise((resolve) => setTimeout(resolve, 500)) // 일부러 0.5초 늦게

  const id = Number(req.url.match(/^\/api\/tickets\/(\d+)$/)?.[1])
  const ticket = tickets.find((t) => t.id === id)

  if (req.method === 'GET' && req.url === '/api/tickets') return send(res, 200, tickets)
  if (!ticket) return send(res, 404, { message: '없는 요청이에요.' })
  if (req.method === 'GET') return send(res, 200, ticket)
  if (req.method === 'PATCH') {
    // 104번은 일부러 실패해요
    if (id === 104) return send(res, 409, { message: '다른 담당자가 처리 중이에요.' })
    let text = ''
    for await (const chunk of req) text += chunk
    ticket.status = JSON.parse(text).status
    return send(res, 200, ticket)
  }
  send(res, 405, { message: '지원하지 않는 요청이에요.' })
}).listen(8090, '127.0.0.1', () => console.log('연습 서버: http://localhost:8090'))
```
**새 터미널**을 열어 켜 두세요.
```bash
node mock/server.mjs
```

### 3. 프록시 `vite.config.js`
템플릿에서 `server` 부분만 추가됐어요. 저장하면 개발 서버가 알아서 다시 시작해요.
```js
import { fileURLToPath, URL } from 'node:url'

import { defineConfig } from 'vite'
import vue from '@vitejs/plugin-vue'
import vueDevTools from 'vite-plugin-vue-devtools'

// https://vite.dev/config/
export default defineConfig({
  plugins: [vue(), vueDevTools()],
  resolve: {
    alias: {
      '@': fileURLToPath(new URL('./src', import.meta.url)),
    },
  },
  server: {
    // /api로 시작하는 요청은 연습 서버로 넘겨요
    proxy: { '/api': 'http://127.0.0.1:8090' },
  },
})
```

### 4. 공통 axios `src/api/http.js`
```js
import axios from 'axios'

export const http = axios.create({
  baseURL: '/api', // 앞에 자동으로 붙어요
  timeout: 5000,
})

http.interceptors.request.use((config) => {
  // 실제 프로젝트에서는 여기서 토큰을 넣는 경우가 많아요
  // config.headers.Authorization = `Bearer ${token}`
  return config
})

http.interceptors.response.use(
  (response) => response, // 2xx
  (error) => {
    // 서버가 준 문구가 있으면 그걸, 없으면 공통 문구를 붙여 둬요
    error.userMessage = error.response?.data?.message ?? '서버에 연결하지 못했어요.'
    return Promise.reject(error) // 다시 던져야 부른 쪽의 catch로 가요
  },
)
```

### 5. API 함수 모음 `src/api/ticket.js`
```js
import { http } from './http'

// axios는 응답을 { data, status, headers } 로 줘요. 화면에 필요한 건 data
export async function fetchTickets() {
  const { data } = await http.get('/tickets')
  return data
}

export async function fetchTicket(id) {
  const { data } = await http.get(`/tickets/${id}`)
  return data
}

export async function updateStatus(id, status) {
  const { data } = await http.patch(`/tickets/${id}`, { status })
  return data
}
```

### 6. 스토어 바꾸기 `src/stores/ticket.js`
```js
import { computed, ref } from 'vue'
import { defineStore } from 'pinia'
import { fetchTickets, updateStatus } from '@/api/ticket'

export const useTicketStore = defineStore('ticket', () => {
  const tickets = ref([])
  const loading = ref(false)
  const errorMessage = ref('')

  const waitingCount = computed(() => tickets.value.filter((t) => t.status === '접수').length)

  async function load() {
    loading.value = true
    errorMessage.value = ''
    try {
      tickets.value = await fetchTickets()
    } catch (error) {
      errorMessage.value = error.userMessage
    } finally {
      loading.value = false // 성공하든 실패하든 끔
    }
  }

  async function finish(id) {
    const updated = await updateStatus(id, '완료')
    // 서버가 저장했다고 답한 값으로 바꿔 끼워요
    tickets.value = tickets.value.map((t) => (t.id === id ? updated : t))
  }

  return { tickets, loading, errorMessage, waitingCount, load, finish }
})
```

### 7. 목록 화면 `src/views/TicketListView.vue`
⑤의 과제 2까지 합친 전체 파일이에요.
```html
<script setup>
import { storeToRefs } from 'pinia'
import { computed, onMounted, ref } from 'vue'
import { RouterLink, useRoute } from 'vue-router'
import SearchBox from '@/components/SearchBox.vue'
import TicketRow from '@/components/TicketRow.vue'
import { useTicketStore } from '@/stores/ticket'

const store = useTicketStore()
const { tickets, loading, errorMessage } = storeToRefs(store)
const route = useRoute()

const keyword = ref('')
const filtered = computed(() =>
  tickets.value.filter(
    (t) =>
      t.title.includes(keyword.value) && (!route.query.status || t.status === route.query.status),
  ),
)

onMounted(() => store.load())
</script>

<template>
  <h1>요청 접수 목록</h1>
  <SearchBox v-model="keyword" />
  <p>
    <RouterLink :to="{ query: {} }">전체</RouterLink> |
    <RouterLink :to="{ query: { status: '접수' } }">접수</RouterLink> |
    <RouterLink :to="{ query: { status: '완료' } }">완료</RouterLink>
  </p>

  <!-- 네 가지 상태를 순서대로 -->
  <p v-if="loading">불러오는 중…</p>
  <p v-else-if="errorMessage">{{ errorMessage }} <button @click="store.load">다시 시도</button></p>
  <p v-else-if="filtered.length === 0">요청이 없어요.</p>
  <ul v-else>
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
상세는 이 화면만 쓰니까 스토어 없이 API 함수를 바로 불러요.
```html
<script setup>
import { ref, watch } from 'vue'
import { RouterLink, useRouter } from 'vue-router'
import { fetchTicket } from '@/api/ticket'

const props = defineProps({
  id: { type: String, required: true },
})
const router = useRouter()

const ticket = ref(null)
const errorMessage = ref('')

// onMounted가 아니라 watch인 이유: 101 → 102로 갈 때 컴포넌트를 다시 쓰기 때문 (⑤ 원리 2)
watch(
  () => props.id,
  async (id) => {
    ticket.value = null
    errorMessage.value = ''
    try {
      const data = await fetchTicket(id)
      // 기다리는 사이 다른 번호로 옮겼으면 늦게 온 응답은 버려요
      if (id === props.id) ticket.value = data
    } catch (error) {
      if (id === props.id) errorMessage.value = error.userMessage
    }
  },
  { immediate: true }, // 처음 들어왔을 때도 실행
)
</script>

<template>
  <p v-if="errorMessage">{{ errorMessage }}</p>
  <p v-else-if="!ticket">불러오는 중…</p>
  <template v-else>
    <h1>{{ ticket.title }}</h1>
    <p>{{ ticket.requester }} / {{ ticket.status }}</p>
    <RouterLink :to="`/tickets/${ticket.id + 1}`">다음 요청</RouterLink>
  </template>
  <p><button @click="router.push('/tickets')">목록으로</button></p>
</template>
```

### 9. 확인
개발자 도구의 **Network** 탭을 열고 봐요.

| 해 볼 것 | 보여야 하는 것 |
|---|---|
| 목록 열기 | `불러오는 중…` 뒤에 4건 |
| 101번 완료 처리 | `PATCH /api/tickets/101` 200, 0.5초 뒤 완료로 바뀜 |
| 새로고침 | 101번이 완료 **그대로**. 이제 서버가 기억하니까 |
| 상세에서 다음 요청 계속 | 104 다음에 `없는 요청이에요.` |
| 연습 서버를 끄고(Ctrl+C) 새로고침 | `서버에 연결하지 못했어요.`와 다시 시도 |
| 서버를 켜고 다시 시도 | 4건이 다시 나옴(완료 처리는 초기화) |

## 직접 해보기 (40분)
실제 유지보수 요청처럼 풀어 봐요.

### 과제 1. 길 따라가기
"완료 처리 버튼을 누르면 무슨 일이 일어나나요?"에 답하도록 빈칸을 채워요. 코드는 고치지 않아요.

| 순서 | 파일 | 하는 일 |
|---|---|---|
| 1 | `TicketRow.vue` | `emit('____')` |
| 2 | `____` | `@finish="store.finish"` |
| 3 | `stores/ticket.js` | `updateStatus(id, '완료')` |
| 4 | `____` | `http.patch(...)` |
| 5 | `api/http.js` | 앞에 `____`를 붙여 보냄 |

**힌트**: 화면에서 시작해도 되고, 거꾸로 Network 탭에 찍힌 주소의 `tickets`를 전체 검색(Ctrl+Shift+F)해서 올라와도 돼요.

<details><summary>정답 보기</summary>

1. `finish` / 2. `views/TicketListView.vue` / 4. `api/ticket.js` / 5. `/api`

목록에서 만난 코드인데 `TicketRow`가 어디에 쓰이는지 모르면 `<TicketRow`를 전체 검색해요.
</details>

### 과제 2. "목록에 접수일도 보여 주세요"
**힌트**: 서버가 이미 주고 있는지 Network 탭의 Response에서 먼저 확인해요. 있으면 화면 파일 하나만 고치면 돼요.

**확인**: `로그인이 안 돼요 (영업팀, 2026-12-21) - 접수`

<details><summary>정답 보기</summary>

`src/components/TicketRow.vue`의 template에서 한 줄만 바꿔요.
```html
({{ ticket.requester }}, {{ ticket.createdAt }}) - {{ ticket.status }}
```
</details>

### 과제 3. "완료를 눌러도 아무 반응이 없어요"
**상황**: 104번 요청의 완료 처리를 누르면 아무 일도 안 일어나요. 사용자에게 이유를 보여 주세요.

**순서**
1. Network 탭에서 응답 코드와 내용 확인
2. 원리 4의 표에서 빠진 상태 찾기
3. `TicketListView.vue`에 `finish(id)`를 만들어 실패하면 문구 보여 주기

**힌트**
- 스토어의 `errorMessage`에 넣으면 목록 대신 에러만 보여요(`v-else-if`라서). 화면에 `actionError` 같은 ref를 따로 만들어요.
- 문구는 인터셉터가 `error.userMessage`에 이미 넣어 뒀어요.

**확인**: 104번을 누르면 목록은 그대로 있고 `다른 담당자가 처리 중이에요.`가 보여요. 다른 번호를 누르면 문구가 사라져요.

<details><summary>정답 보기</summary>

`TicketListView.vue`의 script에 추가
```js
const actionError = ref('')

async function finish(id) {
  actionError.value = '' // 이전 문구 지우기
  try {
    await store.finish(id)
  } catch (error) {
    actionError.value = error.userMessage
  }
}
```
template의 `<h1>` 아래에 추가하고, `TicketRow`의 `@finish="store.finish"`를 `@finish="finish"`로 바꿔요.
```html
<p v-if="actionError">{{ actionError }}</p>
```
</details>

## 기존 프로젝트 파악법
회사 프로젝트를 받으면 이 순서로 봐요.

### 1. `package.json` 5분
| 볼 것 | 알 수 있는 것 |
|---|---|
| `"vue": "^2…"` / `"^3…"` | 버전 |
| `@vue/compat` | Vue 2 → 3으로 옮기는 중 |
| `vuex` / `pinia` | 공용 값 관리 방식 |
| `nuxt` | 주소표 파일이 없고 `pages/` 폴더가 곧 주소 |
| `typescript` | `.ts` 파일, `lang="ts"` |
| `vite` / `@vue/cli-service` | 실행 명령이 보통 `dev` / `serve`. 설정 파일도 `vite.config` / `vue.config` |
| `element-plus`, `vuetify`, `ant-design-vue` 등 | 화면 부품. 모르는 태그는 이 라이브러리 문서에서 찾기 |
| `scripts`, `engines` | 실행 방법, Node 버전 |

`^3.2.0`은 "3.2 이상 4 미만"이라는 뜻이에요. 실제 설치된 버전은 `npm ls vue`로 봐요.

### 2. 뼈대 10분
`main.js`(전역으로 붙인 것) → `App.vue` → `router`(주소표) → `api` 폴더(인터셉터, baseURL) → `.env*`(환경별 주소)

`.env`의 `VITE_`로 시작하는 값은 `import.meta.env.VITE_이름`으로 쓰여요. Vue CLI 프로젝트는 `VUE_APP_`과 `process.env`예요. 이 값들은 빌드 결과에 그대로 들어가서 누구나 볼 수 있으니 비밀번호나 비밀 키를 넣으면 안 돼요.

### 3. 화면 하나를 끝까지 30분
과제 1처럼 **버튼 하나**를 골라 서버 주소까지 따라가요. 한 번 하면 나머지 화면도 대부분 같은 모양이에요.

### 4. Vue 2의 흔적 알아보기
버전을 올린 프로젝트나 올릴 프로젝트에서 이런 코드를 만나요.

| Vue 2 코드 | Vue 3에서는 |
|---|---|
| `new Vue({ render: h => h(App) }).$mount('#app')` | `createApp(App).mount('#app')` |
| `Vue.prototype.$http = axios` | `app.config.globalProperties.$http` |
| `{{ price \| comma }}` (필터) | 없어짐. 함수 호출 `{{ comma(price) }}` |
| `this.$set(obj, 'key', 값)` | 필요 없음. `obj.key = 값` |
| `this.$on` / `$off` (이벤트 버스) | 없어짐 |
| `:title.sync="t"` | `v-model:title="t"` |
| 컴포넌트 `v-model`의 `value` + `input` | `modelValue` + `update:modelValue` |
| `beforeDestroy` / `destroyed` | `beforeUnmount` / `unmounted` |
| `@click.native` | `@click` |
| 한 태그에 `v-for` + `v-if` | 우선순위가 반대라 나눠 써야 함 |

### 5. 안전하게 고치기
1. 고치기 **전에** 문제를 직접 재현하고, 지금 모습을 캡처해 둬요.
2. 공통 컴포넌트나 스토어를 고칠 때는 이름을 전체 검색해서 **쓰는 곳을 모두** 확인해요.
3. 요청받은 곳만 고쳐요. 정렬이나 이름 바꾸기는 섞지 않아요.
4. 그 파일이 쓰던 방식(Options/Composition)을 따라요.
5. 고친 뒤 네 가지 상태(로딩·실패·0건·성공)를 다시 눌러 봐요.

### 도구
- **Vue DevTools**(브라우저 확장): 화면을 클릭하면 어느 컴포넌트인지, props와 스토어 값이 무엇인지 보여요. 연습 프로젝트에는 이미 들어 있어서 화면 아래쪽 버튼으로 열려요.
- **VS Code**: 전체 검색 Ctrl+Shift+F, 정의로 이동 F12, 파일 열기 Ctrl+P.

## 자주 막히는 곳
- **`/api` 요청이 200인데 HTML이 옴**: 프록시가 안 걸려서 Vite가 `index.html`을 준 거예요. `vite.config.js`의 `proxy`를 확인하고 개발 서버를 다시 켜요.
- **`EADDRINUSE`**: 연습 서버가 이미 다른 터미널에서 켜져 있어요.
- **CORS 에러**: 프록시를 안 거치고 `http://localhost:8090/...`으로 바로 부른 거예요. `baseURL`을 봐요.
- **`error.userMessage`가 `undefined`**: `axios`를 바로 import해서 쓴 곳이에요. 공통 `http`를 써야 인터셉터를 지나가요.

## 체크포인트
- [ ] 건너뛰기 체크 3개에 답할 수 있다
- [ ] 화면에서 서버로, 서버 주소에서 화면으로 양쪽 다 따라갈 수 있다
- [ ] Vue 2 코드를 보면 알아볼 수 있다
- [ ] 과제 1~3 완료
- [ ] 커밋: `feat(playground): axios 연동, 실패 처리`

## 버전과 링크 (2026-12-28 확인)
axios 1.23, Vite 8.4. 연습 화면과 과제 정답은 연습 서버를 켜고 Chromium에서 눌러 보며 확인했어요.

- Vite 프록시: https://vite.dev/config/server-options
- 환경 변수: https://vite.dev/guide/env-and-mode
- axios 인터셉터: https://axios.rest/pages/advanced/interceptors
- Vue 2 → 3 바뀐 점 목록: https://v3-migration.vuejs.org/breaking-changes/

## 학습 기록 틀
- **저장 파일**: `docs/study-log/vue.md` (이어서 쓰기)
- 커밋 메시지 예: `docs: Vue ⑥ 학습 기록`
```markdown
### ⑥ API 연동과 기존 프로젝트 파악법
- 버튼에서 서버까지 지나가는 파일 순서:
- 인터셉터가 하는 일:
- 회사 프로젝트를 받으면 제일 먼저 볼 것 3가지:
- 막혔던 점과 해결:
```
