const sleep = (ms: number) => new Promise<void>((resolve) => setTimeout(resolve, ms));

// ── 1. async 함수는 첫 await 전까지는 "동기"로 실행돼요 ──
async function load(): Promise<string> {
  console.log('1-b. load 시작 (아직 동기)');
  await sleep(10); // 여기서 함수를 빠져나감
  console.log('1-d. await 이후 재개');
  return '완료';
}
console.log('1-a. 호출 전');
const pending = load(); // await 없이 부르면 Promise만 받고 바로 다음 줄로
console.log('1-c. 호출 직후:', pending instanceof Promise); // true
await pending;

// ── 2. 같은 함수를 then으로 쓰면 (async/await가 해 주는 일) ──
function loadThen(): Promise<string> {
  console.log('2-a. loadThen 시작');
  return sleep(10).then(() => {
    console.log('2-b. then 안에서 재개');
    return '완료';
  });
}
console.log('2-c. 결과:', await loadThen());

// ── 3. await를 빼먹으면 try/catch가 못 잡아요 ──
async function failLater(): Promise<never> {
  await sleep(10);
  throw new Error('저장 실패');
}

async function saveWrong(): Promise<string> {
  try {
    return failLater(); // ❗ await 없이 Promise를 그대로 return → 이 try 밖에서 실패
  } catch {
    return '여기 안 옴';
  }
}
async function saveRight(): Promise<string> {
  try {
    return await failLater(); // await 해야 실패가 이 try 안에서 터짐
  } catch (e: unknown) {
    return `잡음: ${e instanceof Error ? e.message : e}`;
  }
}
console.log('3-a.', await saveRight());
await saveWrong().catch((e: unknown) => {
  console.log('3-b. saveWrong의 catch를 지나쳐 바깥에서 잡힘:', e instanceof Error ? e.message : e);
});

// ── 4. 시간 제한: 먼저 끝나는 쪽을 택하는 Promise.race ──
function withTimeout<T>(p: Promise<T>, ms: number): Promise<T> {
  const timeout = new Promise<never>((_, reject) => {
    setTimeout(() => reject(new Error(`${ms}ms 초과`)), ms);
  });
  return Promise.race([p, timeout]);
}
const slow = sleep(300).then(() => '느린 응답');
try {
  console.log(await withTimeout(slow, 100));
} catch (e: unknown) {
  console.log('4.', e instanceof Error ? e.message : e); // 4. 100ms 초과
}
