# 모듈 ③ 객체 타입과 구조적 타이핑

## 목표
- `interface`와 `type`으로 객체 모양을 정의할 수 있다
- **구조적 타이핑**이 Java의 방식과 어떻게 다른지 설명할 수 있다
- interface·type·확장 문법을 직접 써 본다

## 건너뛰기 체크
1. `interface A { name: string }`를 선언한 적 없는 객체를 `A` 자리에 넣을 수 있을까?
2. 변수에 담아 넘기면 통과하는데, 객체 리터럴을 바로 넘기면 에러가 나는 경우는?

## 원리: 이름이 아니라 모양을 본다 (구조적 타이핑)

### 예제에 나오는 `HasName`이 뭔가요
설명용으로 만든 **아주 작은 interface**예요. "`name`이라는 string 속성을 가진 것"이라는 뜻이에요.
```ts
interface HasName {
  name: string; // 요구 조건은 딱 하나: name이 string일 것
}

function printName(x: HasName) {
  // "HasName 모양이면 뭐든 받겠다"
  console.log('이름:', x.name);
}
```
이 함수는 **약이든 시럽이든 사용자든, `name`만 있으면** 받을 수 있어야 해요. 이 상황에서 Java와 TS가 어떻게 다르게 판단하는지 보면 구조적 타이핑이 보여요.

### Java는 "이름(선언)"을 본다: 명목적 타이핑
```java
interface HasName { String getName(); }

class Pill implements HasName { ... }   // implements 선언함
class Syrup { String getName() { ... } } // 메서드는 똑같이 있지만 선언 안 함

printName(new Pill());   // ✅ "HasName이라고 선언했으니까"
printName(new Syrup());  // ❌ getName()이 있어도 "HasName이라고 한 적 없으니까"
```
Java 컴파일러는 **"이 클래스가 `implements HasName`이라고 적었나?"** 를 봐요. 내용이 같아도 선언(이름)이 없으면 다른 타입이에요.

### TS는 "모양(구조)"을 본다: 구조적 타이핑
```ts
const tylenol = { id: 1, name: '타이레놀', doseMg: 500 };
const syrup = { name: '시럽', ml: 5 };
const onlyId = { id: 3 };
const wrongType = { name: 123 };

printName(tylenol);   // ✅ name: string 있음 (id, doseMg는 더 있어도 OK)
printName(syrup);     // ✅ name: string 있음
printName(onlyId);    // ❌ Property 'name' is missing ... but required in type 'HasName'
printName(wrongType); // ❌ Types of property 'name' are incompatible. number → string 불가
```
`tylenol`도 `syrup`도 "나는 HasName이다"라고 선언한 적이 없어요. 그래도 통과해요. TS는 넘어온 값을 보고 이렇게 검사하기 때문이에요.

```mermaid
flowchart TD
  A["printName(값)"] --> B{"HasName이 요구하는 속성<br/>name이 값에 있나?"}
  B -->|"없음"| X1["❌ Property 'name' is missing"]
  B -->|"있음"| C{"타입이 맞나?<br/>name이 string인가?"}
  C -->|"아님"| X2["❌ incompatible"]
  C -->|"맞음"| OK["✅ 통과<br/>(다른 속성이 더 있어도 상관없음)"]
```
정리하면 이래요.
1. 타입이 **요구하는 속성이 전부 있고**,
2. 각 속성의 **타입이 맞으면**,
3. **더 가진 속성은 무시**하고 같은 타입으로 인정해요.

그래서 이 프로젝트의 `Medication`(id, name, doseMg …)은 `HasName`을 선언하지 않았어도 `HasName` 자리에 들어가요. 거꾸로는 안 돼요. `HasName` 값에는 `doseMg`가 없을 수 있으니까요.

### 왜 이렇게 만들었나
JS에서는 클래스 없이 `{ ... }`로 객체를 바로 만들어 주고받는 게 기본이에요. 서버에서 받은 JSON, 폼 입력값, 라이브러리가 돌려주는 객체는 전부 "그냥 객체"라서 `implements`를 붙일 방법이 없어요. 모양으로 판단해야 이런 JS 코드에 타입을 입힐 수 있어요.

실무에서는 이게 편해요. 3단계 React에서 서버가 준 JSON을 `Medication` 타입으로 받을 때, 변환 클래스 없이 **모양이 맞으면 바로** 쓸 수 있어요.

