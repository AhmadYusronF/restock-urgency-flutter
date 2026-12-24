import 'package:flutter/material.dart';

import '../core/brand_tokens.dart';

/// Semantic category badge combining color + icon + Bahasa Indonesia label.
class CategoryBadge extends StatelessWidget {
  const CategoryBadge({
    super.key,
    required this.categoryId,
    this.compact = false,
  });

  final String categoryId;
  final bool compact;

  @override
  Widget build(BuildContext context) {
    final visual = CategoryVisual.fromId(categoryId);
    return Container(
      padding: EdgeInsets.symmetric(
        horizontal: compact ? 8 : 10,
        vertical: compact ? 4 : 6,
      ),
      decoration: BoxDecoration(
        color: visual.containerColor,
        borderRadius: BorderRadius.circular(999),
        border: Border.all(color: visual.borderColor, width: 1),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(
            visual.icon,
            size: compact ? 14 : 16,
            color: visual.color,
          ),
          const SizedBox(width: 5),
          Text(
            visual.label,
            style: TextStyle(
              fontFamily: 'Commissioner',
              fontFamilyFallback: const ['sans-serif'],
              fontSize: compact ? 11.5 : 12.5,
              fontWeight: FontWeight.w600,
              color: visual.color,
              height: 1.1,
            ),
          ),
        ],
      ),
    );
  }
}

/// Horizontal `0–100` cutoff ruler with ticks at `35` and `65` (DEC-22 Dir F3).
class CutoffRuler extends StatelessWidget {
  const CutoffRuler({
    super.key,
    required this.score,
    required this.categoryId,
  });

  final double score;
  final String categoryId;

  String _marginText() {
    if (score < 35.0) {
      final diff = 35.0 - score;
      return 'Jarak ke batas Pertimbangkan (35): ${formatIdDecimal(diff)} poin';
    }
    if (score <= 65.0) {
      final toLow = score - 35.0;
      final toHigh = 65.0 - score;
      if (toHigh <= toLow) {
        return 'Jarak ke batas Beli Bal (65): ${formatIdDecimal(toHigh)} poin';
      }
      return 'Jarak dari batas Tunda Beli (35): ${formatIdDecimal(toLow)} poin';
    }
    final diff = score - 65.0;
    return 'Di atas ambang Beli Bal (65): +${formatIdDecimal(diff)} poin';
  }

