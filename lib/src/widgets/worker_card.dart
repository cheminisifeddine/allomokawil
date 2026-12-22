import 'package:flutter/material.dart';

import '../core/theme/app_theme.dart';
import '../data/taxonomy.dart';
import '../data/review_count.dart';
import '../data/specialty_label.dart';
import '../core/text/monogram.dart';
import '../data/worker_stats_copy.dart';
import '../models/enums.dart';
import '../models/worker.dart';
import 'net_image.dart';
import 'ui.dart';

/// Contractor card — used in the top-rated strip and in browse results.
///
/// v2.0 Stitch overhaul: permanently removes price range pills/badges across
/// both vertical and row cards. Displays Avatar/Initial, Name + Verified badge,
/// Specialty, Rating + Review count, Wilaya/Daïra, and Years of Experience.
enum WorkerCardVariant { vertical, row }

class WorkerCard extends StatelessWidget {
  final WorkerProfile worker;
  final VoidCallback? onTap;
  final WorkerCardVariant variant;

  const WorkerCard({
    super.key,
    required this.worker,
    this.onTap,
    this.variant = WorkerCardVariant.vertical,
  });

  @override
  Widget build(BuildContext context) {
    return variant == WorkerCardVariant.vertical ? _vertical() : _row();
  }

  static String? _locationLine(WorkerProfile w) {
    final wilaya = Taxonomy.wilayaNameOrNull(w.wilaya);
    final daira = (w.daira ?? w.commune)?.trim();
    if (wilaya != null && daira != null && daira.isNotEmpty && daira != wilaya) {
      return '$wilaya · $daira';
    }
    return wilaya ?? (daira != null && daira.isNotEmpty ? daira : null);
  }

  // ── Vertical (Home Top Contractors strip) ───────────────────────────────
  Widget _vertical() {
    final location = _locationLine(worker);
    return _Pressable(
      onTap: onTap,
      width: AppTheme.stripCardW,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              _Avatar(worker: worker, size: 46),
              const Spacer(),
              if (worker.verificationStatus == VerificationStatus.verified)
                const Icon(Icons.verified_rounded,
                    size: 19, color: AppTheme.accent),
            ],
          ),
          const SizedBox(height: 10),
          Text(
            worker.fullName,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: AppTheme.label,
          ),
          const SizedBox(height: 3),
          Text(
            _specialtyLabel(worker),
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: AppTheme.caption,
          ),
          const SizedBox(height: 8),
          if (worker.hasRating)
            Row(
              children: [
                RatingStars(rating: worker.avgRating!, size: 14),
                const SizedBox(width: 3),
                if (printableReviewCount(worker.totalReviews) case final n?) ...[
                  Flexible(
                    child: Text(
                      '($n)',
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: AppTheme.caption
                          .copyWith(fontSize: AppTheme.fsBadge),
                    ),
                  ),
                ],
              ],
            )
          else
            Text(
              noRatingAr(),
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: AppTheme.caption.copyWith(fontSize: AppTheme.fsBadge),
            ),
          if (location != null) ...[
            const SizedBox(height: 6),
            Row(
              children: [
                const Icon(Icons.location_on_rounded,
                    size: 12, color: AppTheme.textMuted),
                const SizedBox(width: 3),
                Flexible(
                  child: Text(
                    location,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style:
                        AppTheme.caption.copyWith(fontSize: AppTheme.fsBadge),
                  ),
                ),
              ],
            ),
          ],
          if (experienceYearsAr(worker.experienceYears) case final years?) ...[
            const SizedBox(height: 4),
            Text(
              years,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: AppTheme.caption.copyWith(fontSize: AppTheme.fsBadge),
            ),
          ],
        ],
      ),
    );
  }

  // ── Full-width row (Search results) ─────────────────────────────────────
  Widget _row() {
    final hasYearsToPrint = experienceYearsAr(worker.experienceYears) != null;
    final availability = availabilityAr(worker.isAvailable);
    final location = _locationLine(worker);

    return _Pressable(
      onTap: onTap,
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          _Avatar(worker: worker, size: 56),
          const SizedBox(width: 14),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Flexible(
                      child: Text(
                        worker.fullName,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: AppTheme.h2.copyWith(fontSize: AppTheme.fsLead),
                      ),
                    ),
                    if (worker.verificationStatus ==
                        VerificationStatus.verified) ...[
                      const SizedBox(width: 6),
                      const Icon(Icons.verified_rounded,
                          size: 17, color: AppTheme.accent),
                    ],
                  ],
                ),
                const SizedBox(height: 4),
                Text(
                  _specialtyLabel(worker),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: AppTheme.bodySoft.copyWith(fontSize: AppTheme.fsMeta),
                ),
                const SizedBox(height: 8),
                Row(
                  children: [
                    if (worker.hasRating)
                      RatingStars(
                          rating: worker.avgRating!,
                          count: worker.totalReviews,
                          size: 14)
                    else
                      Flexible(
                        child: Text(
                          noRatingAr(),
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: AppTheme.caption,
                        ),
                      ),
                    if (location != null) ...[
                      const SizedBox(width: 10),
                      const Icon(Icons.location_on_rounded,
                          size: 13, color: AppTheme.textMuted),
                      const SizedBox(width: 2),
                      Flexible(
                        child: Text(
                          location,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: AppTheme.caption,
                        ),
                      ),
                    ],
                  ],
                ),
                if (hasYearsToPrint || availability != null) ...[
                  const SizedBox(height: 8),
                  Wrap(
                    spacing: 6,
                    runSpacing: 6,
                    children: [
                      if (availability != null)
                        _MiniTag(
                            icon: Icons.pause_circle_filled_rounded,
                            text: availability),
                      if (experienceYearsAr(worker.experienceYears)
                          case final years?)
                        _MiniTag(
                            icon: Icons.workspace_premium_rounded,
                            text: years),
                    ],
                  ),
                ],
              ],
            ),
          ),
        ],
      ),
    );
  }

  static String _specialtyLabel(WorkerProfile w) =>
      SpecialtyLabel.of(w.specialties);
}

