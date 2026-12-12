class TaxRateModel {
  static const List<String> defaultTaxTypes = ['gst', 'vat', 'cess', 'other'];

  final int id;
  final int? companyId;
  final String name;
  final String code;
  final double rate;
  final String taxType;
  final bool isDefault;
  final bool isActive;
  final DateTime? createdAt;
  final DateTime? updatedAt;

  const TaxRateModel({
    required this.id,
    this.companyId,
    required this.name,
    required this.code,
    required this.rate,
    this.taxType = 'gst',
    this.isDefault = false,
    this.isActive = true,
    this.createdAt,
    this.updatedAt,
  });

  String get formattedRate {
    if (rate == rate.roundToDouble()) {
      return '${rate.toInt()}%';
    }
    final fixed = rate.toStringAsFixed(2).replaceFirst(RegExp(r'0+$'), '');
    return '${fixed.endsWith('.') ? fixed.substring(0, fixed.length - 1) : fixed}%';
  }

  factory TaxRateModel.fromJson(Map<String, dynamic> json) {
    final rawRate = json['rate'];
    final parsedRate = rawRate is num
        ? rawRate.toDouble()
        : double.tryParse(rawRate?.toString() ?? '') ?? 0.0;

    final rawCreatedAt = json['created_at'] as String?;
    final rawUpdatedAt = json['updated_at'] as String?;

    return TaxRateModel(
      id: (json['id'] as num?)?.toInt() ?? 0,
      companyId: (json['company_id'] as num?)?.toInt(),
      name: (json['name'] as String?) ?? '',
      code: (json['code'] as String?) ?? '',
      rate: parsedRate,
      taxType: (json['tax_type'] as String?) ?? 'gst',
      isDefault: json['is_default'] == true,
      isActive: json['is_active'] is bool ? json['is_active'] as bool : true,
      createdAt: rawCreatedAt != null ? DateTime.tryParse(rawCreatedAt) : null,
      updatedAt: rawUpdatedAt != null ? DateTime.tryParse(rawUpdatedAt) : null,
    );
  }
}
