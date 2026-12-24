/// Тариф оренди.
///
/// Три тарифи мають спільний виклик, але різні формули вартості.
sealed class Tariff {
  /// Створює тариф.
  const Tariff();

  /// Назва тарифу для чека.
  String get receiptName;

  /// Вартість оренди тривалістю [duration] у гривнях.
  int costFor(Duration duration);
}

/// Три гривні за кожну розпочату хвилину.
final class MinuteTariff extends Tariff {
  /// Створює хвилинний тариф.
  const MinuteTariff();

  @override
  String get receiptName => 'хвилинний';

  @override
  int costFor(Duration duration) => _startedUnits(duration, 60) * 3;
}

/// Сто гривень за кожну розпочату годину.
final class HourTariff extends Tariff {
  /// Створює погодинний тариф.
  const HourTariff();

  @override
  String get receiptName => 'погодинний';

  @override
  int costFor(Duration duration) => _startedUnits(duration, 3600) * 100;
}

/// Перші 45 хвилин безкоштовні, далі 2 грн за хвилину.
final class PassTariff extends Tariff {
  /// Створює тариф абонемента.
  const PassTariff();

  /// Безкоштовний інтервал абонемента.
  static const freePeriod = Duration(minutes: 45);

  @override
  String get receiptName => 'абонемент';

  @override
  int costFor(Duration duration) {
    if (duration <= freePeriod) {
      return 0;
    }
    return _startedUnits(duration - freePeriod, 60) * 2;
  }
}

int _startedUnits(Duration duration, int unitSeconds) {
  if (duration <= Duration.zero) {
    return 0;
  }
  final seconds = duration.inSeconds;
  final whole = seconds ~/ unitSeconds;
  return seconds % unitSeconds == 0 ? whole : whole + 1;
}

/// Формат тривалості для чека, застосунку і звіту.
extension DurationLabel on Duration {
  /// Рядок вигляду «1 год 05 хв».
  String get hourMinuteLabel {
    final hours = inHours;
    final minutes = inMinutes.remainder(60).toString().padLeft(2, '0');
    return '$hours год $minutes хв';
  }
}
