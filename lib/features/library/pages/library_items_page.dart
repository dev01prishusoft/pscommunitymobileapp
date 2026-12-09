import 'package:flutter/material.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:get/get.dart';
import 'package:pscommunitymobileapp/core/localization/translation_keys.dart';
import 'package:pscommunitymobileapp/core/theme/app_theme.dart';
import 'package:pscommunitymobileapp/core/widgets/app_state_view.dart';
import 'package:pscommunitymobileapp/core/widgets/library_item_card.dart';
import 'package:pscommunitymobileapp/core/widgets/library_search_bar.dart';
import 'package:pscommunitymobileapp/core/constants/app_router.dart';
import 'package:pscommunitymobileapp/features/advertisement/services/sdui_ad_service.dart';
import 'package:pscommunitymobileapp/features/advertisement/widgets/sdui_ad_scaffold.dart';
import 'package:pscommunitymobileapp/features/library/controllers/library_controller.dart';

class LibraryItemsPage extends StatelessWidget {
  const LibraryItemsPage({super.key});

  @override
  Widget build(BuildContext context) {
    final controller = Get.find<LibraryController>();

    return Obx(() {
      final category = controller.selectedCategory.value;
      final categoryTitle =
          category?.name ?? LK.library_items_fallback_title.tr;
      final items = controller.sortedItems;

      return SduiAdScaffold(
        route: AppRouter.libraryItems,
        disableTopAd: true,
        disableBottomAd: true,
        backgroundColor: AppColors.sfBackground,
        appBar: AppBar(title: Text(categoryTitle)),
        body: RefreshIndicator(
          color: AppColors.primary,
          onRefresh: () => Future.wait([
            controller.loadCategoryItems(isRefresh: true),
            SduiAdService.refreshRouteIfRegistered(AppRouter.libraryItems),
          ]),
          child: Column(
            children: [
              // Search Bar Header
              Padding(
                padding: EdgeInsets.fromLTRB(16.w, 14.h, 16.w, 10.h),
                child: LibrarySearchBar(
                  controller: controller.itemSearchController,
                  hintText: LK.library_search_items_hint.tr,
                  onChanged: controller.onItemSearchChanged,
                  onClear: () {
                    controller.itemSearchController.clear();
                    controller.onItemSearchChanged('');
                  },
                ),
              ),

              // Items List with pagination
              Expanded(
                child: AppStateView(
                  state: controller.itemsState.value,
                  errorMessage: controller.itemErrorMessage.value,
                  onRetry: () => controller.loadCategoryItems(isRefresh: true),
                  emptyIcon: Icons.menu_book_rounded,
                  emptyMessage: LK.library_no_items_found.tr,
                  child: ListView.separated(
                    controller: controller.itemScrollController,
                    physics: const AlwaysScrollableScrollPhysics(),
                    padding: EdgeInsets.symmetric(
                      horizontal: 16.w,
                      vertical: 6.h,
                    ),
                    itemCount:
                        items.length +
                        (controller.isNextPageLoading.value ||
                                controller.hasPageError.value
                            ? 1
                            : 0),
                    separatorBuilder: (context, index) {
                      return SduiAdSeparator(
                        route: AppRouter.libraryItems,
                        placementCode: 'library-detail',
                        interval: 2,
                        allowAnyEnabledSlot: true,
                        ignorePositionFilter: true,
                        index: index,
                        regularSeparator: SizedBox(height: 6.h),
                      );
                    },
                    itemBuilder: (context, index) {
                      if (index == items.length) {
                        if (controller.hasPageError.value) {
                          return Padding(
                            padding: EdgeInsets.symmetric(vertical: 16.h),
                            child: Center(
                              child: TextButton.icon(
                                onPressed: controller.loadNextPage,
                                icon: const Icon(Icons.refresh_rounded),
                                label: Text(LK.library_failed_to_load_more.tr),
                              ),
                            ),
                          );
                        }
                        return Padding(
                          padding: EdgeInsets.symmetric(vertical: 16.h),
                          child: Center(
                            child: SizedBox(
                              width: 24.r,
                              height: 24.r,
                              child: CircularProgressIndicator(
                                strokeWidth: 2.5,
                                color: AppColors.primary,
                              ),
                            ),
                          ),
                        );
                      }

                      final item = items[index];
                      return LibraryItemCard(
                        item: item,
                        onTap: () => controller.openItem(item),
                      );
                    },
                  ),
                ),
              ),
            ],
          ),
        ),
      );
    });
  }
}
