import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../models/cache_lookup_result.dart';
import '../models/recipe.dart';
import '../services/recipe_cache_service.dart';
import '../services/search_text_service.dart';
import '../services/local_database_service.dart';
import '../services/api_service.dart'; // Đã thêm Import API Service mới
import '../utils/recipe_category.dart';
import 'recipe_detail_page.dart';

enum UiState { initial, loading, loaded, empty, error }

class KitchenSearchPage extends StatefulWidget {
  const KitchenSearchPage({super.key});

  @override
  State<KitchenSearchPage> createState() => _KitchenSearchPageState();
}

class _KitchenSearchPageState extends State<KitchenSearchPage> {
  final SearchTextService _searchTextService = SearchTextService();
  final LocalDatabaseService _dbService = LocalDatabaseService();

  late final RecipeCacheService _cacheService;

  List<Recipe> _allRecipes = <Recipe>[];
  List<Recipe> _filteredRecipes = <Recipe>[];
  Set<String> _favoriteIds = <String>{};

  // Danh sách nguyên liệu người dùng đã chọn
  List<String> _selectedIngredients = <String>[];

  UiState _uiState = UiState.initial;
  String _errorMessage = '';
  String _infoMessage = '';
  bool _isOfflineMode = false;

  String _selectedCategory = 'Tất cả';
  double _filterMaxTime = 120;
  String _filterDifficulty = 'Tất cả';

  // Danh mục bộ lọc món ăn
  final List<String> _categories = const <String>[
    'Tất cả',
    'Yêu thích',
    'Xào',
    'Canh',
    'Kho/Rim',
    'Nướng',
    'Chiên',
    'Hấp/Luộc',
    'Món nước',
    'Cháo',
    'Cơm',
    'Khác',
  ];

  // DATA: Danh mục nguyên liệu kèm Icon để hiển thị trong BottomSheet
  final Map<String, List<Map<String, String>>> _ingredientCatalog = {
    '🥩 Thịt & Trứng': [
      {'name': 'Trứng', 'icon': '🥚'},
      {'name': 'Gà', 'icon': '🍗'},
      {'name': 'Heo', 'icon': '🥓'},
      {'name': 'Bò', 'icon': '🥩'},
    ],
    '🦐 Hải sản': [
      {'name': 'Tôm', 'icon': '🦐'},
      {'name': 'Cá', 'icon': '🐟'},
      {'name': 'Mực', 'icon': '🦑'},
      {'name': 'Cua', 'icon': '🦀'},
      {'name': 'Nghêu', 'icon': '🦪'},
    ],
    '🥬 Rau củ': [
      {'name': 'Cà chua', 'icon': '🍅'},
      {'name': 'Khoai tây', 'icon': '🥔'},
      {'name': 'Cà rốt', 'icon': '🥕'},
      {'name': 'Hành tây', 'icon': '🧅'},
      {'name': 'Nấm', 'icon': '🍄'},
      {'name': 'Rau', 'icon': '🥬'},
      {'name': 'Hành lá', 'icon': '🌿'},
    ],
    '🧂 Khác': [
      {'name': 'Đậu hũ', 'icon': '🧈'},
      {'name': 'Cơm', 'icon': '🍚'},
      {'name': 'Bún', 'icon': '🍜'},
      {'name': 'Phở', 'icon': '🍜'},
      {'name': 'Miến', 'icon': '🍝'},
    ],
  };

  @override
  void initState() {
    super.initState();
    _cacheService = RecipeCacheService(_searchTextService);
    _loadRecipes(); // Vẫn tải dữ liệu mẫu để dùng khi tủ lạnh trống
    _loadFavorites();
  }

  Future<void> _loadFavorites() async {
    final List<String> faves = await _dbService.getFavorites();
    if (mounted) {
      setState(() {
        _favoriteIds = faves.toSet();
      });
    }
  }

  Future<void> _toggleFavorite(String recipeId) async {
    await _dbService.toggleFavorite(recipeId);
    await _loadFavorites();
  }

