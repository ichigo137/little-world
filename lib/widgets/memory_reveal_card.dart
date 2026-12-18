import 'dart:typed_data';

import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import '../content.dart';
import '../services/photo_cache.dart';
import '../theme/app_theme.dart';

/// Shows a memory in a polaroid-style card that drops in with a
/// gentle elastic bounce. Falls back to a soft placeholder if no
/// photo has been added yet, so the app looks complete either way.
Future<void> showMemoryReveal(
  BuildContext context,
  MemoryItem memory, {
  required Color accent,
}) {
  return showGeneralDialog(
    context: context,
    barrierDismissible: true,
    barrierLabel: 'memory',
    barrierColor: Colors.black.withValues(alpha: 0.55),
    transitionDuration: const Duration(milliseconds: 550),
    pageBuilder: (context, anim1, anim2) => const SizedBox.shrink(),
    transitionBuilder: (context, anim, secondaryAnim, child) {
      final bounce = CurvedAnimation(parent: anim, curve: Curves.elasticOut);
      return Opacity(
        opacity: anim.value.clamp(0.0, 1.0),
        child: Transform.translate(
          offset: Offset(0, (1 - anim.value) * -50),
          child: Transform.scale(
            scale: 0.7 + bounce.value * 0.3,
            child: _MemoryCard(memory: memory, accent: accent),
          ),
        ),
      );
    },
  );
}

class _MemoryCard extends StatefulWidget {
  final MemoryItem memory;
  final Color accent;
  const _MemoryCard({required this.memory, required this.accent});

  @override
  State<_MemoryCard> createState() => _MemoryCardState();
}

class _MemoryCardState extends State<_MemoryCard> {
  Uint8List? _bytes;
  bool _loading = false;

  MemoryItem get memory => widget.memory;
  Color get accent => widget.accent;

  @override
  void initState() {
    super.initState();
    _loading = memory.photoUrl != null;
    _load();
  }

  Future<void> _load() async {
    final url = memory.photoUrl;
    if (url == null) return;
    final key = memory.photoCacheKey ?? url;
    try {
      final bytes = await PhotoCache.instance.load(
        key,
        url,
        headers: memory.photoHeaders,
      );
      if (!mounted) return;
      setState(() {
        _bytes = bytes;
        _loading = false;
      });
    } catch (_) {
      if (!mounted) return;
      setState(() {
        _loading = false;
      });
    }
  }

