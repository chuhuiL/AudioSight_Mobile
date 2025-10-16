import 'dart:collection';
import 'dart:convert';

import 'package:audiosight/measurement_page.dart';
import 'package:audiosight/test_param.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter/widgets.dart';
import 'package:volume_controller/volume_controller.dart';

class SoundSetup extends StatefulWidget {
  const SoundSetup(
      {super.key,
      required this.next,
      required this.skip,
      required this.previous});

  final Function next;
  final Function skip;
  final Function previous;
  @override
  State<SoundSetup> createState() => _SoundSetupState();
}

class _SoundSetupState extends State<SoundSetup> {
  double repeat = 5.0;
  String numRepeatString = "5";
  double systemVolume = 0.0;
  String volumeLabel = "";
  List<String>? soundList;
  Set<int> selectedIndices = {};
  List<String>? soundPath;
  @override
  void initState() {
    super.initState();
    loadSoundFile();
    setDefaultVolume();
    loadSystemVolume();
  }

  Future<void> setDefaultVolume() async {
    // Set default volume to 50%
    VolumeController().setVolume(0.5);
    setState(() {
      systemVolume = 0.5;
      volumeLabel = "50%";
    });
  }

  loadSystemVolume() async {
    await VolumeController().getVolume().then((value) => setState(() {
          systemVolume = value;
          volumeLabel = "${(value * 100).round()}%";
        }));
    VolumeController().listener((volume) {
      setState(() {
        systemVolume = volume;
        volumeLabel = "${(volume * 100).round()}%";
      });
    });
  }

  loadSoundFile() async {
    // Load the assets manifest
    String manifestContent = await rootBundle.loadString('AssetManifest.json');
    Map<String, dynamic> manifestMap = json.decode(manifestContent);

    // Filter for audio files
    List<String> audioPaths = manifestMap.keys
        .where((String key) => key.contains('assets/sound/'))
        .toList();

    // List<DropdownMenuEntry> tmp = [];
    List<String> listtmp = [];
    for (String path in audioPaths) {
      listtmp.add(path.substring(13, path.indexOf(".")));
      // tmp.add(DropdownMenuEntry(
      //     value: path, label: path.substring(13, path.indexOf("."))));
    }

    setState(() {
      // dropdownMenuEntries = tmp;
      soundPath = audioPaths;
      soundList = listtmp;
    });
  }

