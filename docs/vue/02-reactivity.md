# 모듈 ② 반응성: ref·reactive·computed·watch

## 목표
- 값을 바꾸면 화면이 **왜** 바뀌는지 설명할 수 있다
- `ref`, `reactive`, `computed`, `watch`를 보고 각각 무슨 일을 하는지 안다
- "값은 바뀌었는데 화면이 그대로"인 버그의 흔한 원인을 찾을 수 있다

## 건너뛰기 체크
1. `ref`는 왜 `.value`가 필요할까?
2. `computed`와 그냥 함수는 무엇이 다를까?
3. `const { keyword } = reactive({ keyword: '' })`는 무엇이 문제일까?

## 원리 1: 읽을 때 적어 두고, 바뀔 때 알린다
Vue는 값을 **Proxy**(JS의 대리 객체)로 감싸요. 그래서 누가 값을 읽는지, 언제 값이 바뀌는지 중간에서 알 수 있어요.

```mermaid
flowchart LR
  R["렌더 함수가<br/>filter.keyword를 읽음"] --> T["추적(track)<br/>'이 화면이 keyword를 쓴다'고 적음"]
  W["filter.keyword = '엑셀'"] --> G["알림(trigger)<br/>적어 둔 명단을 찾음"]
  T -. "명단" .-> G
  G --> U["keyword를 읽은<br/>화면·computed·watch만 다시 실행"]
```

- **추적**: 화면을 그리는 동안 읽은 값을 자동으로 적어 둬요.
- **알림**: 값이 바뀌면 그 값을 읽었던 곳만 다시 실행해요.

React는 "state를 바꿨으니 다시 그려 줘"라고 `setState`로 **직접 알려요.** Vue는 값을 그냥 바꾸면 돼요. 그래서 `useEffect`의 의존성 배열 같은 것도 적지 않아요.

## 원리 2: ref에 .value가 있는 이유
숫자나 문자열은 Proxy로 감쌀 수 없어요. 변수 `count`가 바뀌는 순간을 JS가 알려 주지도 않아요. 그래서 상자에 넣고 **상자의 `.value`를 읽고 쓰는 순간**을 잡아요.

| | `ref(값)` | `reactive(객체)` |
|---|---|---|
| 담는 것 | 아무 값이나 | 객체·배열만 |
| script에서 | `count.value` | `form.name` |
| template에서 | `count` | `form.name` |
| 통째로 바꾸기 | `list.value = 새배열` 가능 | 새 객체를 넣으면 **연결이 끊김** |
| 구조 분해 | 해당 없음 | `const { name } = form`은 **연결이 끊김** |

공식 문서는 `ref`를 기본으로 권해요. 기존 코드에는 검색 조건이나 입력 폼처럼 묶음 값에 `reactive`를 쓴 곳도 많아서 둘 다 읽을 수 있어야 해요.

**연결이 끊긴다는 것**: `const { name } = form`은 그 순간의 글자를 **복사**한 거예요. 이후 `form.name`이 바뀌어도 `name`은 옛 글자 그대로예요.

## 원리 3: computed는 결과를 기억하는 계산
`computed`는 안에서 읽은 값이 바뀔 때만 다시 계산하고, 아니면 **기억해 둔 결과**를 돌려줘요.

```mermaid
flowchart LR
  A["tickets"] --> C["filtered<br/>(computed)"]
  B["filter.keyword"] --> C
  A --> D["waitingCount<br/>(computed)"]
  C --> S["화면"]
  D --> S
```
검색어를 바꾸면 `filtered`만 다시 계산해요. `waitingCount`는 검색어를 읽지 않으니 가만히 있어요.

| | `computed` | `watch` |
|---|---|---|
| 쓰는 때 | 값에서 **다른 값**을 만들 때 | 값이 바뀌면 **일**을 시킬 때 |
| 예 | 걸러진 목록, 합계, 버튼을 막을지 | 서버 요청, 페이지를 1로, 저장 |
| 돌려주는 값 | 있음 | 없음 |

`computed` 안에서는 다른 값을 바꾸거나 서버를 부르지 않아요. 계산만 해요.

## 원리 4: 화면은 모아서 한 번에 바뀐다
값을 바꾼 **바로 다음 줄**에서는 화면(DOM)이 아직 옛날 모습이에요. Vue는 바뀐 것을 모아 두었다가 한 번에 그려요. 값을 열 번 바꿔도 화면은 한 번만 고쳐요.

바뀐 뒤의 DOM이 필요하면 `await nextTick()`으로 기다려요. 추가한 줄로 스크롤하거나 입력창에 커서를 둘 때 써요.

## 해설: 자주 보는 모양
| 코드 | 뜻 |
|---|---|
| `watch(keyword, (새값, 옛값) => {})` | ref 하나를 지켜봄 |
| `watch(() => filter.status, ...)` | reactive의 **속성 하나**. 화살표 함수로 감싸야 함 |
| `watch([a, b], ...)` | 여러 개 중 하나라도 바뀌면 |
| `{ immediate: true }` | 처음에도 한 번 실행 |
| `{ deep: true }` | 객체 안쪽 변경까지 지켜봄. 큰 데이터에는 느릴 수 있음 |
| `watchEffect(() => {})` | 바로 실행하고, 안에서 읽은 값을 알아서 지켜봄 |
| `const el = ref(null)` + `<ul ref="el">` | DOM 요소 잡기. 화면이 뜬 뒤에 `el.value`에 들어옴 |

