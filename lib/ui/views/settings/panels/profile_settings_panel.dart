import 'package:dockrent_app/ui/views/settings/settings_viewmodel.dart';
import 'package:file_picker/file_picker.dart';
import 'package:flutter/material.dart';

class ProfileSettingsPanel extends StatefulWidget {
  final SettingsViewModel vm;

  const ProfileSettingsPanel({super.key, required this.vm});

  @override
  State<ProfileSettingsPanel> createState() => _ProfileSettingsPanelState();
}

class _ProfileSettingsPanelState extends State<ProfileSettingsPanel> {
  final _formKey = GlobalKey<FormState>();
  late TextEditingController _name;
  late TextEditingController _legalName;
  late TextEditingController _email;
  late TextEditingController _phone;
  late TextEditingController _gst;
  late TextEditingController _pan;
  late TextEditingController _address;
  late TextEditingController _city;
  late TextEditingController _state;
  late TextEditingController _pincode;
  late TextEditingController _website;
  late TextEditingController _tagline;
  int _lastCompanyId = -1;
  String _lastProfileSignature = '';

  @override
  void initState() {
    super.initState();
    _initControllers();
  }

  String _profileSignature(dynamic p) =>
      '${p.id}|${p.name}|${p.legalName}|${p.email}|${p.phone}|${p.gstNumber}|${p.panNumber}|${p.address}|${p.city}|${p.state}|${p.pincode}|${p.website}|${p.tagline}';

  void _initControllers() {
    final p = widget.vm.profile;
    _lastCompanyId = p.id;
    _lastProfileSignature = _profileSignature(p);
    _name = TextEditingController(text: p.name);
    _legalName = TextEditingController(text: p.legalName ?? '');
    _email = TextEditingController(text: p.email ?? '');
    _phone = TextEditingController(text: p.phone ?? '');
    _gst = TextEditingController(text: p.gstNumber ?? '');
    _pan = TextEditingController(text: p.panNumber ?? '');
    _address = TextEditingController(text: p.address ?? '');
    _city = TextEditingController(text: p.city ?? '');
    _state = TextEditingController(text: p.state ?? '');
    _pincode = TextEditingController(text: p.pincode ?? '');
    _website = TextEditingController(text: p.website ?? '');
    _tagline = TextEditingController(text: p.tagline ?? '');
  }

  @override
  void didUpdateWidget(covariant ProfileSettingsPanel oldWidget) {
    super.didUpdateWidget(oldWidget);
    final p = widget.vm.profile;
    final sig = _profileSignature(p);
    if (p.id != _lastCompanyId || sig != _lastProfileSignature) {
      _lastCompanyId = p.id;
      _lastProfileSignature = sig;
      _name.text = p.name;
      _legalName.text = p.legalName ?? '';
      _email.text = p.email ?? '';
      _phone.text = p.phone ?? '';
      _gst.text = p.gstNumber ?? '';
      _pan.text = p.panNumber ?? '';
      _address.text = p.address ?? '';
      _city.text = p.city ?? '';
      _state.text = p.state ?? '';
      _pincode.text = p.pincode ?? '';
      _website.text = p.website ?? '';
      _tagline.text = p.tagline ?? '';
    }
  }

  @override
  void dispose() {
    for (final c in [
      _name,
      _legalName,
      _email,
      _phone,
      _gst,
      _pan,
      _address,
      _city,
      _state,
      _pincode,
      _website,
      _tagline,
    ]) {
      c.dispose();
    }
    super.dispose();
  }

  String? _nullIfEmpty(TextEditingController c) {
    final t = c.text.trim();
    return t.isEmpty ? null : t;
  }

  Future<void> _submit() async {
    if (!(_formKey.currentState?.validate() ?? false)) return;
    await widget.vm.saveProfile({
      'name': _name.text.trim(),
      'legal_name': _nullIfEmpty(_legalName),
      'email': _nullIfEmpty(_email),
      'phone': _nullIfEmpty(_phone),
      'gst_number': _nullIfEmpty(_gst),
      'pan_number': _nullIfEmpty(_pan),
      'address': _nullIfEmpty(_address),
      'city': _nullIfEmpty(_city),
      'state': _nullIfEmpty(_state),
      'pincode': _nullIfEmpty(_pincode),
      'website': _nullIfEmpty(_website),
      'tagline': _nullIfEmpty(_tagline),
    });
  }

  Future<void> _pickAndUploadLogo() async {
    final files = await FilePicker.pickFiles(type: FileType.image);
    if (files.isEmpty) return;
    final file = files.first;
    final bytes = await file.xFile.readAsBytes();
    if (bytes.isEmpty) return;
    await widget.vm.uploadLogo(bytes, file.name);
  }

