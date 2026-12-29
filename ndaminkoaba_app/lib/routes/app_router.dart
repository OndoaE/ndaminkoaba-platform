import 'package:flutter/widgets.dart';
import 'package:go_router/go_router.dart';

import '../core/navigation/navigator_key.dart';
import '../core/services/storage_service.dart';
import '../features/practice_session/presentation/practice_session_screen.dart';
import '../features/admin/presentation/admin_bible_chapter_screen.dart';
import '../features/admin/presentation/admin_bible_images_screen.dart';
import '../features/admin/presentation/admin_book_editor_screen.dart';
import '../features/admin/presentation/admin_book_management_screen.dart';
import '../features/admin/presentation/admin_certificates_screen.dart';
import '../features/admin/presentation/admin_content_hub_screen.dart';
import '../features/admin/presentation/admin_daily_management_screen.dart';
import '../features/admin/presentation/admin_course_management_screen.dart';
import '../features/admin/presentation/admin_course_wizard_screen.dart';
import '../features/admin/presentation/admin_create_user_screen.dart';
import '../features/admin/presentation/admin_global_dashboard_screen.dart';
import '../features/admin/presentation/admin_history_screen.dart';
import '../features/admin/presentation/admin_knowledge_screen.dart';
import '../features/admin/presentation/admin_language_dashboard_screen.dart';
import '../features/admin/presentation/admin_language_management_screen.dart';
import '../features/admin/presentation/admin_lesson_editor_screen.dart';
import '../features/admin/presentation/admin_lesson_images_screen.dart';
import '../features/admin/presentation/admin_lesson_management_screen.dart';
import '../features/admin/presentation/admin_module_management_screen.dart';
import '../features/admin/presentation/admin_new_lesson_screen.dart';
import '../features/admin/presentation/admin_new_quiz_screen.dart';
import '../features/admin/presentation/admin_notifications_screen.dart';
import '../features/admin/presentation/admin_profile_screen.dart';
import '../features/admin/presentation/admin_quiz_builder_screen.dart';
import '../features/admin/presentation/admin_quiz_management_screen.dart';
import '../features/admin/presentation/admin_users_screen.dart';
import '../features/admin/presentation/admin_syllabary_management_screen.dart';
import '../features/admin/presentation/admin_vocabulary_management_screen.dart';
import '../features/auth/presentation/login_screen.dart';
import '../features/auth/presentation/register_screen.dart';
import '../features/auth/presentation/welcome_screen.dart';
import '../features/language/presentation/language_selection_screen.dart';
import '../features/languages/presentation/continue_learning_screen.dart';
import '../features/languages/presentation/learning_language_selection_screen.dart';
import '../features/bible/presentation/bible_books_screen.dart';
import '../features/bible/presentation/bible_chapters_screen.dart';
import '../features/bible/presentation/bible_reader_screen.dart';
import '../features/bookmarks/presentation/bookmarks_screen.dart';
import '../features/books/presentation/book_reader_screen.dart';
import '../features/books/presentation/books_screen.dart';
import '../features/certificates/presentation/certificate_detail_screen.dart';
import '../features/certificates/presentation/certificates_screen.dart';
import '../features/certificates/presentation/verify_certificate_screen.dart';
import '../features/courses/presentation/courses_screen.dart';
import '../features/courses/presentation/course_detail_screen.dart';
import '../features/dashboard/presentation/dashboard_screen.dart';
import '../features/history/presentation/history_screen.dart';
import '../features/learning/presentation/learn_hub_screen.dart';
import '../features/learning/presentation/my_learning_screen.dart';
import '../features/lessons/presentation/lesson_screen.dart';
import '../features/lessons/presentation/lessons_hub_screen.dart';
import '../features/nnanga/presentation/nnanga_screen.dart';
import '../features/practice/presentation/practice_screen.dart';
import '../features/profile/presentation/profile_screen.dart';
import '../features/quiz/presentation/quiz_screen.dart';
import '../features/splash/presentation/splash_screen.dart';
import '../features/vocabulary/presentation/vocabulary_screen.dart';
import '../features/syllabary/presentation/syllabary_alphabet_screen.dart';
import '../features/syllabary/presentation/syllabary_chart_screen.dart';

