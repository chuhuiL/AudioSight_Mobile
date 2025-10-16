import 'package:audiosight/instructionScreen.dart';
import 'package:audiosight/recordingScreen.dart';
import 'package:audiosight/utils/hintsClass.dart';
import 'package:audiosight/utils/model.dart';
import 'package:dotted_border/dotted_border.dart';
import 'package:flutter/material.dart';
import 'package:video_player/video_player.dart';

class TestSetUp extends StatefulWidget {
  const TestSetUp({super.key, required this.questions});
  final Map<String, List<String>> questions;
  @override
  State<TestSetUp> createState() => _TestSetUpState();
}

class _TestSetUpState extends State<TestSetUp> {
  final List defaultTests = [
    "Head Impulse Test",
    "Nystagmus Detection",
    "Test of Skew",
    "Dix-Hallpike"
  ];

  final List<HINTS> testList = [
    HI(sequenceNumber: 1),
    N(sequenceNumber: 1),
    TS(sequenceNumber: 1),
  ];


  @override
  void initState() {
    // TODO: implement initState
    super.initState();
    print(widget.questions);
  }

  void updateTiles(int oldIndex, int newIndex) {
    setState(() {
      if (oldIndex < newIndex) {
        newIndex--;
      }

      final tile = testList.removeAt(oldIndex);
      testList.insert(newIndex, tile);
      updateSequence();
    });
  }

  HINTS? _newTest(String name, int sequenceNumber) {
    switch (name) {
      case "Head Impulse Test":
        return HI(sequenceNumber: sequenceNumber);

      case "Nystagmus Detection":
        return N(sequenceNumber: sequenceNumber);

      case "Test of Skew":
        return TS(sequenceNumber: sequenceNumber);

      case "Dix-Hallpike":
        return DH(sequenceNumber: sequenceNumber);
    }
    return null;
  }

  void updateSequence() {
    Map<String, int> counter = {
      "Head Impulse Test": 0,
      "Nystagmus Detection": 0,
      "Test of Skew": 0,
      "Dix-Hallpike": 0
    };

    for (HINTS t in testList) {
      final curCount = counter[t.getType()];
      counter[t.getType()] = curCount! + 1;
      t.sequenceNumber = curCount + 1;
    }
  }

  void _addTest(String newTest) {
    setState(() {
      if (testList.isNotEmpty) {
        // Find the last same test type in the list
        final lastInList = testList.lastWhere(
          (test) => test.getType() == newTest,
          orElse: () {
            // if no same test in list, return a new test object with sequence of 0
            return _newTest(newTest, 0)!;
          },
        );

        if (lastInList.sequenceNumber < 1) {
          // if sequence is 0 (no same test in the list), increase sequence by 1 and append to list.
          lastInList.sequenceNumber = 1;
          testList.add(lastInList);
        } else {
          // create new test and insert behind the last same test
          testList.insert(testList.lastIndexOf(lastInList) + 1,
              _newTest(newTest, lastInList.sequenceNumber + 1)!);
        }

        // final lastIndex = testList
        //     .lastIndexWhere((test) => test.runtimeType == newTest.runtimeType);
      }
    });
  }

  void _deleteTest(index) {
    setState(() {
      testList.removeAt(index);
      updateSequence();
    });
  }

