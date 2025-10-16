import 'package:flutter/material.dart';

class ActionCard extends StatelessWidget {
  final String actionIcon;
  final int actionColor;
  final String actionName;
  final String actionDescription;
  final VoidCallback onPressed;
  const ActionCard(
      {super.key,
      required this.actionIcon,
      required this.actionColor,
      required this.actionName,
      required this.actionDescription,
      required this.onPressed});

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: BoxDecoration(
        shape: BoxShape.rectangle,
        borderRadius: BorderRadius.circular(13),
      ),
      child: AspectRatio(
        aspectRatio: 1,
        child: ElevatedButton(
          style: ElevatedButton.styleFrom(
              shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(15))),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Container(
                decoration: BoxDecoration(
                    color: Color(actionColor),
                    shape: BoxShape.rectangle,
                    borderRadius: BorderRadius.circular(15)),
                child: Padding(
                  padding: const EdgeInsets.all(12),
                  child: Image.asset(actionIcon, width: 39, height: 39,),
                ),
              ),
              SizedBox(
                height: 12,
              ),
              Text(
                actionName,
                style: TextStyle(fontWeight: FontWeight.bold),
              ),
              SizedBox(
                height: 5,
              ),
              Text(actionDescription,
                  style: TextStyle(fontSize: 12, color: Colors.grey)),
            ],
          ),
          onPressed: onPressed,
        ),
      ),
    );
  }
}
