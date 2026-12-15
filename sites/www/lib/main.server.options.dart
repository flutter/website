// dart format off
// ignore_for_file: type=lint

// GENERATED FILE, DO NOT MODIFY
// Generated with jaspr_builder

import 'package:jaspr/server.dart';
import 'package:flutter_website/src/components/common/carousel.dart'
    as _carousel;
import 'package:flutter_website/src/components/common/image_zoombox.dart'
    as _image_zoombox;
import 'package:flutter_website/src/components/common/newsletter_signup.dart'
    as _newsletter_signup;
import 'package:flutter_website/src/components/common/tabs.dart' as _tabs;
import 'package:flutter_website/src/components/flutterbench/flutterbench_interactive.dart'
    as _flutterbench_interactive;
import 'package:flutter_website/src/components/layout/header.dart' as _header;
import 'package:flutter_website/src/components/pages/consultants_cookie_snack.dart'
    as _consultants_cookie_snack;
import 'package:flutter_website/src/components/pages/consultants_grid.dart'
    as _consultants_grid;
import 'package:flutter_website/src/components/pages/events_grid.dart'
    as _events_grid;
import 'package:flutter_website/src/components/pages/flutter_create_countdown.dart'
    as _flutter_create_countdown;
import 'package:flutter_website/src/components/pages/flutter_create_signup.dart'
    as _flutter_create_signup;
import 'package:flutter_website/src/components/pages/games_adaptive_media.dart'
    as _games_adaptive_media;
import 'package:flutter_website/src/components/pages/showcase_grid.dart'
    as _showcase_grid;
import 'package:flutter_website/src/components/sections/why_flutter_ai_era_section.dart'
    as _why_flutter_ai_era_section;
import 'package:flutter_website/src/components/sections/why_flutter_cases_section.dart'
    as _why_flutter_cases_section;
import 'package:flutter_website/src/components/sections/why_flutter_code_shared_section.dart'
    as _why_flutter_code_shared_section;
import 'package:flutter_website/src/components/sections/why_flutter_features_section.dart'
    as _why_flutter_features_section;
import 'package:flutter_website/src/components/sections/why_flutter_hero_section.dart'
    as _why_flutter_hero_section;
import 'package:jaspr_content/components/file_tree.dart' as _file_tree;
import 'package:site_shared/components/blog/client/blog_categories.dart'
    as _blog_categories;
import 'package:site_shared/components/blog/client/share_button.dart'
    as _share_button;
import 'package:site_shared/components/common/client/back_to_top_button.dart'
    as _back_to_top_button;
import 'package:site_shared/components/common/client/collapse_button.dart'
    as _collapse_button;
import 'package:site_shared/components/common/client/simple_tooltip.dart'
    as _simple_tooltip;
import 'package:site_shared/components/dartpad/dartpad_injector.dart'
    as _dartpad_injector;
import 'package:site_shared/components/layout/theme_switcher.dart'
    as _theme_switcher;
import 'package:site_shared/src/components/search/site_search_dialog.dart'
    as _site_search_dialog;

