/// The animals a business can care for. The enum name is the value stored in the database.
enum PetType {
  dog('Dogs', 'Dog'),
  cat('Cats', 'Cat'),
  bird('Birds', 'Bird'),
  rabbit('Rabbits', 'Rabbit'),
  fish('Fish', 'Fish'),
  farm('Farm animals', 'Farm animal'),
  exotic('Other pets', 'Other pet');

  const PetType(this.label, this.single);

  final String label;
  final String single;

  static List<PetType> parseList(Object? value) {
    final names = (value as List?) ?? const [];
    return [...values.where((type) => names.contains(type.name))];
  }
}
