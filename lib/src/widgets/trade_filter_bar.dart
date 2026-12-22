import 'package:flutter/material.dart';

import '../core/theme/app_theme.dart';
import '../core/theme/motion.dart';
import '../data/taxonomy.dart';
import 'a11y.dart';

/// RTL horizontal filter chip bar: Wilaya -> Optional Daïra -> Specialties -> Clear.
class TradeFilterBar extends StatefulWidget {
  final String? wilaya;
  final String? daira;
  final String? category;
  final VoidCallback onWilayaTap;
  final VoidCallback? onDairaTap;
  final ValueChanged<String> onCategoryTap;
  final VoidCallback onClear;

  const TradeFilterBar({
    super.key,
    required this.wilaya,
    this.daira,
    required this.category,
    required this.onWilayaTap,
    this.onDairaTap,
    required this.onCategoryTap,
    required this.onClear,
  });

  @override
  State<TradeFilterBar> createState() => _TradeFilterBarState();
}

class _TradeFilterBarState extends State<TradeFilterBar> {
  final ScrollController _scroll = ScrollController();

  final Map<String, GlobalKey> _chipKeys = {
    for (final c in Taxonomy.categories)
      c.slug: GlobalKey(debugLabel: 'trade-${c.slug}'),
  };

  @override
  void initState() {
    super.initState();
    _scheduleReveal();
  }

  @override
  void didUpdateWidget(TradeFilterBar old) {
    super.didUpdateWidget(old);
    if (old.category != widget.category) _scheduleReveal();
  }

  void _scheduleReveal() {
    WidgetsBinding.instance.addPostFrameCallback((_) => _revealActive());
  }

  @override
  void dispose() {
    _scroll.dispose();
    super.dispose();
  }

  void _revealActive() {
    final slug = widget.category;
    final ctx = slug == null ? null : _chipKeys[slug]?.currentContext;
    if (ctx == null || !ctx.mounted) return;
    Scrollable.ensureVisible(
      ctx,
      alignment: 0.15,
      duration: AppMotion.fast,
      curve: AppMotion.enter,
    );
  }

  @override
  Widget build(BuildContext context) {
    final hasFilter = widget.wilaya != null ||
        (widget.daira != null && widget.daira!.isNotEmpty) ||
        widget.category != null;
    final showDaira = widget.wilaya != null && widget.onDairaTap != null;

    return SizedBox(
      height: AppTheme.tapMin + AppTheme.s4 * 2,
      child: SingleChildScrollView(
        key: const Key('trade-filter-scroll'),
        controller: _scroll,
        scrollDirection: Axis.horizontal,
        padding: const EdgeInsets.fromLTRB(
            AppTheme.gutter, AppTheme.s4, AppTheme.gutter, AppTheme.s4),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            _FilterPill(
              key: const Key('filter-wilaya-pill'),
              icon: Icons.location_on_rounded,
              label: widget.wilaya == null
                  ? 'كل الولايات'
                  : Taxonomy.wilayaName(widget.wilaya!),
              selected: widget.wilaya != null,
              tint: AppTheme.accent,
              wash: AppTheme.surfaceAlt,
              onTap: widget.onWilayaTap,
            ),
            if (showDaira) ...[
              const SizedBox(width: 8),
              _FilterPill(
                key: const Key('filter-daira-pill'),
                icon: Icons.account_balance_outlined,
                label: (widget.daira == null || widget.daira!.isEmpty)
                    ? 'كل الدوائر'
                    : 'دائرة ${widget.daira!}',
                selected: widget.daira != null && widget.daira!.isNotEmpty,
                tint: AppTheme.accent,
                wash: AppTheme.surfaceAlt,
                onTap: widget.onDairaTap!,
              ),
            ],
            if (hasFilter) ...[
              const SizedBox(width: 8),
              _FilterPill(
                key: const Key('filter-clear-pill'),
                icon: Icons.close_rounded,
                label: 'مسح الفلاتر',
                selected: false,
                tint: AppTheme.danger,
                wash: AppTheme.dangerWash,
                onTap: widget.onClear,
              ),
            ],
            for (final c in Taxonomy.categories) ...[
              const SizedBox(width: 8),
              Builder(
                key: ValueKey('trade-${c.slug}'),
                builder: (context) => _FilterPill(
                  key: _chipKeys[c.slug],
                  icon: c.icon,
                  label: c.name,
                  selected: widget.category == c.slug,
                  tint: c.tint,
                  wash: AppTheme.surfaceAlt,
                  onTap: () => widget.onCategoryTap(c.slug),
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }
}

class _FilterPill extends StatelessWidget {
  final IconData icon;
  final String label;
  final bool selected;
  final Color tint;
  final Color wash;
  final VoidCallback onTap;

  const _FilterPill({
    super.key,
    required this.icon,
    required this.label,
    required this.selected,
    required this.tint,
    required this.wash,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return Material(
      color: Colors.transparent,
      child: A11y.button(
        selected: selected,
        child: InkWell(
          borderRadius: BorderRadius.circular(AppTheme.rPill),
          onTap: onTap,
          child: AnimatedContainer(
            duration: AppMotion.fast,
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
            decoration: BoxDecoration(
              color: selected ? AppTheme.navy : wash,
              borderRadius: BorderRadius.circular(AppTheme.rPill),
              border: Border.all(
                  color: selected ? AppTheme.navy : AppTheme.line,
                  width: AppTheme.hairline),
            ),
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 240),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Icon(icon,
                      size: 16, color: selected ? AppTheme.accentLight : tint),
                  const SizedBox(width: 7),
                  Flexible(
                    child: Text(
                      label,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: AppTheme.label.copyWith(
                        fontSize: AppTheme.fsMeta,
                        color:
                            selected ? AppTheme.onNavy : AppTheme.textPrimary,
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}
