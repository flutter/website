// dart format off
// ignore_for_file: type=lint

// GENERATED FILE, DO NOT MODIFY
// Generated with jaspr_builder

import 'package:jaspr/server.dart';
import 'package:docs_flutter_dev_site/src/components/common/client/download_latest_button.dart'
    as _download_latest_button;
import 'package:docs_flutter_dev_site/src/components/common/client/os_selector.dart'
    as _os_selector;
import 'package:docs_flutter_dev_site/src/components/layout/client/pagenav.dart'
    as _pagenav;
import 'package:docs_flutter_dev_site/src/components/pages/cuj/cuj_filters.dart'
    as _cuj_filters;
import 'package:docs_flutter_dev_site/src/components/pages/cuj/cuj_filters_sidebar.dart'
    as _cuj_filters_sidebar;
import 'package:docs_flutter_dev_site/src/components/pages/archive_table.dart'
    as _archive_table;
import 'package:docs_flutter_dev_site/src/components/pages/learning_resource_filters.dart'
    as _learning_resource_filters;
import 'package:docs_flutter_dev_site/src/components/pages/learning_resource_filters_sidebar.dart'
    as _learning_resource_filters_sidebar;
import 'package:jaspr_content/components/file_tree.dart' as _file_tree;
import 'package:site_shared/components/common/client/collapse_button.dart'
    as _collapse_button;
import 'package:site_shared/components/common/client/download_button.dart'
    as _download_button;
import 'package:site_shared/components/common/client/expandable.dart'
    as _expandable;
import 'package:site_shared/components/common/client/feedback.dart'
    as _feedback;
import 'package:site_shared/components/common/client/glossary_search_section.dart'
    as _glossary_search_section;
import 'package:site_shared/components/common/client/on_this_page_button.dart'
    as _on_this_page_button;
import 'package:site_shared/components/common/client/page_header_options.dart'
    as _page_header_options;
import 'package:site_shared/components/common/client/simple_tooltip.dart'
    as _simple_tooltip;
import 'package:site_shared/components/common/client/tabs.dart' as _tabs;
import 'package:site_shared/components/common/client/trigger.dart' as _trigger;
import 'package:site_shared/components/dartpad/dartpad_injector.dart'
    as _dartpad_injector;
import 'package:site_shared/components/layout/menu_toggle.dart' as _menu_toggle;
import 'package:site_shared/components/layout/site_switcher.dart'
    as _site_switcher;
import 'package:site_shared/components/layout/theme_switcher.dart'
    as _theme_switcher;
import 'package:site_shared/components/tutorial/client/quiz.dart' as _quiz;
import 'package:site_shared/components/tutorial/client/stepper.dart'
    as _stepper;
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
    _download_latest_button.DownloadLatestButton:
        ClientTarget<_download_latest_button.DownloadLatestButton>(
          'download_latest_button',
          params: __download_latest_buttonDownloadLatestButton,
        ),
    _os_selector.OsSelector: ClientTarget<_os_selector.OsSelector>(
      'os_selector',
    ),
    _pagenav.PageNav: ClientTarget<_pagenav.PageNav>(
      'pagenav',
      params: __pagenavPageNav,
    ),
    _archive_table.ArchiveTable: ClientTarget<_archive_table.ArchiveTable>(
      'archive_table',
      params: __archive_tableArchiveTable,
    ),
    _cuj_filters.CujFilters: ClientTarget<_cuj_filters.CujFilters>(
      'cuj_filters',
    ),
    _cuj_filters_sidebar.CujFiltersSidebar:
        ClientTarget<_cuj_filters_sidebar.CujFiltersSidebar>(
          'cuj_filters_sidebar',
          params: __cuj_filters_sidebarCujFiltersSidebar,
        ),
    _learning_resource_filters.LearningResourceFilters:
        ClientTarget<_learning_resource_filters.LearningResourceFilters>(
          'learning_resource_filters',
        ),
    _learning_resource_filters_sidebar.LearningResourceFiltersSidebar:
        ClientTarget<
          _learning_resource_filters_sidebar.LearningResourceFiltersSidebar
        >('learning_resource_filters_sidebar'),
    _collapse_button.CollapseButton:
        ClientTarget<_collapse_button.CollapseButton>(
          'site_shared:collapse_button',
          params: __collapse_buttonCollapseButton,
        ),
    _download_button.DownloadButton:
        ClientTarget<_download_button.DownloadButton>(
          'site_shared:download_button',
          params: __download_buttonDownloadButton,
        ),
    _expandable.Expandable: ClientTarget<_expandable.Expandable>(
      'site_shared:expandable',
      params: __expandableExpandable,
    ),
    _feedback.FeedbackComponent: ClientTarget<_feedback.FeedbackComponent>(
      'site_shared:feedback',
      params: __feedbackFeedbackComponent,
    ),
    _glossary_search_section.GlossarySearchSection:
        ClientTarget<_glossary_search_section.GlossarySearchSection>(
          'site_shared:glossary_search_section',
        ),
    _on_this_page_button.OnThisPageButton:
        ClientTarget<_on_this_page_button.OnThisPageButton>(
          'site_shared:on_this_page_button',
        ),
    _page_header_options.PageHeaderOptions:
        ClientTarget<_page_header_options.PageHeaderOptions>(
          'site_shared:page_header_options',
          params: __page_header_optionsPageHeaderOptions,
        ),
    _simple_tooltip.SimpleTooltip: ClientTarget<_simple_tooltip.SimpleTooltip>(
      'site_shared:simple_tooltip',
      params: __simple_tooltipSimpleTooltip,
    ),
    _tabs.InteractiveDashTabs: ClientTarget<_tabs.InteractiveDashTabs>(
      'site_shared:tabs',
      params: __tabsInteractiveDashTabs,
    ),
    _trigger.Trigger: ClientTarget<_trigger.Trigger>(
      'site_shared:trigger',
      params: __triggerTrigger,
    ),
    _dartpad_injector.DartPadInjector:
        ClientTarget<_dartpad_injector.DartPadInjector>(
          'site_shared:dartpad_injector',
          params: __dartpad_injectorDartPadInjector,
        ),
    _menu_toggle.MenuToggle: ClientTarget<_menu_toggle.MenuToggle>(
      'site_shared:menu_toggle',
    ),
    _site_switcher.SiteSwitcher: ClientTarget<_site_switcher.SiteSwitcher>(
      'site_shared:site_switcher',
      params: __site_switcherSiteSwitcher,
    ),
    _theme_switcher.ThemeSwitcher: ClientTarget<_theme_switcher.ThemeSwitcher>(
      'site_shared:theme_switcher',
    ),
    _quiz.InteractiveQuiz: ClientTarget<_quiz.InteractiveQuiz>(
      'site_shared:quiz',
      params: __quizInteractiveQuiz,
    ),
    _stepper.InteractiveStepper: ClientTarget<_stepper.InteractiveStepper>(
      'site_shared:stepper',
      params: __stepperInteractiveStepper,
    ),
    _site_search_dialog.SiteSearchDialog:
        ClientTarget<_site_search_dialog.SiteSearchDialog>(
          'site_shared:site_search_dialog',
          params: __site_search_dialogSiteSearchDialog,
        ),
  },
  styles: () => [..._file_tree.FileTree.styles],
);

