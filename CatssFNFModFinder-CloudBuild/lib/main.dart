import 'package:flutter/material.dart';
import 'package:url_launcher/url_launcher.dart';

void main() => runApp(const CatssApp());

const Color bg = Color(0xFF0B110E);
const Color panel = Color(0xFF121D17);
const Color panel2 = Color(0xFF19271F);
const Color green = Color(0xFF56E39A);
const Color muted = Color(0xFF9AAFA2);

class CatssApp extends StatelessWidget {
  const CatssApp({super.key});
  @override
  Widget build(BuildContext context) => MaterialApp(
    title: 'Catss FNF Mod Finder',
    debugShowCheckedModeBanner: false,
    theme: ThemeData(
      brightness: Brightness.dark,
      scaffoldBackgroundColor: bg,
      colorScheme: ColorScheme.fromSeed(seedColor: green, brightness: Brightness.dark),
      useMaterial3: true,
      fontFamily: 'Arial',
    ),
    home: const FinderHome(),
  );
}

class ModEntry {
  final String name, creator, source, description, category;
  final int likes;
  final String? url;
  const ModEntry(this.name, this.creator, this.source, this.description,
      this.category, this.likes, {this.url});
}

const mods = <ModEntry>[
  ModEntry('Indie Cross', 'Team Indie Cross', 'GameBanana',
      'Um crossover com personagens e músicas de vários jogos indie.', 'Popular', 98500),
  ModEntry('VS. Whitty', ' sock. and team', 'GameBanana',
      'Um dos mods clássicos da comunidade Friday Night Funkin’.', 'Clássicos', 76200),
  ModEntry('HORIZON', 'Comunidade FNF', 'GameJolt',
      'Uma experiência musical com visuais e faixas personalizadas.', 'Novos', 12400),
  ModEntry('Mario’s Madness', 'Redsty Phoenix', 'GameBanana',
      'Uma aventura temática inspirada no universo Mario.', 'Popular', 68100),
  ModEntry('Doki Doki Takeover', 'Team TBD', 'GameBanana',
      'Personagens e músicas inspirados em Literature Club.', 'História', 45200),
  ModEntry('Online VS', 'FNF Community', 'GitHub',
      'Projeto comunitário com foco em partidas multiplayer.', 'Ferramentas', 18900),
];

class FinderHome extends StatefulWidget {
  const FinderHome({super.key});
  @override
  State<FinderHome> createState() => _FinderHomeState();
}

class _FinderHomeState extends State<FinderHome> {
  int selectedNav = 0;
  String category = 'Todos';
  String query = '';
  final Set<String> favorites = {};