### 예외 하나: 객체를 바로 써서 넘기면 "남는 속성"을 잡는다
```ts
printName(syrup);                               // ✅ 변수에 담아 넘김: ml이 남아도 OK
printName({ name: '오메가3', colr: 'yellow' }); // ❌ 'colr' does not exist in type 'HasName'
```
규칙 3번("더 가진 속성은 무시")과 모순 같지만 이유가 있어요. 객체를 그 자리에서 바로 쓴 거라면 그 값은 **이 함수에 넘기려고 만든 것**이에요. 그런데 쓸데없는 속성이 들어 있으면 오타일 가능성이 높아요(`color` → `colr`). 그래서 **객체 리터럴을 바로 넣을 때만** 추가로 검사해요. 이걸 "초과 속성 검사"라고 해요.

> 한 줄 요약: **TS의 타입은 "이런 속성들을 이런 타입으로 가진 것"이라는 조건이고, 조건만 맞으면 어디서 왔든 통과한다.**

## 해설
### interface vs type
둘 다 "이런 모양의 값"을 정의하는 문법이에요. **객체 모양**만 놓고 보면 거의 똑같이 쓸 수 있어요. 차이는 두 가지예요. **무엇까지 표현할 수 있나**, 그리고 **나중에 덧붙일 수 있나**.

#### 1. 생김새
```ts
interface Medication {   // interface: 객체 모양 전용
  id: number;
  name: string;
}

type Medication2 = {     // type: "이름 = 타입". = 뒤에 어떤 타입이든 올 수 있음
  id: number;
  name: string;
};                       // 대입문이라 끝에 ;
```

#### 2. type만 할 수 있는 것: 객체가 아닌 타입에 이름 붙이기
`type`은 "타입에 별명 붙이기"라서 뭐든 돼요. `interface`는 객체 모양만 돼요.
```ts
type MealTiming = 'BEFORE_MEAL' | 'AFTER_MEAL' | 'ANYTIME'; // 리터럴 유니온 (enum 대신, 모듈 ④)
type MaybeMed = Medication | undefined;                     // 유니온
type Formatter = (m: Medication) => string;                 // 함수 모양
type BloodPressure = [number, number];                      // 튜플
```

#### 3. 확장하는 방법
```ts
// interface: extends (Java와 같은 느낌, 여러 개도 가능)
interface Owned { userId: number }
interface OwnedMed extends Medication, Owned { doseMg: number }

// type: & (교차 타입, "모두 만족")
type OwnedMed2 = Medication2 & Owned & { doseMg: number };
```
결과는 같은 모양이라 `OwnedMed` 값을 `OwnedMed2` 변수에 그대로 넣을 수 있어요(구조적 타이핑).

#### 4. interface만 되는 것: 같은 이름으로 다시 쓰면 합쳐짐 (선언 병합)
```ts
interface Settings { alarm: boolean }
interface Settings { sound: string }   // 합쳐져서 { alarm; sound }

type Dup = { a: string };
type Dup = { b: number };              // ❌ Duplicate identifier 'Dup'
```
라이브러리가 정의한 타입에 내 속성을 덧붙일 때 쓰는 기능이에요. 반대로 실수로 같은 이름을 쓰면 **에러 없이 조용히 합쳐지는** 단점도 있어요.

#### 5. 그래서 언제 뭘 쓰나
| 상황 | 쓰는 것 |
|---|---|
| 약·스케줄처럼 객체(도메인 모델) 모양 | `interface` |
| `'BEFORE_MEAL' \| 'AFTER_MEAL'` 같은 선택지, 유니온 | `type` (interface로는 불가) |
| 함수 모양, 튜플, 다른 타입 조합·변형(`Pick`, `Omit`, 모듈 ⑥) | `type` |
| 라이브러리 타입에 속성 덧붙이기 | `interface` |

**이 프로젝트 규칙: 객체는 `interface`, 나머지는 `type`.** 실무에서 가장 흔한 규칙이에요. 어느 쪽이든 한 프로젝트 안에서 일관되게 쓰는 게 더 중요해요. 둘 다 컴파일 후엔 지워져서(모듈 ①) 실행 성능 차이는 없어요.

Java 기준으로 보면 이름 때문에 interface가 익숙해 보여요. 하지만 TS interface는 "구현해야 할 메서드 목록"보다 **"값의 모양 설명서"**에 가까워요. `implements` 없이 모양만 맞으면 통과하는 게 위에서 본 구조적 타이핑이에요.

<details><summary>위 예제를 한 파일로 실행해 보기 (<code>src/03-interface-vs-type.ts</code>, 선택)</summary>