`watch(filter.status, ...)`처럼 속성을 바로 넘기면 안 돼요. 그 순간의 **글자**만 넘어가서 지켜볼 게 없어요.

## 따라치기

### 1. 연습 화면 `src/lab/Lab02.vue`
```html
<script setup>
import { computed, nextTick, reactive, ref, watch } from 'vue'

const tickets = ref([
  { id: 101, title: '로그인이 안 돼요', status: '접수' },
  { id: 102, title: '엑셀 다운로드 컬럼 추가', status: '처리중' },
  { id: 103, title: '비밀번호 초기화', status: '완료' },
])

// 검색 조건처럼 묶어서 다니는 값은 reactive로 쓰기도 해요 (.value 없음)
const filter = reactive({ keyword: '', status: '전체' })

// computed: tickets와 filter에서 "만들어지는" 값
const filtered = computed(() => {
  console.log('filtered 계산')
  return tickets.value.filter(
    (t) =>
      t.title.includes(filter.keyword) && (filter.status === '전체' || t.status === filter.status),
  )
})

const waitingCount = computed(() => {
  console.log('waitingCount 계산')
  return tickets.value.filter((t) => t.status === '접수').length
})

// watch: 값이 바뀌면 "일"을 시킴. reactive의 속성은 함수로 감싸요
watch(
  () => filter.status,
  (newStatus, oldStatus) => {
    console.log(`상태 필터: ${oldStatus} → ${newStatus}`)
  },
)

const listEl = ref(null) // template의 ref="listEl"과 연결되는 DOM 요소

async function addTicket() {
  const id = Math.max(...tickets.value.map((t) => t.id)) + 1
  tickets.value.push({ id, title: `새 요청 ${id}`, status: '접수' })
  console.log('바로 다음 줄:', listEl.value.children.length) // 아직 옛 화면
  await nextTick()
  console.log('nextTick 뒤:', listEl.value.children.length) // 새 화면
}

// 일부러 틀린 코드: 글자가 복사돼서 연결이 끊겨요
const { keyword: brokenKeyword } = filter
</script>

<template>
  <h1>요청 접수 목록</h1>
  <input v-model="filter.keyword" placeholder="제목 검색" />
  <select v-model="filter.status">
    <option>전체</option>
    <option>접수</option>
    <option>처리중</option>
    <option>완료</option>
  </select>
  <button @click="addTicket">추가</button>

  <p>접수 대기 {{ waitingCount }}건 / 보이는 목록 {{ filtered.length }}건</p>
  <p>검색어: "{{ filter.keyword }}" / 끊긴 검색어: "{{ brokenKeyword }}"</p>

  <ul ref="listEl">
    <li v-for="ticket in filtered" :key="ticket.id">{{ ticket.title }} - {{ ticket.status }}</li>
  </ul>
</template>
```

`App.vue`의 import를 `./lab/Lab02.vue`로 바꿔서 봐요.

### 2. 콘솔(F12)을 열고 확인
| 해 볼 것 | 보여야 하는 것 |
|---|---|
| 화면 열기 | `filtered 계산`, `waitingCount 계산`이 한 번씩 |
| 검색어에 `a` 입력 | `filtered 계산`만 늘어남. "끊긴 검색어"는 계속 빈칸 |
| 검색어를 지우고 상태를 `접수`로 | `상태 필터: 전체 → 접수`, 목록 1건 |
| 상태를 `전체`로 되돌리고 추가 | `바로 다음 줄: 3`, `nextTick 뒤: 4` |

## 직접 해보기 (30분)
공지 목록에 검색과 페이지를 붙여요. `src/lab/tasks/Task02.vue`를 만들고 `App.vue`에서 보여 주세요.

```html
<script setup>
import { computed, ref, watch } from 'vue'

const notices = ref([
  { id: 1, title: '서버 점검 안내' },
  { id: 2, title: '연말 휴무 안내' },
  { id: 3, title: '보안 교육 일정' },
  { id: 4, title: '서버 이전 안내' },
  { id: 5, title: '주차장 공사' },
])
const keyword = ref('')
const page = ref(1)
const PAGE_SIZE = 2

// TODO 과제 1: 제목에 keyword가 들어간 공지만
const filtered = computed(() => notices.value)

// TODO 과제 2: filtered에서 지금 페이지의 2개만
const paged = computed(() => filtered.value)

// TODO 과제 3: keyword가 바뀌면 page를 1로
</script>

<template>
  <input v-model="keyword" placeholder="공지 검색" />
  <p>{{ filtered.length }}건, {{ page }}페이지</p>
  <ul>
    <li v-for="notice in paged" :key="notice.id">{{ notice.title }}</li>
  </ul>
  <button :disabled="page === 1" @click="page--">이전</button>
  <button :disabled="page * PAGE_SIZE >= filtered.length" @click="page++">다음</button>
</template>
```

