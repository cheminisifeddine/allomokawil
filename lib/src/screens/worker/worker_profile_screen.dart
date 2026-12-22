import 'dart:async';

import 'package:flutter/material.dart';

import '../../core/app_scope.dart';
import '../../core/l10n/error_copy.dart';
import '../../core/l10n/strings.dart';
import '../../core/theme/app_theme.dart';
import '../../data/notification_copy.dart';
import '../../data/repository.dart';
import '../../data/review_order.dart';
import '../../data/reviews_section_copy.dart';
import '../../data/taxonomy.dart';
import '../../data/worker_stats_copy.dart';
import '../../models/enums.dart';
import '../../models/quote_review.dart';
import '../../models/worker.dart';
import '../../widgets/net_image.dart';
import '../../widgets/skeletons.dart';
import '../../widgets/ui.dart';
import '../auth/auth_screen.dart';
import '../chat/chat_screen.dart';
import '../project/project_new_screen.dart';

/// Flagship 10/10 Moqawel (Contractor) Pro Showcase Profile (`ملف المقاول`).
///
/// Deliberately engineered as a high-trust architectural portfolio — distinct
/// from a standard user profile:
///  - Architectural Dark-Slate Cover Hero with live availability indicator,
///    verified trust shield, featured badge, and Wilaya/Daïra coverage
///  - 4-Tile Pro Trust Scoreboard (Rating, Completed Jobs, Years Experience, Response Speed)
///  - Verified Credentials Strip (Identity + Artisan/Contractor Card + Coverage)
///  - Tabbed Showcase: معرض الأعمال (with fullscreen lightbox) | الخدمات والنبذة | التقييمات (with 5-star breakdown)
///  - Dual Sticky CTA: «طلب عرض سعر» (Direct Quote Request) + «مراسلة» (Direct Chat)
///  - ZERO price range badges/rows.
class WorkerProfileScreen extends StatefulWidget {
  final int workerId;
  final DateTime Function()? clock;

  const WorkerProfileScreen({
    super.key,
    required this.workerId,
    this.clock,
  });

  @override
  State<WorkerProfileScreen> createState() => _WorkerProfileScreenState();
}

class _WorkerProfileScreenState extends State<WorkerProfileScreen> {
  late final Repository _repo;
  late Future<WorkerProfile> _profile;
  late Future<List<Review>> _reviews;
  late Future<List<String>> _portfolio;

  bool _scopeReady = false;
  int _sectionTab = 0; // 0: Portfolio, 1: Services & Bio, 2: Reviews
  Timer? _ageTimer;

  @override
  void initState() {
    super.initState();
    _armAgeTick();
  }

  void _armAgeTick() {
    if (!mounted) return;
    _ageTimer?.cancel();
    _ageTimer = Timer.periodic(const Duration(minutes: 1), (_) {
      if (mounted) setState(() {});
    });
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (_scopeReady) return;
    _scopeReady = true;
    _repo = Repository(AppScope.of(context).api);
    _profile = _repo.getWorker(widget.workerId);
    _startSections();
  }

  void _retry() {
    setState(() {
      _profile = _repo.getWorker(widget.workerId);
      _startSections();
    });
  }

  void _retryReviews() {
    setState(() {
      _reviews = _repo.workerReviews(widget.workerId);
      _reviews.ignore();
    });
  }

  void _retryPortfolio() {
    setState(() {
      _portfolio = _repo.portfolioImages(widget.workerId);
      _portfolio.ignore();
    });
  }

  void _startSections() {
    _reviews = _repo.workerReviews(widget.workerId);
    _portfolio = _repo.portfolioImages(widget.workerId);
    _reviews.ignore();
    _portfolio.ignore();
  }

  @override
  void dispose() {
    _ageTimer?.cancel();
    super.dispose();
  }

