import 'package:flutter/material.dart';
import '../models/recipe.dart';
import '../utils/recipe_category.dart';

class RecipeDetailPage extends StatefulWidget {
  const RecipeDetailPage({
    super.key,
    required this.recipe,
    this.onFavoriteToggle,
  });

  final Recipe recipe;
  final VoidCallback? onFavoriteToggle;

  @override
  State<RecipeDetailPage> createState() => _RecipeDetailPageState();
}

class _RecipeDetailPageState extends State<RecipeDetailPage> {
  late bool _isFavorite;

  @override
  void initState() {
    super.initState();
    _isFavorite = widget.recipe.isFavorite;
  }

  void _handleFavoriteClick() {
    setState(() {
      _isFavorite = !_isFavorite;
    });
    if (widget.onFavoriteToggle != null) {
      widget.onFavoriteToggle!();
    }
  }

  @override
  Widget build(BuildContext context) {
    final category = RecipeCategory.detect(
      widget.recipe.name,
      widget.recipe.ingredients,
    );
    final theme = Theme.of(context);

    return Scaffold(
      body: CustomScrollView(
        slivers: <Widget>[
          _buildSliverAppBar(category, theme),
          SliverToBoxAdapter(
            child: Padding(
              padding: const EdgeInsets.all(20),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: <Widget>[
                  _buildTitle(theme),
                  const SizedBox(height: 20),
                  _buildIngredientsSection(theme),
                  const SizedBox(height: 24),
                  _buildInstructionsSection(theme),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildSliverAppBar(RecipeCategoryInfo category, ThemeData theme) {
    return SliverAppBar(
      expandedHeight: 260,
      pinned: true,
      stretch: true,
      backgroundColor: category.gradientColors.last,
      actions: [
        IconButton(
          icon: Icon(
            _isFavorite ? Icons.favorite : Icons.favorite_border,
            color: _isFavorite ? Colors.redAccent : Colors.white,
          ),
          onPressed: _handleFavoriteClick,
        ),
      ],
      flexibleSpace: FlexibleSpaceBar(
        background: Container(
          decoration: BoxDecoration(
            gradient: LinearGradient(
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
              colors: category.gradientColors,
            ),
          ),
          child: Center(
            child: Hero(
              tag: 'recipe_emoji_${widget.recipe.id}',
              child: Material(
                color: Colors.transparent,
                child: Text(
                  category.emoji,
                  style: const TextStyle(fontSize: 100),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildTitle(ThemeData theme) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: <Widget>[
        Text(
          widget.recipe.name,
          style: theme.textTheme.headlineMedium?.copyWith(
            fontWeight: FontWeight.bold,
            color: theme.colorScheme.onSurface,
          ),
        ),
        const SizedBox(height: 12),
        Row(
          children: [
            _buildMetaChip(
              Icons.timer,
              '${widget.recipe.prepTime + widget.recipe.cookTime} phút',
              theme,
            ),
            const SizedBox(width: 12),
            _buildMetaChip(
              Icons.people,
              '${widget.recipe.servings} người',
              theme,
            ),
            const SizedBox(width: 12),
            _buildMetaChip(Icons.speed, widget.recipe.difficulty, theme),
          ],
        ),
        if (widget.recipe.category.isNotEmpty) ...<Widget>[
          const SizedBox(height: 12),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
            decoration: BoxDecoration(
              color: theme.colorScheme.secondaryContainer,
              borderRadius: BorderRadius.circular(12),
            ),
            child: Text(
              widget.recipe.category,
              style: TextStyle(
                color: theme.colorScheme.onSecondaryContainer,
                fontWeight: FontWeight.w600,
                fontSize: 12,
              ),
            ),
          ),
        ],
      ],
    );
  }

  Widget _buildMetaChip(IconData icon, String label, ThemeData theme) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Icon(icon, size: 16, color: Colors.grey[600]),
        const SizedBox(width: 4),
        Text(
          label,
          style: TextStyle(
            color: Colors.grey[700],
            fontWeight: FontWeight.w500,
          ),
        ),
      ],
    );
  }

  Widget _buildIngredientsSection(ThemeData theme) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: <Widget>[
        Row(
          children: <Widget>[
            Icon(Icons.restaurant, size: 20, color: theme.colorScheme.primary),
            const SizedBox(width: 8),
            Text(
              'Nguyên liệu',
              style: theme.textTheme.titleMedium?.copyWith(
                fontWeight: FontWeight.w600,
                color: theme.colorScheme.primary,
              ),
            ),
          ],
        ),
        const SizedBox(height: 12),
        Wrap(
          spacing: 8,
          runSpacing: 8,
          children: widget.recipe.ingredients.map((String ingredient) {
            bool isMissing = widget.recipe.missingIngredients.contains(
              ingredient,
            );

            return Container(
              padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
              decoration: BoxDecoration(
                color: isMissing
                    ? Colors.orange[50]
                    : theme.colorScheme.primaryContainer.withValues(alpha: 0.4),
                borderRadius: BorderRadius.circular(20),
                border: Border.all(
                  color: isMissing
                      ? Colors.orange.withValues(alpha: 0.5)
                      : theme.colorScheme.primary.withValues(alpha: 0.2),
                ),
              ),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text(
                    ingredient,
                    style: TextStyle(
                      color: isMissing
                          ? Colors.orange[900]
                          : theme.colorScheme.onPrimaryContainer,
                      fontWeight: FontWeight.w500,
                    ),
                  ),
                  if (isMissing) ...[
                    const SizedBox(width: 4),
                    Icon(
                      Icons.shopping_cart_outlined,
                      size: 14,
                      color: Colors.orange[900],
                    ),
                  ],
                ],
              ),
            );
          }).toList(),
        ),
      ],
    );
  }

  Widget _buildInstructionsSection(ThemeData theme) {
    // Tách các bước nấu dựa trên dấu xuống dòng kép (đã xử lý ở api_service)
    List<String> steps = widget.recipe.shortInstructions
        .split('\n\n')
        .where((s) => s.trim().isNotEmpty)
        .toList();

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: <Widget>[
        Row(
          children: <Widget>[
            Icon(Icons.menu_book, size: 20, color: theme.colorScheme.primary),
            const SizedBox(width: 8),
            Text(
              'Cách làm',
              style: theme.textTheme.titleMedium?.copyWith(
                fontWeight: FontWeight.w600,
                color: theme.colorScheme.primary,
              ),
            ),
          ],
        ),
        const SizedBox(height: 16),
        if (steps.isEmpty)
          Container(
            width: double.infinity,
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(
              color: theme.colorScheme.surfaceContainerLow,
              borderRadius: BorderRadius.circular(12),
            ),
            child: Text(
              'Không có hướng dẫn chi tiết cho món này.',
              style: theme.textTheme.bodyLarge?.copyWith(
                height: 1.6,
                color: theme.colorScheme.onSurface,
              ),
            ),
          )
        else if (steps.length == 1)
          // Nếu chỉ là một đoạn văn bản bình thường (không có chia bước)
          Container(
            width: double.infinity,
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(
              color: theme.colorScheme.surfaceContainerLow,
              borderRadius: BorderRadius.circular(12),
            ),
            child: Text(
              steps[0],
              style: theme.textTheme.bodyLarge?.copyWith(
                height: 1.6,
                color: theme.colorScheme.onSurface,
              ),
            ),
          )
        else
          // Render từng bước theo dạng Timeline đẹp mắt
          ...steps.map((stepText) {
            String stepTitle = '';
            String stepContent = stepText;

            // Tìm chữ "Bước X:" để làm nổi bật thành một badge riêng
            if (stepText.toLowerCase().contains('bước')) {
              int colonIndex = stepText.indexOf(':');
              if (colonIndex != -1) {
                stepTitle = stepText.substring(0, colonIndex).trim();
                stepContent = stepText.substring(colonIndex + 1).trim();
              }
            }

            return Padding(
              padding: const EdgeInsets.only(bottom: 16),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  if (stepTitle.isNotEmpty)
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 10,
                        vertical: 6,
                      ),
                      margin: const EdgeInsets.only(right: 12, top: 2),
                      decoration: BoxDecoration(
                        color: theme.colorScheme.primaryContainer,
                        borderRadius: BorderRadius.circular(8),
                      ),
                      child: Text(
                        stepTitle,
                        style: TextStyle(
                          fontWeight: FontWeight.bold,
                          color: theme.colorScheme.onPrimaryContainer,
                          fontSize: 13,
                        ),
                      ),
                    )
                  else
                    Padding(
                      padding: const EdgeInsets.only(top: 8, right: 12),
                      child: Icon(
                        Icons.circle,
                        size: 8,
                        color: theme.colorScheme.primary,
                      ),
                    ),
                  Expanded(
                    child: Text(
                      stepContent,
                      style: theme.textTheme.bodyLarge?.copyWith(
                        height: 1.5,
                        color: theme.colorScheme.onSurface,
                      ),
                    ),
                  ),
                ],
              ),
            );
          }).toList(),
      ],
    );
  }
}
