# Adopt the template in an existing app

From the template clone, pass the path of the Flutter project that contains
your `pubspec.yaml` and `lib/`. Use Dart 3.10.4 or newer.

```shell
dart tool/adopt.dart "../my_flutter_app"
```

Quote paths containing spaces. On Windows, a path such as
`"C:\src\my_flutter_app"` works from PowerShell. Add `--offline` when the tool
dependencies are already in your Dart pub cache.

The installer writes an isolated `.flutter_template/` package. It leaves the
app's manifest and lockfile, source, platform files, RPS commands, and CI in
place. The first install snapshots the existing comment and rule findings.
Rerunning the installer preserves your settings and baselines.

## Run the tools from your app

| Command | What it does |
|---|---|
| `dart .flutter_template/run.dart lint` | Run the comment and Dart rule checks. |
| `dart .flutter_template/run.dart rules --rule no_globals` | Run a single rule. |
| `dart .flutter_template/run.dart comments --prune` | Retire allowances for deleted comments. |
| `dart .flutter_template/run.dart rules --prune` | Retire allowances for fixed rule findings. |
| `dart .flutter_template/run.dart gen:changed` | Run your app's configured Build Runner when its inputs change. Add `--dry-run` to inspect the changes. |

Switch checks on or off in `.flutter_template/lint_rules.json`. See the
[rule reference](LINTING.md) for IDs and scope. Commit `.flutter_template/`
with its lockfile and baselines. The nested `.dart_tool/` is ignored and the
launcher recreates it on the first run after checkout.

To enforce the same rules in CI, add
`dart .flutter_template/run.dart lint` after your existing dependency setup.
For a pull request check that also rejects baseline growth, pass
`--base <base-commit>` to the lint command and make sure CI has fetched that
commit.

## Adopt runtime patterns gradually

For a new or actively changing feature, apply the template's
[layer boundaries](../RULES.md#1-architecture) around that feature. Put the
repository contract and use cases in domain, the implementation in data,
and the BLoC and widgets in presentation. Register the feature through your
existing dependency injection and routing.

The [example feature](../lib/features/example/) shows one complete slice.
The [feature brick](../bricks/feature_brick/README.md) builds on the template's
shared pagination, storage, localization, and routing. To evaluate that
scaffold, generate it in a separate template project first and bring over
only the pieces your app is ready to use. Firebase, notifications, permissions,
and release workflows stay under your app's existing setup until you migrate
them explicitly.
