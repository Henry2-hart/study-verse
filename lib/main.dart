import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:hive_flutter/hive_flutter.dart';

import 'features/focus/services/focus_audio_controller.dart';
import 'core/services/notification_service.dart';
import 'core/services/storage_service.dart';
import 'core/theme/app_theme.dart';
import 'features/collections/data/models/collection_model.dart';
import 'features/events/data/models/event_model.dart';
import 'features/notes/data/models/note_model.dart';
import 'features/auth/presentation/providers/auth_provider.dart';
import 'features/settings/providers/settings_provider.dart';
import 'features/settings/utils/display_name_resolver.dart';
import 'features/timetable/data/models/timetable_model.dart';
import 'routes/app_router.dart';
import 'package:firebase_core/firebase_core.dart';
import 'firebase_options.dart';


void main() async {
  WidgetsFlutterBinding.ensureInitialized();

  await Hive.initFlutter();

  Hive.registerAdapter(TimetableEntryAdapter());
  Hive.registerAdapter(EventEntryAdapter());
  Hive.registerAdapter(CollectionAdapter());
  Hive.registerAdapter(NoteAdapter());

  await Hive.openBox<Collection>('collectionsBox');
  await Hive.openBox<Note>('notesBox');
  await Hive.openBox<TimetableEntry>('timetable');
  await Hive.openBox<EventEntry>('events');

  await LocalStorage.init();
  await NotificationService.init();
  await FocusAudioController.instance.init();
   await Firebase.initializeApp(
    options: DefaultFirebaseOptions.currentPlatform,
  );

  // Dynamic Links support removed — no initialization here.

  // Google Mobile Ads integration removed

  runApp(const ProviderScope(child: StudyVerseApp()));
}

class StudyVerseApp extends ConsumerWidget {
  const StudyVerseApp({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final settings = ref.watch(settingsProvider);
    ref.listen(authStateProvider, (previous, next) {
      final user = next.valueOrNull;
      final accountName = DisplayNameResolver.normalize(user?.displayName);
      if (accountName == null) {
        return;
      }

      final localName = ref.read(settingsProvider).displayName;
      if (DisplayNameResolver.isPlaceholder(localName)) {
        ref.read(settingsProvider.notifier).setDisplayName(accountName);
      }
    });

    return MaterialApp.router(
      debugShowCheckedModeBanner: false,
      title: 'StudyVerse',
      theme: AppTheme.lightTheme,
      darkTheme: AppTheme.darkTheme,
      themeMode: settings.themeMode,
      routerConfig: router,
    );
  }
}
