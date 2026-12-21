# 모듈 ① TS 시작과 실행 환경

> VS Code로 `C:\dev\pill-care`를 열고, 명령은 VS Code 터미널에서 쳐요.

## 목표
- TypeScript가 뭘 해 주는지, 실행될 때 타입이 어떻게 되는지 설명할 수 있다
- `playground/ts` 연습장을 만들고 `.ts` 파일을 실행·타입 검사할 수 있다

## 건너뛰기 체크
1. `tsc`가 타입 에러를 내도 `node`로 실행하면 돌아갈까?
2. `tsconfig.json`의 `strict`는 무엇을 켜는 옵션일까?

둘 다 자신 있게 답하면 따라치기만 하고 넘어가요.

## 원리: 타입은 컴파일 때만 존재한다
```mermaid
flowchart LR
  A["hello.ts<br/>코드 + 타입"] -->|"tsc: 타입 검사"| B{"에러?"}
  B -->|"있음"| C["빨간 줄·에러 목록<br/>(실행 전에 발견)"]
  B -->|"없음"| D["OK"]
  A -->|"node: 타입만 지움"| E["JavaScript<br/>(타입 없음)"]
  E --> F["실행"]
```
- TypeScript = **JavaScript + 타입 표기**. 브라우저와 Node가 실제로 돌리는 건 언제나 JavaScript예요.
- 타입 검사(`tsc`)와 실행(`node`)은 **별개의 길**이에요. 타입 에러가 있어도 타입을 지운 JS는 돌아가요. 그래서 "검사를 통과한 뒤 실행"을 습관으로 만들어야 해요.
- 실행 중에는 타입 정보가 없어요. "이 값이 정말 숫자인지"를 실행 중에 확인하려면 `typeof` 같은 JS 코드를 직접 써야 해요(모듈 ②④에서).

- 그래서 **타입을 값처럼 쓸 수 없어요.** `console.log(Medication)`은 `'Medication' only refers to a type, but is being used as a value here` 에러예요. 실행 중에 `typeof 값`을 찍어 봐도 `'object'`, `'string'` 같은 **JS 기본 분류**만 나오고 `Medication` 같은 TS 타입 이름은 안 나와요.

Java와 비교하면: Java도 제네릭 타입은 컴파일 후 지워지지만(타입 소거), 클래스 정보는 실행 중에도 남아 있죠(`instanceof`, 리플렉션). TS는 **모든** 타입이 지워진다고 생각하면 돼요.

### 원리 2: tsc와 node는 각각 무엇을 하나
```mermaid
flowchart LR
  S["01-hello.ts"] --> P["① 파싱<br/>코드를 구문 트리로"]
  P --> C["② 타입 검사<br/>(tsc만 함)"]
  P --> E["③ 타입 지우기·출력"]
  C -->|"에러 목록"| R1["npm run check 결과"]
  E -->|"tsc: .js 파일로 저장"| R2["dist/01-hello.js"]
  E -->|"node: 메모리에서 바로"| R3["V8이 실행"]
```
- **tsc**는 ①②③을 다 해요. 이번 연습장은 `noEmit`이라 ③의 파일 저장을 꺼 두고 ②만 써요.
- **node**는 ①과 ③만 해요. 타입 표기 자리를 **공백으로 바꿔서** 지우기 때문에 줄·칸 번호가 원본과 같아요. 에러가 나면 `.ts` 파일의 줄 번호가 그대로 맞아요.
- 그래서 둘의 역할은 "검사 담당"(tsc)과 "실행 담당"(node)이에요. 4단계 React에서는 Vite가 node 자리(지우고 실행)를 맡고, 검사는 여전히 tsc가 해요.

