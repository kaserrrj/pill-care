# 모듈 ④ Options API 읽기

## 목표
- `export default { data() … }`로 된 화면을 읽고 고칠 수 있다
- Options API와 `<script setup>`을 짝지을 수 있다
- `this`가 무엇이고 언제 깨지는지 안다

## 건너뛰기 체크
1. `methods` 안의 `this.keyword`는 어디에 선언된 값일까?
2. `methods`에 화살표 함수를 쓰면 왜 안 될까?
3. 파일에 없는 `this.formatDate()`가 불리고 있다면 어디를 찾아볼까?

## 원리 1: 종류별로 칸을 나눈 방식
Vue 2의 기본 방식이고 Vue 3에서도 그대로 돼요. 공식 문서도 없앨 계획이 없다고 해요. 그래서 오래된 프로젝트에는 이 방식이 많고, 한 프로젝트에 두 방식이 섞여 있기도 해요.

```mermaid
flowchart LR
  subgraph O["Options API: 종류별로 나눔"]
    O1["data: 검색어, 목록, 팝업"]
    O2["computed: 검색 결과"]
    O3["methods: 검색, 등록, 팝업 열기"]
  end
  subgraph C["Composition API: 기능별로 모음"]
    C1["검색: 값 + 계산 + 함수"]
    C2["등록: 값 + 함수"]
    C3["팝업: 값 + 함수"]
  end
```
Options API는 어디에 뭐가 있는지 정해져 있어요. 대신 기능 하나를 고치려면 `data`, `computed`, `methods`를 오르내려야 해요. 그래서 읽을 때는 **위에서 아래로 읽지 말고, 이름을 검색하면서** 읽어요.

## 원리 2: this는 이 화면 자신
Vue는 `data`, `props`, `computed`, `methods`에 적은 것을 한 객체에 모아요. 그 객체가 `this`예요.

```mermaid
flowchart LR
  P["props"] --> T["this<br/>(이 컴포넌트)"]
  D["data()"] --> T
  C["computed"] --> T
  M["methods"] --> T
  T --> S["template에서는<br/>this 없이 사용"]
```
그래서 `this.keyword`만 봐서는 data인지 props인지 computed인지 몰라요. 파일 안에서 `keyword`를 검색해 **선언된 칸**을 찾는 게 첫 단계예요.

`$`가 붙은 건 Vue나 라이브러리가 넣어 준 거예요.

| 보이는 것 | `<script setup>`에서는 |
|---|---|
| `this.$emit('finish', id)` | `emit('finish', id)` |
| `this.$refs.listEl` | `listEl.value` |
| `this.$nextTick()` | `nextTick()` |
| `this.$router.push(...)` / `this.$route` | `useRouter()` / `useRoute()` (모듈 ⑤) |
| `this.$store` | Vuex (모듈 ⑤) |

## 원리 3: 화살표 함수는 this를 바꾸지 않는다
Vue는 `methods`의 함수를 부를 때 `this`를 컴포넌트로 맞춰 줘요. 그런데 화살표 함수는 **만들어진 자리의 this**를 계속 써요.

| 자리 | 쓸 것 | 이유 |
|---|---|---|
| `methods`, `watch`, `mounted` 바로 아래 | `search() { }` | Vue가 `this`를 맞춰 줘야 함 |
| 그 **안쪽**의 콜백 | `(res) => { this.list = res }` | 바깥의 `this`를 그대로 이어받아야 함 |

예전 코드에 `const self = this`나 `const vm = this`가 있으면, 안쪽 콜백에서 `this`를 잃지 않으려고 쓴 거예요.

## 원리 4: 파일에 없는 이름은 밖에서 섞여 들어온다
`this.formatDate()`가 이 파일 어디에도 없으면 이 순서로 찾아요.

1. `mixins: [commonMixin]`: 그 파일의 `data`·`methods`가 이 화면에 합쳐져요. 이름이 같으면 **화면 쪽이 이겨요.** 단, `mounted` 같은 생명주기 훅은 믹스인 것과 화면 것이 **둘 다** 실행돼요.
2. `extends: BaseView`: 부모 화면을 이어받은 거예요.
3. `main.js`의 `app.config.globalProperties.$이름`(Vue 2는 `Vue.prototype.$이름`): 전체에서 쓰는 도구예요.
4. `main.js`의 `app.mixin(...)`: 모든 화면에 섞여요.

믹스인은 어디서 왔는지 화면만 봐서는 알 수 없어서, 지금은 **컴포저블**(`useXxx()` 함수)을 권해요. React의 커스텀 훅과 같은 역할이에요.

