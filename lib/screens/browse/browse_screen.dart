import 'package:flutter/material.dart';

import '../../models/models.dart';
import '../../services/auth_service.dart';
import '../../services/report_service.dart';
import '../../theme/app_theme.dart';
import '../../widgets/common.dart';
import '../reports/report_detail_screen.dart';

enum _Sort { newest, oldest, az }

/// Searchable, filterable board of all public lost & found reports.
class BrowseScreen extends StatefulWidget {
  final String? initialCategory;
  final ReportType? initialType;
  final bool autofocus;

  const BrowseScreen({
    super.key,
    this.initialCategory,
    this.initialType,
    this.autofocus = false,
  });

  @override
  State<BrowseScreen> createState() => _BrowseScreenState();
}

class _BrowseScreenState extends State<BrowseScreen> {
  final _search = TextEditingController();
  final _board = ReportService.instance.publicBoard();
  List<Report> _all = const [];
  bool _loading = true;
  late String? _category = widget.initialCategory;
  late ReportType? _type = widget.initialType;
  _Sort _sort = _Sort.newest;
  bool _grid = true;

  @override
  void dispose() {
    _search.dispose();
    super.dispose();
  }

  List<Report> get _results {
    final q = _search.text.trim().toLowerCase();
    final list = _all.where((r) {
      if (_type != null && r.type != _type) return false;
      if (_category != null && r.category != _category) return false;
      if (q.isEmpty) return true;
      return r.title.toLowerCase().contains(q) ||
          r.description.toLowerCase().contains(q) ||
          r.locationLabel.toLowerCase().contains(q) ||
          // Found items' AI details are private, so search can't reveal them.
          (r.type == ReportType.lost &&
              (r.aiExtractedData.brand.toLowerCase().contains(q) ||
                  r.aiExtractedData.color.toLowerCase().contains(q)));
    }).toList();
    switch (_sort) {
      case _Sort.newest:
        list.sort((a, b) => b.timestamp.compareTo(a.timestamp));
      case _Sort.oldest:
        list.sort((a, b) => a.timestamp.compareTo(b.timestamp));
      case _Sort.az:
        list.sort((a, b) => a.title.compareTo(b.title));
    }
    return list;
  }

  @override
  Widget build(BuildContext context) {
    return StreamBuilder<List<Report>>(
      stream: _board,
      builder: (context, snap) {
        _all = snap.data ?? const [];
        _loading = !snap.hasData && !snap.hasError;
        return _build(context);
      },
    );
  }