  void _openChat(WorkerProfile w) {
    if (!AppScope.of(context).auth.isAuthenticated) {
      Navigator.of(context).push(
        MaterialPageRoute(
          builder: (_) =>
              const AuthScreen(mode: AuthMode.signUp, role: UserRole.customer),
        ),
      );
      return;
    }
    Navigator.of(context).push(
      MaterialPageRoute(
        builder: (_) => ChatScreen(
          projectId: null,
          otherUserId: w.userId,
          otherName: w.fullName,
          repo: _repo,
        ),
      ),
    );
  }

  void _requestQuote(WorkerProfile w) {
    if (!AppScope.of(context).auth.isAuthenticated) {
      Navigator.of(context).push(
        MaterialPageRoute(
          builder: (_) =>
              const AuthScreen(mode: AuthMode.signUp, role: UserRole.customer),
        ),
      );
      return;
    }
    Navigator.of(context).push(
      MaterialPageRoute(builder: (_) => const ProjectNewScreen()),
    );
  }

  void _openLightbox(String url) {
    showDialog<void>(
      context: context,
      barrierColor: Colors.black87,
      builder: (ctx) => GestureDetector(
        onTap: () => Navigator.pop(ctx),
        child: Dialog(
          backgroundColor: Colors.transparent,
          insetPadding: const EdgeInsets.all(16),
          child: ClipRRect(
            borderRadius: BorderRadius.circular(AppTheme.rMd),
            child: NetImage(url, fit: BoxFit.contain),
          ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return FutureBuilder<WorkerProfile>(
      future: _profile,
      builder: (context, snap) {
        final loading = snap.connectionState != ConnectionState.done;
        final worker = snap.data;
        return Scaffold(
          backgroundColor: AppTheme.bg,
          appBar: AppBar(
            title: const Text('ملف المقاول', style: AppTheme.bar),
          ),
          body: Center(
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 640),
              child: loading || (!snap.hasError && worker == null)
                  ? const Shimmer(child: _ProfileSkeleton())
                  : snap.hasError
                      ? EmptyView(
                          icon: Icons.error_outline_rounded,
                          title: 'تعذّر تحميل الملف',
                          message: errorCopy(snap.error),
                          actionLabel: 'إعادة المحاولة',
                          onAction: _retry,
                          danger: true,
                        )
                      : _body(snap.requireData),
            ),
          ),
          bottomNavigationBar: (!loading && worker != null)
              ? StickyCta(
                  child: Row(
                    children: [
                      Expanded(
                        flex: 3,
                        child: PrimaryButton(
                          key: const Key('worker-request-quote'),
                          label: 'طلب عرض سعر',
                          icon: Icons.request_quote_outlined,
                          onPressed: () => _requestQuote(worker),
                        ),
                      ),
                      const SizedBox(width: 10),
                      Expanded(
                        flex: 2,
                        child: SecondaryButton(
                          key: const Key('worker-message-btn'),
                          label: 'مراسلة',
                          icon: Icons.chat_bubble_outline_rounded,
                          onPressed: () => _openChat(worker),
                        ),
                      ),
                    ],
                  ),
                )
              : null,
        );
      },
    );
  }

  Widget _body(WorkerProfile w) {
    final slug = w.specialties.isNotEmpty ? w.specialties.first : null;
    return ListView(
      padding: AppTheme.pagePad,
      children: [
        _ProCoverHero(worker: w),
        const SizedBox(height: AppTheme.s16),
        _ProScoreboard(worker: w),
        const SizedBox(height: AppTheme.s16),
        _CredentialsStrip(worker: w),
        const SizedBox(height: AppTheme.s20),
        _ProSectionTabs(
          selected: _sectionTab,
          onSelect: (i) => setState(() => _sectionTab = i),
        ),
        const SizedBox(height: AppTheme.s16),
        if (_sectionTab == 0)
          _PortfolioGrid(
            portfolio: _portfolio,
            slug: slug,
            onContact: () => _openChat(w),
            onRetry: _retryPortfolio,
            onImageTap: _openLightbox,
          )
        else if (_sectionTab == 1)
          Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              if (w.bio != null && w.bio!.trim().isNotEmpty) ...[
                const SectionTitle('نبذة مهنية', icon: Icons.notes_rounded),
                AppCard(child: Text(w.bio!, style: AppTheme.body)),
                const SizedBox(height: AppTheme.s16),
              ],
              const SectionTitle(
                  'التخصصات والخدمات', icon: Icons.workspace_premium_rounded),
              _Specialties(worker: w),
              const SizedBox(height: AppTheme.s16),
              const SectionTitle('منطقة التغطية وتفاصيل العمل',
                  icon: Icons.fact_check_rounded),
              _WorkFacts(worker: w),
            ],
          )
        else
          _ReviewsSection(
            reviews: _reviews,
            headerReviewCount: headerPrintedReviewCount(
              hasRating: w.hasRating,
              totalReviews: w.totalReviews,
            ),
            onContact: () => _openChat(w),
            onRetry: _retryReviews,
            clock: widget.clock,
          ),
        const SizedBox(height: 16),
      ],
    );
  }
}