  Future<void> _loadRecipes() async {
    setState(() {
      _uiState = UiState.loading;
      _errorMessage = '';
    });

    try {
      final String jsonString = await rootBundle.loadString(
        'assets/data/mock-recipes.json',
      );
      final List<dynamic> jsonList = jsonDecode(jsonString) as List<dynamic>;
      final List<Recipe> recipes = jsonList
          .map((dynamic item) => Recipe.fromJson(item as Map<String, dynamic>))
          .toList();

      setState(() {
        _allRecipes = recipes;
        _filteredRecipes = recipes;
        _uiState = UiState.loaded;
      });
    } catch (_) {
      setState(() {
        _uiState = UiState.error;
        _errorMessage = 'Không tải được dữ liệu mẫu. Vui lòng thử lại.';
      });
    }
  }

  // ======================================================
  // HÀM TÌM KIẾM ĐÃ ĐƯỢC TÍCH HỢP GỌI API MỚI NHẤT
  // ======================================================
  Future<void> _performSearch() async {
    if (_selectedIngredients.isEmpty) {
      _clearSearch();
      return;
    }

    setState(() {
      _uiState = UiState.loading;
      _errorMessage = '';
      _infoMessage = '';
    });

    // Tạo key cho cache từ danh sách nguyên liệu
    final String rawQuery = _selectedIngredients.join(',');
    final String normalizedQuery = _searchTextService.normalize(rawQuery);

    if (_isOfflineMode) {
      final CacheLookupResult? cacheLookup = await _cacheService
          .loadCachedResults(normalizedQuery);
      if (!mounted) return;
      if (cacheLookup == null) {
        setState(() {
          _uiState = UiState.error;
          _errorMessage =
              'Bạn đang offline và chưa có dữ liệu cache cho tổ hợp này.';
        });
        return;
      }
      setState(() {
        _filteredRecipes = cacheLookup.results;
        _uiState = cacheLookup.results.isEmpty ? UiState.empty : UiState.loaded;
        _infoMessage = '📦 Chế độ Offline';
      });
      return;
    }

    await Future<void>.delayed(const Duration(milliseconds: 250));

    // ĐÂY LÀ ĐIỂM GỌI API MỚI (Lấy dữ liệu chi tiết từ Spoonacular)
    List<Recipe> matchedRecipes = await RecipeApiService().searchRecipes(
      _selectedIngredients,
    );

    // VẪN GIỮ NGUYÊN LOGIC SẮP XẾP THÔNG MINH CỦA BẠN:
    // Ưu tiên món Khớp % cao nhất lên đầu. Nếu % bằng nhau, ưu tiên món thiếu ít nguyên liệu hơn.
    matchedRecipes.sort((a, b) {
      int percentCompare = b.matchPercentage.compareTo(a.matchPercentage);
      if (percentCompare != 0) return percentCompare;
      return a.missingIngredients.length.compareTo(b.missingIngredients.length);
    });

    // Lưu vào Cache để lần sau tìm lại không cần tốn lượt gọi API
    if (matchedRecipes.isNotEmpty) {
      await _cacheService.saveCachedResults(normalizedQuery, matchedRecipes);
    }

    if (!mounted) return;

    setState(() {
      _filteredRecipes = matchedRecipes;
      _uiState = matchedRecipes.isEmpty ? UiState.empty : UiState.loaded;

      // Tính toán Banner thông báo
      int readyToCook = matchedRecipes
          .where((r) => r.matchPercentage == 100.0)
          .length;

      if (matchedRecipes.isEmpty) {
        _infoMessage = '';
      } else if (readyToCook > 0) {
        _infoMessage = '🎉 Có $readyToCook món bạn có thể nấu ngay!';
      } else {
        _infoMessage =
            '🔍 Tìm thấy ${matchedRecipes.length} món (cần mua thêm đồ)';
      }
    });
  }

  void _clearSearch() {
    setState(() {
      _selectedIngredients.clear();
      _filteredRecipes = _allRecipes;
      _uiState = UiState.loaded;
      _infoMessage = '';
      _selectedCategory = 'Tất cả';
    });
  }

