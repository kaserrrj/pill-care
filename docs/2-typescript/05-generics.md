# 모듈 ⑤ 제네릭

## 목표
- 제네릭 함수와 제네릭 타입을 만들 수 있다
- `extends`로 제약을 걸고, `keyof`로 객체 키를 타입으로 다룰 수 있다
- 앱 전체에서 쓸 `ApiResponse<T>`와 `groupBy`를 만든다

## 건너뛰기 체크
1. `function first(list: any[])`와 `function first<T>(list: T[])`의 결과 타입은 각각?
2. `<T extends { id: number }>`는 무슨 뜻?

## 원리: 타입을 매개변수로 받는 함수
```mermaid
flowchart LR
  A["first#lt;T#gt;(list: T[]): T | undefined"] --> B["first(['08:00'])"]
  A --> C["first([500])"]
  B -->|"인자를 보고 T = string 추론"| D["string | undefined"]
  C -->|"T = number"| E["number | undefined"]
```
- 값 매개변수처럼 **타입 매개변수 `T`** 를 두고, 부를 때 정해지게 해요. 대부분 인자를 보고 TS가 추론해서 `first<string>(...)`처럼 적을 일이 드물어요.
- `any`로 받아도 "동작"은 같지만 반환 타입이 `any`가 되어 그 뒤의 실수를 못 잡아요. 제네릭은 **들어온 타입 정보를 끝까지 이어 주는 것**이 목적이에요.
- Java 제네릭과 생각하는 방식은 거의 같아요. 차이는: 원시 타입도 그대로 `T`가 되고(`List<Integer>` 같은 박싱 없음), 메서드 호출 때 추론이 훨씬 적극적이에요. 실행 때 지워지는 것도 같아요.

## 해설
| 문법 | 뜻 | Java로 치면 |
|---|---|---|
| `function f<T>(x: T): T` | 제네릭 함수 | `<T> T f(T x)` |
| `type Box<T> = { value: T }` | 제네릭 타입 | `class Box<T>` |
| `<T extends { id: number }>` | T는 최소한 `id: number`를 가져야 | `<T extends HasId>` (단, 구조로 판단) |
| `keyof T` | T의 키 이름들의 유니온 | (해당 없음) |
| `T[K]` | T에서 키 K의 값 타입 | (해당 없음) |
| `Record<string, T>` | 키가 string, 값이 T인 객체 | `Map<String, T>` 느낌 |

### 원리 2: T는 어떻게 정해지나 (추론 과정)
```mermaid
flowchart TD
  A["pair#lt;T#gt;(a: T, b: T) 호출"] --> B{"T를 직접 적었나?<br/>pair#lt;string#gt;(...)"}
  B -->|"예"| C["적은 타입 사용"]
  B -->|"아니오"| D["인자를 왼쪽부터 보며 후보 수집<br/>'08:00' → string"]
  D --> E{"모든 인자가 후보에 맞나?"}
  E -->|"예"| F["T = string 확정"]
  E -->|"아니오 (20은 number)"| G["❌ 에러<br/>섞고 싶으면 #lt;string #124; number#gt; 직접 지정"]
  C --> H["반환 타입에 T를 채워 넣음<br/>[string, string]"]
  F --> H
```
- 대부분은 인자를 보고 TS가 알아서 정해요. 인자로 알 수 없을 때(빈 배열 `first([])`, 반환에만 T가 나오는 경우)만 `<타입>`을 직접 적어요.
- 이미 쓰고 있던 `string[]`(= `Array<string>`), `Promise<number>`, `Map<string, number>`도 전부 제네릭 타입이에요. Java의 `List<String>`, `CompletableFuture<Integer>`와 같은 자리예요.
- `<T = string>`처럼 **기본 타입**을 줄 수 있어요. 안 적으면 그 타입이 들어가요.

