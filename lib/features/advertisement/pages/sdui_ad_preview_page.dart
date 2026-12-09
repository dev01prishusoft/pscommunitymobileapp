import 'package:flutter/material.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:get/get.dart';
import 'package:pscommunitymobileapp/core/constants/app_router.dart';
import 'package:pscommunitymobileapp/core/localization/translation_keys.dart';
import '../models/sdui_ad_model.dart';
import '../services/sdui_ad_repository.dart';
import '../services/sdui_ad_service.dart';
import '../widgets/sdui_ad_renderer.dart';

/// Displays the paginated list of all SDUI advertisements from `/api/v1/member/advertisements/list`.
class SduiAdPreviewPage extends StatefulWidget {
  const SduiAdPreviewPage({super.key});

  @override
  State<SduiAdPreviewPage> createState() => _SduiAdPreviewPageState();
}

class _SduiAdPreviewPageState extends State<SduiAdPreviewPage> {
  static const int _pageSize = 20;

  final ScrollController _scrollController = ScrollController();
  final List<SduiAdModel> _ads = <SduiAdModel>[];

  bool _isLoading = true;
  bool _isMoreLoading = false;
  bool _hasMore = true;
  int _currentPage = 1;

  @override
  void initState() {
    super.initState();
    _scrollController.addListener(_onScroll);
    _fetchFirstPage();
  }

  @override
  void dispose() {
    _scrollController.dispose();
    super.dispose();
  }

  void _onScroll() {
    if (!_scrollController.hasClients || _isMoreLoading || !_hasMore) return;
    final pos = _scrollController.position;
    if (pos.pixels >= pos.maxScrollExtent - 200) {
      _fetchNextPage();
    }
  }

  Future<void> _fetchFirstPage() async {
    if (mounted) {
      setState(() {
        _isLoading = true;
        _currentPage = 1;
        _hasMore = true;
      });
    }

    if (!Get.isRegistered<SduiAdRepository>()) {
      if (mounted) {
        setState(() {
          _ads.clear();
          _isLoading = false;
          _hasMore = false;
        });
      }
      return;
    }

    final result = await Get.find<SduiAdRepository>().fetchAdvertisementList(
      page: 1,
      pageSize: _pageSize,
    );

    if (!mounted) return;
    setState(() {
      _ads
        ..clear()
        ..addAll(result.items);
      _hasMore =
          result.items.length >= _pageSize && _currentPage < result.totalPages;
      _isLoading = false;
    });
  }

  Future<void> _fetchNextPage() async {
    if (_isMoreLoading || !_hasMore || !Get.isRegistered<SduiAdRepository>()) {
      return;
    }
    setState(() {
      _isMoreLoading = true;
      _currentPage++;
    });

    final result = await Get.find<SduiAdRepository>().fetchAdvertisementList(
      page: _currentPage,
      pageSize: _pageSize,
    );

    if (!mounted) return;
    setState(() {
      if (result.items.isNotEmpty) {
        final existingIds = _ads.map((e) => e.adId).toSet();
        _ads.addAll(
          result.items.where((item) => !existingIds.contains(item.adId)),
        );
      }
      _hasMore =
          result.items.length >= _pageSize && _currentPage < result.totalPages;
      _isMoreLoading = false;
    });
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: Text(LK.advertisements.tr)),
      body: _isLoading
          ? const Center(child: CircularProgressIndicator())
          : _ads.isEmpty
          ? RefreshIndicator(
              onRefresh: () => Future.wait([
                _fetchFirstPage(),
                SduiAdService.refreshRouteIfRegistered(
                  AppRouter.advertisementList,
                ),
              ]),
              child: ListView(
                physics: const AlwaysScrollableScrollPhysics(),
                children: [
                  SizedBox(height: 180.h),
                  Center(
                    child: Text(
                      LK.noDataFound.tr,
                      style: TextStyle(
                        fontSize: 14.sp,
                        color: Colors.grey.shade600,
                      ),
                    ),
                  ),
                ],
              ),
            )
          : RefreshIndicator(
              onRefresh: () => Future.wait([
                _fetchFirstPage(),
                SduiAdService.refreshRouteIfRegistered(
                  AppRouter.advertisementList,
                ),
              ]),
              child: ListView.separated(
                controller: _scrollController,
                physics: const AlwaysScrollableScrollPhysics(),
                padding: EdgeInsets.symmetric(vertical: 10.h, horizontal: 14),
                itemCount: _ads.length + (_isMoreLoading ? 1 : 0),
                separatorBuilder: (_, __) => SizedBox(height: 6.h),
                itemBuilder: (context, index) {
                  if (index >= _ads.length) {
                    return Padding(
                      padding: EdgeInsets.symmetric(vertical: 16.h),
                      child: const Center(
                        child: CircularProgressIndicator(strokeWidth: 2),
                      ),
                    );
                  }
                  final ad = _ads[index];
                  return SduiAdRenderer(ad: ad);
                },
              ),
            ),
    );
  }
}
