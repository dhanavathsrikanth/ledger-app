import 'package:flutter/material.dart';
import 'package:flutter_animate/flutter_animate.dart';
import 'package:provider/provider.dart';
import '../../../core/constants/app_colors.dart';
import '../../../core/utils/app_feedback.dart';
import '../../../models/category_model.dart';
import '../../../providers/ledger_provider.dart';
import '../../../widgets/category_icon_widget.dart';
import 'create_category_screen.dart';

class CategoryManagementScreen extends StatefulWidget {
  const CategoryManagementScreen({super.key});

  @override
  State<CategoryManagementScreen> createState() =>
      _CategoryManagementScreenState();
}

class _CategoryManagementScreenState extends State<CategoryManagementScreen> {
  final TextEditingController _searchCtrl = TextEditingController();
  String _type = 'expense';

  @override
  void dispose() {
    _searchCtrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final provider = context.watch<LedgerProvider>();
    final theme = Theme.of(context);
    final q = _searchCtrl.text.trim().toLowerCase();

    final expenseTop = provider.topCategories(type: 'expense');
    final incomeTop = provider.topCategories(type: 'income');
    final allTopForType = _type == 'expense' ? expenseTop : incomeTop;

    final filteredTop = allTopForType.where((cat) {
      if (q.isEmpty) return true;
      if (cat.name.toLowerCase().contains(q)) return true;
      final subs = provider.subcategoriesFor(cat.id);
      return subs.any((s) => s.name.toLowerCase().contains(q));
    }).toList();

    final totalSubsForType = allTopForType.fold<int>(
      0,
      (sum, c) => sum + provider.subcategoriesFor(c.id).length,
    );

    return Scaffold(
      appBar: AppBar(
        title: const Text('Categories & Subcategories'),
        actions: [
          IconButton(
            icon: const Icon(Icons.refresh_rounded),
            tooltip: 'Sync from Supabase',
            onPressed: () async {
              await provider.loadCloudData();
              if (context.mounted) {
                AppFeedback.showInfo(context, 'Taxonomy refreshed');
              }
            },
          ),
        ],
      ),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: () => Navigator.push(
          context,
          MaterialPageRoute(
            builder: (_) => CreateCategoryScreen(initialType: _type),
          ),
        ),
        backgroundColor: AppColors.primary,
        foregroundColor: Colors.white,
        icon: const Icon(Icons.add_rounded),
        label: const Text('New Category'),
      ),
      body: Column(
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(18, 12, 18, 8),
            child: Column(
              children: [
                // Search Bar
                TextField(
                  controller: _searchCtrl,
                  onChanged: (_) => setState(() {}),
                  decoration: InputDecoration(
                    hintText: 'Search categories or subcategories...',
                    prefixIcon: const Icon(Icons.search_rounded, size: 20),
                    suffixIcon: _searchCtrl.text.isNotEmpty
                        ? IconButton(
                            icon: const Icon(Icons.close_rounded, size: 18),
                            onPressed: () {
                              _searchCtrl.clear();
                              setState(() {});
                            },
                          )
                        : null,
                  ),
                ),
                const SizedBox(height: 10),

                // Expense | Income Segmented Switcher with counts
                SizedBox(
                  width: double.infinity,
                  child: SegmentedButton<String>(
                    showSelectedIcon: false,
                    segments: [
                      ButtonSegment(
                        value: 'expense',
                        label: Text('Expense (${expenseTop.length})'),
                      ),
                      ButtonSegment(
                        value: 'income',
                        label: Text('Income (${incomeTop.length})'),
                      ),
                    ],
                    selected: {_type},
                    onSelectionChanged: (s) => setState(() => _type = s.first),
                  ),
                ),
                const SizedBox(height: 8),
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Text(
                      '${filteredTop.length} categories • $totalSubsForType subcategories',
                      style: theme.textTheme.bodySmall?.copyWith(
                        color: theme.textTheme.bodySmall?.color
                            ?.withValues(alpha: 0.68),
                      ),
                    ),
                    Text(
                      'Synced with Supabase',
                      style: theme.textTheme.labelSmall?.copyWith(
                        color: AppColors.primary,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
          Expanded(
            child: filteredTop.isEmpty
                ? Center(
                    child: Padding(
                      padding: const EdgeInsets.all(24),
                      child: Column(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Icon(
                            Icons.category_outlined,
                            size: 42,
                            color: theme.colorScheme.primary
                                .withValues(alpha: 0.6),
                          ),
                          const SizedBox(height: 10),
                          Text(
                            'No matching categories',
                            style: theme.textTheme.titleSmall?.copyWith(
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                          const SizedBox(height: 12),
                          FilledButton.tonalIcon(
                            onPressed: () => Navigator.push(
                              context,
                              MaterialPageRoute(
                                builder: (_) =>
                                    CreateCategoryScreen(initialType: _type),
                              ),
                            ),
                            icon: const Icon(Icons.add_rounded, size: 18),
                            label: const Text('Create New Category'),
                          ),
                        ],
                      ),
                    ),
                  )
                : ListView.builder(
                    padding: const EdgeInsets.fromLTRB(18, 4, 18, 108),
                    itemCount: filteredTop.length,
                    itemBuilder: (context, idx) {
                      final cat = filteredTop[idx];
                      final allSubs = provider.subcategoriesFor(cat.id);
                      final visibleSubs = q.isEmpty
                          ? allSubs
                          : allSubs
                              .where((s) => s.name.toLowerCase().contains(q))
                              .toList();
                      final subsToShow =
                          visibleSubs.isNotEmpty ? visibleSubs : allSubs;
                      final catColor = AppColors.fromHex(cat.colorHex);

                      return Card(
                        margin: const EdgeInsets.only(bottom: 10),
                        child: ExpansionTile(
                          key: ValueKey('${cat.id}_${q.isNotEmpty}'),
                          initiallyExpanded: q.isNotEmpty && visibleSubs.isNotEmpty,
                          shape: const Border(),
                          collapsedShape: const Border(),
                          leading: CategoryIconWidget(
                            iconName: cat.iconName,
                            colorHex: cat.colorHex,
                            containerSize: 42,
                            size: 20,
                          ),
                          title: Row(
                            children: [
                              Expanded(
                                child: Text(
                                  cat.name,
                                  style: theme.textTheme.titleSmall?.copyWith(
                                    fontWeight: FontWeight.w700,
                                  ),
                                ),
                              ),
                              if (!cat.isDefault)
                                Container(
                                  padding: const EdgeInsets.symmetric(
                                    horizontal: 6,
                                    vertical: 2,
                                  ),
                                  decoration: BoxDecoration(
                                    color: AppColors.primary
                                        .withValues(alpha: 0.14),
                                    borderRadius: BorderRadius.circular(6),
                                  ),
                                  child: const Text(
                                    'Custom',
                                    style: TextStyle(
                                      color: AppColors.primary,
                                      fontSize: 10,
                                      fontWeight: FontWeight.w700,
                                    ),
                                  ),
                                ),
                            ],
                          ),
                          subtitle: Text(
                            '${allSubs.length} subcategories',
                            style: theme.textTheme.bodySmall?.copyWith(
                              color: theme.textTheme.bodySmall?.color
                                  ?.withValues(alpha: 0.68),
                            ),
                          ),
                          trailing: Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              if (!cat.isDefault)
                                IconButton(
                                  icon: const Icon(
                                    Icons.delete_outline_rounded,
                                    color: AppColors.danger,
                                    size: 20,
                                  ),
                                  onPressed: () {
                                    provider.deleteCategory(cat.id);
                                    AppFeedback.showInfo(
                                      context,
                                      'Removed ${cat.name}',
                                    );
                                  },
                                ),
                              const Icon(Icons.expand_more_rounded),
                            ],
                          ),
                          children: [
                            Divider(
                              height: 1,
                              color: theme.colorScheme.outline
                                  .withValues(alpha: 0.6),
                            ),
                            ...subsToShow.map(
                              (CategoryModel sub) => ListTile(
                                dense: true,
                                contentPadding: const EdgeInsets.only(
                                    left: 24, right: 14),
                                leading: CategoryIconWidget(
                                  iconName: sub.iconName,
                                  colorHex: sub.colorHex,
                                  containerSize: 30,
                                  size: 15,
                                ),
                                title: Text(
                                  sub.name,
                                  style: const TextStyle(
                                      fontWeight: FontWeight.w500),
                                ),
                                trailing: !sub.isDefault
                                    ? IconButton(
                                        icon: const Icon(
                                          Icons.delete_outline_rounded,
                                          color: AppColors.danger,
                                          size: 18,
                                        ),
                                        onPressed: () =>
                                            provider.deleteCategory(sub.id),
                                      )
                                    : null,
                              ),
                            ),
                            Padding(
                              padding:
                                  const EdgeInsets.fromLTRB(16, 4, 16, 12),
                              child: SizedBox(
                                width: double.infinity,
                                child: OutlinedButton.icon(
                                  style: OutlinedButton.styleFrom(
                                    foregroundColor: catColor,
                                    side: BorderSide(
                                      color: catColor.withValues(alpha: 0.45),
                                    ),
                                    shape: RoundedRectangleBorder(
                                      borderRadius: BorderRadius.circular(10),
                                    ),
                                  ),
                                  icon: const Icon(Icons.add_rounded, size: 18),
                                  label: Text('Add Subcategory to ${cat.name}'),
                                  onPressed: () => Navigator.push(
                                    context,
                                    MaterialPageRoute(
                                      builder: (_) => CreateCategoryScreen(
                                        initialType: _type,
                                        parentCategoryId: cat.id,
                                      ),
                                    ),
                                  ),
                                ),
                              ),
                            ),
                          ],
                        ),
                      ).animate().fadeIn(
                            delay: (idx < 10 ? 20 * idx : 0).ms,
                            duration: 200.ms,
                          );
                    },
                  ),
          ),
        ],
      ),
    );
  }
}
