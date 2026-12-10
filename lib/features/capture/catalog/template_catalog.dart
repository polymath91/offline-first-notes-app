import 'dart:convert';

import 'catalog_models.dart';

/// Thirty-three original note templates. The structures follow the plan's
/// categories (lists, plans, journals, ideas), but every line of copy was
/// written for this clone.
abstract final class TemplateCatalog {
  static final List<NoteTemplate> all = _build();

  static NoteTemplate? byKey(String? key) {
    for (final NoteTemplate template in all) {
      if (template.key == key) {
        return template;
      }
    }
    return null;
  }

  static List<String> get categories => all
      .map((NoteTemplate template) => template.category)
      .toSet()
      .toList(growable: false);

  static List<NoteTemplate> byCategory(String category) => all
      .where((NoteTemplate template) => template.category == category)
      .toList(growable: false);

  static List<NoteTemplate> search(String query) {
    final String needle = query.trim().toLowerCase();
    if (needle.isEmpty) {
      return all;
    }
    return all
        .where(
          (NoteTemplate template) =>
              template.name.toLowerCase().contains(needle) ||
              template.category.toLowerCase().contains(needle) ||
              template.plainText.toLowerCase().contains(needle),
        )
        .toList(growable: false);
  }

  static List<NoteTemplate> _build() {
    final List<_Seed> seeds = <_Seed>[
      // Lists (10).
      _Seed(
        key: 'grocery_list',
        name: 'Grocery List',
        category: 'Lists',
        title: 'Grocery list',
        intro: 'Plan the week before you leave the house.',
        sections: <_Section>[
          _Section('Produce', <String>[
            'Leafy greens',
            'Fruit for breakfast',
            'Something orange',
            'Herbs',
          ]),
          _Section('Pantry', <String>[
            'Oats',
            'Beans or lentils',
            'Pasta',
            'Olive oil',
            'Coffee',
          ]),
          _Section('Fresh', <String>[
            'Milk or yogurt',
            'Eggs',
            'Bread',
            'Cheese',
          ]),
          _Section('Extras', <String>[
            'Snack for the road',
            'Household basics',
          ]),
        ],
      ),
      _Seed(
        key: 'todo_list',
        name: 'To-do List',
        category: 'Lists',
        title: 'Today',
        intro: 'Pick three things that would make today feel complete.',
        sections: <_Section>[
          _Section('Top three', <String>[
            'One important task',
            'One quick win',
            'One kind action',
          ]),
          _Section('If there is time', <String>[
            'Tidy a small space',
            'Reply to a message',
            'Take a walk',
          ]),
        ],
      ),
      _Seed(
        key: 'travel_packing',
        name: 'Travel Packing List',
        category: 'Lists',
        title: 'Packing list',
        intro: 'Everything you need, nothing you will not use.',
        sections: <_Section>[
          _Section('Essentials', <String>[
            'Passport or ID',
            'Tickets',
            'Wallet',
            'Phone and charger',
            'Keys',
          ]),
          _Section('Clothes', <String>[
            'Layers',
            'Comfortable shoes',
            'Sleepwear',
            'Rain shell',
          ]),
          _Section('Toiletries', <String>[
            'Toothbrush',
            'Travel soap',
            'Sun protection',
            'Medication',
          ]),
          _Section('Little extras', <String>[
            'Book',
            'Headphones',
            'Reusable bottle',
            'Snack',
          ]),
        ],
      ),
      _Seed(
        key: 'account_list',
        name: 'Account List',
        category: 'Lists',
        title: 'Accounts and renewals',
        intro: 'A quiet index of recurring things. Never store passwords here.',
        sections: <_Section>[
          _Section('Monthly', <String>[
            'Housing',
            'Utilities',
            'Phone',
            'Transport',
          ]),
          _Section('Yearly', <String>[
            'Insurance',
            'Membership',
            'Domain or software',
          ]),
          _Section('Notes', <String>['Renewal dates to check in the calendar']),
        ],
      ),
      _Seed(
        key: 'gift_list',
        name: 'Gift List',
        category: 'Lists',
        title: 'Gift ideas',
        intro: 'Small observations become thoughtful gifts.',
        sections: <_Section>[
          _Section('People', <String>[
            'Who is this for?',
            'What do they mention often?',
            'What would feel useful?',
          ]),
          _Section('Ideas', <String>[
            'Something to read',
            'Something to make',
            'Something to share',
          ]),
          _Section('Budget and timing', <String>[
            'Set a comfortable budget',
            'Order before the busy week',
          ]),
        ],
      ),
      _Seed(
        key: 'donate_list',
        name: 'Donate List',
        category: 'Lists',
        title: 'Donate and let go',
        intro: 'Make space with care.',
        sections: <_Section>[
          _Section('Clothes', <String>[
            'Winter coat',
            'Shoes in good condition',
            'Extra bags',
          ]),
          _Section('Home', <String>[
            'Books',
            'Kitchen duplicates',
            'Small furniture',
          ]),
          _Section('Drop-off', <String>[
            'Check opening hours',
            'Ask for a receipt if needed',
          ]),
        ],
      ),
      _Seed(
        key: 'movie_list',
        name: 'Movie List',
        category: 'Lists',
        title: 'Watch list',
        intro: 'For the evenings when choosing is harder than watching.',
        sections: <_Section>[
          _Section('Next up', <String>[
            'One short film',
            'One classic',
            'One documentary',
          ]),
          _Section('With company', <String>[
            'A comedy',
            'A mystery',
            'Something gentle',
          ]),
          _Section('Watched', <String>['Add a line and a rating']),
        ],
      ),
      _Seed(
        key: 'wish_list',
        name: 'Wish List',
        category: 'Lists',
        title: 'Wish list',
        intro:
            'Wants are useful information. They do not have to become purchases.',
        sections: <_Section>[
          _Section('Someday', <String>[
            'A longer trip',
            'A better chair',
            'A course',
          ]),
          _Section('Small joys', <String>[
            'A new pen',
            'A plant',
            'A good notebook',
          ]),
          _Section('Wait a week', <String>['Revisit this list before buying']),
        ],
      ),
      _Seed(
        key: 'reading_list',
        name: 'Reading List',
        category: 'Lists',
        title: 'Reading list',
        intro: 'A shelf in progress.',
        sections: <_Section>[
          _Section('Now', <String>['One book at a time']),
          _Section('Next', <String>[
            'A novel',
            'A essay collection',
            'Something practical',
          ]),
          _Section('Finished', <String>[
            'Note the title and one sentence that stayed',
          ]),
        ],
      ),
      _Seed(
        key: 'birthday_list',
        name: 'Birthday List',
        category: 'Lists',
        title: 'Birthdays',
        intro: 'Remember the people, not just the date.',
        sections: <_Section>[
          _Section('This month', <String>[
            'Name and date',
            'A small plan',
            'Send a message',
          ]),
          _Section('Next month', <String>['Name and date', 'Gift idea']),
          _Section('Notes', <String>['Allergies or preferences to remember']),
        ],
      ),

      // Plans (10).
      _Seed(
        key: 'daily_plan',
        name: 'Daily Plan',
        category: 'Plans',
        title: 'Daily plan',
        intro: 'Give the day a shape without filling every minute.',
        sections: <_Section>[
          _Section('Morning', <String>[
            'Light and water',
            'One deep task',
            'A short break',
          ]),
          _Section('Afternoon', <String>[
            'One meeting or call',
            'One admin task',
            'Move your body',
          ]),
          _Section('Evening', <String>[
            'Close the loops',
            'Prepare tomorrow',
            'Something restful',
          ]),
          _Section('Top three', <String>['Most important', 'Second', 'Third']),
        ],
      ),
      _Seed(
        key: 'weekly_plan',
        name: 'Weekly Plan',
        category: 'Plans',
        title: 'Weekly plan',
        intro: 'A calm overview of the next seven days.',
        sections: <_Section>[
          _Section('Focus', <String>[
            'One theme for the week',
            'One thing to protect',
          ]),
          _Section('Monday to Wednesday', <String>[
            'Deep work block',
            'Errands',
            'Check-in',
          ]),
          _Section('Thursday to Sunday', <String>[
            'Finish line',
            'Reset space',
            'Rest',
          ]),
          _Section('Review', <String>[
            'What worked?',
            'What will change next week?',
          ]),
        ],
      ),
      _Seed(
        key: 'monthly_plan',
        name: 'Monthly Plan',
        category: 'Plans',
        title: 'Monthly plan',
        intro: 'Choose a direction, then leave room for life.',
        sections: <_Section>[
          _Section('Goals', <String>[
            'One personal goal',
            'One work goal',
            'One health habit',
          ]),
          _Section('Calendar', <String>[
            'Important dates',
            'Travel',
            'Bills and renewals',
          ]),
          _Section('Reflection', <String>[
            'What deserves more time?',
            'What can wait?',
          ]),
        ],
      ),
      _Seed(
        key: 'meal_plan',
        name: 'Weekly Meal Plan',
        category: 'Plans',
        title: 'Meal plan',
        intro: 'A week of simple food and fewer decisions.',
        sections: <_Section>[
          _Section('Breakfasts', <String>[
            'Oats',
            'Eggs and toast',
            'Fruit and yogurt',
          ]),
          _Section('Lunches', <String>['Leftovers', 'Grain bowl', 'Soup']),
          _Section('Dinners', <String>[
            'Pasta night',
            'Roasted vegetables',
            'Something from the freezer',
          ]),
          _Section('Shop', <String>['Produce', 'Protein', 'Pantry top-ups']),
        ],
      ),
      _Seed(
        key: 'vacation_plan',
        name: 'Vacation Plan',
        category: 'Plans',
        title: 'Vacation plan',
        intro: 'Decide what matters, then leave space for surprise.',
        sections: <_Section>[
          _Section('Destination', <String>['Where', 'When', 'Who']),
          _Section('Book', <String>['Transport', 'Stay', 'One timed ticket']),
          _Section('Pack', <String>[
            'Essentials',
            'Layers',
            'Something to read',
          ]),
          _Section('At home', <String>['Mail', 'Plants', 'Keys']),
        ],
      ),
      _Seed(
        key: 'weekend_plan',
        name: 'Weekend Plan',
        category: 'Plans',
        title: 'Weekend plan',
        intro: 'A little structure, a lot of breathing room.',
        sections: <_Section>[
          _Section('Saturday', <String>[
            'One outing',
            'One chore',
            'One meal worth making',
          ]),
          _Section('Sunday', <String>[
            'Slow morning',
            'Reset the week',
            'Early night',
          ]),
          _Section('Optional', <String>[
            'Call someone you miss',
            'Finish a small project',
          ]),
        ],
      ),
      _Seed(
        key: 'party_plan',
        name: 'Party Plan',
        category: 'Plans',
        title: 'Party plan',
        intro: 'Hosting is easier when the list is short and visible.',
        sections: <_Section>[
          _Section('Who and when', <String>[
            'Guest list',
            'Start and end time',
            'Address to share',
          ]),
          _Section('Food', <String>[
            'One main',
            'One thing to share',
            'Drinks and ice',
          ]),
          _Section('Space', <String>['Seating', 'Music', 'Bins and recycling']),
          _Section('Before bed', <String>[
            'Pack leftovers',
            'Wipe surfaces',
            'Return borrowed things',
          ]),
        ],
      ),
      _Seed(
        key: 'budget_plan',
        name: 'Budget Plan',
        category: 'Plans',
        title: 'Budget plan',
        intro: 'A simple plan you can keep without a spreadsheet.',
        sections: <_Section>[
          _Section('Income', <String>[
            'Expected this month',
            'Set aside for taxes or fees',
          ]),
          _Section('Fixed', <String>[
            'Housing',
            'Utilities',
            'Transport',
            'Insurance',
          ]),
          _Section('Flexible', <String>['Food', 'Fun', 'Shopping']),
          _Section('Save', <String>['Emergency fund', 'One long-term goal']),
        ],
      ),
      _Seed(
        key: 'workout_plan',
        name: 'Workout Plan',
        category: 'Plans',
        title: 'Workout plan',
        intro: 'Consistency beats intensity. Start where you are.',
        sections: <_Section>[
          _Section('Monday', <String>['Walk or easy cardio', 'Mobility']),
          _Section('Wednesday', <String>['Strength basics', 'Core']),
          _Section('Friday', <String>['Longer walk', 'Stretch']),
          _Section('Recovery', <String>['Sleep', 'Water', 'Rest day']),
        ],
      ),
      _Seed(
        key: 'daily_work_plan',
        name: 'Daily Work Plan',
        category: 'Plans',
        title: 'Work plan',
        intro: 'Start with the work that deserves your best attention.',
        sections: <_Section>[
          _Section('Before the day starts', <String>[
            'Review calendar',
            'Choose one priority',
            'Close extra tabs',
          ]),
          _Section('Focus block', <String>[
            'Deep task',
            'Phone away',
            'Short break after',
          ]),
          _Section('Communication', <String>[
            'One important message',
            'One follow-up',
          ]),
          _Section('Shutdown', <String>[
            'Update notes',
            'Set tomorrow priority',
            'Step away',
          ]),
        ],
      ),

      // Journals (7).
      _Seed(
        key: 'daily_journal',
        name: 'Daily Journal',
        category: 'Journals',
        title: 'Daily journal',
        intro: 'A few honest lines are enough.',
        sections: <_Section>[
          _Section('What happened', <String>['A moment from today']),
          _Section('What I noticed', <String>[
            'A feeling, a thought, a small detail',
          ]),
          _Section('Tomorrow', <String>['One intention']),
        ],
      ),
      _Seed(
        key: 'gratitude_journal',
        name: 'Gratitude Journal',
        category: 'Journals',
        title: 'Gratitude',
        intro: 'Notice what is already here.',
        sections: <_Section>[
          _Section('Three small things', <String>[
            'Something someone did',
            'Something ordinary',
            'Something about today',
          ]),
          _Section('A person', <String>['Who made the day lighter?']),
          _Section('A place', <String>['Where did you feel at ease?']),
        ],
      ),
      _Seed(
        key: 'evening_reflection',
        name: 'Evening Reflection',
        category: 'Journals',
        title: 'Evening reflection',
        intro: 'Close the day gently.',
        sections: <_Section>[
          _Section('The day in one line', <String>[
            'What would you call today?',
          ]),
          _Section('Let go of', <String>[
            'One worry that can wait until tomorrow',
          ]),
          _Section('Keep', <String>['One good moment']),
          _Section('Rest', <String>['What does your body need tonight?']),
        ],
      ),
      _Seed(
        key: 'mood_journal',
        name: 'Mood Journal',
        category: 'Journals',
        title: 'Mood journal',
        intro: 'Name the weather inside without judging it.',
        sections: <_Section>[
          _Section('Right now', <String>[
            'The feeling',
            'Where it sits in the body',
            'What it might need',
          ]),
          _Section('Earlier', <String>['What changed the mood?']),
          _Section('Kind next step', <String>['Something small and possible']),
        ],
      ),
      _Seed(
        key: 'self_care_journal',
        name: 'Self-Care Journal',
        category: 'Journals',
        title: 'Self-care check-in',
        intro: 'Care is practical, not perfect.',
        sections: <_Section>[
          _Section('Body', <String>['Sleep', 'Food', 'Water', 'Movement']),
          _Section('Mind', <String>[
            'One worry',
            'One thing to look forward to',
          ]),
          _Section('Boundaries', <String>[
            'What can wait?',
            'What needs a no?',
          ]),
          _Section('Today I will', <String>['One kind action']),
        ],
      ),
      _Seed(
        key: 'memory_journal',
        name: 'Memory Journal',
        category: 'Journals',
        title: 'Memory journal',
        intro: 'Keep the details that photographs miss.',
        sections: <_Section>[
          _Section('A memory', <String>[
            'Where were you?',
            'Who was there?',
            'What could you hear or smell?',
          ]),
          _Section('Why it matters', <String>[
            'What does this memory keep for you?',
          ]),
          _Section('A line to remember', <String>[
            'One sentence spoken that day',
          ]),
        ],
      ),
      _Seed(
        key: 'growth_journal',
        name: 'Personal Growth Journal',
        category: 'Journals',
        title: 'Personal growth',
        intro: 'Look for the next honest step, not a perfect plan.',
        sections: <_Section>[
          _Section('Where I am', <String>[
            'What feels steady?',
            'What feels stuck?',
          ]),
          _Section('What I am learning', <String>['One lesson from this week']),
          _Section('Next step', <String>[
            'A small experiment',
            'A question to ask someone',
          ]),
        ],
      ),

      // Ideas (6).
      _Seed(
        key: 'quick_ideas',
        name: 'Quick Ideas',
        category: 'Ideas',
        title: 'Quick ideas',
        intro: 'Capture first. Sort later.',
        sections: <_Section>[
          _Section('Ideas', <String>[
            'A note title',
            'A small product',
            'A way to make a task easier',
          ]),
          _Section('Maybe', <String>[
            'Something to read',
            'Someone to ask',
          ], checklist: false),
        ],
      ),
      _Seed(
        key: 'random_thoughts',
        name: 'Random Thoughts',
        category: 'Ideas',
        title: 'Random thoughts',
        intro: 'A landing place for unfinished thinking.',
        sections: <_Section>[
          _Section('Loose thoughts', <String>[
            'What is on your mind?',
            'What keeps returning?',
          ]),
          _Section('Questions', <String>[
            'What would you ask if nobody minded?',
          ]),
        ],
      ),
      _Seed(
        key: 'story_ideas',
        name: 'Story Ideas',
        category: 'Ideas',
        title: 'Story ideas',
        intro: 'A character, a place, a problem.',
        sections: <_Section>[
          _Section('Premise', <String>[
            'Who wants what?',
            'What stands in the way?',
          ]),
          _Section('Scene', <String>['Where does it begin?', 'What changes?']),
          _Section('Lines', <String>[
            'A first sentence',
            'An image to return to',
          ]),
        ],
      ),
      _Seed(
        key: 'writing_ideas',
        name: 'Writing Ideas',
        category: 'Ideas',
        title: 'Writing ideas',
        intro: 'Small prompts for a blank page.',
        sections: <_Section>[
          _Section('Prompts', <String>[
            'A place you would revisit',
            'A lesson you learned late',
            'A person you misunderstood',
          ]),
          _Section('Form', <String>[
            'Short essay',
            'List',
            'Letter never sent',
          ]),
          _Section('Opening line', <String>[
            'Write one sentence with no pressure',
          ]),
        ],
      ),
      _Seed(
        key: 'song_ideas',
        name: 'Song & Lyric Ideas',
        category: 'Ideas',
        title: 'Song and lyric ideas',
        intro: 'Start with a phrase that sounds true.',
        sections: <_Section>[
          _Section('Title', <String>['A possible song title']),
          _Section('Mood', <String>[
            'Tempo',
            'Key words',
            'A sound to aim for',
          ]),
          _Section('Lines', <String>['A chorus line', 'A line for the bridge']),
        ],
      ),
      _Seed(
        key: 'recipe_ideas',
        name: 'Recipe Ideas',
        category: 'Ideas',
        title: 'Recipe ideas',
        intro: 'Ideas for the nights when cooking should be simple.',
        sections: <_Section>[
          _Section('From the pantry', <String>[
            'Pasta with something green',
            'Beans on toast, upgraded',
            'Rice bowl with eggs',
          ]),
          _Section('From the fridge', <String>[
            'Roast the vegetables',
            'Make a soup',
            'Use the leftover herbs',
          ]),
          _Section('Remember', <String>[
            'Salt early',
            'A little acid at the end',
          ]),
        ],
      ),
    ];

    return List<NoteTemplate>.unmodifiable(
      seeds.map((_Seed seed) => seed.build()),
    );
  }
}

