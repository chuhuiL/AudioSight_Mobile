import 'package:audiosight/audResultScreen.dart';
import 'package:audiosight/audSetupScreen.dart';
import 'package:audiosight/loginScreen.dart';
import 'package:audiosight/questionareScreen.dart';
import 'package:audiosight/recordsScreen.dart';
import 'package:audiosight/resultScreen.dart';
import 'package:audiosight/testDetails.dart';
import 'package:audiosight/testSelection.dart';
import 'package:audiosight/testSetupScreen.dart';
import 'package:audiosight/services/auth_service.dart';
import 'package:audiosight/widgets/actionCard.dart';
import 'package:flutter/material.dart';

class HomeScreen extends StatefulWidget {
  const HomeScreen({super.key});

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  final _authService = AuthService();
  UserData? _currentUser;
  bool _isLoading = true;

  @override
  void initState() {
    super.initState();
    _loadUserData();
  }

  Future<void> _loadUserData() async {
    final user = await _authService.getCurrentUser();
    setState(() {
      _currentUser = user;
      _isLoading = false;
    });

    // Check if medical questionnaire is needed
    // TODO: Implement medical questionnaire check
    // For now, commenting out the navigation
    // if (needsMedQuest) {
    //   Navigator.pushNamed(context, "/medQuest");
    // }
  }

