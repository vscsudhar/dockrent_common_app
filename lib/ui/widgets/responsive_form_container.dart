import 'package:dockrent_app/ui/common/breakpoints.dart';
import 'package:flutter/material.dart';

class ResponsiveFormContainer extends StatelessWidget {
  final Widget child;
  final double maxWidth;

  const ResponsiveFormContainer({
    super.key,
    required this.child,
    this.maxWidth = 560,
  });

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, constraints) {
        final isMobile = AppBreakpoints.isMobile(constraints.maxWidth);

        return Center(
          child: SingleChildScrollView(
            padding: EdgeInsets.all(isMobile ? 16 : 24),
            child: ConstrainedBox(
              constraints: BoxConstraints(maxWidth: maxWidth),
              child: child,
            ),
          ),
        );
      },
    );
  }
}
