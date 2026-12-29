# Visual regression testing

Use `dart run dash_site visual-diff` to review visual changes to a site.
The command compares new screenshots with a saved set called the _baseline_.
It also checks for changes to page titles, canonical URLs, and `<meta>` tags.

To keep screenshots consistent between runs,
the command stops animations, shows the first frame of animated images,
and leaves a blank space in place of each video.

## Compare your changes with main

Run these commands from the repository root.
The examples use `--site=docs` for the documentation site.
For the marketing site, replace `--site=docs` with `--site=www`.
Each site has its own baseline.

1.  Create a baseline from your local `main` branch.
    The command builds the site in a temporary Git worktree,
    leaving your local changes in place.

    ```bash
    dart run dash_site --site=docs visual-diff --from=main
    ```

1.  Compare your working tree with the saved baseline.

    ```bash
    dart run dash_site --site=docs visual-diff
    ```

1.  In the report that opens in your browser, select a route and a viewport.
    Drag the **Swipe** slider to compare the screenshots,
    select **Diff mask** to highlight changed pixels,
    or select **Metadata** to compare the HTML metadata.
    Press `?` for keyboard shortcuts.

1.  To stop the review server, press `Control+C` in the terminal.

By default, both commands capture only a sample of the pages
in some large sections, such as the cookbook.
To compare an edited page outside the sample,
pass its path to `--route` in both commands.

You can repeat the comparison as you edit the site.
To include new changes from `main`, recreate the baseline.
To compare a different Git ref with the saved baseline,
pass `--branch` with the branch name, tag, or commit hash.

The command saves screenshots and `diff_manifest.json` in
`.visual-diff/docs/` or `.visual-diff/www/`.
To reopen a saved report without rebuilding the site, use `--serve`.

```bash
dart run dash_site --site=docs visual-diff --serve
```

## Choose which routes to compare

To check a specific page, pass its path to `--route`.
To check multiple pages, repeat the option or separate the paths with commas.

```bash
dart run dash_site --site=docs visual-diff --route=/reference/flutter-cli
```

Use the same paths when you create the baseline.
If the baseline lacks a screenshot for a route and viewport,
the report lists that screenshot as **Added**.

- To filter paths with a regular expression, use `--route-filter`.
- To cap the number of routes, use `--limit`.
- To retry routes that failed in the previous comparison, use `--retry-failed`.

### Configure route sampling

The [docs configuration][] and [www configuration][] set sampling limits
for sections with many similar pages.
To use a different YAML file, pass its path to `--config`.

For example, this configuration selects the first 10 cookbook paths
in alphabetical order and always includes the drawer recipe.

```yaml
routes:
  - pattern: "/cookbook/**"
    limit: 10
    sort: asc

include:
  - /cookbook/design/drawer
```

Each `pattern` is a glob.
Use `asc` or `desc` to sort matching paths before applying the limit.
To skip paths, list their glob patterns under `exclude`.
Paths in `include` bypass both exclusions and sampling limits.

Use `--all-routes` to ignore sampling limits while keeping exclusions.
Use `--route` to select paths directly and bypass the YAML rules.

[docs configuration]: ../../sites/docs/visual_diff.yaml
[www configuration]: ../../sites/www/visual_diff.yaml

## Update the baseline

By default, `--from` and `--current` replace the site's saved baseline.
Use `--current` to capture a new baseline from your working tree,
including uncommitted changes.

```bash
dart run dash_site --site=docs visual-diff --current
```

Both options also delete earlier comparison results
for the screenshots they replace.

To accept the screenshots you reviewed without capturing them again,
use `--update-baseline`.
By default, this copies all screenshots and page metadata
from the `current/` directory into the baseline.
To copy only the screenshots of selected pages,
specify their paths with `--route`.

```bash
dart run dash_site --site=docs visual-diff --update-baseline \
  --route=/reference/flutter-cli
```

With `--route`, metadata changes remain in the report.
To accept them, update the entire baseline by omitting `--route`.

Updating the baseline doesn't delete screenshots of removed pages.
To clear them, recreate the baseline with `--from` or `--current`.

## Choose a renderer

Use the same renderer and settings for the baseline and the comparison.
If a page's HTML and the site's CSS match the baseline,
the command can reuse the baseline screenshot.
Changes to JavaScript or images alone don't trigger a new capture.

By default, the command uses headless Chrome.
To specify the executable for the selected renderer,
pass its path to `--renderer-path`.

To use Obscura, download a build from [Obscura releases][]
that doesn't have `-no-render` in its name.
Then add the directory containing `obscura` and `obscura-worker` to your `PATH`.
Select Obscura for both runs:

```bash
dart run dash_site --site=docs visual-diff --from=main --renderer=obscura
dart run dash_site --site=docs visual-diff --renderer=obscura
```

Both renderers cache fonts in `.visual-diff/.font-cache/`.

[Obscura releases]: https://github.com/h4ckf0r0day/obscura/releases

## Adjust screenshot settings

- To capture one viewport, use `--viewport=desktop` or `--viewport=mobile`.
  By default, the command captures both desktop (1,280 CSS pixels wide)
  and mobile (375 CSS pixels wide) screenshots.
- To change the default height limit of 4,500 pixels, use `--max-height`.
  Set it to `0` to remove the limit.
- To run JavaScript during capture, pass `--javascript`.
- To change how many workers capture screenshots in parallel,
  use `--concurrency`.
  The default is 4.
- To change how many pixels must differ for a screenshot to count as changed,
  use `--min-diff-pixels`.
  The default is 50.

## Run a comparison in CI

To compare screenshots without opening the report, pass `--no-open`.
The command exits with code `1` if it detects visual or metadata changes,
added or removed screenshots, or capture failures.
It exits with code `0` if all comparisons pass.

To reuse an existing local site build, pass `--no-build`.
You can't combine it with `--from` or `--branch`,
which build the site in a temporary Git worktree.
To save the results in a different directory, pass its path to `--output-dir`
when you create the baseline and when you run the comparison.

For the full list of options, run `dart run dash_site visual-diff --help`.