## 해설: 짝짓기 표
| Options API | `<script setup>` |
|---|---|
| `props: { ticket: Object }` | `defineProps({ ticket: Object })` |
| `emits: ['finish']` | `defineEmits(['finish'])` |
| `components: { TicketRow }` | import만 하면 됨 |
| `data() { return { keyword: '' } }` | `const keyword = ref('')` |
| `computed: { filtered() { } }` | `const filtered = computed(() => { })` |
| `methods: { finish(id) { } }` | `function finish(id) { }` |
| `watch: { keyword(새값, 옛값) { } }` | `watch(keyword, (새값, 옛값) => { })` |
| `watch: { 'filter.status'(v) { } }` | `watch(() => filter.status, (v) => { })` |

| 생명주기: Vue 2 | Vue 3 Options | `<script setup>` |
|---|---|---|
| `created` | `created` | script에 바로 씀 |
| `mounted` | `mounted` | `onMounted` |
| `updated` | `updated` | `onUpdated` |
| `beforeDestroy` | `beforeUnmount` | `onBeforeUnmount` |
| `destroyed` | `unmounted` | `onUnmounted` |

**중간 모양**도 있어요. `export default { setup() { …; return { keyword, search } } }`는 `<script setup>`이 나오기 전의 Composition API예요. 화면에서 쓸 것을 **return에 직접 적어야** 해서, 값을 추가하고 return에 빠뜨리는 실수가 잦아요.

## 따라치기
모듈 ③의 화면을 Options API로 써 봐요. 자식 컴포넌트는 `<script setup>` 그대로 써도 잘 섞여요.

### 1. 섞여 들어오는 코드 `src/lab/logMixin.js`
```js
// mixins에 넣은 화면마다 아래 내용이 합쳐져요
export const logMixin = {
  methods: {
    writeLog(message) {
      console.log(`[${this.$options.name}] ${message}`)
    },
  },
}
```

### 2. 연습 화면 `src/lab/Lab04Options.vue`
```html
<script>
import BaseCard from '@/components/BaseCard.vue'
import SearchBox from '@/components/SearchBox.vue'
import TicketRow from '@/components/TicketRow.vue'
import { logMixin } from './logMixin.js'

export default {
  name: 'Lab04Options',
  components: { BaseCard, SearchBox, TicketRow }, // 여기 등록해야 태그로 쓸 수 있어요
  mixins: [logMixin], // writeLog()가 여기서 와요

  data() {
    // 화면마다 새 객체를 갖도록 함수로 써요
    return {
      keyword: '',
      tickets: [
        { id: 101, title: '로그인이 안 돼요', requester: '영업팀', status: '접수' },
        { id: 102, title: '엑셀 다운로드 컬럼 추가', requester: '회계팀', status: '처리중' },
        { id: 103, title: '비밀번호 초기화', requester: '인사팀', status: '완료' },
      ],
      now: new Date(),
    }
  },

  computed: {
    filtered() {
      return this.tickets.filter((t) => t.title.includes(this.keyword))
    },
  },

  watch: {
    keyword(newValue, oldValue) {
      this.writeLog(`검색어: "${oldValue}" → "${newValue}"`)
    },
  },

  mounted() {
    // 안쪽 콜백은 화살표 함수라 this가 이 화면 그대로예요
    this.timerId = setInterval(() => {
      this.now = new Date()
    }, 1000)
  },
  unmounted() {
    clearInterval(this.timerId)
  },

  methods: {
    finish(id) {
      const ticket = this.tickets.find((t) => t.id === id)
      ticket.status = '완료'
      this.writeLog(`${id}번 완료`)
    },
  },
}
</script>

<template>
  <BaseCard title="요청 접수 목록 (Options API)">
    <SearchBox v-model="keyword" />
    <ul>
      <TicketRow v-for="ticket in filtered" :key="ticket.id" :ticket="ticket" @finish="finish" />
    </ul>
    <template #footer>현재 시각 {{ now.toLocaleTimeString() }}</template>
  </BaseCard>
</template>
```
`App.vue`의 import를 `./lab/Lab04Options.vue`로 바꿔요. 화면은 ③과 똑같고, 콘솔에 `[Lab04Options] 101번 완료` 같은 기록이 남아요.

**template은 ③의 따라치기와 똑같아요**(제목 문구만 다름). 두 방식은 script를 쓰는 법만 달라요.

### 3. 일부러 깨 보기
`finish(id) { … }`를 `finish: (id) => { … }`로 바꾸고 완료 처리를 눌러 보세요. 콘솔에 `Cannot read properties of undefined (reading 'tickets')`가 나와요. 원리 3의 상황이에요. 확인했으면 되돌려요.

## 직접 해보기 (30분)