/// Every admin screen was previously reachable by any logged-in account
/// simply by navigating (typing the URL, a deep link, browser back/forward
/// on web) to an `/admin/**` path -- nothing in this router, `AdminShell`,
/// or the individual admin screens checked the caller's role before
/// rendering, so a LEARNER account could open real admin screens, and many
/// populated with real data since several of the underlying GET endpoints
/// are intentionally public reads (courses/lessons/vocabulary/etc.), not
/// role-guarded. This redirect closes that: every `/admin/**` navigation
/// is checked against the signed-in account's role (cached at login by
/// `StorageService.saveRole`, the same value `post_login.dart`/
/// `splash_screen.dart` already use to decide whether to route an admin
/// there in the first place) before GoRouter lets it through.
///
/// Deliberately one-directional: an ADMIN account is never blocked from a
/// learner-facing route (e.g. the Lesson Editor's "Preview (Learner
/// View)" button pushes the real learner `LessonScreen`) -- only
/// `/admin/**` itself is gated, matching exactly what was asked: a learner
/// must never reach the admin dashboard, not that an admin can never look
/// at a learner screen.
Future<String?> _adminRouteGuard(BuildContext context, GoRouterState state) async {
  if (!state.matchedLocation.startsWith('/admin')) return null;

  final token = await StorageService.getToken();
  if (token == null) return '/login';

  final role = await StorageService.getRole();
  if (role != 'ADMIN') return '/dashboard';

  return null;
}