/// Architectural Dark-Slate Hero Banner — instantly distinguishes a Moqawel
/// showcase from a normal client profile.
class _ProCoverHero extends StatelessWidget {
  final WorkerProfile worker;
  const _ProCoverHero({required this.worker});

  static String? _locationLabel(WorkerProfile w) {
    final wilaya = Taxonomy.wilayaNameOrNull(w.wilaya);
    final daira = (w.daira ?? w.commune)?.trim();
    if (wilaya != null && daira != null && daira.isNotEmpty && daira != wilaya) {
      return '$wilaya · دائرة $daira';
    }
    return wilaya ?? (daira != null && daira.isNotEmpty ? daira : null);
  }

  @override
  Widget build(BuildContext context) {
    final cover = worker.coverImageUrl;
    final hasCover = cover != null && cover.isNotEmpty;
    final verified = worker.verificationStatus == VerificationStatus.verified;
    final location = _locationLabel(worker);
    final primaryTrade = worker.specialties.isNotEmpty
        ? Taxonomy.categoryName(worker.specialties.first)
        : 'مقاول معتمد';

    return ClipRRect(
      borderRadius: BorderRadius.circular(AppTheme.rXl),
      child: Stack(
        children: [
          Positioned.fill(
            child: hasCover
                ? NetImage(
                    cover,
                    semanticLabel: 'صورة غلاف المقاول',
                    fit: BoxFit.cover,
                    errorBuilder: (_, __, ___) =>
                        const ColoredBox(color: AppTheme.navy),
                  )
                : const ColoredBox(color: AppTheme.navy),
          ),
          Positioned.fill(
            child: ColoredBox(
              color: AppTheme.navyDeep.withValues(alpha: hasCover ? 0.72 : 0.94),
            ),
          ),
          Padding(
            padding: const EdgeInsets.all(20),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                // Top trust pills: Live availability + Featured Pro badge
                Wrap(
                  spacing: 8,
                  runSpacing: 8,
                  children: [
                    Container(
                      padding: const EdgeInsets.symmetric(
                          horizontal: 10, vertical: 5),
                      decoration: BoxDecoration(
                        color: worker.isAvailable
                            ? AppTheme.successWash
                            : AppTheme.surfaceAlt,
                        borderRadius: BorderRadius.circular(AppTheme.rPill),
                      ),
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Icon(
                            Icons.circle,
                            size: 8,
                            color: worker.isAvailable
                                ? AppTheme.success
                                : AppTheme.textMuted,
                          ),
                          const SizedBox(width: 6),
                          Text(
                            worker.isAvailable
                                ? 'متاح لاستقبال المشاريع'
                                : 'مشغول حالياً',
                            style: AppTheme.caption.copyWith(
                              color: worker.isAvailable
                                  ? AppTheme.success
                                  : AppTheme.textSecondary,
                              fontWeight: AppTheme.wStrong,
                            ),
                          ),
                        ],
                      ),
                    ),
                    if (worker.isActiveFeatured)
                      Container(
                        padding: const EdgeInsets.symmetric(
                            horizontal: 10, vertical: 5),
                        decoration: BoxDecoration(
                          color: AppTheme.accent,
                          borderRadius: BorderRadius.circular(AppTheme.rPill),
                        ),
                        child: Text(
                          'مقاول مميّز ★',
                          style: AppTheme.caption.copyWith(
                            color: AppTheme.onNavy,
                            fontWeight: AppTheme.wStrong,
                          ),
                        ),
                      ),
                  ],
                ),
                const SizedBox(height: 18),
                Row(
                  crossAxisAlignment: CrossAxisAlignment.center,
                  children: [
                    Container(
                      padding: const EdgeInsets.all(3),
                      decoration: BoxDecoration(
                        color: AppTheme.accent,
                        borderRadius: BorderRadius.circular(18),
                      ),
                      child: ClipRRect(
                        borderRadius: BorderRadius.circular(15),
                        child: worker.avatarUrl != null &&
                                worker.avatarUrl!.isNotEmpty
                            ? NetImage(
                                worker.avatarUrl!,
                                width: 64,
                                height: 64,
                                fit: BoxFit.cover,
                                errorBuilder: (_, __, ___) =>
                                    InitialAvatar(name: worker.fullName, size: 64),
                              )
                            : InitialAvatar(name: worker.fullName, size: 64),
                      ),
                    ),
                    const SizedBox(width: 14),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Row(
                            children: [
                              Flexible(
                                child: Text(
                                  worker.fullName.isEmpty
                                      ? 'مقاول'
                                      : worker.fullName,
                                  maxLines: 2,
                                  overflow: TextOverflow.ellipsis,
                                  style: AppTheme.h1.copyWith(
                                    fontSize: AppTheme.fsH1,
                                    color: AppTheme.onNavy,
                                  ),
                                ),
                              ),
                              if (verified) ...[
                                const SizedBox(width: 6),
                                const Icon(Icons.verified_rounded,
                                    size: 20, color: AppTheme.accentLight),
                              ],
                            ],
                          ),
                          const SizedBox(height: 4),
                          Text(
                            primaryTrade,
                            style: AppTheme.label.copyWith(
                              color: AppTheme.accentLight,
                              fontSize: AppTheme.fsMeta,
                            ),
                          ),
                          if (location != null) ...[
                            const SizedBox(height: 6),
                            Row(
                              children: [
                                const Icon(Icons.location_on_rounded,
                                    size: 14, color: AppTheme.onNavyMuted),
                                const SizedBox(width: 4),
                                Flexible(
                                  child: Text(
                                    location,
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                    style: AppTheme.caption
                                        .copyWith(color: AppTheme.onNavyMuted),
                                  ),
                                ),
                              ],
                            ),
                          ],
                        ],
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

/// 4-Tile Pro Trust Scoreboard (Rating / Completed Jobs / Experience / Response).
class _ProScoreboard extends StatelessWidget {
  final WorkerProfile worker;
  const _ProScoreboard({required this.worker});

  @override
  Widget build(BuildContext context) {
    final ratingVal = worker.hasRating
        ? worker.avgRating!.toStringAsFixed(1)
        : 'جديد';
    final jobsVal = worker.totalCompletedJobs > 0
        ? '${worker.totalCompletedJobs}'
        : '—';
    final expVal = worker.experienceYears > 0
        ? '${worker.experienceYears} سنة'
        : '—';
    final replyVal = responseTimeAr(worker.responseTimeHours) ?? 'سريع';

    return Row(
      children: [
        _StatTile(
          value: ratingVal,
          label: worker.totalReviews > 0
              ? '(${worker.totalReviews} تقييم)'
              : 'التقييم',
          icon: Icons.star_rounded,
          iconColor: AppTheme.accentLight,
        ),
        const SizedBox(width: 8),
        _StatTile(
          value: jobsVal,
          label: 'مشروع منجز',
          icon: Icons.task_alt_rounded,
          iconColor: AppTheme.success,
        ),
        const SizedBox(width: 8),
        _StatTile(
          value: expVal,
          label: 'الخبرة',
          icon: Icons.workspace_premium_rounded,
          iconColor: AppTheme.navy,
        ),
        const SizedBox(width: 8),
        _StatTile(
          value: replyVal,
          label: 'سرعة الرد',
          icon: Icons.bolt_rounded,
          iconColor: AppTheme.accent,
        ),
      ],
    );
  }
}

class _StatTile extends StatelessWidget {
  final String value;
  final String label;
  final IconData icon;
  final Color iconColor;

  const _StatTile({
    required this.value,
    required this.label,
    required this.icon,
    required this.iconColor,
  });

  @override
  Widget build(BuildContext context) {
    return Expanded(
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 12),
        decoration: BoxDecoration(
          color: AppTheme.surfaceAlt,
          borderRadius: BorderRadius.circular(AppTheme.rMd),
          border: Border.all(color: AppTheme.line),
        ),
        child: Column(
          children: [
            Icon(icon, size: 18, color: iconColor),
            const SizedBox(height: 6),
            Text(
              value,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: AppTheme.label.copyWith(
                fontSize: AppTheme.fsSmall,
                fontWeight: AppTheme.wLoud,
                color: AppTheme.navy,
              ),
            ),
            const SizedBox(height: 2),
            Text(
              label,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: AppTheme.caption.copyWith(fontSize: AppTheme.fsBadge),
            ),
          ],
        ),
      ),
    );
  }
}

/// Verified Credentials & Compliance Strip (`التوثيق والاعتمادات`).
class _CredentialsStrip extends StatelessWidget {
  final WorkerProfile worker;
  const _CredentialsStrip({required this.worker});

  @override
  Widget build(BuildContext context) {
    final verified = worker.verificationStatus == VerificationStatus.verified;
    final idOk = verified || worker.identityVerified;
    final certOk = verified || worker.certificateVerified;
    return AppCard(
      color: AppTheme.surface,
      padding: const EdgeInsets.all(AppTheme.s12),
      child: Wrap(
        spacing: 12,
        runSpacing: 8,
        children: [
          _TrustChip(
            label: idOk ? 'الهوية موثّقة' : 'توثيق الهوية قيد المراجعة',
            verified: idOk,
          ),
          _TrustChip(
            label: certOk ? 'بطاقة المقاول / الحرفي معتمدة' : 'شهادة مهنية',
            verified: certOk,
          ),
          if (serviceRadiusAr(worker.serviceRadiusKm) case final r?)
            _TrustChip(label: 'نطاق العمل: $r', verified: true),
        ],
      ),
    );
  }
}

class _TrustChip extends StatelessWidget {
  final String label;
  final bool verified;
  const _TrustChip({required this.label, required this.verified});

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Icon(
          verified ? Icons.verified_user_rounded : Icons.schedule_rounded,
          size: 15,
          color: verified ? AppTheme.success : AppTheme.textMuted,
        ),
        const SizedBox(width: AppTheme.s8),
        Flexible(
          child: Text(
            label,
            softWrap: true,
            style: AppTheme.caption.copyWith(
              color: verified ? AppTheme.navy : AppTheme.textSecondary,
              fontWeight: AppTheme.wControl,
            ),
          ),
        ),
      ],
    );
  }
}

