import 'dart:async';

import 'package:flutter/material.dart';

import '../../core/app_scope.dart';
import '../../core/l10n/error_copy.dart';
import '../../core/text/arabic_search.dart';
import '../../core/theme/app_theme.dart';
import '../../data/dairas.dart';
import '../../data/empty_phone_search_copy.dart';
import '../../data/repository.dart';
import '../../data/stale_directory_copy.dart';
import '../../data/taxonomy.dart';
import '../../data/worker_phone_search.dart';
import '../../models/worker.dart';
import '../../widgets/empty_state.dart';
import '../../widgets/skeletons.dart';
import '../../widgets/trade_filter_bar.dart';
import '../../widgets/ui.dart';
import '../../widgets/worker_card.dart';
import '../worker/worker_profile_screen.dart';

/// Allo Moqawel v2.0 Contractor Search & Discovery Screen (`ابحث عن مقاول`).
///
/// Features:
/// - Full 69 Algerian Wilayas (including newly promoted wilayas e.g. `68 بوسعادة`)
/// - Instant-search Wilaya bottom sheet with "كل الولايات" + one-tap GPS auto-detect
/// - 2-Level optional Daïra (`الدائرة`) filter chip defaulting to "كل الدوائر"
/// - Strict separation of HTTP 200 empty results from genuine network/5xx failures
/// - Clean contractor cards with ZERO price range badges
class BrowseScreen extends StatefulWidget {
  final bool customerSide;
  final String? initialCategory;
  final String? initialWilaya;
  final String? initialDaira;
  final String? initialQuery;
  final DateTime Function()? clock;

  const BrowseScreen({
    super.key,
    this.customerSide = true,
    this.initialCategory,
    this.initialWilaya,
    this.initialDaira,
    this.initialQuery,
    this.clock,
  });

  @override
  State<BrowseScreen> createState() => _BrowseScreenState();
}

class _BrowseScreenState extends State<BrowseScreen> {
  late final Repository _repo;
  final _search = TextEditingController();
  String? _category;
  String? _wilaya;
  String? _daira;
  String _query = '';