### 언제 제네릭을 쓰나
- **같은 로직인데 다루는 타입만 다를 때**: 목록에서 찾기, 묶기, API 응답 껍데기, 상태 보관함. → 제네릭
- 타입이 하나로 정해져 있으면 제네릭이 필요 없어요. `function totalMg(meds: Medication[])`처럼 그냥 써요. "나중에 쓸지도 몰라서" 미리 제네릭으로 만들면 읽기만 어려워져요.
- `T`가 매개변수 한 곳에만 나오고 반환이나 다른 매개변수와 연결되지 않으면 제네릭일 이유가 없는 경우가 많아요. 제네릭은 **"들어온 타입과 나가는 타입을 연결"** 할 때 쓰는 거예요.

### 실행 때는 T가 없다
타입은 실행 때 지워지니까(모듈 ①) 함수 안에서 `new T()`나 "T가 무슨 타입인지 확인"은 못 해요(Java의 타입 소거와 같은 제약). 실행 중에 구분이 필요하면 값을 직접 넘기거나(`keyOf` 콜백처럼) 판별 필드를 둬요.

`ApiResponse<T>`처럼 **제네릭 + 판별 유니온**을 같이 쓰면, 성공이면 `data`, 실패면 `error`만 쓰게 강제할 수 있어요. 4단계 React에서 서버 응답을 다룰 때 그대로 써요.

## 따라치기 `src/05-generics.ts`
```ts
// ── 1. 왜 제네릭? any로 받으면 타입 정보가 사라져요 ──
function firstAny(list: any[]) {
  return list[0]; // 반환이 any → 이후 실수를 못 잡음
}
const a = firstAny(['08:00']);
console.log('1. firstAny:', a); // 1. firstAny: 08:00  (마우스를 올리면 a: any)

// <T>: "부를 때 정해지는 타입 자리"
function first<T>(list: T[]): T | undefined {
  return list[0];
}
const t = first(['08:00', '13:00']); // T = string 으로 추론 → string | undefined
const n = first([500, 1000]); // T = number
const none = first<number>([]); // 직접 지정도 가능. 빈 배열이면 undefined
console.log('1. first:', t, n, none); // 1. first: 08:00 500 undefined

// ── 2. 제네릭 타입: API 응답 껍데기 하나로 여러 데이터 ──
type ApiResponse<T> = { ok: true; data: T } | { ok: false; error: string };

interface Medication {
  id: number;
  name: string;
}
const res: ApiResponse<Medication[]> = { ok: true, data: [{ id: 1, name: '타이레놀' }] };
const failRes: ApiResponse<Medication[]> = { ok: false, error: '서버 오류' };
for (const r of [res, failRes]) {
  if (r.ok) {
    console.log('2. 성공, 약 개수:', r.data.length); // ok로 좁혀서 data 사용
  } else {
    console.log('2. 실패:', r.error); // 여기선 error만 있음
  }
}
// 2. 성공, 약 개수: 1
// 2. 실패: 서버 오류

// ── 3. 제약(extends): "최소한 이건 가진 T" ──
function findById<T extends { id: number }>(list: T[], id: number): T | undefined {
  return list.find((x) => x.id === id);
}
// findById(['a'], 1);   // ❌ string에는 id가 없음
const meds = res.ok ? res.data : [];
console.log('3. findById:', findById(meds, 1)?.name, findById(meds, 99)); // 3. findById: 타이레놀 undefined

// ── 4. keyof: 객체 키 이름들의 유니온 ──
type MedKey = keyof Medication; // 'id' | 'name'
const key: MedKey = 'name';
// const badKey: MedKey = 'dose'; // ❌ Medication에 없는 키

function pluck<T, K extends keyof T>(list: T[], k: K): T[K][] {
  return list.map((x) => x[k]); // T[K]: T에서 키 K의 값 타입
}

const records = [
  { date: '2026-12-21', medId: 1 },
  { date: '2026-12-21', medId: 2 },
  { date: '2026-12-22', medId: 1 },
];
console.log('4. keyof:', key, pluck(records, 'medId'), pluck(records, 'date'));
// 4. keyof: name [ 1, 2, 1 ] [ '2026-12-21', '2026-12-21', '2026-12-22' ]

// ── 5. 직접 만드는 유용한 함수: 날짜별로 묶기 ──
function groupBy<T>(list: T[], keyOf: (item: T) => string): Record<string, T[]> {
  const out: Record<string, T[]> = {};
  for (const item of list) {
    const k = keyOf(item);
    (out[k] ??= []).push(item); // ??= : 없으면 빈 배열을 넣고 push
  }
  return out;
}

const byDate = groupBy(records, (r) => r.date);
console.log('5. groupBy:', byDate);
// 5. groupBy: {
//   '2026-12-21': [
//     { date: '2026-12-21', medId: 1 },
//     { date: '2026-12-21', medId: 2 }
//   ],
//   '2026-12-22': [ { date: '2026-12-22', medId: 1 } ]
// }
console.log('5. 12/21 개수:', byDate['2026-12-21']?.length); // 5. 12/21 개수: 2
```
```bash
node src/05-generics.ts
npm run check
```
실행 결과:
```
1. firstAny: 08:00
1. first: 08:00 500 undefined
2. 성공, 약 개수: 1
2. 실패: 서버 오류
3. findById: 타이레놀 undefined
4. keyof: name [ 1, 2, 1 ] [ '2026-12-21', '2026-12-21', '2026-12-22' ]
5. groupBy: {
  '2026-12-21': [
    { date: '2026-12-21', medId: 1 },
    { date: '2026-12-21', medId: 2 }
  ],
  '2026-12-22': [ { date: '2026-12-22', medId: 1 } ]
}
5. 12/21 개수: 2
```
항목마다 `console.log`가 있어서 번호(1~5)로 결과를 맞춰 볼 수 있어요. 주석의 예상 출력과 비교해 보세요. `a`, `t`, `n`, `byDate`, `pluck(records, 'medId')`에 마우스를 올려 추론된 타입을 확인해요. `pluck(records, 'medID')`처럼 키를 틀리게 쓰면 어떻게 되는지도 해 봐요.

