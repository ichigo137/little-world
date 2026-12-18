import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import '../content.dart';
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

class _MemoryCard extends StatelessWidget {
  final MemoryItem memory;
  final Color accent;
  const _MemoryCard({required this.memory, required this.accent});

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
    return GestureDetector(
      onTap: () => _openFullScreen(context),
      child: Stack(
        children: [
          ClipRRect(
            borderRadius: BorderRadius.circular(12),
            child: memory.photoUrl != null
                ? Image.network(
                    memory.photoUrl!,
                    headers: memory.photoHeaders,
                    height: 180,
                    width: double.infinity,
                    fit: BoxFit.cover,
                    loadingBuilder: (context, child, progress) {
                      if (progress == null) return child;
                      return SizedBox(
                        height: 180,
                        width: double.infinity,
                        child: Center(
                          child: CircularProgressIndicator(
                            strokeWidth: 2,
                            color: accent,
                          ),
                        ),
                      );
                    },
                    errorBuilder: (context, error, stack) =>
                        _placeholderPhoto(accent),
                  )
                : Image.asset(
                    memory.photoAsset!,
                    height: 180,
                    width: double.infinity,
                    fit: BoxFit.cover,
                    errorBuilder: (context, error, stack) =>
                        _placeholderPhoto(accent),
                  ),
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

  Future<void> _openFullScreen(BuildContext context) {
    return showGeneralDialog(
      context: context,
      barrierDismissible: false,
      barrierLabel: 'photo',
      barrierColor: Colors.black,
      transitionDuration: const Duration(milliseconds: 220),
      pageBuilder: (context, _, __) => _FullScreenPhoto(memory: memory),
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
  final MemoryItem memory;
  const _FullScreenPhoto({required this.memory});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.black,
      body: Stack(
        children: [
          Positioned.fill(
            child: InteractiveViewer(
              minScale: 1,
              maxScale: 5,
              child: Center(
                child: memory.photoUrl != null
                    ? Image.network(
                        memory.photoUrl!,
                        headers: memory.photoHeaders,
                        fit: BoxFit.contain,
                        loadingBuilder: (context, child, progress) {
                          if (progress == null) return child;
                          return const Center(
                            child: CircularProgressIndicator(
                              color: AppTheme.blush,
                            ),
                          );
                        },
                        errorBuilder: (context, error, stack) => const Center(
                          child: Icon(
                            Icons.broken_image_rounded,
                            color: AppTheme.textSoft,
                            size: 48,
                          ),
                        ),
                      )
                    : Image.asset(
                        memory.photoAsset!,
                        fit: BoxFit.contain,
                        errorBuilder: (context, error, stack) => const Center(
                          child: Icon(
                            Icons.broken_image_rounded,
                            color: AppTheme.textSoft,
                            size: 48,
                          ),
                        ),
                      ),
              ),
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