  void _openRecipeDetail(Recipe recipe) async {
    final bool currentFav = _favoriteIds.contains(recipe.id);
    await Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (_) => RecipeDetailPage(
          recipe: recipe.copyWith(
            isFavorite: currentFav,
            missingIngredients: recipe.missingIngredients,
          ),
          onFavoriteToggle: () => _toggleFavorite(recipe.id),
        ),
      ),
    );
    _loadFavorites();
  }

  // --- GIAO DIỆN CHỌN NGUYÊN LIỆU (BOTTOM SHEET) ---
  void _showIngredientPicker() {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.white,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      builder: (context) {
        return StatefulBuilder(
          builder: (BuildContext context, StateSetter setModalState) {
            return Container(
              height:
                  MediaQuery.of(context).size.height *
                  0.75, // Chiếm 75% màn hình
              padding: const EdgeInsets.only(top: 20, left: 20, right: 20),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      const Text(
                        'Tủ lạnh bạn có gì?',
                        style: TextStyle(
                          fontSize: 18,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                      FilledButton.tonal(
                        onPressed: () {
                          Navigator.pop(context);
                          _performSearch(); // Gọi API ngay khi đóng
                        },
                        child: const Text('Xong'),
                      ),
                    ],
                  ),
                  const Divider(height: 24),
                  Expanded(
                    child: ListView.builder(
                      itemCount: _ingredientCatalog.length,
                      itemBuilder: (context, index) {
                        final categoryName = _ingredientCatalog.keys.elementAt(
                          index,
                        );
                        final items = _ingredientCatalog[categoryName]!;
                        return Padding(
                          padding: const EdgeInsets.only(bottom: 24),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                categoryName,
                                style: const TextStyle(
                                  fontWeight: FontWeight.bold,
                                  fontSize: 15,
                                  color: Color(0xFF0B6E4F),
                                ),
                              ),
                              const SizedBox(height: 12),
                              Wrap(
                                spacing: 10,
                                runSpacing: 10,
                                children: items.map((item) {
                                  final name = item['name']!;
                                  final icon = item['icon']!;
                                  final isSelected = _selectedIngredients
                                      .contains(name);

                                  return FilterChip(
                                    label: Row(
                                      mainAxisSize: MainAxisSize.min,
                                      children: [
                                        Text(
                                          icon,
                                          style: const TextStyle(fontSize: 16),
                                        ),
                                        const SizedBox(width: 6),
                                        Text(name),
                                      ],
                                    ),
                                    selected: isSelected,
                                    onSelected: (selected) {
                                      setModalState(() {
                                        if (selected) {
                                          _selectedIngredients.add(name);
                                        } else {
                                          _selectedIngredients.remove(name);
                                        }
                                      });
                                      setState(
                                        () {},
                                      ); // Cập nhật UI màn hình chính
                                    },
                                    selectedColor: const Color(
                                      0xFF0B6E4F,
                                    ).withValues(alpha: 0.15),
                                    checkmarkColor: const Color(0xFF0B6E4F),
                                    shape: RoundedRectangleBorder(
                                      borderRadius: BorderRadius.circular(12),
                                      side: BorderSide(
                                        color: isSelected
                                            ? const Color(0xFF0B6E4F)
                                            : Colors.grey[300]!,
                                      ),
                                    ),
                                  );
                                }).toList(),
                              ),
                            ],
                          ),
                        );
                      },
                    ),
                  ),
                ],
              ),
            );
          },
        );
      },
    );
  }

  void _showFilterBottomSheet() {
    showModalBottomSheet(
      context: context,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      builder: (context) {
        return StatefulBuilder(
          builder: (BuildContext context, StateSetter setModalState) {
            return Padding(
              padding: const EdgeInsets.all(20),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Text(
                    'Bộ lọc món ăn',
                    style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
                  ),
                  const SizedBox(height: 20),
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      const Text(
                        'Thời gian nấu tối đa',
                        style: TextStyle(fontWeight: FontWeight.w600),
                      ),
                      Text(
                        '${_filterMaxTime.toInt()} phút',
                        style: const TextStyle(
                          color: Color(0xFF0B6E4F),
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                    ],
                  ),
                  Slider(
                    value: _filterMaxTime,
                    min: 15,
                    max: 120,
                    divisions: 7,
                    activeColor: const Color(0xFF0B6E4F),
                    onChanged: (val) {
                      setModalState(() => _filterMaxTime = val);
                      setState(() => _filterMaxTime = val);
                    },
                  ),
                  const SizedBox(height: 16),
                  const Text(
                    'Độ khó',
                    style: TextStyle(fontWeight: FontWeight.w600),
                  ),
                  const SizedBox(height: 12),
                  Wrap(
                    spacing: 12,
                    children: ['Tất cả', 'Dễ', 'Trung bình', 'Khó']
                        .map(
                          (level) => ChoiceChip(
                            label: Text(level),
                            selected: _filterDifficulty == level,
                            onSelected: (val) {
                              setModalState(() => _filterDifficulty = level);
                              setState(() => _filterDifficulty = level);
                            },
                            selectedColor: const Color(
                              0xFF0B6E4F,
                            ).withValues(alpha: 0.2),
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(20),
                            ),
                          ),
                        )
                        .toList(),
                  ),
                  const SizedBox(height: 32),
                  SizedBox(
                    width: double.infinity,
                    height: 48,
                    child: FilledButton(
                      onPressed: () {
                        Navigator.pop(context);
                        _performSearch();
                      },
                      style: FilledButton.styleFrom(
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(14),
                        ),
                      ),
                      child: const Text(
                        'Áp dụng',
                        style: TextStyle(
                          fontSize: 16,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                    ),
                  ),
                ],
              ),
            );
          },
        );
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text(
          '🍽️ Kitchen Search',
          style: TextStyle(fontWeight: FontWeight.bold),
        ),
        actions: <Widget>[
          IconButton(
            icon: Icon(
              _isOfflineMode ? Icons.cloud_off : Icons.cloud_done_outlined,
              color: _isOfflineMode ? Colors.orange : null,
            ),
            onPressed: () {
              setState(() {
                _isOfflineMode = !_isOfflineMode;
                _infoMessage = _isOfflineMode
                    ? '📴 Offline mode'
                    : '🌐 Online mode';
              });
            },
          ),
        ],
      ),
      body: SafeArea(
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 16),
          child: Column(
            children: <Widget>[
              const SizedBox(height: 8),
              _buildIngredientSelector(),
              const SizedBox(height: 16),
              _buildCategoryFilter(),
              if (_infoMessage.isNotEmpty) ...<Widget>[
                const SizedBox(height: 12),
                _buildInfoBanner(),
              ],
              const SizedBox(height: 12),
              Expanded(child: _buildBody()),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildIngredientSelector() {
    return Row(
      children: [
        Expanded(
          child: InkWell(
            onTap: _showIngredientPicker,
            borderRadius: BorderRadius.circular(14),
            child: Container(
              height: 54,
              padding: const EdgeInsets.symmetric(horizontal: 12),
              decoration: BoxDecoration(
                color: Colors.white,
                border: Border.all(color: const Color(0xFFD0D5DD)),
                borderRadius: BorderRadius.circular(14),
              ),
              child: _selectedIngredients.isEmpty
                  ? Row(
                      children: [
                        Icon(Icons.kitchen, color: Colors.grey[600]),
                        const SizedBox(width: 12),
                        Text(
                          'Chọn nguyên liệu bạn có...',
                          style: TextStyle(
                            color: Colors.grey[600],
                            fontSize: 15,
                          ),
                        ),
                      ],
                    )
                  : ListView.separated(
                      scrollDirection: Axis.horizontal,
                      itemCount: _selectedIngredients.length,
                      separatorBuilder: (_, __) => const SizedBox(width: 8),
                      itemBuilder: (context, index) {
                        final ing = _selectedIngredients[index];
                        return Center(
                          child: Chip(
                            label: Text(
                              ing,
                              style: const TextStyle(
                                fontSize: 13,
                                fontWeight: FontWeight.w500,
                              ),
                            ),
                            backgroundColor: const Color(0xFFE9F7F1),
                            side: BorderSide.none,
                            onDeleted: () {
                              setState(() => _selectedIngredients.remove(ing));
                              _performSearch();
                            },
                            deleteIconColor: const Color(0xFF0B6E4F),
                          ),
                        );
                      },
                    ),
            ),
          ),
        ),
        const SizedBox(width: 8),
        Container(
          decoration: BoxDecoration(
            color: const Color(0xFF0B6E4F).withValues(alpha: 0.1),
            borderRadius: BorderRadius.circular(14),
          ),
          child: IconButton(
            icon: const Icon(Icons.tune, color: Color(0xFF0B6E4F)),
            tooltip: 'Lọc kết quả',
            onPressed: _showFilterBottomSheet,
          ),
        ),
      ],
    );
  }

  Widget _buildCategoryFilter() {
    return SizedBox(
      height: 36,
      child: ListView.separated(
        scrollDirection: Axis.horizontal,
        itemCount: _categories.length,
        separatorBuilder: (_, __) => const SizedBox(width: 8),
        itemBuilder: (context, index) {
          final category = _categories[index];
          final isSelected = _selectedCategory == category;
          return FilterChip(
            label: Text(category, style: const TextStyle(fontSize: 13)),
            selected: isSelected,
            onSelected: (selected) =>
                setState(() => _selectedCategory = category),
            showCheckmark: false,
            selectedColor: const Color(0xFF0B6E4F).withValues(alpha: 0.2),
            labelStyle: TextStyle(
              color: isSelected ? const Color(0xFF0B6E4F) : Colors.grey[700],
              fontWeight: isSelected ? FontWeight.bold : FontWeight.normal,
            ),
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(20),
              side: BorderSide(
                color: isSelected ? const Color(0xFF0B6E4F) : Colors.grey[300]!,
              ),
            ),
          );
        },
      ),
    );
  }

  Widget _buildInfoBanner() {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
      decoration: BoxDecoration(
        color: const Color(0xFFE9F7F1),
        borderRadius: BorderRadius.circular(10),
        border: Border.all(
          color: const Color(0xFF0B6E4F).withValues(alpha: 0.25),
        ),
      ),
      child: Text(
        _infoMessage,
        style: const TextStyle(color: Color(0xFF0B6E4F), fontSize: 13),
      ),
    );
  }

  Widget _buildBody() {
    switch (_uiState) {
      case UiState.initial:
      case UiState.loaded:
        if (_selectedIngredients.isEmpty && _selectedCategory == 'Tất cả') {
          return Center(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                const Icon(
                  Icons.shopping_basket_outlined,
                  size: 64,
                  color: Colors.grey,
                ),
                const SizedBox(height: 16),
                Text(
                  'Tủ lạnh đang có gì?',
                  style: Theme.of(
                    context,
                  ).textTheme.titleMedium?.copyWith(color: Colors.grey[600]),
                ),
                const SizedBox(height: 8),
                Text(
                  'Chạm vào thanh phía trên để chọn nguyên liệu',
                  style: Theme.of(
                    context,
                  ).textTheme.bodyMedium?.copyWith(color: Colors.grey[400]),
                ),
              ],
            ),
          );
        }
        return _buildRecipeGrid();
      case UiState.loading:
        return const Center(child: CircularProgressIndicator());
      case UiState.empty:
        return Center(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const Text('😔', style: TextStyle(fontSize: 48)),
              const SizedBox(height: 12),
              const Text('Không tìm thấy món ăn nào phù hợp.'),
              const SizedBox(height: 6),
              Text(
                'Thử nới lỏng bộ lọc hoặc bỏ bớt nguyên liệu!',
                style: TextStyle(color: Colors.grey[500]),
              ),
            ],
          ),
        );
      case UiState.error:
        return Center(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const Text('⚠️', style: TextStyle(fontSize: 48)),
              const SizedBox(height: 12),
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 24),
                child: Text(_errorMessage, textAlign: TextAlign.center),
              ),
              const SizedBox(height: 12),
              OutlinedButton.icon(
                onPressed: _performSearch,
                icon: const Icon(Icons.refresh),
                label: const Text('Thử lại'),
              ),
            ],
          ),
        );
    }
  }

  Widget _buildRecipeGrid() {
    List<Recipe> sourceRecipes = _selectedIngredients.isEmpty
        ? _allRecipes
        : _filteredRecipes;

    List<Recipe> categoryFiltered;
    if (_selectedCategory == 'Yêu thích') {
      categoryFiltered = sourceRecipes
          .where((r) => _favoriteIds.contains(r.id))
          .toList();
    } else if (_selectedCategory == 'Tất cả') {
      categoryFiltered = sourceRecipes;
    } else {
      categoryFiltered = sourceRecipes
          .where((r) => r.category == _selectedCategory)
          .toList();
    }

    final displayedRecipes = categoryFiltered.where((r) {
      final bool timeMatch = (r.prepTime + r.cookTime) <= _filterMaxTime;
      final bool diffMatch =
          _filterDifficulty == 'Tất cả' || r.difficulty == _filterDifficulty;
      return timeMatch && diffMatch;
    }).toList();

    if (displayedRecipes.isEmpty) {
      return Center(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: <Widget>[
            const Text('🔍', style: TextStyle(fontSize: 48)),
            const SizedBox(height: 12),
            Text(
              _selectedCategory == 'Yêu thích'
                  ? 'Bạn chưa thả tim món ăn nào.'
                  : 'Không có món nào phù hợp với bộ lọc hiện tại.',
              textAlign: TextAlign.center,
              style: const TextStyle(color: Colors.grey),
            ),
            const SizedBox(height: 12),
            TextButton(
              onPressed: () {
                setState(() {
                  _selectedCategory = 'Tất cả';
                  _filterMaxTime = 120;
                  _filterDifficulty = 'Tất cả';
                });
              },
              child: const Text('Xóa bộ lọc'),
            ),
          ],
        ),
      );
    }

    return LayoutBuilder(
      builder: (context, constraints) {
        final crossAxisCount = constraints.maxWidth > 600 ? 2 : 1;
        return GridView.builder(
          gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
            crossAxisCount: crossAxisCount,
            mainAxisSpacing: 12,
            crossAxisSpacing: 12,
            childAspectRatio: crossAxisCount == 2 ? 1.1 : 1.6,
          ),
          itemCount: displayedRecipes.length,
          itemBuilder: (context, index) {
            final recipe = displayedRecipes[index];
            final isFav = _favoriteIds.contains(recipe.id);
            return _AnimatedRecipeCard(
              key: ValueKey(recipe.id),
              recipe: recipe,
              index: index,
              isFavorite: isFav,
              onFavoriteToggle: () => _toggleFavorite(recipe.id),
              onTap: () => _openRecipeDetail(recipe),
            );
          },
        );
      },
    );
  }
}