  Widget _build(BuildContext context) {
    final results = _results;
    return Scaffold(
      appBar: AppBar(
        title: const Text('Browse items'),
        actions: [
          IconButton(
            tooltip: _grid ? 'List view' : 'Grid view',
            icon: Icon(_grid ? Icons.view_agenda_rounded : Icons.grid_view_rounded),
            onPressed: () => setState(() => _grid = !_grid),
          ),
          PopupMenuButton<_Sort>(
            tooltip: 'Sort',
            icon: const Icon(Icons.swap_vert_rounded),
            initialValue: _sort,
            onSelected: (s) => setState(() => _sort = s),
            itemBuilder: (_) => const [
              PopupMenuItem(value: _Sort.newest, child: Text('Newest first')),
              PopupMenuItem(value: _Sort.oldest, child: Text('Oldest first')),
              PopupMenuItem(value: _Sort.az, child: Text('Name A–Z')),
            ],
          ),
        ],
      ),
      body: Column(
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(20, 4, 20, 12),
            child: TextField(
              controller: _search,
              autofocus: widget.autofocus,
              onChanged: (_) => setState(() {}),
              decoration: InputDecoration(
                hintText: 'Try “black backpack” or “library”',
                prefixIcon: const Icon(Icons.search_rounded, color: AppColors.primary),
                suffixIcon: _search.text.isEmpty
                    ? null
                    : IconButton(
                        icon: const Icon(Icons.close_rounded),
                        onPressed: () => setState(_search.clear),
                      ),
              ),
            ),
          ),
          // Lost / Found segmented control
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 20),
            child: Container(
              padding: const EdgeInsets.all(4),
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(16),
                border: Border.all(color: AppColors.border),
              ),
              child: Row(
                children: [
                  _seg('All', null, AppGradients.brand),
                  _seg('Found', ReportType.found, AppGradients.found),
                  _seg('Lost', ReportType.lost, AppGradients.lost),
                ],
              ),
            ),
          ),
          const SizedBox(height: 12),
          SizedBox(
            height: 40,
            child: ListView(
              scrollDirection: Axis.horizontal,
              padding: const EdgeInsets.symmetric(horizontal: 20),
              children: [
                _chip(null, 'All', Icons.apps_rounded, AppColors.primary),
                for (final c in categories) _chip(c.name, c.name, c.icon, c.color),
              ],
            ),
          ),
          Padding(
            padding: const EdgeInsets.fromLTRB(20, 12, 20, 4),
            child: Row(
              children: [
                Text('${results.length} item${results.length == 1 ? '' : 's'}',
                    style: const TextStyle(fontWeight: FontWeight.w800)),
                const Spacer(),
                if (_category != null || _type != null || _search.text.isNotEmpty)
                  TextButton.icon(
                    onPressed: () => setState(() {
                      _category = null;
                      _type = null;
                      _search.clear();
                    }),
                    icon: const Icon(Icons.filter_alt_off_rounded, size: 18),
                    label: const Text('Clear filters'),
                  ),
              ],
            ),
          ),
          Expanded(
            child: _loading
                ? const Center(child: CircularProgressIndicator())
                : results.isEmpty
                ? const EmptyState(
                    icon: Icons.search_off_rounded,
                    title: 'No items found',
                    message: 'Try another keyword or category. New reports appear here instantly.',
                    color: AppColors.accent,
                  )
                : _grid
                    ? GridView.builder(
                        padding: const EdgeInsets.fromLTRB(20, 8, 20, 24),
                        gridDelegate: const SliverGridDelegateWithMaxCrossAxisExtent(
                          maxCrossAxisExtent: 220,
                          mainAxisExtent: 236,
                          crossAxisSpacing: 14,
                          mainAxisSpacing: 14,
                        ),
                        itemCount: results.length,
                        itemBuilder: (_, i) =>
                            ReportTile(report: results[i], onTap: () => _open(results[i])),
                      )
                    : ListView.separated(
                        padding: const EdgeInsets.fromLTRB(20, 8, 20, 24),
                        itemCount: results.length,
                        separatorBuilder: (_, _) => const SizedBox(height: 12),
                        itemBuilder: (_, i) =>
                            ReportCard(report: results[i], onTap: () => _open(results[i])),
                      ),
          ),
        ],
      ),
    );
  }

  void _open(Report r) => Navigator.push(
      context,
      MaterialPageRoute(
          builder: (_) => ReportDetailScreen(
              report: r, isMine: r.userId == AuthService.instance.uid)));

  Widget _seg(String label, ReportType? t, LinearGradient g) {
    final sel = _type == t;
    return Expanded(
      child: GestureDetector(
        onTap: () => setState(() => _type = t),
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 220),
          padding: const EdgeInsets.symmetric(vertical: 10),
          decoration: BoxDecoration(
            gradient: sel ? g : null,
            borderRadius: BorderRadius.circular(12),
          ),
          alignment: Alignment.center,
          child: Text(label,
              style: TextStyle(
                  fontWeight: FontWeight.w800,
                  color: sel ? Colors.white : AppColors.textSecondary)),
        ),
      ),
    );
  }

  Widget _chip(String? value, String label, IconData icon, Color color) {
    final sel = _category == value;
    return Padding(
      padding: const EdgeInsets.only(right: 8),
      child: GestureDetector(
        onTap: () => setState(() => _category = value),
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 200),
          padding: const EdgeInsets.symmetric(horizontal: 14),
          decoration: BoxDecoration(
            gradient: sel ? AppGradients.of(color) : null,
            color: sel ? null : Colors.white,
            borderRadius: BorderRadius.circular(20),
            border: Border.all(color: sel ? Colors.transparent : AppColors.border),
          ),
          child: Row(
            children: [
              Icon(icon, size: 16, color: sel ? Colors.white : color),
              const SizedBox(width: 6),
              Text(label,
                  style: TextStyle(
                      fontWeight: FontWeight.w700,
                      color: sel ? Colors.white : AppColors.textPrimary)),
            ],
          ),
        ),
      ),
    );
  }
}
