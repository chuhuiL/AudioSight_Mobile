import 'package:amplify_flutter/amplify_flutter.dart';
import 'package:audiosight/assessment_setup_page.dart';
import 'package:audiosight/audSetupScreen.dart';
import 'package:audiosight/questionareScreen.dart';
import 'package:audiosight/recordsScreen.dart';
import 'package:audiosight/testDetails.dart';
import 'package:audiosight/utils/amplifyAuthProvider.dart';
import 'package:audiosight/widgets/actionCard.dart';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

class TestSelection extends StatefulWidget {
  const TestSelection({super.key});

  @override
  State<TestSelection> createState() => _TestSelectionState();
}

class _TestSelectionState extends State<TestSelection> {
  Future<void> checkMedQuest() async {
    final med_q = await Provider.of<AmplifyProvider>(context, listen: false)
        .checkMedQuest();
    if (med_q) {
      Navigator.pushNamed(context, "/medQuest");
    }
  }

  @override
  void initState() {
    // TODO: implement initState
    super.initState();
    // checkMedQuest();
  }

  @override
  Widget build(BuildContext context) {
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
      ),
      floatingActionButton: FloatingActionButton(
        backgroundColor: Color(0xff2B85FF),
        onPressed: () {
          // Provider.of<UserProvider>(context, listen: false).auth.signOut();
          Provider.of<AmplifyProvider>(context, listen: false)
              .signOutCurrentUser();
        },
        child: Icon(Icons.logout_outlined),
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
                    "Chose a test",
                    style: TextStyle(fontSize: 20, fontWeight: FontWeight.bold),
                  ),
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
                    actionIcon: 'assets/images/head - Edited 1.png',
                    actionColor: 0xFFFFFF,
                    actionName: 'BPPV left',
                    actionDescription: '',
                    onPressed: () {
                      Navigator.push(
                          context,
                          MaterialPageRoute(
                              builder: (context) => QuestionScreen(position: 'BPPV Left',)));
                    },
                  ),
                  ActionCard(
                    actionIcon: 'assets/images/head - Edited 2.png',
                    actionColor: 0xFFFFFF,
                    actionName: 'BPPV right',
                    actionDescription: '',
                    onPressed: () {
                      Navigator.push(
                          context,
                          MaterialPageRoute(
                              builder: (context) => QuestionScreen(position: 'BPPV Right',)));
                    },
                  ),
                  ActionCard(
                    actionIcon: 'assets/images/118620_play_icon.png',
                    actionColor: 0xFFFFFF,
                    actionName: 'AUD test',
                    actionDescription: '',
                    onPressed: () {
                      Navigator.push(
                          context,
                          MaterialPageRoute(
                              builder: (context) => AssessmentSetUp(
                                    name: 'Test',
                                  )));
                    },
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}