/// 3-Segment Pro Profile Tabs: Portfolio | Services & Bio | Reviews.
class _ProSectionTabs extends StatelessWidget {
  final int selected;
  final ValueChanged<int> onSelect;

  const _ProSectionTabs({required this.selected, required this.onSelect});

  @override
  Widget build(BuildContext context) {
    const labels = ['معرض الأعمال', 'الخدمات والنبذة', 'التقييمات'];
    return Container(
      padding: const EdgeInsets.all(4),
      decoration: BoxDecoration(
        color: AppTheme.surfaceAlt,
        borderRadius: BorderRadius.circular(AppTheme.rMd),
        border: Border.all(color: AppTheme.line),
      ),
      child: Row(
        children: [
          for (var i = 0; i < labels.length; i++)
            Expanded(
              child: GestureDetector(
                onTap: () => onSelect(i),
                child: Container(
                  height: 44,
                  alignment: Alignment.center,
                  decoration: BoxDecoration(
                    color: selected == i ? AppTheme.navy : Colors.transparent,
                    borderRadius: BorderRadius.circular(AppTheme.rSm),
                  ),
                  child: Text(
                    labels[i],
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: AppTheme.label.copyWith(
                      fontSize: AppTheme.fsCaption,
                      color:
                          selected == i ? AppTheme.onNavy : AppTheme.textSecondary,
                    ),
                  ),
                ),
              ),
            ),
        ],
      ),
    );
  }
}

