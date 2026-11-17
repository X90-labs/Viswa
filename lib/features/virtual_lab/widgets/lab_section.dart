import 'package:flutter/material.dart';

import '../../../core/design/app_spacing.dart';
import '../../../core/design/app_text.dart';

class LabSection extends StatelessWidget {
  const LabSection({super.key, required this.title, required this.children, this.onHelp});

  final String title;
  final List<Widget> children;
  final VoidCallback? onHelp;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: <Widget>[
        Row(
          children: <Widget>[
            Expanded(
              child: Semantics(header: true, child: Text(title, style: AppText.sectionTitle)),
            ),
            if (onHelp != null)
              IconButton(
                onPressed: onHelp,
                tooltip: 'Bantuan $title',
                icon: const Icon(Icons.info_outline_rounded),
              ),
          ],
        ),
        const SizedBox(height: AppSpacing.xs),
        for (int i = 0; i < children.length; i++) ...<Widget>[
          if (i > 0) const SizedBox(height: AppSpacing.md),
          children[i],
        ],
      ],
    );
  }
}
