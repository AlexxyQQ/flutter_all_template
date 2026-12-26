import 'dart:async';

import 'package:easy_localization/easy_localization.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:material_ui/material_ui.dart';

import '../../../../../../config/constants/gen/locale_keys.g.dart';
import '../../../../../../core/generic/presentation/bloc/bloc_exports.dart';
import '../../../bloc/todo_list_bloc.dart';
import 'todo_tile.dart';

class TodoBody extends StatelessWidget {
  const TodoBody({required this.state, super.key});

  final TodoListState state;

  @override
  Widget build(BuildContext context) {
    final bloc = context.read<TodoListBloc>();
    Localizations.localeOf(context);
    if (state.showInitialLoader) {
      return Center(
        child: CircularProgressIndicator(
          key: const Key('todo_loader'),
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
                    key: const Key('todo_empty'),
                  )
                : Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Text(state.failureMessage!, key: const Key('todo_error')),
                      const SizedBox(height: 12),
                      Semantics(
                        identifier: 'todo_retry_button',
                        child: ElevatedButton(
                          key: const Key('todo_retry_button'),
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
        key: const Key('todo_list'),
        padding: const EdgeInsets.only(bottom: 88),
        physics: const AlwaysScrollableScrollPhysics(),
        itemCount: state.items.length + (state.hasMore ? 1 : 0),
        itemBuilder: (context, index) {
          if (index == state.items.length) {
            return Semantics(
              identifier: 'todo_load_more_button',
              child: TextButton(
                key: const Key('todo_load_more_button'),
                onPressed: state.canLoadMore
                    ? () => bloc.add(const PagedListNextPageRequested())
                    : null,
                child: Text(LocaleKeys.common_sentences_loadMore.tr()),
              ),
            );
          }
          return TodoTile(todo: state.items[index]);
        },
      ),
    );
  }
}
