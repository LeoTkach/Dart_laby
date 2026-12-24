// Прокат велосипедів «Колесо»: звіт за день.
// Програма працює правильно, але написана в імперативному стилі.

typedef Rental = ({
  String bike,
  String station,
  int minutes,
  int cost,
  bool isElectric,
});

const rentals = [
  (bike: 'B-014', station: 'Центр', minutes: 35, cost: 105, isElectric: false),
  (bike: 'E-203', station: 'Парк', minutes: 90, cost: 360, isElectric: true),
  (bike: 'B-027', station: 'Центр', minutes: 15, cost: 45, isElectric: false),
  (bike: 'E-118', station: 'Вокзал', minutes: 70, cost: 280, isElectric: true),
  (bike: 'B-031', station: 'Парк', minutes: 120, cost: 300, isElectric: false),
  (bike: 'E-205', station: 'Центр', minutes: 25, cost: 100, isElectric: true),
];

final Map<String, dynamic> settings = {'minMinutes': 60, 'station': 'Центр'};

int revenue(List rentals) {
  var sum = 0;
  for (var rental in rentals) {
    sum += rental.cost;
  }
  return sum;
}

List bikesFrom(List rentals, String station) {
  var result = [];
  for (var rental in rentals) {
    if (rental.station == station) {
      result.add(rental.bike);
    }
  }
  return result;
}

int countLong(List rentals, int minMinutes) {
  var count = 0;
  for (var rental in rentals) {
    if (rental.minutes >= minMinutes) {
      count++;
    }
  }
  return count;
}

Map<String, int> minutesByStation(List rentals) {
  var totals = <String, int>{};
  for (var rental in rentals) {
    totals[rental.station] = (totals[rental.station] ?? 0) + rental.minutes;
  }
  return totals;
}

formatMinutes(int minutes) => '$minutes хв';

String describe(Rental rental, bool withStation, bool upperCase) {
  var text = '${rental.bike}: ${rental.minutes} хв, ${rental.cost} грн';
  if (withStation) {
    text += ' (${rental.station})';
  }
  return upperCase ? text.toUpperCase() : text;
}

void printReport(List rentals, bool onlyElectric) {
  var selected = [];
  for (var rental in rentals) {
    if (!onlyElectric || rental.isElectric) {
      selected.add(rental);
    }
  }
  var lines = selected.map((rental) => describe(rental, true, false)).toList();
  lines.forEach((line) => print(line));
}

void main() {
  print('Виручка: ${revenue(rentals)} грн');
  print('Станція: ${bikesFrom(rentals, settings['station'])}');
  print('Довгих оренд: ${countLong(rentals, settings['minMinutes'])}');
  var durations = rentals.map((rental) => rental.minutes).toList();
  var formatted = durations.map((m) => formatMinutes(m)).join(', ');
  print('Тривалості: $formatted');
  minutesByStation(rentals).forEach((station, total) {
    print('  $station: ${formatMinutes(total)}');
  });
  printReport(rentals, true);
}
