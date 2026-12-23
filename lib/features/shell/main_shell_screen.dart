import 'package:flutter/material.dart';

import '../../core/theme/app_colors.dart';
import '../../domain/models/resume.dart';
import '../editor/editor_placeholder_screen.dart';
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
    setState(() => _selectedIndex = 0);
    Navigator.of(context).push<void>(
      MaterialPageRoute(
        builder: (context) => EditorPlaceholderScreen(title: resume.title),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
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
          const ProfileScreen(),
        ],
      ),
      bottomNavigationBar: NavigationBar(
        key: const ValueKey('main_navigation'),
        selectedIndex: _selectedIndex,
        onDestinationSelected: _selectTab,
        backgroundColor: AppColors.surface,
        indicatorColor: AppColors.raisedSurface,
        destinations: const [
          NavigationDestination(
            icon: Icon(Icons.home_outlined),
            selectedIcon: Icon(Icons.home_rounded),
            label: 'Home',
          ),
          NavigationDestination(
            icon: Icon(Icons.add_circle_outline),
            selectedIcon: Icon(Icons.add_circle),
            label: 'Create',
          ),
          NavigationDestination(
            icon: Icon(Icons.auto_awesome_outlined, color: AppColors.aiAccent),
            selectedIcon: Icon(Icons.auto_awesome, color: AppColors.aiAccent),
            label: 'Tools',
          ),
          NavigationDestination(
            icon: Icon(Icons.person_outline),
            selectedIcon: Icon(Icons.person),
            label: 'Profile',
          ),
        ],
      ),
    );
  }
}
