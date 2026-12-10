import 'package:flutter/widgets.dart';

/// Gives [child] one id for both test layers: a `ValueKey` for widget tests
/// and a semantics identifier for Maestro (which cannot see Flutter keys).
final class TestId extends StatelessWidget {
  TestId(this.id, {required this.child}) : super(key: ValueKey<String>(id));

  final String id;
  final Widget child;

  @override
  Widget build(BuildContext context) => Semantics(
    identifier: id,
    container: true,
    explicitChildNodes: true,
    child: child,
  );
}
