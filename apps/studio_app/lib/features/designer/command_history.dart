/// Command Pattern Undo/Redo stack for 60fps 2D label canvas operations.
library;

/// Reversible editing operation carrying a human-readable description.
abstract interface class EditorCommand<TState> {
  String get description;
  TState execute(TState current);
  TState undo(TState current);
}

/// Functional command implementation avoiding boilerplate subclasses.
class LambdaEditorCommand<TState> implements EditorCommand<TState> {
  const LambdaEditorCommand({
    required this.description,
    required TState Function(TState) onExecute,
    required TState Function(TState) onUndo,
  }) : _onExecute = onExecute,
       _onUndo = onUndo;

  @override
  final String description;
  final TState Function(TState) _onExecute;
  final TState Function(TState) _onUndo;

  @override
  TState execute(TState current) => _onExecute(current);

  @override
  TState undo(TState current) => _onUndo(current);
}

/// Bounded undo/redo command history controller.
class EditorHistoryStack<TState> {
  EditorHistoryStack({this.maxEntries = 100});

  final int maxEntries;
  final List<EditorCommand<TState>> _undoStack = [];
  final List<EditorCommand<TState>> _redoStack = [];

  bool get canUndo => _undoStack.isNotEmpty;
  bool get canRedo => _redoStack.isNotEmpty;
  String? get undoLabel => canUndo ? _undoStack.last.description : null;
  String? get redoLabel => canRedo ? _redoStack.last.description : null;

  TState run(EditorCommand<TState> command, TState current) {
    final next = command.execute(current);
    _undoStack.add(command);
    if (_undoStack.length > maxEntries) {
      _undoStack.removeAt(0);
    }
    _redoStack.clear();
    return next;
  }

  TState undo(TState current) {
    if (!canUndo) return current;
    final cmd = _undoStack.removeLast();
    _redoStack.add(cmd);
    return cmd.undo(current);
  }

  TState redo(TState current) {
    if (!canRedo) return current;
    final cmd = _redoStack.removeLast();
    _undoStack.add(cmd);
    return cmd.execute(current);
  }

  void clear() {
    _undoStack.clear();
    _redoStack.clear();
  }
}
