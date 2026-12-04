import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../core/design/app_colors.dart';
import '../../core/layout/window_class.dart';
import '../../core/strings.dart';
import '../../features/home/home_screen.dart';
import '../../features/materials/presentation/materials_screen.dart';
import '../../features/question_bank/presentation/question_bank_screen.dart';
import '../../features/virtual_lab/domain/experiment_mode.dart';
import '../../features/virtual_lab/engine/experiment_controller.dart';
import '../../features/virtual_lab/widgets/lab_screen.dart';
import '../../shared/widgets/app_route.dart';
import '../../shared/widgets/semantic_id.dart';
import '../app_services.dart';

class ShellDestination {
  const ShellDestination(this.label, this.route, this.icon, this.selectedIcon, this.identifier);

  final String label;
  final String route;
  final IconData icon;
  final IconData selectedIcon;
  final String identifier;
}

const List<ShellDestination> kDestinations = <ShellDestination>[
  ShellDestination(
    AppStrings.navHome,
    '/beranda',
    Icons.home_outlined,
    Icons.home_rounded,
    Sid.navHome,
  ),
  ShellDestination(
    AppStrings.navLab,
    '/lab',
    Icons.science_outlined,
    Icons.science_rounded,
    Sid.navVirtualLab,
  ),
  ShellDestination(
    AppStrings.navMaterials,
    '/materi',
    Icons.menu_book_outlined,
    Icons.menu_book_rounded,
    Sid.navMaterials,
  ),
  ShellDestination(
    AppStrings.navQuestions,
    '/soal',
    Icons.quiz_outlined,
    Icons.quiz_rounded,
    Sid.navPractice,
  ),
];

const int kHomeTab = 0;
const int kLabTab = 1;
const int kMaterialsTab = 2;
const int kQuestionsTab = 3;

class ShellActions extends InheritedWidget {
  const ShellActions({
    super.key,
    required this.selectTab,
    required this.openLab,
    required this.lab,
    required super.child,
  });

  final void Function(int index) selectTab;
  final void Function({ExperimentMode? mode}) openLab;
  final ExperimentController lab;

  static ShellActions of(BuildContext context) {
    final ShellActions? actions = context.dependOnInheritedWidgetOfExactType<ShellActions>();
    assert(actions != null, 'ShellActions tidak ditemukan di atas widget ini.');
    return actions!;
  }

  @override
  bool updateShouldNotify(ShellActions oldWidget) => lab != oldWidget.lab;
}

class AppShell extends StatefulWidget {
  const AppShell({super.key});

  @override
  State<AppShell> createState() => _AppShellState();
}

class _AppShellState extends State<AppShell>
    with SingleTickerProviderStateMixin, WidgetsBindingObserver {
  late final ExperimentController _lab;
  final List<GlobalKey<NavigatorState>> _navigators = List<GlobalKey<NavigatorState>>.generate(
    kDestinations.length,
    (int _) => GlobalKey<NavigatorState>(),
  );
  final Set<int> _visited = <int>{kHomeTab};
  int _index = kHomeTab;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    _lab = ExperimentController(vsync: this, audio: AppScope.read(context).audioEngineFactory());
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    _lab.dispose();
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state != AppLifecycleState.resumed) _lab.onAppBackgrounded();
  }

  void _select(int index) {
    if (index == _index) {
      _navigators[index].currentState?.popUntil((Route<dynamic> route) => route.isFirst);
      return;
    }
    if (_index == kLabTab) _lab.suspendForTab();
    setState(() {
      _index = index;
      _visited.add(index);
    });
    if (index == kLabTab) _lab.resumeFromTab();
  }

  void _openLab({ExperimentMode? mode}) {
    if (mode != null) _lab.selectMode(mode);
    _select(kLabTab);
  }

  Future<void> _handleBack() async {
    final NavigatorState? navigator = _navigators[_index].currentState;
    if (navigator != null && await navigator.maybePop()) return;
    if (_index != kHomeTab) {
      _select(kHomeTab);
      return;
    }
    await SystemNavigator.pop();
  }

  Widget _tabRoot(int index) {
    switch (index) {
      case kHomeTab:
        return const HomeScreen();
      case kLabTab:
        return LabScreen(controller: _lab);
      case kMaterialsTab:
        return const MaterialsScreen();
      default:
        return const QuestionBankScreen();
    }
  }

  Widget _tab(int index) {
    if (!_visited.contains(index)) return const SizedBox.shrink();
    return Navigator(
      key: _navigators[index],
      onGenerateRoute: (RouteSettings settings) => appRoute<void>(
        (BuildContext context) => _tabRoot(index),
        name: kDestinations[index].route,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final WindowClass windowClass = context.windowClass;
    final Widget content = IndexedStack(
      index: _index,
      children: <Widget>[for (int i = 0; i < kDestinations.length; i++) _tab(i)],
    );

    final Widget scaffold;
    if (windowClass.isCompact) {
      scaffold = Scaffold(
        body: content,
        bottomNavigationBar: DecoratedBox(
          decoration: const BoxDecoration(
            border: Border(top: BorderSide(color: AppColors.border)),
          ),
          child: NavigationBar(
            selectedIndex: _index,
            onDestinationSelected: _select,
            destinations: <Widget>[
              for (final ShellDestination d in kDestinations)
                SemanticId(
                  d.identifier,
                  child: NavigationDestination(
                    icon: Icon(d.icon),
                    selectedIcon: Icon(d.selectedIcon),
                    label: d.label,
                  ),
                ),
            ],
          ),
        ),
      );
    } else {
      final bool extended = windowClass == WindowClass.expanded;
      scaffold = Scaffold(
        body: SafeArea(
          right: false,
          child: Row(
            children: <Widget>[
              NavigationRail(
                selectedIndex: _index,
                onDestinationSelected: _select,
                extended: extended,
                labelType: extended ? NavigationRailLabelType.none : NavigationRailLabelType.all,
                destinations: <NavigationRailDestination>[
                  for (final ShellDestination d in kDestinations)
                    NavigationRailDestination(
                      icon: Icon(d.icon),
                      selectedIcon: Icon(d.selectedIcon),
                      label: SemanticId(d.identifier, child: Text(d.label)),
                    ),
                ],
              ),
              const VerticalDivider(width: 1),
              Expanded(child: content),
            ],
          ),
        ),
      );
    }

    return ShellActions(
      selectTab: _select,
      openLab: _openLab,
      lab: _lab,
      child: PopScope(
        canPop: false,
        onPopInvokedWithResult: (bool didPop, Object? result) {
          if (!didPop) _handleBack();
        },
        child: scaffold,
      ),
    );
  }
}
