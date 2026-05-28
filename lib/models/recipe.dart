class Recipe {
  const Recipe({
    required this.id,
    required this.name,
    required this.image,
    required this.ingredients,
    required this.shortInstructions,
    this.category = '',
    this.prepTime = 15,
    this.cookTime = 20,
    this.servings = 2,
    this.difficulty = 'Dễ',
    this.isFavorite = false,
    this.missingIngredients = const <String>[],
    this.matchPercentage = 100.0,
  });

  final String id;
  final String name;
  final String image;
  final List<String> ingredients;
  final String shortInstructions;
  final String category;
  
  // Các trường phục vụ UI mới và logic Lọc/Ghép nguyên liệu
  final int prepTime;
  final int cookTime;
  final int servings;
  final String difficulty;
  final bool isFavorite;
  final List<String> missingIngredients;
  final double matchPercentage;

  Map<String, dynamic> toJson() {
    return <String, dynamic>{
      'id': id,
      'name': name,
      'image': image,
      'ingredients': ingredients,
      'shortInstructions': shortInstructions,
      'category': category,
      'prepTime': prepTime,
      'cookTime': cookTime,
      'servings': servings,
      'difficulty': difficulty,
      'isFavorite': isFavorite,
    };
  }

  factory Recipe.fromJson(Map<String, dynamic> json) {
    return Recipe(
      id: json['id'] as String,
      name: json['name'] as String,
      image: json['image'] as String,
      ingredients: List<String>.from(json['ingredients'] as List<dynamic>),
      shortInstructions: json['shortInstructions'] as String,
      category: json['category'] as String? ?? '',
      prepTime: json['prepTime'] as int? ?? 15,
      cookTime: json['cookTime'] as int? ?? 20,
      servings: json['servings'] as int? ?? 2,
      difficulty: json['difficulty'] as String? ?? 'Dễ',
      isFavorite: json['isFavorite'] as bool? ?? false,
    );
  }

  Recipe copyWith({
    bool? isFavorite,
    List<String>? missingIngredients,
    double? matchPercentage,
  }) {
    return Recipe(
      id: id,
      name: name,
      image: image,
      ingredients: ingredients,
      shortInstructions: shortInstructions,
      category: category,
      prepTime: prepTime,
      cookTime: cookTime,
      servings: servings,
      difficulty: difficulty,
      isFavorite: isFavorite ?? this.isFavorite,
      missingIngredients: missingIngredients ?? this.missingIngredients,
      matchPercentage: matchPercentage ?? this.matchPercentage,
    );
  }
}