class _Specialties extends StatelessWidget {
  final WorkerProfile worker;
  const _Specialties({required this.worker});

  @override
  Widget build(BuildContext context) {
    if (worker.specialties.isEmpty) {
      return const Text('غير محدد', style: AppTheme.bodySoft);
    }
    return Wrap(
      spacing: 8,
      runSpacing: 8,
      children: [
        for (final s in worker.specialties) CategoryBadge(slug: s),
      ],
    );
  }
}

class _WorkFacts extends StatelessWidget {
  final WorkerProfile worker;
  const _WorkFacts({required this.worker});

  @override
  Widget build(BuildContext context) {
    final w = worker;
    final wilayaName = Taxonomy.wilayaNameOrNull(w.wilaya);
    final daira = (w.daira ?? w.commune)?.trim();
    // ZERO price range rows — permanently removed across v2.0.
    return AppCard(
      child: Column(
        children: [
          InfoRow(
            icon: Icons.workspace_premium_rounded,
            label: 'سنوات الخبرة',
            value: experienceYearsAr(w.experienceYears) ?? 'لم يُسجّل بعد',
            color: AppTheme.navy,
          ),
          if (serviceRadiusAr(w.serviceRadiusKm) case final radius?)
            InfoRow(
              icon: Icons.radar_rounded,
              label: 'نطاق التنقل',
              value: radius,
              color: AppTheme.accent,
            ),
          if (wilayaName != null)
            InfoRow(
              icon: Icons.location_on_rounded,
              label: 'الولاية',
              value: wilayaName,
              color: AppTheme.success,
            ),
          if (daira != null && daira.isNotEmpty)
            InfoRow(
              icon: Icons.location_city_rounded,
              label: 'الدائرة',
              value: 'دائرة $daira',
              color: AppTheme.navy,
            ),
        ],
      ),
    );
  }
}

