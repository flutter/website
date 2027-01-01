// Copyright 2026 The Flutter Authors. All rights reserved.
// Use of this source code is governed by a BSD-style license that can be
// found in the LICENSE file.

import 'dart:convert' show jsonEncode;

import 'package:jaspr/dom.dart';
import 'package:jaspr/jaspr.dart';
import 'package:jaspr_content/jaspr_content.dart';
import 'package:site_shared/components/common/button.dart';
import 'package:site_shared/components/common/card.dart';
import 'package:site_shared/components/common/client/trigger.dart';
import 'package:site_shared/components/common/icon.dart';
import 'package:site_shared/components/common/tags.dart';
import 'package:site_shared/material_symbols.dart';

import '../../../models/cuj_model.dart';
import 'cuj_filters.dart';
import 'cuj_filters_sidebar.dart';

/// Renders the filterable critical user journey catalog.
final class CujIndex extends StatelessComponent {
  const CujIndex({super.key});

  @override
  Component build(BuildContext context) {
    final cujData = context.page.data['cujs'] as List<Object?>;

    final cujs = <Cuj>[
      for (final cuj in cujData) Cuj.fromMap(cuj as Map<String, Object?>),
    ];

    return div(classes: 'filterable-index', [
      div(classes: 'left-col', [
        const CujFilters(),
        div(classes: 'card-list', id: 'all-cujs-list', [
          for (final cuj in cujs) _CujCard(cuj),
        ]),
      ]),
      CujFiltersSidebar(
        showCoverageFilter: cujs.any((cuj) => cuj.evaluatedTaskCount > 0),
      ),
    ]);
  }
}

/// An expandable card that summarizes a critical user journey and its tasks.
final class _CujCard extends StatelessComponent {
  const _CujCard(this.cuj);

  /// The critical user journey displayed by this card.
  final Cuj cuj;

  @override
  Component build(BuildContext context) {
    final cardId = cuj.elementId;
    final taskCount = cuj.tasks.length;

    // Expanding and collapsing is handled for every `.expandable-card`
    // by the `_setUpExpandableCards` global script.
    return Card.expandable(
      id: cardId,
      outlined: true,
      additionalClasses: 'cuj-card',
      initiallyExpanded: false,
      attributes: {
        'data-persona': cuj.persona.name,
        'data-goal': cuj.goal,
        'data-tasks': jsonEncode(cuj.tasks),
      },
      header: [
        div(classes: 'cuj-card-heading', [
          div(classes: 'cuj-card-tags', [
            Tag(
              cuj.persona.label,
              color: cuj.persona.tagColor,
              size: TagSize.small,
            ),
            if (cuj.evaluatedTaskCount case final evaluated when evaluated > 0)
              Tag(
                'Flutter Bench · $evaluated/$taskCount',
                icon: _evaluatedIcon,
                color: TagColor.green,
                size: TagSize.small,
                title:
                    '$evaluated of $taskCount '
                    '${taskCount == 1 ? 'task is' : 'tasks are'} '
                    'evaluated by Flutter Bench',
              ),
          ]),
          h2(classes: 'card-title', [.text(cuj.goal)]),
        ]),
        div(classes: 'card-header-buttons', [
          Button(
            href: '#$cardId',
            icon: MaterialSymbols.tag,
            classes: const ['share-button'],
            title: 'Link to journey',
            attributes: {
              'aria-label': 'Link to the "${cuj.goal}" journey',
            },
          ),
          Trigger(
            child: Button(
              icon: MaterialSymbols.keyboard_arrow_up,
              classes: const ['expand-button'],
              title: 'Expand or collapse tasks',
              attributes: {
                'aria-controls': '$cardId-content',
                'aria-label': 'Expand or collapse the tasks for "${cuj.goal}"',
              },
            ),
          ),
        ]),
      ],
      collapsedContent: [
        p(classes: 'cuj-task-count', [
          .text(taskCount == 1 ? '1 task' : '$taskCount tasks'),
        ]),
      ],
      expandedContent: [
        ul(classes: 'cuj-task-list', [
          for (final task in cuj.tasks)
            li(classes: task.isEvaluated ? 'evaluated' : null, [
              .text(task.task),
              if (task.isEvaluated)
                Icon(
                  _evaluatedIcon,
                  title:
                      'Evaluated by Flutter Bench: '
                      '${task.flutterbench.join(', ')}',
                ),
            ]),
        ]),
      ],
    );
  }
}

/// The Material Symbols icon that marks Flutter Bench coverage.
const IconData _evaluatedIcon = MaterialSymbols.check_circle;
