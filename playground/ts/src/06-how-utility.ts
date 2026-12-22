// 유틸리티 타입을 직접 만들어 보며 원리 이해하기
import type { Medication } from '../../../shared/src/index.ts';

// ── 1. 매핑된 타입: [K in keyof T] = "T의 키를 하나씩 돌며" ──
type MyPartial<T> = { [K in keyof T]?: T[K] }; // 모든 키에 ? 붙이기
type MyReadonly<T> = { readonly [K in keyof T]: T[K] }; // 모든 키에 readonly
type MyPick<T, K extends keyof T> = { [P in K]: T[P] }; // 고른 키만 돌기
type MyRecord<K extends string | number, V> = { [P in K]: V }; // 키 목록을 돌며 값은 V

const p1: MyPartial<Medication> = { name: '타이레놀' }; // Partial<Medication>과 같음
const p2: MyPick<Medication, 'id' | 'name'> = { id: 1, name: '오메가3' };
const p3: MyRecord<'MON' | 'TUE', number> = { MON: 1, TUE: 2 };
const p4: MyReadonly<{ a: number }> = { a: 1 };
// p4.a = 2; // ❌ readonly
console.log('1.', p1, p2, p3, p4);

// ── 2. 유니온을 거르는 타입: Exclude / Extract / NonNullable ──
type Status = 'TAKEN' | 'SKIPPED' | 'MISSED';
type NotTaken = Exclude<Status, 'TAKEN'>; // 'SKIPPED' | 'MISSED'
type OnlyTaken = Extract<Status, 'TAKEN' | 'LATE'>; // 'TAKEN' (양쪽에 다 있는 것)
type Memo = NonNullable<string | null | undefined>; // string
const s1: NotTaken = 'MISSED';
const s2: OnlyTaken = 'TAKEN';
const s3: Memo = '식후';
console.log('2.', s1, s2, s3);

// ── 3. Omit = Pick + Exclude ──
type MyOmit<T, K extends keyof T> = Pick<T, Exclude<keyof T, K>>; // 남길 키 = 전체 키 - 뺄 키
const o: MyOmit<Medication, 'id' | 'userId' | 'createdAt'> = { name: '비타민D', strength: '25mcg' };
console.log('3.', o);

// ── 4. Partial은 한 겹만 ──
interface Settings {
  alarm: { enabled: boolean; minutesBefore: number };
}
const patch: Partial<Settings> = { alarm: { enabled: false, minutesBefore: 10 } }; // alarm 안은 여전히 필수
// const bad: Partial<Settings> = { alarm: { enabled: false } }; // ❌ minutesBefore 없음
console.log('4.', patch);

// ── 5. Readonly는 컴파일 때만: 실행 중에도 막으려면 Object.freeze ──
const frozen = Object.freeze({ name: '타이레놀' }); // 타입도 Readonly로 추론
console.log('5.', Object.isFrozen(frozen));
