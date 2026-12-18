type Kind = 'DAILY' | 'INTERVAL';

function label(k: Kind): string {
  if (k === 'DAILY') return '매일'; // 여기서 k: 'DAILY'
  if (k === 'INTERVAL') return '간격'; // 여기서 k: 'INTERVAL'
  // 여기까지 온 k는? 후보가 다 빠져서 never
  const check: never = k; // ✅ 남은 게 없으니 통과
  return check;
}

// 항상 throw 하는 함수: 정상적으로 돌아오는 값이 없으니 반환 타입이 never
function fail(message: string): never {
  throw new Error(message);
}

// 완전성 검사를 함수로 만들어 재사용 (실행 중 이상한 값이 오면 에러로 알림)
function assertNever(x: never): never {
  return fail(`처리 안 한 값: ${JSON.stringify(x)}`);
}

function label2(k: Kind): string {
  switch (k) {
    case 'DAILY':
      return '매일';
    case 'INTERVAL':
      return '간격';
    default:
      return assertNever(k); // k가 never가 아니면 여기서 컴파일 에러
  }
}

console.log(label('DAILY'), label2('INTERVAL'));
try {
  label2('WEEKLY' as Kind); // 타입을 속여서 실행 중에 이상한 값이 들어온 상황 흉내
} catch (e) {
  console.log(e instanceof Error ? e.message : e);
}
