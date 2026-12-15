// dart format off
// ignore_for_file: type=lint

// GENERATED FILE, DO NOT MODIFY
// Generated with jaspr_builder

import 'package:jaspr/client.dart';

import 'package:flutter_website/src/components/common/carousel.dart'
    deferred as _carousel;
import 'package:flutter_website/src/components/common/image_zoombox.dart'
    deferred as _image_zoombox;
import 'package:flutter_website/src/components/common/newsletter_signup.dart'
    deferred as _newsletter_signup;
import 'package:flutter_website/src/components/common/tabs.dart'
    deferred as _tabs;
import 'package:flutter_website/src/components/flutterbench/flutterbench_interactive.dart'
    deferred as _flutterbench_interactive;
import 'package:flutter_website/src/components/layout/header.dart'
    deferred as _header;
import 'package:flutter_website/src/components/pages/consultants_cookie_snack.dart'
    deferred as _consultants_cookie_snack;
import 'package:flutter_website/src/components/pages/consultants_grid.dart'
    deferred as _consultants_grid;
import 'package:flutter_website/src/components/pages/events_grid.dart'
    deferred as _events_grid;
import 'package:flutter_website/src/components/pages/flutter_create_countdown.dart'
    deferred as _flutter_create_countdown;
import 'package:flutter_website/src/components/pages/flutter_create_signup.dart'
    deferred as _flutter_create_signup;
import 'package:flutter_website/src/components/pages/games_adaptive_media.dart'
    deferred as _games_adaptive_media;
import 'package:flutter_website/src/components/pages/showcase_grid.dart'
    deferred as _showcase_grid;
import 'package:flutter_website/src/components/sections/why_flutter_ai_era_section.dart'
    deferred as _why_flutter_ai_era_section;
import 'package:flutter_website/src/components/sections/why_flutter_cases_section.dart'
    deferred as _why_flutter_cases_section;
import 'package:flutter_website/src/components/sections/why_flutter_code_shared_section.dart'
    deferred as _why_flutter_code_shared_section;
import 'package:flutter_website/src/components/sections/why_flutter_features_section.dart'
    deferred as _why_flutter_features_section;
import 'package:flutter_website/src/components/sections/why_flutter_hero_section.dart'
    deferred as _why_flutter_hero_section;
import 'package:site_shared/components/blog/client/blog_categories.dart'
    deferred as _blog_categories;
import 'package:site_shared/components/blog/client/share_button.dart'
    deferred as _share_button;
import 'package:site_shared/components/common/client/back_to_top_button.dart'
    deferred as _back_to_top_button;
import 'package:site_shared/components/common/client/collapse_button.dart'
    deferred as _collapse_button;
import 'package:site_shared/components/common/client/simple_tooltip.dart'
    deferred as _simple_tooltip;
import 'package:site_shared/components/dartpad/dartpad_injector.dart'
    deferred as _dartpad_injector;
import 'package:site_shared/components/layout/theme_switcher.dart'
    deferred as _theme_switcher;
import 'package:site_shared/src/components/search/site_search_dialog.dart'
    deferred as _site_search_dialog;

/// Default [ClientOptions] for use with your Jaspr project.
///
/// Use this to initialize Jaspr **before** calling [runApp].
///
/// Example:
/// ```dart
/// import 'main.client.options.dart';
///
/// void main() {
///   Jaspr.initializeApp(
///     options: defaultClientOptions,
///   );
///
///   runApp(...);
/// }
/// ```
ClientOptions get defaultClientOptions => ClientOptions(clients: _$clients);