```ts
// ── 1. 생김새: 객체 모양은 둘 다 똑같이 정의 가능 ──
interface Medication {
  id: number;
  name: string;
}
type Medication2 = {
  id: number;
  name: string;
}; // type은 "이름 = 타입" 대입문이라 끝에 ;

// ── 2. type만 되는 것: 객체가 아닌 타입에 이름 붙이기 ──
type MealTiming = 'BEFORE_MEAL' | 'AFTER_MEAL' | 'ANYTIME'; // 리터럴 유니온 (enum 대신)
type MaybeMed = Medication | undefined; // 유니온
type Formatter = (m: Medication) => string; // 함수 모양
type BloodPressure = [number, number]; // 튜플

// ── 3. 확장: interface는 extends, type은 & ──
interface Owned {
  userId: number;
}
interface OwnedMed extends Medication, Owned {
  doseMg: number;
}
type OwnedMed2 = Medication2 & Owned & { doseMg: number }; // & = 모두 만족

// ── 4. interface만 되는 것: 같은 이름이면 합쳐짐(선언 병합) ──
interface Settings {
  alarm: boolean;
}
interface Settings {
  sound: string;
} // Settings = { alarm; sound }
const s: Settings = { alarm: true, sound: 'bell' };
// type Dup = { a: string };
// type Dup = { b: number }; // ❌ Duplicate identifier 'Dup'

const m: OwnedMed = { id: 1, name: '타이레놀', userId: 7, doseMg: 500 };
const m2: OwnedMed2 = m; // 모양이 같으니 서로 대입 가능 (구조적 타이핑)
const fmt: Formatter = (x) => `${x.name}`;
const t: MealTiming = 'AFTER_MEAL';
const bp: BloodPressure = [120, 80];
const none: MaybeMed = undefined;
console.log(fmt(m2), t, bp, none, s);
```
```
타이레놀 AFTER_MEAL [ 120, 80 ] undefined { alarm: true, sound: 'bell' }
```
</details>

### 속성 수식어
- `memo?: string` 선택 속성 → 실제 타입은 `string | undefined`
- `readonly id: number` → 만든 뒤 재할당 불가 (Java의 `final` 필드 느낌, 단 컴파일 때만 검사)

### 인덱스 시그니처: 키를 미리 모르는 객체
```ts
const stock: { [medName: string]: number } = { 타이레놀: 10 }; // "어떤 string 키든 값은 number"
const g = stock['게보린'];   // 타입: number | undefined (noUncheckedIndexedAccess)
console.log(g, g ?? 0);     // undefined 0
```
- `[medName: string]: number`의 `medName`은 설명용 이름일 뿐이에요(아무 이름이나 OK). `Record<string, number>`와 같은 뜻이에요(모듈 ⑤⑥).
- **없는 키를 읽으면 에러가 아니라 `undefined`** 가 나와요(Java `Map.get`이 null을 주는 것과 같아요). 그래서 tsconfig의 `noUncheckedIndexedAccess`가 결과 타입에 `| undefined`를 붙여 확인을 강제해요.
- 키가 있는지 확인: `'게보린' in stock`, 키 목록: `Object.keys(stock)`.
- 키가 정해져 있으면(`'MON' | 'TUE' ...`) 인덱스 시그니처 대신 `Record<Weekday, number>`처럼 좁혀요. 그러면 빠진 키도 잡아 줘요.

### 이름 짓기 관례
| 대상 | 규칙 | 예 |
|---|---|---|
| interface, type | PascalCase | `Medication`, `DoseSchedule` |
| 변수, 함수, 속성 | camelCase | `doseMg`, `printName` |
| 바뀌지 않는 설정 상수 | UPPER_SNAKE_CASE | `MAX_NAME_LENGTH` |
| 리터럴 값(서버와 맞출 값) | UPPER_SNAKE_CASE 문자열 | `'AFTER_MEAL'` |
| 파일 | kebab-case 또는 camelCase, 프로젝트 안에서 통일 | `medication.ts` |

- C#처럼 `IMedication`(I 접두사)은 TS에서는 쓰지 않는 게 관례예요.
- DB 컬럼은 `dose_mg`(snake_case)라 이름이 달라요. 변환은 백엔드 단계에서 JSON 직렬화가 맡아요.

