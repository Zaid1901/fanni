import 'dart:math';

import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';

import '../data/app_state.dart';
import '../data/data_source.dart';
import '../data/models.dart';
import '../theme/app_colors.dart';
import '../widgets/blob.dart';
import '../widgets/common.dart';
import '../widgets/winding_steps.dart';
import 'requests_screen.dart';

class RequestTrackingScreen extends StatefulWidget {
  const RequestTrackingScreen({super.key, required this.requestId});

  final int requestId;

  @override
  State<RequestTrackingScreen> createState() => _RequestTrackingScreenState();
}

class _RequestTrackingScreenState extends State<RequestTrackingScreen> {
  static const _steps = [
    StepItem('انبعث الطلب', 'وصل طلبك للفني', AppColors.yellow),
    StepItem('وصلك سعر تقريبي', 'راجع السعر ووافق عليه', AppColors.orange),
    StepItem('تحدد الموعد', 'الفني جاي على الموعد', AppColors.lilac),
    StepItem('خلص الشغل', 'قيّم تجربتك مع الفني', AppColors.brand),
  ];
  static const _tags = ['الالتزام بالوقت', 'النظافة', 'السعر', 'جودة الشغل'];

  int _stars = 0;
  final _picked = <String>{};
  bool _starError = false;

  final _comment = TextEditingController();
  final _from = TextEditingController();
  final _to = TextEditingController();
  final _note = TextEditingController();
  bool _busy = false;

  late JobRequest _r;

  @override
  void dispose() {
    _comment.dispose();
    _from.dispose();
    _to.dispose();
    _note.dispose();
    super.dispose();
  }

