import 'package:auto_route/auto_route.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:get_it/get_it.dart';

import '../../../../../core/generic/presentation/bloc/paged_list_bloc.dart';
import '../../bloc/{{feature_name.snakeCase()}}_list_bloc.dart';

@RoutePage()
class {{feature_name.pascalCase()}}Wrapper extends StatelessWidget implements AutoRouteWrapper {
  const {{feature_name.pascalCase()}}Wrapper({super.key});

  @override
  Widget build(BuildContext context) => const AutoRouter();

  @override
  Widget wrappedRoute(BuildContext context) {
    return BlocProvider<{{feature_name.pascalCase()}}ListBloc>(
      create: (_) => context.read<GetIt>()<{{feature_name.pascalCase()}}ListBloc>()..add(const PagedListStarted()),
      child: this,
    );
  }
}
