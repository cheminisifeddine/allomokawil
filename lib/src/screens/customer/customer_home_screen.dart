import 'dart:async';

import 'package:flutter/material.dart';

import '../../core/app_scope.dart';
import '../../core/auth_gate.dart';
import '../../core/l10n/error_copy.dart';
import '../../core/l10n/strings.dart';
import '../../core/location/place_state.dart';
import '../../core/theme/app_theme.dart';
import '../../data/repository.dart';
import '../../data/stale_home_strip_copy.dart';
import '../../data/taxonomy.dart';
import '../../data/unread_message_count.dart';
import '../../data/unread_message_trust.dart';
import '../../models/chat.dart';
import '../../models/worker.dart';
import '../../widgets/app_tab_bar.dart';
import '../../widgets/notifications_bell.dart';
import '../../widgets/skeletons.dart';
import '../../widgets/ui.dart';
import '../../widgets/worker_card.dart';
import '../browse/browse_screen.dart';
import '../chat/chat_list_screen.dart';
import '../profile_screen.dart';
import '../project/project_new_screen.dart';
import '../project/projects_screen.dart';
import '../worker/worker_profile_screen.dart';

/// Allo Moqawel v2.0 Explore / Home Screen (`استكشف`).
///
/// Stripped to ONLY two core sections per Stitch v2.0 overhaul:
///   1. Search & Discovery (Auto-location pill, "ماذا تريد أن تنجز؟", Search bar, Specialties quick-pills)
///   2. Top Contractors ("أفضل المقاولين" + "عرض الكل >") ready for future sponsored/featured placements
///
/// Permanently removed: orange "انشر مشروعك مجاناً" banner, ClientStartCard,
/// and the redundant "مشاريعي الأخيرة" section (available in the bottom bar tab).
class CustomerHomeScreen extends StatefulWidget {
  const CustomerHomeScreen({super.key, this.clock});

  final DateTime Function()? clock;

  @override
  State<CustomerHomeScreen> createState() => _CustomerHomeScreenState();
}

