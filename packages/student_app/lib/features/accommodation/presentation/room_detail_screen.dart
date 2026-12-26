import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:shared_core/shared_core.dart';

import '../../../core/theme/kiz_theme.dart';
import '../../../core/widgets/kiz_code_tag.dart';
import '../application/accommodation_provider.dart';
import 'room_content.dart';

/// Full-screen marketing + apply page for a single room type.
class RoomDetailScreen extends ConsumerStatefulWidget {
  const RoomDetailScreen({super.key, required this.roomType});

  final String roomType;

  @override
  ConsumerState<RoomDetailScreen> createState() => _RoomDetailScreenState();
}

class _RoomDetailScreenState extends ConsumerState<RoomDetailScreen> {
  DateTime? _tenancyStart;
  DateTime? _tenancyEnd;

  bool get _canSubmit => _tenancyStart != null && _tenancyEnd != null;

  Future<void> _pickStart() async {
    final now = DateTime.now();
    final today = DateTime(now.year, now.month, now.day);
    final picked = await showDatePicker(
      context: context,
      initialDate: _tenancyStart ?? today,
      firstDate: today,
      lastDate: today.add(const Duration(days: 730)),
    );
    if (picked != null) {
      setState(() {
        _tenancyStart = picked;
        if (_tenancyEnd != null && !_tenancyEnd!.isAfter(picked)) {
          _tenancyEnd = null;
        }
      });
    }
  }

  Future<void> _pickEnd() async {
    if (_tenancyStart == null) {
      ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Select a start date first')));
      return;
    }
    final minDate = _tenancyStart!.add(const Duration(days: 1));
    final picked = await showDatePicker(
      context: context,
      initialDate: _tenancyEnd ?? minDate,
      firstDate: minDate,
      lastDate: minDate.add(const Duration(days: 730)),
    );
    if (picked != null) setState(() => _tenancyEnd = picked);
  }

  Future<void> _handleSubmit() async {
    if (!_canSubmit) return;
    await ref.read(accommodationSubmissionProvider.notifier).submitBooking(
          roomType: widget.roomType,
          tenancyStart: _tenancyStart!,
          tenancyEnd: _tenancyEnd!,
        );
  }

  String _fmtDate(DateTime d) {
    final day = d.day.toString().padLeft(2, '0');
    final month = d.month.toString().padLeft(2, '0');
    return '$day/$month/${d.year}';
  }

