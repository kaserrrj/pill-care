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