final appRouter = GoRouter(
  navigatorKey: rootNavigatorKey,
  initialLocation: '/',
  redirect: _adminRouteGuard,
  routes: [
    GoRoute(path: '/', builder: (context, state) => const SplashScreen()),
    GoRoute(
      path: '/language-select',
      builder: (context, state) => const LanguageSelectionScreen(),
    ),
    GoRoute(
      path: '/app-language',
      builder: (context, state) =>
          const LanguageSelectionScreen(fromSettings: true),
    ),
    GoRoute(path: '/login', builder: (context, state) => const LoginScreen()),
    GoRoute(
      path: '/select-learning-language',
      builder: (context, state) => const LearningLanguageSelectionScreen(),
    ),
    GoRoute(
      path: '/continue-learning',
      // The language id travels in `extra`, which does not survive a browser
      // refresh or a pasted link. Without it, hand back to the splash screen,
      // which works the destination out again from stored state.
      redirect: (context, state) => state.extra is String ? null : '/',
      builder: (context, state) {
        final languageId = state.extra as String;
        return ContinueLearningScreen(languageId: languageId);
      },
    ),
    GoRoute(
      path: '/register',
      builder: (context, state) => const RegisterScreen(),
    ),
    GoRoute(
      path: '/welcome',
      builder: (context, state) {
        final fullName = state.extra as String? ?? 'there';
        return WelcomeScreen(fullName: fullName);
      },
    ),

    // Learner
    GoRoute(
      path: '/dashboard',
      builder: (context, state) => const DashboardScreen(),
    ),
    GoRoute(
      path: '/courses',
      builder: (context, state) => const CoursesScreen(),
    ),
    GoRoute(
      path: '/courses/:id',
      builder: (context, state) {
        final courseId = state.pathParameters['id']!;
        return CourseDetailScreen(courseId: courseId);
      },
    ),
    GoRoute(
      path: '/courses/:courseId/lessons/:lessonId',
      builder: (context, state) {
        final courseId = state.pathParameters['courseId']!;
        final lessonId = state.pathParameters['lessonId']!;

        // The key makes moving to another lesson load it from scratch.
        return LessonScreen(
          key: ValueKey(lessonId),
          courseId: courseId,
          lessonId: lessonId,
        );
      },
    ),
    GoRoute(
      path: '/courses/:courseId/lessons/:lessonId/quiz',
      builder: (context, state) {
        final courseId = state.pathParameters['courseId']!;
        final lessonId = state.pathParameters['lessonId']!;

        return QuizScreen(courseId: courseId, lessonId: lessonId);
      },
    ),
    GoRoute(
      path: '/my-learning',
      builder: (context, state) => const MyLearningScreen(),
    ),
    GoRoute(
      path: '/lessons',
      builder: (context, state) => const LessonsHubScreen(),
    ),
    GoRoute(
      path: '/learn',
      builder: (context, state) => const LearnHubScreen(),
    ),
    GoRoute(
      path: '/practice-words',
      builder: (context, state) => PracticeSessionScreen(
        lessonId: state.uri.queryParameters['lessonId'],
      ),
    ),
    GoRoute(
      path: '/practice',
      builder: (context, state) => const PracticeScreen(),
    ),
    GoRoute(
      path: '/vocabulary',
      builder: (context, state) => const VocabularyScreen(),
    ),
    GoRoute(
      path: '/syllabary',
      builder: (context, state) => const SyllabaryAlphabetScreen(),
    ),
    GoRoute(
      path: '/syllabary/:letter',
      builder: (context, state) {
        final letter = state.pathParameters['letter']!;
        return SyllabaryChartScreen(letter: letter);
      },
    ),
    GoRoute(path: '/nnanga', builder: (context, state) => const NnangaScreen()),
    // Public: where a certificate's QR code and verification link lead.
    GoRoute(
      path: '/verify/:code',
      builder: (context, state) =>
          VerifyCertificateScreen(code: state.pathParameters['code']!),
    ),
    GoRoute(
      path: '/certificates',
      builder: (context, state) => const CertificatesScreen(),
    ),
    GoRoute(
      path: '/certificates/:id',
      builder: (context, state) {
        final id = state.pathParameters['id']!;
        return CertificateDetailScreen(certificateId: id);
      },
    ),
    GoRoute(
      path: '/profile',
      builder: (context, state) => const ProfileScreen(),
    ),
    GoRoute(
      path: '/bible',
      builder: (context, state) => const BibleBooksScreen(),
    ),
    GoRoute(
      path: '/bible/:book',
      builder: (context, state) {
        final book = Uri.decodeComponent(state.pathParameters['book']!);
        final displayName = state.extra as String?;
        return BibleChaptersScreen(book: book, displayName: displayName);
      },
    ),
    GoRoute(
      path: '/bible/:book/:chapter',
      builder: (context, state) {
        final book = Uri.decodeComponent(state.pathParameters['book']!);
        final chapter = int.parse(state.pathParameters['chapter']!);
        final displayName = state.extra as String?;
        return BibleReaderScreen(book: book, chapter: chapter, displayName: displayName);
      },
    ),
    GoRoute(
      path: '/books',
      builder: (context, state) => const BooksScreen(),
    ),
    GoRoute(
      path: '/books/:id',
      builder: (context, state) {
        final id = state.pathParameters['id']!;
        return BookReaderScreen(bookId: id);
      },
    ),
    GoRoute(
      path: '/bookmarks',
      builder: (context, state) => const BookmarksScreen(),
    ),
    GoRoute(
      path: '/history',
      builder: (context, state) => const HistoryScreen(),
    ),

    // Administrator — global (language-agnostic)
    GoRoute(
      path: '/admin',
      builder: (context, state) => const AdminGlobalDashboardScreen(),
    ),
    GoRoute(
      path: '/admin/users',
      builder: (context, state) => const AdminUsersScreen(),
    ),
    GoRoute(
      path: '/admin/users/new',
      builder: (context, state) => const AdminCreateUserScreen(),
    ),
    GoRoute(
      path: '/admin/notifications',
      builder: (context, state) => const AdminNotificationsScreen(),
    ),
    GoRoute(
      path: '/admin/profile',
      builder: (context, state) => const AdminProfileScreen(),
    ),
    GoRoute(
      path: '/admin/certificates',
      builder: (context, state) => const AdminCertificatesScreen(),
    ),
    GoRoute(
      path: '/admin/history',
      builder: (context, state) => const AdminHistoryScreen(),
    ),
    GoRoute(
      path: '/admin/languages',
      builder: (context, state) => const AdminLanguageManagementScreen(),
    ),
    GoRoute(
      path: '/admin/lessons/:lessonId/images',
      builder: (context, state) {
        final lessonId = state.pathParameters['lessonId']!;
        final lessonTitle = state.extra as String?;
        return AdminLessonImagesScreen(
          lessonId: lessonId,
          lessonTitle: lessonTitle,
        );
      },
    ),
    GoRoute(
      path: '/admin/lessons/:lessonId/quiz',
      builder: (context, state) {
        final lessonId = state.pathParameters['lessonId']!;
        final lessonTitle = state.extra as String?;
        return AdminQuizBuilderScreen(
          lessonId: lessonId,
          lessonTitle: lessonTitle,
        );
      },
    ),
    GoRoute(
      path: '/admin/lessons/:lessonId/edit',
      builder: (context, state) {
        final lessonId = state.pathParameters['lessonId']!;
        final lessonTitle = state.extra as String?;
        return AdminLessonEditorScreen(
          lessonId: lessonId,
          lessonTitle: lessonTitle,
        );
      },
    ),

    // Administrator — scoped to a single language
    GoRoute(
      path: '/admin/languages/:languageId',
      builder: (context, state) {
        final languageId = state.pathParameters['languageId']!;
        final languageName = state.extra as String?;
        return AdminLanguageDashboardScreen(languageId: languageId, languageName: languageName);
      },
    ),
    GoRoute(
      path: '/admin/languages/:languageId/courses',
      builder: (context, state) {
        final languageId = state.pathParameters['languageId']!;
        final languageName = state.extra as String?;
        return AdminContentHubScreen(languageId: languageId, languageName: languageName);
      },
    ),
    GoRoute(
      path: '/admin/languages/:languageId/courses/new',
      builder: (context, state) {
        final languageId = state.pathParameters['languageId']!;
        final languageName = state.extra as String?;
        return AdminCourseWizardScreen(languageId: languageId, languageName: languageName);
      },
    ),
    GoRoute(
      path: '/admin/languages/:languageId/courses/:id',
      builder: (context, state) {
        final languageId = state.pathParameters['languageId']!;
        final id = state.pathParameters['id']!;
        final languageName = state.extra as String?;
        return AdminCourseWizardScreen(courseId: id, languageId: languageId, languageName: languageName);
      },
    ),
    GoRoute(
      path: '/admin/languages/:languageId/lessons/new',
      builder: (context, state) {
        final languageId = state.pathParameters['languageId']!;
        final languageName = state.extra as String?;
        return AdminNewLessonScreen(languageId: languageId, languageName: languageName);
      },
    ),
    GoRoute(
      path: '/admin/languages/:languageId/quizzes/new',
      builder: (context, state) {
        final languageId = state.pathParameters['languageId']!;
        final languageName = state.extra as String?;
        return AdminNewQuizScreen(languageId: languageId, languageName: languageName);
      },
    ),
    GoRoute(
      path: '/admin/languages/:languageId/knowledge',
      builder: (context, state) {
        final languageId = state.pathParameters['languageId']!;
        final languageName = state.extra as String?;
        return AdminKnowledgeScreen(languageId: languageId, languageName: languageName);
      },
    ),

    // Content management (flat lists with full CRUD), scoped to a language
    GoRoute(
      path: '/admin/languages/:languageId/management/courses',
      builder: (context, state) {
        final languageId = state.pathParameters['languageId']!;
        final languageName = state.extra as String?;
        return AdminCourseManagementScreen(languageId: languageId, languageName: languageName);
      },
    ),
    GoRoute(
      path: '/admin/languages/:languageId/management/modules',
      builder: (context, state) {
        final languageId = state.pathParameters['languageId']!;
        final languageName = state.extra as String?;
        return AdminModuleManagementScreen(languageId: languageId, languageName: languageName);
      },
    ),
    GoRoute(
      path: '/admin/languages/:languageId/management/lessons',
      builder: (context, state) {
        final languageId = state.pathParameters['languageId']!;
        final languageName = state.extra as String?;
        return AdminLessonManagementScreen(languageId: languageId, languageName: languageName);
      },
    ),
    GoRoute(
      path: '/admin/languages/:languageId/management/vocabulary',
      builder: (context, state) {
        final languageId = state.pathParameters['languageId']!;
        final languageName = state.extra as String?;
        return AdminVocabularyManagementScreen(languageId: languageId, languageName: languageName);
      },
    ),
    GoRoute(
      path: '/admin/languages/:languageId/management/bible',
      builder: (context, state) {
        final languageId = state.pathParameters['languageId']!;
        final languageName = state.extra as String?;
        return AdminBibleChapterScreen(languageId: languageId, languageName: languageName);
      },
    ),
    GoRoute(
      path: '/admin/languages/:languageId/management/bible/images',
      builder: (context, state) {
        final languageId = state.pathParameters['languageId']!;
        final languageName = state.extra as String?;
        return AdminBibleImagesScreen(languageId: languageId, languageName: languageName);
      },
    ),
    GoRoute(
      path: '/admin/languages/:languageId/management/quizzes',
      builder: (context, state) {
        final languageId = state.pathParameters['languageId']!;
        final languageName = state.extra as String?;
        return AdminQuizManagementScreen(languageId: languageId, languageName: languageName);
      },
    ),
    GoRoute(
      path: '/admin/languages/:languageId/management/daily',
      builder: (context, state) {
        final languageId = state.pathParameters['languageId']!;
        final languageName = state.extra as String?;
        return AdminDailyManagementScreen(languageId: languageId, languageName: languageName);
      },
    ),
    GoRoute(
      path: '/admin/languages/:languageId/management/books',
      builder: (context, state) {
        final languageId = state.pathParameters['languageId']!;
        final languageName = state.extra as String?;
        return AdminBookManagementScreen(languageId: languageId, languageName: languageName);
      },
    ),
    GoRoute(
      path: '/admin/books/:bookId/edit',
      builder: (context, state) {
        final bookId = state.pathParameters['bookId']!;
        final bookTitle = state.extra as String?;
        return AdminBookEditorScreen(bookId: bookId, bookTitle: bookTitle);
      },
    ),
    GoRoute(
      path: '/admin/languages/:languageId/management/syllabary',
      builder: (context, state) {
        final languageId = state.pathParameters['languageId']!;
        final languageName = state.extra as String?;
        return AdminSyllabaryManagementScreen(languageId: languageId, languageName: languageName);
      },
    ),
  ],
);
