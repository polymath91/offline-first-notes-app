import 'package:flutter/material.dart';

import '../database/daos/settings_dao.dart';

/// Defaults applied to new notes (S-34, F-027). Stored as individual settings
/// keys so a future migration can add fields without rewriting JSON blobs.
@immutable
class EditingDefaults {
  const EditingDefaults({
    this.fontKey = 'manrope',
    this.fontSize = 16,
    this.lineHeight = 1.4,
    this.textAlign = 0,
    this.backgroundId,
    this.stickyColor,
    this.spellCheck = true,
    this.autoSave = true,
    this.showWordCount = true,
    this.toolbarOrder = const <String>[
      'image',
      'drawing',
      'audio',
      'file',
      'speech',
      'emoji',
      'color',
      'highlight',
      'typography',
      'background',
      'template',
    ],
  });

  final String fontKey;
  final double fontSize;
  final double lineHeight;
  final int textAlign;
  final int? backgroundId;
  final String? stickyColor;
  final bool spellCheck;
  final bool autoSave;
  final bool showWordCount;
  final List<String> toolbarOrder;

  EditingDefaults copyWith({
    String? fontKey,
    double? fontSize,
    double? lineHeight,
    int? textAlign,
    int? backgroundId,
    bool clearBackground = false,
    String? stickyColor,
    bool clearStickyColor = false,
    bool? spellCheck,
    bool? autoSave,
    bool? showWordCount,
    List<String>? toolbarOrder,
  }) {
    return EditingDefaults(
      fontKey: fontKey ?? this.fontKey,
      fontSize: fontSize ?? this.fontSize,
      lineHeight: lineHeight ?? this.lineHeight,
      textAlign: textAlign ?? this.textAlign,
      backgroundId: clearBackground
          ? null
          : (backgroundId ?? this.backgroundId),
      stickyColor: clearStickyColor ? null : (stickyColor ?? this.stickyColor),
      spellCheck: spellCheck ?? this.spellCheck,
      autoSave: autoSave ?? this.autoSave,
      showWordCount: showWordCount ?? this.showWordCount,
      toolbarOrder: toolbarOrder ?? this.toolbarOrder,
    );
  }
}

class EditingDefaultsRepository {
  EditingDefaultsRepository(this._dao);

  final SettingsDao _dao;

  static const String _prefix = 'editing_default_';

  Future<EditingDefaults> load() async {
    final String? fontKey = await _dao.getString('${_prefix}font_key');
    final int fontSize = await _dao.getInt('${_prefix}font_size', fallback: 16);
    final int lineHeightScaled = await _dao.getInt(
      '${_prefix}line_height_scaled',
      fallback: 140,
    );
    final int textAlign = await _dao.getInt('${_prefix}text_align');
    final int backgroundId = await _dao.getInt(
      '${_prefix}background_id',
      fallback: -1,
    );
    final String? stickyColor = await _dao.getString('${_prefix}sticky_color');
    final bool spellCheck = await _dao.getBool(
      '${_prefix}spell_check',
      fallback: true,
    );
    final bool autoSave = await _dao.getBool(
      '${_prefix}auto_save',
      fallback: true,
    );
    final bool showWordCount = await _dao.getBool(
      '${_prefix}show_word_count',
      fallback: true,
    );
    final String? toolbar = await _dao.getString('${_prefix}toolbar_order');
    return EditingDefaults(
      fontKey: fontKey ?? 'manrope',
      fontSize: fontSize.toDouble(),
      lineHeight: lineHeightScaled / 100,
      textAlign: textAlign,
      backgroundId: backgroundId < 0 ? null : backgroundId,
      stickyColor: stickyColor,
      spellCheck: spellCheck,
      autoSave: autoSave,
      showWordCount: showWordCount,
      toolbarOrder: toolbar == null || toolbar.isEmpty
          ? const <String>[
              'image',
              'drawing',
              'audio',
              'file',
              'speech',
              'emoji',
              'color',
              'highlight',
              'typography',
              'background',
              'template',
            ]
          : toolbar.split(','),
    );
  }

  Future<void> save(EditingDefaults defaults) async {
    await _dao.setString('${_prefix}font_key', defaults.fontKey);
    await _dao.setInt('${_prefix}font_size', defaults.fontSize.round());
    await _dao.setInt(
      '${_prefix}line_height_scaled',
      (defaults.lineHeight * 100).round(),
    );
    await _dao.setInt('${_prefix}text_align', defaults.textAlign);
    await _dao.setInt('${_prefix}background_id', defaults.backgroundId ?? -1);
    if (defaults.stickyColor == null) {
      await _dao.setString('${_prefix}sticky_color', '');
    } else {
      await _dao.setString('${_prefix}sticky_color', defaults.stickyColor!);
    }
    await _dao.setBool('${_prefix}spell_check', defaults.spellCheck);
    await _dao.setBool('${_prefix}auto_save', defaults.autoSave);
    await _dao.setBool('${_prefix}show_word_count', defaults.showWordCount);
    await _dao.setString(
      '${_prefix}toolbar_order',
      defaults.toolbarOrder.join(','),
    );
  }
}