  void _showTestList() {
    showAdaptiveDialog(
      useRootNavigator: false,
      barrierDismissible: true,
      context: context,
      builder: (BuildContext context) {
        return Dialog(
          child: Padding(
              padding: const EdgeInsets.all(10.0),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text("Add a test"),
                  ListView(
                    shrinkWrap: true,
                    children: List.generate(defaultTests.length, (index) {
                      return Column(
                        children: [
                          ListTile(
                            title: Text(defaultTests[index]),
                            onTap: () {
                              _addTest(defaultTests[index]);
                              Navigator.of(context).pop();
                            },
                          ),
                          Divider(
                            color: Colors.grey,
                          )
                        ],
                      );
                    }),
                  ),
                ],
              )),
        );
      },
    );
  }

  Future<VideoPlayerController> _initializeVideoController() async {
    final controller =
        VideoPlayerController.asset('assets/guidelines/Dix-Hallpike.mov');
    await controller.initialize();
    controller.setVolume(1);
    controller.play(); // Optional: Autoplay
    return controller;
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: Text(
          "Setup",
          style:
              TextStyle(color: Color(0xff2B85FF), fontWeight: FontWeight.bold),
        ),
        centerTitle: true,
        backgroundColor: Colors.white,
        surfaceTintColor: Colors.transparent,
        shadowColor: Colors.grey[300],
        elevation: 1,
      ),
      body: SafeArea(
        child: Column(
          children: [
            Expanded(
              child: ReorderableListView(
                  header: Padding(
                    padding: const EdgeInsets.all(12),
                    child: Text(
                      "Tests",
                      style: TextStyle(fontWeight: FontWeight.bold),
                    ),
                  ),
                  footer: Padding(
                    padding: const EdgeInsets.all(12),
                    child: Row(
                      children: [
                        Expanded(
                          child: DottedBorder(
                            options: RoundedRectDottedBorderOptions(
                                dashPattern: [5, 4],
                                strokeWidth: 2,
                                radius: Radius.circular(10)),
                            child: Container(
                              decoration: BoxDecoration(
                                  shape: BoxShape.rectangle,
                                  borderRadius: BorderRadius.circular(10),
                                  border: Border.all(
                                      color: Colors.transparent,
                                      style: BorderStyle.none)),
                              child: ElevatedButton(
                                style: ElevatedButton.styleFrom(
                                    backgroundColor: Colors.transparent,
                                    shadowColor: Colors.transparent,
                                    minimumSize: Size(double.infinity, 50)),
                                child: Icon(Icons.add),
                                onPressed: _showTestList,
                              ),
                            ),
                          ),
                        )
                      ],
                    ),
                  ),
                  shrinkWrap: true,
                  children: List.generate(testList.length, (index) {
                    return Column(
                      key: ValueKey(testList[index]),
                      children: [
                        ListTile(
                          title: Text(
                              "${testList[index].getType()} ${testList[index].sequenceNumber}"),
                          leading: ReorderableDragStartListener(
                            index: index,
                            child: const Icon(Icons.drag_handle),
                          ),
                          trailing: IconButton(
                              onPressed: () => _deleteTest(index),
                              icon: Icon(
                                Icons.delete_forever_outlined,
                                color: Colors.red,
                              )),
                        ),
                        Divider(
                          color: Colors.grey,
                        )
                      ],
                    );
                  }),

                  // List.generate(tiles.length, (index) {
                  //   return ListTile(
                  //     key: ValueKey(tiles[index]),
                  //     title: Text(tiles[index]),
                  //     leading: ReorderableDragStartListener(
                  //       index: index,
                  //       child: const Icon(Icons.drag_handle),
                  //     ),
                  //   );
                  // }),
                  onReorder: (oldIndex, newIndex) =>
                      updateTiles(oldIndex, newIndex)),
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(0, 12, 0, 16),
              child: Container(
                decoration: BoxDecoration(
                    shape: BoxShape.rectangle,
                    borderRadius: BorderRadius.circular(18),
                    gradient: LinearGradient(
                        colors: [Color(0xff2B85FF), Color(0xff1A5099)])),
                child: ElevatedButton(
                  style: ElevatedButton.styleFrom(
                      minimumSize: Size(200, 50),
                      backgroundColor: Colors.transparent,
                      shadowColor: Colors.transparent),
                  onPressed: () async {
                    await showAdaptiveDialog(
                        useRootNavigator: false,
                        barrierDismissible: true,
                        context: context,
                        builder: (context) {
                          return Dialog(
                            child: VideoInstructionPage()
                          );
                        });

                        
                    Navigator.push(
                        context,
                        MaterialPageRoute(
                            builder: (context) => Recordingscreen(
                                testList: testList
                                    .map((test) =>
                                        "${test.getType()} ${test.sequenceNumber}")
                                    .toList(), questions: widget.questions,)));
                  },
                  child: Text('Next',
                      style: TextStyle(
                          fontWeight: FontWeight.bold, color: Colors.white)),
                ),
              ),
            ),
            // Padding(
            //   padding: const EdgeInsets.fromLTRB(8.0, 8, 8, 12),
            //   child: Row(
            //     mainAxisAlignment: MainAxisAlignment.center,
            //     children: [
            //       ElevatedButton(
            //         onPressed: () {
            //           Navigator.pushNamed(context, '/recording');
            //         },
            //         child: Text("Start"),
            //         style: ElevatedButton.styleFrom(
            //             shape: CircleBorder(), minimumSize: Size(60, 60)),
            //       )
            //     ],
            //   ),
            // ),
          ],
        ),
      ),
    );
  }
}
