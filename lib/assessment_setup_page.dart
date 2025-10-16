import 'dart:convert';

import 'package:audiosight/le_setup.dart';
import 'package:audiosight/light_setup.dart';
import 'package:audiosight/loudness_setup.dart';
import 'package:audiosight/measurement_page.dart';
import 'package:audiosight/sound_setup.dart';
import 'package:audiosight/test_param.dart';
import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter/widgets.dart';
import 'package:volume_controller/volume_controller.dart';
import 'package:collection/collection.dart';

class AssessmentSetUp extends StatefulWidget {
  const AssessmentSetUp({super.key, required this.name});

  final String name;
  @override
  State<AssessmentSetUp> createState() => _AssessmentSetUpState();
}

class _AssessmentSetUpState extends State<AssessmentSetUp>
    with SingleTickerProviderStateMixin {
  late TabController tabController;
  Map<int, dynamic> testList = {0: null, 1: null, 2: null, 3: null};

  @override
  void initState() {
    // TODO: implement initState
    super.initState();
    tabController = TabController(length: 4, vsync: this);
  }

  void lastTab() {
    tabController.animateTo(tabController.index - 1);
  }

  void saveParam(TestParam param) {
    testList[tabController.index] = param;
    tabController.animateTo(tabController.index + 1);
  }

  void skipTest() {
    testList[tabController.index] = null;
    tabController.animateTo(tabController.index + 1);
  }

  void confirmTest() {
    final List<TestParam> test = testList.values
        .where(
          (element) => element is TestParam,
        )
        .cast<TestParam>()
        .toList();
    print(test);

    if (test.isNotEmpty) {
      showAdaptiveDialog(
        useRootNavigator: false,
        context: context,
        barrierDismissible: true,
        builder: (BuildContext context) {
          return Dialog(
            child: Padding(
                padding: const EdgeInsets.all(16.0),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text('Start with the following tests:'),
                    for (int i = 0; i < test.length; i++)
                      Text("${test[i].runtimeType}"),
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        TextButton(
                            onPressed: () => Navigator.pop(context),
                            child: Text('Cancel')),
                        TextButton(
                            onPressed: () {
                              Navigator.pop(context);
                              // PersistentNavBarNavigator.pushNewScreen(context,
                              //     screen: MeasurementPage(
                              //       testParams: testList.values
                              //           .where(
                              //             (element) => element is TestParam,
                              //           )
                              //           .cast<TestParam>()
                              //           .toList(),
                              //       name: widget.name,
                              //     ),
                              //     withNavBar: true);

                              Navigator.push(
                                  context,
                                  MaterialPageRoute(
                                    builder: (context) => MeasurementPage(
                                        testParams: testList.values
                                            .where(
                                              (element) => element is TestParam,
                                            )
                                            .cast<TestParam>()
                                            .toList(),
                                        name: widget.name),
                                  ));
                            },
                            child: Text('OK')),
                      ],
                    )
                  ],
                )),
          );
        },
      );
    } else {
      showAdaptiveDialog(
          useRootNavigator: false,
          context: context,
          barrierDismissible: true,
          builder: (BuildContext context) {
            return Dialog(
                child: Padding(
                    padding: const EdgeInsets.all(16.0),
                    child: Column(
                        mainAxisSize: MainAxisSize.min,
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text('You did not chose any test'),
                          SizedBox(
                            height: 20,
                          ),
                          Row(
                            mainAxisAlignment: MainAxisAlignment.end,
                            children: [
                              TextButton(
                                  onPressed: () {
                                    tabController.animateTo(0);
                                    Navigator.pop(context);
                                  },
                                  child: Text('OK')),
                            ],
                          )
                        ])));
          });
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.white,
      appBar: AppBar(
        backgroundColor: Colors.blue,
        centerTitle: true,
        title: const Text(
          'SetUp',
          style: TextStyle(
              color: Colors.white, fontSize: 26, fontWeight: FontWeight.bold),
        ),
      ),
      body: Column(children: [
        IgnorePointer(
          ignoring: true,
          child: TabBar(
            controller: tabController,
            tabs: [
              Tab(
                text: "Light",
              ),
              Tab(text: "Loudness"),
              Tab(
                text: "LE",
              ),
              Tab(
                text: "Aversion",
              )
            ],
          ),
        ),
        SizedBox(
          height: 20,
        ),
        Expanded(
          flex: 5,
          child: TabBarView(
            physics: NeverScrollableScrollPhysics(),
            controller: tabController,
            children: [
              LightSetup(
                next: saveParam,
                skip: skipTest,
                // previous: lastTab,
              ),
              LoudnessSetUp(
                next: saveParam,
                skip: skipTest,
                previous: lastTab,
              ),
              LESetUp(
                next: saveParam,
                skip: skipTest,
                previous: lastTab,
              ),
              SoundSetup(
                next: (TestParam param) {
                  testList[tabController.index] = param;
                  confirmTest();
                },
                skip: () {
                  confirmTest();
                },
                previous: lastTab,
              ),
            ],
          ),
        ),
        // Expanded(flex: 1,child: Column(children: [ElevatedButton(onPressed: () {}, child: Text('Next')),],))
      ]),
    );
  }
}
