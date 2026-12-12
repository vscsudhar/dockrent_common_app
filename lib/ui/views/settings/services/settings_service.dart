import 'dart:typed_data';

import 'package:dio/dio.dart';
import 'package:dockrent_app/app/app.locator.dart';
import 'package:dockrent_app/core/network/api_client.dart';
import 'package:dockrent_app/ui/views/settings/models/settings_models.dart';

class SettingsService {
  final ApiClient _apiClient;

  SettingsService({ApiClient? apiClient})
      : _apiClient = apiClient ?? locator<ApiClient>();

  Map<String, dynamic> _asMap(dynamic raw) =>
      raw is Map<String, dynamic> ? raw : const {};

  Future<CompanyAllSettingsModel> getAllSettings() async {
    final res = await _apiClient.get<CompanyAllSettingsModel>(
      '/settings',
      dataParser: (raw) => CompanyAllSettingsModel.fromJson(_asMap(raw)),
    );
    return res.data ?? const CompanyAllSettingsModel();
  }

  Future<CompanyAppearanceModel> getAppearance() async {
    final res = await _apiClient.get<CompanyAppearanceModel>(
      '/settings/appearance',
      dataParser: (raw) => CompanyAppearanceModel.fromJson(_asMap(raw)),
    );
    return res.data ?? const CompanyAppearanceModel();
  }

  Future<List<CompanyModuleSettingItem>> getModules() async {
    final res = await _apiClient.get<List<CompanyModuleSettingItem>>(
      '/settings/modules',
      dataParser: (raw) {
        final list = _asMap(raw)['modules'] as List? ?? const [];
        return list
            .whereType<Map<String, dynamic>>()
            .map(CompanyModuleSettingItem.fromJson)
            .toList();
      },
    );
    return res.data ?? const [];
  }

  Future<CompanyProfileSettingsModel> updateProfile(
    Map<String, dynamic> payload,
  ) async {
    final res = await _apiClient.put<CompanyProfileSettingsModel>(
      '/settings/profile',
      data: payload,
      dataParser: (raw) => CompanyProfileSettingsModel.fromJson(_asMap(raw)),
    );
    return res.data ?? const CompanyProfileSettingsModel();
  }

  Future<CompanyPreferencesModel> updatePreferences(
    CompanyPreferencesModel prefs,
  ) async {
    final res = await _apiClient.put<CompanyPreferencesModel>(
      '/settings/preferences',
      data: prefs.toJson(),
      dataParser: (raw) => CompanyPreferencesModel.fromJson(_asMap(raw)),
    );
    return res.data ?? prefs;
  }

  Future<CompanyAppearanceModel> updateAppearance(
    CompanyAppearanceModel appearance,
  ) async {
    final res = await _apiClient.put<CompanyAppearanceModel>(
      '/settings/appearance',
      data: appearance.toJson(),
      dataParser: (raw) => CompanyAppearanceModel.fromJson(_asMap(raw)),
    );
    return res.data ?? appearance;
  }

  Future<CompanyDocumentSettingsModel> updateDocuments(
    CompanyDocumentSettingsModel docs,
  ) async {
    final res = await _apiClient.put<CompanyDocumentSettingsModel>(
      '/settings/documents',
      data: docs.toJson(),
      dataParser: (raw) => CompanyDocumentSettingsModel.fromJson(_asMap(raw)),
    );
    return res.data ?? docs;
  }

  Future<List<CompanyModuleSettingItem>> updateModules(
    List<CompanyModuleSettingItem> modules,
  ) async {
    final res = await _apiClient.put<List<CompanyModuleSettingItem>>(
      '/settings/modules',
      data: {
        'modules': modules
            .map((m) => {'slug': m.slug, 'is_enabled': m.isEnabled})
            .toList(),
      },
      dataParser: (raw) {
        final list = _asMap(raw)['modules'] as List? ?? const [];
        return list
            .whereType<Map<String, dynamic>>()
            .map(CompanyModuleSettingItem.fromJson)
            .toList();
      },
    );
    return res.data ?? modules;
  }

  Future<CompanyProfileSettingsModel> uploadLogo({
    required Uint8List bytes,
    required String filename,
  }) async {
    final formData = FormData.fromMap({
      'logo': MultipartFile.fromBytes(bytes, filename: filename),
    });
    final res = await _apiClient.post<CompanyProfileSettingsModel>(
      '/settings/logo',
      data: formData,
      options: Options(contentType: 'multipart/form-data'),
      dataParser: (raw) => CompanyProfileSettingsModel.fromJson(_asMap(raw)),
    );
    return res.data ?? const CompanyProfileSettingsModel();
  }

  Future<CompanyProfileSettingsModel> deleteLogo() async {
    final res = await _apiClient.delete<CompanyProfileSettingsModel>(
      '/settings/logo',
      dataParser: (raw) => CompanyProfileSettingsModel.fromJson(_asMap(raw)),
    );
    return res.data ?? const CompanyProfileSettingsModel();
  }
}
