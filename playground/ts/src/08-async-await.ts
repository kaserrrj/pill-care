// ms만큼 기다리는 도우미
const sleep = (ms: number) => new Promise<void>((resolve) => setTimeout(resolve, ms));

interface Medication {
  id: number;
  name: string;
}
interface IntakeRecord {
  medicationId: number;
  takenAt: string;
}

// ── 1. 직접 만든 에러 클래스: 어떤 실패인지 구분하려고 ──
class ApiError extends Error {
  status: number;
  constructor(status: number, message: string) {
    super(message);
    this.name = 'ApiError';
    this.status = status;
  }
}

// 가짜 API (나중에 진짜 fetch로 바뀔 자리)
async function getMedications(): Promise<Medication[]> {
  await sleep(300);
  return [
    { id: 1, name: '타이레놀' },
    { id: 2, name: '오메가3' },
  ];
}
async function getTodayRecords(): Promise<IntakeRecord[]> {
  await sleep(300);
  return [{ medicationId: 1, takenAt: '2026-12-23T08:05:00' }];
}
async function getMedication(id: number): Promise<Medication> {
  await sleep(100);
  if (id === 404) throw new ApiError(404, `약 ${id}번이 없어요`); // async 안의 throw = reject
  return { id, name: `약${id}` };
}

// ── 2. async/await: Promise를 동기 코드처럼 읽히게 ──
async function loadToday() {
  // 순서대로: 300 + 300 = 약 600ms
  let t = Date.now();
  const meds = await getMedications();
  const records = await getTodayRecords();
  console.log(`순차: ${Date.now() - t}ms`);

  // 동시에: 둘은 서로 기다릴 이유가 없음 → 약 300ms
  t = Date.now();
  const [meds2, records2] = await Promise.all([getMedications(), getTodayRecords()]);
  console.log(`동시(Promise.all): ${Date.now() - t}ms`);

  const takenIds = new Set(records2.map((r) => r.medicationId));
  for (const m of meds2) {
    console.log(`${takenIds.has(m.id) ? '✅' : '⬜'} ${m.name}`);
  }
  return meds.length + records.length;
}

// ── 3. try / catch / finally ──
async function showMedication(id: number) {
  try {
    const m = await getMedication(id);
    console.log('조회 성공:', m.name);
  } catch (e: unknown) {
    if (e instanceof ApiError && e.status === 404) {
      console.log('안내 메시지:', e.message); // 예상한 실패: 사용자에게 안내
    } else {
      throw e; // 예상 못 한 실패: 위로 다시 던지기
    }
  } finally {
    console.log('로딩 표시 끄기');
  }
}

// ── 4. 일부가 실패해도 나머지 결과는 받기: allSettled ──
async function loadMany(ids: number[]) {
  const results = await Promise.allSettled(ids.map((id) => getMedication(id)));
  for (const r of results) {
    if (r.status === 'fulfilled') console.log('성공', r.value.name);
    else console.log('실패', r.reason instanceof Error ? r.reason.message : r.reason);
  }
}

// ── 5. 최상위 await: ES 모듈(type: module)에서는 함수 밖에서도 await 가능 ──
const total = await loadToday();
console.log('불러온 개수 합계:', total);
await showMedication(1);
await showMedication(404);
await loadMany([1, 404, 3]);
