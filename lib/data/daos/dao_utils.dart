int requireId(int? id, String modelName) {
  if (id == null) {
    throw ArgumentError.value(id, modelName, 'An id is required for update.');
  }
  return id;
}
