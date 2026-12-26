import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:google_fonts/google_fonts.dart';

import '../../../core/theme/kiz_theme.dart';
import '../application/complaints_provider.dart';
import 'complaint_form.dart';

/// Screen for submitting a new complaint with description, location, category,
/// and up to five images.
class ComplaintSubmitScreen extends ConsumerStatefulWidget {
  const ComplaintSubmitScreen({super.key});

  @override
  ConsumerState<ComplaintSubmitScreen> createState() =>
      _ComplaintSubmitScreenState();
}

class _ComplaintSubmitScreenState extends ConsumerState<ComplaintSubmitScreen> {
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      ref.read(complaintSubmissionProvider.notifier).reset();
    });
  }

  @override
  Widget build(BuildContext context) {
    final submissionState = ref.watch(complaintSubmissionProvider);

    ref.listen<ComplaintSubmissionState>(complaintSubmissionProvider,
        (previous, next) {
      if (next.isSuccess) {
        ref.read(complaintsListProvider.notifier).refresh();
        context.pop();
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Complaint submitted successfully'),
            backgroundColor: KizColors.moss,
          ),
        );
      }
    });

    return Scaffold(
      appBar: AppBar(
        title: Text(
          'Submit Complaint',
          style: GoogleFonts.leagueSpartan(fontWeight: FontWeight.w600),
        ),
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(KizSpacing.base),
        child: ComplaintForm(
          submitLabel: 'Submit Complaint',
          isSubmitting: submissionState.isSubmitting,
          errorMessage: submissionState.errorMessage,
          onSubmit: (result) {
            ref.read(complaintSubmissionProvider.notifier).submit(
                  description: result.description,
                  location: result.location,
                  category: result.category.wire,
                  images: result.newImages,
                );
          },
        ),
      ),
    );
  }
}