### 날짜는 문자열로
이 프로젝트 타입에서 날짜·시각은 `Date`가 아니라 **문자열**로 둬요.
- 날짜만: `'2026-12-22'` (`YYYY-MM-DD`), 시각만: `'08:00'` (`HH:mm`)
- 날짜+시각: ISO 형식 `'2026-12-22T08:00:00+09:00'`
- 이유: 서버와 JSON으로 주고받으면 `Date`는 어차피 문자열이 돼요(`JSON.stringify`). 타입을 `Date`로 두면 실제로는 문자열이 들어와 있는데 타입만 Date인 거짓말이 생겨요. 계산이 필요할 때만 `new Date(문자열)`로 바꿔 써요.
- 같은 형식의 문자열은 **사전 순 비교가 시간 순 비교**예요(`'08:00' < '13:00'`). 모듈 ②의 과제가 이걸 써요.

## 따라치기 `src/03-object-types.ts`
```ts
// ── 1. interface: 객체의 "모양"에 이름 붙이기 ──
interface Medication {
  readonly id: number; // readonly: 만든 뒤엔 못 바꿈
  name: string;
  doseMg: number;
  memo?: string; // ?: 있어도 되고 없어도 됨
}

// ── 2. type 별칭: 같은 일을 type으로도 ──
type Dose = {
  medicationId: number;
  time: string; // 'HH:mm'
};

const tylenol: Medication = { id: 1, name: '타이레놀', doseMg: 500 };
// tylenol.id = 2;   // ❌ readonly
tylenol.memo = '두통 있을 때'; // ✅ 선택 속성은 나중에 넣어도 됨

// ── 3. 구조적 타이핑: 이름이 아니라 "모양"이 맞으면 통과 ──
interface HasName {
  name: string;
}
function printName(x: HasName) {
  console.log('이름:', x.name);
}
printName(tylenol); // Medication은 HasName을 선언한 적 없지만 name이 있어서 OK

const fromForm = { name: '오메가3', color: 'yellow' };
printName(fromForm); // 남는 속성(color)이 있어도 OK

// ── 4. 단, 객체 리터럴을 바로 넣으면 "남는 속성"을 오타로 의심해요 ──
// printName({ name: '오메가3', colr: 'yellow' }); // ❌ colr은 HasName에 없음

// ── 5. 확장: interface는 extends, type은 & ──
interface ScheduledMedication extends Medication {
  times: string[];
}
type DoseWithMed = Dose & { medName: string };

const omega: ScheduledMedication = { id: 2, name: '오메가3', doseMg: 1000, times: ['08:00'] };
const d: DoseWithMed = { medicationId: 2, time: '08:00', medName: omega.name };

// ── 6. 함수 타입과 인덱스 시그니처 ──
type Formatter = (m: Medication) => string;
const short: Formatter = (m) => `${m.name} ${m.doseMg}mg`; // m은 추론됨

const stock: { [medName: string]: number } = { 타이레놀: 10, 오메가3: 30 };

console.log(short(omega), d, stock['타이레놀']);
```
```bash
node src/03-object-types.ts
npm run check
```
실행 결과:
```
이름: 타이레놀
이름: 오메가3
오메가3 1000mg { medicationId: 2, time: '08:00', medName: '오메가3' } 10
```
`// ❌` 줄 두 개도 하나씩 풀어 에러를 확인해요. 특히 `colr` 줄과 `printName(fromForm)` 줄의 차이(리터럴 직접 vs 변수)를 꼭 비교해 보세요.

