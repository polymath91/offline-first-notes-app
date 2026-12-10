import 'package:flutter/material.dart';

/// Original help copy for the offline help center and FAQ.
@immutable
class HelpTopic {
  const HelpTopic({
    required this.id,
    required this.group,
    required this.title,
    required this.summary,
    required this.body,
    required this.icon,
    this.route,
    this.faqId,
  });

  final String id;
  final String group;
  final String title;
  final String summary;
  final String body;
  final IconData icon;
  final String? route;
  final String? faqId;

  bool matches(String query) {
    final String haystack = '$title $summary $body $group'.toLowerCase();
    return haystack.contains(query);
  }
}

@immutable
class FaqEntry {
  const FaqEntry({
    required this.id,
    required this.question,
    required this.answer,
    this.route,
  });

  final String id;
  final String question;
  final String answer;
  final String? route;

  bool matches(String query) {
    return '$question $answer'.toLowerCase().contains(query);
  }
}

abstract final class HelpContent {
  static const List<HelpTopic> topics = <HelpTopic>[
    HelpTopic(
      id: 'create_note',
      group: 'Getting started',
      title: 'Create a note',
      summary: 'Start with text, a checklist, a drawing, or a voice note.',
      body:
          'Tap the new-note button on the home screen and choose a capture type. '
          'The editor saves as you write, so you can close it without losing work.',
      icon: Icons.edit_note_rounded,
      route: '/home?capture=text',
    ),
    HelpTopic(
      id: 'checklists',
      group: 'Getting started',
      title: 'Use checklists',
      summary: 'Turn a list into something you can tick off.',
      body:
          'Checklist notes keep a checkbox on every row. Add, indent, reorder, and '
          'complete rows. The note card shows a small checklist marker and progress.',
      icon: Icons.checklist_rounded,
      route: '/home?capture=checklist',
    ),
    HelpTopic(
      id: 'drawing',
      group: 'Getting started',
      title: 'Draw and sketch',
      summary: 'Use the drawing studio for handwritten notes and diagrams.',
      body:
          'Pick a paper, pen, color, and pattern. Strokes are stored with the note '
          'and can be exported as an image or attached to a page.',
      icon: Icons.brush_rounded,
      route: '/home?capture=drawing',
    ),
    HelpTopic(
      id: 'search',
      group: 'Finding things',
      title: 'Search every note',
      summary: 'Search titles, text, tags, and categories in one place.',
      body:
          'Open search from the home toolbar. Locked note bodies stay private until '
          'you unlock them, and recent searches can be cleared at any time.',
      icon: Icons.search_rounded,
      route: '/search',
    ),
    HelpTopic(
      id: 'categories',
      group: 'Organizing',
      title: 'Categories',
      summary: 'Group notes by area of life or work.',
      body:
          'Categories appear in the sidebar with note counts. Each category has a '
          'name, color, and optional description. Deleting a category never deletes its notes.',
      icon: Icons.folder_outlined,
      route: '/categories',
    ),
    HelpTopic(
      id: 'tags',
      group: 'Organizing',
      title: 'Tags',
      summary: 'Connect notes across categories.',
      body:
          'A note can carry several tags. Tags are useful for projects, moods, or '
          'anything that crosses category boundaries. Removing a tag keeps the note.',
      icon: Icons.sell_outlined,
      route: '/tags',
    ),
    HelpTopic(
      id: 'reminders',
      group: 'Time',
      title: 'Reminders',
      summary: 'Make a note come back at the right moment.',
      body:
          'Open a note’s options and choose Reminder. Set a date, time, repeat rule, '
          'and ringtone. Reminders are local notifications; no account is required.',
      icon: Icons.alarm_rounded,
      route: '/reminders',
    ),
    HelpTopic(
      id: 'calendar',
      group: 'Time',
      title: 'Calendar',
      summary: 'Browse notes by the day they were created.',
      body:
          'The calendar shows note dots for each day. Tap a day to see its notes, '
          'or start a new note for that date.',
      icon: Icons.calendar_month_rounded,
      route: '/calendar',
    ),
    HelpTopic(
      id: 'widgets',
      group: 'Home screen',
      title: 'Home screen widgets',
      summary:
          'Keep a note, calendar, category, or shortcut on your home screen.',
      body:
          'Open Widgets in Settings to preview and add a widget. Every style is free. '
          'If your launcher does not support a widget, add it from the system widget picker.',
      icon: Icons.widgets_outlined,
      route: '/settings/widgets',
    ),
    HelpTopic(
      id: 'locks',
      group: 'Privacy',
      title: 'Locks and privacy',
      summary: 'Protect the app, a note, or a category.',
      body:
          'Set a PIN, pattern, or password, and optionally enable biometrics. Locked '
          'notes show a redacted preview and are excluded from full-text search until unlocked.',
      icon: Icons.shield_outlined,
      route: '/settings/locks',
    ),
    HelpTopic(
      id: 'backup',
      group: 'Data',
      title: 'Backup and restore',
      summary: 'Make a local archive you control.',
      body:
          'Create a backup from Settings. The archive includes notes, attachments, '
          'drawings, templates, and settings. Restore validates the archive before replacing anything.',
      icon: Icons.cloud_upload_outlined,
      route: '/settings/backup',
    ),
    HelpTopic(
      id: 'import',
      group: 'Data',
      title: 'Import notes',
      summary: 'Bring in DOCX, Markdown, or plain text.',
      body:
          'Choose a file, preview what will be created, and confirm. Duplicate titles '
          'are allowed; imports never overwrite existing notes.',
      icon: Icons.upload_file_rounded,
      route: '/settings/import',
    ),
    HelpTopic(
      id: 'sync',
      group: 'Data',
      title: 'Google Drive sync',
      summary: 'Optional snapshots in your own Drive app-data folder.',
      body:
          'Sync is opt-in. MyNotes stores a manifest and note payloads in your Drive '
          'app-data folder. Conflicts create a recoverable copy rather than overwriting silently.',
      icon: Icons.cloud_outlined,
      route: '/settings/sync',
    ),
    HelpTopic(
      id: 'notifications',
      group: 'Time',
      title: 'Notification settings',
      summary: 'Control reminders, snooze, and ringtones.',
      body:
          'The master switch turns reminder notifications on or off. Android may ask '
          'for exact-alarm permission so a reminder can fire at the chosen minute.',
      icon: Icons.notifications_active_outlined,
      route: '/settings/notifications',
    ),
    HelpTopic(
      id: 'language',
      group: 'Appearance',
      title: 'Language and direction',
      summary: 'Choose one of 27 languages, including right-to-left layouts.',
      body:
          'Open Settings → Language. System default follows your device. Arabic and '
          'Persian switch the whole layout to right-to-left automatically.',
      icon: Icons.translate_rounded,
      route: '/settings/language',
    ),
    HelpTopic(
      id: 'achievements',
      group: 'Appearance',
      title: 'Achievements',
      summary: 'See the milestones your writing has reached.',
      body:
          'Achievements are calculated from local notes, words, active days, and '
          'drawings. They never unlock or lock a feature, and nothing is uploaded.',
      icon: Icons.workspace_premium_rounded,
      route: '/settings/achievements',
    ),
    HelpTopic(
      id: 'export_print',
      group: 'Data',
      title: 'Export and print',
      summary: 'Share text, a PDF, or an image of a note.',
      body:
          'Open a note’s options and choose Export and print. You can copy text, '
          'share a PDF, print, or save an image card.',
      icon: Icons.picture_as_pdf_outlined,
      faqId: 'export',
    ),
    HelpTopic(
      id: 'restore_note',
      group: 'Data',
      title: 'Recover a deleted note',
      summary: 'Trash keeps notes for 30 days.',
      body:
          'Open Trash from the sidebar, select a note, and restore it. Notes older '
          'than 30 days are removed automatically unless you restore them first.',
      icon: Icons.restore_rounded,
      faqId: 'restore',
    ),
    HelpTopic(
      id: 'report',
      group: 'Support',
      title: 'Report an issue',
      summary: 'Send diagnostics and screenshots only when you choose.',
      body:
          'The report screen lets you pick a category, attach selected notes, add '
          'screenshots, and decide whether to include local diagnostics.',
      icon: Icons.bug_report_outlined,
      route: '/settings/help/report',
    ),
  ];