### 더 깊이 (선택 실습 `src/05-deeper.ts`)
```ts
// ── 1. 이미 쓰고 있던 제네릭들 ──
const times: Array<string> = ['08:00']; // string[] 과 같은 것
const later: Promise<number> = Promise.resolve(3); // 모듈 ⑦⑧의 Promise<T>
const stock: Map<string, number> = new Map([['타이레놀', 10]]); // Java Map<K, V>와 같은 모양
console.log('1.', times, await later, stock.get('타이레놀'));

// ── 2. 추론은 "인자 여러 개를 보고 공통 타입"을 찾아요 ──
function pair<T>(a: T, b: T): [T, T] {
  return [a, b];
}
const p1 = pair('08:00', '20:00'); // T = string
const p2 = pair<string | number>('08:00', 20); // 섞으려면 직접 지정
// const p3 = pair('08:00', 20); // ❌ 첫 인자로 T = string이 정해져서 20은 안 됨
console.log('2.', p1, p2);

// ── 3. 기본 타입 매개변수: <T = 기본값> ──
interface Page<T = string> {
  items: T[];
  total: number;
}
const names: Page = { items: ['타이레놀'], total: 1 }; // T 생략 → string
const counts: Page<number> = { items: [1, 2], total: 2 };
console.log('3.', names.items, counts.total);

// ── 4. 제네릭 interface로 "저장소" 모양 정의 (8단계 서버/로컬 모드의 뼈대) ──
interface Repository<T extends { id: number }> {
  findAll(): Promise<T[]>;
  findById(id: number): Promise<T | undefined>;
  save(item: T): Promise<void>;
}

interface Medication {
  id: number;
  name: string;
}

// 메모리에 저장하는 구현 하나 (같은 interface로 서버 구현, SQLite 구현도 만들 수 있음)
function memoryRepository<T extends { id: number }>(): Repository<T> {
  const items = new Map<number, T>();
  return {
    async findAll() {
      return [...items.values()];
    },
    async findById(id) {
      return items.get(id);
    },
    async save(item) {
      items.set(item.id, item);
    },
  };
}

const medRepo = memoryRepository<Medication>();
await medRepo.save({ id: 1, name: '타이레놀' });
await medRepo.save({ id: 2, name: '오메가3' });
console.log('4.', (await medRepo.findAll()).length, (await medRepo.findById(2))?.name);
```
```
1. [ '08:00' ] 3 10
2. [ '08:00', '20:00' ] [ '08:00', 20 ]
3. [ '타이레놀' ] 2
4. 2 오메가3
```
4번 `Repository<T>`가 이 단계에서 제일 중요한 그림이에요. **"저장소가 할 수 있는 일"을 제네릭 interface로 정해 두고, 구현은 갈아 끼우는** 구조예요. Spring의 `JpaRepository<T, ID>`와 같은 발상이에요. 8단계 앱의 서버 모드(API 호출) / 로컬 모드(SQLite)가 바로 이 interface 하나에 구현 두 개로 만들어져요.

