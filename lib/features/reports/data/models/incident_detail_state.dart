class IncidentDetailState {

  final bool isLoading;
  final Map<String, dynamic> incident;
  /// Quién creó la incidencia ({name, email}); solo se carga para admin/entidad.
  final Map<String, dynamic>? author;

  IncidentDetailState({
    this.isLoading = false,
    this.incident = const {},
    this.author,
  });

  IncidentDetailState copyWith({
    bool? isLoading,
    Map<String, dynamic>? incident,
    Map<String, dynamic>? author,
    bool clearAuthor = false,
  }){
    return IncidentDetailState(
      incident: incident ?? this.incident,
      isLoading: isLoading ?? this.isLoading,
      author: clearAuthor ? null : (author ?? this.author),
    );
  }

}