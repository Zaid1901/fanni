import 'dart:typed_data';

import 'package:material_ui/material_ui.dart';

import '../data/app_state.dart';
import '../theme/app_colors.dart';
import '../widgets/common.dart';
import '../widgets/photo.dart';

/// The technician uploads the practice licence. The badge says "verified" only
/// after an administrator approves it.
class LicenceScreen extends StatefulWidget {
  const LicenceScreen({super.key});

  @override
  State<LicenceScreen> createState() => _LicenceScreenState();
}

class _LicenceScreenState extends State<LicenceScreen> {
  int _level = 3;
  Uint8List? _photo;
  bool _busy = false;

  Future<void> _submit() async {
    setState(() => _busy = true);
    final ok = await attempt(
      context,
      () => AppState.instance.run((s) => s.uploadLicence(_level, _photo!)),
    );
    if (!mounted) return;
    setState(() {
      _busy = false;
      if (ok) _photo = null;
    });
    if (ok) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('وصلتنا الشهادة، وهي قيد المراجعة')),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('شهادة المزاولة')),
      body: ListenableBuilder(
        listenable: AppState.instance,
        builder: (context, _) {
          final me = AppState.instance.me;
          return ListView(
            padding: const EdgeInsets.fromLTRB(20, 8, 20, 28),
            children: [
              if (me?.certLevel != null)
                Align(
                  alignment: AlignmentDirectional.centerStart,
                  child: CertBadge(
                    level: me!.certLevel!,
                    reviewed: me.certReviewed,
                  ),
                )
              else
                const Text(
                  'لسا ما في شهادة مقبولة على ملفك.',
                  style: TextStyle(color: AppColors.muted),
                ),
              const SizedBox(height: 22),
              const SectionTitle('ارفع شهادة جديدة'),
              const SizedBox(height: 12),
              Wrap(
                spacing: 8,
                children: [
                  for (final l in const [2, 3, 4])
                    ChoiceChip(
                      label: Text(CertBadge.levelName(l)),
                      selected: _level == l,
                      showCheckmark: false,
                      selectedColor: AppColors.light,
                      backgroundColor: AppColors.surface,
                      side: BorderSide.none,
                      shape: const StadiumBorder(),
                      onSelected: (_) => setState(() => _level = l),
                    ),
                ],
              ),
              const SizedBox(height: 14),
              PhotoPickerTile(
                image: _photo,
                hint: 'أضف صورة واضحة للشهادة. ما بيشوفها غير المشرف.',
                onChanged: (b) => setState(() => _photo = b),
              ),
              const SizedBox(height: 20),
              PillButton(
                label: 'ابعت للمراجعة',
                onPressed: _photo == null || _busy ? null : _submit,
              ),
            ],
          );
        },
      ),
    );
  }
}
