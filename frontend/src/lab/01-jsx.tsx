import { MAX_NAME_LENGTH, type Medication } from '@shared';

const med: Medication = {
  id: 1,
  userId: 1,
  name: '타이레놀',
  strength: '500mg',
  createdAt: '2027-01-06T09:00:00+09:00',
};

export function JsxLab() {
  const today = '2027-01-06';
  const doseQty = 1;
  const isMany = doseQty >= 2;

  return (
    <section className="lab">
      <h1>{today} 복용 약</h1>
      <p>
        {med.name} {med.strength} (이름은 최대 {MAX_NAME_LENGTH}자)
      </p>
      <label htmlFor="memo">메모</label>
      <input id="memo" defaultValue={med.memo ?? ''} />

      {/* 3. style은 문자열이 아니라 객체, 속성 이름은 camelCase */}
      <p style={{ color: isMany ? 'crimson' : 'seagreen', fontWeight: 'bold' }}>
        한 번에 {doseQty}정
      </p>

      {/* 4. 배열을 넣으면 차례로 그려요 (key는 모듈 ⑤에서) */}
      <ul>
        {['아침', '점심', '저녁'].map((t) => (
          <li key={t}>{t}</li>
        ))}
      </ul>

      {/* 5. 렌더링 안 되는 값: true, false, null, undefined */}
      <p>
        [{true}][{false}][{null}][{undefined}][{0}]
      </p>
    </section>
  );
}