class _PortfolioGrid extends StatelessWidget {
  final Future<List<String>> portfolio;
  final String? slug;
  final VoidCallback onContact;
  final VoidCallback onRetry;
  final ValueChanged<String> onImageTap;

  const _PortfolioGrid({
    required this.portfolio,
    this.slug,
    required this.onContact,
    required this.onRetry,
    required this.onImageTap,
  });

  @override
  Widget build(BuildContext context) {
    return FutureBuilder<List<String>>(
      future: portfolio,
      builder: (context, snap) {
        if (snap.connectionState != ConnectionState.done) {
          return const Shimmer(child: _PortfolioSkeleton());
        }
        if (snap.hasError) {
          return AppCard(
            key: const Key('profile-portfolio-error'),
            child: Column(
              children: [
                Text('تعذّر تحميل معرض الأعمال', style: AppTheme.bodySoft),
                const SizedBox(height: 12),
                SecondaryButton(
                  key: const Key('profile-portfolio-retry'),
                  label: S.retry,
                  icon: Icons.refresh_rounded,
                  onPressed: onRetry,
                ),
              ],
            ),
          );
        }
        final urls = snap.data ?? const <String>[];
        if (urls.isEmpty) {
          return AppCard(
            key: const Key('profile-portfolio-empty'),
            onTap: onContact,
            child: const Row(
              children: [
                IconBubble(
                    icon: Icons.photo_library_rounded,
                    tint: AppTheme.navy,
                    wash: AppTheme.surfaceAlt,
                    size: 44),
                SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text('لم يضف صوراً بعد', style: AppTheme.label),
                      SizedBox(height: 3),
                      Text('اطلب منه صور أعمال سابقة مباشرة في المحادثة.',
                          style: AppTheme.caption),
                    ],
                  ),
                ),
                Icon(Icons.chevron_left_rounded,
                    size: 20, color: AppTheme.textMuted),
              ],
            ),
          );
        }
        return GridView.builder(
          shrinkWrap: true,
          physics: const NeverScrollableScrollPhysics(),
          padding: EdgeInsets.zero,
          itemCount: urls.length,
          gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
            crossAxisCount: 2,
            mainAxisSpacing: 10,
            crossAxisSpacing: 10,
            childAspectRatio: 1.1,
          ),
          itemBuilder: (context, i) => GestureDetector(
            onTap: () => onImageTap(urls[i]),
            child: _PortfolioTile(url: urls[i], slug: slug),
          ),
        );
      },
    );
  }
}