class _AnimatedRecipeCard extends StatefulWidget {
  const _AnimatedRecipeCard({
    super.key,
    required this.recipe,
    required this.index,
    required this.onTap,
    required this.isFavorite,
    required this.onFavoriteToggle,
  });
  final Recipe recipe;
  final int index;
  final VoidCallback onTap;
  final bool isFavorite;
  final VoidCallback onFavoriteToggle;

  @override
  State<_AnimatedRecipeCard> createState() => _AnimatedRecipeCardState();
}

class _AnimatedRecipeCardState extends State<_AnimatedRecipeCard>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller;
  late final Animation<double> _fadeAnimation;
  late final Animation<Offset> _slideAnimation;

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(
      duration: const Duration(milliseconds: 400),
      vsync: this,
    );
    _fadeAnimation = CurvedAnimation(
      parent: _controller,
      curve: Curves.easeOut,
    );
    _slideAnimation = Tween<Offset>(
      begin: const Offset(0, 0.08),
      end: Offset.zero,
    ).animate(CurvedAnimation(parent: _controller, curve: Curves.easeOut));
    Future.delayed(Duration(milliseconds: widget.index * 80), () {
      if (mounted) _controller.forward();
    });
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final category = RecipeCategory.detect(
      widget.recipe.name,
      widget.recipe.ingredients,
    );
    final theme = Theme.of(context);
    final isFullMatch = widget.recipe.matchPercentage == 100.0;

    return FadeTransition(
      opacity: _fadeAnimation,
      child: SlideTransition(
        position: _slideAnimation,
        child: Card(
          clipBehavior: Clip.antiAlias,
          child: InkWell(
            onTap: widget.onTap,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Expanded(
                  flex: 3,
                  child: Stack(
                    children: [
                      Container(
                        width: double.infinity,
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
                                style: const TextStyle(fontSize: 52),
                              ),
                            ),
                          ),
                        ),
                      ),
                      Positioned(
                        top: 4,
                        right: 4,
                        child: IconButton(
                          icon: Icon(
                            widget.isFavorite
                                ? Icons.favorite
                                : Icons.favorite_border,
                            color: Colors.redAccent,
                            size: 22,
                          ),
                          onPressed: widget.onFavoriteToggle,
                        ),
                      ),
                      Positioned(
                        top: 10,
                        left: 10,
                        child: Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 8,
                            vertical: 4,
                          ),
                          decoration: BoxDecoration(
                            color: Colors.white.withValues(alpha: 0.9),
                            borderRadius: BorderRadius.circular(12),
                            boxShadow: const [
                              BoxShadow(
                                color: Colors.black12,
                                blurRadius: 4,
                                offset: Offset(0, 2),
                              ),
                            ],
                          ),
                          child: Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              Icon(
                                isFullMatch ? Icons.check_circle : Icons.info,
                                size: 12,
                                color: isFullMatch
                                    ? Colors.green
                                    : Colors.orange,
                              ),
                              const SizedBox(width: 4),
                              Text(
                                isFullMatch
                                    ? 'Khớp 100%'
                                    : 'Thiếu ${widget.recipe.missingIngredients.length}',
                                style: TextStyle(
                                  fontSize: 10,
                                  fontWeight: FontWeight.bold,
                                  color: isFullMatch
                                      ? Colors.green[700]
                                      : Colors.orange[800],
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
                Expanded(
                  flex: 3,
                  child: Padding(
                    padding: const EdgeInsets.fromLTRB(12, 10, 12, 8),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          widget.recipe.name,
                          style: theme.textTheme.titleSmall?.copyWith(
                            fontWeight: FontWeight.bold,
                          ),
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                        ),
                        const SizedBox(height: 6),
                        Expanded(
                          child: Wrap(
                            spacing: 4,
                            runSpacing: 4,
                            children: widget.recipe.ingredients
                                .take(4)
                                .map(
                                  (ing) => Container(
                                    padding: const EdgeInsets.symmetric(
                                      horizontal: 8,
                                      vertical: 3,
                                    ),
                                    decoration: BoxDecoration(
                                      color: theme.colorScheme.primaryContainer
                                          .withValues(alpha: 0.5),
                                      borderRadius: BorderRadius.circular(8),
                                    ),
                                    child: Text(
                                      ing,
                                      style: TextStyle(
                                        fontSize: 11,
                                        color: theme
                                            .colorScheme
                                            .onPrimaryContainer,
                                      ),
                                    ),
                                  ),
                                )
                                .toList(),
                          ),
                        ),
                        Text(
                          widget.recipe.shortInstructions,
                          style: theme.textTheme.bodySmall?.copyWith(
                            color: Colors.grey[600],
                          ),
                          maxLines: 2,
                          overflow: TextOverflow.ellipsis,
                        ),
                      ],
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