## 직접 해보기
- `function countBy<T>(list: T[], keyOf: (item: T) => string): Record<string, number>`: 키별 개수 세기. 복용 기록을 시간대(`'08'`, `'13'`…)별로 세는 데 써 봐요.
- `function sortBy<T>(list: T[], key: keyof T): T[]`: 원본을 바꾸지 않고 정렬된 새 배열을 돌려주기(`[...list].sort(...)`). 값이 number/string일 때만 생각해도 돼요.
- `ApiResponse<T>`를 받아서 성공이면 data, 실패면 기본값을 돌려주는 `function unwrapOr<T>(res: ApiResponse<T>, fallback: T): T`

## 자주 막히는 곳
- **`Type 'string' is not assignable to type '{ id: number; }'`**: `extends` 제약을 어긴 거예요. 넘긴 값에 요구한 속성이 있는지 봐요.
- **`T`인데 `.length`나 `.id`를 못 씀**: 아무 제약 없는 `T`는 "아무 타입"이라 속성을 몰라요. 필요한 속성을 `extends`로 요구해요.
- **화살표 함수 제네릭**: `const f = <T,>(x: T) => x;` 형태도 있어요(React의 `.tsx`에서는 `<T,>`처럼 쉼표가 필요할 때가 있어요).

## 체크포인트
- [ ] 위 실행 결과가 똑같이 나오고 `npm run check` 통과
- [ ] `any` 대신 제네릭을 쓰는 이유를 한 문장으로 말할 수 있다
- [ ] 직접 해보기 3개 중 2개 이상 커밋 (`feat(playground): 제네릭 연습`)

## 링크 (2026-12-17 확인, TypeScript 7.0.2)
- 핸드북 Generics: https://www.typescriptlang.org/docs/handbook/2/generics.html
- 핸드북 Keyof Type Operator: https://www.typescriptlang.org/docs/handbook/2/keyof-types.html
- 핸드북 Indexed Access Types (`T[K]`): https://www.typescriptlang.org/docs/handbook/2/indexed-access-types.html

## 학습 기록 틀
- **저장 파일**: `docs/study-log/2-typescript.md`
- **파일 안 제목**: `### ⑤ 제네릭`
- 커밋 메시지 예: `docs: 2단계 ⑤ 학습 기록`
```markdown
### ⑤ 제네릭
- 제네릭을 쓰는 이유 (내 말로):
- Java 제네릭과 같은 점 / 다른 점:
- 막혔던 점과 해결:
```