  List<ModEntry> get visibleMods {
    return mods.where((m) {
      final q = query.toLowerCase();
      final matchesQuery = q.isEmpty || '${m.name} ${m.creator} ${m.source}'.toLowerCase().contains(q);
      final matchesCategory = category == 'Todos' || m.category == category;
      final matchesFav = selectedNav != 2 || favorites.contains(m.name);
      return matchesQuery && matchesCategory && matchesFav;
    }).toList();
  }

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(builder: (context, constraints) {
      final compact = constraints.maxWidth < 760;
      return Scaffold(
        body: SafeArea(
          child: Row(children: [
            if (!compact) _sidebar(),
            Expanded(child: Column(children: [
              _topBar(compact),
              Expanded(child: _content(compact)),
              if (compact) _bottomNav(),
            ])),
          ]),
        ),
      );
    });
  }

  Widget _sidebar() => Container(
    width: 238, color: const Color(0xFF0E1712),
    padding: const EdgeInsets.fromLTRB(18, 22, 14, 18),
    child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
      _brand(),
      const SizedBox(height: 38),
      const Text('BIBLIOTECA', style: TextStyle(color: muted, fontSize: 10, letterSpacing: 2, fontWeight: FontWeight.bold)),
      const SizedBox(height: 12),
      _navItem(Icons.grid_view_rounded, 'Explorar', 0),
      _navItem(Icons.trending_up_rounded, 'Em alta', 1),
      _navItem(Icons.favorite_rounded, 'Favoritos', 2),
      const SizedBox(height: 28),
      const Text('FONTES', style: TextStyle(color: muted, fontSize: 10, letterSpacing: 2, fontWeight: FontWeight.bold)),
      const SizedBox(height: 12),
      _sourceItem('GameBanana'),
      _sourceItem('Game Jolt'),
      _sourceItem('itch.io'),
      _sourceItem('GitHub'),
      const Spacer(),
      Container(
        padding: const EdgeInsets.all(13),
        decoration: BoxDecoration(color: panel, borderRadius: BorderRadius.circular(14), border: Border.all(color: green.withOpacity(.18))),
        child: const Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Icon(Icons.bolt, color: green), SizedBox(height: 8),
          Text('CATSS FINDER', style: TextStyle(fontWeight: FontWeight.w900, letterSpacing: 1)),
          SizedBox(height: 4),
          Text('Seu universo de mods FNF.', style: TextStyle(color: muted, fontSize: 11)),
        ]),
      ),
    ]),
  );

  Widget _brand() => Row(children: [
    Container(width: 42, height: 42, decoration: BoxDecoration(color: green, borderRadius: BorderRadius.circular(13)),
      child: const Icon(Icons.music_note_rounded, color: Color(0xFF07130C), size: 27)),
    const SizedBox(width: 10),
    const Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
      Text('CATSS', style: TextStyle(fontSize: 18, fontWeight: FontWeight.w900, letterSpacing: 2)),
      Text('FNF MOD FINDER', style: TextStyle(color: green, fontSize: 9, letterSpacing: 1.5, fontWeight: FontWeight.bold)),
    ])),
  ]);

  Widget _navItem(IconData icon, String label, int index) {
    final active = selectedNav == index;
    return Padding(padding: const EdgeInsets.only(bottom: 5), child: InkWell(
      borderRadius: BorderRadius.circular(11), onTap: () => setState(() => selectedNav = index),
      child: Container(padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 12),
        decoration: BoxDecoration(color: active ? green.withOpacity(.13) : Colors.transparent, borderRadius: BorderRadius.circular(11),
          border: Border.all(color: active ? green.withOpacity(.28) : Colors.transparent)),
        child: Row(children: [Icon(icon, size: 18, color: active ? green : muted), const SizedBox(width: 12),
          Text(label, style: TextStyle(color: active ? Colors.white : muted, fontWeight: active ? FontWeight.bold : FontWeight.w500))]),
      ),
    ));
  }

  Widget _sourceItem(String name) => Padding(padding: const EdgeInsets.only(bottom: 13),
    child: Row(children: [Container(width: 7, height: 7, decoration: const BoxDecoration(color: green, shape: BoxShape.circle)),
      const SizedBox(width: 11), Text(name, style: const TextStyle(color: muted, fontSize: 13))]));

  Widget _topBar(bool compact) => Container(
    padding: EdgeInsets.fromLTRB(compact ? 16 : 28, 18, compact ? 16 : 28, 14),
    decoration: const BoxDecoration(border: Border(bottom: BorderSide(color: Color(0xFF1C2B22)))),
    child: Row(children: [
      if (compact) ...[_brand(), const Spacer()],
      if (!compact) const Text('ENCONTRE SEU PRÓXIMO MOD', style: TextStyle(color: muted, fontSize: 11, letterSpacing: 1.6, fontWeight: FontWeight.bold)),
      if (!compact) const Spacer(),
      Container(width: compact ? 42 : 290, height: 42, padding: const EdgeInsets.symmetric(horizontal: 12),
        decoration: BoxDecoration(color: panel, borderRadius: BorderRadius.circular(12), border: Border.all(color: const Color(0xFF26382D))),
        child: Row(children: [
          const Icon(Icons.search, color: muted, size: 19),
          if (!compact) ...[const SizedBox(width: 9), Expanded(child: TextField(
            onChanged: (v) => setState(() => query = v), style: const TextStyle(fontSize: 13),
            decoration: const InputDecoration(hintText: 'Buscar mods, criadores, fontes...', hintStyle: TextStyle(color: muted, fontSize: 12), border: InputBorder.none, isDense: true),
          ))],
        ])),
      if (compact) const SizedBox(width: 9),
      if (compact) IconButton(onPressed: () => showSearch(context: context, delegate: ModSearchDelegate((v) => setState(() => query = v))), icon: const Icon(Icons.manage_search, color: green)),
    ]),
  );

  Widget _content(bool compact) => SingleChildScrollView(
    padding: EdgeInsets.all(compact ? 17 : 30),
    child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
      Container(width: double.infinity, padding: EdgeInsets.all(compact ? 20 : 28),
        decoration: BoxDecoration(
          gradient: const LinearGradient(colors: [Color(0xFF1A4932), Color(0xFF10251A), Color(0xFF142019)]),
          borderRadius: BorderRadius.circular(20), border: Border.all(color: green.withOpacity(.24)),
        ),
        child: Stack(children: [
          Positioned(right: 0, top: -14, child: Icon(Icons.graphic_eq_rounded, size: compact ? 90 : 135, color: green.withOpacity(.12))),
          Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Container(padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
              decoration: BoxDecoration(color: green.withOpacity(.15), borderRadius: BorderRadius.circular(30)),
              child: const Text('FNF MODS • UM SÓ LUGAR', style: TextStyle(color: green, fontSize: 9, letterSpacing: 1.4, fontWeight: FontWeight.bold))),
            const SizedBox(height: 16),
            Text(selectedNav == 2 ? 'SEUS FAVORITOS' : 'DESCUBRA NOVOS\nUNIVERSOS.', style: TextStyle(fontSize: compact ? 25 : 34, height: 1.05, fontWeight: FontWeight.w900, letterSpacing: -1)),
            const SizedBox(height: 10),
            const Text('Explore mods da comunidade Friday Night Funkin’.', style: TextStyle(color: Color(0xFFB6CDBD), fontSize: 12)),
            const SizedBox(height: 18),
            Row(children: [
              const Icon(Icons.public, color: green, size: 15), const SizedBox(width: 7),
              const Text('Várias comunidades • Busca unificada', style: TextStyle(color: Color(0xFFD1E6D8), fontSize: 10)),
            ]),
          ]),
        ]),
      ),
      const SizedBox(height: 27),
      Row(children: [
        const Text('EXPLORAR MODS', style: TextStyle(fontSize: 15, fontWeight: FontWeight.w900, letterSpacing: 1.2)),
        const Spacer(), Text('${visibleMods.length} resultados', style: const TextStyle(color: muted, fontSize: 11)),
      ]),
      const SizedBox(height: 14),
      SingleChildScrollView(scrollDirection: Axis.horizontal, child: Row(children: [
        for (final c in ['Todos', 'Popular', 'Novos', 'Clássicos', 'História', 'Ferramentas'])
          Padding(padding: const EdgeInsets.only(right: 8), child: ChoiceChip(
            label: Text(c), selected: category == c, onSelected: (_) => setState(() => category = c),
            selectedColor: green.withOpacity(.2), backgroundColor: panel,
            side: BorderSide(color: category == c ? green.withOpacity(.5) : const Color(0xFF26382D)),
            labelStyle: TextStyle(color: category == c ? green : muted, fontSize: 11, fontWeight: FontWeight.bold),
          )),
      ])),
      const SizedBox(height: 15),
      if (visibleMods.isEmpty)
        Container(width: double.infinity, padding: const EdgeInsets.all(28), decoration: BoxDecoration(color: panel, borderRadius: BorderRadius.circular(16)),
          child: const Column(children: [Icon(Icons.search_off, color: muted, size: 32), SizedBox(height: 8), Text('Nenhum mod encontrado', style: TextStyle(color: muted))]))
      else
        LayoutBuilder(builder: (context, box) {
          final columns = box.maxWidth > 1050 ? 3 : box.maxWidth > 620 ? 2 : 1;
          return GridView.builder(
            shrinkWrap: true, physics: const NeverScrollableScrollPhysics(),
            itemCount: visibleMods.length,
            gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(crossAxisCount: columns, crossAxisSpacing: 13, mainAxisSpacing: 13, childAspectRatio: columns == 1 ? 2.9 : 1.48),
            itemBuilder: (context, i) => _modCard(visibleMods[i]),
          );
        }),
      const SizedBox(height: 25),
      const Center(child: Text('CATSS FNF MOD FINDER  •  PRIMEIRA VERSÃO', style: TextStyle(color: Color(0xFF607568), fontSize: 9, letterSpacing: 1.5))),
    ]),
  );

  Widget _modCard(ModEntry mod) {
    final fav = favorites.contains(mod.name);
    return InkWell(
      borderRadius: BorderRadius.circular(15), onTap: () => _showDetails(mod),
      child: Container(
        padding: const EdgeInsets.all(15),
        decoration: BoxDecoration(color: panel, borderRadius: BorderRadius.circular(15), border: Border.all(color: const Color(0xFF25372C))),
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Row(children: [
            Container(width: 43, height: 43, decoration: BoxDecoration(color: green.withOpacity(.13), borderRadius: BorderRadius.circular(12)),
              child: const Icon(Icons.music_note, color: green, size: 24)),
            const SizedBox(width: 11),
            Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Text(mod.name, maxLines: 1, overflow: TextOverflow.ellipsis, style: const TextStyle(fontWeight: FontWeight.w900, fontSize: 13)),
              Text('por ${mod.creator}', maxLines: 1, overflow: TextOverflow.ellipsis, style: const TextStyle(color: muted, fontSize: 10)),
            ])),
            IconButton(visualDensity: VisualDensity.compact, onPressed: () => setState(() => fav ? favorites.remove(mod.name) : favorites.add(mod.name)),
              icon: Icon(fav ? Icons.favorite : Icons.favorite_border, color: fav ? green : muted, size: 19)),
          ]),
          const Spacer(),
          Text(mod.description, maxLines: 2, overflow: TextOverflow.ellipsis, style: const TextStyle(color: Color(0xFFAABCB0), fontSize: 10, height: 1.35)),
          const SizedBox(height: 10),
          Row(children: [
            _tag(mod.source), const SizedBox(width: 6), _tag(mod.category),
            const Spacer(), const Icon(Icons.arrow_outward, color: green, size: 15),
          ]),
        ]),
      ),
    );
  }

  Widget _tag(String label) => Container(padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 4),
    decoration: BoxDecoration(color: panel2, borderRadius: BorderRadius.circular(5)),
    child: Text(label, style: const TextStyle(color: muted, fontSize: 9, fontWeight: FontWeight.bold)));

  Widget _bottomNav() => Container(
    decoration: const BoxDecoration(color: Color(0xFF0E1712), border: Border(top: BorderSide(color: Color(0xFF1C2B22)))),
    child: NavigationBar(backgroundColor: const Color(0xFF0E1712), indicatorColor: green.withOpacity(.15),
      selectedIndex: selectedNav, onDestinationSelected: (v) => setState(() => selectedNav = v),
      destinations: const [
        NavigationDestination(icon: Icon(Icons.grid_view), label: 'Explorar'),
        NavigationDestination(icon: Icon(Icons.trending_up), label: 'Em alta'),
        NavigationDestination(icon: Icon(Icons.favorite), label: 'Favoritos'),
      ]),
  );

  void _showDetails(ModEntry mod) {
    showDialog(context: context, builder: (ctx) => AlertDialog(
      backgroundColor: panel, title: Text(mod.name, style: const TextStyle(fontWeight: FontWeight.w900)),
      content: Column(mainAxisSize: MainAxisSize.min, crossAxisAlignment: CrossAxisAlignment.start, children: [
        Text(mod.description, style: const TextStyle(color: muted)),
        const SizedBox(height: 14),
        Text('Criador: ${mod.creator}'), Text('Fonte: ${mod.source}'),
        const SizedBox(height: 8),
        const Text('Esta entrada é demonstrativa. A integração real com a fonte será adicionada na próxima etapa.', style: TextStyle(color: green, fontSize: 11)),
      ]),
      actions: [TextButton(onPressed: () => Navigator.pop(ctx), child: const Text('Fechar'))],
    ));
  }
}

class ModSearchDelegate extends SearchDelegate<String> {
  final ValueChanged<String> onSearch;
  ModSearchDelegate(this.onSearch);
  @override
  List<Widget>? buildActions(BuildContext context) => [IconButton(onPressed: () => query = '', icon: const Icon(Icons.clear))];
  @override
  Widget? buildLeading(BuildContext context) => IconButton(onPressed: () => close(context, ''), icon: const Icon(Icons.arrow_back));
  @override
  Widget buildResults(BuildContext context) { onSearch(query); close(context, query); return const SizedBox.shrink(); }
  @override
  Widget buildSuggestions(BuildContext context) => const Center(child: Text('Pesquise pelo nome de um mod ou criador.'));
}