  void _retry() {
    if (_loading) return;
    setState(() => _loading = true);
    _load();
  }

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Transform.rotate(
        angle: -0.02,
        child: Material(
          color: Colors.transparent,
          child: Container(
            width: 300,
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(18),
              boxShadow: [
                BoxShadow(
                  color: Colors.black.withValues(alpha: 0.15),
                  blurRadius: 20,
                  offset: const Offset(0, 10),
                ),
              ],
            ),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                if (memory.photoUrl != null || memory.photoAsset != null)
                  _buildPhoto(context)
                else
                  _placeholderPhoto(accent),
                const SizedBox(height: 14),
                Text(
                  memory.message,
                  textAlign: TextAlign.center,
                  style: GoogleFonts.comfortaa(
                    fontSize: 15,
                    color: AppTheme.textDark,
                    height: 1.4,
                    fontWeight: FontWeight.w600,
                  ),
                ),
                const SizedBox(height: 10),
                Icon(Icons.favorite, color: accent, size: 20),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildPhoto(BuildContext context) {
    if (_bytes != null) {
      return _tappablePhoto(
        onTap: () => _openFullScreen(context, bytes: _bytes),
        child: Image.memory(
          _bytes!,
          height: 180,
          width: double.infinity,
          fit: BoxFit.cover,
          cacheWidth: 800,
          gaplessPlayback: true,
          errorBuilder: (context, error, stack) => _placeholderPhoto(accent),
        ),
      );
    }

    if (_loading) {
      return SizedBox(
        height: 180,
        width: double.infinity,
        child: Center(
          child: CircularProgressIndicator(strokeWidth: 2, color: accent),
        ),
      );
    }

    if (memory.photoAsset != null) {
      return _tappablePhoto(
        onTap: () => _openFullScreen(context, asset: memory.photoAsset),
        child: Image.asset(
          memory.photoAsset!,
          height: 180,
          width: double.infinity,
          fit: BoxFit.cover,
          cacheWidth: 800,
          errorBuilder: (context, error, stack) => _placeholderPhoto(accent),
        ),
      );
    }

    if (memory.photoUrl != null) {
      // The photo failed to load. Tap the placeholder to try again.
      return GestureDetector(
        onTap: _retry,
        child: _placeholderPhoto(accent),
      );
    }

    return _placeholderPhoto(accent);
  }

  Widget _tappablePhoto({
    required VoidCallback onTap,
    required Widget child,
  }) {
    return GestureDetector(
      onTap: onTap,
      child: Stack(
        children: [
          ClipRRect(
            borderRadius: BorderRadius.circular(12),
            child: child,
          ),
          Positioned(
            right: 8,
            bottom: 8,
            child: Container(
              padding: const EdgeInsets.all(4),
              decoration: BoxDecoration(
                color: Colors.black.withValues(alpha: 0.45),
                shape: BoxShape.circle,
              ),
              child: const Icon(
                Icons.zoom_out_map_rounded,
                color: Colors.white,
                size: 16,
              ),
            ),
          ),
        ],
      ),
    );
  }

  Future<void> _openFullScreen(
    BuildContext context, {
    Uint8List? bytes,
    String? asset,
  }) {
    return showGeneralDialog(
      context: context,
      barrierDismissible: false,
      barrierLabel: 'photo',
      barrierColor: Colors.black,
      transitionDuration: const Duration(milliseconds: 220),
      pageBuilder: (context, _, __) =>
          _FullScreenPhoto(bytes: bytes, asset: asset),
      transitionBuilder: (context, animation, _, child) =>
          FadeTransition(opacity: animation, child: child),
    );
  }

  Widget _placeholderPhoto(Color accent) {
    return Container(
      height: 140,
      width: double.infinity,
      decoration: BoxDecoration(
        color: accent.withValues(alpha: 0.15),
        borderRadius: BorderRadius.circular(12),
      ),
      child: Icon(Icons.favorite_rounded, color: accent, size: 42),
    );
  }
}

/// Shows the whole photo. Pinch to zoom in to the native size.
class _FullScreenPhoto extends StatelessWidget {
  final Uint8List? bytes;
  final String? asset;
  const _FullScreenPhoto({this.bytes, this.asset});

  @override
  Widget build(BuildContext context) {
    Widget image;
    if (bytes != null) {
      image = Image.memory(
        bytes!,
        fit: BoxFit.contain,
        gaplessPlayback: true,
        errorBuilder: (context, error, stack) => const Center(
          child: Icon(
            Icons.broken_image_rounded,
            color: AppTheme.textSoft,
            size: 48,
          ),
        ),
      );
    } else if (asset != null) {
      image = Image.asset(
        asset!,
        fit: BoxFit.contain,
        errorBuilder: (context, error, stack) => const Center(
          child: Icon(
            Icons.broken_image_rounded,
            color: AppTheme.textSoft,
            size: 48,
          ),
        ),
      );
    } else {
      image = const Center(
        child: Icon(
          Icons.broken_image_rounded,
          color: AppTheme.textSoft,
          size: 48,
        ),
      );
    }

    return Scaffold(
      backgroundColor: Colors.black,
      body: Stack(
        children: [
          Positioned.fill(
            child: InteractiveViewer(
              minScale: 1,
              maxScale: 5,
              child: Center(child: image),
            ),
          ),
          SafeArea(
            child: Align(
              alignment: Alignment.topRight,
              child: Padding(
                padding: const EdgeInsets.all(8),
                child: IconButton(
                  tooltip: 'Close',
                  icon: const Icon(
                    Icons.close_rounded,
                    color: Colors.white,
                    size: 30,
                  ),
                  onPressed: () => Navigator.of(context).pop(),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}
