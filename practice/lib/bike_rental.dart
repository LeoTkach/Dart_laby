import 'interval.dart';
import 'tariff.dart';

final _bikeNumber = RegExp(r'^[BE]-\d{3}$');

/// Оренда одного велосипеда.
///
/// Номер має вигляд `B-042` або `E-042`. Завершити оренду двічі не можна.
class BikeRental with Interval {
  BikeRental._({
    required this.bikeNumber,
    required this.pickupStation,
    required this.startedAt,
    required this.tariff,
  });

  /// Номер велосипеда.
  final String bikeNumber;

  /// Станція, на якій оренду почали.
  final String pickupStation;

  /// Час початку оренди.
  @override
  final DateTime startedAt;

  /// Тариф, обраний під час створення.
  final Tariff tariff;

  DateTime? _endedAt;
  String? _returnStation;

  /// Час завершення. `null`, доки оренда триває.
  @override
  DateTime? get endedAt => _endedAt;

  /// Станція повернення.
  ///
  /// Поки оренда триває, значення відсутнє.
  String? get returnStation => _returnStation;

  /// Починає оренду.
  ///
  /// Якщо [startedAt] не задано, береться поточний час.
  /// Кидає [FormatException], якщо [bikeNumber] не збігається з шаблоном,
  /// і [ArgumentError], якщо [pickupStation] порожня.
  factory BikeRental.start({
    required String bikeNumber,
    required String pickupStation,
    required Tariff tariff,
    DateTime? startedAt,
  }) {
    return BikeRental._checked(
      bikeNumber: bikeNumber,
      pickupStation: pickupStation,
      tariff: tariff,
      startedAt: startedAt ?? DateTime.now(),
    );
  }

  /// Відновлює оренду з журналу з уже відомим часом початку.
  factory BikeRental.restore({
    required String bikeNumber,
    required String pickupStation,
    required Tariff tariff,
    required DateTime startedAt,
  }) {
    return BikeRental._checked(
      bikeNumber: bikeNumber,
      pickupStation: pickupStation,
      tariff: tariff,
      startedAt: startedAt,
    );
  }

  factory BikeRental._checked({
    required String bikeNumber,
    required String pickupStation,
    required Tariff tariff,
    required DateTime startedAt,
  }) {
    if (!_bikeNumber.hasMatch(bikeNumber)) {
      throw FormatException('номер має вигляд B-042 або E-042', bikeNumber);
    }
    if (pickupStation.trim().isEmpty) {
      throw ArgumentError.value(
        pickupStation,
        'pickupStation',
        'порожня станція',
      );
    }
    return BikeRental._(
      bikeNumber: bikeNumber,
      pickupStation: pickupStation.trim(),
      startedAt: startedAt,
      tariff: tariff,
    );
  }

  /// Чи велосипед електричний.
  bool get isElectric => bikeNumber.startsWith('E-');

  /// Вартість на момент [moment] у гривнях.
  int costAt(DateTime moment) => tariff.costFor(durationAt(moment));

  /// Завершує оренду на станції [returnStation].
  ///
  /// Кидає [StateError], якщо оренду вже завершено, і [ArgumentError],
  /// якщо [endedAt] раніше за [startedAt] або станція порожня.
  void finish({required String returnStation, DateTime? endedAt}) {
    if (!isActive) {
      throw StateError('оренду вже завершено');
    }
    final end = endedAt ?? DateTime.now();
    if (end.isBefore(startedAt)) {
      throw ArgumentError.value(
        end,
        'endedAt',
        'час завершення раніше за початок',
      );
    }
    if (returnStation.trim().isEmpty) {
      throw ArgumentError.value(
        returnStation,
        'returnStation',
        'порожня станція',
      );
    }
    _endedAt = end;
    _returnStation = returnStation.trim();
  }
}

/// Корпоративна оренда зі знижкою 20 відсотків.
class CorporateBikeRental extends BikeRental {
  CorporateBikeRental._({
    required super.bikeNumber,
    required super.pickupStation,
    required super.startedAt,
    required super.tariff,
    required this.companyName,
  }) : super._();

  /// Назва компанії для чека.
  final String companyName;

  /// Частка вартості, яку сплачує компанія.
  static const discount = 0.2;

  /// Починає корпоративну оренду.
  factory CorporateBikeRental.start({
    required String bikeNumber,
    required String pickupStation,
    required Tariff tariff,
    required String companyName,
    DateTime? startedAt,
  }) {
    if (companyName.trim().isEmpty) {
      throw ArgumentError.value(companyName, 'companyName', 'порожня назва');
    }
    final rental = BikeRental.start(
      bikeNumber: bikeNumber,
      pickupStation: pickupStation,
      tariff: tariff,
      startedAt: startedAt,
    );
    return CorporateBikeRental._(
      bikeNumber: rental.bikeNumber,
      pickupStation: rental.pickupStation,
      startedAt: rental.startedAt,
      tariff: rental.tariff,
      companyName: companyName.trim(),
    );
  }

  /// Вартість після корпоративної знижки.
  @override
  int costAt(DateTime moment) {
    final full = super.costAt(moment);
    return full - (full * discount).round();
  }
}
