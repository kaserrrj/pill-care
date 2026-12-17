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

Java와 비교하면: Java도 제네릭 타입은 컴파일 후 지워지지만(타입 소거), 클래스 정보는 실행 중에도 남아 있죠(`instanceof`, 리플렉션). TS는 **모든** 타입이 지워진다고 생각하면 돼요.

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

#### 01-hello.ts 한 줄씩 읽기
| 코드 | 뜻 |
|---|---|
| `// ...` | 한 줄 주석 (Java와 같음) |
| `const medName` | 변수 선언. `const`는 다시 대입할 수 없는 변수(Java `final`) |
| `: string` | **TS 문법**: 변수 이름 **뒤에** 타입. Java는 `String medName`처럼 앞에 쓰죠 |
| `'타이레놀'` | 문자열. 작은따옴표·큰따옴표 둘 다 문자열이에요(JS엔 `char`가 없어요). 이 저장소는 Prettier 설정상 작은따옴표 |
| `number` | 숫자 타입은 하나뿐 (int·long·double 구분 없음) |
| `function describe(name: string, times: number): string` | 함수 선언. 매개변수도 `이름: 타입`, 반환 타입은 괄호 **뒤에** `: string`. 클래스 없이 파일에 바로 함수를 둬요 |
| `` `${name}은(는) ...` `` | 템플릿 문자열. **백틱(`)** 으로 감싸고 `${}` 안에 값을 넣어요(`String.format` 대신) |
| `console.log(...)` | 출력 (`System.out.println`). 인자를 여러 개 주면 띄어서 출력 |
| `;` | 문장 끝. JS는 생략해도 되지만 이 저장소는 Prettier가 붙여 줘요 |
| (`main` 없음) | 파일을 위에서 아래로 바로 실행해요. `public static void main`이 필요 없어요 |

#### 기본 문법 더 보기 (`src/01-syntax.ts`, 선택)
Java와 다른 부분만 모았어요. 따라 쳐서 실행해 보세요.
```ts
// 한 줄 주석
/* 여러 줄
   주석 */

// ── 변수: const(재할당 불가)를 기본으로, 바꿔야 할 때만 let ──
const medName: string = '타이레놀';
let count: number = 0;
count = count + 1; // let이라 재할당 OK
// medName = '게보린'; // ❌ const는 재할당 불가

// ── 문자열: 백틱(`)이면 ${} 로 값 끼워 넣기 ──
const msg = `${medName} ${count}번째 복용`;

// ── 비교는 === (타입까지 같아야 true) ──
console.log(1 === 1, '1' === '1');

// ── 조건문·반복문은 Java와 거의 같음 ──
const times = ['08:00', '13:00', '19:00'];
for (const t of times) {
  // for...of: 배열 값을 하나씩
  if (t < '12:00') {
    console.log(`${t} 오전`);
  } else {
    console.log(`${t} 오후`);
  }
}

// ── 함수 두 가지 모양 ──
function add(a: number, b: number): number {
  return a + b;
}
const addArrow = (a: number, b: number): number => a + b; // 화살표 함수: 한 줄이면 return 생략

// ── 객체: 클래스 없이 { } 로 바로 만듦 ──
const med = { name: medName, doseMg: 500 };
console.log(msg, add(1, 2), addArrow(3, 4), med.name, med['doseMg']);
```
```bash
node src/01-syntax.ts
```
실행 결과:
```
true true
08:00 오전
13:00 오후
19:00 오후
타이레놀 1번째 복용 3 7 타이레놀 500
```
- `var`도 있지만 옛 문법이라 쓰지 않아요. **`const` 기본, 필요할 때만 `let`**.
- `==`는 타입을 바꿔서 비교해요(`1 == '1'`이 true). 항상 `===`, `!==`를 써요.
- `for (const t of times)`: Java의 `for (String t : times)`. (`for...in`은 인덱스·키를 돌아서 배열엔 안 써요.)
- 화살표 함수 `(a, b) => a + b`는 Java 람다 `(a, b) -> a + b`와 같은 모양이에요. 3단계 React에서 아주 많이 써요.
- 문법 전체를 차근차근 보고 싶으면 [MDN JavaScript 안내서(한국어)](https://developer.mozilla.org/ko/docs/Web/JavaScript/Guide)의 "문법과 자료형", "루프와 반복", "함수"만 먼저 보면 충분해요.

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
