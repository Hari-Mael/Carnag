import 'dart:math';

abstract interface class RandomSource {
  double range(double min, double max);
  double next();
}

class SystemRandomSource implements RandomSource {
  SystemRandomSource([int? seed]) : _random = seed == null ? Random() : Random(seed);

  final Random _random;

  @override
  double range(double min, double max) => min + _random.nextDouble() * (max - min);

  @override
  double next() => _random.nextDouble();
}
