# 모듈 ③ 컴포넌트: props·emit·v-model·slot·생명주기

## 목표
- 부모와 자식 사이로 값이 오가는 길을 코드에서 찾을 수 있다
- `v-model`이 붙은 컴포넌트가 실제로 무엇을 주고받는지 안다
- `slot`과 생명주기 훅을 읽을 수 있다

## 건너뛰기 체크
1. 자식이 props로 받은 값을 바꾸고 싶으면 어떻게 해야 할까?
2. `<SearchBox v-model="keyword" />`를 `v-model` 없이 쓰면?
3. `setInterval`을 `onMounted`에서 시작했으면 어디서 멈춰야 할까?

## 원리 1: 값은 아래로, 사건은 위로
```mermaid
flowchart TB
  P["부모 Lab03<br/>tickets의 주인"]
  C["자식 TicketRow<br/>한 줄 그리기"]
  P -- "props: 값 내려주기<br/>:ticket='ticket'" --> C
  C -- "emit: 사건 알리기<br/>emit('finish', 101)" --> P
```
- **props**: 부모가 자식에게 주는 값이에요. 자식에게는 **읽기 전용**이에요.
- **emit**: 자식이 부모에게 "이런 일이 있었어요"라고 알려요. 값을 바꾸는 건 부모예요.

React에서는 함수를 props로 내려서 `props.onFinish(101)`로 불렀어요. Vue는 `emit('finish', 101)`로 이름을 외치고, 부모가 `@finish="..."`로 들어요.

이렇게 나누는 이유는 추적 때문이에요. 값이 이상할 때 **그 값을 가진 부모 하나**만 보면 돼요.

## 원리 2: props 안의 객체는 막아 주지 않는다
```js
props.ticket = 다른것          // 경고가 나고 안 바뀜
props.ticket.status = '완료'   // 바뀌어 버림!
```
props로 받은 객체는 부모의 객체와 **같은 것**이에요. Vue는 겉만 막고 속은 못 막아요. 기존 코드에서 "누가 이 값을 바꿨지?"를 못 찾겠으면, 자식이 props 객체 속을 고치고 있지 않은지 보세요.

## 원리 3: v-model은 props와 emit을 줄여 쓴 것
```html
<SearchBox v-model="keyword" />
<!-- 위는 아래와 같아요 -->
<SearchBox :modelValue="keyword" @update:modelValue="(v) => (keyword = v)" />
```
받는 쪽은 두 가지 모양이 있어요. Vue 3.4부터 `defineModel`이 생겨서, **그 전에 만든 코드는 왼쪽 모양**이에요.

| 3.4 전부터 쓰던 모양 | 3.4 이후 짧은 모양 |
|---|---|
| `defineProps(['modelValue'])` + `defineEmits(['update:modelValue'])` | `const model = defineModel()` |
| `:value="modelValue"` + `@input="emit('update:modelValue', $event.target.value)"` | `v-model="model"` |

`v-model:title="..."`처럼 이름이 붙으면 `modelValue` 대신 `title`과 `update:title`을 써요.

## 원리 4: 컴포넌트의 일생
```mermaid
flowchart LR
  A["setup 실행<br/>아직 DOM 없음"] --> B["화면에 붙음"]
  B --> C["onMounted<br/>목록 조회, DOM 사용"]
  C --> D["값이 바뀌면<br/>onUpdated"]
  D --> D
  C --> E["화면에서 빠짐"]
  D --> E
  E --> F["onUnmounted<br/>타이머·이벤트 정리"]
```
- `onMounted`: 화면이 붙은 뒤 한 번. 목록 조회를 여기서 많이 해요.
- `onUnmounted`: 화면이 없어질 때. `onMounted`에서 시작한 타이머나 `window` 이벤트를 여기서 꺼요. 안 끄면 화면을 나가도 계속 돌아요.
- 훅은 `setup`이 실행되는 동안 등록해야 해요. `setTimeout`이나 `await` 뒤 다른 함수에서 부르면 안 붙어요.

React의 `useEffect(() => { 시작; return 정리 }, [])`를 두 함수로 나눈 거라고 보면 돼요.

## 해설: 문법 표
| 문법 | 뜻 |
|---|---|
| `defineProps({ ticket: { type: Object, required: true } })` | 받을 값 선언. import 없이 씀 |
| `defineEmits(['finish'])` | 알릴 사건 선언 |
| `<TicketRow :ticket="t" @finish="fn" />` | 부모가 값을 주고 사건을 들음 |
| `<slot />` | 부모가 태그 사이에 넣은 내용이 들어갈 자리. React의 `children` |
| `<slot name="actions" />` ↔ `<template #actions>` | 이름 붙은 자리 |
| `<slot>기본</slot>` | 부모가 안 넣으면 `기본`이 보임 |

