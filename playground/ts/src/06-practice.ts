import type { MedicationSchedule } from '../../../shared/src/schedule.ts';
import type { IntakeRecord, IntakeStatus } from '../../../shared/src/intake.ts';

type CreateScheduleInput = Omit<MedicationSchedule, 'id'>;
type ScheduleSummary = Pick<MedicationSchedule, 'id' | 'mealTiming'>;
type CreateIntakeInput = Omit<IntakeRecord, 'id' | 'userId'>;
const x: CreateIntakeInput = {};