Map<String, Object?> __download_latest_buttonDownloadLatestButton(
  _download_latest_button.DownloadLatestButton c,
) => {'os': c.os, 'arch': c.arch};
Map<String, Object?> __pagenavPageNav(_pagenav.PageNav c) => {
  'breadcrumbs': c.breadcrumbs,
  'pageNumber': c.pageNumber,
  'initialHeading': c.initialHeading,
  'content': c.content,
};
Map<String, Object?> __archive_tableArchiveTable(
  _archive_table.ArchiveTable c,
) => {'os': c.os, 'channel': c.channel};
Map<String, Object?> __cuj_filters_sidebarCujFiltersSidebar(
  _cuj_filters_sidebar.CujFiltersSidebar c,
) => {'showCoverageFilter': c.showCoverageFilter};
Map<String, Object?> __collapse_buttonCollapseButton(
  _collapse_button.CollapseButton c,
) => {'classes': c.classes, 'title': c.title};
Map<String, Object?> __download_buttonDownloadButton(
  _download_button.DownloadButton c,
) => {'name': c.name};
Map<String, Object?> __expandableExpandable(_expandable.Expandable c) => {
  'id': c.id,
  'initiallyExpanded': c.initiallyExpanded,
  'child': c.child,
};
Map<String, Object?> __feedbackFeedbackComponent(
  _feedback.FeedbackComponent c,
) => {'issueUrl': c.issueUrl};
Map<String, Object?> __page_header_optionsPageHeaderOptions(
  _page_header_options.PageHeaderOptions c,
) => {
  'title': c.title,
  'markdownUrl': c.markdownUrl,
  'sourceUrl': c.sourceUrl,
  'issueUrl': c.issueUrl,
};
Map<String, Object?> __simple_tooltipSimpleTooltip(
  _simple_tooltip.SimpleTooltip c,
) => {'target': c.target, 'content': c.content};
Map<String, Object?> __tabsInteractiveDashTabs(_tabs.InteractiveDashTabs c) => {
  'id': c.id,
  'tabs': c.tabs.map((i) => i.encode()).toList(),
  'saveKey': c.saveKey,
  'wrapped': c.wrapped,
};
Map<String, Object?> __triggerTrigger(_trigger.Trigger c) => {'child': c.child};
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
Map<String, Object?> __site_switcherSiteSwitcher(
  _site_switcher.SiteSwitcher c,
) => {'isFlutter': c.isFlutter};
Map<String, Object?> __quizInteractiveQuiz(_quiz.InteractiveQuiz c) => {
  'title': c.title,
  'questions': c.questions.map((i) => i.toJson()).toList(),
};
Map<String, Object?> __stepperInteractiveStepper(
  _stepper.InteractiveStepper c,
) => {
  'steps': c.steps.map((i) => i.encode()).toList(),
  'collapsible': c.collapsible,
  'showActions': c.showActions,
  'showFinish': c.showFinish,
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
