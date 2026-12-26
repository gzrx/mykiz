import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:shared_core/shared_core.dart';

import '../../../core/theme/kiz_theme.dart';
import '../application/complaints_provider.dart';
import 'complaint_form.dart';

/// Screen for editing a complaint that is still awaiting review.
///
/// Reachable only while the complaint's status is `submitted`; the backend
/// rejects edits otherwise.
class ComplaintEditScreen extends ConsumerStatefulWidget {
  const ComplaintEditScreen({super.key, required this.complaint});

  final Complaint complaint;

  @override
  ConsumerState<ComplaintEditScreen> createState() =>
      _ComplaintEditScreenState();
}

class _ComplaintEditScreenState extends ConsumerState<ComplaintEditScreen> {
  Complaint get complaint => widget.complaint;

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
        ref.read(complaintDetailProvider.notifier).fetchComplaint(complaint.id);
        context.pop();
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Complaint updated'),
            backgroundColor: KizColors.moss,
          ),
        );
      }
    });

    return Scaffold(
      appBar: AppBar(
        title: Text(
          'Edit Complaint',
          style: GoogleFonts.leagueSpartan(fontWeight: FontWeight.w600),
        ),
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(KizSpacing.base),
        child: ComplaintForm(
          submitLabel: 'Save Changes',
          isSubmitting: submissionState.isSubmitting,
          errorMessage: submissionState.errorMessage,
          initialDescription: complaint.description,
          initialLocation: complaint.location,
          initialCategory: ComplaintCategory.fromWire(complaint.category),
          existingImageKeys: complaint.imageKeys,
          onSubmit: (result) {
            ref.read(complaintSubmissionProvider.notifier).update(
                  complaint.id,
                  description: result.description,
                  location: result.location,
                  category: result.category.wire,
                  addImages: result.newImages,
                  removeKeys: result.removedKeys,
                );
          },
        ),
      ),
    );
  }
}
