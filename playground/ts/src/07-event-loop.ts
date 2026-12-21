// ── 1. 실행 순서 퀴즈: 실행 전에 출력 순서를 먼저 적어 보세요 ──
console.log('1. 동기: 시작');

setTimeout(() => console.log('5. 매크로태스크: setTimeout 0ms'), 0);

Promise.resolve().then(() => console.log('3. 마이크로태스크: then'));

queueMicrotask(() => console.log('4. 마이크로태스크: queueMicrotask'));

console.log('2. 동기: 끝');

// ── 2. Promise 직접 만들기: "나중에 값이 오는 상자" ──
// 서버에서 약 목록을 받아오는 척하는 함수 (ms 뒤에 성공)
function fakeFetchMeds(ms: number): Promise<string[]> {
  return new Promise((resolve) => {
    setTimeout(() => resolve(['타이레놀', '오메가3']), ms);
  });
}

// 실패하는 Promise
function fakeFail(ms: number): Promise<never> {
  return new Promise((_, reject) => {
    setTimeout(() => reject(new Error('네트워크 오류')), ms);
  });
}

// ── 3. then / catch / finally 체인 ──
fakeFetchMeds(100)
  .then((meds) => meds.length) // then에서 return한 값이 다음 then으로
  .then((count) => console.log(`6. 약 ${count}개 받음`))
  .catch((e: unknown) => console.log('실패:', e))
  .finally(() => console.log('7. 로딩 끝 (성공이든 실패든)'));

fakeFail(200).catch((e: unknown) => {
  // catch로 받는 값은 unknown: Error인지 확인하고 써요
  console.log('8. 잡은 에러:', e instanceof Error ? e.message : e);
});

// ── 4. 동기 코드가 오래 걸리면 타이머도 밀려요 ──
const start = Date.now();
setTimeout(() => console.log(`9. 300ms 타이머가 실제로는 ${Date.now() - start}ms 뒤 실행`), 300);
setTimeout(() => {
  const until = Date.now() + 500;
  while (Date.now() < until) {} // 0.5초 동안 콜 스택을 막음
}, 250);
