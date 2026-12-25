import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:taremo/application/providers.dart';
import 'package:taremo/domain/models/completion_method.dart';
import 'package:taremo/features/completion/task_code_screen.dart';
import 'package:taremo/features/scanner/scanner_screen.dart';
import 'package:taremo/ui/adaptive/adaptive_controls.dart';
import 'package:taremo/ui/adaptive/adaptive_scaffold.dart';

/// Completes the task [taskId], with the screen that fits its type. Opened
/// from the task list and from notifications.
class CompleteTaskScreen extends ConsumerWidget {
  const CompleteTaskScreen({required this.taskId, super.key});

  final int? taskId;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final tasks = ref.watch(tasksProvider).value;
    if (tasks == null) {
      return const AdaptiveScaffold(
        title: '',
        largeTitle: false,
        slivers: [
          SliverFillRemaining(child: Center(child: AdaptiveProgress())),
        ],
      );
    }
    final task = tasks.where((t) => t.id == taskId).firstOrNull;
    return switch (task?.completion) {
      QrCodeCompletion() => ScannerScreen(taskId: taskId),
      TaskCodeCompletion() => TaskCodeScreen(task: task!),
      // The task was deleted in the meantime: scan for any task.
      null => const ScannerScreen(),
    };
  }
}