  Future<List<WorkerProfile>>? _future;
  DirectoryRead? _cache;
  String? _staleReason;
  Timer? _ageTimer;
  bool _scopeReady = false;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (_scopeReady) return;
    _scopeReady = true;
    _repo = Repository(AppScope.of(context).api);
    _category = widget.initialCategory;
    _wilaya = widget.initialWilaya;
    _daira = widget.initialDaira;
    _query = widget.initialQuery ?? '';
    if (_query.isNotEmpty) _search.text = _query;
    unawaited(DairaIndex.instance.ensureLoaded());
    _arm(
      _repo.searchWorkers(
        category: _category,
        wilaya: _wilaya,
        daira: _daira,
        query: _query,
      ),
      _question,
    );
  }

  DirectoryQuestion get _question => DirectoryQuestion(
        category: _category,
        wilaya: _wilaya,
        daira: _daira,
        query: _query,
      );

  void _arm(Future<List<WorkerProfile>> read, DirectoryQuestion q) {
    _future = read;
    read.then((list) {
      if (!mounted) return;
      setState(() {
        _cache = DirectoryRead(rows: list, asked: q, readAt: _now());
        _staleReason = null;
      });
      _armAgeTick();
    }, onError: (Object e, StackTrace _) {
      if (!mounted) return;
      setState(() => _staleReason = errorCopy(e));
    });
  }

  void _reload() {
    setState(() => _arm(
          _repo.searchWorkers(
            category: _category,
            wilaya: _wilaya,
            daira: _daira,
            query: _query,
          ),
          _question,
        ));
  }

  Future<void> _refresh() async {
    _reload();
    try {
      await _future;
    } catch (_) {
      // Rendered inside FutureBuilder.
    }
  }

  void _submitSearch(String raw) {
    final next = raw.trim();
    if (next == _query) return;
    _query = next;
    _reload();
  }

  void _clearFilters() {
    setState(() {
      _category = null;
      _wilaya = null;
      _daira = null;
      _query = '';
      _search.clear();
    });
    _reload();
  }

  @override
  void dispose() {
    _ageTimer?.cancel();
    _search.dispose();
    super.dispose();
  }

  DateTime _now() => (widget.clock ?? DateTime.now)();

  void _armAgeTick() {
    if (!mounted) return;
    _ageTimer?.cancel();
    _ageTimer = Timer.periodic(const Duration(minutes: 1), (_) {
      if (!mounted || _cache == null) return;
      setState(() {});
    });
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppTheme.bg,
      appBar: AppBar(title: const Text('ابحث عن مقاول')),
      body: SafeArea(
        child: Column(
          children: [
            _searchField(context),
            _filterBar(context),
            Expanded(
              child: FutureBuilder<List<WorkerProfile>>(
                future: _future,
                builder: (context, snap) {
                  final waiting = snap.connectionState != ConnectionState.done;
                  final failed = snap.hasError && !waiting;
                  final fallback =
                      _cache != null && _cache!.asked == _question
                          ? _cache!.rows
                          : null;
                  final shown = fallback != null && (waiting || failed)
                      ? fallback
                      : (waiting || failed
                          ? null
                          : (snap.data ?? const <WorkerProfile>[]));

                  if (shown == null) {
                    if (waiting) {
                      return const Shimmer(child: LoadingList(count: 5));
                    }
                    // Only genuine network / 5xx failure reaches this error state.
                    return RefreshIndicator(
                      onRefresh: _refresh,
                      color: AppTheme.navy,
                      backgroundColor: AppTheme.surface,
                      child: ListView(
                        physics: const AlwaysScrollableScrollPhysics(),
                        padding: AppTheme.pagePad,
                        children: [
                          EmptyView(
                            icon: Icons.wifi_off_rounded,
                            title: 'تعذّر جلب المقاولين',
                            message:
                                'تحقّق من اتصالك بالإنترنت ثم أعد المحاولة',
                            actionLabel: 'إعادة المحاولة',
                            onAction: _refresh,
                          ),
                        ],
                      ),
                    );
                  }

                  // HTTP 200 succeeded — apply Arabic-aware narrowing locally too.
                  final workers = narrowWorkers(shown, _query);
                  if (workers.isEmpty) {
                    final hasFilter = _category != null ||
                        _wilaya != null ||
                        _daira != null ||
                        _query.isNotEmpty;
                    final emptyPhone =
                        _query.isEmpty ? null : emptyPhoneSearchAr(_query);
                    return RefreshIndicator(
                      onRefresh: _refresh,
                      color: AppTheme.navy,
                      backgroundColor: AppTheme.surface,
                      child: ListView(
                        physics: const AlwaysScrollableScrollPhysics(),
                        padding: AppTheme.pagePad,
                        children: [
                          EmptyView(
                            icon: hasFilter
                                ? Icons.search_off_rounded
                                : Icons.inbox_rounded,
                            title: hasFilter
                                ? 'لا يوجد مقاولون مطابقون لبحثك حالياً'
                                : 'لا يوجد مقاول حالياً',
                            message: emptyPhone ??
                                (hasFilter
                                    ? 'جرّب توسيع الدائرة أو تغيير الولاية أو مسح الفلاتر.'
                                    : 'لم يسجّل أي مقاول في الدليل بعد.\nحدّث الصفحة أو عد لاحقاً.'),
                            actionLabel: hasFilter ? 'مسح الفلاتر' : 'تحديث',
                            actionIcon: hasFilter
                                ? Icons.close_rounded
                                : Icons.refresh_rounded,
                            onAction: hasFilter ? _clearFilters : _refresh,
                          ),
                        ],
                      ),
                    );
                  }

                  final stale = failed && _staleReason != null;
                  return RefreshIndicator(
                    onRefresh: _refresh,
                    color: AppTheme.navy,
                    backgroundColor: AppTheme.surface,
                    child: ListView.separated(
                      padding: AppTheme.pagePad,
                      physics: const AlwaysScrollableScrollPhysics(),
                      itemCount: workers.length + (stale ? 1 : 0),
                      separatorBuilder: (_, __) => const SizedBox(height: 12),
                      itemBuilder: (context, i) {
                        if (stale && i == 0) {
                          return _StaleDirectoryBanner(
                            line: staleDirectoryLineWithAgeAr(
                              _staleReason!,
                              _cache!.readAt,
                              now: _now(),
                            ),
                          );
                        }
                        final w = workers[stale ? i - 1 : i];
                        return WorkerCard(
                          worker: w,
                          variant: WorkerCardVariant.row,
                          onTap: () => Navigator.of(context).push(
                            MaterialPageRoute(
                              builder: (_) =>
                                  WorkerProfileScreen(workerId: w.id),
                            ),
                          ),
                        );
                      },
                    ),
                  );
                },
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _searchField(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(
          AppTheme.gutter, AppTheme.s8, AppTheme.gutter, AppTheme.s4),
      child: ValueListenableBuilder<TextEditingValue>(
        valueListenable: _search,
        builder: (context, value, _) {
          final empty = value.text.isEmpty;
          return TextField(
            controller: _search,
            textInputAction: TextInputAction.search,
            style: AppTheme.body,
            decoration: InputDecoration(
              hintText: 'ابحث عن حرفي أو تخصص...',
              hintStyle: AppTheme.bodySoft.copyWith(color: AppTheme.textMuted),
              prefixIcon:
                  const Icon(Icons.search_rounded, color: AppTheme.navy),
              suffixIcon: empty
                  ? null
                  : IconButton(
                      tooltip: 'مسح البحث',
                      icon: const Icon(Icons.close_rounded,
                          color: AppTheme.textSecondary),
                      onPressed: () {
                        _search.clear();
                        FocusScope.of(context).unfocus();
                        _query = '';
                        _reload();
                      },
                    ),
            ),
            onChanged: (v) {
              if (v.trim().isEmpty && _query.isNotEmpty) {
                _query = '';
                _reload();
              }
            },
            onSubmitted: _submitSearch,
          );
        },
      ),
    );
  }

  Widget _filterBar(BuildContext context) {
    return TradeFilterBar(
      wilaya: _wilaya,
      daira: _daira,
      category: _category,
      onWilayaTap: () => _pickWilaya(context),
      onDairaTap: _wilaya == null ? null : () => _pickDaira(context),
      onCategoryTap: (slug) => setState(() {
        _category = _category == slug ? null : slug;
        _reload();
      }),
      onClear: _clearFilters,
    );
  }

  /// Searchable 69-Wilaya Bottom Sheet with GPS auto-detect & "كل الولايات" reset.
  Future<void> _pickWilaya(BuildContext context) async {
    final place = AppScope.maybeOf(context)?.place;
    final picked = await showModalBottomSheet<_WilayaPickResult>(
      context: context,
      isScrollControlled: true,
      backgroundColor: AppTheme.surface,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (_) => _WilayaPickerSheet(
        selectedWilaya: _wilaya,
        onAutoDetect: place == null
            ? null
            : () async {
                final ok = await place.askAndDetect(force: true);
                if (!ok || place.wilayaId == null) return null;
                return _WilayaPickResult(
                  wilayaId: place.wilayaId,
                  daira: null,
                );
              },
      ),
    );
    if (!mounted || picked == null) return;
    setState(() {
      _wilaya = picked.wilayaId;
      _daira = picked.daira;
    });
    _reload();
  }

  /// 2-level optional Daïra (`الدائرة`) bottom sheet for the active Wilaya.
  Future<void> _pickDaira(BuildContext context) async {
    final wid = _wilaya;
    if (wid == null) return;
    await DairaIndex.instance.ensureLoaded();
    if (!context.mounted) return;
    final list = DairaIndex.instance.inWilaya(wid);
    final picked = await showModalBottomSheet<_DairaPickResult>(
      context: context,
      isScrollControlled: true,
      backgroundColor: AppTheme.surface,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (_) => _DairaPickerSheet(
        wilayaName: Taxonomy.wilayaName(wid),
        dairas: list,
        selectedDaira: _daira,
      ),
    );
    if (!mounted || picked == null) return;
    setState(() => _daira = picked.daira);
    _reload();
  }
}

class _WilayaPickResult {
  final String? wilayaId;
  final String? daira;
  const _WilayaPickResult({this.wilayaId, this.daira});
}

class _DairaPickResult {
  final String? daira;
  const _DairaPickResult({this.daira});
}

class _WilayaPickerSheet extends StatefulWidget {
  final String? selectedWilaya;
  final Future<_WilayaPickResult?> Function()? onAutoDetect;

  const _WilayaPickerSheet({
    required this.selectedWilaya,
    this.onAutoDetect,
  });

  @override
  State<_WilayaPickerSheet> createState() => _WilayaPickerSheetState();
}

class _WilayaPickerSheetState extends State<_WilayaPickerSheet> {
  String _query = '';
  bool _locating = false;

  @override
  Widget build(BuildContext context) {
    final filtered = Taxonomy.searchWilayas(_query);
    return DraggableScrollableSheet(
      expand: false,
      initialChildSize: 0.78,
      minChildSize: 0.5,
      maxChildSize: 0.92,
      builder: (context, scroll) => Column(
        children: [
          const SizedBox(height: 10),
          Container(
            width: 40,
            height: 4,
            decoration: BoxDecoration(
              color: AppTheme.line,
              borderRadius: BorderRadius.circular(AppTheme.rPill),
            ),
          ),
          Padding(
            padding: const EdgeInsets.fromLTRB(20, 14, 20, 10),
            child: Row(
              children: [
                Text('اختر الولاية', style: AppTheme.h2),
                const Spacer(),
                Text(
                  '${Taxonomy.wilayas.length} ولاية',
                  style: AppTheme.caption,
                ),
              ],
            ),
          ),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 18),
            child: TextField(
              key: const Key('wilaya-search-input'),
              onChanged: (v) => setState(() => _query = v),
              decoration: InputDecoration(
                hintText: 'ابحث عن ولاية (مثال: بوسعادة أو 68)...',
                prefixIcon:
                    const Icon(Icons.search_rounded, color: AppTheme.navy),
                filled: true,
                fillColor: AppTheme.surfaceAlt,
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(AppTheme.rMd),
                  borderSide: const BorderSide(color: AppTheme.line),
                ),
              ),
            ),
          ),
          const SizedBox(height: 8),
          Expanded(
            child: ListView(
              controller: scroll,
              padding: const EdgeInsets.symmetric(horizontal: 12),
              children: [
                if (widget.onAutoDetect != null)
                  ListTile(
                    key: const Key('wilaya-auto-locate'),
                    leading: _locating
                        ? const SizedBox(
                            width: 20,
                            height: 20,
                            child: CircularProgressIndicator(strokeWidth: 2),
                          )
                        : const Icon(Icons.my_location_rounded,
                            color: AppTheme.accent),
                    title: Text(
                      'استخدام موقعي الحالي',
                      style: AppTheme.label.copyWith(color: AppTheme.navy),
                    ),
                    subtitle: Text(
                      'تحديد الولاية تلقائياً عبر GPS',
                      style: AppTheme.caption,
                    ),
                    onTap: _locating
                        ? null
                        : () async {
                            setState(() => _locating = true);
                            final res = await widget.onAutoDetect!();
                            if (!context.mounted) return;
                            setState(() => _locating = false);
                            Navigator.pop(
                              context,
                              res ?? const _WilayaPickResult(wilayaId: null),
                            );
                          },
                  ),
                ListTile(
                  key: const Key('wilaya-all-reset'),
                  leading: const Icon(Icons.public_rounded,
                      color: AppTheme.navy),
                  title: Text(
                    'كل الولايات',
                    style: AppTheme.label.copyWith(
                      color: widget.selectedWilaya == null
                          ? AppTheme.accent
                          : AppTheme.navy,
                    ),
                  ),
                  trailing: widget.selectedWilaya == null
                      ? const Icon(Icons.check_rounded, color: AppTheme.accent)
                      : null,
                  onTap: () => Navigator.pop(
                      context, const _WilayaPickResult(wilayaId: null)),
                ),
                const Divider(color: AppTheme.line),
                for (final w in filtered)
                  ListTile(
                    leading: Container(
                      width: 34,
                      height: 34,
                      alignment: Alignment.center,
                      decoration: BoxDecoration(
                        color: widget.selectedWilaya == w.id
                            ? AppTheme.navy
                            : AppTheme.surfaceAlt,
                        borderRadius: BorderRadius.circular(AppTheme.rXs),
                      ),
                      child: Text(
                        w.id,
                        style: AppTheme.caption.copyWith(
                          color: widget.selectedWilaya == w.id
                              ? AppTheme.onNavy
                              : AppTheme.textSecondary,
                          fontWeight: AppTheme.wStrong,
                        ),
                      ),
                    ),
                    title: Text(w.name, style: AppTheme.label),
                    trailing: widget.selectedWilaya == w.id
                        ? const Icon(Icons.check_rounded,
                            color: AppTheme.accent)
                        : null,
                    onTap: () => Navigator.pop(
                        context, _WilayaPickResult(wilayaId: w.id)),
                  ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _DairaPickerSheet extends StatefulWidget {
  final String wilayaName;
  final List<Daira> dairas;
  final String? selectedDaira;

  const _DairaPickerSheet({
    required this.wilayaName,
    required this.dairas,
    required this.selectedDaira,
  });

  @override
  State<_DairaPickerSheet> createState() => _DairaPickerSheetState();
}

class _DairaPickerSheetState extends State<_DairaPickerSheet> {
  String _query = '';

  @override
  Widget build(BuildContext context) {
    final filtered = _query.trim().isEmpty
        ? widget.dairas
        : widget.dairas
            .where((d) => ArabicSearch.matches(_query, [d.ar, d.fr]))
            .toList();

    return DraggableScrollableSheet(
      expand: false,
      initialChildSize: 0.65,
      minChildSize: 0.45,
      maxChildSize: 0.85,
      builder: (context, scroll) => Column(
        children: [
          const SizedBox(height: 10),
          Container(
            width: 40,
            height: 4,
            decoration: BoxDecoration(
              color: AppTheme.line,
              borderRadius: BorderRadius.circular(AppTheme.rPill),
            ),
          ),
          Padding(
            padding: const EdgeInsets.fromLTRB(20, 14, 20, 10),
            child: Row(
              children: [
                Text('دوائر ولاية ${widget.wilayaName}', style: AppTheme.h2),
                const Spacer(),
                Text('${widget.dairas.length} دائرة', style: AppTheme.caption),
              ],
            ),
          ),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 18),
            child: TextField(
              key: const Key('daira-search-input'),
              onChanged: (v) => setState(() => _query = v),
              decoration: InputDecoration(
                hintText: 'ابحث عن دائرة...',
                prefixIcon:
                    const Icon(Icons.search_rounded, color: AppTheme.navy),
                filled: true,
                fillColor: AppTheme.surfaceAlt,
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(AppTheme.rMd),
                  borderSide: const BorderSide(color: AppTheme.line),
                ),
              ),
            ),
          ),
          const SizedBox(height: 8),
          Expanded(
            child: ListView(
              controller: scroll,
              padding: const EdgeInsets.symmetric(horizontal: 12),
              children: [
                ListTile(
                  key: const Key('daira-all-reset'),
                  leading: const Icon(Icons.layers_clear_outlined,
                      color: AppTheme.navy),
                  title: Text(
                    'كل الدوائر',
                    style: AppTheme.label.copyWith(
                      color: widget.selectedDaira == null
                          ? AppTheme.accent
                          : AppTheme.navy,
                    ),
                  ),
                  trailing: widget.selectedDaira == null
                      ? const Icon(Icons.check_rounded, color: AppTheme.accent)
                      : null,
                  onTap: () => Navigator.pop(
                      context, const _DairaPickResult(daira: null)),
                ),
                const Divider(color: AppTheme.line),
                for (final d in filtered)
                  ListTile(
                    leading: const Icon(Icons.location_city_outlined,
                        color: AppTheme.textSecondary),
                    title: Text('دائرة ${d.ar}', style: AppTheme.label),
                    trailing: widget.selectedDaira == d.ar
                        ? const Icon(Icons.check_rounded,
                            color: AppTheme.accent)
                        : null,
                    onTap: () =>
                        Navigator.pop(context, _DairaPickResult(daira: d.ar)),
                  ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class DirectoryQuestion {
  const DirectoryQuestion({
    this.category,
    this.wilaya,
    this.daira,
    this.query = '',
  });

  final String? category;
  final String? wilaya;
  final String? daira;
  final String query;

  @override
  bool operator ==(Object other) =>
      other is DirectoryQuestion &&
      other.category == category &&
      other.wilaya == wilaya &&
      other.daira == daira &&
      other.query == query;

  @override
  int get hashCode => Object.hash(category, wilaya, daira, query);
}

class DirectoryRead {
  const DirectoryRead({
    required this.rows,
    required this.asked,
    required this.readAt,
  });

  final List<WorkerProfile> rows;
  final DirectoryQuestion asked;
  final DateTime readAt;
}

class _StaleDirectoryBanner extends StatelessWidget {
  const _StaleDirectoryBanner({required this.line});

  final String line;

  @override
  Widget build(BuildContext context) {
    return AppCard(
      key: const Key('stale-directory'),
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
              key: const Key('stale-directory-line'),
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