// A top-level function, so hot reload picks up added or removed clients.
Map<String, ClientLoader> _$clients() => {
  'carousel': ClientLoader(
    (p) => _carousel.Carousel(
      p
          .get<List<Object?>>('items')
          .cast<String>()
          .map((i) => p.mount(i))
          .toList(),
      prevBtn: p.mountOrNull(p.get<String?>('prevBtn')),
      nextBtn: p.mountOrNull(p.get<String?>('nextBtn')),
    ),
    loader: _carousel.loadLibrary,
    libraryId: kDebugMode
        ? 'package:flutter_website/src/components/common/carousel.dart'
        : null,
  ),
  'image_zoombox': ClientLoader(
    (p) => _image_zoombox.ImageZoombox(),
    loader: _image_zoombox.loadLibrary,
    libraryId: kDebugMode
        ? 'package:flutter_website/src/components/common/image_zoombox.dart'
        : null,
  ),
  'newsletter_signup': ClientLoader(
    (p) => _newsletter_signup.NewsletterSignup(),
    loader: _newsletter_signup.loadLibrary,
    libraryId: kDebugMode
        ? 'package:flutter_website/src/components/common/newsletter_signup.dart'
        : null,
  ),
  'tabs': ClientLoader(
    (p) => _tabs.Tabs(
      title: p.mountOrNull(p.get<String?>('title')),
      header: p.mountOrNull(p.get<String?>('header')),
      tabs: p
          .get<List<Object?>>('tabs')
          .cast<Map<String, Object?>>()
          .map((i) => _tabs.Tab.decode(i, p.mount))
          .toList(),
      noSpy: p.get<bool>('noSpy'),
    ),
    loader: _tabs.loadLibrary,
    libraryId: kDebugMode
        ? 'package:flutter_website/src/components/common/tabs.dart'
        : null,
  ),
  'flutterbench_interactive': ClientLoader(
    (p) => _flutterbench_interactive.FlutterBenchInteractive(
      rawResultsJson: p.get<Map<String, Object?>>('rawResultsJson'),
      rawDatasetJson: p.get<Map<String, Object?>>('rawDatasetJson'),
      providerLogos: p
          .get<Map<String, Object?>>('providerLogos')
          .cast<String, String>(),
    ),
    loader: _flutterbench_interactive.loadLibrary,
    libraryId: kDebugMode
        ? 'package:flutter_website/src/components/flutterbench/flutterbench_interactive.dart'
        : null,
  ),
  'header': ClientLoader(
    (p) => _header.Header(
      contrastLogoSrc: p.get<String>('contrastLogoSrc'),
      defaultLogoSrc: p.get<String>('defaultLogoSrc'),
      darkLogoSrc: p.get<String>('darkLogoSrc'),
      banner: p.mountOrNull(p.get<String?>('banner')),
      pageUrl: p.get<String>('pageUrl'),
      supportsDarkMode: p.get<bool>('supportsDarkMode'),
    ),
    loader: _header.loadLibrary,
    libraryId: kDebugMode
        ? 'package:flutter_website/src/components/layout/header.dart'
        : null,
  ),
  'consultants_cookie_snack': ClientLoader(
    (p) => _consultants_cookie_snack.ConsultantsCookieSnack(),
    loader: _consultants_cookie_snack.loadLibrary,
    libraryId: kDebugMode
        ? 'package:flutter_website/src/components/pages/consultants_cookie_snack.dart'
        : null,
  ),
  'consultants_grid': ClientLoader(
    (p) => _consultants_grid.ConsultantsGrid(
      data: p.get<List<Object?>>('data').cast<Map<String, Object?>>(),
      items: p
          .get<List<Object?>>('items')
          .cast<String>()
          .map((i) => p.mount(i))
          .toList(),
    ),
    loader: _consultants_grid.loadLibrary,
    libraryId: kDebugMode
        ? 'package:flutter_website/src/components/pages/consultants_grid.dart'
        : null,
  ),
  'events_grid': ClientLoader(
    (p) => _events_grid.EventsGrid(
      data: p.get<List<Object?>>('data').cast<Map<String, Object?>>(),
      items: p
          .get<List<Object?>>('items')
          .cast<String>()
          .map((i) => p.mount(i))
          .toList(),
      past: p.get<bool>('past'),
    ),
    loader: _events_grid.loadLibrary,
    libraryId: kDebugMode
        ? 'package:flutter_website/src/components/pages/events_grid.dart'
        : null,
  ),
  'flutter_create_countdown': ClientLoader(
    (p) => _flutter_create_countdown.FlutterCreateCountdown(),
    loader: _flutter_create_countdown.loadLibrary,
    libraryId: kDebugMode
        ? 'package:flutter_website/src/components/pages/flutter_create_countdown.dart'
        : null,
  ),
  'flutter_create_signup': ClientLoader(
    (p) => _flutter_create_signup.FlutterCreateSignup(
      compact: p.get<bool>('compact'),
    ),
    loader: _flutter_create_signup.loadLibrary,
    libraryId: kDebugMode
        ? 'package:flutter_website/src/components/pages/flutter_create_signup.dart'
        : null,
  ),
  'games_adaptive_media': ClientLoader(
    (p) => _games_adaptive_media.GamesAdaptiveMedia(
      mobileAssets: p
          .get<Map<String, Object?>>('mobileAssets')
          .cast<String, String>(),
      desktopAssets: p
          .get<Map<String, Object?>>('desktopAssets')
          .cast<String, String>(),
    ),
    loader: _games_adaptive_media.loadLibrary,
    libraryId: kDebugMode
        ? 'package:flutter_website/src/components/pages/games_adaptive_media.dart'
        : null,
  ),
  'showcase_grid': ClientLoader(
    (p) => _showcase_grid.ShowcaseGrid(
      data: p.get<List<Object?>>('data').cast<Map<String, Object?>>(),
      items: p
          .get<List<Object?>>('items')
          .cast<String>()
          .map((i) => p.mount(i))
          .toList(),
    ),
    loader: _showcase_grid.loadLibrary,
    libraryId: kDebugMode
        ? 'package:flutter_website/src/components/pages/showcase_grid.dart'
        : null,
  ),
  'why_flutter_ai_era_section': ClientLoader(
    (p) => _why_flutter_ai_era_section.WhyFlutterAiEraSection(
      geminiSprite: p.get<String>('geminiSprite'),
    ),
    loader: _why_flutter_ai_era_section.loadLibrary,
    libraryId: kDebugMode
        ? 'package:flutter_website/src/components/sections/why_flutter_ai_era_section.dart'
        : null,
  ),
  'why_flutter_cases_section': ClientLoader(
    (p) => _why_flutter_cases_section.WhyFlutterCasesSection(
      media: p.get<Map<String, Object?>>('media').cast<String, String>(),
    ),
    loader: _why_flutter_cases_section.loadLibrary,
    libraryId: kDebugMode
        ? 'package:flutter_website/src/components/sections/why_flutter_cases_section.dart'
        : null,
  ),
  'why_flutter_code_shared_section': ClientLoader(
    (p) => _why_flutter_code_shared_section.WhyFlutterCodeSharedSection(
      laptopSprite: p.get<String>('laptopSprite'),
    ),
    loader: _why_flutter_code_shared_section.loadLibrary,
    libraryId: kDebugMode
        ? 'package:flutter_website/src/components/sections/why_flutter_code_shared_section.dart'
        : null,
  ),
  'why_flutter_features_section': ClientLoader(
    (p) => _why_flutter_features_section.WhyFlutterFeaturesSection(),
    loader: _why_flutter_features_section.loadLibrary,
    libraryId: kDebugMode
        ? 'package:flutter_website/src/components/sections/why_flutter_features_section.dart'
        : null,
  ),
  'why_flutter_hero_section': ClientLoader(
    (p) => _why_flutter_hero_section.WhyFlutterHeroSection(
      typingSprite: p.get<String>('typingSprite'),
      screens: p.get<List<Object?>>('screens').cast<String>(),
      whitepaperUrl: p.get<String>('whitepaperUrl'),
      flutterLogo: p.get<String>('flutterLogo'),
    ),
    loader: _why_flutter_hero_section.loadLibrary,
    libraryId: kDebugMode
        ? 'package:flutter_website/src/components/sections/why_flutter_hero_section.dart'
        : null,
  ),
  'site_shared:blog_categories': ClientLoader(
    (p) => _blog_categories.BlogCategories(
      categories: p
          .get<List<Object?>>('categories')
          .cast<Map<String, Object?>>()
          .map((i) => _blog_categories.BlogCategory.fromMap(i))
          .toList(),
    ),
    loader: _blog_categories.loadLibrary,
    libraryId: kDebugMode
        ? 'package:site_shared/components/blog/client/blog_categories.dart'
        : null,
  ),
  'site_shared:share_button': ClientLoader(
    (p) => _share_button.ShareButton(
      url: p.get<String>('url'),
      title: p.get<String>('title'),
    ),
    loader: _share_button.loadLibrary,
    libraryId: kDebugMode
        ? 'package:site_shared/components/blog/client/share_button.dart'
        : null,
  ),
  'site_shared:back_to_top_button': ClientLoader(
    (p) => _back_to_top_button.BackToTopButton(),
    loader: _back_to_top_button.loadLibrary,
    libraryId: kDebugMode
        ? 'package:site_shared/components/common/client/back_to_top_button.dart'
        : null,
  ),
  'site_shared:collapse_button': ClientLoader(
    (p) => _collapse_button.CollapseButton(
      classes: p.get<List<Object?>>('classes').cast<String>(),
      title: p.get<String?>('title'),
    ),
    loader: _collapse_button.loadLibrary,
    libraryId: kDebugMode
        ? 'package:site_shared/components/common/client/collapse_button.dart'
        : null,
  ),
  'site_shared:simple_tooltip': ClientLoader(
    (p) => _simple_tooltip.SimpleTooltip(
      target: p.mount(p.get<String>('target')),
      content: p.mount(p.get<String>('content')),
    ),
    loader: _simple_tooltip.loadLibrary,
    libraryId: kDebugMode
        ? 'package:site_shared/components/common/client/simple_tooltip.dart'
        : null,
  ),
  'site_shared:dartpad_injector': ClientLoader(
    (p) => _dartpad_injector.DartPadInjector(
      archive: p.get<String>('archive'),
      file: p.get<String?>('file'),
      source: p.mount(p.get<String>('source')),
      title: p.get<String>('title'),
      height: p.get<int>('height'),
      theme: p.get<String?>('theme'),
    ),
    loader: _dartpad_injector.loadLibrary,
    libraryId: kDebugMode
        ? 'package:site_shared/components/dartpad/dartpad_injector.dart'
        : null,
  ),
  'site_shared:theme_switcher': ClientLoader(
    (p) => _theme_switcher.ThemeSwitcher(),
    loader: _theme_switcher.loadLibrary,
    libraryId: kDebugMode
        ? 'package:site_shared/components/layout/theme_switcher.dart'
        : null,
  ),
  'site_shared:site_search_dialog': ClientLoader(
    (p) => _site_search_dialog.SiteSearchDialog(
      bundlePath: p.get<String>('bundlePath'),
      primaryBaseUrl: p.get<String?>('primaryBaseUrl'),
      primaryCrossSiteFilter: p
          .get<Map<String, Object?>?>('primaryCrossSiteFilter')
          ?.cast<String, String>(),
      mergedIndexes: p
          .get<List<Object?>>('mergedIndexes')
          .cast<Map<String, Object?>>(),
      triggerLabel: p.get<String>('triggerLabel'),
      triggerAriaLabel: p.get<String>('triggerAriaLabel'),
      placeholder: p.get<String>('placeholder'),
      crossSiteToggleLabel: p.get<String?>('crossSiteToggleLabel'),
      crossSiteDescription: p.get<String?>('crossSiteDescription'),
      initialIncludeCrossSite: p.get<bool>('initialIncludeCrossSite'),
      allSitesSearchUrl: p.get<String?>('allSitesSearchUrl'),
      allSitesSearchLabel: p.get<String>('allSitesSearchLabel'),
      devBuildCommand: p.get<String>('devBuildCommand'),
      enableSlashShortcut: p.get<bool>('enableSlashShortcut'),
      openFromQueryParam: p.get<bool>('openFromQueryParam'),
      maxResults: p.get<int>('maxResults'),
      visibleFilterKeys: p
          .get<List<Object?>?>('visibleFilterKeys')
          ?.cast<String>(),
      crossSiteVisibleFilterKeys: p
          .get<List<Object?>?>('crossSiteVisibleFilterKeys')
          ?.cast<String>(),
    ),
    loader: _site_search_dialog.loadLibrary,
    libraryId: kDebugMode
        ? 'package:site_shared/src/components/search/site_search_dialog.dart'
        : null,
  ),
};
