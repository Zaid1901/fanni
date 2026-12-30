import 'package:material_ui/material_ui.dart';

import '../data/app_state.dart';
import '../data/data_source.dart';
import '../data/models.dart';
import '../theme/app_colors.dart';
import '../widgets/common.dart';
import 'login_screen.dart';

/// Edit name, phone and area, or delete the account.
class EditProfileScreen extends StatefulWidget {
  const EditProfileScreen({super.key});

  @override
  State<EditProfileScreen> createState() => _EditProfileScreenState();
}

class _EditProfileScreenState extends State<EditProfileScreen> {
  final _formKey = GlobalKey<FormState>();
  final _name = TextEditingController();
  final _phone = TextEditingController();
  final _bio = TextEditingController();
  int? _areaId;
  String? _error;
  bool _busy = false;

  @override
  void initState() {
    super.initState();
    _load();
  }

  @override
  void dispose() {
    _name.dispose();
    _phone.dispose();
    _bio.dispose();
    super.dispose();
  }

  Future<void> _load() async {
    try {
      final p = await AppState.instance.source.profile();
      if (!mounted) return;
      setState(() {
        _name.text = p.name;
        _phone.text = p.phone;
        _bio.text = p.bio;
        _areaId = p.areaId;
      });
    } on FanniException catch (e) {
      if (mounted) setState(() => _error = e.message);
    }
  }

  Future<void> _save() async {
    if (!_formKey.currentState!.validate() || _busy) return;
    _busy = true;
    final ok = await attempt(
      context,
      () => AppState.instance.saveProfile(
        Profile(
          name: _name.text.trim(),
          phone: _phone.text.trim(),
          areaId: _areaId!,
          bio: _bio.text.trim(),
        ),
      ),
    );
    _busy = false;
    if (!ok || !mounted) return;
    ScaffoldMessenger.of(context)
        .showSnackBar(const SnackBar(content: Text('انحفظت معلوماتك')));
    Navigator.of(context).pop();
  }

  Future<void> _delete() async {
    final field = TextEditingController();
    final password = await showDialog<String>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('تحذف حسابك؟'),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Text('بتنحذف معلوماتك وطلباتك وصورك، وما بترجع.'),
            const SizedBox(height: 12),
            TextField(
              controller: field,
              obscureText: true,
              decoration: const InputDecoration(hintText: 'كلمة المرور'),
            ),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(context).pop(),
            child: const Text('خلّيه'),
          ),
          FilledButton(
            style: FilledButton.styleFrom(backgroundColor: AppColors.danger),
            onPressed: () => Navigator.of(context).pop(field.text),
            child: const Text('احذف الحساب'),
          ),
        ],
      ),
    );
    if (password == null || !mounted) return;
    final ok = await attempt(
      context,
      () => AppState.instance.deleteAccount(password),
    );
    if (!ok || !mounted) return;
    Navigator.of(context).pushAndRemoveUntil(
      MaterialPageRoute(builder: (_) => const LoginScreen()),
      (_) => false,
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('معلوماتي')),
      body: _areaId == null
          ? Center(
              child: _error == null
                  ? const CircularProgressIndicator()
                  : Text(_error!),
            )
          : SingleChildScrollView(
              padding: const EdgeInsets.fromLTRB(20, 8, 20, 28),
              child: Form(
                key: _formKey,
                child: Column(
                  children: [
                    LabeledField(
                      label: 'الاسم الكامل',
                      child: TextFormField(
                        controller: _name,
                        maxLength: 80,
                        validator: (v) => (v?.trim().length ?? 0) < 3
                            ? 'اكتب اسمك الكامل'
                            : null,
                      ),
                    ),
                    LabeledField(
                      label: 'رقم التلفون',
                      child: TextFormField(
                        controller: _phone,
                        keyboardType: TextInputType.phone,
                        textDirection: TextDirection.ltr,
                        textAlign: TextAlign.end,
                        validator: (v) =>
                            RegExp(r'^07\d{8}$').hasMatch(v?.trim() ?? '')
                            ? null
                            : 'اكتب رقم من 10 خانات بيبدأ بـ 07',
                      ),
                    ),
                    const SizedBox(height: 16),
                    LabeledField(
                      label: 'المنطقة',
                      child: AreaField(
                        initialId: _areaId,
                        onChanged: (a) => _areaId = a?.id ?? _areaId,
                      ),
                    ),
                    if (AppState.instance.isTech) ...[
                      const SizedBox(height: 16),
                      LabeledField(
                        label: 'نبذة عنك',
                        child: TextFormField(
                          controller: _bio,
                          maxLength: 300,
                          maxLines: 3,
                        ),
                      ),
                    ],
                    const SizedBox(height: 22),
                    PillButton(label: 'احفظ', onPressed: _save),
                    const SizedBox(height: 10),
                    TextButton(
                      style: TextButton.styleFrom(
                        foregroundColor: AppColors.danger,
                      ),
                      onPressed: _delete,
                      child: const Text('احذف حسابي'),
                    ),
                  ],
                ),
              ),
            ),
    );
  }
}
