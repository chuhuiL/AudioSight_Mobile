import 'package:audiosight/testDetails.dart';
import 'package:flutter/material.dart';

class ResultCard extends StatelessWidget {
  final String title;
  final bool resultNormal;
  final String details;
  // final Map<String, String> details = {
  //   "Left Dix-Hallpike":
  //       "Abnormal test result - patients loses focus with quick head movement indication VOR is not intact",
  //   "Nystagmus": "Bidirectional or vertical nystagmus detected",
  //   "Skew Test": "Normal, no skew"
  // };
  ResultCard({super.key, required this.title, required this.resultNormal, required this.details});

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.all(8.0),
      child: Card(
        elevation: 3,
        child: Padding(
          padding: const EdgeInsets.all(8.0),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Text(
                    title,
                    style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold),
                  ),
                  Container(
                    width: 120,
                    height: 40,
                    decoration: BoxDecoration(
                      borderRadius: BorderRadius.circular(20),
                      color:
                          resultNormal ? Color(0xffF0FDF4) : Color(0xffFEF2F2),
                      border: Border.all(
                        color: resultNormal
                            ? Color(0xffC4F8D6)
                            : Color(0xffFED5D5),
                      ),
                    ),
                    child: Center(
                      child: Text(
                        resultNormal ? "Normal" : "Abnormal",
                        style: TextStyle(
                          fontSize: 16,
                          color: resultNormal
                              ? Color(0xff4B9267)
                              : Color(0xffD35F60),
                        ),
                      ),
                    ),
                  )
                ],
              ),
              SizedBox(
                height: 20,
              ),
              Text(details),
              SizedBox(
                height: 10,
              ),
              ElevatedButton(
                  onPressed: () {
                    // Navigator.push(context,
                    //     MaterialPageRoute(builder: (context) => TestDetails(filePath: " ",)));
                  },
                  style: ElevatedButton.styleFrom(
                      backgroundColor: Colors.white,
                      foregroundColor: Colors.white,
                      shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(16),
                          side: BorderSide(color: Color(0xff2563EB)))),
                  child: Text(
                    "See details",
                    style: TextStyle(fontSize: 14, color: Color(0xff2563EB)),
                  ))
            ],
          ),
        ),
      ),
    );
  }
}
