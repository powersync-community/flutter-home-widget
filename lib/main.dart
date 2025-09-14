import 'package:flutter/material.dart';
import 'package:flutter_home_widget/widget_callback.dart';
import 'package:flutter_home_widget/powesync.dart';
import 'package:home_widget/home_widget.dart';
import 'dart:developer' as developer;

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized(); //required to get sqlite filepath from path_provider before UI has initialized
  await openDatabase();
  await db.connect(connector: connector);
  runApp(const PowerSyncApp());
}

class PowerSyncApp extends StatelessWidget {
  const PowerSyncApp({super.key});

  @override
  Widget build(BuildContext context) {
    final button = FloatingActionButton(
      onPressed: () async {
        TodoList.create();
      },
      tooltip: 'Create List',
      child: const Icon(Icons.add),
    );
    return MaterialApp(
      title: 'Flutter Demo',

      theme: ThemeData(
        colorScheme: ColorScheme.fromSeed(seedColor: Colors.deepPurple),
      ),
      home: Scaffold(
        appBar: AppBar(title: const Text('Todo Lists')),
        body: const ListsWidget(),
        floatingActionButton: button,
      ),
    );
  }
}

class ListsWidget extends StatefulWidget {
  const ListsWidget({super.key});

  @override
  State<ListsWidget> createState() => _ListsWidgetState();
}

final String appGroupId = 'group.com.powersync.flutterHomeWidget';
final String widgetName = 'PowerSyncWidget';
final String dataKey = 'data_from_flutter';

class _ListsWidgetState extends State<ListsWidget> {
  @override
  void initState() {
    super.initState();

    HomeWidget.setAppGroupId(appGroupId).then((_) {
      HomeWidget.registerInteractivityCallback(widgetCallback);
    });


    TodoList.watchLists().listen((lists) async {
      final data = lists.map((list) => '${list.id}:${list.name}').join(',');
      final saved =
          await HomeWidget.saveWidgetData<String>(dataKey, data) ?? false;
      if (!saved) {
        developer.log('Failed to save data to widget', name: 'ListsWidget');
        return;
      }
      await HomeWidget.updateWidget(
        name: widgetName,
        iOSName: widgetName,
        androidName: widgetName,
        qualifiedAndroidName: widgetName,
      );
    });
  }

  @override
  Widget build(BuildContext context) {
    return StreamBuilder(
      stream: TodoList.watchListsWithStats(),
      builder: (context, snapshot) {
        if (snapshot.data case final todoLists?) {
          return ListView(
            padding: const EdgeInsets.symmetric(vertical: 8.0),
            children: todoLists.map((list) {
              final subtext = [
                if (list.pendingCount != null) '${list.pendingCount} pending',
                if (list.completedCount != null)
                  '${list.completedCount} completed',
              ].join(', ');

              return Card(
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: <Widget>[
                    ListTile(
                      leading: const Icon(Icons.list),
                      title: Text(list.name),
                      subtitle: Text(subtext),
                    ),
                    Row(
                      mainAxisAlignment: MainAxisAlignment.end,
                      children: [
                        IconButton(
                          icon: const Icon(Icons.delete),
                          onPressed: () async {
                            await db.execute('DELETE FROM lists WHERE id = ?', [
                              list.id,
                            ]);
                          },
                        ),
                      ],
                    ),
                    // Delete button
                  ],
                ),
              );
            }).toList(),
          );
        } else {
          return const CircularProgressIndicator();
        }
      },
    );
  }
}