  @override
  Widget build(BuildContext context) {
    final submission = ref.watch(accommodationSubmissionProvider);

    ref.listen<AccommodationSubmissionState>(
        accommodationSubmissionProvider, (_, next) {
      if (next.isSuccess && next.depositFeeId != null) {
        ref.invalidate(myAccommodationAppsProvider);
        ref.invalidate(myFeesProvider);
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Application submitted — opening payment...'),
            backgroundColor: Colors.green,
          ),
        );
        ref.read(payFeeProvider.notifier).payFee(next.depositFeeId!);
        ref.read(accommodationSubmissionProvider.notifier).reset();
        if (mounted) Navigator.of(context).pop();
      }
    });

    final content = RoomContent.of(widget.roomType);
    final label = RoomPricing.label(widget.roomType);
    final rate = RoomPricing.monthlyRate(widget.roomType);

    return Scaffold(
      appBar: AppBar(
        title: Text(label,
            style: GoogleFonts.leagueSpartan(fontWeight: FontWeight.w600)),
      ),
      body: ListView(
        padding: EdgeInsets.zero,
        children: [
          _RoomGallery(
            assets: content.galleryAssets,
            heroTag: 'room-hero-${widget.roomType}',
          ),
          Padding(
            padding: const EdgeInsets.all(KizSpacing.base),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(label, style: KizFonts.display(fontSize: 24)),
                const SizedBox(height: KizSpacing.xs),
                Text.rich(TextSpan(children: [
                  TextSpan(
                    text: 'RM${rate.toStringAsFixed(0)}',
                    style: GoogleFonts.poppins(
                        fontSize: 22,
                        fontWeight: FontWeight.w700,
                        color: KizColors.onBackground),
                  ),
                  TextSpan(
                    text: '/month',
                    style: GoogleFonts.poppins(
                        fontSize: 13, color: KizColors.onSurface),
                  ),
                ])),
                const SizedBox(height: KizSpacing.sm),
                Text(content.tagline,
                    style: GoogleFonts.poppins(
                        fontSize: 14,
                        fontWeight: FontWeight.w600,
                        color: KizColors.secondary)),
                const SizedBox(height: KizSpacing.base),
                Text(content.description,
                    style: GoogleFonts.poppins(
                        fontSize: 14, height: 1.5, color: KizColors.onSurface)),
                const SizedBox(height: KizSpacing.xl),
                const _SectionTitle('Room Featured'),
                const SizedBox(height: KizSpacing.md),
                ...content.features.map(_buildFeature),
                const SizedBox(height: KizSpacing.xl),
                const _SectionTitle('Facilities & Amenities'),
                const SizedBox(height: KizSpacing.md),
                Wrap(
                  spacing: KizSpacing.sm,
                  runSpacing: KizSpacing.sm,
                  children:
                      content.amenities.map((a) => KizCodeTag(a)).toList(),
                ),
                const SizedBox(height: KizSpacing.xl),
                const _SectionTitle('Apply for this Room'),
                const SizedBox(height: KizSpacing.md),
                if (submission.errorMessage != null) ...[
                  _buildError(submission.errorMessage!),
                  const SizedBox(height: KizSpacing.base),
                ],
                _buildLabel('Tenancy Start'),
                const SizedBox(height: KizSpacing.sm),
                _buildDateTile(
                  _tenancyStart != null
                      ? _fmtDate(_tenancyStart!)
                      : 'Select start date (today or later)',
                  submission.isSubmitting ? null : _pickStart,
                ),
                const SizedBox(height: KizSpacing.base),
                _buildLabel('Tenancy End'),
                const SizedBox(height: KizSpacing.sm),
                _buildDateTile(
                  _tenancyEnd != null
                      ? _fmtDate(_tenancyEnd!)
                      : 'Select end date (after start date)',
                  submission.isSubmitting ? null : _pickEnd,
                ),
                const SizedBox(height: KizSpacing.base),
                Container(
                  padding: const EdgeInsets.all(KizSpacing.md),
                  decoration: BoxDecoration(
                    color: KizColors.primary.withValues(alpha: 0.12),
                    borderRadius: BorderRadius.circular(KizRadius.card),
                    border: Border.all(
                        color: KizColors.primary.withValues(alpha: 0.4)),
                  ),
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Expanded(
                        child: Text('Deposit (covers first month)',
                            style: GoogleFonts.poppins(
                                fontSize: 14, fontWeight: FontWeight.w600)),
                      ),
                      Text('RM${rate.toStringAsFixed(2)}',
                          style: GoogleFonts.poppins(
                              fontSize: 16,
                              fontWeight: FontWeight.w700,
                              color: KizColors.onBackground)),
                    ],
                  ),
                ),
                const SizedBox(height: KizSpacing.lg),
                SizedBox(
                  height: kMinTouchTarget,
                  child: ElevatedButton(
                    onPressed: (_canSubmit && !submission.isSubmitting)
                        ? _handleSubmit
                        : null,
                    child: submission.isSubmitting
                        ? const SizedBox(
                            height: 20,
                            width: 20,
                            child:
                                CircularProgressIndicator(strokeWidth: 2))
                        : const Text('Pay deposit & submit'),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildFeature(RoomFeature f) => Padding(
        padding: const EdgeInsets.only(bottom: KizSpacing.md),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Padding(
              padding: EdgeInsets.only(top: 2),
              child: Icon(Icons.check_circle,
                  size: 18, color: KizColors.moss),
            ),
            const SizedBox(width: KizSpacing.sm),
            Expanded(
              child: Text.rich(TextSpan(children: [
                TextSpan(
                  text: '${f.title}  ',
                  style: GoogleFonts.poppins(
                      fontSize: 14,
                      fontWeight: FontWeight.w600,
                      color: KizColors.onBackground),
                ),
                TextSpan(
                  text: f.blurb,
                  style: GoogleFonts.poppins(
                      fontSize: 14, color: KizColors.onSurface),
                ),
              ])),
            ),
          ],
        ),
      );
}

class _SectionTitle extends StatelessWidget {
  const _SectionTitle(this.text);
  final String text;
  @override
  Widget build(BuildContext context) =>
      Text(text, style: KizFonts.display(fontSize: 18));
}

/// Swipeable photo gallery with page dots. Tapping a page opens a fullscreen
/// zoomable viewer starting at that index.
class _RoomGallery extends StatefulWidget {
  const _RoomGallery({required this.assets, required this.heroTag});
  final List<String> assets;
  final String heroTag;

  @override
  State<_RoomGallery> createState() => _RoomGalleryState();
}

class _RoomGalleryState extends State<_RoomGallery> {
  final _controller = PageController();
  int _page = 0;

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  void _openFullscreen(int index) {
    Navigator.of(context).push(MaterialPageRoute<void>(
      fullscreenDialog: true,
      builder: (_) => _FullscreenGallery(assets: widget.assets, initial: index),
    ));
  }

  @override
  Widget build(BuildContext context) {
    return AspectRatio(
      aspectRatio: 16 / 10,
      child: Stack(
        fit: StackFit.expand,
        children: [
          PageView.builder(
            controller: _controller,
            itemCount: widget.assets.length,
            onPageChanged: (i) => setState(() => _page = i),
            itemBuilder: (context, i) {
              final img = _RoomImage(asset: widget.assets[i]);
              return GestureDetector(
                onTap: () => _openFullscreen(i),
                child: i == 0
                    ? Hero(tag: widget.heroTag, child: img)
                    : img,
              );
            },
          ),
          Positioned(
            bottom: KizSpacing.md,
            left: 0,
            right: 0,
            child: Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: List.generate(widget.assets.length, (i) {
                final active = i == _page;
                return AnimatedContainer(
                  duration: const Duration(milliseconds: 200),
                  margin: const EdgeInsets.symmetric(horizontal: 3),
                  width: active ? 18 : 6,
                  height: 6,
                  decoration: BoxDecoration(
                    color: active
                        ? Colors.white
                        : Colors.white.withValues(alpha: 0.5),
                    borderRadius: BorderRadius.circular(3),
                  ),
                );
              }),
            ),
          ),
        ],
      ),
    );
  }
}