/// Default [ServerOptions] for use with your Jaspr project.
///
/// Use this to initialize Jaspr **before** calling [runApp].
///
/// Example:
/// ```dart
/// import 'main.server.options.dart';
///
/// void main() {
///   Jaspr.initializeApp(
///     options: defaultServerOptions,
///   );
///
///   runApp(...);
/// }
/// ```
ServerOptions get defaultServerOptions => ServerOptions(
  clientId: 'main.client.dart.js',
  clients: {
    _carousel.Carousel: ClientTarget<_carousel.Carousel>(
      'carousel',
      params: __carouselCarousel,
    ),
    _image_zoombox.ImageZoombox: ClientTarget<_image_zoombox.ImageZoombox>(
      'image_zoombox',
    ),
    _newsletter_signup.NewsletterSignup:
        ClientTarget<_newsletter_signup.NewsletterSignup>('newsletter_signup'),
    _tabs.Tabs: ClientTarget<_tabs.Tabs>('tabs', params: __tabsTabs),
    _flutterbench_interactive.FlutterBenchInteractive:
        ClientTarget<_flutterbench_interactive.FlutterBenchInteractive>(
          'flutterbench_interactive',
          params: __flutterbench_interactiveFlutterBenchInteractive,
        ),
    _header.Header: ClientTarget<_header.Header>(
      'header',
      params: __headerHeader,
    ),
    _consultants_cookie_snack.ConsultantsCookieSnack:
        ClientTarget<_consultants_cookie_snack.ConsultantsCookieSnack>(
          'consultants_cookie_snack',
        ),
    _consultants_grid.ConsultantsGrid:
        ClientTarget<_consultants_grid.ConsultantsGrid>(
          'consultants_grid',
          params: __consultants_gridConsultantsGrid,
        ),
    _events_grid.EventsGrid: ClientTarget<_events_grid.EventsGrid>(
      'events_grid',
      params: __events_gridEventsGrid,
    ),
    _flutter_create_countdown.FlutterCreateCountdown:
        ClientTarget<_flutter_create_countdown.FlutterCreateCountdown>(
          'flutter_create_countdown',
        ),
    _flutter_create_signup.FlutterCreateSignup:
        ClientTarget<_flutter_create_signup.FlutterCreateSignup>(
          'flutter_create_signup',
          params: __flutter_create_signupFlutterCreateSignup,
        ),
    _games_adaptive_media.GamesAdaptiveMedia:
        ClientTarget<_games_adaptive_media.GamesAdaptiveMedia>(
          'games_adaptive_media',
          params: __games_adaptive_mediaGamesAdaptiveMedia,
        ),
    _showcase_grid.ShowcaseGrid: ClientTarget<_showcase_grid.ShowcaseGrid>(
      'showcase_grid',
      params: __showcase_gridShowcaseGrid,
    ),
    _why_flutter_ai_era_section.WhyFlutterAiEraSection:
        ClientTarget<_why_flutter_ai_era_section.WhyFlutterAiEraSection>(
          'why_flutter_ai_era_section',
          params: __why_flutter_ai_era_sectionWhyFlutterAiEraSection,
        ),
    _why_flutter_cases_section.WhyFlutterCasesSection:
        ClientTarget<_why_flutter_cases_section.WhyFlutterCasesSection>(
          'why_flutter_cases_section',
          params: __why_flutter_cases_sectionWhyFlutterCasesSection,
        ),
    _why_flutter_code_shared_section.WhyFlutterCodeSharedSection:
        ClientTarget<
          _why_flutter_code_shared_section.WhyFlutterCodeSharedSection
        >(
          'why_flutter_code_shared_section',
          params: __why_flutter_code_shared_sectionWhyFlutterCodeSharedSection,
        ),
    _why_flutter_features_section.WhyFlutterFeaturesSection:
        ClientTarget<_why_flutter_features_section.WhyFlutterFeaturesSection>(
          'why_flutter_features_section',
        ),
    _why_flutter_hero_section.WhyFlutterHeroSection:
        ClientTarget<_why_flutter_hero_section.WhyFlutterHeroSection>(
          'why_flutter_hero_section',
          params: __why_flutter_hero_sectionWhyFlutterHeroSection,
        ),
    _blog_categories.BlogCategories:
        ClientTarget<_blog_categories.BlogCategories>(
          'site_shared:blog_categories',
          params: __blog_categoriesBlogCategories,
        ),
    _share_button.ShareButton: ClientTarget<_share_button.ShareButton>(
      'site_shared:share_button',
      params: __share_buttonShareButton,
    ),
    _back_to_top_button.BackToTopButton:
        ClientTarget<_back_to_top_button.BackToTopButton>(
          'site_shared:back_to_top_button',
        ),
    _collapse_button.CollapseButton:
        ClientTarget<_collapse_button.CollapseButton>(
          'site_shared:collapse_button',
          params: __collapse_buttonCollapseButton,
        ),
    _simple_tooltip.SimpleTooltip: ClientTarget<_simple_tooltip.SimpleTooltip>(
      'site_shared:simple_tooltip',
      params: __simple_tooltipSimpleTooltip,
    ),
    _dartpad_injector.DartPadInjector:
        ClientTarget<_dartpad_injector.DartPadInjector>(
          'site_shared:dartpad_injector',
          params: __dartpad_injectorDartPadInjector,
        ),
    _theme_switcher.ThemeSwitcher: ClientTarget<_theme_switcher.ThemeSwitcher>(
      'site_shared:theme_switcher',
    ),
    _site_search_dialog.SiteSearchDialog:
        ClientTarget<_site_search_dialog.SiteSearchDialog>(
          'site_shared:site_search_dialog',
          params: __site_search_dialogSiteSearchDialog,
        ),
  },
  styles: () => [..._file_tree.FileTree.styles],
);

