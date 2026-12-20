import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() => runApp(MaterialApp(
  theme: ThemeData(colorSchemeSeed: Colors.teal),
  home: const Plants(),
));

class Plants extends StatefulWidget {
  const Plants({super.key});
  @override
  State<Plants> createState() => _PlantsState();
}

class _PlantsState extends State<Plants> {
  final store=SharedPreferencesAsync();
  final name=TextEditingController();
  List<Map<String,dynamic>> plants=[];
  bool ready=false;
  int interval=7;

  @override
  void initState(){
    super.initState();
    load();
  }

  Future<void> load() async {
    try {
      final rows=jsonDecode(await store.getString('plants')??'[]') as List;
      if(mounted)setState((){plants=rows.cast<Map<String,dynamic>>();ready=true;});
    } catch(_){if(mounted)ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content:Text('Could not read the plant list.')));}
  }

  Future<void> save(List<Map<String,dynamic>> next) async {
    setState(()=>ready=false);
    try {
      await store.setString('plants',jsonEncode(next));
      if(mounted)setState(()=>plants=next);
    } catch(_){if(mounted)ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content:Text('Changes not saved.')));}
    finally{if(mounted)setState(()=>ready=true);}
  }

  @override
  void dispose(){name.dispose();super.dispose();}

  @override
  Widget build(BuildContext context)=>Scaffold(
    appBar:AppBar(title:const Text('Plant care')),
    body:ListView(padding:const EdgeInsets.all(20),children:[
      TextField(controller:name,decoration:const InputDecoration(labelText:'Plant name')),
      DropdownButton<int>(value:interval,items:[for(final n in [1,3,7,10,14,21,30])
        DropdownMenuItem(value:n,child:Text('Check every $n days'))],onChanged:(v)=>setState(()=>interval=v??7)),
      FilledButton(onPressed:!ready?null:()async{
        if(name.text.trim().isEmpty)return;
        await save([...plants,{'name':name.text.trim(),'days':interval,'next':DateTime.now().toIso8601String()}]);
        name.clear();
      },child:const Text('Add plant')),
      if(ready&&plants.isEmpty)const Text('Add your first plant to start a local care schedule.'),
      for(final p in plants) ListTile(
        leading:const Icon(Icons.eco_outlined),
        title:Text(p['name']),
        subtitle:Text(DateTime.parse(p['next']).isAfter(DateTime.now())?'Next check · '+p['next'].substring(0,10):'Check today'),
        trailing:IconButton(icon:const Icon(Icons.check),tooltip:'Checked today',onPressed:!ready?null:(){
          final next=DateTime.now().add(Duration(days:p['days'] as int));
          save([for(final row in plants)if(identical(row,p)){...p,'next':next.toIso8601String()} else row]);
        }),
      ),
    ]),
  );
}
