import 'package:meta/meta.dart';

/// One step of the score ladder. [points] is unique across steps.
@immutable
final class LadderStep {
  const LadderStep({
    required this.id,
    required this.points,
    required this.name,
    this.description,
  });

  /// The longest allowed [description], in characters.
  static const maxDescriptionLength = 140;

  final int? id;
  final int points;
  final String name;
  final String? description;
}