class _CustomerHomeScreenState extends State<CustomerHomeScreen>
    with WidgetsBindingObserver, UnreadCountOnResume {
  int _tab = 0;
  late final Repository _repo;
  late final UnreadMessageTrust _messages;
  late Future<List<WorkerProfile>> _topWorkers;

  ContractorStripRead? _workersRead;
  int _workersToken = 0;
  Timer? _ageTimer;

  Future<List<Conversation>>? _conversations;
  bool _guest = false;
  int _unreadMessages = 0;
  int _unreadToken = 0;
  PlaceState? _place;
  bool _scopeReady = false;

  @override
  void initState() {
    super.initState();
    registerUnreadOnResume(this);
  }

  @override
  void readUnreadOnResume() {
    if (!_scopeReady || !mounted || _guest) return;
    _conversations = _repo.conversations();
    _unreadToken++;
    _resolveUnread();
  }

  void _armWorkers(Future<List<WorkerProfile>> read, {required String? wilaya}) {
    _topWorkers = read;
    final token = ++_workersToken;
    read.then((list) {
      if (!mounted || token != _workersToken) return;
      setState(() {
        _workersRead = ContractorStripRead(
          rows: list,
          rowsAsked: wilaya,
          asked: wilaya,
          reason: null,
          readAt: _now(),
        );
      });
      _armAgeTick();
    }, onError: (Object e, StackTrace _) {
      if (!mounted || token != _workersToken) return;
      setState(() {
        final prev = _workersRead;
        _workersRead = ContractorStripRead(
          rows: prev?.rows,
          rowsAsked: prev?.rowsAsked,
          asked: wilaya,
          reason: errorCopy(e),
          readAt: prev?.readAt,
        );
      });
    });
  }

  void _resolveUnread() {
    final future = _conversations;
    if (future == null) {
      _unreadMessages = 0;
      return;
    }
    final token = _unreadToken;
    future.then((list) {
      if (!mounted || token != _unreadToken) return;
      _messages.restore();
      final total = unreadMessageTotal(list);
      if (_unreadMessages == total) return;
      setState(() => _unreadMessages = total);
    }).catchError((Object _) {
      if (!mounted || token != _unreadToken) return;
      _messages.withdraw();
    });
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (_scopeReady) return;
    _scopeReady = true;
    final scope = AppScope.of(context);
    _repo = Repository(scope.api);
    _messages = scope.messages;
    _guest = AuthGate.isGuest(context);
    _place = AppScope.maybeOf(context)?.place;
    _place?.addListener(_onPlaceChanged);
    _armWorkers(
      _repo.topWorkers(limit: 12, preferWilaya: _place?.wilayaId),
      wilaya: _place?.wilayaId,
    );
    if (_guest) {
      _conversations = null;
      _unreadMessages = 0;
    } else {
      _conversations = _repo.conversations();
      _unreadToken++;
      _resolveUnread();
    }
  }

  void _onPlaceChanged() {
    final id = _place?.wilayaId;
    if (!mounted) return;
    setState(() {
      _armWorkers(_repo.topWorkers(limit: 12, preferWilaya: id), wilaya: id);
    });
  }

  @override
  void dispose() {
    _ageTimer?.cancel();
    _place?.removeListener(_onPlaceChanged);
    unregisterUnreadOnResume(this);
    super.dispose();
  }

  DateTime _now() => (widget.clock ?? DateTime.now)();

  void _armAgeTick() {
    if (!mounted) return;
    _ageTimer?.cancel();
    _ageTimer = Timer.periodic(const Duration(minutes: 1), (_) {
      if (!mounted || _workersRead?.readAt == null) return;
      setState(() {});
    });
  }

  void _reloadWorkers() => setState(() {
        _armWorkers(
          _repo.topWorkers(limit: 12, preferWilaya: _place?.wilayaId),
          wilaya: _place?.wilayaId,
        );
      });

  Future<void> _refresh() async {
    _reloadWorkers();
    if (!_guest) {
      _conversations = _repo.conversations();
      _unreadToken++;
      _resolveUnread();
    }
    final reads = <Future<void>>[
      _topWorkers.then((_) {}, onError: (_, __) {}),
      if (!_guest && _conversations != null)
        _conversations!.then((_) {}, onError: (_, __) {}),
    ];
    await Future.wait(reads);
  }

  Future<void> _detectLocation() async {
    final place = _place;
    if (place == null) return;
    await place.askAndDetect(force: true);
    if (mounted) _reloadWorkers();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppTheme.bg,
      body: IndexedStack(index: _tab, children: [
        _ExploreView(
          topWorkers: _topWorkers,
          workersRead: _workersRead,
          workersQuestion: _place?.wilayaId,
          now: _now(),
          onRetryWorkers: _reloadWorkers,
          onRefresh: _refresh,
          onLocationTap: _detectLocation,
          onBrowseAll: () => _push(
              BrowseScreen(customerSide: true, initialWilaya: _place?.wilayaId)),
          onBrowseCategory: (slug) => _push(BrowseScreen(
            customerSide: true,
            initialCategory: slug,
            initialWilaya: _place?.wilayaId,
          )),
          onWorker: (w) => _push(WorkerProfileScreen(workerId: w.id)),
        ),
        ProjectsScreen(repo: _repo),
        ChatListScreen(
          repo: _repo,
          initial: _conversations,
          onDiscover: () => _push(const BrowseScreen(customerSide: true)),
          onRead: (list) {
            if (!mounted) return;
            _messages.restore();
            setState(() => _unreadMessages = unreadMessageTotal(list));
          },
        ),
        const ProfileScreen(),
      ]),
      bottomNavigationBar: AppTabBar(
        index: _tab,
        onSelect: (i) => setState(() => _tab = i),
        items: [
          const AppTabItem(
              icon: Icons.home_outlined,
              activeIcon: Icons.home_rounded,
              label: 'استكشف'),
          const AppTabItem(
              icon: Icons.folder_outlined,
              activeIcon: Icons.folder_rounded,
              label: 'مشاريعي'),
          AppTabItem(
              icon: Icons.chat_bubble_outline_rounded,
              activeIcon: Icons.chat_bubble_rounded,
              label: 'الرسائل',
              badge: _unreadMessages,
              countsMessages: true),
          const AppTabItem(
              icon: Icons.person_outline_rounded,
              activeIcon: Icons.person_rounded,
              label: 'حسابي'),
        ],
        action: AppTabAction(
          icon: Icons.add_rounded,
          label: 'مشروع جديد',
          onTap: () => _gatedPost(),
        ),
      ),
    );
  }

  Future<void> _gatedPost() async {
    if (!await AuthGate.requireAuth(context, what: 'لنشر مشروعك')) return;
    if (!mounted) return;
    _push(const ProjectNewScreen());
  }

  void _push(Widget screen) {
    Navigator.of(context)
        .push(MaterialPageRoute(builder: (_) => screen))
        .then((_) {
      if (!mounted || _guest) return;
      setState(() {
        _conversations = _repo.conversations();
        _unreadToken++;
        _resolveUnread();
      });
    });
  }
}

