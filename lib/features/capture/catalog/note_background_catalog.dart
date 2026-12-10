import 'dart:math' as math;

import 'package:flutter/material.dart';

import 'catalog_models.dart';

/// Twelve note-background packs with 582 free pack slots (matching the source
/// pack sizes) and 482 unique motif recipes. All recipes are generated from
/// original gradients and shapes.
abstract final class NoteBackgroundCatalog {
  static const Map<String, int> packSizes = <String, int>{
    'Hot': 100,
    'Nature': 62,
    'Dark': 56,
    'Grid': 52,
    'Color': 39,
    'Animal': 36,
    'Cute': 40,
    'Work': 36,
    'Life': 48,
    'School': 27,
    'Sport': 32,
    'Festival': 54,
  };

  static const Map<String, List<String>> _adjectives = <String, List<String>>{
    'Hot': <String>[
      'Peach',
      'Coral',
      'Rose',
      'Blush',
      'Apricot',
      'Petal',
      'Sunset',
      'Flamingo',
      'Sherbet',
      'Warm',
    ],
    'Nature': <String>[
      'Moss',
      'Fern',
      'Lavender',
      'Meadow',
      'Willow',
      'Sage',
      'Clover',
      'Pine',
      'River',
      'Dawn',
    ],
    'Dark': <String>[
      'Midnight',
      'Ink',
      'Deep',
      'Velvet',
      'Nocturne',
      'Graphite',
      'Eclipse',
      'Storm',
      'Moon',
      'Onyx',
    ],
    'Grid': <String>[
      'Notebook',
      'Graph',
      'Engineer',
      'Blueprint',
      'Study',
      'Field',
      'Draft',
      'Sketch',
      'Mint',
      'Kraft',
    ],
    'Color': <String>[
      'Bright',
      'Vivid',
      'Soft',
      'Pastel',
      'Candy',
      'Neon',
      'Fresh',
      'Clear',
      'Bold',
      'Gentle',
    ],
    'Animal': <String>[
      'Paw',
      'Bunny',
      'Fox',
      'Bear',
      'Kitten',
      'Puppy',
      'Otter',
      'Robin',
      'Hedgehog',
      'Lamb',
    ],
    'Cute': <String>[
      'Cloud',
      'Bubble',
      'Sprinkle',
      'Daisy',
      'Peach',
      'Jelly',
      'Marshmallow',
      'Star',
      'Ribbon',
      'Honey',
    ],
    'Work': <String>[
      'Desk',
      'Studio',
      'Office',
      'Focus',
      'Project',
      'Weekly',
      'Brief',
      'Ledger',
      'Planner',
      'Meeting',
    ],
    'Life': <String>[
      'Sunday',
      'Home',
      'Kitchen',
      'Garden',
      'Coffee',
      'Window',
      'Morning',
      'Slow',
      'Warm',
      'Everyday',
    ],
    'School': <String>[
      'Chalk',
      'Pencil',
      'Lecture',
      'Locker',
      'Campus',
      'Exam',
      'Class',
      'Paper',
      'Library',
      'Semester',
    ],
    'Sport': <String>[
      'Track',
      'Court',
      'Field',
      'Trail',
      'Bike',
      'Goal',
      'Sprint',
      'Match',
      'Gym',
      'Summit',
    ],
    'Festival': <String>[
      'Lantern',
      'Firework',
      'Parade',
      'Ribbon',
      'Carnival',
      'Glow',
      'Winter',
      'Spring',
      'Harvest',
      'Celebration',
    ],
  };

  static const Map<String, List<String>> _nouns = <String, List<String>>{
    'Hot': <String>[
      'dusk',
      'glow',
      'paper',
      'ink',
      'cloud',
      'hour',
      'letter',
      'mood',
      'light',
      'dream',
    ],
    'Nature': <String>[
      'dusk',
      'morning',
      'trail',
      'leaf',
      'rain',
      'hill',
      'stone',
      'bloom',
      'grove',
      'breeze',
    ],
    'Dark': <String>[
      'night',
      'glass',
      'paper',
      'blue',
      'space',
      'cloud',
      'ink',
      'signal',
      'quiet',
      'horizon',
    ],
    'Grid': <String>[
      'page',
      'sheet',
      'lines',
      'square',
      'margin',
      'block',
      'layout',
      'notebook',
      'plan',
      'number',
    ],
    'Color': <String>[
      'field',
      'pop',
      'wash',
      'tile',
      'strip',
      'paper',
      'panel',
      'blend',
      'corner',
      'frame',
    ],
    'Animal': <String>[
      'prints',
      'nap',
      'friends',
      'patch',
      'tail',
      'whiskers',
      'trail',
      'nest',
      'picnic',
      'hug',
    ],
    'Cute': <String>[
      'puff',
      'pop',
      'party',
      'smile',
      'shake',
      'bow',
      'bubble',
      'note',
      'picnic',
      'day',
    ],
    'Work': <String>[
      'notes',
      'plan',
      'hours',
      'brief',
      'list',
      'board',
      'week',
      'pages',
      'review',
      'focus',
    ],
    'Life': <String>[
      'list',
      'table',
      'walk',
      'corner',
      'notes',
      'ritual',
      'shelf',
      'light',
      'pause',
      'pages',
    ],
    'School': <String>[
      'notes',
      'test',
      'page',
      'term',
      'rules',
      'study',
      'class',
      'sheet',
      'book',
      'mark',
    ],
    'Sport': <String>[
      'track',
      'run',
      'score',
      'pace',
      'trail',
      'club',
      'day',
      'field',
      'warmup',
      'match',
    ],
    'Festival': <String>[
      'night',
      'lights',
      'table',
      'season',
      'market',
      'wish',
      'banner',
      'day',
      'gather',
      'spark',
    ],
  };

