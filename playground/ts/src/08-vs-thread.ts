// 스레드 없이 "기다리기" 1000개를 동시에: 기다리는 시간만 겹쳐요
const sleep = (ms: number) => new Promise<void>((resolve) => setTimeout(resolve, ms));

let t = Date.now();
await Promise.all(Array.from({ length: 1000 }, () => sleep(100))); // 100ms 대기 1000개
console.log(`1. 대기 1000개: ${Date.now() - t}ms`); // 약 100ms (스레드 1000개가 아님!)

// 반면 CPU 계산은 겹쳐지지 않아요: 한 스레드가 차례로 계산
function heavy(): number {
  let sum = 0;
  for (let i = 0; i < 30_000_000; i++) sum += i;
  return sum;
}
t = Date.now();
heavy();
const one = Date.now() - t;

t = Date.now();
await Promise.all([1, 2, 3].map(async () => heavy())); // async로 감싸도 계산은 한 스레드에서 순서대로
console.log(`2. 계산 1개 ${one}ms, 계산 3개(Promise.all) ${Date.now() - t}ms`); // 약 3배
