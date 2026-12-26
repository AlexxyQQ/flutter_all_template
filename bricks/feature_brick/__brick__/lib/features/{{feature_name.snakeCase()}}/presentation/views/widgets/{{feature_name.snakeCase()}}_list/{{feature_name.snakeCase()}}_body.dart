import 'dart:async';

import 'package:easy_localization/easy_localization.dart';
import 'package:material_ui/material_ui.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../../../../config/constants/gen/locale_keys.g.dart';
import '../../../../../../core/generic/presentation/bloc/bloc_exports.dart';
import '../../../bloc/{{feature_name.snakeCase()}}_list_bloc.dart';
import '{{feature_name.snakeCase()}}_tile.dart';

class {{feature_name.pascalCase()}}Body extends StatelessWidget {
  const {{feature_name.pascalCase()}}Body({required this.state, super.key});

  final {{feature_name.pascalCase()}}ListState state;

  @override
  Widget build(BuildContext context) {
    final bloc = context.read<{{feature_name.pascalCase()}}ListBloc>();
    Localizations.localeOf(context);
    if (state.showInitialLoader) {
      return Center(
        child: CircularProgressIndicator(
          key: const Key('{{feature_name.snakeCase()}}_loader'),
          semanticsLabel: LocaleKeys.common_words_loading.tr(),
        ),
      );
    }
    if (state.showBlockingError || state.isEmpty) {
      return Center(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(16),
          child: Semantics(
            liveRegion: true,
            child: !state.showBlockingError
            ? Text(
                LocaleKeys.common_errors_noDataFound.tr(),
                key: const Key('{{feature_name.snakeCase()}}_empty'),
              )
            : Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text(state.failureMessage!, key: const Key('{{feature_name.snakeCase()}}_error')),
                  const SizedBox(height: 12),
                  Semantics(
                    identifier: '{{feature_name.snakeCase()}}_retry_button',
                    child: ElevatedButton(
                      key: const Key('{{feature_name.snakeCase()}}_retry_button'),
                      onPressed: () => bloc.add(const PagedListRefreshed()),
                      child: Text(LocaleKeys.common_words_retry.tr()),
                    ),
                  ),
                ],
              ),
          ),
        ),
      );
    }

    return RefreshIndicator(
      onRefresh: () {
        final completion = Completer<void>();
        bloc.add(PagedListRefreshed(completion: completion));
        return completion.future;
      },
      child: ListView.builder(
        key: const Key('{{feature_name.snakeCase()}}_list'),
        {{#include_create}}padding: const EdgeInsets.only(bottom: 88),{{/include_create}}
        physics: const AlwaysScrollableScrollPhysics(),
        itemCount: state.items.length + (state.hasMore ? 1 : 0),
        itemBuilder: (context, index) {
          if (index == state.items.length) {
            return Semantics(
              identifier: '{{feature_name.snakeCase()}}_load_more_button',
              child: TextButton(
              key: const Key('{{feature_name.snakeCase()}}_load_more_button'),
              onPressed: state.canLoadMore
                  ? () => bloc.add(const PagedListNextPageRequested())
                  : null,
              child: Text(LocaleKeys.common_sentences_loadMore.tr()),
              ),
            );
          }
          return {{feature_name.pascalCase()}}Tile({{feature_name.camelCase()}}: state.items[index]);
        },
      ),
    );
  }
}