### 과제 1. 읽기만 하기
아래 코드를 실행하지 말고 답해 보세요.

```js
export default {
  props: { maxCount: { type: Number, default: 5 } },
  emits: ['locked'],
  data() {
    return { failCount: 0 }
  },
  computed: {
    isLocked() {
      return this.failCount >= this.maxCount
    },
  },
  watch: {
    isLocked(locked) {
      if (locked) this.$emit('locked')
    },
  },
  methods: {
    fail() {
      this.failCount++
    },
  },
}
```
1. `maxCount`를 3으로 바꾸려면 어느 파일을 고쳐야 할까요?
2. `fail()`을 다섯 번 부르면 어떤 일이 차례로 일어날까요?
3. 여섯 번째에도 `locked`가 나갈까요?

<details><summary>정답 보기</summary>

1. 이 파일이 아니라 **이 컴포넌트를 쓰는 부모**예요. props니까 `:max-count="3"`으로 넘겨요.
2. `failCount`가 5 → `isLocked`가 `false`에서 `true`로 → watch 실행 → 부모에게 `locked` 알림.
3. 아니요. `isLocked`가 `true` 그대로라 **바뀐 게 없어서** watch가 실행되지 않아요.
</details>

### 과제 2. script setup으로 옮기기
과제 1의 코드를 `src/lab/tasks/Task04.vue`에 `<script setup>`으로 옮겨요.

```html
<script setup>
import { computed, ref, watch } from 'vue'

// TODO: 과제 1의 코드를 옮기기 (props → emits → data → computed → watch → methods 순서)
</script>

<template>
  <p>로그인 실패 {{ failCount }} / {{ maxCount }}</p>
  <button :disabled="isLocked" @click="fail">실패</button>
  <p v-if="isLocked">계정이 잠겼어요.</p>
</template>
```

**힌트**: 해설의 짝짓기 표를 한 줄씩 적용해요. `this.`가 사라진 자리에 ref와 computed는 `.value`, props는 `props.`가 붙어요.

**확인**: 실패를 다섯 번 누르면 버튼이 막히고 `계정이 잠겼어요.`가 보여요.

<details><summary>정답 보기</summary>

```js
import { computed, ref, watch } from 'vue'

const props = defineProps({ maxCount: { type: Number, default: 5 } })
const emit = defineEmits(['locked'])

const failCount = ref(0)

const isLocked = computed(() => failCount.value >= props.maxCount)

watch(isLocked, (locked) => {
  if (locked) emit('locked')
})

function fail() {
  failCount.value++
}
```
</details>

> **실무에서는**: 고칠 일이 있다고 해서 화면을 통째로 `<script setup>`으로 바꾸지 마세요. 변경 범위가 커져서 리뷰와 테스트가 어려워져요. 그 파일이 쓰는 방식을 따르고, 전환은 팀과 정한 뒤에 해요.

## 자주 막히는 곳
- **`Property "xxx" was accessed during render but is not defined on instance`**: template에서 쓴 이름이 `data`·`computed`·`methods`에 없어요. 오타이거나 `setup()`의 return에 빠진 거예요.
- **`Failed to resolve component: TicketRow`**: `components`에 등록을 안 했어요. Options API에서는 import만으로 부족해요.
- **`data`에 없는 값을 `this.x = …`로 만들면 화면에 안 나옴**: 화면에서 쓸 값은 `data`에 먼저 선언해요. 위의 `timerId`처럼 화면에 안 쓰는 값은 괜찮아요.

## 체크포인트
- [ ] 건너뛰기 체크 3개에 답할 수 있다
- [ ] `this.이름`을 보면 어느 칸에서 왔는지 찾을 수 있다
- [ ] 파일에 없는 함수를 어디서 찾을지 안다
- [ ] 과제 1~2 완료
- [ ] 커밋: `feat(playground): Options API 읽기`

## 버전과 링크 (2026-12-28 확인)
Vue 3.5. 연습 화면과 과제 정답은 Chromium에서 눌러 보며 확인했어요.

- 옵션: 상태(한국어): https://ko.vuejs.org/api/options-state.html
- Composition API FAQ: https://vuejs.org/guide/extras/composition-api-faq.html
- Vue 2 → 3 바뀐 점 목록: https://v3-migration.vuejs.org/breaking-changes/

## 학습 기록 틀
- **저장 파일**: `docs/study-log/vue.md` (이어서 쓰기)
- 커밋 메시지 예: `docs: Vue ④ 학습 기록`
```markdown
### ④ Options API 읽기
- data / computed / methods / watch를 새 방식과 짝지으면:
- this가 깨지는 경우:
- 파일에 없는 함수를 찾는 순서:
- 막혔던 점과 해결:
```
