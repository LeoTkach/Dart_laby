/// Скільки згенерованих залишків бере участь у важкому підрахунку.
const heavySize = 180000000;

/// Синхронно згортає великий масив вартостей залишку.
///
/// Це навмисно важке обчислення, його має сенс виносити в ізолят.
int scoreStock(int size) {
  var score = 0;
  for (var i = 0; i < size; i++) {
    final quantity = (i % 40) + 1;
    final priceCents = 100 + (i % 250);
    score = (score + quantity * priceCents) & 0x7fffffff;
  }
  return score;
}