### 원리 3: TS가 지켜 주지 못하는 곳
타입 검사는 **코드 안에서** 값이 어떻게 흐르는지만 봐요. 아래 세 곳에서는 "타입은 맞다고 했는데 실제 값은 다른" 일이 생겨요.
```ts
// TS가 막아 주지 못하는 경우들

interface Medication {
  name: string;
  doseMg: number;
}

// 1. 바깥에서 들어온 데이터: 타입을 "믿겠다"고 적었을 뿐, 실제 내용은 검사 안 됨
const json = '{"name":"타이레놀","doseMg":"오백"}'; // 서버가 doseMg를 문자열로 보냄
const med: Medication = JSON.parse(json); // JSON.parse는 any를 돌려줘서 그냥 통과
console.log('1.', med.doseMg * 2); // NaN (컴파일 에러 없음)

// 2. as(타입 단언): "내가 더 잘 알아"라고 검사를 건너뜀
const fake = { name: '오메가3' } as Medication; // doseMg가 없는데 통과
console.log('2.', fake.doseMg); // undefined

// 3. any: 검사를 끄는 타입
const anything: any = 123;
console.log('3.', anything.toUpperCase?.()); // 컴파일 OK, 실행 때 메서드 없음 → undefined
```
```
1. NaN
2. undefined
3. undefined
```
| 구멍 | 왜 생기나 | 대응 |
|---|---|---|
| 바깥 데이터(JSON, 서버 응답, localStorage) | 실행 때 들어오는 값은 컴파일 때 볼 수 없어요 | `unknown`으로 받고 확인(모듈 ②④의 타입 가드), 6단계 이후엔 서버에서 검증 |
| `as` (타입 단언) | "내 말을 믿어"라고 검사를 건너뛰어요 | 거의 쓰지 않아요 |
| `any` | 검사를 꺼요 | 쓰지 않아요 |

**타입은 약속이고, 바깥에서 들어오는 값은 그 약속을 모른다**는 게 핵심이에요. Java는 JSON을 객체로 바꿀 때(Jackson) 타입이 안 맞으면 실행 중에 예외가 나지만, TS는 타입이 지워져서 그런 검사가 자동으로 없어요.

### strict가 켜는 것들
`"strict": true`는 여러 옵션의 묶음이에요. 자주 마주치는 것만:
| 옵션 | 잡아 주는 것 | 에러 예 |
|---|---|---|
| `strictNullChecks` | null·undefined를 다른 타입에 못 넣음 | `'x' is possibly 'null'` |
| `noImplicitAny` | 타입을 못 정한 매개변수를 any로 두지 않음 | `Parameter 'x' implicitly has an 'any' type` |
| `strictFunctionTypes` 등 | 함수·클래스 관련 세부 검사 | |
이 프로젝트에서 보는 null 관련 에러는 대부분 `strictNullChecks` 덕분이에요. Java의 NullPointerException을 컴파일 때 미리 막는 장치예요.

## 해설
### 왜 쓰나
JS는 `med.nmae` 같은 오타나 `'3' * 숫자` 같은 실수를 실행해 봐야 알아요. TS는 코드를 쓰는 순간 편집기에 빨간 줄로 알려 주고, 자동완성도 정확해져요. React·React Native 코드도 전부 TS로 쓸 거라 이 단계가 기초가 돼요.

### 이번 단계의 도구
- `typescript` 패키지 안의 **`tsc`**: 타입 검사기. 이번엔 JS 파일을 만들지 않고 검사만 해요(`noEmit`).
- **`node 파일.ts`**: Node v26은 `.ts`를 바로 실행해요. 타입 표기만 공백으로 지우고 돌리는 방식이라, 지울 수 없는 TS 문법(`enum` 등)은 못 써요. 그래서 tsconfig에 `erasableSyntaxOnly`를 켜서 미리 막아요.

### tsconfig.json 핵심만
| 옵션 | 뜻 |
|---|---|
| `strict` | 엄격한 검사 묶음. `null` 가능성, 암묵적 `any` 등을 잡아요. TS 7부터 기본값이 켜짐이지만 눈에 보이게 적어 둬요 |
| `noUncheckedIndexedAccess` | `arr[0]`이 `undefined`일 수 있다고 봐요(모듈 ②) |
| `noEmit` | JS 파일을 만들지 않고 검사만 |
| `module: nodenext` | Node 방식의 import/export 규칙 사용 |
| `erasableSyntaxOnly` | `node`가 바로 실행할 수 없는 문법을 에러로 |
| `verbatimModuleSyntax` | 타입만 가져올 땐 `import type`을 쓰게 강제(모듈 ⑥) |
| `rewriteRelativeImportExtensions` | `import './a.ts'`처럼 확장자를 붙여 쓰도록 허용 |

## 따라치기
### 1) 연습장 만들기
```bash
cd /c/dev/pill-care
git pull
mkdir -p playground/ts/src
cd playground/ts
```

VS Code에서 `playground/ts/package.json`을 새로 만들어요.
```json
{
  "name": "ts-playground",
  "private": true,
  "type": "module",
  "scripts": {
    "check": "tsc"
  },
  "devDependencies": {
    "@types/node": "^26.0.0",
    "typescript": "^7.0.2"
  }
}
```
- `"type": "module"`: 이 폴더의 `.ts`/`.js`를 ES 모듈(import/export)로 다뤄요.
- `"check": "tsc"`: `npm run check` 하면 타입 검사.

