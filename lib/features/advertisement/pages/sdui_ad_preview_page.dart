import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:get/get.dart';
import 'package:pscommunitymobileapp/core/constants/app_router.dart';
import '../models/sdui_ad_model.dart';
import '../services/sdui_ad_service.dart';
import '../services/sdui_payload_normalizer.dart';
import '../widgets/sdui_ad_renderer.dart';

/// Interactive Atomic SDUI Ad Preview & Playground Page.
/// Loads all JSON widget trees from `assets/config/sdui_ads_mock.json`,
/// lets you edit any JSON tree (move buttons up/down, swap left/right, etc.),
/// and inject it onto any live screen placement.
class SduiAdPreviewPage extends StatefulWidget {
  const SduiAdPreviewPage({super.key});

  @override
  State<SduiAdPreviewPage> createState() => _SduiAdPreviewPageState();
}

class _SduiAdPreviewPageState extends State<SduiAdPreviewPage> {
  List<SduiAdModel> _samples = const [];
  final TextEditingController _jsonController = TextEditingController();
  final TextEditingController _placementController =
      TextEditingController(text: 'home-top');
  SduiAdModel? _customAd;
  String? _jsonError;

  @override
  void initState() {
    super.initState();
    _loadLiveSamples();
  }

  Future<void> _loadLiveSamples() async {
    await SduiAdService.to.fetchAdsForPlacement(
      _placementController.text.trim(),
      forceRefresh: true,
    );
    if (!mounted) return;
    final live =
        SduiAdService.to.getAdsForPlacement(_placementController.text.trim());
    setState(() {
      _samples = live;
      if (live.isNotEmpty) {
        _jsonController.text =
            const JsonEncoder.withIndent('  ').convert(live.first.rawJson);
      }
    });
  }

  @override
  void dispose() {
    _jsonController.dispose();
    _placementController.dispose();
    super.dispose();
  }

  void _parseCustomJson() {
    try {
      final decoded = jsonDecode(_jsonController.text) as Map<String, dynamic>;
      final model = SduiPayloadNormalizer.normalizeSingleAd(decoded);
      setState(() {
        _customAd = model;
        _jsonError = null;
      });
    } catch (e) {
      setState(() {
        _jsonError = 'Invalid JSON: $e';
      });
    }
  }

  void _injectPreview(SduiAdModel ad) {
    final placement = _placementController.text.trim().isEmpty
        ? ad.placementCode
        : _placementController.text.trim();
    SduiAdService.to.setPreviewOverride(placement, ad);
    Get.snackbar(
      'Preview Injected',
      'Showing "${ad.adId}" on placement "$placement"',
      snackPosition: SnackPosition.BOTTOM,
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Atomic SDUI Ad Preview'),
        actions: [
          TextButton(
            onPressed: () {
              SduiAdService.to.clearAllPreviews();
              Get.snackbar(
                'Cleared',
                'All screen preview overrides removed.',
                snackPosition: SnackPosition.BOTTOM,
              );
            },
            child: const Text('Clear All'),
          ),
        ],
      ),
      body: ListView(
        padding: EdgeInsets.symmetric(vertical: 12.h),
        children: [
          Padding(
            padding: EdgeInsets.symmetric(horizontal: 16.w),
            child: Row(
              children: [
                Expanded(
                  child: TextField(
                    controller: _placementController,
                    decoration: const InputDecoration(
                      labelText: 'Target Placement Code',
                      hintText: 'e.g. home-top, home-feed, events-top',
                      border: OutlineInputBorder(),
                      isDense: true,
                    ),
                  ),
                ),
                SizedBox(width: 8.w),
                ElevatedButton(
                  onPressed: () => Get.toNamed<void>(AppRouter.home),
                  child: const Text('Open Home'),
                ),
              ],
            ),
          ),
          SizedBox(height: 16.h),
          Padding(
            padding: EdgeInsets.symmetric(horizontal: 16.w),
            child: Text(
              'Live API SDUI Ads (designJson.phone)',
              style: TextStyle(fontSize: 15.sp, fontWeight: FontWeight.w700),
            ),
          ),
          SizedBox(height: 8.h),
          ..._samples.map((ad) {
            return Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Padding(
                  padding: EdgeInsets.symmetric(horizontal: 16.w, vertical: 4.h),
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Text(
                        '${ad.adId} (${ad.placementCode})',
                        style: TextStyle(
                          fontSize: 12.sp,
                          fontWeight: FontWeight.w600,
                          color: Colors.grey.shade700,
                        ),
                      ),
                      Row(
                        children: [
                          TextButton(
                            onPressed: () {
                              _jsonController.text =
                                  const JsonEncoder.withIndent('  ')
                                      .convert(ad.rawJson);
                              _parseCustomJson();
                            },
                            child: const Text('Edit JSON'),
                          ),
                          TextButton(
                            onPressed: () => _injectPreview(ad),
                            child: const Text('Inject'),
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
                SduiAdRenderer(ad: ad),
                SizedBox(height: 12.h),
              ],
            );
          }),
          Divider(height: 32.h),
          Padding(
            padding: EdgeInsets.symmetric(horizontal: 16.w),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Live Atomic JSON Tree Tester',
                  style: TextStyle(fontSize: 16.sp, fontWeight: FontWeight.w700),
                ),
                SizedBox(height: 8.h),
                TextField(
                  controller: _jsonController,
                  maxLines: 10,
                  style: TextStyle(fontSize: 11.sp, fontFamily: 'monospace'),
                  decoration: const InputDecoration(
                    border: OutlineInputBorder(),
                    hintText: 'Paste Atomic SDUI Ad JSON here...',
                  ),
                ),
                if (_jsonError != null) ...[
                  SizedBox(height: 6.h),
                  Text(
                    _jsonError!,
                    style: TextStyle(color: Colors.red, fontSize: 12.sp),
                  ),
                ],
                SizedBox(height: 8.h),
                Row(
                  children: [
                    ElevatedButton(
                      onPressed: _parseCustomJson,
                      child: const Text('Render JSON'),
                    ),
                    SizedBox(width: 10.w),
                    if (_customAd != null)
                      OutlinedButton(
                        onPressed: () => _injectPreview(_customAd!),
                        child: const Text('Inject Custom Ad'),
                      ),
                  ],
                ),
                if (_customAd != null) ...[
                  SizedBox(height: 12.h),
                  SduiAdRenderer(ad: _customAd!),
                ],
              ],
            ),
          ),
        ],
      ),
    );
  }
}
