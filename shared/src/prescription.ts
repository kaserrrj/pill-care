// 처방 묶음 (12/23 추가). 감기·위염처럼 한 번에 받은 약들을 묶어요.
// 약(Medication)의 prescriptionId가 이 id를 가리키고, 묶음 없는 약은 prescriptionId가 없어요.
export interface Prescription {
  id: number;
  userId: number;
  name: string; // '감기', '위염'
  hospital?: string; // 병원·약국 이름
  prescribedOn?: string; // 처방일 'YYYY-MM-DD'
  createdAt: string;
}
