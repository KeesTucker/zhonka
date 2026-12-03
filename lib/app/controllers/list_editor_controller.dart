import '../../domain/models.dart';
import '../services.dart';
import 'base.dart';

final class ListEditorState {
  const ListEditorState({required this.original, required this.name, required this.colour});

  /// Null while creating a new list.
  final TaskList? original;
  final String name;
  final ListColour colour;

  bool get isNew => original == null;

  ListEditorState copyWith({String? name, ListColour? colour}) =>
      ListEditorState(original: original, name: name ?? this.name, colour: colour ?? this.colour);
}

class ListEditorController extends StateController<ListEditorState> {
  ListEditorController(this._services, {TaskList? list})
    : super(ListEditorState(original: list, name: list?.name ?? '', colour: list?.colour ?? ListColour.blue));

  final AppServices _services;

  void setName(String name) => emit(state.copyWith(name: name));
  void setColour(ListColour colour) => emit(state.copyWith(colour: colour));

  /// Returns an error message, or null once saved.
  Future<String?> save() async {
    if (state.name.trim().isEmpty) return 'Give the list a name';
    final original = state.original;
    if (original == null) {
      await _services.listEditing.createList(name: state.name, colour: state.colour);
    } else {
      await _services.listEditing.updateList(original, name: state.name, colour: state.colour);
    }
    return null;
  }

  Future<void> delete() => _services.listEditing.deleteList(state.original!);
}