/// A single bundled room photo with a graceful fallback tile.
class _RoomImage extends StatelessWidget {
  const _RoomImage({required this.asset, this.fit = BoxFit.cover});
  final String asset;
  final BoxFit fit;

  @override
  Widget build(BuildContext context) {
    return Image.asset(
      asset,
      fit: fit,
      errorBuilder: (context, _, __) => Container(
        color: KizColors.secondary.withValues(alpha: 0.12),
        alignment: Alignment.center,
        child: Icon(Icons.image_not_supported_outlined,
            size: 40, color: KizColors.secondary.withValues(alpha: 0.6)),
      ),
    );
  }
}

/// Black fullscreen pager with pinch-to-zoom on each photo.
class _FullscreenGallery extends StatefulWidget {
  const _FullscreenGallery({required this.assets, required this.initial});
  final List<String> assets;
  final int initial;

  @override
  State<_FullscreenGallery> createState() => _FullscreenGalleryState();
}

class _FullscreenGalleryState extends State<_FullscreenGallery> {
  late final PageController _controller;

  @override
  void initState() {
    super.initState();
    _controller = PageController(initialPage: widget.initial);
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.black,
      appBar: AppBar(
        backgroundColor: Colors.black,
        foregroundColor: Colors.white,
        elevation: 0,
      ),
      body: PageView.builder(
        controller: _controller,
        itemCount: widget.assets.length,
        itemBuilder: (context, i) => InteractiveViewer(
          minScale: 1,
          maxScale: 4,
          child: Center(
              child: _RoomImage(asset: widget.assets[i], fit: BoxFit.contain)),
        ),
      ),
    );
  }
}

Widget _buildLabel(String text) => Text(
      text,
      style: GoogleFonts.poppins(
          fontSize: 14,
          fontWeight: FontWeight.w600,
          color: KizColors.onBackground),
    );

Widget _buildError(String message) => Container(
      padding: const EdgeInsets.all(KizSpacing.md),
      decoration: BoxDecoration(
        color: KizColors.error.withValues(alpha: 0.1),
        borderRadius: BorderRadius.circular(KizRadius.input),
        border: Border.all(color: KizColors.error),
      ),
      child: Text(message,
          style: GoogleFonts.poppins(fontSize: 14, color: KizColors.error)),
    );

Widget _buildDateTile(String label, VoidCallback? onTap) => InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(KizRadius.input),
      child: Container(
        padding: const EdgeInsets.symmetric(
            vertical: KizSpacing.md, horizontal: KizSpacing.base),
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(KizRadius.input),
          border: Border.all(color: KizColors.border, width: 2),
        ),
        child: Row(
          children: [
            const Icon(Icons.calendar_today_outlined,
                size: 20, color: KizColors.onSurface),
            const SizedBox(width: KizSpacing.sm),
            Expanded(
              child: Text(label,
                  style: GoogleFonts.poppins(
                      fontSize: 14, color: KizColors.onSurface)),
            ),
          ],
        ),
      ),
    );
