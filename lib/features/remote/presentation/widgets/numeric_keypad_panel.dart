import 'package:flutter/material.dart';

import '../../../../app/theme/app_theme.dart';
import 'remote_panel.dart';

class NumericKeypadPanel extends StatelessWidget {
  const NumericKeypadPanel({
    required this.input,
    this.scale = 1,
    required this.busy,
    required this.canRecall,
    required this.onDigit,
    required this.onDelete,
    required this.onClear,
    required this.onSubmit,
    required this.onRecall,
    super.key,
  });

  final String input;
  final double scale;
  final bool busy;
  final bool canRecall;
  final ValueChanged<String> onDigit;
  final VoidCallback onDelete;
  final VoidCallback onClear;
  final VoidCallback onSubmit;
  final VoidCallback onRecall;

  Widget _channelNumberDisplay(BuildContext context) {
    const displayStyle = TextStyle(
      color: AppColors.secondaryText,
      fontSize: 16,
      fontWeight: FontWeight.w500,
    );
    if (input.isEmpty) {
      return Text(
        '–   –   –   –',
        key: const ValueKey('channel-number-display'),
        style: displayStyle.copyWith(letterSpacing: 1.5),
      );
    }

    final inheritedStyle = DefaultTextStyle.of(context).style;
    final measurementStyle =
        inheritedStyle.merge(displayStyle).copyWith(letterSpacing: 1.5);
    final textScaler = MediaQuery.textScalerOf(context);
    final painter = TextPainter(
      text: TextSpan(text: '0   0', style: measurementStyle),
      textDirection: Directionality.of(context),
      textScaler: textScaler,
    )..layout();
    final firstDigit = painter
        .getBoxesForSelection(
          const TextSelection(baseOffset: 0, extentOffset: 1),
        )
        .single;
    final secondDigit = painter
        .getBoxesForSelection(
          const TextSelection(baseOffset: 4, extentOffset: 5),
        )
        .single;
    final digitGap = (secondDigit.left - firstDigit.right) / 2;
    painter.dispose();

    return Row(
      key: const ValueKey('channel-number-display'),
      mainAxisSize: MainAxisSize.min,
      children: [
        for (var index = 0; index < input.length; index++) ...[
          if (index > 0) SizedBox(width: digitGap),
          Text(input[index],
              style: measurementStyle.copyWith(letterSpacing: 0)),
        ],
      ],
    );
  }

  @override
  Widget build(BuildContext context) {
    return RemotePanel(
      padding: EdgeInsets.symmetric(
        horizontal: 10 * scale,
        vertical: 9 * scale,
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text(
            'CHANNEL NUMBER',
            style: TextStyle(
              color: AppColors.secondaryText,
              fontSize: 12 * scale,
              letterSpacing: 1.5,
              fontWeight: FontWeight.w500,
            ),
          ),
          SizedBox(height: 7 * scale),
          Container(
            height: 42 * scale,
            alignment: Alignment.center,
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(13),
              border: Border.all(
                color: AppColors.secondaryAccent,
                style: BorderStyle.solid,
              ),
            ),
            child: _channelNumberDisplay(context),
          ),
          SizedBox(height: 7 * scale),
          Expanded(
            child: Column(
              children: [
                for (final row in const [
                  ['1', '2', '3'],
                  ['4', '5', '6'],
                  ['7', '8', '9'],
                  ['0', 'DEL', 'CLR'],
                ])
                  Expanded(
                    child: Padding(
                      padding: EdgeInsets.only(bottom: 5 * scale),
                      child: Row(
                        children: [
                          for (var index = 0; index < row.length; index++) ...[
                            if (index > 0) SizedBox(width: 7 * scale),
                            Expanded(
                              child: _KeyButton(
                                label: row[index],
                                onPressed: busy
                                    ? null
                                    : switch (row[index]) {
                                        'DEL' => onDelete,
                                        'CLR' => onClear,
                                        _ => () => onDigit(row[index]),
                                      },
                                isUtility:
                                    row[index] == 'DEL' || row[index] == 'CLR',
                                scale: scale,
                              ),
                            ),
                          ],
                        ],
                      ),
                    ),
                  ),
              ],
            ),
          ),
          SizedBox(height: 3 * scale),
          SizedBox(
            height: 43 * scale,
            child: Row(
              children: [
                Expanded(
                  child: _KeyButton(
                    label: 'OK',
                    isPrimary: true,
                    onPressed: input.isNotEmpty && !busy ? onSubmit : null,
                    scale: scale,
                  ),
                ),
                SizedBox(width: 7 * scale),
                Expanded(
                  child: _KeyButton(
                    label: 'RECALL',
                    isRecall: true,
                    onPressed: canRecall && !busy ? onRecall : null,
                    scale: scale,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _KeyButton extends StatelessWidget {
  const _KeyButton({
    required this.label,
    required this.onPressed,
    this.isPrimary = false,
    this.isUtility = false,
    this.isRecall = false,
    this.scale = 1,
  });

  final String label;
  final VoidCallback? onPressed;
  final bool isPrimary;
  final bool isUtility;
  final bool isRecall;
  final double scale;

  @override
  Widget build(BuildContext context) {
    return DecoratedBox(
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(13),
        gradient: isPrimary
            ? const LinearGradient(
                colors: [Color(0xFF1689A8), Color(0xFF1C7692)],
              )
            : isRecall
                ? const LinearGradient(
                    colors: [Color(0xFF1C5269), Color(0xFF14435A)],
                  )
                : const LinearGradient(
                    colors: [Color(0xFF102A3A), Color(0xFF0A1D29)],
                  ),
        border: Border.all(
          color: isPrimary || isRecall
              ? AppColors.secondaryAccent
              : AppColors.secondaryAccent.withOpacity(0.9),
          width: 1,
        ),
      ),
      child: SizedBox.expand(
        child: TextButton(
          onPressed: onPressed,
          style: TextButton.styleFrom(
            foregroundColor:
                isPrimary ? const Color(0xFF06131D) : AppColors.primaryText,
            disabledForegroundColor: AppColors.secondaryText.withOpacity(0.45),
            minimumSize: Size.zero,
            tapTargetSize: MaterialTapTargetSize.shrinkWrap,
            padding: EdgeInsets.zero,
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(13),
            ),
          ),
          child: Text(
            label,
            style: TextStyle(
              fontSize: (isUtility ? 12 : 15) * scale,
              fontWeight: FontWeight.w700,
              letterSpacing: isUtility || isRecall ? 0.6 : 0,
            ),
          ),
        ),
      ),
    );
  }
}
