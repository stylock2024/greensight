import 'package:firebase_core/firebase_core.dart';
import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:metarise2025/firebase_options.dart';

import 'dashboard.dart';
import 'harvest.dart';
import 'home.dart';
import 'welcome.dart';

void main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await Firebase.initializeApp(
    options: DefaultFirebaseOptions.currentPlatform
  );
  runApp(const GreenSightApp());
}

class GreenSightApp extends StatelessWidget {
  const GreenSightApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      debugShowCheckedModeBanner: false,
      title: 'GreenSight: IoT-Driven Mobile Dashboard for Smart Agro Monitoring',
      theme: ThemeData(
        primarySwatch: Colors.green,
        scaffoldBackgroundColor: Colors.white,
        textTheme: GoogleFonts.exo2TextTheme(
          Theme.of(context).textTheme,
        ).copyWith(
          bodyLarge: GoogleFonts.exo2(fontSize: 16, color: Colors.grey[900]),
          titleLarge: GoogleFonts.exo2(fontWeight: FontWeight.w600),
        ),
      ),

      // Start kat Welcome
      initialRoute: '/',

      // Letak route utk '/' je kat sini (biar /main dikawal oleh onGenerateRoute supaya boleh custom transition)
      routes: {
        '/': (_) => const WelcomePage(),
      },

      // Custom fade transition bila navigate ke '/main'
      onGenerateRoute: (settings) {
        if (settings.name == '/main') {
          return PageRouteBuilder(
            settings: settings,
            transitionDuration: const Duration(milliseconds: 500),
            pageBuilder: (_, __, ___) => const MainPage(),
            transitionsBuilder: (_, animation, __, child) {
              final slideTween = Tween(begin: const Offset(0.0, 0.2), end: Offset.zero)
                  .chain(CurveTween(curve: Curves.easeOut));
              final fadeTween = Tween(begin: 0.0, end: 1.0);
              return SlideTransition(
                position: animation.drive(slideTween),
                child: FadeTransition(
                  opacity: animation.drive(fadeTween),
                  child: child,
                ),
              );
            },

            // transitionsBuilder: (_, animation, __, child) {
            //   return ScaleTransition(
            //     scale: Tween(begin: 0.3, end: 1.0)
            //         .chain(CurveTween(curve: Curves.easeOutBack))
            //         .animate(animation),
            //     child: child,
            //   );
            // },

            // transitionsBuilder: (_, animation, __, child) {
            //   return FadeTransition(opacity: animation, child: child);
            // },
          );
        }
        // fallback kalau ada nama route lain
        return null;
      },
    );
  }
}

class MainPage extends StatefulWidget {
  const MainPage({super.key});
  @override
  State<MainPage> createState() => _MainPageState();
}

class _MainPageState extends State<MainPage> {
  late final PageController _pageController;
  int _selectedIndex = 0;

  final List<Widget> _pages = const [
    _KeepAlive(child: HomePage()),
    _KeepAlive(child: DashboardPage()),
    _KeepAlive(child: HarvestPage()),
  ];

  @override
  void initState() {
    super.initState();
    _pageController = PageController(initialPage: _selectedIndex);
  }

  @override
  void dispose() {
    _pageController.dispose();
    super.dispose();
  }

  void _onNavTapped(int index) {
    setState(() => _selectedIndex = index);
    _pageController.animateToPage(
      index,
      duration: const Duration(milliseconds: 320),
      curve: Curves.easeInOut,
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: PageView(
        controller: _pageController,
        physics: const BouncingScrollPhysics(),
        onPageChanged: (i) => setState(() => _selectedIndex = i),
        children: _pages,
      ),
      bottomNavigationBar: BottomNavigationBar(
        backgroundColor: Colors.green[100],
        selectedItemColor: Colors.green[800],
        unselectedItemColor: Colors.grey[600],
        currentIndex: _selectedIndex,
        onTap: _onNavTapped,
        items: const [
          BottomNavigationBarItem(icon: Icon(Icons.home), label: 'Home'),
          BottomNavigationBarItem(icon: Icon(Icons.dashboard), label: 'IoT Dashboard'),
          BottomNavigationBarItem(icon: Icon(Icons.agriculture), label: 'Harvesting'),
        ],
      ),
    );
  }
}

class _KeepAlive extends StatefulWidget {
  final Widget child;
  const _KeepAlive({required this.child, super.key});
  @override
  State<_KeepAlive> createState() => _KeepAliveState();
}

class _KeepAliveState extends State<_KeepAlive>
    with AutomaticKeepAliveClientMixin {
  @override
  bool get wantKeepAlive => true;
  @override
  Widget build(BuildContext context) {
    super.build(context);
    return widget.child;
  }
}
