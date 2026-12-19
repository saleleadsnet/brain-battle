import 'dart:typed_data';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../app/theme/app_theme.dart';
import '../../app/widgets/common.dart';
import '../../services/share_service.dart';
import 'result_card.dart';

final shareServiceProvider = Provider<ShareService>((ref) => const PlatformShareService());

/// Turns the on-screen card into PNG bytes. Widget tests replace it because
/// real image encoding needs real (not fake) async time.
final cardRendererProvider = Provider<Future<Uint8List> Function(GlobalKey key)>(
  (ref) => renderBoundaryToPng,
);

/// Opens the share preview for [data]. [shareText] goes with the image.
/// [onShared] runs when the share sheet reports anything but a dismissal or
/// failure (used for the Challenger achievement).
Future<void> showResultShare(
  BuildContext context, {
  required ResultCardData data,
  required String shareText,
  required String fileName,
  Future<void> Function()? onShared,
}) => Navigator.of(context).push(
  MaterialPageRoute<void>(
    fullscreenDialog: true,
    builder: (_) =>
        ShareResultScreen(data: data, shareText: shareText, fileName: fileName, onShared: onShared),
  ),
);

/// Preview of the result image with Light/Dark style, Share and Save.
class ShareResultScreen extends ConsumerStatefulWidget {
  const ShareResultScreen({
    super.key,
    required this.data,
    required this.shareText,
    required this.fileName,
    this.onShared,
  });

  final ResultCardData data;
  final String shareText;
  final String fileName;
  final Future<void> Function()? onShared;

  @override
  ConsumerState<ShareResultScreen> createState() => _ShareResultScreenState();
}

class _ShareResultScreenState extends ConsumerState<ShareResultScreen> {
  final _cardKey = GlobalKey();
  bool? _dark;
  bool _busy = false;
  bool _canSave = false;

  @override
  void initState() {
    super.initState();
    ref.read(shareServiceProvider).canSaveImage().then((v) {
      if (mounted) setState(() => _canSave = v);
    });
  }

  void _toast(String message) {
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(SnackBar(content: Text(message)));
  }

  Future<void> _share() async {
    setState(() => _busy = true);
    try {
      final png = await ref.read(cardRendererProvider)(_cardKey);
      final outcome = await ref
          .read(shareServiceProvider)
          .shareImage(png, text: widget.shareText, fileName: widget.fileName);
      if (!mounted) return;
      switch (outcome) {
        case ShareOutcome.shared || ShareOutcome.unknown:
          await widget.onShared?.call();
        case ShareOutcome.dismissed:
          _toast('Sharing cancelled.');
        case ShareOutcome.failed:
          _toast('Couldn\'t open sharing. Please try again.');
      }
    } on Object {
      if (mounted) _toast('Couldn\'t create the image. Please try again.');
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _save() async {
    setState(() => _busy = true);
    try {
      final png = await ref.read(cardRendererProvider)(_cardKey);
      final outcome = await ref
          .read(shareServiceProvider)
          .saveImage(png, fileName: widget.fileName);
      if (!mounted) return;
      _toast(switch (outcome) {
        SaveOutcome.saved => 'Saved to Pictures/Brain Battle.',
        SaveOutcome.unsupported => 'Saving images needs Android 10 or newer. Use Share instead.',
        SaveOutcome.failed => 'Couldn\'t save the image. Please try again.',
      });
    } on Object {
      if (mounted) _toast('Couldn\'t create the image. Please try again.');
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final dark = _dark ?? Theme.of(context).brightness == Brightness.dark;
    final d = widget.data;
    final streak = d.streakDays == null ? '' : ', ${d.streakDays}-day streak';
    return Scaffold(
      appBar: AppBar(title: const Text('Share result')),
      body: ContentFrame(
        child: ListView(
          padding: const EdgeInsets.only(bottom: Insets.xl),
          children: [
            const SizedBox(height: Insets.md),
            Semantics(
              image: true,
              label:
                  'Result image: ${d.title}, ${d.dateLabel}, score ${d.score} out of '
                  '${d.maxScore}, ${d.correct} of ${d.total} correct$streak. ${d.message}',
              excludeSemantics: true,
              child: Center(
                child: FittedBox(
                  child: RepaintBoundary(
                    key: _cardKey,
                    child: ResultCard(data: d, dark: dark),
                  ),
                ),
              ),
            ),
            const SizedBox(height: Insets.lg),
            Center(
              child: SegmentedButton<bool>(
                segments: const [
                  ButtonSegment(value: false, label: Text('Light'), icon: Icon(Icons.light_mode)),
                  ButtonSegment(value: true, label: Text('Dark'), icon: Icon(Icons.dark_mode)),
                ],
                selected: {dark},
                onSelectionChanged: (v) => setState(() => _dark = v.first),
              ),
            ),
            const SizedBox(height: Insets.xl),
            PrimaryButton(
              key: const ValueKey('share-image'),
              label: 'Share',
              icon: Icons.share_rounded,
              onPressed: _busy ? null : _share,
            ),
            if (_canSave) ...[
              const SizedBox(height: Insets.md),
              SecondaryButton(
                key: const ValueKey('save-image'),
                label: 'Save image',
                icon: Icons.download_rounded,
                onPressed: _busy ? null : _save,
              ),
            ],
            const SizedBox(height: Insets.md),
            Text(
              'The image is made on your phone. Nothing is uploaded by Brain Battle.',
              style: Theme.of(context).textTheme.bodySmall,
              textAlign: TextAlign.center,
            ),
          ],
        ),
      ),
    );
  }
}