  Future<void> _handleLogout() async {
    await _authService.logout();
    if (mounted) {
      // Navigate back to login screen
      Navigator.of(context).pushReplacement(
        MaterialPageRoute(builder: (context) => const LoginPage()),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    if (_isLoading) {
      return const Scaffold(
        body: Center(child: CircularProgressIndicator()),
      );
    }

    final userName = _currentUser != null
        ? '${_currentUser!.firstName} ${_currentUser!.lastName}'
        : 'User';

    return Scaffold(
        appBar: AppBar(
          // title: Text(
          //   "BPPV",
          //   style: TextStyle(
          //       color: Color(0xff2B85FF), fontWeight: FontWeight.bold),
          // ),
          title: SizedBox(
              height: 100,
              child: Image.asset(
                'assets/AUD_logos/5.png',
              )),
          centerTitle: true,
          backgroundColor: Colors.white,
          surfaceTintColor: Colors.transparent,
          shadowColor: Colors.grey[300],
          elevation: 1,
          actions: [
            if (_currentUser?.isAdmin ?? false)
              Container(
                margin: const EdgeInsets.only(right: 16),
                padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                decoration: BoxDecoration(
                  color: const Color(0xffEC5B0D),
                  borderRadius: BorderRadius.circular(16),
                  boxShadow: [
                    BoxShadow(
                      color: const Color(0xffEC5B0D).withOpacity(0.3),
                      blurRadius: 4,
                      offset: const Offset(0, 2),
                    ),
                  ],
                ),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: const [
                    Icon(Icons.admin_panel_settings, color: Colors.white, size: 18),
                    SizedBox(width: 4),
                    Text(
                      'ADMIN MODE',
                      style: TextStyle(
                        color: Colors.white,
                        fontSize: 12,
                        fontWeight: FontWeight.bold,
                        letterSpacing: 0.5,
                      ),
                    ),
                  ],
                ),
              ),
          ],
        ),
        floatingActionButton: FloatingActionButton(
          backgroundColor: const Color(0xff2B85FF),
          onPressed: _handleLogout,
          child: const Icon(Icons.logout_outlined, color: Colors.white),
        ),
        body: Center(
          child: Column(
            // mainAxisAlignment: MainAxisAlignment.center,
            crossAxisAlignment: CrossAxisAlignment.center,
            children: [
              SizedBox(
                height: 20,
              ),
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 12),
                child: Row(
                  children: [
                    Text(
                      "Welcome back, $userName",
                      style: const TextStyle(fontSize: 20, fontWeight: FontWeight.bold),
                    ),
                    if (_currentUser?.isAdmin ?? false) ...[
                      const SizedBox(width: 8),
                      Container(
                        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                        decoration: BoxDecoration(
                          color: const Color(0xffEC5B0D),
                          borderRadius: BorderRadius.circular(12),
                        ),
                        child: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: const [
                            Icon(Icons.admin_panel_settings, color: Colors.white, size: 16),
                            SizedBox(width: 4),
                            Text(
                              'ADMIN',
                              style: TextStyle(
                                color: Colors.white,
                                fontSize: 12,
                                fontWeight: FontWeight.bold,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ],
                ),
              ),
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 12),
                child: Row(
                  children: const [
                    Text(
                      "Ready to continue your BPPV assessment",
                      style: TextStyle(fontSize: 16),
                    )
                  ],
                ),
              ),
              SizedBox(
                height: 20,
              ),
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 12),
                child: GridView.count(
                  crossAxisCount: 2,
                  mainAxisSpacing: 16,
                  crossAxisSpacing: 16,
                  shrinkWrap: true,
                  children: [
                    ActionCard(
                      actionIcon: 'assets/images/play-circle.png',
                      actionColor: 0xff2B6BEE,
                      actionName: 'New Test',
                      actionDescription: 'Start a new BPPV test',
                      onPressed: () {
                        Navigator.push(
                            context,
                            MaterialPageRoute(
                                builder: (context) => TestSelection()));
                      },
                    ),
                    ActionCard(
                      actionIcon: 'assets/images/folder-open.png',
                      actionColor: 0xff19AB4F,
                      actionName: 'Records',
                      actionDescription: 'See results',
                      onPressed: () {
                        Navigator.push(
                            context,
                            MaterialPageRoute(
                                builder: (context) => RecordsPage()));
                      },
                    ),
                    ActionCard(
                      actionIcon: 'assets/images/user(1).png',
                      actionColor: 0xff9537EB,
                      actionName: 'Guided Recovery',
                      actionDescription: 'Start a new BPPV test',
                      onPressed: () {
                        Navigator.push(
                            context,
                            MaterialPageRoute(
                                builder: (context) => TestSelection()));
                      },
                    ),
                    ActionCard(
                      actionIcon: 'assets/images/faq.png',
                      actionColor: 0xffEC5B0D,
                      actionName: 'Medical Report',
                      actionDescription: 'See results',
                      onPressed: () {
                        Navigator.push(
                            context,
                            MaterialPageRoute(
                                builder: (context) => RecordsPage()));
                      },
                    )
                  ],
                ),
              ),
              SizedBox(
                height: 30,
              ),
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 12.0),
                child: Row(
                  children: [
                    Text(
                      "Quick Actions",
                      style:
                          TextStyle(fontSize: 20, fontWeight: FontWeight.bold),
                    ),
                  ],
                ),
              ),
              SizedBox(
                height: 20,
              ),
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 12),
                child: Row(
                  mainAxisSize: MainAxisSize.max,
                  children: [
                    Expanded(
                      child: Container(
                        decoration: BoxDecoration(
                            shape: BoxShape.rectangle,
                            borderRadius: BorderRadius.circular(8),
                            border: Border.all(color: Colors.grey)),
                        child: ElevatedButton(
                          style: ElevatedButton.styleFrom(
                              backgroundColor: Colors.transparent,
                              shadowColor: Colors.transparent,
                              minimumSize: Size(double.infinity, 50)),
                          onPressed: () {
                            Navigator.push(
                                context,
                                MaterialPageRoute(
                                    builder: (context) => TestSelection()));
                          },
                          child: Row(
                            children: [
                              Image.asset('assets/images/Polygon 1.png'),
                              SizedBox(
                                width: 20,
                              ),
                              Text("Start Quick Test"),
                            ],
                          ),
                        ),
                      ),
                    ),
                  ],
                ),
              ),
              SizedBox(
                height: 10,
              ),
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 12),
                child: Row(
                  mainAxisSize: MainAxisSize.max,
                  children: [
                    Expanded(
                      child: Container(
                        decoration: BoxDecoration(
                            shape: BoxShape.rectangle,
                            borderRadius: BorderRadius.circular(8),
                            border: Border.all(color: Colors.grey)),
                        child: ElevatedButton(
                          style: ElevatedButton.styleFrom(
                              backgroundColor: Colors.transparent,
                              shadowColor: Colors.transparent,
                              minimumSize: Size(double.infinity, 50)),
                          onPressed: () {
                            Navigator.push(
                                context,
                                MaterialPageRoute(
                                    builder: (context) => TestSelection()));
                          },
                          child: Row(
                            children: [
                              Image.asset('assets/images/folder-open (1).png'),
                              SizedBox(
                                width: 20,
                              ),
                              Text("View Recent Results"),
                            ],
                          ),
                        ),
                      ),
                    ),
                  ],
                ),
              )
            ],
          ),
        ),
      );
  }
}

// Keep old name for backward compatibility
class Homescreen extends HomeScreen {
  const Homescreen({super.key});
}