/// Stripped v2.0 Explore tab: Search/Discovery + Top Contractors only.
class _ExploreView extends StatelessWidget {
  final Future<List<WorkerProfile>> topWorkers;
  final ContractorStripRead? workersRead;
  final String? workersQuestion;
  final DateTime now;
  final VoidCallback onRetryWorkers;
  final Future<void> Function() onRefresh;
  final VoidCallback onLocationTap;
  final VoidCallback onBrowseAll;
  final void Function(String) onBrowseCategory;
  final void Function(WorkerProfile) onWorker;

  const _ExploreView({
    required this.topWorkers,
    required this.workersRead,
    required this.workersQuestion,
    required this.now,
    required this.onRetryWorkers,
    required this.onRefresh,
    required this.onLocationTap,
    required this.onBrowseAll,
    required this.onBrowseCategory,
    required this.onWorker,
  });

  @override
  Widget build(BuildContext context) {
    final user = AppScope.of(context).auth.user;
    final rawName = user?.fullName.trim() ?? '';
    final profileWilaya = user?.wilaya;
    final place = AppScope.maybeOf(context)?.place;
    final wilayaId = (profileWilaya == null || profileWilaya.isEmpty)
        ? place?.wilayaId
        : profileWilaya;
    final resolvedWilaya = Taxonomy.wilayaNameOrNull(wilayaId);
    final location = resolvedWilaya ?? 'كل الولايات';

    return RefreshIndicator(
      onRefresh: onRefresh,
      color: AppTheme.navy,
      backgroundColor: AppTheme.surface,
      child: CustomScrollView(
        physics: const AlwaysScrollableScrollPhysics(),
        slivers: [
          // ── Section 1: Minimalist Header + Search + Specialties ─────────
          SliverToBoxAdapter(
            child: _HomeHeader(
              name: rawName.isEmpty ? null : rawName,
              location: location,
              locationBusy: place?.busy ?? false,
              onLocationTap: onLocationTap,
              onSearch: onBrowseAll,
            ),
          ),

          SliverToBoxAdapter(
            child: Padding(
              padding: const EdgeInsets.fromLTRB(
                  AppTheme.gutter, AppTheme.s20, AppTheme.gutter, AppTheme.s12),
              child: SectionTitle(
                'التخصصات',
                icon: Icons.grid_view_rounded,
                actionText: 'عرض الكل',
                onAction: onBrowseAll,
              ),
            ),
          ),
          SliverToBoxAdapter(
            child: _SpecialtiesQuickPills(onTap: onBrowseCategory),
          ),

          // ── Section 2: Top Contractors (`أفضل المقاولين`) ────────────────
          SliverToBoxAdapter(
            child: Padding(
              padding: const EdgeInsets.fromLTRB(
                  AppTheme.gutter, AppTheme.s24, AppTheme.gutter, AppTheme.s12),
              child: SectionTitle(
                'أفضل المقاولين',
                icon: Icons.workspace_premium_rounded,
                actionText: 'عرض الكل',
                onAction: onBrowseAll,
              ),
            ),
          ),
          FutureBuilder<List<WorkerProfile>>(
            future: topWorkers,
            builder: (context, snap) {
              final waiting = snap.connectionState != ConnectionState.done;
              final failed = snap.hasError && !waiting;
              final mine = workersRead?.asked == workersQuestion;
              final rowsMine = workersRead?.rowsAsked == workersQuestion;
              final stale = failed && mine && workersRead?.reason != null;
              final shown = (waiting || failed)
                  ? (rowsMine ? workersRead?.rows : null)
                  : (snap.data ?? const <WorkerProfile>[]);

              if (shown == null) {
                if (waiting) {
                  return const SliverToBoxAdapter(
                      child: Shimmer(child: _WorkerStripSkeleton()));
                }
                return SliverToBoxAdapter(
                  child: EmptyView(
                    icon: Icons.wifi_off_rounded,
                    title: 'تعذّر جلب المقاولين',
                    message: 'تحقق من اتصالك بالإنترنت ثم أعد المحاولة',
                    actionLabel: 'إعادة المحاولة',
                    onAction: onRetryWorkers,
                  ),
                );
              }
              if (shown.isEmpty) {
                return SliverToBoxAdapter(
                  child: EmptyView(
                    icon: Icons.people_outline_rounded,
                    title: 'لا يوجد مقاولون حالياً',
                    message: 'جرّب تصفح كل الولايات أو البحث عن تخصص آخر.',
                    actionLabel: 'استكشاف الكل',
                    onAction: onBrowseAll,
                  ),
                );
              }

              return SliverToBoxAdapter(
                child: Column(
                  children: [
                    if (stale)
                      Padding(
                        padding: const EdgeInsets.fromLTRB(
                            AppTheme.gutter, 0, AppTheme.gutter, AppTheme.s12),
                        child: _StaleHomeStripBand(
                          key: const Key('stale-workers'),
                          line: staleHomeStripLineWithAgeAr(
                            workersRead!.reason!,
                            workersRead!.readAt,
                            StaleHomeStrip.contractors,
                            now: now,
                          ),
                        ),
                      ),
                    Padding(
                      padding: const EdgeInsets.symmetric(
                          horizontal: AppTheme.gutter),
                      child: Column(
                        children: [
                          for (var i = 0; i < shown.length; i++) ...[
                            if (i > 0) const SizedBox(height: 12),
                            WorkerCard(
                              worker: shown[i],
                              variant: WorkerCardVariant.row,
                              onTap: () => onWorker(shown[i]),
                            ),
                          ],
                        ],
                      ),
                    ),
                  ],
                ),
              );
            },
          ),
          const SliverToBoxAdapter(child: SizedBox(height: 32)),
        ],
      ),
    );
  }
}

