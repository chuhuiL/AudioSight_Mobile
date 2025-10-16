import 'dart:convert';

import 'package:audiosight/test_param.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter/widgets.dart';
import 'package:volume_controller/volume_controller.dart';

class LoudnessSetUp extends StatefulWidget {
  const LoudnessSetUp(
      {super.key,
      required this.next,
      required this.skip,
      required this.previous});

  final Function next;
  final Function skip;
  final Function previous;
  @override
  State<LoudnessSetUp> createState() => _LoudnessSetUpState();
}

class _LoudnessSetUpState extends State<LoudnessSetUp> {
  double repeat = 1.0;
  String numRepeatString = "1";
  double systemVolume = 0.0;
  String volumeLabel = "";
  List<String>? soundList;
  Set<int> selectedIndices = {};
  List<String>? soundPath;

  String playcountString = '5';
  double count = 5.0;
  @override
  void initState() {
    super.initState();
    loadSoundFile();
    setDefaultVolume();
    loadSystemVolume();
  }

  Future<void> setDefaultVolume() async {
    // Set default volume to 100%
    VolumeController().setVolume(1.0);
    setState(() {
      systemVolume = 1.0;
      volumeLabel = "100%";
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
          padding: EdgeInsets.fromLTRB(18, 0, 12, 0),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.spaceAround,
            children: [
              Text(
                "Volume:",
                style: TextStyle(fontWeight: FontWeight.bold, fontSize: 18),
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
        SizedBox(
          height: 10,
        ),
        SizedBox(
          height: 10,
        ),
        Padding(
          padding: EdgeInsets.symmetric(horizontal: 10),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.spaceAround,
            children: [
              Text(
                "Play Count:",
                style: TextStyle(fontWeight: FontWeight.bold, fontSize: 18),
              ),
              SizedBox(
                width: 5,
              ),
              Text(playcountString),
              Slider(
                  min: 1.0,
                  max: 10.0,
                  divisions: 9,
                  value: count,
                  label: playcountString,
                  onChanged: (value) {
                    setState(() {
                      count = value;
                      playcountString = value.round().toString();
                    });
                  })
            ],
          ),
        ),
        SizedBox(
          height: 30,
        ),
        // ElevatedButton(
        //     onPressed: () {
        //       PersistentNavBarNavigator.pushNewScreen(context,
        //           screen: MeasurementPage(
        //             testParam:
        //                 LETest(minVol: 0.3, maxVol: 0.7, name: widget.name),
        //           ),
        //           withNavBar: true);
        //     },
        //     child: Text("Start Measurement")),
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
                  onPressed: () =>
                      widget.next(LoudnessTest(vol: systemVolume, count: count.toInt())),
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