Map<String, Object?> __carouselCarousel(_carousel.Carousel c) => {
  'items': c.items,
  'prevBtn': c.prevBtn,
  'nextBtn': c.nextBtn,
};
Map<String, Object?> __tabsTabs(_tabs.Tabs c) => {
  'title': c.title,
  'header': c.header,
  'tabs': c.tabs.map((i) => i.encode()).toList(),
  'noSpy': c.noSpy,
};
Map<String, Object?> __flutterbench_interactiveFlutterBenchInteractive(
  _flutterbench_interactive.FlutterBenchInteractive c,
) => {
  'rawResultsJson': c.rawResultsJson,
  'rawDatasetJson': c.rawDatasetJson,
  'providerLogos': c.providerLogos,
};
Map<String, Object?> __headerHeader(_header.Header c) => {
  'contrastLogoSrc': c.contrastLogoSrc,
  'defaultLogoSrc': c.defaultLogoSrc,
  'darkLogoSrc': c.darkLogoSrc,
  'banner': c.banner,
  'pageUrl': c.pageUrl,
  'supportsDarkMode': c.supportsDarkMode,
};
Map<String, Object?> __consultants_gridConsultantsGrid(
  _consultants_grid.ConsultantsGrid c,
) => {'data': c.data, 'items': c.items};
Map<String, Object?> __events_gridEventsGrid(_events_grid.EventsGrid c) => {
  'data': c.data,
  'items': c.items,
  'past': c.past,
};
Map<String, Object?> __flutter_create_signupFlutterCreateSignup(
  _flutter_create_signup.FlutterCreateSignup c,
) => {'compact': c.compact};
Map<String, Object?> __games_adaptive_mediaGamesAdaptiveMedia(
  _games_adaptive_media.GamesAdaptiveMedia c,
) => {'mobileAssets': c.mobileAssets, 'desktopAssets': c.desktopAssets};
Map<String, Object?> __showcase_gridShowcaseGrid(
  _showcase_grid.ShowcaseGrid c,
) => {'data': c.data, 'items': c.items};
Map<String, Object?> __why_flutter_ai_era_sectionWhyFlutterAiEraSection(
  _why_flutter_ai_era_section.WhyFlutterAiEraSection c,
) => {'geminiSprite': c.geminiSprite};
Map<String, Object?> __why_flutter_cases_sectionWhyFlutterCasesSection(
  _why_flutter_cases_section.WhyFlutterCasesSection c,
) => {'media': c.media};
Map<String, Object?>
__why_flutter_code_shared_sectionWhyFlutterCodeSharedSection(
  _why_flutter_code_shared_section.WhyFlutterCodeSharedSection c,
) => {'laptopSprite': c.laptopSprite};
Map<String, Object?> __why_flutter_hero_sectionWhyFlutterHeroSection(
  _why_flutter_hero_section.WhyFlutterHeroSection c,
) => {
  'typingSprite': c.typingSprite,
  'screens': c.screens,
  'whitepaperUrl': c.whitepaperUrl,
  'flutterLogo': c.flutterLogo,
};
Map<String, Object?> __blog_categoriesBlogCategories(
  _blog_categories.BlogCategories c,
) => {'categories': c.categories.map((i) => i.toMap()).toList()};
Map<String, Object?> __share_buttonShareButton(_share_button.ShareButton c) => {
  'url': c.url,
  'title': c.title,
};
Map<String, Object?> __collapse_buttonCollapseButton(
  _collapse_button.CollapseButton c,
) => {'classes': c.classes, 'title': c.title};
Map<String, Object?> __simple_tooltipSimpleTooltip(
  _simple_tooltip.SimpleTooltip c,
) => {'target': c.target, 'content': c.content};
Map<String, Object?> __dartpad_injectorDartPadInjector(
  _dartpad_injector.DartPadInjector c,
) => {
  'archive': c.archive,
  'file': c.file,
  'source': c.source,
  'title': c.title,
  'height': c.height,
  'theme': c.theme,
};
Map<String, Object?> __site_search_dialogSiteSearchDialog(
  _site_search_dialog.SiteSearchDialog c,
) => {
  'bundlePath': c.bundlePath,
  'primaryBaseUrl': c.primaryBaseUrl,
  'primaryCrossSiteFilter': c.primaryCrossSiteFilter,
  'mergedIndexes': c.mergedIndexes,
  'triggerLabel': c.triggerLabel,
  'triggerAriaLabel': c.triggerAriaLabel,
  'placeholder': c.placeholder,
  'crossSiteToggleLabel': c.crossSiteToggleLabel,
  'crossSiteDescription': c.crossSiteDescription,
  'initialIncludeCrossSite': c.initialIncludeCrossSite,
  'allSitesSearchUrl': c.allSitesSearchUrl,
  'allSitesSearchLabel': c.allSitesSearchLabel,
  'devBuildCommand': c.devBuildCommand,
  'enableSlashShortcut': c.enableSlashShortcut,
  'openFromQueryParam': c.openFromQueryParam,
  'maxResults': c.maxResults,
  'visibleFilterKeys': c.visibleFilterKeys,
  'crossSiteVisibleFilterKeys': c.crossSiteVisibleFilterKeys,
};
