/// Command Pattern Undo/Redo stack for 60fps 2D label canvas operations.
///
/// Supports optional command coalescing (`coalesceKey`) so live typing or
/// continuous stepper adjustments update the canvas immediately on every edit
/// while collapsing consecutive edits on the same field into a single Undo step.
library;

/// Reversible editing operation carrying a human-readable description.
abstract interface class EditorCommand<TState> {
  String get description;

  /// Optional key used to merge consecutive live edits on the same field.
  String? get coalesceKey;

  TState execute(TState current);
  TState undo(TState current);
}

/// Functional command implementation avoiding boilerplate subclasses.
class LambdaEditorCommand<TState> implements EditorCommand<TState> {
  const LambdaEditorCommand({
    required this.description,
    required TState Function(TState) onExecute,
    required TState Function(TState) onUndo,
    this.coalesceKey,
  }) : _onExecute = onExecute,
       _onUndo = onUndo;

  @override
  final String description;

  @override
  final String? coalesceKey;

  final TState Function(TState) _onExecute;
  final TState Function(TState) _onUndo;

  @override
  TState execute(TState current) => _onExecute(current);

  @override
  TState undo(TState current) => _onUndo(current);
}

class _HistoryEntry<TState> {
  const _HistoryEntry({
    required this.command,
    required this.timestampMs,
  });

  final EditorCommand<TState> command;
  final int timestampMs;
}

/// Bounded undo/redo command history controller with optional edit coalescing.
class EditorHistoryStack<TState> {
  EditorHistoryStack({
    this.maxEntries = 100,
    this.coalesceWindowMs = 1500,
  });

  final int maxEntries;
  final int coalesceWindowMs;
  final List<_HistoryEntry<TState>> _undoStack = [];
  final List<EditorCommand<TState>> _redoStack = [];

  bool get canUndo => _undoStack.isNotEmpty;
  bool get canRedo => _redoStack.isNotEmpty;
  int get undoLength => _undoStack.length;
  String? get undoLabel => canUndo ? _undoStack.last.command.description : null;
  String? get redoLabel => canRedo ? _redoStack.last.description : null;

  TState run(
    EditorCommand<TState> command,
    TState current, {
    int? nowMs,
  }) {
    final ts = nowMs ?? DateTime.now().millisecondsSinceEpoch;
    final next = command.execute(current);
    final key = command.coalesceKey;

    if (key != null && _undoStack.isNotEmpty) {
      final last = _undoStack.last;
      if (last.command.coalesceKey == key &&
          (ts - last.timestampMs) <= coalesceWindowMs) {
        final merged = LambdaEditorCommand<TState>(
          description: command.description,
          coalesceKey: key,
          onExecute: command.execute,
          onUndo: last.command.undo,
        );
        _undoStack[_undoStack.length - 1] = _HistoryEntry(
          command: merged,
          timestampMs: ts,
        );
        _redoStack.clear();
        return next;
      }
    }

    _undoStack.add(_HistoryEntry(command: command, timestampMs: ts));
    if (_undoStack.length > maxEntries) {
      _undoStack.removeAt(0);
    }
    _redoStack.clear();
    return next;
  }

  TState undo(TState current) {
    if (!canUndo) return current;
    final entry = _undoStack.removeLast();
    _redoStack.add(entry.command);
    return entry.command.undo(current);
  }

  TState redo(TState current) {
    if (!canRedo) return current;
    final cmd = _redoStack.removeLast();
    _undoStack.add(
      _HistoryEntry(
        command: cmd,
        timestampMs: DateTime.now().millisecondsSinceEpoch,
      ),
    );
    return cmd.execute(current);
  }

  void clear() {
    _undoStack.clear();
    _redoStack.clear();
  }
}
