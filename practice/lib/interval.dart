/// Спільна поведінка часового інтервалу.
///
/// Оренда і бронювання велосипеда мають початок, кінець і перевірку перетину.
mixin Interval {
  /// Початок інтервалу.
  DateTime get startedAt;

  /// Кінець інтервалу. `null`, доки подію не завершено.
  DateTime? get endedAt;

  /// Чи інтервал ще триває.
  bool get isActive => endedAt == null;

  /// Тривалість на момент [moment].
  ///
  /// Для завершеного інтервалу [moment] не використовується.
  Duration durationAt(DateTime moment) {
    final end = endedAt ?? moment;
    if (end.isBefore(startedAt)) {
      throw ArgumentError.value(end, 'moment', 'кінець раніше за початок');
    }
    return end.difference(startedAt);
  }

  /// Чи перетинається цей інтервал з [other] на момент [moment].
  bool overlaps(Interval other, {required DateTime moment}) {
    final thisEnd = endedAt ?? moment;
    final otherEnd = other.endedAt ?? moment;
    return startedAt.isBefore(otherEnd) && other.startedAt.isBefore(thisEnd);
  }
}
