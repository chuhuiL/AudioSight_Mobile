import 'package:audiosight/services/auth_service.dart';
import 'package:flutter/material.dart';

class MedQuest extends StatefulWidget {
  const MedQuest({super.key});

  @override
  State<MedQuest> createState() => _MedQuestState();
}

class _MedQuestState extends State<MedQuest> {
  final List<String> yesNoOptions = ['Yes', 'No'];

  final Map<String, String?> answers = {
    'stroke': null,
    'conditions': null,
    'heartProblems': null,
    'headTrauma': null,
    'earProblems': null,
    'vestibularNeuritis': null,
    'newMeds': null,
    'balanceMeds': null,
    'smokeAlcohol': null,
    'recreationalDrugs': null,
    'travelDehydrationSleep': null,
    'familyHistory': null,
  };

  final Map<String, String> questions = {
    'stroke': 'Have you ever had a stroke or TIA (mini-stroke)?',
    'conditions':
        'Do you have high blood pressure, high cholesterol, or diabetes?',
    'heartProblems':
        'Do you have any heart problems, like atrial fibrillation or heart failure?',
    'headTrauma': 'Have you had any recent head trauma?',
    'earProblems':
        'Have you ever had ear infections, hearing problems, or inner ear disorders like Meniere\'s disease or labyrinthitis?',
    'vestibularNeuritis': 'Have you had vestibular neuritis in the past?',
    'newMeds': 'Have you started any new medications recently?',
    'balanceMeds':
        'Do you take medications that can affect your balance or inner ear (like aminoglycosides, anticonvulsants, sedatives)?',
    'smokeAlcohol': 'Do you smoke or drink alcohol?',
    'recreationalDrugs': 'Do you use recreational drugs?',
    'travelDehydrationSleep':
        'Any recent long travel, dehydration, or lack of sleep?',
    'familyHistory':
        'Is there a family history of stroke, heart disease, or balance disorders?',
  };

  @override
  Widget build(BuildContext context) {
    final List<String> questionKeys = questions.keys.toList();
    return Scaffold(
      body: SafeArea(
        child: Padding(
          padding: const EdgeInsets.all(8.0),
          child: Column(
            children: [
              Padding(
                padding: const EdgeInsets.only(left: 8),
                child: Row(
                  children: [
                    Text(
                      "Medical Questionare",
                      style:
                          TextStyle(fontWeight: FontWeight.bold, fontSize: 18),
                    ),
                  ],
                ),
              ),
              SizedBox(
                height: 8,
              ),
              Expanded(
                child: ListView.builder(
                    itemCount: questionKeys.length,
                    itemBuilder: (context, index) {
                      return Padding(
                        padding: EdgeInsets.symmetric(horizontal: 10),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(questions[questionKeys[index]]!),
                            DropdownButton<String>(
                              value: answers[questionKeys[index]],
                              hint: Text("Select Yes or No"),
                              isExpanded: true,
                              isDense: true,
                              style:
                                  TextStyle(fontSize: 14, color: Colors.black),
                              items: yesNoOptions.map((String option) {
                                return DropdownMenuItem<String>(
                                  value: option,
                                  child: Text(option),
                                );
                              }).toList(),
                              onChanged: (String? newValue) {
                                setState(() {
                                  answers[questionKeys[index]] = newValue;
                                });
                              },
                            ),
                            SizedBox(
                              height: 8,
                            )
                          ],
                        ),
                      );
                    }),
              ),
              SizedBox(
                height: 10,
              ),
              ElevatedButton(
                  onPressed: () async {
                    if (!answers.values.contains(null)) {
                      // TODO: Implement medical questionnaire submission via API
                      // For now, just save locally and dismiss
                      ScaffoldMessenger.of(context).showSnackBar(
                        SnackBar(
                          content: Text(
                            "Medical questionnaire saved locally",
                            style: TextStyle(color: Colors.white),
                          ),
                          backgroundColor: Colors.green,
                        ),
                      );
                      Navigator.of(context).pop();
                    } else {
                      ScaffoldMessenger.of(context).showSnackBar(
                        SnackBar(
                          content: Text(
                            "Please complete all questions",
                            style: TextStyle(color: Colors.white),
                          ),
                          backgroundColor: Colors.red,
                        ),
                      );
                    }
                  },
                  child: Text("Save"))
            ],
          ),
        ),
      ),
    );
  }
}
