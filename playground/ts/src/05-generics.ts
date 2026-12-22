function firstAny(list: any[]) {
  return list[0];
}
const a = firstAny(['08:00']);
console.log('1. firstAny:', a);

function first<T>(list: T[]): T | undefined {
  return list[0];
}

const t = first(['08:00', '09:00']);
const n = first([500, 600]);
const none = first<number>([]);
console.log('1. first:', t, n, none);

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

function findById<T extends { id: number }>(list: T[], id: number): T | undefined {
  return list.find((x) => x.id === id);
}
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
