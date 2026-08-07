import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../features/events/event_detail_page.dart';
import '../features/events/event_form_page.dart';
import '../features/home/home_page.dart';
import '../features/pets/album_page.dart';
import '../features/pets/pet_detail_page.dart';
import '../features/pets/pet_form_page.dart';
import '../features/pets/pets_page.dart';
import '../features/schedule/reminder_form_page.dart';
import '../features/schedule/reminders_list_page.dart';
import '../features/schedule/schedule_page.dart';
import '../features/settings/changelog_page.dart';
import '../features/settings/privacy_onboarding_page.dart';
import '../features/settings/privacy_policy_page.dart';
import '../features/settings/settings_page.dart';
import '../features/settings/species_detail_page.dart';
import '../features/settings/species_onboarding_page.dart';
import '../features/settings/species_page.dart';
import '../features/stats/expense_form_page.dart';
import '../features/stats/ledger_page.dart';
import '../features/stats/stats_charts_manage_page.dart';
import '../features/stats/stats_page.dart';
import '../features/timeline/timeline_page.dart';
import '../app/theme/app_colors.dart';
import '../core/constants/app_constants.dart';
import '../data/repositories/providers.dart';
import '../shared/widgets/app_bottom_nav_bar.dart';

final _rootKey = GlobalKey<NavigatorState>();

GlobalKey<NavigatorState> get rootNavigatorKey => _rootKey;

/// 带嵌套二级页的 Tab 分支 Navigator，切走时 pop 回根以释放页面
final _homeBranchKey = GlobalKey<NavigatorState>(debugLabel: 'branch-home');
final _petsBranchKey = GlobalKey<NavigatorState>(debugLabel: 'branch-pets');
final _statsBranchKey = GlobalKey<NavigatorState>(debugLabel: 'branch-stats');
final _settingsBranchKey = GlobalKey<NavigatorState>(
  debugLabel: 'branch-settings',
);

