// Copyright 2026 The Flutter Authors. All rights reserved.
// Use of this source code is governed by a BSD-style license that can be
// found in the LICENSE file.

/// Shared CLI infrastructure and commands for Dart and Flutter websites.
library;

export 'package:excerpter/excerpter.dart'
    show
        BackReferenceReplaceTransform,
        RemoveTransform,
        SimpleReplaceTransform,
        Transform;

export 'src/commands/analyze_dart.dart' show AnalyzeDartCommand, analyzeDart;
export 'src/commands/build.dart' show BuildSiteCommand, buildSite;
export 'src/commands/check_all.dart' show CheckAllCommand;
export 'src/commands/check_link_references.dart'
    show
        CheckLinkReferencesCommand,
        findInvalidLinkReferences,
        findInvalidLinkReferencesInHtml;
export 'src/commands/check_links.dart' show CheckLinksCommand;
export 'src/commands/clean.dart' show CleanSiteCommand;
export 'src/commands/format_dart.dart' show FormatDartCommand, formatDart;
export 'src/commands/refresh_excerpts.dart' show RefreshExcerptsCommand;
export 'src/commands/serve.dart' show ServeSiteCommand;
export 'src/commands/test_dart.dart' show TestDartCommand, testsPassInDirectory;
export 'src/commands/verify_firebase_json.dart'
    show
        VerifyFirebaseJsonCommand,
        verifyFirebaseConfig,
        verifyFirebaseConfigFile;
export 'src/config.dart'
    show AnalyzeMode, DashSiteConfig, ExcerptConfig, SiteConfig;
export 'src/firebase.dart' show firebaseCliExecutable, validateFirebaseCli;
export 'src/runner.dart'
    show
        DashSiteCommandExtensions,
        DashSiteCommandRunner,
        runDashSite,
        siteOptionName;
export 'src/utils.dart'
    show
        ArgResultExtensions,
        findBuildOutputDirectory,
        findNestedDirectoriesWithPubspec,
        findRepoDirectoriesWithPubspec,
        groupEnd,
        groupStart,
        listHtmlFiles,
        nonEmpty,
        repositoryRoot,
        runPubGetIfNecessary,
        runningInCi,
        verifiedRepositoryRoot;
