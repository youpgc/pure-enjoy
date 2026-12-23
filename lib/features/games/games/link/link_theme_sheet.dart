/// 连连看主题选择弹窗：只更换牌面图案，不改变关卡进度、成绩与计时。
library;

import 'package:flutter/material.dart';

import 'link_theme.dart';

/// 打开主题选择弹窗；选中后立即生效并写入本地记忆。
Future<void> showLinkThemePicker({
  required BuildContext context,
  required String current,
}) async {
  await showDialog<void>(
    context: context,
    builder: (BuildContext ctx) => _LinkThemePickerDialog(current: current),
  );
}

class _LinkThemePickerDialog extends StatelessWidget {
  final String current;

  const _LinkThemePickerDialog({required this.current});

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      title: const Text('选择牌面主题'),
      content: SizedBox(
        width: 300,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: <Widget>[
            for (int start = 0; start < linkThemes.length; start += 3)
              Row(
                children: <Widget>[
                  for (final LinkThemeInfo info
                      in linkThemes.skip(start).take(3))
                    Expanded(
                      child: SizedBox(
                        height: 44,
                        child: _ThemeChoice(
                          info: info,
                          selected: info.key == current,
                        ),
                      ),
                    ),
                ],
              ),
            const SizedBox(height: 8),
            const FittedBox(
              fit: BoxFit.scaleDown,
              child: Text('只换图案，不影响进度与成绩',
                  style: TextStyle(fontSize: 11)),
            ),
          ],
        ),
      ),
      actions: <Widget>[
        TextButton(
          onPressed: () => Navigator.of(context).pop(),
          child: const Text('关闭'),
        ),
      ],
    );
  }
}

class _ThemeChoice extends StatelessWidget {
  final LinkThemeInfo info;
  final bool selected;

  const _ThemeChoice({required this.info, required this.selected});

  @override
  Widget build(BuildContext context) {
    final ColorScheme colors = Theme.of(context).colorScheme;
    return InkWell(
      onTap: () {
        Navigator.of(context).pop();
        LinkThemeStore.instance.select(info.key);
      },
      borderRadius: BorderRadius.circular(12),
      child: Container(
        alignment: Alignment.center,
        decoration: BoxDecoration(
          color: selected
              ? colors.primaryContainer
              : colors.surfaceContainerHighest,
          borderRadius: BorderRadius.circular(12),
          border: selected ? Border.all(color: colors.primary, width: 2) : null,
        ),
        child: FittedBox(
          fit: BoxFit.scaleDown,
          child: Text(
            info.label,
            maxLines: 1,
            style: TextStyle(
              fontSize: 14,
              fontWeight: selected ? FontWeight.bold : FontWeight.normal,
              color: selected ? colors.onPrimaryContainer : colors.onSurface,
            ),
          ),
        ),
      ),
    );
  }
}
