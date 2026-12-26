import 'package:flutter/material.dart';

import '../../core/theme/app_colors.dart';
import '../../domain/models/resume.dart';
import '../editor/user_details_editor_screen.dart';
import '../profile/profile_screen.dart';
import '../resumes_list/resumes_home_screen.dart';
import '../smart_phrases/smart_tools_screen.dart';
import 'create_launchpad_screen.dart';

class MainShellScreen extends StatefulWidget {
  const MainShellScreen({super.key});

  @override
  State<MainShellScreen> createState() => _MainShellScreenState();
}

class _MainShellScreenState extends State<MainShellScreen> {
  int _selectedIndex = 0;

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
      canPop: _selectedIndex == 0,
      onPopInvokedWithResult: (didPop, _) {
        if (!didPop) {
          _selectTab(0);
        }
      },
      child: Scaffold(
        backgroundColor: AppColors.background,
        body: IndexedStack(
          index: _selectedIndex,
          children: [
            ResumesHomeScreen(
              onOpenProfile: () => _selectTab(3),
              onOpenTools: () => _selectTab(2),
            ),
            CreateLaunchpadScreen(onResumeCreated: _openCreatedResume),
            const SmartToolsScreen(),
            ProfileScreen(onOpenCollections: () => _selectTab(0)),
          ],
        ),
        bottomNavigationBar: NavigationBar(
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
              icon: Icon(Icons.home_outlined, color: AppColors.secondaryText),
              selectedIcon: Icon(Icons.home_rounded, color: AppColors.primary),
              label: 'Home',
            ),
            NavigationDestination(
              icon: Icon(
                Icons.add_circle_outline,
                color: AppColors.secondaryText,
              ),
              selectedIcon: Icon(Icons.add_circle, color: AppColors.primary),
              label: 'Create',
            ),
            NavigationDestination(
              icon: Icon(
                Icons.auto_awesome_outlined,
                color: AppColors.secondaryText,
              ),
              selectedIcon: Icon(Icons.auto_awesome, color: AppColors.primary),
              label: 'Tools',
            ),
            NavigationDestination(
              icon: Icon(Icons.person_outline, color: AppColors.secondaryText),
              selectedIcon: Icon(Icons.person, color: AppColors.primary),
              label: 'Profile',
            ),
          ],
        ),
      ),
    );
  }
}
