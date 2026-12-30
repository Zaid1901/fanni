import 'package:material_ui/material_ui.dart';

import '../data/app_state.dart';
import '../data/data_source.dart';
import '../theme/app_colors.dart';
import '../widgets/common.dart';

class NoticesScreen extends StatefulWidget {
  const NoticesScreen({super.key});

  @override
  State<NoticesScreen> createState() => _NoticesScreenState();
}

class _NoticesScreenState extends State<NoticesScreen> {
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) async {
      try {
        await AppState.instance.run((s) => s.readNotices());
      } on FanniException {
        // They stay unread and are marked next time.
      }
    });
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('الإشعارات')),
      body: ListenableBuilder(
        listenable: AppState.instance,
        builder: (context, _) {
          final notices = AppState.instance.notices;
          if (notices.isEmpty) {
            return const Center(
              child: Text(
                'لسا ما في إشعارات.',
                style: TextStyle(color: AppColors.muted),
              ),
            );
          }
          return ListView.separated(
            padding: const EdgeInsets.fromLTRB(20, 8, 20, 24),
            itemCount: notices.length,
            separatorBuilder: (_, _) => const SizedBox(height: 10),
            itemBuilder: (_, i) => AppCard(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    notices[i].body,
                    style: const TextStyle(fontWeight: FontWeight.w600),
                  ),
                  Text(
                    notices[i].when,
                    style: const TextStyle(
                      color: AppColors.muted,
                      fontSize: 12.5,
                    ),
                  ),
                ],
              ),
            ),
          );
        },
      ),
    );
  }
}
