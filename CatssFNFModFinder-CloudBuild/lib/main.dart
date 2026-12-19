import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:flutter/material.dart';
import 'package:http/http.dart' as http;
import 'package:html/parser.dart' as html_parser;
import 'package:path_provider/path_provider.dart';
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
    title: 'Catss FNF Mod Finder', debugShowCheckedModeBanner: false,
    theme: ThemeData(brightness: Brightness.dark, scaffoldBackgroundColor: bg,
      colorScheme: ColorScheme.fromSeed(seedColor: green, brightness: Brightness.dark),
      useMaterial3: true, fontFamily: 'Arial'),
    home: const FinderHome(),
  );
}

class ModEntry {
  final String id, name, creator, source, description, url;
  final String? imageUrl, downloadUrl, sourceId;
  const ModEntry({required this.id, required this.name, required this.creator,
    required this.source, required this.description, required this.url,
    this.imageUrl, this.downloadUrl, this.sourceId});
}

class ModSearchService {
  static final http.Client _client = http.Client();
  static const _headers = {'User-Agent': 'CatssFNFModFinder/0.2 (community mod discovery app)', 'Accept': 'application/json,text/html,*/*'};

  static Future<List<ModEntry>> search(String query) async {
    final tasks = await Future.wait([
      _searchGameBanana(query).catchError((_) => <ModEntry>[]),
      _searchGitHub(query).catchError((_) => <ModEntry>[]),
      _searchItch(query).catchError((_) => <ModEntry>[]),
      _searchGameJolt(query).catchError((_) => <ModEntry>[]),
    ]);
    final all = tasks.expand((e) => e).toList();
    final seen = <String>{};
    return all.where((m) => seen.add(m.url)).toList();
  }

  static Future<List<ModEntry>> _searchGameBanana(String q) async {
    final uri = Uri.https('gamebanana.com', '/apiv11/Util/Search/Results', {
      '_sSearchString': q, '_sModelName': 'Mod', '_nPage': '1', '_nPerpage': '20',
    });
    final res = await _client.get(uri, headers: _headers).timeout(const Duration(seconds: 18));
    if (res.statusCode != 200) return [];
    final decoded = jsonDecode(res.body);
    final list = _findList(decoded);
    return list.map((raw) {
      final m = raw is Map ? raw : <String, dynamic>{};
      final id = '${m['_idRow'] ?? m['id'] ?? m['idRow'] ?? ''}';
      final name = '${m['_sName'] ?? m['name'] ?? m['title'] ?? 'FNF Mod'}';
      final profile = '${m['_sProfileUrl'] ?? m['url'] ?? (id.isNotEmpty ? 'https://gamebanana.com/mods/$id' : 'https://gamebanana.com') }';
      final preview = _findImage(m);
      return ModEntry(id: 'gb-$id-${name.hashCode}', name: name, creator: _findCreator(m), source: 'GameBanana',
        description: _plain('${m['_sDescription'] ?? m['description'] ?? 'Mod publicado no GameBanana.'}'),
        url: _absolute(profile, 'https://gamebanana.com'), imageUrl: preview,
        downloadUrl: _extractDownload(m), sourceId: id.isEmpty ? null : id);
    }).where((m) => m.name.trim().isNotEmpty).toList();
  }

  static List<dynamic> _findList(dynamic value) {
    if (value is List) return value;
    if (value is Map) {
      for (final key in ['_aRecords', '_aItems', 'records', 'items', 'results', 'data']) {
        if (value[key] is List) return value[key] as List;
        if (value[key] is Map) {
          final nested = _findList(value[key]); if (nested.isNotEmpty) return nested;
        }
      }
      for (final v in value.values) { if (v is List && v.isNotEmpty && v.first is Map) return v; }
    }
    return [];
  }

