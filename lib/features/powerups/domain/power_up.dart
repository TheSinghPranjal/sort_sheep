enum PowerUp {
  undo(startCount: 0, price: 0),
  hint(startCount: 5, price: 15),
  shuffle(startCount: 2, price: 30),
  addHedge(startCount: 3, price: 25);

  const PowerUp({required this.startCount, required this.price});

  final int startCount;

  /// Coins for one more use once the free ones are gone.
  final int price;

  /// Undo never runs out.
  bool get isUnlimited => price == 0;
}
