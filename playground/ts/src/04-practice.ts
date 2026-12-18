type Alarm = { kind: 'DOSE' } | { kind: 'REFILL' } | { kind: 'NOTICE' };
//| { kind: 'free' };

function message(n: Alarm) {
  switch (n.kind) {
    case 'DOSE':
      break;
    case 'REFILL':
      break;
    case 'NOTICE':
      break;
    default:
      const n2: never = n;
      break;
  }
}

type DoseSchedule =
  | { kind: 'DAILY'; times: string[] } // 매일 정해진 시각
  | { kind: 'WEEKLY'; days: number[]; time: string } // 요일 (0=일 ~ 6=토)
  | { kind: 'INTERVAL'; everyHours: number }; // N시간마다

function timesOn(s: DoseSchedule, weekday: number): string[] {
  switch (s.kind) {
    case 'DAILY':
      return s.times;
    case 'WEEKLY':
      for (const i of s.days) {
        if (i === weekday) {
          return [s.time];
        }
      }
      return [];
    case 'INTERVAL':
      return ['09:00' + s.everyHours];
    default:
      const n: never = s;
      return n;
  }
}

const dose: DoseSchedule = { kind: 'DAILY', times: ['08:00', '09:00'] };
console.log(timesOn(dose, 1));

function label(x: number | string | null): string {
  if (typeof x === 'number') {
    return '숫자' + x;
  } else if (typeof x === 'string') {
    return '문자' + x;
  } else if (x === null) {
    return '없음' + x;
  } else {
    const n: never = x;
    return n;
  }
}

console.log(label(0));
