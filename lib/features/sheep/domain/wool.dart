/// Wool colours. A level's colour id is the index into [Wool.values].
enum Wool {
  pink,
  yellow,
  blue,
  purple,
  orange,
  green,
  red,
  cyan,
  white,
  lavender,
  chocolate,
  grey,
  navy;

  static Wool of(int colorId) => values[colorId];
}
