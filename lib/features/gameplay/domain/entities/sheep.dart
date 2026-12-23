/// One sheep. Its pose is a presentation concern and deliberately absent.
class Sheep {
  const Sheep({required this.id, required this.colorId});

  final int id;
  final int colorId;

  @override
  bool operator ==(Object other) =>
      other is Sheep && other.id == id && other.colorId == colorId;

  @override
  int get hashCode => Object.hash(id, colorId);

  @override
  String toString() => 'Sheep($id, color $colorId)';
}
