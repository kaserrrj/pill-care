import { NOW, fetchIntakes, fetchSchedules } from './data.ts';
import { dailyStatus, dosesOn } from './today.ts';

const TODAY = NOW.slice(0, 10); // '2026-12-18'

// 3) 두 API를 동시에 불러와 출력
async function show(): Promise<void> {
  const start = Date.now();
  await Promise.all([dosesOn, dailyStatus]);
  console.log(`걸린 시간: ${Date.now() - start}ms`);
}

await show();
