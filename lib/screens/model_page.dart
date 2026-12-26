import 'package:material_ui/material_ui.dart';

import '../core/theme.dart';
import '../state/app_controller.dart';
import '../widgets/common.dart';
import '../widgets/curve_card.dart';
import '../widgets/settings_card.dart';
import '../widgets/year_lookup_card.dart';

/// Halaman utama: pengaturan model, cek tahun, kurva, dan metrik.
class ModelPage extends StatelessWidget {
  const ModelPage({super.key, required this.controller});

  final AppController controller;

  void _showSnack(BuildContext context, String message) {
    final messenger = ScaffoldMessenger.of(context);
    messenger.hideCurrentSnackBar();
    messenger.showSnackBar(
      SnackBar(
        duration: const Duration(milliseconds: 1900),
        content: Row(
          children: [
            const Icon(Icons.check_circle_outline_rounded, size: 17, color: AppColors.cyan),
            const SizedBox(width: 9),
            Expanded(child: Text(message)),
          ],
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return ListView(
      key: const PageStorageKey<String>('model-page'),
      physics: const BouncingScrollPhysics(parent: AlwaysScrollableScrollPhysics()),
      padding: const EdgeInsets.fromLTRB(16, 14, 16, 28),
      children: [
        const AppHeader(
          eyebrow: 'LajuJabar · Studi kasus Jawa Barat',
          title: 'Fibonacci penduduk Jawa Barat',
          trailing: BrandMark(),
        ),
        const SizedBox(height: 16),
        SettingsCard(
          controller: controller,
          onAutoFit: () {
            controller.autoFit();
            _showSnack(
              context,
              'Model dicocokkan ke ${controller.activePoints.length} titik data BPS.',
            );
          },
          onReset: () {
            controller.resetToAutoFit();
            _showSnack(context, 'Parameter dikembalikan ke hasil cocok otomatis.');
          },
        ),
        const SizedBox(height: 12),
        YearLookupCard(controller: controller),
        const SizedBox(height: 12),
        CurveCard(controller: controller),
      ],
    );
  }
}