  @override
  void dispose() {
    // TODO: implement dispose
    super.dispose();
    VolumeController().removeListener();
  }

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(16.0, 0, 0, 0),
          child: Row(
            children: [
              Text('Choose sound for testing:'),
            ],
          ),
        ),
        Padding(
          padding: EdgeInsets.symmetric(horizontal: 8),
          child: Card(
            color: Colors.white,
            elevation: 4,
            child: Container(
              height: 200,
              child: Scrollbar(
                child: ListView.separated(
                    shrinkWrap: true,
                    separatorBuilder: (context, index) => Divider(
                          height: 2,
                          indent: 18,
                          endIndent: 18,
                          color: Colors.grey,
                        ),
                    itemCount: soundList == null ? 0 : soundList!.length,
                    itemBuilder: (BuildContext context, int index) {
                      return CheckboxListTile(
                        value: selectedIndices.contains(index),
                        title: Text(soundList![index]),
                        onChanged: (bool? value) {
                          setState(() {
                            if (value!) {
                              selectedIndices.add(index);
                            } else {
                              selectedIndices.remove(index);
                            }
                          });
                        },
                      );
                    }),
              ),
            ),
          ),
        ),
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 8),
          child: Card(
            color: Colors.blue,
            elevation: 4,
            child: Padding(
              padding: EdgeInsets.symmetric(vertical: 8),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.center,
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  // Padding(
                  //   padding: EdgeInsets.symmetric(horizontal: 10),
                  //   child: Row(
                  //     crossAxisAlignment: CrossAxisAlignment.center,
                  //     mainAxisAlignment: MainAxisAlignment.spaceAround,
                  //     children: [
                  //       Text(
                  //         "Type:",
                  //         style: TextStyle(
                  //             fontWeight: FontWeight.bold, fontSize: 18),
                  //       ),
                  //       DropdownMenu(
                  //           width: 150,
                  //           menuHeight: 300,
                  //           hintText: "Sound",
                  //           inputDecorationTheme: InputDecorationTheme(
                  //             filled: true,
                  //             fillColor: Colors.white,
                  //             isDense: true,
                  //             contentPadding:
                  //                 EdgeInsets.symmetric(horizontal: 16),
                  //             constraints:
                  //                 BoxConstraints.tight(Size.fromHeight(40)),
                  //             border: OutlineInputBorder(
                  //               borderRadius: BorderRadius.circular(8),
                  //             ),
                  //           ),
                  //           onSelected: (value) {
                  //             selected = value;
                  //           },
                  //           dropdownMenuEntries: dropdownMenuEntries == null
                  //               ? []
                  //               : dropdownMenuEntries!),
                  //     ],
                  //   ),
                  // ),
                  // SizedBox(
                  //   height: 20,
                  // ),
                  Padding(
                    padding: EdgeInsets.fromLTRB(18, 0, 12, 0),
                    child: Row(
                      mainAxisAlignment: MainAxisAlignment.spaceAround,
                      children: [
                        Text(
                          "Play Count:",
                          style: TextStyle(
                              fontWeight: FontWeight.bold, fontSize: 18),
                        ),
                        SizedBox(
                          width: 5,
                        ),
                        Text(numRepeatString),
                        Slider(
                            min: 1.0,
                            max: 10.0,
                            divisions: 9,
                            value: repeat,
                            label: numRepeatString,
                            onChanged: (value) {
                              setState(() {
                                repeat = value;
                                numRepeatString = value.round().toString();
                              });
                            })
                      ],
                    ),
                  ),
                  SizedBox(
                    height: 20,
                  ),
                  Padding(
                    padding: EdgeInsets.fromLTRB(18, 0, 12, 0),
                    child: Row(
                      mainAxisAlignment: MainAxisAlignment.spaceAround,
                      children: [
                        Text(
                          "Volume:",
                          style: TextStyle(
                              fontWeight: FontWeight.bold, fontSize: 18),
                        ),
                        SizedBox(
                          width: 5,
                        ),
                        Text(volumeLabel),
                        SliderTheme(
                          data: SliderThemeData(
                            showValueIndicator: ShowValueIndicator.always,
                          ),
                          child: Slider(
                              max: 1,
                              value: systemVolume,
                              label: volumeLabel,
                              onChanged: (value) async {
                                VolumeController().setVolume(value);
                                setState(() {
                                  systemVolume = value;
                                  volumeLabel = "${(value * 100).round()}%";
                                });
                              }),
                        )
                      ],
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
        SizedBox(
          height: 30,
        ),
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 12),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              TextButton(
                  onPressed: () => widget.previous(),
                  child: Row(
                    children: [Icon(Icons.arrow_back), Text("Back")],
                  )),
              ElevatedButton(
                  onPressed: () {
                    selectedIndices.isEmpty
                        ? ScaffoldMessenger.of(context).showSnackBar(
                            SnackBar(content: Text('Please select a sound')))
                        : widget.next(AversionTest(
                            selectedPaths: SplayTreeSet.from(selectedIndices)
                                .map((e) => soundPath![e])
                                .toList(),
                            vol: systemVolume,
                            count: repeat.toInt(),
                          ));

                  },
                  child: Row(
                    children: [Text("Next"), Icon(Icons.arrow_forward)],
                  )),
            ],
          ),
        ),
        SizedBox(
          height: 10,
        ),
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 12),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.end,
            children: [
              TextButton(
                  onPressed: () => widget.skip(),
                  child: Text(
                    "Skip",
                    style: TextStyle(color: Colors.blueAccent),
                  )),
            ],
          ),
        )
      ],
    );
  }
}
