import 'dart:convert';
import 'dart:math';
import 'dart:typed_data';
import 'package:csv/csv.dart';
import 'package:file_picker/file_picker.dart';
import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'services/draw_engine.dart';

void main() => runApp(const AhmRaffleApp());

class AhmRaffleApp extends StatelessWidget {
  const AhmRaffleApp({super.key});
  @override
  Widget build(BuildContext context) => MaterialApp(
    title: 'AHM Raffle', debugShowCheckedModeBanner: false,
    theme: ThemeData(useMaterial3: true, colorScheme: ColorScheme.fromSeed(seedColor: const Color(0xFF6046A5))),
    home: const Directionality(textDirection: TextDirection.rtl, child: RafflePage()),
  );
}

class DrawEntry {
  DrawEntry(this.date, this.winners, this.total);
  final DateTime date;
  final List<String> winners;
  final int total;
  Map<String, dynamic> toJson() => {'date': date.toIso8601String(), 'winners': winners, 'total': total};
  factory DrawEntry.fromJson(Map<String, dynamic> j) => DrawEntry(
    DateTime.tryParse(j['date'] ?? '') ?? DateTime.now(),
    (j['winners'] as List? ?? []).map((e) => e.toString()).toList(),
    (j['total'] as num?)?.toInt() ?? 0);
}

class RafflePage extends StatefulWidget {
  const RafflePage({super.key});
  @override
  State<RafflePage> createState() => _RafflePageState();
}

