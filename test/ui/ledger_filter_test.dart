import 'package:flutter_test/flutter_test.dart';
import 'package:maeum_book/data/data.dart';
import 'package:maeum_book/ui/ledger/ledger_list_view_model.dart';

void main() {
  final now = DateTime(2026, 11, 24);

  LedgerEntry entry(String name, DateTime date, {int typeId = 1, String? memo}) => LedgerEntry(
    id: 1,
    direction: RecordDirection.sent,
    eventTypeId: typeId,
    personName: name,
    amount: 50000,
    date: date,
    memo: memo,
    createdAt: now,
    updatedAt: now,
  );

  test('검색어는 이름과 메모에서 대소문자 구분 없이 찾는다', () {
    const filter = LedgerFilter(query: 'kim');
    expect(filter.matches(entry('Kim', now), now), isTrue);
    expect(filter.matches(entry('이영희', now, memo: 'KIM 결혼식'), now), isTrue);
    expect(filter.matches(entry('이영희', now), now), isFalse);
  });

  test('기간 필터는 올해·작년·최근 3개월을 구분한다', () {
    expect(LedgerPeriod.thisYear.contains(DateTime(2026, 1, 1), now), isTrue);
    expect(LedgerPeriod.thisYear.contains(DateTime(2025, 12, 31), now), isFalse);
    expect(LedgerPeriod.lastYear.contains(DateTime(2025, 6, 1), now), isTrue);
    expect(LedgerPeriod.recent3Months.contains(DateTime(2026, 8, 24), now), isTrue);
    expect(LedgerPeriod.recent3Months.contains(DateTime(2026, 8, 23), now), isFalse);
  });

  test('최근 3개월: 석 달 전에 같은 날이 없으면 그 달의 마지막 날부터다', () {
    // 5월 31일의 석 달 전은 "2월 31일"이라 없는 날 → 2월 28일부터 (예전에는 3월 3일로 밀려 기록이 빠졌다)
    final may31 = DateTime(2026, 5, 31);
    expect(LedgerPeriod.recent3Months.contains(DateTime(2026, 2, 28), may31), isTrue);
    expect(LedgerPeriod.recent3Months.contains(DateTime(2026, 3, 1), may31), isTrue);
    expect(LedgerPeriod.recent3Months.contains(DateTime(2026, 2, 27), may31), isFalse);
    // 윤년은 2월 29일부터
    expect(LedgerPeriod.recent3Months.contains(DateTime(2028, 2, 28), DateTime(2028, 5, 31)), isFalse);
    expect(LedgerPeriod.recent3Months.contains(DateTime(2028, 2, 29), DateTime(2028, 5, 31)), isTrue);
    // 해를 넘기는 경우: 1월 31일 → 지난해 10월 31일
    expect(LedgerPeriod.recent3Months.contains(DateTime(2025, 10, 31), DateTime(2026, 1, 31)), isTrue);
    expect(LedgerPeriod.recent3Months.contains(DateTime(2025, 10, 30), DateTime(2026, 1, 31)), isFalse);
  });

  test('여러 조건은 모두 만족해야 한다(AND)', () {
    const filter = LedgerFilter(query: '김', eventTypeId: 2, period: LedgerPeriod.thisYear);
    expect(filter.matches(entry('김철수', now, typeId: 2), now), isTrue);
    expect(filter.matches(entry('김철수', now), now), isFalse);
    expect(filter.matches(entry('김철수', DateTime(2025), typeId: 2), now), isFalse);
  });

  test('필터 결과에 맞춰 합계와 건수가 바뀐다', () {
    final state = LedgerListState(
      allEntries: [entry('김철수', now), entry('이영희', now)],
      filter: const LedgerFilter(query: '김'),
      now: now,
    );
    expect(state.count, 1);
    expect(state.total, 50000);
    expect(state.hasNoRecords, isFalse);
  });
}