  static const List<FaqEntry> faqs = <FaqEntry>[
    FaqEntry(
      id: 'local',
      question: 'Where are my notes stored?',
      answer:
          'Notes live in a local database on your device, with attachments in the '
          'app’s private storage. Nothing is uploaded unless you start an optional '
          'backup or sync. You can export or delete your data at any time.',
      route: '/settings/about',
    ),
    FaqEntry(
      id: 'backup',
      question: 'How does backup work?',
      answer:
          'A backup is a single archive containing a manifest, notes, categories, '
          'tags, templates, settings, achievements, attachments, and drawings. '
          'MyNotes checks the archive before restoring and keeps a pre-restore copy.',
      route: '/settings/backup',
    ),
    FaqEntry(
      id: 'restore',
      question: 'Can I recover a note I deleted?',
      answer:
          'Yes, for 30 days. Open Trash, select the note, and choose Restore. '
          'After 30 days the note is removed permanently. If you have a backup, '
          'you can also restore from that archive.',
      route: '/home',
    ),
    FaqEntry(
      id: 'sync',
      question: 'Will sync overwrite my notes?',
      answer:
          'No. Conflicts are detected per note. If both devices changed the same '
          'note, MyNotes creates a conflict copy with a timestamp in the title and '
          'keeps both versions. Nothing is deleted silently.',
      route: '/settings/sync',
    ),
    FaqEntry(
      id: 'locks',
      question: 'What if I forget my PIN or pattern?',
      answer:
          'Open the lock screen and choose recovery. If you set a security question '
          'or recovery email, it can reset the secret. Without recovery details, a '
          'local reset would remove the protected data, so keep a backup.',
      route: '/settings/locks',
    ),
    FaqEntry(
      id: 'widgets',
      question: 'Why did my widget not update?',
      answer:
          'Widgets refresh when a note changes, at midnight, and after a timezone '
          'change. Some launchers throttle background updates. Open the widget '
          'settings and save once to force a refresh.',
      route: '/settings/widgets',
    ),
    FaqEntry(
      id: 'reminders',
      question: 'Why did a reminder arrive late?',
      answer:
          'Battery optimization can delay background work. Allow exact alarms and '
          'disable battery restrictions for MyNotes in system settings. Reminders '
          'still fire, but Android may batch them when the device is idle.',
      route: '/settings/notifications',
    ),
    FaqEntry(
      id: 'import',
      question: 'Which files can I import?',
      answer:
          'DOCX, Markdown, plain text, and MyNotes archives. Headings, lists, '
          'checkboxes, images, and links are mapped where the format supports them. '
          'A preview is shown before anything is created.',
      route: '/settings/import',
    ),
    FaqEntry(
      id: 'export',
      question: 'How do I export or print a note?',
      answer:
          'Open the note, tap More, and choose Export and print. You can copy text, '
          'share a PDF, print through the system dialog, or save an image card. '
          'Backgrounds and fonts are preserved where the format allows.',
      route: '/home',
    ),
    FaqEntry(
      id: 'categories',
      question: 'What is the difference between categories and tags?',
      answer:
          'A note belongs to at most one category, which is useful for broad areas '
          'such as Work or Personal. A note can have many tags, which are better for '
          'projects and cross-cutting ideas.',
      route: '/categories',
    ),
    FaqEntry(
      id: 'achievements',
      question: 'How are achievements calculated?',
      answer:
          'MyNotes counts notes, words, active days, and saved drawings on this '
          'device. Medals are cosmetic. They do not unlock features or change what '
          'you can do, and the numbers stay local.',
      route: '/settings/achievements',
    ),
    FaqEntry(
      id: 'language',
      question: 'Can I change the language?',
      answer:
          'Yes. Open Settings → Language and choose from 27 languages. The core '
          'shell is translated; any untranslated string falls back to English. '
          'Arabic and Persian automatically use a right-to-left layout.',
      route: '/settings/language',
    ),
    FaqEntry(
      id: 'accessibility',
      question: 'Does MyNotes work with screen readers?',
      answer:
          'Yes. Buttons and note cards have labels, dialogs keep focus inside, and '
          'touch targets are at least 48 dp. Text can scale up to 200 percent, and '
          'keyboard shortcuts are available on the home screen.',
      route: '/settings',
    ),
    FaqEntry(
      id: 'privacy',
      question: 'Do you collect analytics or crash reports?',
      answer:
          'No. There are no analytics, advertising, tracking, or automatic crash '
          'reporting SDKs. Errors are written to a local log that you can copy or '
          'clear from About. Network access is used only for actions you start.',
      route: '/settings/about',
    ),
    FaqEntry(
      id: 'export_lock',
      question: 'Can I share a locked note?',
      answer:
          'Only after unlocking it. Locked previews are redacted, search excludes '
          'the body, and exports ask you to unlock first. Backups preserve the lock '
          'so a restored note stays protected.',
      route: '/settings/locks',
    ),
  ];
}