  @override
  Widget build(BuildContext context) {
    final clamped = score.clamp(0.0, 100.0);
    final visual = CategoryVisual.fromId(categoryId);

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        LayoutBuilder(
          builder: (context, constraints) {
            final width = constraints.maxWidth;
            final markerX = (clamped / 100.0) * width;
            final clampedMarkerLeft = (markerX - 7).clamp(0.0, width - 14);
            final tick35X = 0.35 * width;
            final tick65X = 0.65 * width;

            return Column(
              children: [
                SizedBox(
                  height: 30,
                  width: width,
                  child: Stack(
                    clipBehavior: Clip.none,
                    children: [
                      // Base 1px hairline track segmented at 35 and 65
                      Positioned(
                        left: 0,
                        right: 0,
                        top: 14,
                        child: Row(
                          children: [
                            Expanded(
                              flex: 35,
                              child: Container(
                                height: 2,
                                color: BrandColors.tundaBeli.withValues(alpha: 0.55),
                              ),
                            ),
                            Expanded(
                              flex: 30,
                              child: Container(
                                height: 2,
                                color: BrandColors.pertimbangkan.withValues(alpha: 0.65),
                              ),
                            ),
                            Expanded(
                              flex: 35,
                              child: Container(
                                height: 2,
                                color: BrandColors.beliBal.withValues(alpha: 0.75),
                              ),
                            ),
                          ],
                        ),
                      ),
                      // Tick 0
                      Positioned(
                        left: 0,
                        top: 9,
                        child: Container(width: 1, height: 12, color: BrandColors.border),
                      ),
                      // Tick 35
                      Positioned(
                        left: tick35X - 0.5,
                        top: 7,
                        child: Container(
                          width: 1.2,
                          height: 16,
                          color: BrandColors.onBackground.withValues(alpha: 0.7),
                        ),
                      ),
                      // Tick 65
                      Positioned(
                        left: tick65X - 0.5,
                        top: 7,
                        child: Container(
                          width: 1.2,
                          height: 16,
                          color: BrandColors.onBackground.withValues(alpha: 0.7),
                        ),
                      ),
                      // Tick 100
                      Positioned(
                        right: 0,
                        top: 9,
                        child: Container(width: 1, height: 12, color: BrandColors.border),
                      ),
                      // Score pointer marker
                      Positioned(
                        left: clampedMarkerLeft,
                        top: 8,
                        child: Container(
                          width: 14,
                          height: 14,
                          decoration: BoxDecoration(
                            color: visual.color,
                            shape: BoxShape.circle,
                            border: Border.all(
                              color: BrandColors.background,
                              width: 2.5,
                            ),
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
                SizedBox(
                  height: 18,
                  width: width,
                  child: Stack(
                    children: [
                      Positioned(
                        left: 0,
                        child: Text(
                          '0',
                          style: monoStyle(
                            fontSize: 11,
                            fontWeight: FontWeight.w500,
                            color: BrandColors.textSecondary,
                          ),
                        ),
                      ),
                      Positioned(
                        left: (tick35X - 8).clamp(0.0, width - 20),
                        child: Text(
                          '35',
                          style: monoStyle(
                            fontSize: 11,
                            fontWeight: FontWeight.w600,
                            color: BrandColors.onBackground,
                          ),
                        ),
                      ),
                      Positioned(
                        left: (tick65X - 8).clamp(0.0, width - 20),
                        child: Text(
                          '65',
                          style: monoStyle(
                            fontSize: 11,
                            fontWeight: FontWeight.w600,
                            color: BrandColors.onBackground,
                          ),
                        ),
                      ),
                      Positioned(
                        right: 0,
                        child: Text(
                          '100',
                          style: monoStyle(
                            fontSize: 11,
                            fontWeight: FontWeight.w500,
                            color: BrandColors.textSecondary,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            );
          },
        ),
        const SizedBox(height: 6),
        Text(
          _marginText(),
          style: const TextStyle(
            fontSize: 12,
            color: BrandColors.textSecondary,
          ),
        ),
      ],
    );
  }
}

/// Three-tab floating pill navigation (`Kalkulator`, `Riwayat`, `Tentang`).
class FloatingPillNav extends StatelessWidget {
  const FloatingPillNav({
    super.key,
    required this.currentIndex,
    required this.onSelect,
  });

  final int currentIndex;
  final ValueChanged<int> onSelect;

  @override
  Widget build(BuildContext context) {
    final items = const [
      (label: 'Kalkulator', icon: Icons.tune_rounded),
      (label: 'Riwayat', icon: Icons.history_rounded),
      (label: 'Tentang', icon: Icons.verified_user_outlined),
    ];

    return Container(
      padding: const EdgeInsets.all(6),
      decoration: BoxDecoration(
        color: BrandColors.surfaceElevated,
        borderRadius: BorderRadius.circular(999),
        border: Border.all(color: BrandColors.border, width: 1),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.max,
        children: List.generate(items.length, (idx) {
          final selected = idx == currentIndex;
          final item = items[idx];
          return Expanded(
            child: Semantics(
              button: true,
              selected: selected,
              label: item.label,
              child: InkWell(
                borderRadius: BorderRadius.circular(999),
                onTap: () => onSelect(idx),
                child: AnimatedContainer(
                  duration: const Duration(milliseconds: 140),
                  curve: const Cubic(0.2, 0, 0, 1),
                  constraints: const BoxConstraints(minHeight: 48),
                  padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 8),
                  decoration: BoxDecoration(
                    color: selected ? BrandColors.primary : Colors.transparent,
                    borderRadius: BorderRadius.circular(999),
                  ),
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Icon(
                        item.icon,
                        size: 18,
                        color: selected
                            ? BrandColors.onPrimary
                            : BrandColors.textSecondary,
                      ),
                      const SizedBox(width: 6),
                      Flexible(
                        child: Text(
                          item.label,
                          overflow: TextOverflow.ellipsis,
                          maxLines: 1,
                          style: TextStyle(
                            fontFamily: 'Commissioner',
                            fontFamilyFallback: const ['sans-serif'],
                            fontSize: 12.5,
                            fontWeight: FontWeight.w600,
                            color: selected
                                ? BrandColors.onPrimary
                                : BrandColors.onBackground,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          );
        }),
      ),
    );
  }
}
