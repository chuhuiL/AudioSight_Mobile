import 'package:amplify_flutter/amplify_flutter.dart';
import 'package:amplify_storage_s3/amplify_storage_s3.dart';
import 'package:audiosight/testDetails.dart';
import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:path/path.dart' as p;

class RecordsPage extends StatefulWidget {
  const RecordsPage({super.key});

  @override
  State<RecordsPage> createState() => _RecordsPageState();
}

class _RecordsPageState extends State<RecordsPage> {
  final Set<String> subfolders = {};
  Map<String, dynamic> files = {};
  bool doneFetch = false;
  late String patientId;

  // List all tests
  Future<void> fetchFileList() async {
    try {
      String? nextToken;
      bool hasNextPage;
      List<String> paths = [];
      do {
        AuthUser user = await Amplify.Auth.getCurrentUser();
        patientId = user.userId;
        final String basePath = 'uploads/$patientId/';
        final result = await Amplify.Storage.list(
          path: StoragePath.fromString(basePath),
          options: StorageListOptions(
            nextToken: nextToken,
            pluginOptions: const S3ListPluginOptions(
              excludeSubPaths: false,
            ),
          ),
        ).result;

        final sortedItems = result.items
            .where((item) => item.lastModified != null)
            .toList()
          ..sort((a, b) => b.lastModified!.compareTo(a.lastModified!));

        for (final item in sortedItems) {
          final relativePath = item.path.replaceFirst(basePath, '');
          paths.add(relativePath);
        }

        nextToken = result.nextToken;
        hasNextPage = result.hasNextPage;
      } while (hasNextPage);
      // create nested file structure

      setState(() {
        files = buildNestedStructure(paths);
        doneFetch = true;
      });
    } on StorageException catch (e) {
      safePrint(e.message);
    }
  }

  void printNested(Map<String, dynamic> tree, [String indent = '']) {
    tree.forEach((key, value) {
      print('$indent📁 $key');
      if (value is Map<String, dynamic>) {
        printNested(value, '$indent  ');
      }
    });
  }

  void addToNested(String path, Map<String, dynamic> target) {
    final parts = path.split('/');
    final head = parts.first;
    final tail = parts.skip(1).join('/');

    // Ensure the head entry is a Map<String, dynamic>
    if (target[head] == null) {
      target[head] = <String, dynamic>{};
    } else if (target[head] is! Map<String, dynamic>) {
      target[head] = <String, dynamic>{};
    }

    if (tail.isNotEmpty) {
      addToNested(tail, target[head] as Map<String, dynamic>);
    }
  }

  Map<String, dynamic> buildNestedStructure(List<String> flatPaths) {
    final Map<String, dynamic> nested = {};
    for (final path in flatPaths) {
      addToNested(path, nested);
    }
    return nested;
  }

  String formatDate(DateTime date) {
    return DateFormat('yyyy-MM-dd HH:mm:ss').format(date);
  }

  //Pull down to update

  //Load more

  @override
  void initState() {
    // TODO: implement initState
    super.initState();
    fetchFileList();
  }

  @override
  void dispose() {
    // TODO: implement dispose
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final file_keys = files.keys.toList();
    return Scaffold(
      appBar: AppBar(
        title: Text(
          "Records",
          style:
              TextStyle(color: Color(0xff2B85FF), fontWeight: FontWeight.bold),
        ),
        centerTitle: true,
        backgroundColor: Colors.white,
        surfaceTintColor: Colors.transparent,
        shadowColor: Colors.grey[300],
        elevation: 1,
      ),
      body: files.isEmpty
          ? Center(child: doneFetch ? Text("No Data") : CircularProgressIndicator())
          : ListView.builder(
              itemCount: file_keys.length,
              itemBuilder: (BuildContext context, int index) {
                return Padding(
                  padding: const EdgeInsets.all(8.0),
                  child: Card(
                    elevation: 3,
                    child: Padding(
                      padding: const EdgeInsets.all(8.0),
                      child: Column(
                        children: [
                          Row(
                            children: [
                              Text(formatDate(
                                  DateTime.fromMillisecondsSinceEpoch(int.parse(
                                      file_keys[index].split('_').last)))),
                            ],
                          ),
                          ...files[file_keys[index]].keys.map((n) {
                            return ElevatedButton(
                                onPressed: () {
                                  final f = files[file_keys[index]][n]
                                          ['processed']
                                      ?.keys
                                      .toList();

                                  if (f != null &&
                                      f.contains('annotated.mp4') &&
                                      f.contains('combined.csv') &&
                                      f.contains('orientation_estimates.csv')) {
                                    Navigator.push(
                                        context,
                                        MaterialPageRoute(
                                            builder: (context) => TestDetails(
                                                filePath: p.join(
                                                    'uploads/$patientId/',
                                                    file_keys[index],
                                                    n, 'processed'))));
                                  } else {
                                    ScaffoldMessenger.of(context).showSnackBar(
                                        SnackBar(
                                            content: Text('Not available')));
                                  }
                                  // Navigator.push(
                                  //     context,
                                  //     MaterialPageRoute(
                                  //         builder: (context) => TestDetails(
                                  //             filePath: p.join(
                                  //                 'uploads/$patientId/',
                                  //                 file_keys[index],
                                  //                 n))));
                                },
                                child: Row(
                                  children: [
                                    Text(n),
                                  ],
                                ));
                          }).toList(),
                        ],
                      ),
                    ),
                  ),
                );
              }),
    );
  }
}
