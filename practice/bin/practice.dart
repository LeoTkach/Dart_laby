/// Оренда велосипеда за один день прокату.
typedef Rental = ({
  String bike,
  String station,
  int minutes,
  int cost,
  bool isElectric,
});

/// Контрольні оренди з умови варіанта Б.
const rentals = <Rental>[
  (bike: 'B-014', station: 'Центр', minutes: 35, cost: 105, isElectric: false),
  (bike: 'E-203', station: 'Парк', minutes: 90, cost: 360, isElectric: true),
  (bike: 'B-027', station: 'Центр', minutes: 15, cost: 45, isElectric: false),
  (bike: 'E-118', station: 'Вокзал', minutes: 70, cost: 280, isElectric: true),
  (bike: 'B-031', station: 'Парк', minutes: 120, cost: 300, isElectric: false),
  (bike: 'E-205', station: 'Центр', minutes: 25, cost: 100, isElectric: true),
];

/// Поріг довгої оренди в хвилинах.
const minMinutes = 60;

/// Станція, для якої друкується окремий список велосипедів.
const stationFilter = 'Центр';

/// Сума вартості всіх оренд.
int revenue(List<Rental> rentals) {
  return rentals.fold(0, (sum, rental) => sum + rental.cost);
}

/// Номери велосипедів, виданих на [station].
List<String> bikesFrom(List<Rental> rentals, String station) {
  return rentals
      .where((rental) => rental.station == station)
      .map((rental) => rental.bike)
      .toList();
}

/// Скільки оренд тривали не коротше за [minMinutes].
int countLong(List<Rental> rentals, int minMinutes) {
  return rentals.where((rental) => rental.minutes >= minMinutes).length;
}

/// Сума хвилин за кожною станцією видачі.
Map<String, int> minutesByStation(List<Rental> rentals) {
  return rentals.fold(<String, int>{}, (totals, rental) {
    totals[rental.station] = (totals[rental.station] ?? 0) + rental.minutes;
    return totals;
  });
}

/// Тривалість у хвилинах для рядка звіту.
String formatMinutes(int minutes) => '$minutes хв';

/// Рядок однієї оренди.
String describe(
  Rental rental, {
  bool withStation = true,
  bool upperCase = false,
}) {
  final text = StringBuffer(
    '${rental.bike}: ${rental.minutes} хв, ${rental.cost} грн',
  );
  if (withStation) {
    text.write(' (${rental.station})');
  }
  final line = text.toString();
  return upperCase ? line.toUpperCase() : line;
}

/// Друкує оренди. За [onlyElectric] лишає лише електровелосипеди.
void printReport(List<Rental> rentals, {bool onlyElectric = false}) {
  final selected = rentals.where(
    (rental) => !onlyElectric || rental.isElectric,
  );
  for (final rental in selected) {
    print(describe(rental, upperCase: false));
  }
}

/// Друкує денний звіт. Вивід збігається з контрольним прикладом варіанта Б.
void main() {
  print('Виручка: ${revenue(rentals)} грн');
  print('Станція: ${bikesFrom(rentals, stationFilter)}');
  print('Довгих оренд: ${countLong(rentals, minMinutes)}');
  final formatted = rentals.map((rental) => rental.minutes).map(formatMinutes);
  print('Тривалості: ${formatted.join(', ')}');
  for (final entry in minutesByStation(rentals).entries) {
    print('  ${entry.key}: ${formatMinutes(entry.value)}');
  }
  printReport(rentals, onlyElectric: true);
}
