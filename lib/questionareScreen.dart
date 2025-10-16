import 'dart:ui';

import 'package:audiosight/testSetupScreen.dart';
import 'package:audiosight/widgets/multipleChoice.dart';
import 'package:audiosight/widgets/questionPage.dart';
import 'package:flutter/material.dart';

class QuestionScreen extends StatefulWidget {
  const QuestionScreen({super.key, required this.position});
  final String position;
  @override
  State<QuestionScreen> createState() => _QuestionScreenState();
}

class _QuestionScreenState extends State<QuestionScreen> {
  final PageController _controller = PageController();
  int _currentPage = 0;
  final int totalPage = 5;
  Map<String, List<String>> selected = {'0': [], '1': [], '2': [], '3': [], '4': [], '5': []};

  @override
  void initState() {
    // TODO: implement initState
    super.initState();
    selected['0']!.add(widget.position);
  }

  void _goToPage(int index) {
    _controller.animateToPage(
      index,
      duration: Duration(milliseconds: 300),
      curve: Curves.easeInOut,
    );
  }

  Widget _buildTabIndicator() {
    int count = totalPage;
    double boxWidth = 40.0;
    double spacing = 12.0;
    double totalWidth = count * boxWidth + (count - 1) * spacing;

    return SizedBox(
      height: 40, // adjust height as needed
      child: Stack(
        alignment: Alignment.center,
        children: [
          // Back button on the left
          Align(
            alignment: Alignment.centerLeft,
            child: IconButton(
              onPressed: () {
                Navigator.pop(context);
              },
              icon: Icon(Icons.arrow_back_ios_new_rounded),
            ),
          ),

          // Dots/boxes row centered
          Stack(children: [
            SizedBox(
              width: totalWidth,
              child: Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: List.generate(count, (index) {
                  return Container(
                    width: boxWidth,
                    height: 4,
                    decoration: BoxDecoration(
                      color: Colors.grey[300],
                      borderRadius: BorderRadius.circular(2),
                    ),
                  );
                }),
              ),
            ),

            // Sliding underline
            AnimatedContainer(
              duration: Duration(milliseconds: 300),
              transform: Matrix4.translationValues(
                _currentPage * (boxWidth + spacing),
                0,
                0,
              ),
              child: Container(
                width: boxWidth,
                height: 4,
                decoration: BoxDecoration(
                  color: Colors.blue,
                  borderRadius: BorderRadius.circular(2),
                ),
              ),
            ),
          ]),
        ],
      ),
    );
  }

  List<Widget> _buildPages() {
    return [
      QuestionPage(
        text: "Are you currently experiencing the following symptoms",
        question: [
          'Dizziness',
          'Spinning',
          'Falling',
          'Rocking/Tilting',
          'Unsteadiness',
          'Other'
        ],
        onChange: (val) {
          selected['1'] = val;
          print(selected['1']);
        },
      ),
      QuestionPage(
        text:
            "Do your symptoms occur when changing positions? If yes, check all that apply",
        yon: true,
        question: [
          'Rolling your body to the left',
          'Changing head position to the right quickly',
          'Moving from a lying to a sitting position',
          'Looking up with your head back',
          'Turning head side to side while sitting/standing',
          'Bending over with your head down',
          'Changing head position to the left quickly',
          'Rolling your body to the right',
          'Other'
        ],
        onChange: (val) {
          selected['2'] = val;
        },
      ),
      QuestionPage(
        text: "How long does your vertigo last",
        allowMulti: false,
        question: [
          '0 - 30 seconds',
          'b.	30 seconds - 1 minute',
          '1 - 2 minutes',
          'More than 2 minutes'
        ],
        onChange: (val) {
          selected['3'] = val;
        },
      ),
      QuestionPage(
        text:
            "Did you experience a fall because of your current dizziness or vertigo",
        yon: true,
        question: [],
        onChange: (val) {
          selected['4'] = val;
        },
      ),
      QuestionPage(
        text: "Are you currently experiencing any of the following",
        question: [
          'Lightheadedness or a floating sensation',
          'Objects or your environment turning around you',
          'A sensation that you are turning or spinning while the environment remains stable',
          'Nausea or vomiting',
          'Tingling in your hands, feet, or lips',
        ],
        onChange: (val) {
          selected['5'] = val;
        },
      ),
    ];
  }

  // Widget _buildPage(String text, List<String> question, Function callback) {
  //   return Container(
  //     child: Padding(
  //       padding: const EdgeInsets.fromLTRB(25, 12, 25, 12),
  //       child: Column(
  //         children: [
  //           Text(
  //             text,
  //             textAlign: TextAlign.center,
  //             style: TextStyle(fontSize: 32, fontWeight: FontWeight.bold),
  //           ),
  //           SizedBox(
  //             height: 10,
  //           ),
  //           MultipleChoice(Questions: question, onSelected: (List<String> vals) {  },)
  //         ],
  //       ),
  //     ),
  //   );
  // }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: SafeArea(
        child: Column(
          children: [
            SizedBox(
              height: 20,
            ),
            _buildTabIndicator(),
            SizedBox(
              height: 10,
            ),
            Expanded(
              child: Stack(
                children: [
                  PageView(
                    controller: _controller,
                    onPageChanged: (index) {
                      setState(() => _currentPage = index);
                    },
                    children: _buildPages(),
                  ),
                  // Gradient blur strip at the bottom
                  Align(
                    alignment: Alignment.bottomCenter,
                    child: ClipRect(
                      child: Stack(
                        children: [
                          // Apply blur
                          BackdropFilter(
                            filter: ImageFilter.blur(sigmaX: 10, sigmaY: 10),
                            child: ShaderMask(
                                shaderCallback: (rect) {
                                  return LinearGradient(
                                      begin: Alignment.topCenter,
                                      end: Alignment.bottomCenter,
                                      colors: [
                                        Colors.black,
                                        Colors.black.withValues(alpha: 0),
                                      ],
                                      stops: [
                                        0.1,
                                        0.75
                                      ]).createShader(rect);
                                },
                                blendMode: BlendMode.dstOut,
                                child: Container(
                                  height: 120,
                                  width: double.infinity,
                                )),
                          ),
        
                          // Apply gradient fade-out on the blur
                          // Container(
                          //   height: 120,
                          //   width: double.infinity,
                          //   decoration: BoxDecoration(
                          //     gradient: LinearGradient(
                          //       begin: Alignment.bottomCenter,
                          //       end: Alignment.topCenter,
                          //       colors: [
                          //         Colors.white
                          //             .withOpacity(0.2), // Stronger blur mask
                          //         Colors.white,
                          //         Colors.transparent[], // Fade out blur
                          //       ],
                          //     ),
                          //   ),
                          // ),
                        ],
                      ),
                    ),
                  ),
        
                  // Floating Button
                  Align(
                    alignment: Alignment.bottomCenter,
                    child: Padding(
                      padding: const EdgeInsets.only(bottom: 32),
                      child: FloatingActionButton(
                        onPressed: () {
                          final nextPageIndex = _currentPage + 1;
                          nextPageIndex < totalPage
                              ? _controller.nextPage(
                                  duration: Duration(milliseconds: 300),
                                  curve: Curves.easeInOut,
                                )
                              : Navigator.push(
                                  context,
                                  MaterialPageRoute<void>(
                                    builder: (BuildContext context) => TestSetUp(
                                      questions: selected,
                                    ),
                                  ),
                                );
                        },
                        child: Text("Next"),
                      ),
                    ),
                  ),
                ],
              ),
            ),
        
            // ElevatedButton(
            //     onPressed: () {
            //       _goToPage(1);
            //     },
            //     child: Text("next")),
          ],
        ),
      ),
    );
  }
}