```bash
# 버전은 npm이 최신으로 채워 줘요 (2026-12-17 기준 typescript 7.0.2)
npm install -D typescript@7 @types/node@26
npx tsc -v          # Version 7.x.x
```
> `@types/node`: `console`, `setTimeout` 같은 Node 기능의 타입 정의예요. Node 버전(26)에 맞춰요.

`playground/ts/tsconfig.json`도 만들어요. (`"../../shared/src"`는 모듈 ⑥에서 쓸 자리라 지금은 비어 있어도 괜찮아요.)
```json
{
  "compilerOptions": {
    "target": "esnext",
    "module": "nodenext",
    "types": ["node"],
    "strict": true,
    "noUncheckedIndexedAccess": true,
    "noEmit": true,
    "rewriteRelativeImportExtensions": true,
    "erasableSyntaxOnly": true,
    "verbatimModuleSyntax": true,
    "skipLibCheck": true
  },
  "include": ["src", "../../shared/src"]
}
```
> 이 조합은 Node 공식 문서가 ".ts를 바로 실행할 때" 권하는 설정에 `strict` 등을 더한 거예요.

### 2) 첫 파일 `src/01-hello.ts`
```ts
// 약 이름과 하루 복용 횟수
const medName: string = '타이레놀';
const timesPerDay: number = 3;

function describe(name: string, times: number): string {
  return `${name}은(는) 하루 ${times}번 먹어요.`;
}

console.log(describe(medName, timesPerDay));
```
```bash
node src/01-hello.ts     # 타이레놀은(는) 하루 3번 먹어요.
npm run check            # 아무 말 없으면 통과
```

#### 자주 쓰는 타입 (Java와 대응)
| TS 타입 | 값 예 | Java로 치면 | 메모 |
|---|---|---|---|
| `string` | `'타이레놀'` | `String`, `char` | 글자 하나도 string이에요. 소문자 `string`으로 써요(대문자 `String`은 다른 거라 쓰지 않아요) |
| `number` | `500`, `0.5`, `-1` | `int`, `long`, `double` 전부 | 숫자 타입은 **하나뿐**이에요(내부는 double). 정수는 약 9천조(2^53-1)까지 정확해요 |
| `boolean` | `true`, `false` | `boolean` | |
| `string[]` / `number[]` | `['08:00', '20:00']` | `List<String>`, 배열 | `Array<string>`과 같아요 |
| `[number, number]` | `[120, 80]` | (없음) | 튜플: 길이와 자리별 타입이 고정이에요. 혈압 같은 값에 써요 |
| `{ name: string }` / `interface` | `{ name: '오메가3' }` | DTO 클래스, `record` | 클래스 없이 객체 모양만 정의해요(모듈 ③) |
| `Record<string, number>` | `{ 타이레놀: 10 }` | `Map<String, Integer>` | 키-값 묶음(모듈 ⑤⑥) |
| `null` / `undefined` | | `null` | "없음"이 두 가지예요. 이 프로젝트는 값이 없음을 직접 표시할 때 `null`, 선택 속성(`?`)은 `undefined` |
| `'A' \| 'B'` | `'AFTER_MEAL'` | `enum` | 정해진 문자열만 허용해요(모듈 ④) |
| `void` | | `void` | 함수 반환값 없음 |
| `unknown` | | `Object` 비슷 | "아직 모름". 확인하기 전엔 못 써요(모듈 ②) |
| `any` | | (없음) | 타입 검사를 **끄는** 타입이에요. 쓰지 않아요 |

- 날짜는 `Date` 객체도 있지만, 서버와 JSON으로 주고받을 거라 이 프로젝트는 `'2026-12-21'` 같은 **string**으로 다뤄요(모듈 ③).
- 아주 큰 정수가 필요할 때를 위한 `bigint`(`10n`)도 있지만, 이 앱에서는 쓸 일이 없어요.

#### TypeScript 타입 표기 기본 (`src/01-type-syntax.ts`)
규칙은 하나예요. **이름 뒤에 `: 타입`**. 어디에 붙이는지만 익히면 돼요.