class _Seed {
  _Seed({
    required this.key,
    required this.name,
    required this.category,
    required this.title,
    required this.intro,
    required this.sections,
  });

  final String key;
  final String name;
  final String category;
  final String title;
  final String intro;
  final List<_Section> sections;

  NoteTemplate build() {
    final List<Map<String, Object?>> ops = <Map<String, Object?>>[];
    final StringBuffer plain = StringBuffer();
    void add(String text, [Map<String, Object?>? attributes]) {
      ops.add(<String, Object?>{'insert': text, 'attributes': ?attributes});
      plain.write(text);
    }

    add('$intro\n');
    for (final _Section section in sections) {
      add('${section.heading}\n', <String, Object?>{'header': 2});
      for (final String line in section.lines) {
        add('$line\n', <String, Object?>{
          'list': section.checklist ? 'unchecked' : 'bullet',
        });
      }
      add('\n');
    }
    return NoteTemplate(
      key: key,
      name: name,
      category: category,
      noteTitle: title,
      contentDelta: jsonEncode(ops),
      plainText: plain.toString().trim(),
      noteType: 'rich',
      styleJson: jsonEncode(<String, Object?>{
        'fontKey': key == 'gratitude_journal' ? 'caveat' : 'manrope',
        'fontSize': 16,
        'lineHeight': 1.4,
      }),
    );
  }
}

class _Section {
  const _Section(this.heading, this.lines, {this.checklist = true});

  final String heading;
  final List<String> lines;
  final bool checklist;
}
