import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../../core/constants/app_colors.dart';
import '../../../core/utils/app_feedback.dart';
import '../../../models/category_model.dart';
import '../../../providers/ledger_provider.dart';
import '../../../widgets/category_icon_widget.dart';

class CreateCategoryScreen extends StatefulWidget {
  final String initialType;
  final String? parentCategoryId;

  const CreateCategoryScreen({
    super.key,
    this.initialType = 'expense',
    this.parentCategoryId,
  });

  @override
  State<CreateCategoryScreen> createState() => _CreateCategoryScreenState();
}

class _CreateCategoryScreenState extends State<CreateCategoryScreen> {
  final _nameCtrl = TextEditingController();
  late String _type;
  String? _parentId;
  String _iconName = 'category';
  String _colorHex = '#10B981';
  bool _saving = false;

  static const _iconChoices = [
    'category',
    'restaurant',
    'shopping_bag',
    'directions_car',
    'home',
    'bolt',
    'medical_services',
    'movie',
    'flight',
    'school',
    'spa',
    'family_restroom',
    'account_balance',
    'card_giftcard',
    'payments',
    'laptop_mac',
    'storefront',
    'trending_up',
    'autorenew',
    'pets',
  ];

  @override
  void initState() {
    super.initState();
    _type = widget.initialType;
    _parentId = widget.parentCategoryId;
    if (_parentId != null) {
      final parent = context.read<LedgerProvider>().maybeCategoryById(_parentId);
      if (parent != null) {
        _colorHex = parent.colorHex;
        _iconName = parent.iconName;
      }
    }
  }

  @override
  void dispose() {
    _nameCtrl.dispose();
    super.dispose();
  }

  Future<void> _save() async {
    if (_nameCtrl.text.trim().isEmpty) {
      AppFeedback.showError(context, 'Enter a category name');
      return;
    }
    setState(() => _saving = true);
    await context.read<LedgerProvider>().saveCategory(
          CategoryModel(
            id: '',
            name: _nameCtrl.text.trim(),
            type: _type,
            iconName: _iconName,
            colorHex: _colorHex,
            parentId: _parentId,
            sortOrder: 99,
            isDefault: false,
          ),
        );
    if (mounted) {
      Navigator.pop(context);
      AppFeedback.showSuccess(
        context,
        _parentId != null ? 'Subcategory created' : 'Category created',
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final provider = context.watch<LedgerProvider>();
    final theme = Theme.of(context);
    final topCats = provider.topCategories(type: _type);

    return Scaffold(
      appBar: AppBar(
        title: Text(
          _parentId != null ? 'New Subcategory' : 'New Category',
        ),
      ),
      body: ListView(
        padding: const EdgeInsets.all(20),
        children: [
          Center(
            child: CategoryIconWidget(
              iconName: _iconName,
              colorHex: _colorHex,
              containerSize: 68,
              size: 32,
            ),
          ),
          const SizedBox(height: 20),
          TextField(
            controller: _nameCtrl,
            decoration: InputDecoration(
              labelText:
                  _parentId != null ? 'Subcategory Name' : 'Category Name',
              hintText: 'e.g. Organic Groceries, EV Charging',
            ),
          ),
          const SizedBox(height: 16),
          if (widget.parentCategoryId == null) ...[
            SegmentedButton<String>(
              segments: const [
                ButtonSegment(value: 'expense', label: Text('Expense')),
                ButtonSegment(value: 'income', label: Text('Income')),
              ],
              selected: {_type},
              onSelectionChanged: (s) => setState(() {
                _type = s.first;
                _parentId = null;
              }),
            ),
            const SizedBox(height: 16),
            DropdownButtonFormField<String?>(
              initialValue: _parentId,
              decoration: const InputDecoration(
                labelText: 'Parent Category (Optional for Subcategory)',
              ),
              items: [
                const DropdownMenuItem<String?>(
                  value: null,
                  child: Text('None (Top-Level Category)'),
                ),
                ...topCats.map(
                  (c) => DropdownMenuItem<String?>(
                    value: c.id,
                    child: Text(c.name),
                  ),
                ),
              ],
              onChanged: (v) => setState(() => _parentId = v),
            ),
          ],
          const SizedBox(height: 20),
          Text(
            'Color',
            style: theme.textTheme.labelLarge?.copyWith(
              fontWeight: FontWeight.w700,
            ),
          ),
          const SizedBox(height: 10),
          Wrap(
            spacing: 10,
            runSpacing: 10,
            children: AppColors.categoryHexPalette.map((hex) {
              final color = AppColors.fromHex(hex);
              final selected = hex == _colorHex;
              return GestureDetector(
                onTap: () => setState(() => _colorHex = hex),
                child: Container(
                  width: 36,
                  height: 36,
                  decoration: BoxDecoration(
                    color: color,
                    shape: BoxShape.circle,
                    border: selected
                        ? Border.all(color: Colors.white, width: 3)
                        : null,
                  ),
                  child: selected
                      ? const Icon(Icons.check, color: Colors.white, size: 18)
                      : null,
                ),
              );
            }).toList(),
          ),
          const SizedBox(height: 20),
          Text(
            'Icon',
            style: theme.textTheme.labelLarge?.copyWith(
              fontWeight: FontWeight.w700,
            ),
          ),
          const SizedBox(height: 10),
          Wrap(
            spacing: 10,
            runSpacing: 10,
            children: _iconChoices.map((iconKey) {
              final selected = iconKey == _iconName;
              return GestureDetector(
                onTap: () => setState(() => _iconName = iconKey),
                child: Container(
                  width: 46,
                  height: 46,
                  decoration: BoxDecoration(
                    color: selected
                        ? AppColors.fromHex(_colorHex).withValues(alpha: 0.2)
                        : theme.colorScheme.surface,
                    borderRadius: BorderRadius.circular(12),
                    border: Border.all(
                      color: selected
                          ? AppColors.fromHex(_colorHex)
                          : theme.colorScheme.outline,
                    ),
                  ),
                  child: Icon(
                    CategoryIconWidget.resolve(iconKey),
                    color: selected
                        ? AppColors.fromHex(_colorHex)
                        : theme.iconTheme.color,
                  ),
                ),
              );
            }).toList(),
          ),
          const SizedBox(height: 28),
          SizedBox(
            width: double.infinity,
            height: 52,
            child: ElevatedButton(
              onPressed: _saving ? null : _save,
              child: const Text('Save Category'),
            ),
          ),
        ],
      ),
    );
  }
}
