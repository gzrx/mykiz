import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/theme/kiz_theme.dart';
import '../../announcements/presentation/announcement_quick_view.dart';
import 'branding_header.dart';
import 'module_grid.dart';

/// Root dashboard screen — no AppBar, no back button.
class DashboardScreen extends ConsumerWidget {
  const DashboardScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    return const Scaffold(
      body: SafeArea(
        child: SingleChildScrollView(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              BrandingHeader(),
              AnnouncementQuickView(),
              Padding(
                padding: EdgeInsets.all(KizSpacing.base),
                child: ModuleGrid(),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