  @override
  Widget build(BuildContext context) {
    final vm = widget.vm;
    final p = vm.profile;
    final editable = vm.canEdit && !vm.isSaving;
    final hasLogo = p.logo != null && p.logo!.startsWith('http');

    return Form(
      key: _formKey,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Container(
            padding: const EdgeInsets.all(14),
            decoration: BoxDecoration(
              border: Border.all(
                color: Theme.of(context).colorScheme.outlineVariant,
              ),
              borderRadius: BorderRadius.circular(12),
            ),
            child: Row(
              children: [
                Container(
                  width: 56,
                  height: 56,
                  decoration: BoxDecoration(
                    color:
                        Theme.of(context).colorScheme.surfaceContainerHighest,
                    borderRadius: BorderRadius.circular(10),
                  ),
                  clipBehavior: Clip.antiAlias,
                  child: hasLogo
                      ? Image.network(
                          p.logo!,
                          key: ValueKey(p.logo!),
                          fit: BoxFit.cover,
                          errorBuilder: (_, __, ___) => const Icon(
                            Icons.business_outlined,
                            size: 28,
                          ),
                        )
                      : const Icon(Icons.business_outlined, size: 28),
                ),
                const SizedBox(width: 14),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'Company Logo',
                        style: Theme.of(context).textTheme.titleSmall?.copyWith(
                              fontWeight: FontWeight.w700,
                            ),
                      ),
                      const SizedBox(height: 2),
                      Text(
                        'Shown in sidebar and printed invoices (PNG/JPG/WEBP, max 2 MB)',
                        style: Theme.of(context).textTheme.bodySmall?.copyWith(
                              color: Theme.of(context)
                                  .colorScheme
                                  .onSurfaceVariant,
                            ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(width: 8),
                Wrap(
                  spacing: 8,
                  runSpacing: 8,
                  children: [
                    OutlinedButton.icon(
                      onPressed: editable ? _pickAndUploadLogo : null,
                      icon: const Icon(Icons.upload_outlined, size: 18),
                      label: Text(hasLogo ? 'Change' : 'Upload'),
                    ),
                    if (hasLogo)
                      TextButton.icon(
                        onPressed: editable ? vm.deleteLogo : null,
                        icon: const Icon(Icons.delete_outline, size: 18),
                        label: const Text('Remove'),
                      ),
                  ],
                ),
              ],
            ),
          ),
          const SizedBox(height: 16),
          _twoCol(
            context,
            [
              _field(
                controller: _name,
                label: 'Company Name *',
                enabled: editable,
                errorText: vm.fieldError('name'),
                validator: (v) =>
                    (v == null || v.trim().isEmpty) ? 'Required' : null,
              ),
              _field(
                controller: _legalName,
                label: 'Legal Name',
                enabled: editable,
                errorText: vm.fieldError('legal_name'),
              ),
              _field(
                controller: _email,
                label: 'Email',
                enabled: editable,
                errorText: vm.fieldError('email'),
              ),
              _field(
                controller: _phone,
                label: 'Phone',
                enabled: editable,
                errorText: vm.fieldError('phone'),
              ),
              _field(
                controller: _gst,
                label: 'GSTIN',
                enabled: editable,
                errorText: vm.fieldError('gst_number'),
              ),
              _field(
                controller: _pan,
                label: 'PAN',
                enabled: editable,
                errorText: vm.fieldError('pan_number'),
              ),
              _field(
                controller: _website,
                label: 'Website',
                enabled: editable,
                errorText: vm.fieldError('website'),
              ),
              _field(
                controller: _tagline,
                label: 'Tagline',
                enabled: editable,
                errorText: vm.fieldError('tagline'),
              ),
              _field(
                controller: _city,
                label: 'City',
                enabled: editable,
                errorText: vm.fieldError('city'),
              ),
              _field(
                controller: _state,
                label: 'State',
                enabled: editable,
                errorText: vm.fieldError('state'),
              ),
              _field(
                controller: _pincode,
                label: 'Pincode',
                enabled: editable,
                errorText: vm.fieldError('pincode'),
              ),
            ],
          ),
          const SizedBox(height: 12),
          TextFormField(
            controller: _address,
            enabled: editable,
            maxLines: 3,
            decoration: InputDecoration(
              labelText: 'Address',
              errorText: vm.fieldError('address'),
            ),
          ),
          if (vm.canEdit) ...[
            const SizedBox(height: 16),
            Align(
              alignment: Alignment.centerRight,
              child: FilledButton.icon(
                onPressed: vm.isSaving ? null : _submit,
                icon: vm.isSaving
                    ? const SizedBox(
                        width: 16,
                        height: 16,
                        child: CircularProgressIndicator(strokeWidth: 2),
                      )
                    : const Icon(Icons.save_outlined),
                label: Text(vm.isSaving ? 'Saving...' : 'Save Profile'),
              ),
            ),
          ],
        ],
      ),
    );
  }

  Widget _field({
    required TextEditingController controller,
    required String label,
    required bool enabled,
    String? errorText,
    String? Function(String?)? validator,
  }) {
    return TextFormField(
      controller: controller,
      enabled: enabled,
      validator: validator,
      decoration: InputDecoration(
        labelText: label,
        errorText: errorText,
      ),
    );
  }

  Widget _twoCol(BuildContext context, List<Widget> children) {
    return LayoutBuilder(
      builder: (context, constraints) {
        final w = constraints.maxWidth;
        final cols = w >= 640 ? 2 : 1;
        const spacing = 12.0;
        final itemWidth = (w - (spacing * (cols - 1))) / cols;
        return Wrap(
          spacing: spacing,
          runSpacing: spacing,
          children: children
              .map((c) => SizedBox(width: itemWidth, child: c))
              .toList(),
        );
      },
    );
  }
}
