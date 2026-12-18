interface Medication {
  id: number;
  name: string;
}
type Medication2 = {
  id: number;
  name: string;
};

type MealTiming = 'BEFORE_MEAL' | 'AFTER_MEAL' | 'ANYTIME';
type MaybeMed = Medication | undefined;
type Formatter = (m: Medication) => string;
type BloodPressure = [number, number];

interface Owned {
  userId: number;
}
interface OwnedMed extends Medication, Owned {
  doseMg: number;
}
type OwnedMed2 = Medication2 & Owned & { doseMg: number };

interface Settings {
  alarm: boolean;
}

interface Settings {
  sound: string;
}

const s: Settings = { alarm: true, sound: 'bell' };

const m: OwnedMed = { id: 1, name: '타이레놀', userId: 7, doseMg: 500 };
const m2: OwnedMed2 = m; // 모양이 같으니 서로 대입 가능 (구조적 타이핑)
const fmt: Formatter = (x) => `${x.name}`;
const t: MealTiming = 'AFTER_MEAL';
const bp: BloodPressure = [120, 80];
const none: MaybeMed = undefined;
console.log(fmt(m2), t, bp, none, s);
