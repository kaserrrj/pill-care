//약 이름과 하루 복용 횟수
const medName: string = '타이레놀';
const timesPerDay: number = 3;
const vol: string = '500mg';

function describe(name: string, times: number, vol: string): string {
  return `${name} ${vol}은(는) 하루 ${times}번 먹어요.`;
}

console.log(describe(medName, timesPerDay, vol));
