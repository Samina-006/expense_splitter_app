import 'package:flutter/material.dart';
import '../../app/spacing.dart';
class ScreenBody extends StatelessWidget {
  final List<Widget> children;
  final bool wide;
  const ScreenBody({super.key, required this.children, this.wide = false});
  @override
  Widget build(BuildContext context) => SafeArea(child: Align(alignment: Alignment.topCenter, child: ConstrainedBox(constraints: BoxConstraints(maxWidth: wide ? 1200 : 600), child: SingleChildScrollView(padding: const EdgeInsets.all(Gap.m), child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [for (final child in children) Padding(padding: const EdgeInsets.only(bottom: Gap.m), child: child)])))));
}