- 템플릿에서는 `props.` 없이 `ticket`으로 바로 써요. script에서는 `props.ticket`이에요.
- `maxCount`로 선언한 props를 부모가 `max-count`로 넘겨도 같은 거예요.
- 부모가 준 `class`나 `@click`을 자식이 선언하지 않았으면, 자식의 맨 바깥 태그에 자동으로 붙어요.

## 따라치기
`@/`는 `src/`를 뜻해요. `vite.config.js`에 이미 설정돼 있어요.

### 1. 한 줄 컴포넌트 `src/components/TicketRow.vue`
```html
<script setup>
const props = defineProps({
  ticket: { type: Object, required: true },
})
const emit = defineEmits(['finish'])

function onClick() {
  // props.ticket.status = '완료' 처럼 직접 고치지 않고, 부모에게 알리기만 해요
  emit('finish', props.ticket.id)
}
</script>

<template>
  <li>
    {{ ticket.title }} ({{ ticket.requester }}) - {{ ticket.status }}
    <button v-if="ticket.status !== '완료'" @click="onClick">완료 처리</button>
  </li>
</template>
```

### 2. 검색창 `src/components/SearchBox.vue`
기존 코드에서 만날 확률이 높은 **예전 모양**으로 써 봐요.
```html
<script setup>
// 부모의 v-model="keyword"가 modelValue로 들어와요
defineProps({
  modelValue: { type: String, default: '' },
})
const emit = defineEmits(['update:modelValue'])
</script>

<template>
  <input
    :value="modelValue"
    placeholder="제목 검색"
    @input="emit('update:modelValue', $event.target.value)"
  />
</template>
```

### 3. 틀만 있는 카드 `src/components/BaseCard.vue`
```html
<script setup>
defineProps({
  title: { type: String, required: true },
})
</script>

<template>
  <section class="card">
    <h2>{{ title }}</h2>
    <!-- 이름 없는 자리: 부모가 넣은 내용 -->
    <slot />
    <!-- 이름 있는 자리: 안 넣으면 기본 문구 -->
    <footer>
      <slot name="footer">안내 없음</slot>
    </footer>
  </section>
</template>

<style scoped>
.card {
  border: 1px solid #ccc;
  padding: 16px;
}
</style>
```

### 4. 부모 화면 `src/lab/Lab03.vue`
```html
<script setup>
import { computed, onMounted, onUnmounted, ref } from 'vue'
import BaseCard from '@/components/BaseCard.vue'
import SearchBox from '@/components/SearchBox.vue'
import TicketRow from '@/components/TicketRow.vue'

const tickets = ref([
  { id: 101, title: '로그인이 안 돼요', requester: '영업팀', status: '접수' },
  { id: 102, title: '엑셀 다운로드 컬럼 추가', requester: '회계팀', status: '처리중' },
  { id: 103, title: '비밀번호 초기화', requester: '인사팀', status: '완료' },
])
const keyword = ref('')
const filtered = computed(() => tickets.value.filter((t) => t.title.includes(keyword.value)))

// 값의 주인인 부모가 바꿔요
function finish(id) {
  const ticket = tickets.value.find((t) => t.id === id)
  ticket.status = '완료'
}

// 화면이 떠 있는 동안만 도는 시계
const now = ref(new Date())
let timerId
onMounted(() => {
  timerId = setInterval(() => {
    now.value = new Date()
  }, 1000)
})
onUnmounted(() => {
  clearInterval(timerId) // 지우면 화면을 나가도 계속 돌아요
})
</script>

<template>
  <BaseCard title="요청 접수 목록">
    <SearchBox v-model="keyword" />
    <ul>
      <TicketRow v-for="ticket in filtered" :key="ticket.id" :ticket="ticket" @finish="finish" />
    </ul>
    <template #footer>현재 시각 {{ now.toLocaleTimeString() }}</template>
  </BaseCard>
</template>
```
`App.vue`의 import를 `./lab/Lab03.vue`로 바꿔요.

### 5. 확인
| 해 볼 것 | 보여야 하는 것 |
|---|---|
| 검색창에 `엑셀` | 1줄만 남음. 한글은 치는 도중에도 바로 반영됨(`@input`을 직접 써서) |
| 완료 처리 | 그 줄이 완료로 바뀜 |
| 아래쪽 시각 | 1초마다 바뀜 |

"완료 처리"를 눌렀을 때의 길을 코드에서 손가락으로 따라가 보세요.
`TicketRow의 @click` → `onClick` → `emit('finish')` → `Lab03의 @finish` → `finish(id)` → `tickets` 변경 → 화면

## 직접 해보기 (30분)

### 과제 1. 요청 등록 폼
제목을 쓰고 "등록"을 누르면 목록 맨 위에 추가돼요. `src/components/TicketForm.vue`의 TODO를 채우고 `Lab03.vue`에 연결하세요.

```html
<script setup>
import { ref } from 'vue'

// TODO: 'add' 사건 선언

const title = ref('')

function submit() {
  // TODO: title을 담아 부모에게 'add'를 알리고, 입력창 비우기
}
</script>

<template>
  <form @submit.prevent="submit">
    <input v-model.trim="title" placeholder="요청 제목" />
    <button :disabled="title === ''">등록</button>
  </form>
</template>
```

