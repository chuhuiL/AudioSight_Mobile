import 'package:audiosight/widgets/multipleChoice.dart';
import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';

class QuestionPage extends StatefulWidget {
  const QuestionPage(
      {super.key,
      required this.text,
      this.yon = false,
      required this.onChange,
      required this.question,
      this.allowMulti = true});
  final List<String> question;
  final String text;
  final bool yon;
  final Function(List<String>) onChange;
  final bool allowMulti;
  @override
  State<QuestionPage> createState() => _QuestionPageState();
}

class _QuestionPageState extends State<QuestionPage> {
  int selectedItem = 0;

  @override
  Widget build(BuildContext context) {
    return Container(
      child: Column(
        children: [
          Padding(
            padding: const EdgeInsets.all(8.0),
            child: Text(
              widget.text,
              textAlign: TextAlign.center,
              style: TextStyle(fontSize: 32, fontWeight: FontWeight.bold),
            ),
          ),
          SizedBox(
            height: 10,
          ),
          widget.yon
              ? Container(
                  height: 60,
                  child: CupertinoPicker(
                      itemExtent: 20,
                      magnification: 1.2, // scale the selected item
                      squeeze: 1.1,
                      useMagnifier: true,
                      scrollController:
                          FixedExtentScrollController(initialItem: 0),
                      onSelectedItemChanged: (int index) {
                        setState(() {
                          selectedItem = index;
                        });
                        if(index == 0){
                          widget.onChange(['no']);
                        }
                        else {
                          widget.onChange(['yes']);
                        }
                      },
                      children: [
                        Center(
                          child: Text('No'),
                        ),
                        Center(
                          child: Text('Yes'),
                        )
                      ]),
                )
              : SizedBox(),
          if (widget.yon == false || selectedItem == 1)
            MultipleChoice(
              Questions: widget.question,
              allowMulti: widget.allowMulti,
              onSelected: (val) => widget.onChange(val),
            )
        ],
      ),
    );
  }
}
