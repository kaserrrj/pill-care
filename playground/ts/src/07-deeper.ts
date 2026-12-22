// ── 1. new Promise의 실행 함수(executor)는 "바로" 실행돼요 ──
console.log('1-a. 시작');
const p = new Promise<string>((resolve) => {
  console.log('1-b. executor 안: 동기로 바로 실행'); // 나중이 아니라 지금!
  resolve('값');
});
p.then((v) => console.log('1-d. then:', v)); // then 콜백만 마이크로태스크
console.log('1-c. new Promise 다음 줄');

// ── 2. then은 "새 Promise"를 돌려줘요: 체인의 각 칸은 다른 Promise ──
const p1 = Promise.resolve(1);
const p2 = p1.then((n) => n + 1);
console.log('2. p1 === p2 ?', p1 === p2); // false

// ── 3. 에러는 다음 catch까지 then을 건너뛰어요 (Java의 예외 전파와 같은 모양) ──
Promise.resolve('약 목록')
  .then(() => {
    throw new Error('파싱 실패');
  })
  .then(() => console.log('3. 여기는 건너뜀'))
  .catch((e: unknown) => {
    console.log('3. catch:', e instanceof Error ? e.message : e);
    return '기본 목록'; // catch에서 값을 돌려주면 체인이 "정상"으로 복구
  })
  .then((v) => console.log('3. 복구 후 then:', v));

// ── 4. then 안에서 Promise를 return 하면 "풀어서" 다음으로 넘겨요 ──
Promise.resolve(1)
  .then((n) => new Promise<number>((r) => setTimeout(() => r(n * 10), 50)))
  .then((v) => console.log('4. 풀린 값:', v)); // Promise<number>가 아니라 10

function remindAfter(ms: number, medName: string): Promise<string> {
  return new Promise((resolve) =>
    setTimeout((resolve) => console.log(`${medName} 드실 시간이에요`), ms),
  );
}

remindAfter(1000, '타이레놀').then((msg) => console.log(msg));

function remindAfter2(ms: number, medName: string): Promise<string> {
  return new Promise((resolve) => {
    // ① Promise가 이 함수를 바로 실행하면서 resolve를 넣어 줌
    setTimeout(() => {
      // ② 타이머 등록, 매개변수 없음 (resolve 이름을 새로 만들지 않음)
      resolve(`${medName} 드실 시간이에요`); // ③ ms 뒤에 "성공, 결과는 이 문자열" 신호
    }, ms);
  });
}
