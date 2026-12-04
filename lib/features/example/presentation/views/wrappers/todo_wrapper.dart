import 'package:auto_route/auto_route.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:get_it/get_it.dart';

import '../../../../../core/generic/presentation/bloc/paged_list_bloc.dart';
import '../../bloc/todo_list_bloc.dart';

@RoutePage()
class TodoWrapper extends StatelessWidget implements AutoRouteWrapper {
  const TodoWrapper({super.key});

  @override
  Widget build(BuildContext context) => const AutoRouter();

  @override
  Widget wrappedRoute(BuildContext context) {
    return BlocProvider<TodoListBloc>(
      create: (_) =>
          context.read<GetIt>()<TodoListBloc>()..add(const PagedListStarted()),
      child: this,
    );
  }
}
