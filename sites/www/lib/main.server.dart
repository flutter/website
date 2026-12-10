// Copyright 2026, the Flutter authors. All rights reserved.
// Use of this source code is governed by a BSD-style license that
// can be found in the LICENSE file.

import 'package:jaspr/server.dart';
import 'package:jaspr_content/components/file_tree.dart';
import 'package:jaspr_content/jaspr_content.dart';
import 'package:jaspr_content/theme.dart';
import 'package:markdown/markdown.dart' as md;
import 'package:site_shared/blog.dart';
import 'package:site_shared/components/blog/blog_index.dart';
import 'package:site_shared/components/common/fragment_target.dart';
import 'package:site_shared/components/common/ide_explorer/markdown_component.dart';
import 'package:site_shared/components/common/youtube_embed.dart';
import 'package:site_shared/components/utils/define_component.dart';
import 'package:site_shared/markdown.dart';
import 'package:site_shared/page_extensions.dart';
import 'package:site_shared/seo.dart';

import 'main.server.options.dart';
import 'src/components/common/dash_image.dart';
import 'src/components/common/image.dart';
import 'src/components/flutterbench/dataset_table.dart';
import 'src/components/flutterbench/effort_table.dart';
import 'src/components/flutterbench/methodology_cards.dart';
import 'src/components/flutterbench/metric_legend.dart';
import 'src/components/flutterbench/story_chapter.dart';
import 'src/components/flutterbench/task_spectrum.dart';
import 'src/extensions/same_page_link_extension.dart';
import 'src/layouts/blog_layout.dart';
import 'src/layouts/consultants_tos_layout.dart';
import 'src/layouts/default_layout.dart';
import 'src/layouts/flutterbench_layout.dart';
import 'src/layouts/showcase_story_layout.dart';
import 'src/loaders/blog_data_processor.dart';
import 'src/pages/ai_page.dart';
import 'src/pages/brand_page.dart';
import 'src/pages/community_page.dart';
import 'src/pages/consultants_page.dart';
import 'src/pages/culture_page.dart';
import 'src/pages/desktop_page.dart';
import 'src/pages/development_page.dart';
import 'src/pages/ecosystem_page.dart';
import 'src/pages/embedded_page.dart';
import 'src/pages/events_page.dart';
import 'src/pages/flip_page.dart';
import 'src/pages/flutter_create_page.dart';
import 'src/pages/flutterbench_page.dart';
import 'src/pages/games_page.dart';
import 'src/pages/google_integrations_page.dart';
import 'src/pages/home_page.dart';
import 'src/pages/ios_page.dart';
import 'src/pages/mobile_page.dart';
import 'src/pages/monetization_page.dart';
import 'src/pages/news_page.dart';
import 'src/pages/not_found_page.dart';
import 'src/pages/showcase_page.dart';
import 'src/pages/web_page.dart';
import 'src/pages/why_flutter_page.dart';
import 'src/utils/asset_utils.dart';