/// Stitch v2.0 minimalist pure-white header: brand mark + auto-location pill,
/// prompt "ماذا تريد أن تنجز؟", and prominent search bar.
class _HomeHeader extends StatelessWidget {
  final String? name;
  final String location;
  final bool locationBusy;
  final VoidCallback onLocationTap;
  final VoidCallback onSearch;

  const _HomeHeader({
    required this.name,
    required this.location,
    required this.locationBusy,
    required this.onLocationTap,
    required this.onSearch,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: const BoxDecoration(
        color: AppTheme.surface,
        border: Border(
            bottom: BorderSide(color: AppTheme.line, width: AppTheme.hairline)),
      ),
      child: SafeArea(
        bottom: false,
        child: Padding(
          padding: const EdgeInsets.fromLTRB(
              AppTheme.gutter, AppTheme.s12, AppTheme.gutter, AppTheme.s20),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Image.asset(
                    'assets/brand/mark.png',
                    excludeFromSemantics: true,
                    width: 34,
                    height: 34,
                    fit: BoxFit.contain,
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          name != null ? 'مرحباً، $name' : S.appName,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: AppTheme.h2.copyWith(color: AppTheme.navy),
                        ),
                      ],
                    ),
                  ),
                  InkWell(
                    key: const Key('home-location-pill'),
                    onTap: onLocationTap,
                    borderRadius: BorderRadius.circular(AppTheme.rPill),
                    child: Container(
                      padding: const EdgeInsets.symmetric(
                          horizontal: 12, vertical: 8),
                      decoration: BoxDecoration(
                        color: AppTheme.surfaceAlt,
                        borderRadius: BorderRadius.circular(AppTheme.rPill),
                        border: Border.all(color: AppTheme.line),
                      ),
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Icon(
                            locationBusy
                                ? Icons.my_location_rounded
                                : Icons.location_on_rounded,
                            size: 15,
                            color: AppTheme.accent,
                          ),
                          const SizedBox(width: 5),
                          ConstrainedBox(
                            constraints: const BoxConstraints(maxWidth: 125),
                            child: Text(
                              location,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: AppTheme.label.copyWith(
                                fontSize: AppTheme.fsCaption,
                                color: AppTheme.navy,
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                  const SizedBox(width: 4),
                  const NotificationsBell(onNavy: false),
                ],
              ),
              const SizedBox(height: 20),
              Text(
                'ماذا تريد أن تنجز؟',
                style: AppTheme.display.copyWith(color: AppTheme.navy),
              ),
              const SizedBox(height: 14),
              _SearchBar(onTap: onSearch),
            ],
          ),
        ),
      ),
    );
  }
}

class _SearchBar extends StatelessWidget {
  final VoidCallback onTap;

  const _SearchBar({required this.onTap});

