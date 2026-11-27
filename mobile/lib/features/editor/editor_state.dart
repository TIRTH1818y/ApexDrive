// lib/features/editor/editor_state.dart
// Immutable editor state with undo/redo history.

import '../../core/models/layout_model.dart';

class EditorState {
  final String layoutId;
  final List<ControlDefinition> controls;
  final String? selectedId;
  final bool gridEnabled;
  final bool snapToGrid;
  final double gridSize;
  final bool isDirty;

  // Undo/redo
  final List<List<ControlDefinition>> _undoStack;
  final List<List<ControlDefinition>> _redoStack;

  const EditorState({
    required this.layoutId,
    required this.controls,
    this.selectedId,
    this.gridEnabled = false,
    this.snapToGrid = false,
    this.gridSize = 20.0,
    this.isDirty = false,
    List<List<ControlDefinition>>? undoStack,
    List<List<ControlDefinition>>? redoStack,
  })  : _undoStack = undoStack ?? const [],
        _redoStack = redoStack ?? const [];

  bool get canUndo => _undoStack.isNotEmpty;
  bool get canRedo => _redoStack.isNotEmpty;
  ControlDefinition? get selectedControl => selectedId != null
      ? controls.where((c) => c.id == selectedId).firstOrNull
      : null;

  EditorState _pushUndo(List<ControlDefinition> previous) => copyWith(
        undoStack: [..._undoStack, previous],
        redoStack: [],
        isDirty: true,
      );

  EditorState undo() {
    if (!canUndo) return this;
    final prev = _undoStack.last;
    return copyWith(
      controls: prev,
      undoStack: _undoStack.sublist(0, _undoStack.length - 1),
      redoStack: [..._redoStack, controls],
      isDirty: true,
    );
  }

  EditorState redo() {
    if (!canRedo) return this;
    final next = _redoStack.last;
    return copyWith(
      controls: next,
      undoStack: [..._undoStack, controls],
      redoStack: _redoStack.sublist(0, _redoStack.length - 1),
      isDirty: true,
    );
  }

  EditorState addControl(ControlDefinition def) =>
      _pushUndo(controls).copyWith(controls: [...controls, def]);

  EditorState updateControl(ControlDefinition updated) {
    final prev = List<ControlDefinition>.from(controls);
    return _pushUndo(prev).copyWith(
      controls: controls.map((c) => c.id == updated.id ? updated : c).toList(),
    );
  }

  EditorState deleteControl(String id) {
    final prev = List<ControlDefinition>.from(controls);
    return _pushUndo(prev).copyWith(
      controls: controls.where((c) => c.id != id).toList(),
      clearSelection: selectedId == id,
    );
  }

  EditorState duplicateControl(String id, String newId) {
    final src = controls.firstWhere((c) => c.id == id);
    final copy = src.copyWith(
      id: newId,
      nx: (src.nx + 0.04).clamp(0.0, 0.9),
      ny: (src.ny + 0.04).clamp(0.0, 0.9),
    );
    final prev = List<ControlDefinition>.from(controls);
    return _pushUndo(prev).copyWith(controls: [...controls, copy]);
  }

  EditorState moveControl(
      String id, double dx, double dy, double canvasW, double canvasH) {
    final def = controls.firstWhere((c) => c.id == id);
    double nx = def.nx + dx / canvasW;
    double ny = def.ny + dy / canvasH;

    if (snapToGrid) {
      final gs = gridSize / canvasW;
      nx = (nx / gs).round() * gs;
      final gsH = gridSize / canvasH;
      ny = (ny / gsH).round() * gsH;
    }

    nx = nx.clamp(0.0, 1.0 - def.nw);
    ny = ny.clamp(0.0, 1.0 - def.nh);

    final updated = def.copyWith(nx: nx, ny: ny);
    return copyWith(
      controls: controls.map((c) => c.id == id ? updated : c).toList(),
      isDirty: true,
    );
  }

  EditorState bringForward(String id) {
    final def = controls.firstWhere((c) => c.id == id);
    final updated = def.copyWith(zOrder: def.zOrder + 1);
    final prev = List<ControlDefinition>.from(controls);
    return _pushUndo(prev).copyWith(
      controls: controls.map((c) => c.id == id ? updated : c).toList(),
    );
  }

  EditorState sendBackward(String id) {
    final def = controls.firstWhere((c) => c.id == id);
    final updated = def.copyWith(zOrder: (def.zOrder - 1).clamp(0, 999));
    final prev = List<ControlDefinition>.from(controls);
    return _pushUndo(prev).copyWith(
      controls: controls.map((c) => c.id == id ? updated : c).toList(),
    );
  }

  EditorState toggleLock(String id) {
    final def = controls.firstWhere((c) => c.id == id);
    final updated = def.copyWith(locked: !def.locked);
    return copyWith(
      controls: controls.map((c) => c.id == id ? updated : c).toList(),
      isDirty: true,
    );
  }

  EditorState resizeControl(String id, double dNw, double dNh) {
    final def = controls.where((c) => c.id == id).firstOrNull;
    if (def == null) return this;
    final newNw = (def.nw + dNw).clamp(0.04, 0.95);
    final newNh = (def.nh + dNh).clamp(0.04, 0.95);
    final updated = def.copyWith(nw: newNw, nh: newNh);
    return copyWith(
      controls: controls.map((c) => c.id == id ? updated : c).toList(),
      isDirty: true,
    );
  }

  EditorState resetControl(String id, ControlDefinition defaultDef) {
    return copyWith(
      controls: controls
          .map((c) =>
              c.id == id ? defaultDef.copyWith(id: id, nx: c.nx, ny: c.ny) : c)
          .toList(),
      isDirty: true,
    );
  }

  EditorState selectControl(String? id) =>
      id == null ? copyWith(clearSelection: true) : copyWith(selectedId: id);

  EditorState resetLayout(List<ControlDefinition> defaults) =>
      _pushUndo(controls).copyWith(controls: defaults, clearSelection: true);

  EditorState copyWith({
    String? layoutId,
    List<ControlDefinition>? controls,
    String? selectedId,
    bool clearSelection = false,
    bool? gridEnabled,
    bool? snapToGrid,
    double? gridSize,
    bool? isDirty,
    List<List<ControlDefinition>>? undoStack,
    List<List<ControlDefinition>>? redoStack,
  }) =>
      EditorState(
        layoutId: layoutId ?? this.layoutId,
        controls: controls ?? this.controls,
        selectedId: clearSelection ? null : (selectedId ?? this.selectedId),
        gridEnabled: gridEnabled ?? this.gridEnabled,
        snapToGrid: snapToGrid ?? this.snapToGrid,
        gridSize: gridSize ?? this.gridSize,
        isDirty: isDirty ?? this.isDirty,
        undoStack: undoStack ?? _undoStack,
        redoStack: redoStack ?? _redoStack,
      );
}
