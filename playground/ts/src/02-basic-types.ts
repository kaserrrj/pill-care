// ── 1. 기본 타입: 변수 이름 뒤에 ": 타입" ──
const name: string = '오메가3';
const mg: number = 1000; // 정수·소수 구분 없이 number 하나
const taken: boolean = false;

// ── 2. 타입 추론: 값을 보고 TS가 알아서 붙여 줘요 ──
let memo = '식후 30분'; // 마우스를 올리면 let memo: string
// memo = 30;           // ❌ string 자리에 number

const unit = 'mg'; // const는 바뀌지 않으니 타입이 'mg' 그 자체(리터럴 타입)

// ── 3. 배열과 튜플 ──
const times: string[] = ['08:00', '13:00', '19:00'];
const bp: [number, number] = [120, 80]; // 튜플: 길이와 자리별 타입이 고정

// ── 4. 함수: 매개변수에는 꼭, 반환은 추론에 맡겨도 됨 ──
function totalPerDay(doseMg: number, count: number) {
  return doseMg * count; // 반환 타입 number로 추론
}
const log = (msg: string): void => console.log(`[복용] ${msg}`);

// 선택 매개변수(?)와 기본값
function label(med: string, memo?: string) {
  return memo ? `${med} (${memo})` : med; // memo는 string | undefined
}

// ── 5. any와 unknown ──
const fromServer: unknown = JSON.parse('{"name":"비타민D"}');
// fromServer.name;            // ❌ unknown은 확인 전엔 못 씀
if (typeof fromServer === 'object' && fromServer !== null && 'name' in fromServer) {
  // console.log('서버 값:', fromServer.name); // 확인했으니 OK
}

// ── 6. null과 undefined (strict 모드) ──
let nextDose: string | null = null; // "없음"을 직접 표현
nextDose = '19:00';

// ── 7. noUncheckedIndexedAccess: 배열 칸은 없을 수도 있다 ──
const first = times[0]; // string | undefined
//console.log(first?.slice(0, 2)); // ?. 로 안전하게

// log(`${name} ${mg}${unit}, 하루 ${totalPerDay(mg, 1)}mg, 먹음: ${taken}`);
// log(label(name, memo));
// log(`혈압 ${bp[0]}/${bp[1]}, 다음 복용 ${nextDose}, 총 ${times.length}회`);

function nextDoesTime(times: string[], now: string): string | undefined {
  let result: string | undefined = '';
  for (const i of times) {
    if (i > now) {
      return (result = i);
    }
  }
  return result;
}

console.log(nextDoesTime(['09:00', '15:00'], '13:00'));