**순서**
1. `TicketForm`에서 `add`를 알리기
2. `Lab03`에 import하고 `<SearchBox>` 위에 놓기
3. `Lab03`에 `addTicket(title)` 만들기. 새 줄은 `requester: '나'`, `status: '접수'`

**힌트**
- 자식은 목록을 몰라요. 제목만 넘기고, id를 만들고 배열에 넣는 건 부모가 해요.
- 새 id는 `Math.max(...tickets.value.map((t) => t.id)) + 1`, 맨 앞 추가는 `unshift`.

**확인**: `프린터 고장`을 등록하면 맨 위에 `프린터 고장 (나) - 접수`가 생기고 입력창이 비어요.

<details><summary>정답 보기</summary>

`TicketForm.vue`의 script
```js
const emit = defineEmits(['add'])

const title = ref('')

function submit() {
  emit('add', title.value)
  title.value = ''
}
```
`Lab03.vue`의 script에 추가
```js
import TicketForm from '@/components/TicketForm.vue'

function addTicket(title) {
  const id = Math.max(...tickets.value.map((t) => t.id)) + 1
  tickets.value.unshift({ id, title, requester: '나', status: '접수' })
}
```
`Lab03.vue`의 template, `<SearchBox>` 위에 추가
```html
<TicketForm @add="addTicket" />
```
</details>

### 과제 2. 예전 v-model을 짧게
`SearchBox.vue`를 `defineModel`로 바꿔요. 부모는 고치지 않아요.

**힌트**: 원리 3의 표 오른쪽 칸. script는 한 줄이면 돼요.

**확인**: 검색이 그대로 되면 성공. 단, 한글은 글자가 완성된 뒤에 반영돼요(① "자주 막히는 곳").

<details><summary>정답 보기</summary>

```html
<script setup>
const model = defineModel({ type: String, default: '' })
</script>

<template>
  <input v-model="model" placeholder="제목 검색" />
</template>
```
한글이 치는 즉시 걸러져야 하면 예전 모양이 더 나아요. 비교했으면 원래대로 되돌려 두세요.
</details>

## 자주 막히는 곳
- **자식에서 emit했는데 부모가 반응이 없음**: 이름이 다른지 보세요. `emit('finish')` ↔ `@finish`.
- **`Set operation on key "ticket" failed: target is readonly`**: 자식이 props를 통째로 바꾸려고 한 거예요.
- **`@finish="finish()"`로 쓰니 id가 안 넘어옴**: 괄호를 쓰면 직접 넣은 값만 가요. `@finish="finish"` 또는 `@finish="finish($event)"`로 써요.
- **props를 구조 분해한 값이 안 바뀜**: `const { ticket } = defineProps(...)`는 Vue **3.5부터** 연결이 유지돼요. 3.4 이하 프로젝트에서는 `props.ticket`으로 써요.

## 더 깊이 (선택): 깊은 자식에게 바로 주기
부모에서 3~4단계 아래로 값을 주려면 중간 컴포넌트마다 props를 적어야 해요. 이때 `provide`/`inject`를 써요. React의 Context와 비슷해요.

```js
// 위쪽 컴포넌트
provide('currentUser', user)
// 아래쪽 어디서든
const user = inject('currentUser')
```
기존 코드에서 `inject('이름')`을 만나면, 같은 이름의 `provide`를 전체 검색해서 어디서 오는지 찾아요.

## 체크포인트
- [ ] 건너뛰기 체크 3개에 답할 수 있다
- [ ] 버튼 클릭이 부모의 함수까지 가는 길을 코드에서 짚을 수 있다
- [ ] `modelValue` / `update:modelValue`를 보면 `v-model`용이라는 걸 안다
- [ ] 과제 1~2 완료
- [ ] 커밋: `feat(playground): Vue 컴포넌트 나누기`

## 버전과 링크 (2026-12-28 확인)
Vue 3.5. 연습 화면과 과제 정답은 Chromium에서 눌러 보며 확인했어요.

- Props(한국어): https://ko.vuejs.org/guide/components/props.html
- 컴포넌트 v-model(한국어): https://ko.vuejs.org/guide/components/v-model.html
- 슬롯(한국어): https://ko.vuejs.org/guide/components/slots.html
- 생명주기 훅(한국어): https://ko.vuejs.org/guide/essentials/lifecycle.html

## 학습 기록 틀
- **저장 파일**: `docs/study-log/vue.md` (이어서 쓰기)
- 커밋 메시지 예: `docs: Vue ③ 학습 기록`
```markdown
### ③ 컴포넌트
- props와 emit의 방향 (내 말로):
- v-model이 실제로 하는 일:
- onUnmounted가 필요한 경우:
- 막혔던 점과 해결:
```
