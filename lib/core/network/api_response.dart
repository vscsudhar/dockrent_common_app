class ApiMeta {
  final int currentPage;
  final int lastPage;
  final int perPage;
  final int total;

  const ApiMeta({
    required this.currentPage,
    required this.lastPage,
    required this.perPage,
    required this.total,
  });

  factory ApiMeta.fromJson(Map<String, dynamic> json) {
    return ApiMeta(
      currentPage: (json['current_page'] as num?)?.toInt() ?? 1,
      lastPage: (json['last_page'] as num?)?.toInt() ?? 1,
      perPage: (json['per_page'] as num?)?.toInt() ?? 15,
      total: (json['total'] as num?)?.toInt() ?? 0,
    );
  }
}

class ApiResponse<T> {
  final bool success;
  final String message;
  final T? data;
  final Map<String, List<String>>? errors;
  final ApiMeta? meta;

  const ApiResponse({
    required this.success,
    required this.message,
    this.data,
    this.errors,
    this.meta,
  });

  factory ApiResponse.fromJson(
    Map<String, dynamic> json, [
    T Function(dynamic rawData)? dataParser,
  ]) {
    final rawData = json['data'];
    final parsedData = dataParser != null && rawData != null
        ? dataParser(rawData)
        : rawData as T?;

    final rawErrors = json['errors'];
    Map<String, List<String>>? parsedErrors;
    if (rawErrors is Map<String, dynamic>) {
      parsedErrors = rawErrors.map(
        (key, value) => MapEntry(
          key,
          value is List
              ? value.map((e) => e.toString()).toList()
              : [value.toString()],
        ),
      );
    }

    final rawMeta = json['meta'];
    final parsedMeta =
        rawMeta is Map<String, dynamic> ? ApiMeta.fromJson(rawMeta) : null;

    return ApiResponse<T>(
      success: json['success'] == true,
      message: (json['message'] as String?) ?? '',
      data: parsedData,
      errors: parsedErrors,
      meta: parsedMeta,
    );
  }
}