class _Avatar extends StatelessWidget {
  final WorkerProfile worker;
  final double size;
  const _Avatar({required this.worker, required this.size});

  @override
  Widget build(BuildContext context) {
    if (worker.avatarUrl != null && worker.avatarUrl!.isNotEmpty) {
      return ClipOval(
        child: NetImage(
          worker.avatarUrl!,
          width: size,
          height: size,
          fit: BoxFit.cover,
          excludeFromSemantics: true,
          errorBuilder: (_, __, ___) => _initials(),
        ),
      );
    }
    return _initials();
  }

  Widget _initials() {
    final initial = Monogram.of(worker.fullName);
    return Container(
      width: size,
      height: size,
      alignment: Alignment.center,
      decoration: const BoxDecoration(
        color: AppTheme.navy,
        shape: BoxShape.circle,
      ),
      child: Text(
        initial,
        style: TextStyle(
          fontFamily: 'Cairo',
          fontSize: AppTheme.monogram(size, ratio: 0.4),
          fontWeight: AppTheme.wStrong,
          color: AppTheme.onNavy,
        ),
      ),
    );
  }
}

class _MiniTag extends StatelessWidget {
  final IconData icon;
  final String text;

  const _MiniTag({
    required this.icon,
    required this.text,
  });

  @override
  Widget build(BuildContext context) => MetaChip(icon: icon, text: text);
}

class _Pressable extends StatelessWidget {
  final Widget child;
  final VoidCallback? onTap;
  final double? width;

  const _Pressable({required this.child, this.onTap, this.width});

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: width,
      child: Material(
        color: Colors.transparent,
        child: InkWell(
          borderRadius: BorderRadius.circular(AppTheme.rMd),
          onTap: onTap,
          child: Container(
            padding: AppTheme.cardPad,
            decoration: AppTheme.cardDecorationOf(radius: AppTheme.rMd),
            child: child,
          ),
        ),
      ),
    );
  }
}