### 더 깊이 (선택 실습 `src/03-deeper.ts`)
```ts
// ── 1. 객체는 "참조"로 전달돼요: readonly는 얕고, const는 변수만 고정 ──
interface Schedule {
  readonly times: string[]; // times 변수(속성)를 다른 배열로 바꾸는 것만 막음
}
const sch: Schedule = { times: ['08:00'] };
sch.times.push('20:00'); // 배열 내용 변경은 막지 못함
// sch.times = []; // ❌ 속성 재할당은 readonly로 막힘
console.log('1.', sch.times); // [ '08:00', '20:00' ]

interface FrozenSchedule {
  readonly times: readonly string[]; // 배열 내용까지 막으려면 readonly 배열
}
const frozen: FrozenSchedule = { times: ['08:00'] };
// frozen.times.push('20:00'); // ❌ readonly string[]에는 push가 없음
console.log('1.', frozen.times.length);

// ── 2. 선택 속성 ?: "없음"과 "undefined를 넣음"은 실행 결과가 달라요 ──
interface Med {
  name: string;
  memo?: string;
}
const a: Med = { name: '타이레놀' }; // memo 키가 아예 없음
const b: Med = { name: '타이레놀', memo: undefined }; // 키는 있고 값이 undefined
console.log('2.', 'memo' in a, 'memo' in b, JSON.stringify(a), JSON.stringify(b));

// ── 3. interface에 메서드 모양도 적을 수 있어요 ──
interface Formatter {
  format(m: Med): string; // 메서드 문법
  prefix: string;
}
const f: Formatter = {
  prefix: '💊',
  format(m) {
    return `${this.prefix} ${m.name}`; // this = 이 객체
  },
};
console.log('3.', f.format(a));

// ── 4. class도 있지만, 데이터 모양에는 interface + 객체 리터럴을 써요 ──
class MedClass {
  name: string;
  constructor(name: string) {
    this.name = name;
  }
}
const c: Med = new MedClass('오메가3'); // 클래스 인스턴스도 모양만 맞으면 Med로 통과(구조적 타이핑)
console.log('4.', c.name, c instanceof MedClass, JSON.stringify(c));
```
```
1. [ '08:00', '20:00' ]
1. 1
2. false true {"name":"타이레놀"} {"name":"타이레놀"}
3. 💊 타이레놀
4. 오메가3 true {"name":"오메가3"}
```
| 번호 | 알 수 있는 것 |
|---|---|
| 1 | 객체·배열은 **참조**로 다뤄져요(Java와 같아요). `readonly times`는 "다른 배열로 바꾸기"만 막고 **안의 내용**은 못 막아요. 내용까지 막으려면 `readonly string[]` |
| 2 | `memo?`인 속성은 "키가 아예 없음"과 "키에 undefined"가 둘 다 허용돼요. 실행해 보면 `'memo' in` 결과가 달라요. JSON으로 보내면 undefined 속성은 빠져서 결과는 같아요 |
| 3 | interface에 **메서드 모양**(`format(m: Med): string`)도 적을 수 있어요. 구현 안의 `this`는 그 객체예요 |
| 4 | TS에도 `class`가 있어요. 클래스 인스턴스도 모양이 맞으면 interface 자리에 들어가요(구조적 타이핑). 하지만 서버와 주고받는 **데이터**는 JSON이 되면 클래스 정보가 사라지니, 이 프로젝트는 데이터 모양은 interface + 객체 리터럴로 써요. 클래스는 `ApiError` 같은 에러 타입(모듈 ⑧)에만 써요 |

## 직접 해보기: 약 타입 연습 (`src/03-medication-draft.ts`)
오늘 배운 문법을 손에 익히는 연습이에요. 어떤 필드가 필요한지는 3단계 화면·DB 설계(`docs/3-design`)에서 정하니까, 여기서는 **문법만** 써 보면 돼요.
- `interface Medication`을 만들고 필수 속성, 선택 속성(`?`), `readonly` 속성을 각각 하나 이상 넣기
- `extends`로 확장한 interface 하나, `type`으로 만든 유니온이나 함수 타입 하나
- 약 2개를 만들어 `console.log` 하고 `npm run check` 통과시키기

## 자주 막히는 곳
- **`Object literal may only specify known properties`**: 초과 속성 검사예요. 오타인지, 타입 정의에 속성을 추가해야 하는지 판단해요.
- **`Property 'memo' is missing`**: 선택 속성으로 하고 싶으면 `memo?:`처럼 `?`를 붙여요.
- **`Cannot assign to 'id' because it is a read-only property`**: `readonly`를 의도대로 지킨 거예요. 바꾼 새 객체를 만들어요: `{ ...med, name: '새 이름' }`.

## 체크포인트
- [ ] 위 실행 결과가 똑같이 나오고 `npm run check` 통과
- [ ] "구조적 타이핑"을 Java와 비교해 한두 문장으로 설명할 수 있다
- [ ] 약 타입 연습을 커밋했다 (`feat(playground): 객체 타입 연습`)

## 링크 (2026-12-17 확인, TypeScript 7.0.2)
- 핸드북 Object Types: https://www.typescriptlang.org/docs/handbook/2/objects.html
- 핸드북 Type Compatibility(구조적 타이핑): https://www.typescriptlang.org/docs/handbook/type-compatibility.html
- interface와 type 차이(핸드북): https://www.typescriptlang.org/docs/handbook/2/everyday-types.html#differences-between-type-aliases-and-interfaces

## 학습 기록 틀
- **저장 파일**: `docs/study-log/2-typescript.md`
- **파일 안 제목**: `### ③ 객체 타입과 구조적 타이핑`
- 커밋 메시지 예: `docs: 2단계 ③ 학습 기록`
```markdown
### ③ 객체 타입과 구조적 타이핑
- 구조적 타이핑을 Java와 비교해 내 말로:
- interface와 type을 어떻게 나눠 쓰는지 (내 말로):
- 막혔던 점과 해결:
```