### 과제 1. 검색
| 검색어 | 결과 |
|---|---|
| (없음) | 5건 |
| `안내` | 3건 |

**힌트**: `filter`와 `includes`. script 안이니 `.value`를 잊지 마세요.

### 과제 2. 페이지 나누기
한 번에 2개씩 보여요. 1페이지는 1·2번째, 2페이지는 3·4번째 공지예요.

**힌트**: `slice(시작, 끝)`. 끝 번호는 포함되지 않아요. 1페이지의 시작은 0, 2페이지의 시작은 2.

### 과제 3. 검색하면 첫 페이지로
**상황**: 3페이지를 보다가 `안내`를 검색하면 결과가 3건(2페이지까지)뿐이라 빈 화면이 나와요. 목록 화면에서 정말 자주 나오는 버그예요.

**힌트**: 값이 바뀌면 "일"을 시키는 것 → `watch`.

**확인**: 3페이지에서 `안내`를 검색하면 `3건, 1페이지`가 되고 공지 2개가 보여요.

<details><summary>정답 보기 (과제 1~3)</summary>

```js
const filtered = computed(() => notices.value.filter((n) => n.title.includes(keyword.value)))

const paged = computed(() => {
  const start = (page.value - 1) * PAGE_SIZE
  return filtered.value.slice(start, start + PAGE_SIZE)
})

watch(keyword, () => {
  page.value = 1
})
```
</details>

## 자주 막히는 곳: "값은 바뀌는데 화면이 그대로"
| 원인 | 예 | 고치기 |
|---|---|---|
| ref가 아닌 보통 변수 | `let count = 0` | `const count = ref(0)` |
| reactive를 통째로 바꿈 | `let form = reactive({})` 뒤에 `form = 응답` | `Object.assign(form, 응답)` 또는 `ref` 사용 |
| reactive를 구조 분해 | `const { name } = form` | `form.name`으로 쓰거나 `toRefs(form)` |
| watch에 속성을 바로 넘김 | `watch(form.name, ...)` | `watch(() => form.name, ...)` |

- **`if (visible)`이 항상 참**: ref는 상자(객체)라서 값이 `false`여도 상자 자체는 참이에요. `visible.value`로 써요.

## 더 깊이 (선택, 15분): 반응성을 직접 만들어 보기
원리 1을 20줄로 줄인 거예요. Vue 없이 Node로 실행해요.

### `src/lab/mini-reactive.mjs`
```js
let activeEffect = null // 지금 실행 중인 함수
const subscribers = new Map() // 속성 이름 → 그 속성을 읽은 함수들

function reactive(target) {
  return new Proxy(target, {
    get(obj, key) {
      // 추적: 실행 중인 함수가 이 속성을 읽었다고 적어 둠
      if (activeEffect) {
        if (!subscribers.has(key)) subscribers.set(key, new Set())
        subscribers.get(key).add(activeEffect)
      }
      return obj[key]
    },
    set(obj, key, value) {
      obj[key] = value
      subscribers.get(key)?.forEach((fn) => fn()) // 알림: 읽었던 함수만 다시 실행
      return true
    },
  })
}

function effect(fn) {
  activeEffect = fn
  fn() // 한 번 실행하면서 무엇을 읽는지 적힘
  activeEffect = null
}

const state = reactive({ keyword: '', page: 1 })
effect(() => console.log('화면:', state.keyword || '(없음)'))

state.keyword = '엑셀' // 화면이 다시 실행됨
state.page = 2 // 아무도 안 읽었으니 조용함
```
```bash
node src/lab/mini-reactive.mjs
# 화면: (없음)
# 화면: 엑셀
```

## 체크포인트
- [ ] 건너뛰기 체크 3개에 답할 수 있다
- [ ] 검색어를 바꿀 때 `waitingCount`가 다시 계산되지 않는 이유를 말할 수 있다
- [ ] `computed`와 `watch` 중 무엇을 쓸지 고를 수 있다
- [ ] 과제 1~3 완료
- [ ] 커밋: `feat(playground): Vue 반응성, 검색과 페이지`

## 버전과 링크 (2026-12-28 확인)
Vue 3.5. 연습 화면과 과제 정답은 Chromium에서, mini-reactive는 Node에서 실행해 확인했어요.

- 반응성 기초(한국어): https://ko.vuejs.org/guide/essentials/reactivity-fundamentals.html
- 감시자(한국어): https://ko.vuejs.org/guide/essentials/watchers.html
- 반응성 심층 분석(한국어): https://ko.vuejs.org/guide/extras/reactivity-in-depth.html

## 학습 기록 틀
- **저장 파일**: `docs/study-log/vue.md` (이어서 쓰기)
- 커밋 메시지 예: `docs: Vue ② 학습 기록`
```markdown
### ② 반응성
- 값을 바꾸면 화면이 바뀌는 과정 (내 말로):
- computed와 watch를 고르는 기준:
- 화면이 안 바뀌는 원인 중 기억할 것 하나:
- 막혔던 점과 해결:
```
