// Copyright 2026, the Flutter authors. All rights reserved.
// Use of this source code is governed by a BSD-style license that
// can be found in the LICENSE file.

import 'package:jaspr/dom.dart';
import 'package:jaspr/jaspr.dart';

/// The controls bar above the leaderboard,
/// with the agent and model filters.
class BenchControls extends StatelessComponent {
  const BenchControls({
    required this.selectedAgent,
    required this.selectedModel,
    required this.availableAgents,
    required this.availableModels,
    required this.onAgentChanged,
    required this.onModelChanged,
    required this.onClearFilters,
    this.agentLabel,
    this.snapshotLabel,
    super.key,
  });

  /// The selected agent, or `null` to show all agents.
  final String? selectedAgent;

  /// The selected model, or `null` to show all models.
  final String? selectedModel;

  /// The agents to choose from, in display order.
  final List<String> availableAgents;

  /// The label shown for each agent option, if it differs from the value.
  final String Function(String agent)? agentLabel;

  /// The models to choose from, in display order.
  final List<String> availableModels;

  /// Called with the newly selected agent, or `null` for all agents.
  final ValueChanged<String?> onAgentChanged;

  /// Called with the newly selected model, or `null` for all models.
  final ValueChanged<String?> onModelChanged;

  /// Called when the user clears both filters.
  final VoidCallback onClearFilters;

  /// The results snapshot and toolchain, shown at the end of the bar.
  final String? snapshotLabel;

  @override
  Component build(BuildContext context) {
    final hasActiveFilter = selectedAgent != null || selectedModel != null;

    return div(classes: 'bench-controls-bar', [
      div(classes: 'bench-filters-left', [
        _filter(
          id: 'bench-filter-agent',
          labelText: 'Agent:',
          allLabel: 'All Agents',
          options: availableAgents,
          optionLabel: agentLabel,
          selected: selectedAgent,
          onChanged: onAgentChanged,
        ),
        _filter(
          id: 'bench-filter-model',
          labelText: 'Model:',
          allLabel: 'All Models',
          options: availableModels,
          selected: selectedModel,
          onChanged: onModelChanged,
        ),
        if (hasActiveFilter)
          button(
            classes: 'bench-clear-btn',
            type: .button,
            onClick: onClearFilters,
            const [.text('✕ Clear filters')],
          ),
      ]),
      if (snapshotLabel case final snapshotLabel?)
        p(classes: 'bench-snapshot-meta', [.text(snapshotLabel)]),
    ]);
  }

  /// A labeled dropdown that selects one of [options],
  /// or all of them with the empty [allLabel] option.
  static Component _filter({
    required String id,
    required String labelText,
    required String allLabel,
    required List<String> options,
    required String? selected,
    required ValueChanged<String?> onChanged,
    String Function(String value)? optionLabel,
  }) {
    return div(classes: 'bench-filter-group', [
      label(
        classes: 'filter-label',
        attributes: {'for': id},
        [.text(labelText)],
      ),
      select(
        id: id,
        onChange: (values) {
          final value = values.firstOrNull ?? '';
          onChanged(value.isEmpty ? null : value);
        },
        [
          option(value: '', selected: selected == null, [.text(allLabel)]),
          for (final value in options)
            option(value: value, selected: selected == value, [
              .text(optionLabel?.call(value) ?? value),
            ]),
        ],
      ),
    ]);
  }
}
