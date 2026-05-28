import '../models/recipe.dart';
import 'search_text_service.dart';

class RecipeLogicService {
  final SearchTextService _textService = SearchTextService();

  /// Đối chiếu nguyên liệu người dùng có với danh sách công thức
  List<Recipe> matchRecipes(List<Recipe> allRecipes, List<String> userPantry) {
    if (userPantry.isEmpty) return [];

    final normalizedPantry = userPantry.map((e) => _textService.normalize(e)).toList();
    List<Recipe> matchedList = [];

    for (var recipe in allRecipes) {
      int matchCount = 0;
      List<String> missing = [];

      for (var recipeIngredient in recipe.ingredients) {
        final normalizedRecipeIng = _textService.normalize(recipeIngredient);
        
        // Kiểm tra nguyên liệu của công thức có nằm trong tủ lạnh không
        bool hasIngredient = normalizedPantry.any((pantryItem) => 
            normalizedRecipeIng.contains(pantryItem) || pantryItem.contains(normalizedRecipeIng));

        if (hasIngredient) {
          matchCount++;
        } else {
          missing.add(recipeIngredient);
        }
      }

      // Tính phần trăm khớp
      double percentage = recipe.ingredients.isEmpty 
          ? 0 
          : (matchCount / recipe.ingredients.length) * 100;

      // Chỉ lấy các món khớp ít nhất 1 nguyên liệu (Lọc bỏ các món không liên quan)
      if (percentage > 0) {
        matchedList.add(recipe.copyWith(
          missingIngredients: missing,
          matchPercentage: percentage,
        ));
      }
    }

    // Sắp xếp ưu tiên món khớp nhiều nhất (100% lên đầu)
    matchedList.sort((a, b) => b.matchPercentage.compareTo(a.matchPercentage));
    return matchedList;
  }
}