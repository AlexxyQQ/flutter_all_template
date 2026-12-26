import 'package:auto_route/auto_route.dart';
import 'package:easy_localization/easy_localization.dart';
import 'package:material_ui/material_ui.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../../../config/constants/gen/locale_keys.g.dart';
import '../../../../../core/presentation/presentation_exports.dart';
import '../../bloc/{{feature_name.snakeCase()}}_list_bloc.dart';
import '../widgets/{{feature_name.snakeCase()}}_list/widgets_exports.dart';

@RoutePage()
class {{feature_name.pascalCase()}}ListScreen extends StatelessWidget {
  const {{feature_name.pascalCase()}}ListScreen({super.key});{{#include_create}}

  Future<void> _add(BuildContext context) async {
    final bloc = context.read<{{feature_name.pascalCase()}}ListBloc>();
    final title = await ModalService.showPopup<String>(
      context: context,
      builder: (_) => const Add{{feature_name.pascalCase()}}Dialog(),
    );
    if (title != null) {
      bloc.add({{feature_name.pascalCase()}}Created(title));
    }
  }{{/include_create}}

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        leading: AutoLeadingButton(
          ignorePagelessRoutes: true,
          builder: (context, type, action) => type.isBack
              ? BackButton(onPressed: action)
              : const SizedBox.shrink(),
        ),
        title: Text(
          LocaleKeys.features_{{feature_name.snakeCase()}}_title.tr(),
          key: const Key('{{feature_name.snakeCase()}}_title'),
        ),
      ),
{{#include_create}}      floatingActionButton: Semantics(
        identifier: '{{feature_name.snakeCase()}}_add_button',
        child: FloatingActionButton(
          key: const Key('{{feature_name.snakeCase()}}_add_button'),
          tooltip: LocaleKeys.features_{{feature_name.snakeCase()}}_add.tr(),
          onPressed: () => _add(context),
          child: const Icon(Icons.add),
        ),
      ),
{{/include_create}}      body: AppContent(
{{#include_search}}        child: Column(
          children: [
            const {{feature_name.pascalCase()}}SearchField(),
            Expanded(
{{/include_search}}        child: BlocConsumer<{{feature_name.pascalCase()}}ListBloc, {{feature_name.pascalCase()}}ListState>(
        listenWhen: (previous, current) =>
            current.showFailureBanner && previous.failure != current.failure,
        listener: (context, state) => ScaffoldMessenger.of(context)
          ..hideCurrentSnackBar()
          ..showSnackBar(SnackBar(content: Text(state.failureMessage!))),
        builder: (context, state) => {{feature_name.pascalCase()}}Body(state: state),
        ),
{{#include_search}}            ),
          ],
        ),
{{/include_search}}
      ),
    );
  }
}