  @override
  Widget build(BuildContext context) {
    return Material(
      color: AppTheme.surfaceAlt,
      borderRadius: BorderRadius.circular(AppTheme.rMd),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(AppTheme.rMd),
        child: Container(
          constraints: const BoxConstraints(minHeight: AppTheme.tapMin),
          padding: const EdgeInsets.symmetric(horizontal: 16),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(AppTheme.rMd),
            border: Border.all(color: AppTheme.line),
          ),
          child: Row(
            children: [
              const Icon(Icons.search_rounded, color: AppTheme.navy, size: 22),
              const SizedBox(width: 10),
              Expanded(
                child: Text(
                  'ابحث عن حرفي أو تخصص...',
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: AppTheme.body.copyWith(
                    fontSize: AppTheme.fsBody,
                    color: AppTheme.textMuted,
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// Clean horizontal Specialties quick-pills (`التخصصات`).
class _SpecialtiesQuickPills extends StatelessWidget {
  final ValueChanged<String> onTap;

  const _SpecialtiesQuickPills({required this.onTap});

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      height: 52,
      child: ListView.separated(
        scrollDirection: Axis.horizontal,
        padding: const EdgeInsets.symmetric(horizontal: AppTheme.gutter),
        itemCount: Taxonomy.categories.length,
        separatorBuilder: (_, __) => const SizedBox(width: 8),
        itemBuilder: (context, i) {
          final c = Taxonomy.categories[i];
          return Material(
            color: AppTheme.surfaceAlt,
            borderRadius: BorderRadius.circular(AppTheme.rPill),
            child: InkWell(
              onTap: () => onTap(c.slug),
              borderRadius: BorderRadius.circular(AppTheme.rPill),
              child: Container(
                padding:
                    const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
                decoration: BoxDecoration(
                  borderRadius: BorderRadius.circular(AppTheme.rPill),
                  border: Border.all(color: AppTheme.line),
                ),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Icon(c.icon, size: 17, color: AppTheme.navy),
                    const SizedBox(width: 7),
                    Text(
                      c.name,
                      style: AppTheme.label.copyWith(
                        fontSize: AppTheme.fsMeta,
                        color: AppTheme.textPrimary,
                      ),
                    ),
                  ],
                ),
              ),
            ),
          );
        },
      ),
    );
  }
}

class _StaleHomeStripBand extends StatelessWidget {
  const _StaleHomeStripBand({super.key, required this.line});

  final String line;

  @override
  Widget build(BuildContext context) {
    return AppCard(
      color: AppTheme.accentWash,
      borderColor: AppTheme.accent,
      padding: AppTheme.cardPadRail,
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Icon(Icons.history_toggle_off_rounded,
              size: AppTheme.s20, color: AppTheme.accentDeep),
          const SizedBox(width: AppTheme.s8),
          Expanded(
            child: Text(
              line,
              style: AppTheme.body.copyWith(
                color: AppTheme.accentDeep,
                height: AppTheme.lhProse,
                fontWeight: AppTheme.wControl,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _WorkerStripSkeleton extends StatelessWidget {
  const _WorkerStripSkeleton();

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: AppTheme.gutter),
      child: Column(
        children: [
          for (var i = 0; i < 3; i++)
            Container(
              margin: EdgeInsets.only(bottom: i == 2 ? 0 : 12),
              padding: AppTheme.cardPad,
              decoration: AppTheme.cardDecorationOf(radius: AppTheme.rMd),
              child: const Row(
                children: [
                  SkeletonBox(
                      height: 54,
                      width: 54,
                      radius: 27,
                      color: SkeletonTone.base),
                  SizedBox(width: 14),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        SkeletonBox(
                            height: 14, width: 140, color: SkeletonTone.base),
                        SizedBox(height: 8),
                        SkeletonBox(
                            height: 12, width: 100, color: SkeletonTone.base),
                        SizedBox(height: 8),
                        SkeletonBox(
                            height: 11, width: 80, color: SkeletonTone.base),
                      ],
                    ),
                  ),
                ],
              ),
            ),
        ],
      ),
    );
  }
}

class ContractorStripRead {
  const ContractorStripRead({
    required this.rows,
    required this.rowsAsked,
    required this.asked,
    required this.reason,
    required this.readAt,
  });

  final List<WorkerProfile>? rows;
  final String? rowsAsked;
  final String? asked;
  final String? reason;
  final DateTime? readAt;
}
