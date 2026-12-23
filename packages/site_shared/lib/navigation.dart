// Copyright 2025 The Flutter Authors. All rights reserved.
// Use of this source code is governed by a BSD-style license that can be
// found in the LICENSE file.

/// Side navigation, page sequence navigation, and table-of-contents models and
/// components.
library;

export 'components/common/prev_next.dart' show PrevNext;
export 'components/layout/sidenav.dart' show DashSideNav, SideNavTopItem;
export 'src/models/page_navigation_model.dart'
    show
        GetPageNavigationData,
        PageNavigationData,
        PageNavigationEntry,
        TocNavigationData,
        TocNavigationEntry;
export 'src/models/sidenav_model.dart'
    show
        NavDivider,
        NavEntry,
        NavHeader,
        NavLink,
        NavSection,
        navEntriesFromData;
