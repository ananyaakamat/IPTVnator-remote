import 'package:flutter/material.dart';

import '../../../../app/theme/app_theme.dart';

class StatusFooter extends StatelessWidget {
  const StatusFooter({required this.text, super.key});

  final String text;

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Text(
        text,
        maxLines: 1,
        overflow: TextOverflow.ellipsis,
        style: const TextStyle(
          color: AppColors.secondaryText,
          fontSize: 12,
        ),
      ),
    );
  }
}
