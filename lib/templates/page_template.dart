import 'package:packed/utils/utils.dart';

/// A template class for Page files.
class PageTemplate {
  /// Returns the template for a Page widget with the given [name].
  static String pageTemplate(
    String name, {
    bool isBloc = false,
    String materialImport = 'package:flutter/material.dart',
  }) {
    final pascal = Utils.pascal(name);
    final type = isBloc ? 'Bloc' : 'Cubit';
    final folder = isBloc ? 'bloc' : 'cubit';

    final load = isBloc ? '..add(const Get${pascal}Event())' : '..load()';
    final eventImport = isBloc ? "import '../bloc/${name}_event.dart';\n" : '';

    return '''
import '$materialImport';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:get_it/get_it.dart';

import '../$folder/${name}_$folder.dart';
${eventImport}import '${name}_view.dart';

class ${pascal}Page extends StatelessWidget {
  static const routePath = '/${name.replaceAll('_', '-')}';

  const ${pascal}Page({super.key});

  @override
  Widget build(BuildContext context) {
    return BlocProvider(
      create: (_) => GetIt.instance<$pascal$type>()$load,
      child: const ${pascal}View(),
    );
  }
}
''';
  }
}
