import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:get/get.dart';
import 'package:url_launcher/url_launcher.dart';

import '../controllers/favorites_controller.dart';
import '../controllers/meal_detail_controller.dart';
import '../controllers/recipe_activity_controller.dart';
import '../models/meal.dart';
import '../services/meal_api.dart';
import '../widgets/async_message.dart';
import '../widgets/food_image.dart';

class MealDetailScreen extends StatefulWidget {
  const MealDetailScreen({required this.meal, super.key});

  final Meal meal;

  @override
  State<MealDetailScreen> createState() => _MealDetailScreenState();
}

class _MealDetailScreenState extends State<MealDetailScreen> {
  late final MealDetailController detailController;
  late final String tag;
  final favoritesController = Get.find<FavoritesController>();
  final activityController = Get.find<RecipeActivityController>();

  @override
  void initState() {
    super.initState();
    tag = '${widget.meal.id}-${identityHashCode(this)}';
    detailController = Get.put(
      MealDetailController(widget.meal.id, Get.find<MealApi>()),
      tag: tag,
    );
    activityController.recordViewed(widget.meal);
  }

  @override
  void dispose() {
    Get.delete<MealDetailController>(tag: tag);
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      extendBodyBehindAppBar: true,
      appBar: AppBar(
        backgroundColor: Colors.transparent,
        surfaceTintColor: Colors.transparent,
        foregroundColor: const Color(0xFF252A27),
        elevation: 0,
        actions: [
          Obx(() {
            final meal = detailController.meal.value ?? widget.meal;
            final isFavorite = favoritesController.contains(meal.id);
            return Padding(
              padding: const EdgeInsets.only(right: 12),
              child: Material(
                color: Colors.white.withValues(alpha: 0.94),
                shape: const CircleBorder(),
                child: IconButton(
                  tooltip: isFavorite ? 'Remove bookmark' : 'Bookmark recipe',
                  onPressed: () => favoritesController.toggle(meal),
                  icon: Icon(
                    isFavorite ? Icons.favorite : Icons.favorite_border,
                    color: const Color(0xFF109B70),
                  ),
                ),
              ),
            );
          }),
        ],
      ),
      body: Obx(() {
        if (detailController.isLoading.value &&
            detailController.meal.value == null) {
          return const Center(
            child: CircularProgressIndicator(color: Color(0xFF109B70)),
          );
        }
        if (detailController.errorMessage.value.isNotEmpty &&
            detailController.meal.value == null) {
          return AsyncMessage(
            message: detailController.errorMessage.value,
            onRetry: detailController.loadMeal,
          );
        }
        final meal = detailController.meal.value;
        if (meal == null) {
          return const Center(child: Text('Recipe details are unavailable.'));
        }
        return _detailContent(context, meal);
      }),
      bottomNavigationBar: Obx(() {
        final meal = detailController.meal.value;
        if (meal == null) return const SizedBox.shrink();
        return SafeArea(
          top: false,
          child: Padding(
            padding: const EdgeInsets.fromLTRB(20, 10, 20, 14),
            child: SizedBox(
              height: 52,
              child: FilledButton.icon(
                onPressed: () => _showVideoPopup(context, meal),
                style: FilledButton.styleFrom(
                  backgroundColor: const Color(0xFF109B70),
                  foregroundColor: Colors.white,
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(15),
                  ),
                ),
                icon: const Icon(Icons.play_circle_outline, size: 20),
                label: const Text('Watch Videos'),
              ),
            ),
          ),
        );
      }),
    );
  }

  Widget _detailContent(BuildContext context, Meal meal) {
    final mealContext = [
      if (meal.area.isNotEmpty) meal.area,
      if (meal.category.isNotEmpty) meal.category,
    ].join(' · ');
    return CustomScrollView(
      slivers: [
        SliverToBoxAdapter(
          child: FoodImage(
            imageUrl: meal.imageUrl,
            width: double.infinity,
            height: 355,

            // borderRadius:  BorderRadius.vertical(top: Radius.circular(26)),
            borderRadius: 14,
          ),
        ),
        SliverToBoxAdapter(
          child: Transform.translate(
            offset: const Offset(0, -22),
            child: Container(
              decoration: const BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.vertical(top: Radius.circular(26)),
              ),
              padding: const EdgeInsets.fromLTRB(22, 25, 22, 30),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  SizedBox(height: 8),
                  Center(
                    child: Container(
                      width: 62,
                      height: 4,
                      decoration: BoxDecoration(
                        color: const Color(0xFFE5E8E6),
                        borderRadius: BorderRadius.circular(4),
                      ),
                    ),
                  ),
                  const SizedBox(height: 17),
                  Text(
                    meal.name,
                    style: Theme.of(context).textTheme.headlineSmall?.copyWith(
                      fontSize: 23,
                      fontWeight: FontWeight.w700,
                      color: const Color(0xFF252A27),
                    ),
                  ),
                  const SizedBox(height: 7),
                  Text(
                    mealContext.isEmpty
                        ? 'A recipe from TheMealDB'
                        : mealContext,
                    style: const TextStyle(
                      color: Color(0xFF858A87),
                      fontSize: 12,
                    ),
                  ),
                  const SizedBox(height: 19),
                  Row(
                    children: [
                      const Icon(
                        Icons.checklist_rounded,
                        color: Color(0xFF109B70),
                        size: 18,
                      ),
                      const SizedBox(width: 6),
                      Text(
                        '${meal.ingredients.length} ingredients',
                        style: const TextStyle(
                          color: Color(0xFF777D79),
                          fontSize: 12,
                        ),
                      ),
                      if (meal.area.isNotEmpty) ...[
                        const SizedBox(width: 17),
                        const Icon(
                          Icons.public,
                          color: Color(0xFF109B70),
                          size: 17,
                        ),
                        const SizedBox(width: 5),
                        Text(
                          meal.area,
                          style: const TextStyle(
                            color: Colors.red,
                            fontSize: 12,
                          ),
                        ),
                      ],
                    ],
                  ),
                  const SizedBox(height: 25),
                  Text(
                    'Description',
                    style: Theme.of(context).textTheme.titleMedium?.copyWith(
                      fontWeight: FontWeight.w700,
                      color: const Color(0xFF252A27),
                    ),
                  ),
                  const SizedBox(height: 8),
                  Text(
                    meal.instructions.isEmpty
                        ? 'No description was provided for this recipe.'
                        : meal.instructions,
                    maxLines: 5,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(
                      color: Color(0xFF777D79),
                      height: 1.45,
                      fontSize: 12,
                    ),
                  ),
                  const SizedBox(height: 8),
                  Obx(() {
                    final alreadyCooked = activityController.cookedMeals.any(
                      (item) => item.id == meal.id,
                    );
                    return Align(
                      alignment: Alignment.centerRight,
                      child: TextButton.icon(
                        onPressed: alreadyCooked
                            ? null
                            : () => activityController.markCooked(meal),
                        icon: Icon(
                          alreadyCooked
                              ? Icons.check_circle_outline
                              : Icons.restaurant,
                          size: 17,
                        ),
                        label: Text(
                          alreadyCooked ? 'Added to Made It' : 'I made this',
                        ),
                      ),
                    );
                  }),
                  const SizedBox(height: 23),
                  Row(
                    children: [
                      Expanded(
                        child: Text(
                          'Ingredients',
                          style: Theme.of(context).textTheme.titleMedium
                              ?.copyWith(
                                fontWeight: FontWeight.w700,
                                color: const Color(0xFF252A27),
                              ),
                        ),
                      ),
                      Text(
                        '${meal.ingredients.length} items',
                        style: const TextStyle(
                          color: Color(0xFF858A87),
                          fontSize: 11,
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 9),
                  if (meal.ingredients.isEmpty)
                    const Text(
                      'No ingredients were provided.',
                      style: TextStyle(color: Color(0xFF858A87)),
                    )
                  else
                    ...meal.ingredients.map(
                      (ingredient) => Padding(
                        padding: const EdgeInsets.symmetric(vertical: 5),
                        child: Row(
                          children: [
                            Container(
                              width: 42,
                              height: 42,
                              decoration: BoxDecoration(
                                color: const Color(0xFFF7F4EF),
                                borderRadius: BorderRadius.circular(11),
                              ),
                              child: const Icon(
                                Icons.eco_outlined,
                                color: Color(0xFF9C876B),
                                size: 20,
                              ),
                            ),
                            const SizedBox(width: 11),
                            Expanded(
                              child: Text(
                                ingredient.name,
                                style: const TextStyle(
                                  color: Color(0xFF3B413D),
                                  fontSize: 12,
                                  fontWeight: FontWeight.w500,
                                ),
                              ),
                            ),
                            Text(
                              ingredient.measure,
                              style: const TextStyle(
                                color: Color(0xFF6D746F),
                                fontSize: 12,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                  const SizedBox(height: 23),
                  Text(
                    'Instructions',
                    style: Theme.of(context).textTheme.titleMedium?.copyWith(
                      fontWeight: FontWeight.w700,
                      color: const Color(0xFF252A27),
                    ),
                  ),
                  const SizedBox(height: 9),
                  Text(
                    meal.instructions.isEmpty
                        ? 'No cooking instructions were provided.'
                        : meal.instructions,
                    style: const TextStyle(
                      color: Color(0xFF777D79),
                      height: 1.55,
                      fontSize: 13,
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ],
    );
  }

  Future<void> _showVideoPopup(BuildContext context, Meal meal) {
    final videoUri = _youtubeUri(meal.youtubeUrl);
    return showDialog<void>(
      context: context,
      builder: (dialogContext) => Dialog(
        backgroundColor: Colors.white,
        insetPadding: const EdgeInsets.symmetric(horizontal: 24),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(22)),
        child: Stack(
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 16, 16, 20),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  ClipRRect(
                    borderRadius: BorderRadius.circular(15),
                    child: SizedBox(
                      height: 190,
                      width: double.infinity,
                      child: Stack(
                        fit: StackFit.expand,
                        children: [
                          FoodImage(
                            imageUrl: meal.imageUrl,
                            width: double.infinity,
                            height: 190,
                            borderRadius: 0,
                          ),
                          ColoredBox(
                            color: Colors.black.withValues(alpha: 0.22),
                            child: const Center(
                              child: Icon(
                                Icons.play_circle_fill,
                                color: Colors.white,
                                size: 58,
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                  const SizedBox(height: 16),
                  Text(
                    meal.name,
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                    style: Theme.of(dialogContext).textTheme.titleMedium
                        ?.copyWith(
                          color: const Color(0xFF252A27),
                          fontWeight: FontWeight.w700,
                        ),
                  ),
                  const SizedBox(height: 5),
                  Text(
                    videoUri == null
                        ? 'A YouTube video is not available for this recipe.'
                        : 'Watch the recipe video on YouTube.',
                    style: const TextStyle(
                      color: Color(0xFF858A87),
                      fontSize: 12,
                    ),
                  ),
                  const SizedBox(height: 14),
                  SizedBox(
                    width: double.infinity,
                    child: FilledButton.icon(
                      onPressed: videoUri == null
                          ? null
                          : () async {
                              Navigator.of(dialogContext).pop();
                              await _launchYoutube(videoUri);
                            },
                      style: FilledButton.styleFrom(
                        backgroundColor: const Color(0xFF109B70),
                        foregroundColor: Colors.white,
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(13),
                        ),
                      ),
                      icon: const Icon(Icons.ondemand_video_outlined),
                      label: const Text('Watch on YouTube'),
                    ),
                  ),
                ],
              ),
            ),
            Positioned(
              top: 21,
              right: 21,
              child: Material(
                color: Colors.white.withValues(alpha: 0.94),
                shape: const CircleBorder(),
                child: IconButton(
                  tooltip: 'Close video preview',
                  onPressed: () => Navigator.of(dialogContext).pop(),
                  icon: const Icon(Icons.close, color: Color(0xFF252A27)),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Uri? _youtubeUri(String url) {
    final uri = Uri.tryParse(url.trim());
    if (uri == null ||
        uri.scheme != 'https' ||
        !const {
          'youtube.com',
          'www.youtube.com',
          'm.youtube.com',
          'youtu.be',
        }.contains(uri.host.toLowerCase())) {
      return null;
    }
    return uri;
  }

  Future<void> _launchYoutube(Uri uri) async {
    try {
      final launched = await launchUrl(
        uri,
        mode: LaunchMode.externalApplication,
      );
      if (!launched) {
        Get.snackbar('Could not open YouTube', 'Please try again.');
      }
    } on PlatformException catch (error) {
      Get.snackbar(
        'Could not open YouTube',
        error.message ?? 'Please try again.',
      );
    }
  }
}
