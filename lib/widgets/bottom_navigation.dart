import 'package:flutter/material.dart';

import '../screens/home_screen.dart';
import '../screens/map_screen.dart';
import '../screens/mypage_screen.dart';
import '../screens/record_screen.dart';

import 'snob_logo.dart';

class BottomNavigation extends StatefulWidget {
  const BottomNavigation({
    super.key,
  });

  @override
  State<BottomNavigation> createState() =>
      _BottomNavigationState();
}

class _BottomNavigationState
    extends State<BottomNavigation> {

  int _selectedIndex = 0;

  final GlobalKey<RecordScreenState> _recordScreenKey =
      GlobalKey<RecordScreenState>();

  final GlobalKey<MyPageScreenState> _myPageScreenKey =
      GlobalKey<MyPageScreenState>();

  late final List<Widget> _pages = [
    HomeScreen(
      onOpenRecords: () => _onItemTapped(1),
    ),
    RecordScreen(key: _recordScreenKey),
    const MapScreen(),
    MyPageScreen(key: _myPageScreenKey),
  ];

  void _onItemTapped(int index) {
    setState(() {
      _selectedIndex = index;
    });

    if (index == 1) {
      _recordScreenKey.currentState?.loadRecords();
    }

    if (index == 3) {
      _myPageScreenKey.currentState?.refreshData();
    }
  }

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, constraints) {

        // PC / Web
        if (constraints.maxWidth >= 900) {
          return Scaffold(
            backgroundColor:
                const Color(0xFFFAFAF8),
            body: Column(
              children: [
                _buildWebNavigation(),

                Expanded(
                  child: IndexedStack(
                    index: _selectedIndex,
                    children: _pages,
                  ),
                ),
              ],
            ),
          );
        }

        // Mobile
        return Scaffold(
          backgroundColor:
              Theme.of(context).scaffoldBackgroundColor,
          body: IndexedStack(
            index: _selectedIndex,
            children: _pages,
          ),
          bottomNavigationBar: BottomNavigationBar(
            currentIndex: _selectedIndex,
            onTap: _onItemTapped,
            type: BottomNavigationBarType.fixed,
            items: const [
              BottomNavigationBarItem(
                icon: Icon(Icons.home_outlined),
                activeIcon: Icon(Icons.home),
                label: '홈',
              ),
              BottomNavigationBarItem(
                icon: Icon(Icons.book_outlined),
                activeIcon: Icon(Icons.book),
                label: '기록',
              ),
              BottomNavigationBarItem(
                icon: Icon(Icons.map_outlined),
                activeIcon: Icon(Icons.map),
                label: '지도',
              ),
              BottomNavigationBarItem(
                icon: Icon(Icons.person_outline),
                activeIcon: Icon(Icons.person),
                label: '마이',
              ),
            ],
          ),
        );
      },
    );
  }

  // 공통 웹 헤더

  Widget _buildWebNavigation() {
    return SnobWebHeader(
      onHome: () => _onItemTapped(0),
      actions: [
        _buildWebNavItem(
          index: 0,
          label: '홈',
        ),
        _buildWebNavItem(
          index: 1,
          label: '여행 기록',
        ),
        _buildWebNavItem(
          index: 2,
          label: '지도',
        ),
        _buildWebNavItem(
          index: 3,
          label: 'MY',
        ),
      ],
    );
  }

  // 웹 메뉴

  Widget _buildWebNavItem({
    required int index,
    required String label,
  }) {
    final bool isSelected =
        _selectedIndex == index;

    return Material(
      color: Colors.transparent,
      child: InkWell(
        onTap: () => _onItemTapped(index),
        hoverColor: const Color(0xFFF5F7F5),
        child: SizedBox(
          height: 72,
          child: Padding(
            padding: const EdgeInsets.symmetric(
              horizontal: 22,
            ),
            child: Column(
              children: [
                Expanded(
                  child: Center(
                    child: Text(
                      label,
                      style: TextStyle(
                        fontSize: 15,
                        fontWeight: isSelected
                            ? FontWeight.w700
                            : FontWeight.w500,
                        color: isSelected
                            ? const Color(0xFF215C45)
                            : const Color(0xFF333333),
                      ),
                    ),
                  ),
                ),

                AnimatedContainer(
                  duration: const Duration(
                    milliseconds: 180,
                  ),
                  height: 2,
                  width: isSelected ? 28 : 0,
                  color: const Color(0xFF215C45),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