| 붙이는 자리 | 모양 | 예 |
|---|---|---|
| 변수 | `이름: 타입` | `const doseMg: number = 500` |
| 배열 | `타입[]` | `const times: string[]` |
| 함수 매개변수 | `(이름: 타입)` | `function f(mg: number)` |
| 함수 반환 | `(...): 타입` | `function f(): number`, 없으면 `: void` |
| 선택 매개변수·속성 | `이름?: 타입` | `memo?: string` (없으면 `undefined`) |
| 화살표 함수 | `(n: 타입): 타입 => ...` | `const double = (n: number): number => n * 2` |
| 객체 | `{ 속성: 타입; ... }` | `{ name: string; doseMg: number }` |
| 타입에 이름 붙이기 | `interface 이름 { }` / `type 이름 = ...` | 모듈 ③ |
| A 또는 B | `A \| B` | `string \| null`, `'BEFORE_MEAL' \| 'AFTER_MEAL'` (모듈 ④) |
| 타입 매개변수 | `이름<T>` | `Array<Medication>` (모듈 ⑤) |

- **생략해도 되는 곳**: 값이 바로 있는 변수(`const memo = '식후'` → string으로 추론)와 기본값이 있는 매개변수(`count = 1`). 자세한 기준은 모듈 ②에서 다뤄요.
- **꼭 적는 곳**: 함수 매개변수. 값이 없어서 TS가 추론할 수 없어요.
- **화살표 함수가 헷갈리면**: JS 화살표 함수에 `: 타입`을 두 군데 끼운 것뿐이에요.
  ```
  JS:  (n)         => n * 2
  TS:  (n: number) => n * 2           ← 매개변수 타입만 (반환은 추론, 실무에서 가장 흔함)
  TS:  (n: number): number => n * 2   ← 괄호 뒤 ": number" = 반환 타입
  ```
- Java와 순서만 반대라고 생각하면 쉬워요. `String name` → `name: string`, `int f()` → `f(): number`.

```ts
// TypeScript 타입 표기 한눈에 보기
// 규칙은 하나: "이름 뒤에 콜론(:) + 타입". Java처럼 앞에 쓰지 않아요.

// ── 1. 변수 ──  const 이름: 타입 = 값;
const medName: string = '타이레놀';
const doseMg: number = 500;
const taken: boolean = false;
const memo = '식후'; // 값이 있으면 타입 생략 가능 (TS가 string으로 추론)

// ── 2. 배열 ──  타입[]
const times: string[] = ['08:00', '20:00'];

// ── 3. 함수 ──  (매개변수: 타입): 반환타입
function totalMg(mg: number, count: number): number {
  return mg * count;
}
// 선택 매개변수는 이름 뒤에 ?   →  memo?: string
// 기본값이 있으면 타입 생략 가능 →  count = 1
function label(name: string, memo?: string, count = 1): string {
  return `${name} ${count}정 ${memo ?? ''}`;
}
// 반환값이 없으면 void
function printLabel(text: string): void {
  console.log(text);
}

// ── 4. 화살표 함수 ──  (매개변수: 타입): 반환타입 => 본문
const double = (n: number): number => n * 2;

// ── 5. 객체 모양 ──  { 속성: 타입; 속성?: 타입 }
const med: { name: string; doseMg: number; memo?: string } = { name: medName, doseMg };

// ── 6. 타입에 이름 붙이기 ──  interface / type  (모듈 ③에서 자세히)
interface Medication {
  name: string;
  doseMg: number;
  memo?: string; // ? = 없어도 됨
}
const omega: Medication = { name: '오메가3', doseMg: 1000 };

// ── 7. "A 또는 B" ──  A | B   (모듈 ④에서 자세히)
type MealTiming = 'BEFORE_MEAL' | 'AFTER_MEAL';
const timing: MealTiming = 'AFTER_MEAL';
let nextDose: string | null = null; // 없을 수도 있으면 | null

// ── 8. 타입을 매개변수로 ──  <T>   (모듈 ⑤에서 자세히)
const meds: Array<Medication> = [omega]; // Medication[] 과 같음

printLabel(label(med.name, memo, 2));
console.log(totalMg(doseMg, 2), double(3), times.length, taken, timing, meds.length, nextDose);
```
```bash
node src/01-type-syntax.ts
npm run check
```
실행 결과:
```
타이레놀 2정 식후
1000 6 2 false AFTER_MEAL 1 null
```
`const doseMg: number = '오백'`처럼 일부러 틀려 보고 `npm run check`가 뭐라고 하는지도 확인해 보세요.

### 3) 타입이 지워지는 걸 눈으로 보기
`src/01-hello.ts`의 `timesPerDay` 줄(3번째 줄)을 일부러 틀리게 바꿔요.
```ts
const timesPerDay: number = '세 번';
```
```bash
npm run check
# src/01-hello.ts(3,7): error TS2322: Type 'string' is not assignable to type 'number'.
node src/01-hello.ts
# 타이레놀은(는) 하루 세 번번 먹어요.   ← 타입 에러인데도 실행은 됨!
```
타입 검사와 실행이 따로라는 증거예요. 확인했으면 `3`으로 되돌려요.

