import 'package:flutter/material.dart';

class MultipleChoice extends StatefulWidget {
  final List<String> Questions;
  final bool allowMulti;
  final Function(List<String> vals) onSelected;
  const MultipleChoice(
      {super.key,
      required this.Questions,
      required this.onSelected,
      this.allowMulti = true});

  @override
  State<MultipleChoice> createState() => _MultipleChoiceState();
}

class _MultipleChoiceState extends State<MultipleChoice> {
  Set<int> selected = {};
  TextEditingController _textController = TextEditingController();

  @override
  Widget build(BuildContext context) {
    return Expanded(
      child: ListView.builder(
          padding: EdgeInsets.only(bottom: 150),
          itemCount: selected.contains(widget.Questions.length - 1) && widget.Questions[widget.Questions.length - 1] == 'Other'
              ? widget.Questions.length + 1
              : widget.Questions.length,
          itemBuilder: (context, index) {
            return index < widget.Questions.length
                ? Padding(
                    padding: const EdgeInsets.fromLTRB(50, 8, 50, 8),
                    child: GestureDetector(
                      onTap: () {
                        setState(() {
                          if (widget.allowMulti) {
                            selected.contains(index)
                                ? selected.remove(index)
                                : selected.add(index);
                          } else {
                            selected = {index};
                          }
                        });
                        widget.onSelected(List.generate(
                            selected.length,
                            (int index) =>
                                widget.Questions[selected.elementAt(index)]));
                      },
                      child: Container(
                        width: double.infinity,
                        constraints: BoxConstraints(minHeight: 50),
                        decoration: BoxDecoration(
                            shape: BoxShape.rectangle,
                            borderRadius: BorderRadius.circular(13),
                            color: Color(0xffE9E9E9)),
                        child: Padding(
                          padding: const EdgeInsets.all(8.0),
                          child: Row(
                            mainAxisAlignment: MainAxisAlignment.spaceBetween,
                            children: [
                              Flexible(
                                  child: Text(
                                widget.Questions[index],
                              )),
                              Icon(
                                Icons.check_circle,
                                color: selected.contains(index)
                                    ? Color(0xff0057EE)
                                    : Colors.white,
                              )
                            ],
                          ),
                        ),
                      ),
                    ))
                : Padding(
                    padding: const EdgeInsets.fromLTRB(50, 8, 50, 8),
                    child: Container(
                      width: double.infinity,
                      constraints: BoxConstraints(minHeight: 50),
                      decoration: BoxDecoration(
                          shape: BoxShape.rectangle,
                          borderRadius: BorderRadius.circular(13),
                          color: Color(0xffE9E9E9)),
                      child: Padding(
                          padding: const EdgeInsets.all(8.0),
                          child: TextField(
                            controller: _textController,
                            onChanged: (value) {
                              widget.onSelected(List.generate(
                                      selected.length,
                                      (int index) => widget.Questions[
                                          selected.elementAt(index)]) +
                                  [value]);
                            },
                          )),
                    ));
          }),
    );
  }
}
