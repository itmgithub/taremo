import 'package:characters/characters.dart';
import 'package:taremo/application/use_cases/after_change.dart';
import 'package:taremo/domain/models/ladder_step.dart';
import 'package:taremo/domain/repositories/ladder_repository.dart';
import 'package:taremo/domain/repositories/occurrence_repository.dart';
import 'package:taremo/domain/repositories/points_repository.dart';
import 'package:taremo/domain/repositories/scan_event_repository.dart';
import 'package:taremo/domain/repositories/unit_of_work.dart';

/// Sets the points total back to 0 (history is kept).
class ResetPoints {
  ResetPoints({required this._points});

  final PointsRepository _points;

  Future<void> call() => _points.reset();
}

/// Clears the history, including ignored scans (points are kept).
class ClearHistory {
  ClearHistory({
    required this._occurrences,
    required this._scanEvents,
    required this._unitOfWork,
    required this._afterChange,
  });

  final OccurrenceRepository _occurrences;
  final ScanEventRepository _scanEvents;
  final UnitOfWork _unitOfWork;
  final AfterChange _afterChange;

  Future<void> call() async {
    await _unitOfWork.run(() async {
      await _occurrences.clearHistory();
      await _scanEvents.clear();
    });
    await _afterChange();
  }
}

/// Why a ladder step could not be saved.
enum SaveLadderStepError {
  nameRequired,
  invalidPoints,
  descriptionTooLong,
  duplicatePoints,
}

/// Validates and stores a ladder step.
class SaveLadderStep {
  SaveLadderStep({required this._ladder});

  final LadderRepository _ladder;

  Future<SaveLadderStepError?> call(LadderStep step) async {
    if (step.name.trim().isEmpty) return SaveLadderStepError.nameRequired;
    if (step.points <= 0) return SaveLadderStepError.invalidPoints;
    // Counted like the text field counts: an emoji is one character.
    if ((step.description ?? '').characters.length >
        LadderStep.maxDescriptionLength) {
      return SaveLadderStepError.descriptionTooLong;
    }
    final saved = await _ladder.save(step);
    return saved ? null : SaveLadderStepError.duplicatePoints;
  }
}

/// Removes a ladder step; points already earned are kept.
class DeleteLadderStep {
  DeleteLadderStep({required this._ladder});

  final LadderRepository _ladder;

  Future<void> call(int id) => _ladder.delete(id);
}