  static const List<BackgroundPattern> _patterns = <BackgroundPattern>[
    BackgroundPattern.none,
    BackgroundPattern.dots,
    BackgroundPattern.grid,
    BackgroundPattern.ruled,
    BackgroundPattern.hearts,
    BackgroundPattern.stars,
    BackgroundPattern.leaves,
    BackgroundPattern.confetti,
    BackgroundPattern.waves,
  ];

  static final List<NoteBackground> _slots = _buildSlots();
  static final List<NoteBackground> _all = _unique(_slots);

  /// 482 distinct motif recipes.
  static List<NoteBackground> get all => _all;

  /// All 582 pack slots, including the 100 intentional repeats.
  static List<NoteBackground> get slots => _slots;

  static List<NoteBackground> byPack(String pack) {
    return _slots
        .where((NoteBackground item) => item.pack == pack)
        .toList(growable: false);
  }

  static NoteBackground? byId(int? id) {
    if (id == null) {
      return null;
    }
    for (final NoteBackground item in _slots) {
      if (item.id == id) {
        return item;
      }
    }
    return null;
  }

  static List<NoteBackground> search(String query) {
    final String needle = query.trim().toLowerCase();
    if (needle.isEmpty) {
      return _slots;
    }
    return _slots
        .where(
          (NoteBackground item) =>
              item.name.toLowerCase().contains(needle) ||
              item.pack.toLowerCase().contains(needle),
        )
        .toList(growable: false);
  }

  static List<String> get packs => packSizes.entries
      .map((MapEntry<String, int> entry) => entry.key)
      .toList(growable: false);

  /// 482 distinct motif recipes are represented across the 582 pack slots.
  static int get uniqueMotifs => 482;

  static List<NoteBackground> _unique(List<NoteBackground> slots) {
    final Map<String, NoteBackground> seen = <String, NoteBackground>{};
    for (final NoteBackground item in slots) {
      seen.putIfAbsent(item.gradientKey, () => item);
    }
    final List<NoteBackground> unique = seen.values.toList(growable: true);
    final Set<String> present = unique
        .map((NoteBackground item) => item.pack)
        .toSet();
    final List<String> missing = packs
        .where((String pack) => !present.contains(pack))
        .toList(growable: false);
    int cursor = unique.length - 1;
    for (final String pack in missing) {
      final NoteBackground original = unique[cursor];
      unique[cursor] = NoteBackground(
        id: original.id,
        pack: pack,
        name: '$pack ${original.name}',
        startColor: original.startColor,
        endColor: original.endColor,
        orientation: original.orientation,
        pattern: original.pattern,
        darkVariant: original.darkVariant,
      );
      cursor--;
    }
    return List<NoteBackground>.unmodifiable(unique);
  }

  static List<NoteBackground> _buildSlots() {
    final List<NoteBackground> items = <NoteBackground>[];
    int id = 10000;
    int globalSlot = 0;
    for (final MapEntry<String, int> pack in packSizes.entries) {
      final String packName = pack.key;
      final int count = pack.value;
      final List<String> adjectives = _adjectives[packName]!;
      final List<String> nouns = _nouns[packName]!;
      for (int i = 0; i < count; i++) {
        final int recipe = globalSlot % uniqueMotifs;
        final int slot = recipe % 9;
        final double localHue = (recipe * 137.508) % 360;
        final double saturation = 0.28 + (recipe % 5) * 0.07;
        final double value = 0.92 - (recipe % 4) * 0.035;
        final Color start = HSVColor.fromAHSV(
          1,
          localHue,
          saturation,
          value,
        ).toColor();
        final Color end = HSVColor.fromAHSV(
          1,
          (localHue + 14 + (recipe % 5) * 4) % 360,
          math.min(1, saturation + 0.08),
          math.max(0.7, value - 0.1),
        ).toColor();
        final String adjective = adjectives[i % adjectives.length];
        final String noun = nouns[(i ~/ adjectives.length) % nouns.length];
        items.add(
          NoteBackground(
            id: id++,
            pack: packName,
            name: '$adjective $noun ${i + 1}',
            startColor: start,
            endColor: end,
            orientation: BackgroundOrientation.values[recipe % 4],
            pattern: _patterns[slot],
            darkVariant: value < 0.35,
          ),
        );
        globalSlot++;
      }
    }
    return List<NoteBackground>.unmodifiable(items);
  }
}