void main() {
  Jaspr.initializeApp(options: defaultServerOptions);

  final assetManager = AssetManager(
    directory: 'content',
    outputPrefix: 'assets',
    dataProperties: const {'page.coverImage.url', 'page.socialImage'},
    assetTransformers: [
      TrackingAssetTransformer(),
      const ResizingAssetTransformer(),
      const HashingAssetTransformer(),
    ],
  );

  ServerApp.addMiddleware(assetManager.middleware);

  runApp(
    ContentApp.custom(
      loaders: [
        FilesystemLoader('content', filterExtensions: {'.md'}),
        MemoryLoader(
          pages: [
            MemoryPage.builder(
              path: '404.html',
              keepSuffix: true,
              builder: (context) => const NotFoundPage(),
              initialData: {
                'page': {
                  'title': 'Not Found',
                  'slug': '404',
                  'bodyTags': 'interior notfound',
                  'description': 'Page not found.',
                  'sitemap': false,
                  'noindex': true,
                },
              },
            ),
          ],
        ),
      ],
      eagerlyLoadAllPages: true,
      configResolver: PageConfig.all(
        dataLoaders: [
          FilesystemDataLoader('content'),
          LastModifiedLoader(),
          const BlogPostDataProcessor(),
          assetManager.dataLoader,
        ],
        parsers: [
          const MarkdownParser(documentBuilder: _buildMarkdownDocument),
        ],
        extensions: [
          ShowcaseStoryExtension(),
          const HeaderIdDeduplicationExtension(),
          const TableOfContentsExtension(),
          const TableWrapperExtension(),
          const MermaidProcessor(),
          const CodeBlockProcessor(defaultTitle: 'Runnable Flutter example'),
          assetManager.pageExtension,
          const SamePageLinkExtension(),
        ],
        components: [
          defineComponent('HomePage', const HomePage()),
          defineComponent('DevelopmentPage', const DevelopmentPage()),
          defineComponent('MobilePage', const MobilePage()),
          defineComponent('IosPage', const IosPage()),
          defineComponent('WebPage', const WebPage()),
          defineComponent('DesktopPage', const DesktopPage()),
          defineComponent('EmbeddedPage', const EmbeddedPage()),
          defineComponent('AiPage', const AiPage()),
          defineComponent(
            'GoogleIntegrationsPage',
            const GoogleIntegrationsPage(),
          ),
          defineComponent('MonetizationPage', const MonetizationPage()),
          defineComponent('GamesPage', const GamesPage()),
          defineComponent('EcosystemPage', const EcosystemPage()),
          defineComponent('CommunityPage', const CommunityPage()),
          defineComponent('EventsPage', const EventsPage()),
          defineComponent('CulturePage', const CulturePage()),
          defineComponent('ConsultantsPage', const ConsultantsPage()),
          defineComponent('ShowcasePage', const ShowcasePage()),
          defineComponent('BrandPage', const BrandPage()),
          defineComponent('FlipPage', const FlipPage()),
          defineComponent('FlutterCreatePage', const FlutterCreatePage()),
          defineComponent('NewsPage', const NewsPage()),
          defineComponent('WhyFlutterPage', const WhyFlutterPage()),
          defineComponentWithChild(
            'FlutterBenchPage',
            FlutterBenchPage.fromAttrs,
          ),
          defineComponentWithChild('StoryChapter', StoryChapter.fromAttrs),
          defineComponentWithAttrs('DatasetTable', DatasetTable.fromAttrs),
          defineComponent('TaskSpectrum', const TaskSpectrum()),
          defineComponent('EffortTable', const EffortTable()),
          defineComponentWithChild(
            'ScoreDimensions',
            ScoreDimensions.fromAttrs,
          ),
          defineComponentWithChild('DimensionCard', DimensionCard.fromAttrs),
          defineComponentWithChild('AuditGrid', AuditGrid.fromAttrs),
          defineComponentWithChild('AuditOutcome', AuditOutcome.fromAttrs),
          defineComponentWithChild('ResultScale', ResultScale.fromAttrs),
          defineComponentWithChild('ScaleBand', ScaleBand.fromAttrs),
          defineComponentWithChild('MetricLegend', MetricLegend.fromAttrs),
          defineComponentWithChild(
            'MetricDefinition',
            MetricDefinition.fromAttrs,
          ),
          defineComponent('BlogIndex', const BlogIndex()),
          defineComponentWithAttrs('Image', Image.fromAttrs),

          const DashImage(),
          const YoutubeEmbed(),
          const FileTree(),
          const IdeExplorerMarkdownComponent(),
          const FragmentTargetMarkdownComponent(),
        ],
        layouts: [
          DefaultLayout(),
          ConsultantsTosLayout(),
          ShowcaseStoryLayout(),
          BlogIndexLayout(),
          BlogPostLayout(),
          FlutterBenchLayout(),
        ],
        theme: const ContentTheme.none(),
        secondaryOutputs: const [BlogAtomFeedOutput(), RobotsTxtOutput()],
      ),
    ),
  );
}

/// Builds the `package:markdown` document used to parse this site's content.
///
/// On top of the parser's default block syntaxes, also adds:
///
/// - [MermaidBlockSyntax] so `MermaidProcessor` has diagrams to transform.
/// - [AlertBlockSyntax] for `:::note`-style alerts.
md.Document _buildMarkdownDocument(Page page) => md.Document(
  blockSyntaxes: [
    ...MarkdownParser.defaultBlockSyntaxes,
    const MermaidBlockSyntax(),
    const AlertBlockSyntax(),
  ],
  extensionSet: md.ExtensionSet.gitHubWeb,
);
