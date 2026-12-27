import 'package:flutter/material.dart';

import '../../core/theme/app_colors.dart';
import '../../domain/models/resume.dart';
import '../editor/user_details_editor_screen.dart';
import '../profile/profile_screen.dart';
import '../resumes_list/resumes_home_screen.dart';
import '../smart_phrases/smart_tools_screen.dart';
import '../tour/app_tour.dart';
import 'create_launchpad_screen.dart';

class MainShellScreen extends StatefulWidget {
  const MainShellScreen({this.showTour = false, super.key});

  /// Shows the guided tour on the first visit.
  final bool showTour;

  @override
  State<MainShellScreen> createState() => _MainShellScreenState();
}

class _MainShellScreenState extends State<MainShellScreen> {
  int _selectedIndex = 0;
  bool _touring = false;
  final _createKey = GlobalKey();
  final _importKey = GlobalKey();
  final _navKey = GlobalKey();

  @override
  void initState() {
    super.initState();
    tourReplayRequests.addListener(_startTour);
    if (widget.showTour) {
      isTourPending().then((pending) {
        if (pending && mounted) _startTour();
      });
    }
  }

  @override
  void dispose() {
    tourReplayRequests.removeListener(_startTour);
    super.dispose();
  }

  void _startTour() {
    setState(() => _selectedIndex = 0);
    // Wait for Home to be laid out, and scroll its top buttons into view.
    WidgetsBinding.instance.addPostFrameCallback((_) async {
      final target = _createKey.currentContext;
      if (target != null)
        await Scrollable.ensureVisible(target, alignment: 0.2);
      if (mounted) setState(() => _touring = true);
    });
    WidgetsBinding.instance.scheduleFrame();
  }

  void _endTour() {
    setState(() => _touring = false);
    saveTourDone();
  }

  Rect? _navItem(int index) {
    final bar = tourRect(_navKey);
    if (bar == null) return null;
    final width = bar.width / 4;
    return Rect.fromLTWH(
      bar.left + width * index,
      bar.top,
      width,
      80,
    ).deflate(8);
  }

  late final _tourSteps = [
    TourStep(
      'Create your first CV',
      'Tap here, add your details and pick a design. It saves on your phone.',
          () => tourRect(_createKey),
    ),
    TourStep(
      'Already have a backup?',
      'Import a saved file and continue where you stopped.',
          () => tourRect(_importKey),
    ),
    TourStep(
      'Start from a design',
      'Choose a template first, then fill in your details.',
          () => _navItem(1),
    ),
    TourStep(
      'Smart tools',
      'Ready-made phrases, a cover letter builder and an ATS check.',
          () => _navItem(2),
    ),
    TourStep(
      'Settings',
      'Notifications, support and privacy. You can replay this tour here.',
          () => _navItem(3),
    ),
  ];

  void _selectTab(int index) {
    setState(() => _selectedIndex = index);
  }

  void _openCreatedResume(Resume resume) {
    final resumeId = resume.id;
    if (resumeId == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('The new resume could not be opened.')),
      );
      return;
    }
    setState(() => _selectedIndex = 0);
    Navigator.of(context).push<void>(
      MaterialPageRoute(
        builder: (context) => UserDetailsEditorScreen(resumeId: resumeId),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return PopScope(
      // Back on another tab returns to Home instead of closing the app.
      canPop: _selectedIndex == 0 && !_touring,
      onPopInvokedWithResult: (didPop, _) {
        if (!didPop && _touring) {
          _endTour();
        } else if (!didPop) {
          _selectTab(0);
        }
      },
      child: Stack(
        children: [
          Scaffold(
            backgroundColor: AppColors.background,
            body: IndexedStack(
              index: _selectedIndex,
              children: [
                ResumesHomeScreen(
                  onOpenProfile: () => _selectTab(3),
                  onOpenTools: () => _selectTab(2),
                  createKey: _createKey,
                  importKey: _importKey,
                ),
                CreateLaunchpadScreen(onResumeCreated: _openCreatedResume),
                const SmartToolsScreen(),
                ProfileScreen(),
              ],
            ),
            bottomNavigationBar: KeyedSubtree(
              key: _navKey,
              child: NavigationBar(
                key: const ValueKey('main_navigation'),
                selectedIndex: _selectedIndex,
                onDestinationSelected: _selectTab,
                backgroundColor: AppColors.surface,
                indicatorColor: const Color(0x332DD4BF),
                labelTextStyle: WidgetStateProperty.resolveWith(
                      (states) => TextStyle(
                    color: states.contains(WidgetState.selected)
                        ? AppColors.primary
                        : AppColors.secondaryText,
                    fontWeight: states.contains(WidgetState.selected)
                        ? FontWeight.w700
                        : FontWeight.w500,
                  ),
                ),
                destinations: const [
                  NavigationDestination(
                    icon: Icon(
                      Icons.home_outlined,
                      color: AppColors.secondaryText,
                    ),
                    selectedIcon: Icon(
                      Icons.home_rounded,
                      color: AppColors.primary,
                    ),
                    label: 'Home',
                  ),
                  NavigationDestination(
                    icon: Icon(
                      Icons.add_circle_outline,
                      color: AppColors.secondaryText,
                    ),
                    selectedIcon: Icon(
                      Icons.add_circle,
                      color: AppColors.primary,
                    ),
                    label: 'Create',
                  ),
                  NavigationDestination(
                    icon: Icon(
                      Icons.auto_awesome_outlined,
                      color: AppColors.secondaryText,
                    ),
                    selectedIcon: Icon(
                      Icons.auto_awesome,
                      color: AppColors.primary,
                    ),
                    label: 'Tools',
                  ),
                  NavigationDestination(
                    icon: Icon(
                      Icons.settings_outlined,
                      color: AppColors.secondaryText,
                    ),
                    selectedIcon: Icon(
                      Icons.settings,
                      color: AppColors.primary,
                    ),
                    label: 'Settings',
                  ),
                ],
              ),
            ),
          ),
          if (_touring) AppTourOverlay(steps: _tourSteps, onFinished: _endTour),
        ],
      ),
    );
  }
}