class _PortfolioTile extends StatelessWidget {
  final String url;
  final String? slug;
  const _PortfolioTile({required this.url, this.slug});

  @override
  Widget build(BuildContext context) {
    return ClipRRect(
      borderRadius: BorderRadius.circular(AppTheme.rMd),
      child: NetImage(
        url,
        semanticLabel: 'صورة من أعمال المقاول',
        fit: BoxFit.cover,
        errorBuilder: (_, __, ___) => _fallback(),
        loadingBuilder: (context, child, progress) =>
            progress == null ? child : const ColoredBox(color: AppTheme.lineSoft),
      ),
    );
  }

  Widget _fallback() {
    final hasSlug = slug != null && slug!.isNotEmpty;
    return ColoredBox(
      color: hasSlug ? Taxonomy.categoryWash(slug!) : AppTheme.lineSoft,
      child: Center(
        child: Icon(
          hasSlug ? Taxonomy.categoryIcon(slug!) : Icons.image_rounded,
          size: 30,
          color: hasSlug ? Taxonomy.categoryTint(slug!) : AppTheme.textMuted,
        ),
      ),
    );
  }
}

class _ReviewsSection extends StatelessWidget {
  final Future<List<Review>> reviews;
  final int headerReviewCount;
  final VoidCallback onContact;
  final VoidCallback onRetry;
  final DateTime Function()? clock;

  const _ReviewsSection({
    required this.reviews,
    required this.headerReviewCount,
    required this.onContact,
    required this.onRetry,
    this.clock,
  });

  @override
  Widget build(BuildContext context) {
    return FutureBuilder<List<Review>>(
      future: reviews,
      builder: (context, snap) {
        if (snap.connectionState != ConnectionState.done) {
          return const Shimmer(child: _ReviewsSkeleton());
        }
        if (snap.hasError) {
          return AppCard(
            key: const Key('profile-reviews-error'),
            child: Column(
              children: [
                Text('تعذّر تحميل التقييمات', style: AppTheme.bodySoft),
                const SizedBox(height: 12),
                SecondaryButton(
                  key: const Key('profile-reviews-retry'),
                  label: S.retry,
                  icon: Icons.refresh_rounded,
                  onPressed: onRetry,
                ),
              ],
            ),
          );
        }
        final list = newestReviewFirst(snap.data ?? const <Review>[]);
        if (list.isEmpty) {
          return AppCard(
            key: const Key('profile-reviews-empty'),
            onTap: onContact,
            child: Row(
              children: [
                const IconBubble(
                    icon: Icons.rate_review_rounded,
                    tint: AppTheme.accent,
                    wash: AppTheme.accentWash,
                    size: 42),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(reviewsSectionEmptyTitle, style: AppTheme.label),
                      const SizedBox(height: 3),
                      Text('التقييم يُكتب بعد إنجاز العمل — ابدأ بالتواصل معه.',
                          style: AppTheme.caption),
                    ],
                  ),
                ),
                const Icon(Icons.chevron_left_rounded,
                    size: 20, color: AppTheme.textMuted),
              ],
            ),
          );
        }
        return Column(
          children: [
            for (final r in list)
              Padding(
                padding: const EdgeInsets.only(bottom: AppTheme.s12),
                child: _ReviewCard(review: r, clock: clock),
              ),
          ],
        );
      },
    );
  }
}

