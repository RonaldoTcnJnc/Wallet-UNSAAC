class MonthRange {
  factory MonthRange.forDate(DateTime date) {
    final start = date.isUtc
        ? DateTime.utc(date.year, date.month)
        : DateTime(date.year, date.month);
    final end = date.isUtc
        ? DateTime.utc(date.year, date.month + 1)
        : DateTime(date.year, date.month + 1);
    return MonthRange._(start, end);
  }

  const MonthRange._(this.startInclusive, this.endExclusive);

  final DateTime startInclusive;
  final DateTime endExclusive;

  bool contains(DateTime date) =>
      !date.isBefore(startInclusive) && date.isBefore(endExclusive);
}
