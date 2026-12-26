import 'package:packed/utils/utils.dart';

/// A template class for View files.
class ViewTemplate {
  /// Returns the template for a View widget with the given [name].
  static String viewTemplate(
    String name, {
    bool isBloc = false,
    String materialImport = 'package:flutter/material.dart',
  }) {
    final pascal = Utils.pascal(name);
    final type = isBloc ? 'Bloc' : 'Cubit';
    final folder = isBloc ? 'bloc' : 'cubit';

    return '''
import '$materialImport';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../$folder/${name}_$folder.dart';
import '../$folder/${name}_state.dart';

class ${pascal}View extends StatelessWidget {
  const ${pascal}View({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('$pascal'),
      ),
      body: BlocBuilder<$pascal$type, ${pascal}State>(
        builder: (context, state) {
          return Center(
            child: switch (state.status) {
              ${pascal}Status.initial ||
              ${pascal}Status.loading => const CircularProgressIndicator(),
              ${pascal}Status.success => const Text('$pascal View'),
              ${pascal}Status.failure => Text(
                state.error ?? 'Something went wrong',
              ),
            },
          );
        },
      ),
    );
  }
}
''';
  }
}