  Future<void> _run(
    Future<void> Function(DataSource s) change, [
    String? done,
  ]) async {
    if (_busy) return;
    setState(() => _busy = true);
    final ok = await attempt(context, () => AppState.instance.run(change));
    if (!mounted) return;
    setState(() => _busy = false);
    if (ok && done != null) {
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(done)));
    }
  }

  void _sendRating() {
    if (_stars == 0) {
      setState(() => _starError = true);
      return;
    }
    _run(
      (s) => s.rate(_r, _stars, _picked.toList(), _comment.text.trim()),
      'انحفظ تقييمك',
    );
  }

  void _sendQuote() {
    final from = int.tryParse(_from.text), to = int.tryParse(_to.text);
    if (from == null || to == null || from < 1 || from > to) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('اكتب سعرين: "من" أقل من "لـ" أو بيساويه'),
        ),
      );
      return;
    }
    _run(
      (s) => s.sendQuote(_r, from, to, _note.text.trim()),
      'انبعث السعر للزبون',
    );
  }

  @override
  Widget build(BuildContext context) => ListenableBuilder(
    listenable: AppState.instance,
    builder: (context, _) {
      final request = AppState.instance.request(widget.requestId);
      if (request == null) {
        return Scaffold(
          appBar: AppBar(title: const Text('متابعة الطلب')),
          body: const Center(child: CircularProgressIndicator()),
        );
      }
      _r = request;
      return _page(context);
    },
  );

  Widget _page(BuildContext context) {
    final asTech = AppState.instance.isTech;
    final hasQuote = _r.quoteFrom != null && _r.quoteTo != null;
    return Scaffold(
      appBar: AppBar(title: const Text('متابعة الطلب')),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(20, 8, 20, 28),
        children: [
          AppCard(
            child: Row(
              children: [
                BlobAvatar(
                  name: _r.tech.name,
                  color: _r.tech.trade.color,
                  size: 52,
                  seed: _r.tech.id,
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        _r.title,
                        style: const TextStyle(
                          fontWeight: FontWeight.w700,
                          fontSize: 16,
                        ),
                      ),
                      Text(
                        '${asTech ? _r.customerName : _r.tech.name} · ${_r.area} · ${_r.when}',
                        style: const TextStyle(
                          color: AppColors.muted,
                          fontSize: 12.5,
                        ),
                      ),
                    ],
                  ),
                ),
                StatusPill(status: _r.status),
              ],
            ),
          ),
          if (_r.details.isNotEmpty) ...[
            const SizedBox(height: 12),
            Text(_r.details, style: Theme.of(context).textTheme.bodyLarge),
          ],
          if (_r.phone != null) ...[
            const SizedBox(height: 12),
            AppCard(
              color: AppColors.surface,
              child: Row(
                children: [
                  const Icon(Icons.phone_outlined, color: AppColors.brand),
                  const SizedBox(width: 10),
                  Text(asTech ? 'رقم الزبون' : 'رقم الفني'),
                  const Spacer(),
                  Text(
                    _r.phone!,
                    textDirection: TextDirection.ltr,
                    style: const TextStyle(fontWeight: FontWeight.w700),
                  ),
                ],
              ),
            ),
          ],
          if (hasQuote) ...[
            const SizedBox(height: 12),
            Container(
              padding: const EdgeInsets.all(18),
              decoration: BoxDecoration(
                color: AppColors.deep,
                borderRadius: BorderRadius.circular(22),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Text(
                    'السعر التقريبي',
                    style: TextStyle(color: AppColors.light, fontSize: 13),
                  ),
                  const SizedBox(height: 2),
                  Text(
                    priceRange(_r.quoteFrom!, _r.quoteTo!),
                    style: const TextStyle(
                      color: AppColors.white,
                      fontWeight: FontWeight.w700,
                      fontSize: 24,
                    ),
                  ),
                  if (_r.quoteNote != null)
                    Text(
                      _r.quoteNote!,
                      style: const TextStyle(color: AppColors.white),
                    ),
                  const SizedBox(height: 4),
                  const Text(
                    'السعر النهائي بيتحدد بعد ما الفني يشوف المكان.',
                    style: TextStyle(color: AppColors.surface, fontSize: 12.5),
                  ),
                ],
              ),
            ),
          ],
          const SizedBox(height: 10),
          if (_r.status != RequestStatus.cancelled)
            WindingSteps(
              steps: _steps,
              // After rating, every step counts as finished.
              activeIndex: _r.status == RequestStatus.rated
                  ? _steps.length
                  : min(_r.status.index, _steps.length - 1),
              rowHeight: 92,
            ),
          const SizedBox(height: 10),
          if (asTech) _techActions() else _actions(),
        ],
      ),
    );
  }

  Widget _actions() {
    switch (_r.status) {
      case RequestStatus.sent:
        return Column(
          children: [
            const Text(
              'بنستنى رد الفني. بيوصلك إشعار أول ما يبعت السعر.',
              textAlign: TextAlign.center,
              style: TextStyle(color: AppColors.muted),
            ),
            const SizedBox(height: 12),
            if (!AppState.instance.source.live)
              PillButton(
                label: 'محاكاة رد الفني (للعرض فقط)',
                outlined: true,
                onPressed: () => _run((s) => s.sendQuote(_r, 40, 60, '')),
              ),
            TextButton(
              onPressed: () => _run((s) => s.cancelRequest(_r)),
              child: const Text('إلغاء الطلب'),
            ),
          ],
        );
      case RequestStatus.quoted:
        return Column(
          children: [
            PillButton(
              label: 'موافق على السعر',
              icon: Icons.check_rounded,
              onPressed: _busy
                  ? null
                  : () => _run((s) => s.acceptQuote(_r), 'تحدد الموعد'),
            ),
            TextButton(
              onPressed: () => _run((s) => s.declineQuote(_r)),
              child: const Text('السعر مش مناسب'),
            ),
          ],
        );
      case RequestStatus.scheduled:
        return Column(
          children: [
            const Text(
              'الفني بيعلّم الشغل إنه خلص، وبعدها بتقيّمه.',
              textAlign: TextAlign.center,
              style: TextStyle(color: AppColors.muted),
            ),
            if (!AppState.instance.source.live) ...[
              const SizedBox(height: 12),
              PillButton(
                label: 'محاكاة: الفني خلّص الشغل (للعرض فقط)',
                outlined: true,
                onPressed: () => _run((s) => s.markDone(_r)),
              ),
            ],
          ],
        );
      case RequestStatus.done:
        return AppCard(
          padding: const EdgeInsets.all(18),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                'كيف كان الشغل؟',
                style: Theme.of(context).textTheme.titleLarge,
              ),
              const SizedBox(height: 6),
              Row(
                children: [
                  for (var i = 1; i <= 5; i++)
                    IconButton(
                      tooltip: '$i من 5',
                      iconSize: 36,
                      padding: const EdgeInsets.all(4),
                      icon: Icon(
                        i <= _stars
                            ? Icons.star_rounded
                            : Icons.star_outline_rounded,
                        color: i <= _stars ? AppColors.yellow : AppColors.muted,
                      ),
                      onPressed: () => setState(() {
                        _stars = i;
                        _starError = false;
                      }),
                    ),
                ],
              ),
              if (_starError)
                const Padding(
                  padding: EdgeInsets.only(bottom: 6),
                  child: Text(
                    'اختار عدد النجوم أول',
                    style: TextStyle(color: AppColors.danger, fontSize: 12.5),
                  ),
                ),
              const SizedBox(height: 6),
              const Text(
                'شو أكثر إشي عجبك؟',
                style: TextStyle(fontWeight: FontWeight.w600),
              ),
              const SizedBox(height: 8),
              Wrap(
                spacing: 8,
                runSpacing: 8,
                children: [
                  for (final tag in _tags)
                    FilterChip(
                      label: Text(tag),
                      selected: _picked.contains(tag),
                      showCheckmark: false,
                      selectedColor: AppColors.light,
                      backgroundColor: AppColors.surface,
                      side: BorderSide.none,
                      shape: const StadiumBorder(),
                      onSelected: (on) => setState(
                        () => on ? _picked.add(tag) : _picked.remove(tag),
                      ),
                    ),
                ],
              ),
              const SizedBox(height: 12),
              TextField(
                controller: _comment,
                maxLength: 300,
                decoration: const InputDecoration(
                  hintText: 'اكتب تعليق (اختياري)',
                ),
              ),
              const SizedBox(height: 8),
              PillButton(
                label: 'أرسل التقييم',
                onPressed: _busy ? null : _sendRating,
              ),
            ],
          ),
        );
      case RequestStatus.rated:
        return AppCard(
          color: AppColors.surface,
          padding: const EdgeInsets.all(18),
          child: Row(
            children: [
              const Icon(Icons.verified_rounded, color: AppColors.brand),
              const SizedBox(width: 10),
              Expanded(
                child: Text(
                  'شكراً، قيّمت الشغل بـ ${_r.myRating ?? 5} من 5.',
                  style: const TextStyle(fontWeight: FontWeight.w600),
                ),
              ),
            ],
          ),
        );
      case RequestStatus.cancelled:
        return const _Info('هاد الطلب ملغي.');
    }
  }

  /// What the technician can do at each step.
  Widget _techActions() => switch (_r.status) {
    RequestStatus.sent => AppCard(
      padding: const EdgeInsets.all(18),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            'السعر التقريبي (دينار)',
            style: Theme.of(context).textTheme.titleLarge,
          ),
          const SizedBox(height: 10),
          Row(
            children: [
              for (final (field, hint) in [(_from, 'من'), (_to, 'لـ')]) ...[
                Expanded(
                  child: TextField(
                    controller: field,
                    keyboardType: TextInputType.number,
                    inputFormatters: [FilteringTextInputFormatter.digitsOnly],
                    decoration: InputDecoration(hintText: hint),
                  ),
                ),
                if (field == _from) const SizedBox(width: 12),
              ],
            ],
          ),
          const SizedBox(height: 10),
          TextField(
            controller: _note,
            maxLength: 200,
            decoration: const InputDecoration(hintText: 'ملاحظة (اختياري)'),
          ),
          const SizedBox(height: 14),
          PillButton(label: 'ابعت السعر', onPressed: _busy ? null : _sendQuote),
          Center(
            child: TextButton(
              onPressed: () => _run((s) => s.cancelRequest(_r)),
              child: const Text('ما بقدر آخذ هالشغل'),
            ),
          ),
        ],
      ),
    ),
    RequestStatus.quoted => const _Info('بنستنى موافقة الزبون على السعر.'),
    RequestStatus.scheduled => PillButton(
      label: 'خلّصت الشغل',
      icon: Icons.task_alt_rounded,
      onPressed: _busy
          ? null
          : () => _run((s) => s.markDone(_r), 'خبّرنا الزبون إنه الشغل خلص'),
    ),
    RequestStatus.done => const _Info('خلص الشغل. بنستنى تقييم الزبون.'),
    RequestStatus.rated => _Info('الزبون قيّمك ${_r.myRating ?? ''} من 5.'),
    RequestStatus.cancelled => const _Info('هاد الطلب ملغي.'),
  };
}

class _Info extends StatelessWidget {
  const _Info(this.text);

  final String text;

  @override
  Widget build(BuildContext context) => AppCard(
    color: AppColors.surface,
    padding: const EdgeInsets.all(18),
    child: Text(text, textAlign: TextAlign.center),
  );
}