  static String? _extractDownload(Map m) {
    for (final key in ['_sDownloadUrl', 'download_url', 'downloadUrl']) {
      final value = m[key];
      if (value is String && value.startsWith('http')) return value;
    }
    final files = m['_aFiles'] ?? m['files'];
    if (files is List && files.isNotEmpty && files.first is Map) {
      final file = files.first as Map;
      for (final key in ['_sDownloadUrl', 'download_url', 'url']) {
        final value = file[key];
        if (value is String && value.startsWith('http')) return value;
      }
      final fileId = file['_idRow'] ?? file['id'];
      if (fileId != null) return 'https://gamebanana.com/dl/$fileId';
    }
    return null;
  }

  static Future<String?> gameBananaFileUrl(String submissionId) async {
    final uri = Uri.https('gamebanana.com', '/apiv11/Mod/$submissionId/ProfilePage');
    final res = await _client.get(uri, headers: _headers).timeout(const Duration(seconds: 18));
    if (res.statusCode != 200) return null;
    final decoded = jsonDecode(res.body);
    final file = _findFileMap(decoded);
    if (file == null) return null;
    final direct = file['_sDownloadUrl'] ?? file['download_url'] ?? file['url'];
    if (direct is String && direct.startsWith('http')) return direct;
    final id = file['_idRow'] ?? file['id'];
    return id == null ? null : 'https://gamebanana.com/dl/$id';
  }

  static Map? _findFileMap(dynamic value) {
    if (value is Map) {
      final files = value['_aFiles'] ?? value['files'];
      if (files is List && files.isNotEmpty && files.first is Map) return files.first as Map;
      for (final child in value.values) { final found = _findFileMap(child); if (found != null) return found; }
    } else if (value is List) {
      for (final child in value) { final found = _findFileMap(child); if (found != null) return found; }
    }
    return null;
  }

  static String _findCreator(Map m) {
    final author = m['_aSubmitter'] ?? m['author'] ?? m['creator'];
    if (author is Map) return '${author['_sName'] ?? author['name'] ?? 'Comunidade'}';
    return '$author'.replaceAll('null', 'Comunidade');
  }

  static String? _findImage(Map m) {
    for (final k in ['_sPreviewUrl', '_sImageUrl', 'image', 'thumbnail', 'cover_url']) {
      final v = m[k]; if (v is String && v.startsWith('http')) return v;
    }
    final media = m['_aPreviewMedia'] ?? m['preview'];
    if (media is Map) {
      for (final v in media.values) { if (v is String && v.startsWith('http')) return v; if (v is Map) { final x = v['_sFile']; if (x is String) return _absolute(x, 'https://images.gamebanana.com'); } }
    }
    return null;
  }

  static Future<List<ModEntry>> _searchGitHub(String q) async {
    final uri = Uri.https('api.github.com', '/search/repositories', {'q': '$q Friday Night Funkin mod', 'per_page': '12', 'sort': 'stars'});
    final res = await _client.get(uri, headers: {..._headers, 'Accept': 'application/vnd.github+json'}).timeout(const Duration(seconds: 18));
    if (res.statusCode != 200) return [];
    final data = jsonDecode(res.body) as Map<String, dynamic>;
    final items = (data['items'] as List? ?? []);
    return items.map((e) {
      final m = e as Map<String, dynamic>;
      final name = '${m['name'] ?? 'GitHub project'}';
      return ModEntry(id: 'gh-${m['id']}', name: name, creator: '${(m['owner'] as Map?)?['login'] ?? 'GitHub user'}',
        source: 'GitHub', description: _plain('${m['description'] ?? 'Repositório relacionado a Friday Night Funkin.'}'),
        url: '${m['html_url']}', imageUrl: null, downloadUrl: '${m['zipball_url'] ?? ''}'.isEmpty ? null : '${m['zipball_url']}');
    }).toList();
  }

