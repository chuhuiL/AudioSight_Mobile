import 'package:audiosight/test_param.dart';
import 'package:flutter/material.dart';
import 'package:torch_light/torch_light.dart';

class LightSetup extends StatefulWidget {
  const LightSetup(
      {super.key,
      required this.next,
      required this.skip,
      });

  final Function next;
  final Function skip;
  @override
  State<LightSetup> createState() => _LightSetupState();
}

class _LightSetupState extends State<LightSetup> {
  double duration = 0.1;
  String durationString = '0.1s';
  late Future<bool> _isTorchAvalibale;
  String playcountString = '3';
  double count = 3.0;

  @override
  void initState() {
    super.initState();
    _isTorchAvalibale = isTorchAvailable();
  }

  Future<bool> isTorchAvailable() async {
    try {
      return await TorchLight.isTorchAvailable();
    } on Exception catch (_) {
      return false;
    }
  }

  @override
  Widget build(BuildContext context) {
    return FutureBuilder<bool>(
      future: _isTorchAvalibale,
      builder: (context, snapshot) {
        if (snapshot.hasData) {
          return Column(
            children: [
              Padding(
                padding: EdgeInsets.symmetric(horizontal: 8),
                child: Card(
                  color: Colors.blue,
                  elevation: 4,
                  child: Padding(
                    padding: EdgeInsets.symmetric(vertical: 8),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.center,
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        Padding(
                          padding: EdgeInsets.symmetric(horizontal: 10),
                          child: Row(
                            crossAxisAlignment: CrossAxisAlignment.center,
                            mainAxisAlignment: MainAxisAlignment.spaceAround,
                            children: [
                              Text(
                                "Duration:",
                                style: TextStyle(
                                    fontWeight: FontWeight.bold, fontSize: 18),
                              ),
                              SizedBox(
                                width: 5,
                              ),
                              Text(
                                snapshot.data! ? durationString : "0s",
                              ),
                              Slider(
                                  min: 0,
                                  max: 1,
                                  divisions: 10,
                                  value: snapshot.data! ? duration : 0.0,
                                  label: snapshot.data! ? durationString : "0s",
                                  onChanged: snapshot.data!
                                      ? (value) {
                                          setState(() {
                                            duration = value;
                                            durationString =
                                                "${value.toString()}s";
                                          });
                                        }
                                      : null)
                            ],
                          ),
                        ),
                        Padding(
                          padding: EdgeInsets.symmetric(horizontal: 10),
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
                                      playcountString =
                                          value.round().toString();
                                    });
                                  })
                            ],
                          ),
                        ),
                        if (!snapshot.data!) Text("No flashlight available"),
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
                  mainAxisAlignment: MainAxisAlignment.end,
                  children: [
                    ElevatedButton(
                        onPressed: () => widget.next(PLRTest(
                              count: count.toInt(),
                              duration: duration,
                            )),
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
        return CircularProgressIndicator();
      },
    );
  }
}