이번엔 TS가 만든 JS를 직접 봐요(한 번만 해 보는 실험).
```bash
npx tsc --noEmit false --rootDir src --outDir dist
cat dist/01-hello.js     # : string, : number 가 사라진 JS
rm -rf dist              # dist/는 .gitignore에 있지만 지워 둬요
```

### 4) 커밋
```bash
cd /c/dev/pill-care
git add playground
git status        # node_modules/가 안 보여야 정상 (.gitignore)
git commit -m "chore: TypeScript 연습장(playground/ts) 만들기"
git push
```
> 🍴 Fork: Local Changes → `playground/` Stage → 메시지 입력 → Commit → Push

## 직접 해보기
- `src/01-hello.ts`에 "1회 복용량(mg)" 변수를 추가하고, `describe`가 `"타이레놀 500mg, 하루 3번"`처럼 출력하게 고쳐 보세요. 매개변수 타입을 꼭 적어요.
- 일부러 `describe(medName)`처럼 인자 하나를 빼고 `npm run check`가 뭐라고 하는지 읽어 보세요.

## 자주 막히는 곳
- **`npm` 명령을 못 찾음**: 1단계 ②처럼 nvm으로 깐 뒤 VS Code를 다시 열어야 PATH가 바뀌어요.
- **`node src/01-hello.ts`가 `ERR_UNKNOWN_FILE_EXTENSION`**: Node 버전이 낮은 거예요. `node -v`가 v26인지 확인.
- **편집기 빨간 줄과 `npm run check` 결과가 다름**: VS Code에 들어 있는 TS 버전과 프로젝트의 TS 7이 다를 수 있어요. 판단은 **터미널의 `npm run check` 결과**를 기준으로 해요.
- **`npm tsc -v`가 `11.x.x`를 보여 줌**: 그건 npm 자신의 버전이에요. 설치된 도구 실행은 `npx tsc -v`예요.
- **저장소 루트(`/c/dev/pill-care`)에서 `npm install`을 함**: 루트에 `package.json`, `package-lock.json`, `node_modules/`가 생겨요. 셋 다 지우고 `cd playground/ts` 한 뒤 다시 설치해요. 터미널 프롬프트의 경로를 꼭 확인해요.
- **`npm run check` → `Missing script: "check"`**: `playground/ts/package.json`에 `scripts`가 없어요. package.json을 `src/` 같은 다른 폴더에 만들었다면 `npm install`이 devDependencies만 든 새 파일을 만들어요. `playground/ts/package.json`을 위 내용 전체로 바꿔요.
- **`git status`에 `node_modules/`가 보임**: 루트 `.gitignore`에 `node_modules/`가 있는지 확인(1단계 ①에서 넣었어요).

## 체크포인트
- [ ] `node src/01-hello.ts`가 실행되고 `npm run check`가 조용히 끝난다
- [ ] 타입 에러가 있어도 `node`로는 실행되는 이유를 한 문장으로 말할 수 있다
- [ ] `playground/ts`가 GitHub에 올라가 있고 `node_modules/`는 없다

## 링크 (2026-12-17 확인, TypeScript 7.0.2 · Node v26.15.0)
- TypeScript 핸드북(공식): https://www.typescriptlang.org/docs/handbook/intro.html
- TS 7.0 발표(공식 블로그, 바뀐 기본값): https://devblogs.microsoft.com/typescript/announcing-typescript-7-0/
- tsconfig 옵션 전체: https://www.typescriptlang.org/tsconfig/
- Node에서 TypeScript 실행(공식): https://nodejs.org/api/typescript.html
- 브라우저에서 바로 연습(공식 Playground): https://www.typescriptlang.org/play

## 학습 기록 틀
- **저장 파일**: `docs/study-log/2-typescript.md` (2단계 모듈 기록을 이 파일 하나에 순서대로)
- 파일을 처음 만들 때 맨 위에 `# 2단계 TypeScript 학습 기록` 한 줄
- **파일 안 제목**: `### ① TS 시작과 실행 환경`
- 커밋 메시지 예: `docs: 2단계 ① 학습 기록`
```markdown
### ① TS 시작과 실행 환경
- 한 것:
- 새로 안 것 (1~3줄):
- "타입은 컴파일 때만 존재한다"를 내 말로:
- 막혔던 점과 해결:
```