  static Future<List<ModEntry>> _searchItch(String q) async {
    final uri = Uri.https('itch.io', '/search', {'q': '$q Friday Night Funkin'});
    final res = await _client.get(uri, headers: _headers).timeout(const Duration(seconds: 18));
    if (res.statusCode != 200) return [];
    final doc = html_parser.parse(res.body);
    final out = <ModEntry>[];
    for (final cell in doc.querySelectorAll('.game_cell, .game_cell_data')) {
      final a = cell.querySelector('a.title, .game_title a, a[href*="/games/"]');
      final href = a?.attributes['href'];
      final name = a?.text.trim() ?? '';
      if (href == null || name.isEmpty) continue;
      final image = cell.querySelector('img')?.attributes['src'];
      out.add(ModEntry(id: 'itch-${href.hashCode}', name: name, creator: 'itch.io creator', source: 'itch.io',
        description: 'Resultado encontrado na busca do itch.io.', url: _absolute(href, 'https://itch.io'), imageUrl: image,
        downloadUrl: null));
      if (out.length >= 12) break;
    }
    return out;
  }

  static Future<List<ModEntry>> _searchGameJolt(String q) async {
    // Game Jolt does not expose a public catalogue-search endpoint in its documented Game API.
    // Use the public site search HTML as a best-effort discovery connector.
    final uri = Uri.https('html.duckduckgo.com', '/html/', {'q': 'site:gamejolt.com/games "$q" Friday Night Funkin'});
    final res = await _client.get(uri, headers: _headers).timeout(const Duration(seconds: 18));
    if (res.statusCode != 200) return [];
    final doc = html_parser.parse(res.body);
    final out = <ModEntry>[];
    final seen = <String>{};
    for (final a in doc.querySelectorAll('a.result__a')) {
      var href = a.attributes['href'] ?? '';
      final name = a.text.trim().replaceAll(RegExp(r'\s+'), ' ');
      if (href.contains('uddg=')) { try { href = Uri.parse(href).queryParameters['uddg'] ?? href; } catch (_) {} }
      if (href.isEmpty || name.length < 3 || !seen.add(href)) continue;
      if (href.contains('gamejolt.com/games/')) {
        out.add(ModEntry(id: 'gj-${href.hashCode}', name: name, creator: 'Game Jolt creator', source: 'Game Jolt',
          description: 'Resultado encontrado na busca pública do Game Jolt.', url: _absolute(href, 'https://gamejolt.com')));
      }
      if (out.length >= 12) break;
    }
    return out;
  }

  static String _absolute(String url, String base) {
    if (url.startsWith('http')) return url;
    return Uri.parse(base).resolve(url).toString();
  }
  static String _plain(String s) => html_parser.parse(s).body?.text.trim() ?? s;

  static Future<String> download(ModEntry mod) async {
    final url = mod.downloadUrl;
    if (url == null || url.isEmpty) throw Exception('Esta fonte não forneceu um link de download direto. Abra a página original do mod.');
    final uri = Uri.parse(url);
    final host = uri.host.toLowerCase();
    final allowed = host == 'github.com' || host == 'codeload.github.com' || host == 'gamebanana.com' || host.endsWith('.gamebanana.com');
    if (!allowed) throw Exception('O domínio do arquivo não está na lista permitida para downloads.');
    final response = await _client.send(http.Request('GET', uri)..headers.addAll(_headers)).timeout(const Duration(seconds: 25));
    if (response.statusCode < 200 || response.statusCode >= 400) throw Exception('O servidor respondeu HTTP ${response.statusCode}.');
    final dir = await getApplicationDocumentsDirectory();
    final folder = Directory('${dir.path}${Platform.pathSeparator}CatssDownloads');
    await folder.create(recursive: true);
    final safe = mod.name.replaceAll(RegExp(r'[^a-zA-Z0-9 _-]'), '').trim().replaceAll(' ', '_');
    final ext = _extension(response.headers['content-type'], uri.path);
    final file = File('${folder.path}${Platform.pathSeparator}${safe.isEmpty ? 'fnf_mod' : safe}$ext');
    final sink = file.openWrite();
    await response.stream.pipe(sink);
    return file.path;
  }

  static String _extension(String? mime, String path) {
    final last = path.split('/').last;
    if (last.contains('.') && last.split('.').last.length <= 5) return '.${last.split('.').last.split('?').first}';
    if (mime?.contains('zip') == true) return '.zip';
    if (mime?.contains('7z') == true) return '.7z';
    if (mime?.contains('rar') == true) return '.rar';
    return '.download';
  }
}

