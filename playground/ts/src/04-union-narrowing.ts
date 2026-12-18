// ── 1. 유니온: "A 또는 B" ──
type MedId = number | string;

function showId(id: MedId) {
  // id.toFixed();          // ❌ string일 수도 있어서 안 됨
  if (typeof id === 'number') {
    return id.toFixed(0); // 여기선 number로 좁혀짐
  }
  return id.toUpperCase(); // 여기선 string만 남음
}

// ── 2. 리터럴 유니온: 정해진 값만 허용 (Java enum 대신 자주 씀) ──
type MealTiming = 'BEFORE_MEAL' | 'AFTER_MEAL' | 'ANYTIME';
const timing: MealTiming = 'AFTER_MEAL';
// const wrong: MealTiming = 'AFTER';   // ❌ 오타를 컴파일 때 잡음

// 값 목록이 필요하면 배열에서 타입을 뽑아요
const MEAL_TIMINGS = ['BEFORE_MEAL', 'AFTER_MEAL', 'ANYTIME'] as const;
type MealTiming2 = (typeof MEAL_TIMINGS)[number]; // 위 MealTiming과 같은 타입

// ── 3. 판별 유니온: 공통 필드(kind) 하나로 모양을 구분 ──
type DoseSchedule =
  | { kind: 'DAILY'; times: string[] } // 매일 정해진 시각
  | { kind: 'WEEKLY'; days: number[]; time: string } // 요일 (0=일 ~ 6=토)
  | { kind: 'INTERVAL'; everyHours: number }
  | { kind: 'AS_NEEDED' }; // N시간마다

function describe(s: DoseSchedule): string {
  switch (s.kind) {
    case 'DAILY':
      return `매일 ${s.times.join(', ')}`; // s.times 사용 가능
    case 'WEEKLY':
      return `요일 ${s.days.join(',')} ${s.time}`;
    case 'INTERVAL':
      return `${s.everyHours}시간마다`;
    case 'AS_NEEDED':
      return `필요할때마다`;
    default: {
      // ── 4. never로 빠짐없이 처리했는지 검사 ──
      const unreachable: never = s; // 새 kind를 추가하고 case를 빼먹으면 여기서 ❌
      return unreachable;
    }
  }
}

// ── 5. in 으로 좁히기 ──
type Pill = { name: string; countPerDose: number };
type Syrup = { name: string; ml: number };
function amount(x: Pill | Syrup) {
  return 'ml' in x ? `${x.ml}ml` : `${x.countPerDose}정`;
}

console.log(showId(7), showId('med-a'), timing, MEAL_TIMINGS.length);
console.log(describe({ kind: 'DAILY', times: ['08:00', '20:00'] }));
console.log(describe({ kind: 'WEEKLY', days: [1, 3, 5], time: '09:00' }));
console.log(describe({ kind: 'INTERVAL', everyHours: 6 }));
console.log(amount({ name: '타이레놀', countPerDose: 1 }), amount({ name: '시럽', ml: 5 }));
const t2: MealTiming2 = 'ANYTIME';
console.log(t2);