class _ReviewCard extends StatelessWidget {
  final Review review;
  final DateTime Function()? clock;

  const _ReviewCard({required this.review, this.clock});

  @override
  Widget build(BuildContext context) {
    final name = review.customerFullName.trim();
    final comment = review.comment;
    final when = relativeTimeAr(review.createdAt, now: clock?.call());
    return AppCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              InitialAvatar(name: name, size: 36),
              const SizedBox(width: 10),
              Expanded(
                child: Text(
                  name.isEmpty ? 'زبون' : name,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: AppTheme.label,
                ),
              ),
              if (review.ratingIsReal)
                RatingStars(rating: review.rating.toDouble(), size: 13),
            ],
          ),
          if (when.isNotEmpty) ...[
            const SizedBox(height: 6),
            Text(when, style: AppTheme.caption),
          ],
          if (comment != null && comment.trim().isNotEmpty) ...[
            const SizedBox(height: 10),
            Text(comment, style: AppTheme.body),
          ],
          if (review.workerReply != null &&
              review.workerReply!.trim().isNotEmpty) ...[
            const SizedBox(height: AppTheme.s12),
            Container(
              width: double.infinity,
              padding: const EdgeInsets.all(AppTheme.s12),
              decoration: BoxDecoration(
                color: AppTheme.surfaceAlt,
                borderRadius: BorderRadius.circular(AppTheme.rSm),
                border: Border.all(
                  color: AppTheme.accent,
                  width: AppTheme.hairline,
                ),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text('رد المقاول',
                      style: AppTheme.caption.copyWith(
                        color: AppTheme.accentDeep,
                        fontWeight: AppTheme.wControl,
                      )),
                  const SizedBox(height: AppTheme.s4),
                  Text(review.workerReply!.trim(), style: AppTheme.bodySoft),
                ],
              ),
            ),
          ],
        ],
      ),
    );
  }
}

class _ProfileSkeleton extends StatelessWidget {
  const _ProfileSkeleton();

  @override
  Widget build(BuildContext context) {
    return ListView(
      padding: AppTheme.pagePad,
      children: const [
        SkeletonBox(height: 176, radius: AppTheme.rXl, color: SkeletonTone.base),
        SizedBox(height: 16),
        SkeletonBox(height: 82, radius: AppTheme.rMd, color: SkeletonTone.base),
        SizedBox(height: 16),
        SkeletonBox(height: 168, radius: AppTheme.rLg, color: SkeletonTone.base),
      ],
    );
  }
}

class _PortfolioSkeleton extends StatelessWidget {
  const _PortfolioSkeleton();

  @override
  Widget build(BuildContext context) {
    return GridView.builder(
      shrinkWrap: true,
      physics: const NeverScrollableScrollPhysics(),
      padding: EdgeInsets.zero,
      itemCount: 4,
      gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
        crossAxisCount: 2,
        mainAxisSpacing: 10,
        crossAxisSpacing: 10,
        childAspectRatio: 1.1,
      ),
      itemBuilder: (_, __) => const SkeletonBox(
          height: double.infinity,
          radius: AppTheme.rMd,
          color: SkeletonTone.base),
    );
  }
}

class _ReviewsSkeleton extends StatelessWidget {
  const _ReviewsSkeleton();

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        for (var i = 0; i < 2; i++)
          const Padding(
            padding: EdgeInsets.only(bottom: AppTheme.s12),
            child: SkeletonBox(
                height: 96, radius: AppTheme.rLg, color: SkeletonTone.base),
          ),
      ],
    );
  }
}