class FinderHome extends StatefulWidget {
  const FinderHome({super.key});
  @override
  State<FinderHome> createState() => _FinderHomeState();
}

class _FinderHomeState extends State<FinderHome> {
  int selectedNav = 0;
  String query = '';
  String sourceFilter = 'Todas';
  final Set<String> favorites = {};
  final TextEditingController searchController = TextEditingController();
  List<ModEntry> results = [];
  bool loading = false;
  String? error;
  int requestId = 0;

  @override
  void dispose() { searchController.dispose(); super.dispose(); }

  Future<void> search([String? value]) async {
    final q = (value ?? searchController.text).trim();
    if (q.isEmpty) { setState(() { results = []; error = null; }); return; }
    final id = ++requestId;
    setState(() { query = q; loading = true; error = null; results = []; selectedNav = 0; });
    try {
      final found = await ModSearchService.search(q);
      if (!mounted || id != requestId) return;
      setState(() { results = found; loading = false; if (found.isEmpty) error = 'Nenhum resultado foi retornado. Tente outro termo ou abra a busca da plataforma.'; });
    } catch (e) {
      if (!mounted || id != requestId) return;
      setState(() { loading = false; error = 'Não foi possível pesquisar agora. Verifique sua conexão e tente novamente.\n$e'; });
    }
  }

  List<ModEntry> get visible {
    var list = selectedNav == 2 ? results.where((m) => favorites.contains(m.id)).toList() : results;
    if (sourceFilter != 'Todas') list = list.where((m) => m.source == sourceFilter).toList();
    return list;
  }

  @override
  Widget build(BuildContext context) => LayoutBuilder(builder: (context, constraints) {
    final compact = constraints.maxWidth < 760;
    return Scaffold(body: SafeArea(child: Row(children: [
      if (!compact) _sidebar(),
      Expanded(child: Column(children: [
        _topBar(compact), Expanded(child: _content(compact)), if (compact) _bottomNav(),
      ])),
    ])));
  });

