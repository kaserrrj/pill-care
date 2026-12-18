# 모듈 ③ 객체 타입과 구조적 타이핑

## 목표
- `interface`와 `type`으로 객체 모양을 정의할 수 있다
- **구조적 타이핑**이 Java의 방식과 어떻게 다른지 설명할 수 있다
- 약(Medication) 타입 초안을 만든다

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
| | `interface` | `type` |
|---|---|---|
| 객체 모양 | ✅ | ✅ |
| 확장 | `extends` | `&` (교차 타입) |
| 유니온(`A \| B`) | ❌ | ✅ (모듈 ④) |
| 같은 이름으로 다시 선언 | 합쳐짐 | 에러 |

실무 감각: **객체 모양은 둘 다 괜찮고, 유니온이 필요하면 `type`**. 이 프로젝트에서는 객체는 `interface`, 그 외는 `type`으로 갈게요. 한 프로젝트 안에서 섞어 쓰는 기준만 일관되면 돼요.

### 속성 수식어
- `memo?: string` 선택 속성 → 실제 타입은 `string | undefined`
- `readonly id: number` → 만든 뒤 재할당 불가 (Java의 `final` 필드 느낌, 단 컴파일 때만 검사)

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

## 직접 해보기: 약 타입 초안 (`src/03-medication-draft.ts`)
앱에 필요한 약 정보를 `interface Medication`으로 직접 설계해 보세요. 정답은 없고, 모듈 ⑥에서 `shared/`로 옮기며 다듬어요.
- 생각할 거리: 이름, 1회 용량(숫자 + 단위?), 1회 몇 정, 메모, 등록일, 복용 시작일·종료일(없을 수도), 식약처 품목 코드(검색으로 등록한 경우만)
- 날짜는 `Date` 대신 `'2026-12-21'` 같은 **문자열**로 두는 걸 추천해요. 서버와 JSON으로 주고받을 때 `Date`는 문자열로 바뀌어 버려요.
- 약 2개를 만들어 `console.log` 하고 `npm run check` 통과시키기

## 자주 막히는 곳
- **`Object literal may only specify known properties`**: 초과 속성 검사예요. 오타인지, 타입 정의에 속성을 추가해야 하는지 판단해요.
- **`Property 'memo' is missing`**: 선택 속성으로 하고 싶으면 `memo?:`처럼 `?`를 붙여요.
- **`Cannot assign to 'id' because it is a read-only property`**: `readonly`를 의도대로 지킨 거예요. 바꾼 새 객체를 만들어요: `{ ...med, name: '새 이름' }`.

## 체크포인트
- [ ] 위 실행 결과가 똑같이 나오고 `npm run check` 통과
- [ ] "구조적 타이핑"을 Java와 비교해 한두 문장으로 설명할 수 있다
- [ ] 약 타입 초안을 커밋했다 (`feat(playground): 약 타입 초안`)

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
- 내 Medication 초안에 넣은 속성과 이유:
- 막혔던 점과 해결:
```
