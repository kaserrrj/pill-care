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