  Widget _brand() => Row(children: [
    Container(width: 42, height: 42, decoration: BoxDecoration(color: green, borderRadius: BorderRadius.circular(13)), child: const Icon(Icons.music_note_rounded, color: Color(0xFF07130C), size: 27)),
    const SizedBox(width: 10), const Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
      Text('CATSS', style: TextStyle(fontSize: 18, fontWeight: FontWeight.w900, letterSpacing: 2)),
      Text('FNF MOD FINDER', style: TextStyle(color: green, fontSize: 9, letterSpacing: 1.5, fontWeight: FontWeight.bold)),
    ])),
  ]);

  Widget _sidebar() => Container(width: 238, color: const Color(0xFF0E1712), padding: const EdgeInsets.fromLTRB(18, 22, 14, 18), child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
    _brand(), const SizedBox(height: 38), const Text('BIBLIOTECA', style: TextStyle(color: muted, fontSize: 10, letterSpacing: 2, fontWeight: FontWeight.bold)), const SizedBox(height: 12),
    _navItem(Icons.search, 'Explorar', 0), _navItem(Icons.favorite_rounded, 'Favoritos', 2), const Spacer(),
    Container(padding: const EdgeInsets.all(13), decoration: BoxDecoration(color: panel, borderRadius: BorderRadius.circular(14), border: Border.all(color: green.withOpacity(.18))), child: const Column(crossAxisAlignment: CrossAxisAlignment.start, children: [Icon(Icons.cloud_done, color: green), SizedBox(height: 8), Text('BUSCA ONLINE', style: TextStyle(fontWeight: FontWeight.w900, letterSpacing: 1)), SizedBox(height: 4), Text('GameBanana • itch.io • Game Jolt • GitHub', style: TextStyle(color: muted, fontSize: 10))])),
  ]));

  Widget _navItem(IconData icon, String label, int index) {
    final active = selectedNav == index;
    return Padding(padding: const EdgeInsets.only(bottom: 5), child: InkWell(borderRadius: BorderRadius.circular(11), onTap: () => setState(() => selectedNav = index), child: Container(padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 12), decoration: BoxDecoration(color: active ? green.withOpacity(.13) : Colors.transparent, borderRadius: BorderRadius.circular(11), border: Border.all(color: active ? green.withOpacity(.28) : Colors.transparent)), child: Row(children: [Icon(icon, size: 18, color: active ? green : muted), const SizedBox(width: 12), Text(label, style: TextStyle(color: active ? Colors.white : muted, fontWeight: active ? FontWeight.bold : FontWeight.w500))]))));
  }

  Widget _searchField({required bool compact}) => SizedBox(
    width: compact ? double.infinity : 390,
    height: 43,
    child: TextField(
      controller: searchController,
      textInputAction: TextInputAction.search,
      onSubmitted: search,
      style: const TextStyle(fontSize: 13),
      decoration: InputDecoration(
        hintText: 'Pesquisar qualquer mod de FNF...',
        hintStyle: const TextStyle(color: muted, fontSize: 12),
        prefixIcon: const Icon(Icons.search, color: green),
        suffixIcon: IconButton(onPressed: () => search(), icon: const Icon(Icons.arrow_forward, color: green)),
        filled: true, fillColor: panel,
        contentPadding: const EdgeInsets.symmetric(vertical: 0),
        border: OutlineInputBorder(borderRadius: BorderRadius.circular(12), borderSide: const BorderSide(color: Color(0xFF26382D))),
        enabledBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(12), borderSide: const BorderSide(color: Color(0xFF26382D))),
      ),
    ),
  );

  Widget _topBar(bool compact) => Container(
    padding: EdgeInsets.fromLTRB(compact ? 16 : 28, 15, compact ? 16 : 28, 14),
    decoration: const BoxDecoration(border: Border(bottom: BorderSide(color: Color(0xFF1C2B22)))),
    child: compact
      ? Column(children: [_brand(), const SizedBox(height: 12), _searchField(compact: true)])
      : Row(children: [
          const Text('BUSCA GLOBAL DE MODS', style: TextStyle(color: muted, fontSize: 11, letterSpacing: 1.6, fontWeight: FontWeight.bold)),
          const Spacer(),
          _searchField(compact: false),
        ]),
  );

  Widget _content(bool compact) => SingleChildScrollView(padding: EdgeInsets.all(compact ? 16 : 28), child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
    Container(width: double.infinity, padding: EdgeInsets.all(compact ? 19 : 27), decoration: BoxDecoration(gradient: const LinearGradient(colors: [Color(0xFF1A4932), Color(0xFF10251A), Color(0xFF142019)]), borderRadius: BorderRadius.circular(20), border: Border.all(color: green.withOpacity(.24))), child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
      Container(padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5), decoration: BoxDecoration(color: green.withOpacity(.15), borderRadius: BorderRadius.circular(30)), child: const Text('CATÁLOGO ONLINE • VÁRIAS FONTES', style: TextStyle(color: green, fontSize: 9, letterSpacing: 1.4, fontWeight: FontWeight.bold))),
      const SizedBox(height: 15), Text(selectedNav == 2 ? 'SEUS FAVORITOS.' : 'ENCONTRE SEU\nPRÓXIMO MOD.', style: TextStyle(fontSize: compact ? 25 : 34, height: 1.05, fontWeight: FontWeight.w900, letterSpacing: -1)),
      const SizedBox(height: 9), const Text('Pesquise uma vez e procure em várias comunidades.', style: TextStyle(color: Color(0xFFB6CDBD), fontSize: 12)),
      const SizedBox(height: 14), const Wrap(spacing: 7, runSpacing: 7, children: [SourcePill('GameBanana'), SourcePill('Game Jolt'), SourcePill('itch.io'), SourcePill('GitHub')]),
    ])),
    const SizedBox(height: 25),
    Row(children: [Text(selectedNav == 2 ? 'FAVORITOS' : 'RESULTADOS DA PESQUISA', style: const TextStyle(fontSize: 14, fontWeight: FontWeight.w900, letterSpacing: 1.2)), const Spacer(), Text('${visible.length} itens', style: const TextStyle(color: muted, fontSize: 11))]),
    const SizedBox(height: 12),
    SingleChildScrollView(scrollDirection: Axis.horizontal, child: Row(children: [for (final s in ['Todas', 'GameBanana', 'Game Jolt', 'itch.io', 'GitHub']) Padding(padding: const EdgeInsets.only(right: 7), child: ChoiceChip(label: Text(s), selected: sourceFilter == s, onSelected: (_) => setState(() => sourceFilter = s), selectedColor: green.withOpacity(.2), backgroundColor: panel, side: BorderSide(color: sourceFilter == s ? green.withOpacity(.5) : const Color(0xFF26382D)), labelStyle: TextStyle(color: sourceFilter == s ? green : muted, fontSize: 10, fontWeight: FontWeight.bold)))])),
    const SizedBox(height: 14),
    if (loading) const Padding(padding: EdgeInsets.all(35), child: Center(child: Column(children: [CircularProgressIndicator(color: green), SizedBox(height: 12), Text('Pesquisando nas comunidades...', style: TextStyle(color: muted))])))
    else if (error != null) _message(Icons.info_outline, error!)
    else if (visible.isEmpty) _message(Icons.travel_explore, query.isEmpty ? 'Digite o nome de um mod na barra de pesquisa para começar.' : 'Nenhum resultado para este filtro. Tente outra fonte ou pesquisa.')
    else LayoutBuilder(builder: (context, box) {
      final cols = box.maxWidth > 1000 ? 3 : box.maxWidth > 620 ? 2 : 1;
      return GridView.builder(shrinkWrap: true, physics: const NeverScrollableScrollPhysics(), itemCount: visible.length, gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(crossAxisCount: cols, crossAxisSpacing: 12, mainAxisSpacing: 12, childAspectRatio: cols == 1 ? 3.0 : 1.55), itemBuilder: (_, i) => _modCard(visible[i]));
    }),
    const SizedBox(height: 20), const Center(child: Text('CATSS FNF MOD FINDER • BUSCA COMUNITÁRIA', style: TextStyle(color: Color(0xFF607568), fontSize: 9, letterSpacing: 1.3))),
  ]));

  Widget _message(IconData icon, String text) => Container(width: double.infinity, padding: const EdgeInsets.all(25), decoration: BoxDecoration(color: panel, borderRadius: BorderRadius.circular(15), border: Border.all(color: const Color(0xFF25372C))), child: Column(children: [Icon(icon, color: green, size: 30), const SizedBox(height: 10), Text(text, textAlign: TextAlign.center, style: const TextStyle(color: muted, height: 1.5, fontSize: 12)), if (query.isNotEmpty) TextButton(onPressed: () => search(), child: const Text('Tentar novamente', style: TextStyle(color: green))) ]));

  Widget _modCard(ModEntry mod) {
    final fav = favorites.contains(mod.id);
    return Container(decoration: BoxDecoration(color: panel, borderRadius: BorderRadius.circular(15), border: Border.all(color: const Color(0xFF25372C))), child: InkWell(borderRadius: BorderRadius.circular(15), onTap: () => _details(mod), child: Padding(padding: const EdgeInsets.all(13), child: Row(children: [
      ClipRRect(borderRadius: BorderRadius.circular(10), child: SizedBox(width: 68, height: 68, child: mod.imageUrl == null ? Container(color: green.withOpacity(.12), child: const Icon(Icons.music_note, color: green, size: 30)) : Image.network(mod.imageUrl!, fit: BoxFit.cover, errorBuilder: (_, __, ___) => Container(color: green.withOpacity(.12), child: const Icon(Icons.music_note, color: green))))),
      const SizedBox(width: 12), Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, mainAxisAlignment: MainAxisAlignment.center, children: [Text(mod.name, maxLines: 1, overflow: TextOverflow.ellipsis, style: const TextStyle(fontWeight: FontWeight.w900, fontSize: 13)), const SizedBox(height: 4), Text(mod.creator, maxLines: 1, overflow: TextOverflow.ellipsis, style: const TextStyle(color: muted, fontSize: 10)), const SizedBox(height: 7), Wrap(spacing: 5, children: [SourcePill(mod.source)])])),
      Column(mainAxisAlignment: MainAxisAlignment.center, children: [IconButton(visualDensity: VisualDensity.compact, onPressed: () => setState(() => fav ? favorites.remove(mod.id) : favorites.add(mod.id)), icon: Icon(fav ? Icons.favorite : Icons.favorite_border, color: fav ? green : muted, size: 18)), const Icon(Icons.chevron_right, color: green, size: 18)]),
    ]))));
  }

  Future<void> _details(ModEntry mod) async {
    String? directUrl = mod.downloadUrl;
    if (directUrl == null && mod.source == 'GameBanana' && mod.sourceId != null) {
      try { directUrl = await ModSearchService.gameBananaFileUrl(mod.sourceId!); } catch (_) {}
    }
    if (!mounted) return;
    final downloadable = directUrl != null;
    final readyMod = ModEntry(id: mod.id, name: mod.name, creator: mod.creator, source: mod.source,
      description: mod.description, url: mod.url, imageUrl: mod.imageUrl, downloadUrl: directUrl, sourceId: mod.sourceId);
    showDialog(context: context, builder: (ctx) => AlertDialog(backgroundColor: panel, title: Text(mod.name, style: const TextStyle(fontWeight: FontWeight.w900)), content: SingleChildScrollView(child: Column(mainAxisSize: MainAxisSize.min, crossAxisAlignment: CrossAxisAlignment.start, children: [Text(mod.description, style: const TextStyle(color: muted, height: 1.4)), const SizedBox(height: 12), Text('Criador: ${mod.creator}'), Text('Fonte: ${mod.source}'), const SizedBox(height: 8), Text(downloadable ? 'Arquivo de download localizado.' : 'Esta publicação não expõe um link direto de arquivo. Você pode baixar pela página original.', style: const TextStyle(color: green, fontSize: 11))])), actions: [TextButton(onPressed: () async { Navigator.pop(ctx); await launchUrl(Uri.parse(mod.url), mode: LaunchMode.externalApplication); }, child: const Text('Abrir página original')), if (downloadable) FilledButton(onPressed: () async { Navigator.pop(ctx); await _download(readyMod); }, style: FilledButton.styleFrom(backgroundColor: green, foregroundColor: bg), child: const Text('Baixar mod'))]));
  }

  Future<void> _download(ModEntry mod) async {
    if (mod.downloadUrl == null) { _snack('Esta plataforma não disponibilizou um link direto. Abra a página original.'); return; }
    _snack('Baixando ${mod.name}...');
    try { final path = await ModSearchService.download(mod); if (mounted) _snack('Download concluído: $path'); }
    catch (e) { if (mounted) _snack('Não foi possível baixar: ${e.toString().replaceFirst('Exception: ', '')}'); }
  }

  void _snack(String text) { ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(text), backgroundColor: panel2, duration: const Duration(seconds: 5))); }
  Widget _bottomNav() => NavigationBar(backgroundColor: const Color(0xFF0E1712), indicatorColor: green.withOpacity(.15), selectedIndex: selectedNav == 2 ? 1 : 0, onDestinationSelected: (v) => setState(() => selectedNav = v == 1 ? 2 : 0), destinations: const [NavigationDestination(icon: Icon(Icons.search), label: 'Explorar'), NavigationDestination(icon: Icon(Icons.favorite), label: 'Favoritos')]);
}

class SourcePill extends StatelessWidget {
  final String label; const SourcePill(this.label, {super.key});
  @override
  Widget build(BuildContext context) => Container(padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 4), decoration: BoxDecoration(color: green.withOpacity(.10), borderRadius: BorderRadius.circular(5), border: Border.all(color: green.withOpacity(.18))), child: Text(label, style: const TextStyle(color: green, fontSize: 9, fontWeight: FontWeight.bold)));
}
