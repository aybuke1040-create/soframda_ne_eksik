import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:google_mobile_ads/google_mobile_ads.dart';

/// A single anchored adaptive banner that can be reused between main tabs.
///
/// Production ad unit IDs can optionally be overridden at build time:
///
/// --dart-define=ADMOB_ANDROID_BANNER_ID=ca-app-pub-.../...
/// --dart-define=ADMOB_IOS_BANNER_ID=ca-app-pub-.../...
class AnchoredBannerAd extends StatefulWidget {
  const AnchoredBannerAd({
    required this.visible,
    super.key,
  });

  final bool visible;

  @override
  State<AnchoredBannerAd> createState() => _AnchoredBannerAdState();
}

class _AnchoredBannerAdState extends State<AnchoredBannerAd> {
  static const _androidProductionAdUnitId = String.fromEnvironment(
    'ADMOB_ANDROID_BANNER_ID',
    defaultValue: 'ca-app-pub-8020844869798583/9822223429',
  );
  static const _iosProductionAdUnitId = String.fromEnvironment(
    'ADMOB_IOS_BANNER_ID',
    defaultValue: 'ca-app-pub-8020844869798583/8259915655',
  );

  static const _androidTestAdUnitId = 'ca-app-pub-3940256099942544/9214589741';
  static const _iosTestAdUnitId = 'ca-app-pub-3940256099942544/2435281174';

  BannerAd? _bannerAd;
  AdSize? _adSize;
  bool _isLoaded = false;
  bool _loadFailed = false;
  int? _lastWidth;
  Orientation? _lastOrientation;
  int _loadGeneration = 0;

  String? get _adUnitId {
    if (kIsWeb) return null;

    switch (defaultTargetPlatform) {
      case TargetPlatform.android:
        if (kDebugMode) return _androidTestAdUnitId;
        if (_androidProductionAdUnitId.isNotEmpty) {
          return _androidProductionAdUnitId;
        }
        return null;
      case TargetPlatform.iOS:
        if (kDebugMode) return _iosTestAdUnitId;
        if (_iosProductionAdUnitId.isNotEmpty) {
          return _iosProductionAdUnitId;
        }
        return null;
      default:
        return null;
    }
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();

    if (_adUnitId == null) return;

    final mediaQuery = MediaQuery.of(context);
    final width = mediaQuery.size.width.truncate();
    final orientation = mediaQuery.orientation;

    if (width <= 0 ||
        (_lastWidth == width && _lastOrientation == orientation)) {
      return;
    }

    _lastWidth = width;
    _lastOrientation = orientation;
    unawaited(_loadAd(width));
  }

  Future<void> _loadAd(int width) async {
    final adUnitId = _adUnitId;
    if (adUnitId == null) return;

    final generation = ++_loadGeneration;
    final previousAd = _bannerAd;
    _bannerAd = null;
    _adSize = null;
    _isLoaded = false;
    _loadFailed = false;

    await previousAd?.dispose();

    final size = await AdSize.getLargeAnchoredAdaptiveBannerAdSize(width);
    if (!mounted || generation != _loadGeneration) return;

    if (size == null) {
      setState(() {
        _loadFailed = true;
      });
      return;
    }

    late final BannerAd bannerAd;
    bannerAd = BannerAd(
      adUnitId: adUnitId,
      size: size,
      request: const AdRequest(),
      listener: BannerAdListener(
        onAdLoaded: (ad) {
          if (!mounted ||
              generation != _loadGeneration ||
              !identical(ad, _bannerAd)) {
            unawaited(ad.dispose());
            return;
          }

          setState(() {
            _isLoaded = true;
          });
        },
        onAdFailedToLoad: (ad, error) {
          unawaited(ad.dispose());
          if (!mounted || generation != _loadGeneration) return;

          debugPrint('Anchored banner failed to load: $error');
          setState(() {
            _bannerAd = null;
            _loadFailed = true;
          });
        },
      ),
    );

    setState(() {
      _adSize = size;
      _bannerAd = bannerAd;
    });
    await bannerAd.load();
  }

  @override
  Widget build(BuildContext context) {
    if (!widget.visible || _adUnitId == null || _loadFailed) {
      return const SizedBox.shrink();
    }

    final size = _adSize;
    final reservedHeight = (size?.height ?? AdSize.banner.height).toDouble();

    return ColoredBox(
      color: Theme.of(context).colorScheme.surface,
      child: SizedBox(
        width: double.infinity,
        height: reservedHeight,
        child: Center(
          child: _isLoaded && _bannerAd != null && size != null
              ? SizedBox(
                  width: size.width.toDouble(),
                  height: size.height.toDouble(),
                  child: AdWidget(ad: _bannerAd!),
                )
              : const SizedBox.shrink(),
        ),
      ),
    );
  }

  @override
  void dispose() {
    _loadGeneration++;
    unawaited(_bannerAd?.dispose());
    super.dispose();
  }
}