class _RafflePageState extends State<RafflePage> with SingleTickerProviderStateMixin {
  final people = <String>[];
  final history = <DrawEntry>[];
  final one = TextEditingController();
  final bulk = TextEditingController();
  final search = TextEditingController();
  final count = TextEditingController(text: '1');
  final rng = Random.secure();
  late final AnimationController spin;
  bool ready = false, busy = false, removeWinners = false, wheel = true;
  String query = '';
  @override
  void initState() {
    super.initState();
    spin = AnimationController(vsync: this, duration: const Duration(milliseconds: 2600));
    search.addListener(() => setState(() => query = search.text.trim().toLowerCase()));
    _load();
  }
  Future<void> _load() async {
    final p = await SharedPreferences.getInstance();
    if (!mounted) return;
    setState(() {
      people.addAll(p.getStringList('people') ?? []);
      for (final s in p.getStringList('history') ?? <String>[]) {
        try { history.add(DrawEntry.fromJson(jsonDecode(s))); } catch (_) {}
      }
      removeWinners = p.getBool('removeWinners') ?? false;
      ready = true;
    });
  }
  Future<void> _save() async {
    final p = await SharedPreferences.getInstance();
    await p.setStringList('people', people);
    await p.setStringList('history', history.map((e) => jsonEncode(e.toJson())).toList());
    await p.setBool('removeWinners', removeWinners);
  }
  @override
  void dispose() { one.dispose(); bulk.dispose(); search.dispose(); count.dispose(); spin.dispose(); super.dispose(); }
  void msg(String s) { if (mounted) ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(s))); }

  Future<void> addOne() async {
    final n = one.text.trim(); if (n.isEmpty) return;
    setState(() { people.add(n); one.clear(); }); await _save();
  }
  Future<void> addBulk() async {
    final names = bulk.text.split(RegExp(r'[\r\n,;]+')).map((e) => e.trim()).where((e) => e.isNotEmpty).toList();
    if (names.isEmpty) return;
    setState(() { people.addAll(names); bulk.clear(); }); await _save(); msg('${names.length} نفر اضافه شد.');
  }
  Future<void> edit(int i) async {
    final c = TextEditingController(text: people[i]);
    final v = await showDialog<String>(context: context, builder: (ctx) => AlertDialog(
      title: const Text('ویرایش شرکت‌کننده'), content: TextField(controller: c, autofocus: true),
      actions: [TextButton(onPressed: () => Navigator.pop(ctx), child: const Text('لغو')),
        FilledButton(onPressed: () => Navigator.pop(ctx, c.text.trim()), child: const Text('ذخیره'))]));
    c.dispose(); if (v == null || v.isEmpty) return;
    setState(() => people[i] = v); await _save();
  }
  Future<void> delete(int i) async {
    final ok = await showDialog<bool>(context: context, builder: (ctx) => AlertDialog(
      title: const Text('حذف شود؟'), content: Text('${people[i]}'),
      actions: [TextButton(onPressed: () => Navigator.pop(ctx, false), child: const Text('لغو')),
        FilledButton(onPressed: () => Navigator.pop(ctx, true), child: const Text('حذف'))]));
    if (ok != true) return; setState(() => people.removeAt(i)); await _save();
  }
  Future<void> draw() async {
    final n = int.tryParse(count.text.trim());
    if (busy || people.isEmpty) return;
    if (n == null || n < 1 || n > people.length) { msg('تعداد برنده باید بین ۱ تا تعداد افراد باشد.'); return; }
    final total = people.length; setState(() => busy = true);
    if (wheel) await spin.forward(from: 0);
    final result = DrawEngine.pick(people, n);
    final winners = result.items;
    if (!mounted) return;
    setState(() {
      history.insert(0, DrawEntry(DateTime.now(), winners, total));
      if (removeWinners) {
        final selected = List<int>.of(result.indices)..sort((a, b) => b.compareTo(a));
        for (final index in selected) { people.removeAt(index); }
      }
      busy = false;
    });
    await _save(); showWinners(winners);
  }
  void showWinners(List<String> winners) => showDialog<void>(context: context, builder: (ctx) => AlertDialog(
    icon: const Icon(Icons.emoji_events, color: Colors.amber, size: 44), title: const Text('برنده‌ها مشخص شدند!'),
    content: Column(mainAxisSize: MainAxisSize.min, children: winners.asMap().entries.map((e) =>
      ListTile(leading: CircleAvatar(child: Text('${e.key + 1}')), title: Text(e.value))).toList()),
    actions: [FilledButton(onPressed: () => Navigator.pop(ctx), child: const Text('باشه'))]));

  Future<void> importCsv() async {
    try {
      final f = await FilePicker.platform.pickFiles(type: FileType.custom, allowedExtensions: ['csv','txt'], withData: true);
      if (f == null || f.files.single.bytes == null) return;
      final rows = const CsvToListConverter(shouldParseNumbers: false).convert(utf8.decode(f.files.single.bytes!, allowMalformed: true));
      final names = <String>[];
      for (final row in rows) { for (final cell in row) { final s = cell.toString().trim(); if (s.isNotEmpty) names.add(s); } }
      if (names.isEmpty) { msg('فایل نامی ندارد.'); return; }
      setState(() => people.addAll(names)); await _save(); msg('${names.length} مورد وارد شد.');
    } catch (e) { msg('خطا در ورود فایل: $e'); }
  }
  Future<void> exportCsv() async {
    try {
      final data = const ListToCsvConverter().convert([['نام شرکت‌کننده'], ...people.map((e) => [e])]);
      final bytes = Uint8List.fromList([0xEF,0xBB,0xBF,...utf8.encode(data)]);
      await FilePicker.platform.saveFile(fileName: 'ahm-raffle.csv', type: FileType.custom, allowedExtensions: ['csv'], bytes: bytes);
      msg('خروجی CSV آماده شد.');
    } catch (e) { msg('خطا در خروجی: $e'); }
  }
  Future<void> backup() async {
    try {
      final data = jsonEncode({'format':'AHM-Raffle-Backup','participants':people,'history':history.map((e)=>e.toJson()).toList(),'removeWinners':removeWinners});
      final bytes = Uint8List.fromList([0xEF,0xBB,0xBF,...utf8.encode(data)]);
      await FilePicker.platform.saveFile(fileName:'ahm-raffle-backup.json', type:FileType.custom, allowedExtensions:['json'], bytes:bytes);
    } catch (e) { msg('پشتیبان‌گیری ناموفق: $e'); }
  }
  Future<void> restore() async {
    try {
      final f = await FilePicker.platform.pickFiles(type:FileType.custom, allowedExtensions:['json'], withData:true);
      if (f == null || f.files.single.bytes == null) return;
      final d = jsonDecode(utf8.decode(f.files.single.bytes!,allowMalformed:true)) as Map<String,dynamic>;
      if (d['format'] != 'AHM-Raffle-Backup') { msg('فایل پشتیبان معتبر نیست.'); return; }
      final ps = (d['participants'] as List? ?? []).map((e)=>e.toString()).toList();
      final hs = (d['history'] as List? ?? []).map((e)=>DrawEntry.fromJson(Map<String,dynamic>.from(e))).toList();
      setState(() { people..clear()..addAll(ps); history..clear()..addAll(hs); removeWinners=d['removeWinners']==true; });
      await _save(); msg('بازیابی انجام شد.');
    } catch (e) { msg('بازیابی ناموفق: $e'); }
  }
  void historySheet() => showModalBottomSheet<void>(context:context, isScrollControlled:true, builder:(ctx)=>Directionality(
    textDirection:TextDirection.rtl, child:SafeArea(child:SizedBox(height:MediaQuery.of(ctx).size.height*.75,
      child:Column(children:[
        Padding(padding:const EdgeInsets.all(16),child:Text('تاریخچه قرعه‌کشی',style:Theme.of(ctx).textTheme.titleLarge)),
        Expanded(child:history.isEmpty?const Center(child:Text('تاریخچه خالی است.')):ListView.builder(
          itemCount:history.length,itemBuilder:(ctx,i){final h=history[i];return ListTile(
            leading:CircleAvatar(child:Text('${i+1}')),title:Text(h.winners.join('، ')),
            subtitle:Text('${h.date.toLocal()} • از ${h.total} نفر'));}))
      ])))));
  @override
  Widget build(BuildContext context) {
    if (!ready) return const Scaffold(body:Center(child:CircularProgressIndicator()));
    final indices = List<int>.generate(people.length,(i)=>i).where((i)=>people[i].toLowerCase().contains(query)).toList();
    return Scaffold(
      appBar:AppBar(title:const Text('AHM Raffle'),centerTitle:true,actions:[
        PopupMenuButton<String>(onSelected:(v){if(v=='in')importCsv();if(v=='out')exportCsv();if(v=='backup')backup();if(v=='restore')restore();if(v=='history')historySheet();},
          itemBuilder:(_)=>const[
            PopupMenuItem(value:'in',child:Text('ورود CSV / TXT')),PopupMenuItem(value:'out',child:Text('خروجی CSV')),
            PopupMenuItem(value:'backup',child:Text('پشتیبان‌گیری')),PopupMenuItem(value:'restore',child:Text('بازیابی پشتیبان')),
            PopupMenuItem(value:'history',child:Text('تاریخچه کامل'))])
      ]),
      body:Center(child:ConstrainedBox(constraints:const BoxConstraints(maxWidth:950),child:ListView(padding:const EdgeInsets.all(16),children:[
        Container(padding:const EdgeInsets.all(22),decoration:BoxDecoration(borderRadius:BorderRadius.circular(22),
          gradient:const LinearGradient(colors:[Color(0xFF4F3A8D),Color(0xFF9274D4)])),
          child:const Column(children:[Icon(Icons.stars,color:Colors.white,size:42),SizedBox(height:8),
            Text('قرعه‌کشی حرفه‌ای، ساده و آفلاین',style:TextStyle(color:Colors.white,fontSize:21,fontWeight:FontWeight.bold)),
            Text('فهرست بساز، تنظیم کن و قرعه را اجرا کن.',style:TextStyle(color:Colors.white))])),
        const SizedBox(height:14),
        Card(child:Padding(padding:const EdgeInsets.all(16),child:Column(crossAxisAlignment:CrossAxisAlignment.stretch,children:[
          Text('مدیریت شرکت‌کنندگان',style:Theme.of(context).textTheme.titleLarge),const SizedBox(height:10),
          Row(children:[Expanded(child:TextField(controller:one,onSubmitted:(_)=>addOne(),decoration:const InputDecoration(labelText:'نام یک نفر',border:OutlineInputBorder()))),
            const SizedBox(width:8),FilledButton(onPressed:addOne,child:const Text('افزودن'))]),
          const SizedBox(height:10),TextField(controller:bulk,minLines:2,maxLines:5,decoration:const InputDecoration(labelText:'ورود گروهی نام‌ها',helperText:'هر خط یک نفر یا جداشده با ویرگول',border:OutlineInputBorder())),
          OutlinedButton.icon(onPressed:addBulk,icon:const Icon(Icons.group_add),label:const Text('افزودن گروهی')),
          Row(mainAxisAlignment:MainAxisAlignment.spaceBetween,children:[Text('تعداد افراد: ${people.length}'),TextButton.icon(onPressed:importCsv,icon:const Icon(Icons.file_open),label:const Text('ورود فایل'))])
        ]))),
        const SizedBox(height:14),
        Card(child:Padding(padding:const EdgeInsets.all(16),child:Column(crossAxisAlignment:CrossAxisAlignment.stretch,children:[
          Text('تنظیمات قرعه‌کشی',style:Theme.of(context).textTheme.titleLarge),
          TextField(controller:count,keyboardType:TextInputType.number,decoration:const InputDecoration(labelText:'تعداد برنده‌ها',border:OutlineInputBorder())),
          SwitchListTile(contentPadding:EdgeInsets.zero,title:const Text('حذف برنده‌ها از فهرست بعد از قرعه'),value:removeWinners,onChanged:(v)async{setState(()=>removeWinners=v);await _save();}),
          SegmentedButton<bool>(segments:const[ButtonSegment(value:true,label:Text('گردونه'),icon:Icon(Icons.casino)),ButtonSegment(value:false,label:Text('انتخاب سریع'),icon:Icon(Icons.bolt))],
            selected:{wheel},onSelectionChanged:(v)=>setState(()=>wheel=v.first)),
          SizedBox(height:165,child:Center(child:AnimatedBuilder(animation:spin,builder:(_,__)=>Transform.rotate(angle:wheel?spin.value*pi*10:0,
            child:wheel?CustomPaint(size:const Size(155,155),painter:WheelPainter()):const Icon(Icons.bolt,size:100,color:Color(0xFF6046A5)))))),
          FilledButton.icon(onPressed:busy||people.isEmpty?null:draw,icon:const Icon(Icons.play_arrow),label:Text(busy?'در حال قرعه‌کشی...':'شروع قرعه‌کشی'))
        ]))),
        const SizedBox(height:14),
        Card(child:Padding(padding:const EdgeInsets.all(16),child:Column(crossAxisAlignment:CrossAxisAlignment.stretch,children:[
          Row(children:[Expanded(child:Text('فهرست افراد (${people.length})',style:Theme.of(context).textTheme.titleLarge)),IconButton(onPressed:exportCsv,icon:const Icon(Icons.download))]),
          TextField(controller:search,decoration:const InputDecoration(prefixIcon:Icon(Icons.search),hintText:'جست‌وجو',border:OutlineInputBorder())),
          ...indices.take(150).map((i)=>ListTile(dense:true,title:Text(people[i]),leading:CircleAvatar(child:Text('${i+1}')),
            trailing:Wrap(children:[IconButton(onPressed:()=>edit(i),icon:const Icon(Icons.edit_outlined)),IconButton(onPressed:()=>delete(i),icon:const Icon(Icons.delete_outline))]))),
          if(indices.length>150)const Text('برای نمایش سبک‌تر، فقط ۱۵۰ نتیجه اول نشان داده می‌شود.'),
          if(indices.isEmpty)const Text('موردی پیدا نشد.')
        ]))),
        const SizedBox(height:14),
        Card(child:Padding(padding:const EdgeInsets.all(16),child:Column(children:[
          Row(children:[Expanded(child:Text('تاریخچه قرعه‌ها',style:Theme.of(context).textTheme.titleLarge)),TextButton(onPressed:historySheet,child:const Text('مشاهده همه'))]),
          if(history.isEmpty)const Text('هنوز قرعه‌ای ثبت نشده است.') else ...history.take(3).map((h)=>ListTile(
            leading:const Icon(Icons.history),title:Text(h.winners.join('، ')),subtitle:Text('${h.date.toLocal()} • از ${h.total} نفر')))
        ]))),
        const SizedBox(height:12),const Text('نسخه ۰.۲.۰ • ذخیره‌سازی محلی روی دستگاه',textAlign:TextAlign.center,style:TextStyle(color:Colors.black54,fontSize:12))
      ]))))
    );
  }
}

class WheelPainter extends CustomPainter {
  @override
  void paint(Canvas canvas,Size size) {
    const colors=[Color(0xFF6046A5),Color(0xFFE5A93D),Color(0xFF268C83),Color(0xFFD45D79),Color(0xFF4776B8),Color(0xFF8A65B5),Color(0xFF5C9B65),Color(0xFFE17B45)];
    final c=Offset(size.width/2,size.height/2),r=min(size.width,size.height)/2,rect=Rect.fromCircle(center:c,radius:r);
    final p=Paint()..style=PaintingStyle.fill;
    for(var i=0;i<colors.length;i++){p.color=colors[i];canvas.drawArc(rect,-pi/2+i*2*pi/colors.length,2*pi/colors.length,true,p);}
    canvas.drawCircle(c,r*.17,Paint()..color=Colors.white);
    canvas.drawCircle(c,r*.1,Paint()..color=const Color(0xFF6046A5));
    final arrow=Path()..moveTo(c.dx,0)..lineTo(c.dx-12,24)..lineTo(c.dx+12,24)..close();
    canvas.drawPath(arrow,Paint()..color=const Color(0xFF25213A));
  }
  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate)=>false;
}
