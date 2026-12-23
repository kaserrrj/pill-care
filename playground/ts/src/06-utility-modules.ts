// type만 가져올 땐 import type → 실행 코드에서 완전히 지워져요
import type {
  CreateMedicationInput,
  Medication,
  UpdateMedicationInput,
} from '../../../shared/src/index.ts';
import { MAX_NAME_LENGTH } from '../../../shared/src/index.ts'; // 값은 일반 import

const input: CreateMedicationInput = { name: '타이레놀', strength: '500mg' };
// const bad: CreateMedicationInput = { id: 1, name: 'x' }; // ❌ id는 빠진 타입

const patch: UpdateMedicationInput = { memo: '식후' }; // 전부 선택이라 일부만 OK

// ── 자주 쓰는 유틸리티 타입 ──
type MedSummary = Pick<Medication, 'id' | 'name'>; // 골라내기
type FrozenMed = Readonly<Medication>; // 전부 readonly
type FullMed = Required<Medication>; // ?가 붙은 prescriptionId·itemSeq·strength·memo까지 필수
type Weekday = 'MON' | 'TUE' | 'WED' | 'THU' | 'FRI' | 'SAT' | 'SUN';
type CountByDay = Record<Weekday, number>; // 키 7개가 모두 있어야 함

const summary: MedSummary = { id: 1, name: input.name };
const counts: CountByDay = { MON: 3, TUE: 3, WED: 2, THU: 3, FRI: 3, SAT: 1, SUN: 0 };

function create(i: CreateMedicationInput, id: number): FrozenMed {
  if (i.name.length > MAX_NAME_LENGTH) throw new Error('약 이름이 너무 길어요');
  return { ...i, id, userId: 1, createdAt: new Date().toISOString() };
}
const saved = create(input, 1);
// saved.name = '다른 약';  // ❌ Readonly

const full: FullMed = {
  ...saved,
  prescriptionId: saved.prescriptionId ?? 0,
  itemSeq: saved.itemSeq ?? '',
  strength: saved.strength ?? '',
  memo: saved.memo ?? '',
};

// ReturnType / Parameters: 함수에서 타입 뽑기
type Created = ReturnType<typeof create>; // Readonly<Medication>
type CreateArgs = Parameters<typeof create>; // [CreateMedicationInput, number]

const args: CreateArgs = [input, 2];
const again: Created = create(...args);
console.log(summary, counts.WED, patch, full.memo === '', again.id);
