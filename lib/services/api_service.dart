import 'dart:convert';
import 'package:http/http.dart' as http;
import 'package:translator/translator.dart';
import '../models/recipe.dart';

class RecipeApiService {
  // Nhớ giữ lại API Key thật của bạn ở đây nhé
  static const String _apiKey = 'f9709a227b3847c187c700afb50e945b';
  static const String _baseUrl = 'https://api.spoonacular.com/recipes';

  final GoogleTranslator _translator = GoogleTranslator();

  static const Map<String, String> _viToEn = {
    'Trứng': 'egg',
    'Gà': 'chicken',
    'Heo': 'pork',
    'Bò': 'beef',
    'Tôm': 'shrimp',
    'Cá': 'fish',
    'Mực': 'squid',
    'Cua': 'crab',
    'Nghêu': 'clam',
    'Cà chua': 'tomato',
    'Khoai tây': 'potato',
    'Cà rốt': 'carrot',
    'Hành tây': 'onion',
    'Nấm': 'mushroom',
    'Rau': 'vegetables',
    'Hành lá': 'green onion',
    'Đậu hũ': 'tofu',
    'Cơm': 'rice',
    'Bún': 'rice noodles',
    'Phở': 'rice noodles',
    'Miến': 'glass noodles',
  };

  Future<List<Recipe>> searchRecipes(List<String> ingredients) async {
    if (ingredients.isEmpty) return [];

    final englishIngredients = ingredients.map((i) => _viToEn[i] ?? i).toList();
    final query = englishIngredients.join(',');

    final url = Uri.parse(
      '$_baseUrl/complexSearch?'
      'includeIngredients=$query'
      '&addRecipeInformation=true'
      '&fillIngredients=true'
      '&instructionsRequired=true'
      '&number=8'
      '&apiKey=$_apiKey',
    );

    try {
      final response = await http.get(url);
      if (response.statusCode == 200) {
        final data = json.decode(response.body);
        final List results = data['results'] ?? [];

        List<Recipe> finalRecipes = [];

        for (var json in results) {
          // --- 1. ÉP ÉP API TRẢ VỀ TỪNG BƯỚC CỤ THỂ ---
          String instructions = '';
          if (json['analyzedInstructions'] != null &&
              (json['analyzedInstructions'] as List).isNotEmpty) {
            final steps = json['analyzedInstructions'][0]['steps'] as List;
            // Tự động thêm chữ "Bước X:" và cách nhau bằng 2 lần xuống dòng
            instructions = steps
                .map((s) => "Bước ${s['number']}: ${s['step']}")
                .join('\n\n');
          } else if (json['instructions'] != null &&
              json['instructions'].toString().isNotEmpty) {
            instructions = json['instructions'].toString();
          } else {
            instructions = 'Không có hướng dẫn chi tiết cho món này.';
          }
          instructions = instructions.replaceAll(
            RegExp(r'<[^>]*>|&[^;]+;'),
            '',
          );

          // --- 2. BÓC TÁCH NGUYÊN LIỆU ---
          final extendedIngredients =
              json['extendedIngredients'] as List? ?? [];
          final allIngredientNames = extendedIngredients
              .map((i) => i['name'] as String)
              .toList();

          final usedIngredients = json['usedIngredients'] as List? ?? [];
          final missedIngredients = json['missedIngredients'] as List? ?? [];
          final missingNames = missedIngredients
              .map((i) => i['name'] as String)
              .toList();

          double matchPercentage = 100.0;
          int total = usedIngredients.length + missedIngredients.length;
          if (total > 0)
            matchPercentage = (usedIngredients.length / total) * 100;

          // --- 3. DỊCH THUẬT AN TOÀN SONG SONG ---
          String englishTitle = json['title'] ?? 'Món ăn';
          String ingsToTranslate = allIngredientNames.join(' | ');
          String missingToTranslate = missingNames.join(' | ');

          // Tách riêng luồng dịch Cách làm để không bị dính vào các Text khác
          var futures = <Future>[
            _translator.translate(englishTitle, from: 'en', to: 'vi'),
            _translator.translate(
              instructions,
              from: 'en',
              to: 'vi',
            ), // Dịch nguyên khối văn bản hướng dẫn
            _translator.translate(ingsToTranslate, from: 'en', to: 'vi'),
            if (missingNames.isNotEmpty)
              _translator.translate(missingToTranslate, from: 'en', to: 'vi'),
          ];

          var transResults = await Future.wait(futures);

          String viTitle = (transResults[0] as Translation).text;
          String viInstructions = (transResults[1] as Translation).text;
          List<String> viAllIngredients = (transResults[2] as Translation).text
              .split('|')
              .map((e) => e.trim().toLowerCase())
              .toList();

          List<String> viMissingIngredients = [];
          if (missingNames.isNotEmpty) {
            viMissingIngredients = (transResults[3] as Translation).text
                .split('|')
                .map((e) => e.trim().toLowerCase())
                .toList();
          }

          finalRecipes.add(
            Recipe(
              id: json['id'].toString(),
              name: viTitle,
              image: json['image'] ?? '',
              ingredients: viAllIngredients,
              missingIngredients: viMissingIngredients,
              matchPercentage: matchPercentage,
              shortInstructions: viInstructions,
              prepTime: json['readyInMinutes'] != null
                  ? (json['readyInMinutes'] ~/ 2)
                  : 10,
              cookTime: json['readyInMinutes'] != null
                  ? (json['readyInMinutes'] ~/ 2)
                  : 15,
              servings: json['servings'] ?? 2,
              difficulty: missingNames.length > 3
                  ? 'Khó'
                  : (missingNames.isNotEmpty ? 'Trung bình' : 'Dễ'),
            ),
          );
        }
        return finalRecipes;
      }
    } catch (e) {
      print('Lỗi kết nối API: $e');
    }
    return [];
  }
}