final routerProvider = Provider<GoRouter>((ref) {
  return GoRouter(
    navigatorKey: _rootKey,
    initialLocation: '/home',
    redirect: (context, state) async {
      final loc = state.matchedLocation;
      final settings = ref.read(settingsRepositoryProvider);
      final privacyDone = await settings.get(
        AppConstants.settingPrivacyAccepted,
        fallback: '0',
      );
      final speciesDone = await settings.get(
        AppConstants.settingSpeciesOnboardingDone,
        fallback: '0',
      );

      // 1) 先签隐私政策
      if (privacyDone != '1') {
        if (loc != '/onboarding/privacy') return '/onboarding/privacy';
        return null;
      }
      // 2) 再物种选择
      if (speciesDone != '1') {
        if (loc != '/onboarding/species') return '/onboarding/species';
        return null;
      }
      // 已完成引导时，禁止再进 onboarding
      if (loc.startsWith('/onboarding')) return '/home';
      return null;
    },
    routes: [
      GoRoute(
        parentNavigatorKey: _rootKey,
        path: '/onboarding/privacy',
        builder: (context, state) => const PrivacyOnboardingPage(),
      ),
      GoRoute(
        parentNavigatorKey: _rootKey,
        path: '/onboarding/species',
        builder: (context, state) => const SpeciesOnboardingPage(),
      ),
      StatefulShellRoute.indexedStack(
        builder: (context, state, navigationShell) {
          return AppShell(navigationShell: navigationShell);
        },
        branches: [
          StatefulShellBranch(
            navigatorKey: _homeBranchKey,
            routes: [
              GoRoute(
                path: '/home',
                builder: (context, state) => const HomePage(),
                routes: [
                  GoRoute(
                    path: 'timeline',
                    builder: (context, state) {
                      final petId = int.tryParse(
                        state.uri.queryParameters['petId'] ?? '',
                      );
                      return TimelinePage(initialPetId: petId);
                    },
                  ),
                ],
              ),
            ],
          ),
          StatefulShellBranch(
            routes: [
              GoRoute(
                path: '/schedule',
                builder: (context, state) => const SchedulePage(),
              ),
            ],
          ),
          StatefulShellBranch(
            navigatorKey: _petsBranchKey,
            routes: [
              GoRoute(
                path: '/pets',
                builder: (context, state) => const PetsPage(),
                routes: [
                  GoRoute(
                    path: 'new',
                    builder: (context, state) => const PetFormPage(),
                  ),
                  GoRoute(
                    path: 'album',
                    builder: (context, state) {
                      final petId = int.tryParse(
                        state.uri.queryParameters['petId'] ?? '',
                      );
                      return AlbumPage(initialPetId: petId);
                    },
                  ),
                  GoRoute(
                    path: ':petId',
                    builder: (context, state) {
                      final id = int.parse(state.pathParameters['petId']!);
                      return PetDetailPage(petId: id);
                    },
                    routes: [
                      GoRoute(
                        path: 'edit',
                        builder: (context, state) {
                          final id = int.parse(state.pathParameters['petId']!);
                          return PetFormPage(petId: id);
                        },
                      ),
                    ],
                  ),
                ],
              ),
            ],
          ),
          StatefulShellBranch(
            navigatorKey: _statsBranchKey,
            routes: [
              GoRoute(
                path: '/stats',
                builder: (context, state) => const StatsPage(),
                routes: [
                  GoRoute(
                    path: 'charts',
                    builder: (context, state) => const StatsChartsManagePage(),
                  ),
                  GoRoute(
                    path: 'ledger',
                    builder: (context, state) => const LedgerPage(),
                    routes: [
                      GoRoute(
                        path: 'new',
                        builder: (context, state) => const ExpenseFormPage(),
                      ),
                      GoRoute(
                        path: ':id/edit',
                        builder: (context, state) {
                          final id = int.parse(state.pathParameters['id']!);
                          return ExpenseFormPage(expenseId: id);
                        },
                      ),
                    ],
                  ),
                ],
              ),
            ],
          ),
          StatefulShellBranch(
            navigatorKey: _settingsBranchKey,
            routes: [
              GoRoute(
                path: '/settings',
                builder: (context, state) => const SettingsPage(),
                routes: [
                  GoRoute(
                    path: 'species',
                    builder: (context, state) => const SpeciesPage(),
                    routes: [
                      GoRoute(
                        path: ':code',
                        builder: (context, state) {
                          final code = state.pathParameters['code']!;
                          return SpeciesDetailPage(speciesCode: code);
                        },
                      ),
                    ],
                  ),
                  GoRoute(
                    path: 'changelog',
                    builder: (context, state) => const ChangelogPage(),
                  ),
                  GoRoute(
                    path: 'privacy',
                    builder: (context, state) => const PrivacyPolicyPage(),
                  ),
                ],
              ),
            ],
          ),
        ],
      ),
      GoRoute(
        parentNavigatorKey: _rootKey,
        path: '/events/new',
        builder: (context, state) {
          return EventFormPage(
            initialTypeCode: state.uri.queryParameters['type'],
            initialPetId: int.tryParse(
              state.uri.queryParameters['petId'] ?? '',
            ),
            completeReminderId: int.tryParse(
              state.uri.queryParameters['reminderId'] ?? '',
            ),
          );
        },
      ),
      GoRoute(
        parentNavigatorKey: _rootKey,
        path: '/events/:eventId',
        builder: (context, state) {
          final id = int.parse(state.pathParameters['eventId']!);
          return EventDetailPage(eventId: id);
        },
      ),
      GoRoute(
        parentNavigatorKey: _rootKey,
        path: '/reminders',
        builder: (context, state) => const RemindersListPage(),
        routes: [
          GoRoute(
            path: 'new',
            builder: (context, state) => const ReminderFormPage(),
          ),
          GoRoute(
            path: ':id/edit',
            builder: (context, state) {
              final id = int.parse(state.pathParameters['id']!);
              return ReminderFormPage(reminderId: id);
            },
          ),
        ],
      ),
    ],
  );
});

class AppShell extends StatelessWidget {
  const AppShell({super.key, required this.navigationShell});

  final StatefulNavigationShell navigationShell;

  static GlobalKey<NavigatorState>? _branchKey(int index) => switch (index) {
    0 => _homeBranchKey,
    2 => _petsBranchKey,
    3 => _statsBranchKey,
    4 => _settingsBranchKey,
    _ => null,
  };

  /// 将指定 Tab 分支的二级栈清回根页并释放页面
  static void _popBranchToRoot(int branchIndex) {
    final nav = _branchKey(branchIndex)?.currentState;
    if (nav == null) return;
    while (nav.canPop()) {
      nav.pop();
    }
  }

  void _onTabSelected(int index) {
    final current = navigationShell.currentIndex;
    if (index != current) {
      // 离开当前 Tab：立刻清掉其二级页（宠物详情、物种管理等）
      _popBranchToRoot(current);
    }
    // 进入目标 Tab：始终落到该 Tab 主页（再点一次当前 Tab 也回主页）
    navigationShell.goBranch(index, initialLocation: true);
  }

  @override
  Widget build(BuildContext context) {
    final colors = context.appColors;
    return Scaffold(
      body: navigationShell,
      bottomNavigationBar: ColoredBox(
        color: colors.surface,
        child: SafeArea(
          top: false,
          child: AppBottomNavBar(
            selectedIndex: navigationShell.currentIndex,
            onSelect: _onTabSelected,
          ),
        ),
      ),
    );
  }
}
