import 'package:flutter/material.dart';
import 'package:geolocator/geolocator.dart' show Position;

import 'common.dart';
import 'geo.dart';
import 'main.dart' show kBg, kCard;
import 'request_page.dart';
import 'worker_map.dart';

class CustomerHome extends StatefulWidget {
  final String name;
  const CustomerHome({super.key, required this.name});

  @override
  State<CustomerHome> createState() => _CustomerHomeState();
}

class _CustomerHomeState extends State<CustomerHome> {
  bool loading = true;
  String? error;
  List<Map<String, dynamic>> workers = [];
  Map<String, String> names = {};
  Map<String, String> profNames = {};
  Map<String, String> stateNames = {};
  Map<String, List<String>> statesMap = {};
  List<String> professions = [];
  Map<String, double> avg = {};
  Map<String, int> cnt = {};

  String q = '';
  String prof = '';
  String? state;
  String? city;
  bool onlyAvail = false;
  bool nearest = false;
  bool mapView = false;
  Position? me;

  String t(dynamic v) => v == null ? '' : v.toString();

  String wName(Map<String, dynamic> w) {
    final n = names[t(w['id'])] ?? '';
    return n.isNotEmpty ? n : 'حرفي';
  }

  String wProf(Map<String, dynamic> w) {
    final n = t(w['profession']);
    return n.isNotEmpty ? n : (profNames[t(w['profession_id'])] ?? '');
  }

  String wState(Map<String, dynamic> w) {
    final n = t(w['state']);
    return n.isNotEmpty ? n : (stateNames[t(w['state_id'])] ?? '');
  }

  String wPlace(Map<String, dynamic> w) =>
      [wState(w), t(w['city'])].where((e) => e.isNotEmpty).join('، ');

  String av(Map<String, dynamic> w) =>
      t(w['availability']).isEmpty ? 'available' : t(w['availability']);

  double? distOf(Map<String, dynamic> w) {
    final p = me;
    if (p == null) return null;
    final la = (w['lat'] as num?)?.toDouble();
    final ln = (w['lng'] as num?)?.toDouble();
    if (la == null || ln == null) return null;
    return distanceKm(p.latitude, p.longitude, la, ln);
  }

  @override
  void initState() {
    super.initState();
    load();
  }

  Future<void> load() async {
    setState(() {
      loading = true;
      error = null;
    });
    try {
      final ws = await sb
          .from('workers')
          .select()
          .eq('verification_status', 'approved');
      workers = List<Map<String, dynamic>>.from(ws);
    } catch (_) {
      error = 'تعذر تحميل الحرفيين، تأكد من الإنترنت';
    }
    try {
      final ids = workers.map((w) => t(w['id'])).toList();
      if (ids.isNotEmpty) {
        final ps = await sb
            .from('profiles')
            .select('id, full_name')
            .inFilter('id', ids);
        names = {for (final p in ps) t(p['id']): t(p['full_name'])};
      }
    } catch (_) {}
    try {
      final ps = await sb
          .from('professions')
          .select('id, name')
          .eq('active', true)
          .order('name');
      profNames = {for (final p in ps) t(p['id']): t(p['name'])};
      professions = profNames.values.toList();
    } catch (_) {}
    try {
      final ss = await sb
          .from('states')
          .select('id, name, cities')
          .eq('active', true)
          .order('name');
      stateNames = {for (final s in ss) t(s['id']): t(s['name'])};
      statesMap = {
        for (final s in ss)
          t(s['name']):
              (s['cities'] as List? ?? []).map((e) => e.toString()).toList()
      };
    } catch (_) {}
    try {
      final rs = await sb.from('ratings').select('worker_id, stars');
      final sum = <String, double>{};
      final n = <String, int>{};
      for (final r in rs) {
        final id = t(r['worker_id']);
        sum[id] = (sum[id] ?? 0) + ((r['stars'] as num?)?.toDouble() ?? 0);
        n[id] = (n[id] ?? 0) + 1;
      }
      avg = {for (final k in sum.keys) k: sum[k]! / n[k]!};
      cnt = n;
    } catch (_) {}
    if (mounted) setState(() => loading = false);
  }

  List<Map<String, dynamic>> get shown {
    final list = workers.where((w) {
      if (onlyAvail && av(w) != 'available') return false;
      if (prof.isNotEmpty && wProf(w) != prof) return false;
      if (state != null && wState(w) != state) return false;
      if (city != null && t(w['city']) != city) return false;
      final s = q.trim();
      if (s.isNotEmpty) {
        final hay = '${wName(w)} ${wProf(w)} ${wState(w)} ${t(w['city'])}';
        if (!hay.contains(s)) return false;
      }
      return true;
    }).toList();
    int rank(Map<String, dynamic> w) {
      final a = av(w);
      return a == 'available' ? 0 : (a == 'busy' ? 1 : 2);
    }

    list.sort((a, b) {
      if (nearest && me != null) {
        final da = distOf(a);
        final db = distOf(b);
        if (da != null && db != null) return da.compareTo(db);
        if (da != null) return -1;
        if (db != null) return 1;
      }
      final r = rank(a).compareTo(rank(b));
      if (r != 0) return r;
      return (avg[t(b['id'])] ?? 0).compareTo(avg[t(a['id'])] ?? 0);
    });
    return list;
  }

  List<WorkerPin> pinsOf(List<Map<String, dynamic>> list) {
    final out = <WorkerPin>[];
    for (final w in list) {
      final la = (w['lat'] as num?)?.toDouble();
      final ln = (w['lng'] as num?)?.toDouble();
      if (la == null || ln == null) continue;
      out.add(WorkerPin(
        id: t(w['id']),
        name: wName(w),
        job: wProf(w),
        place: wPlace(w),
        availability: av(w),
        lat: la,
        lng: ln,
        km: distOf(w),
      ));
    }
    return out;
  }

  void clearFilters() {
    setState(() {
      q = '';
      prof = '';
      state = null;
      city = null;
      onlyAvail = false;
      nearest = false;
    });
  }

  Future<void> toggleNearest(bool v) async {
    if (!v) {
      setState(() => nearest = false);
      return;
    }
    final p = await getPosition(context);
    if (p == null || !mounted) return;
    setState(() {
      me = p;
      nearest = true;
    });
  }

  Widget dot(String a) {
    final c = a == 'available'
        ? Colors.greenAccent
        : (a == 'busy' ? Colors.orangeAccent : Colors.grey);
    final label = a == 'available'
        ? 'متاح الآن'
        : (a == 'busy' ? 'مشغول' : 'غير متاح');
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Icon(Icons.circle, size: 10, color: c),
        const SizedBox(width: 4),
        Text(label, style: TextStyle(color: c, fontSize: 12)),
      ],
    );
  }

  Widget card(Map<String, dynamic> w) {
    final id = t(w['id']);
    final photo = t(w['photo_url']);
    final place = wPlace(w);
    final bio = t(w['bio']);
    final km = nearest ? distOf(w) : null;
    return Container(
      margin: const EdgeInsets.only(bottom: 12),
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
          color: kCard,
          borderRadius: BorderRadius.circular(20),
          border: Border.all(color: Colors.white12)),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              CircleAvatar(
                radius: 30,
                backgroundColor: Colors.white,
                backgroundImage: photo.isEmpty ? null : NetworkImage(photo),
                child: photo.isEmpty
                    ? const Icon(Icons.person, color: Colors.black26)
                    : null,
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(wName(w),
                        style: const TextStyle(
                            fontSize: 17, fontWeight: FontWeight.bold)),
                    if (wProf(w).isNotEmpty)
                      Text(wProf(w),
                          style: const TextStyle(color: Color(0xFF6FCBB4))),
                    if (place.isNotEmpty)
                      Text(place,
                          style: const TextStyle(color: Colors.white60)),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: 8),
          Row(
            children: [
              dot(av(w)),
              if (km != null) ...[
                const SizedBox(width: 12),
                const Icon(Icons.near_me_outlined,
                    size: 14, color: Colors.white60),
                const SizedBox(width: 4),
                Text(kmLabel(km),
                    style:
                        const TextStyle(color: Colors.white60, fontSize: 12)),
              ],
              const Spacer(),
              const Icon(Icons.star, color: Colors.amber, size: 16),
              const SizedBox(width: 4),
              Text((cnt[id] ?? 0) == 0
                  ? 'جديد'
                  : (avg[id] ?? 0).toStringAsFixed(1)),
            ],
          ),
          if (bio.isNotEmpty)
            Padding(
              padding: const EdgeInsets.only(top: 6),
              child: Text(bio,
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(color: Colors.white70)),
            ),
          const SizedBox(height: 12),
          FilledButton.icon(
            onPressed: () => Navigator.push(
              context,
              MaterialPageRoute(
                builder: (_) => RequestPage(
                  workerId: id,
                  name: wName(w),
                  job: wProf(w),
                  place: place,
                ),
              ),
            ),
            icon: const Icon(Icons.send_outlined),
            label: const Text('اطلب الخدمة'),
          ),
        ],
      ),
    );
  }

  Widget header() {
    final cities =
        state == null ? <String>[] : (statesMap[state] ?? <String>[]);
    return Padding(
      padding: const EdgeInsets.fromLTRB(14, 8, 14, 4),
      child: Column(
        children: [
          TextField(
            onChanged: (v) => setState(() => q = v),
            decoration: InputDecoration(
              hintText: 'ابحث بالاسم أو المهنة أو المدينة',
              prefixIcon: const Icon(Icons.search),
              isDense: true,
              filled: true,
              fillColor: kCard,
              border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(22),
                  borderSide: BorderSide.none),
            ),
          ),
          const SizedBox(height: 8),
          Row(
            children: [
              Expanded(
                child: pick(
                  'الولاية',
                  state ?? '',
                  [
                    const DropdownMenuItem<String>(
                        value: '', child: Text('كل الولايات')),
                    for (final s in statesMap.keys)
                      DropdownMenuItem<String>(value: s, child: Text(s)),
                  ],
                  (v) => setState(() {
                    state = (v == null || v.isEmpty) ? null : v;
                    city = null;
                  }),
                ),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: pick(
                  'المدينة',
                  city ?? '',
                  [
                    const DropdownMenuItem<String>(
                        value: '', child: Text('كل المدن')),
                    for (final c in cities)
                      DropdownMenuItem<String>(value: c, child: Text(c)),
                  ],
                  (v) => setState(() => city = (v == null || v.isEmpty) ? null : v),
                ),
              ),
            ],
          ),
          const SizedBox(height: 8),
          Wrap(
            spacing: 8,
            runSpacing: 4,
            children: [
              FilterChip(
                label: const Text('الأقرب إليّ'),
                avatar: const Icon(Icons.near_me_outlined, size: 18),
                selected: nearest,
                onSelected: toggleNearest,
              ),
              FilterChip(
                label: const Text('المتاحون الآن'),
                selected: onlyAvail,
                onSelected: (v) => setState(() => onlyAvail = v),
              ),
              FilterChip(
                label: const Text('الخريطة'),
                avatar: const Icon(Icons.map_outlined, size: 18),
                selected: mapView,
                onSelected: (v) => setState(() => mapView = v),
              ),
              ActionChip(label: const Text('مسح'), onPressed: clearFilters),
            ],
          ),
          const SizedBox(height: 6),
          SizedBox(
            height: 38,
            child: ListView(
              scrollDirection: Axis.horizontal,
              children: [
                Padding(
                  padding: const EdgeInsetsDirectional.only(end: 6),
                  child: ChoiceChip(
                    label: const Text('كل المهن'),
                    selected: prof.isEmpty,
                    showCheckmark: false,
                    onSelected: (_) => setState(() => prof = ''),
                  ),
                ),
                for (final p in professions)
                  Padding(
                    padding: const EdgeInsetsDirectional.only(end: 6),
                    child: ChoiceChip(
                      label: Text(p),
                      selected: prof == p,
                      showCheckmark: false,
                      onSelected: (_) => setState(() => prof = p),
                    ),
                  ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget listBody(List<Map<String, dynamic>> list) {
    return RefreshIndicator(
      onRefresh: load,
      child: ListView(
        padding: const EdgeInsets.all(14),
        children: [
          Text(
              nearest
                  ? '${list.length} حرفي (من الأقرب إليك)'
                  : '${list.length} حرفي',
              style: const TextStyle(fontWeight: FontWeight.bold)),
          const SizedBox(height: 8),
          if (list.isEmpty)
            const Padding(
              padding: EdgeInsets.all(30),
              child: Center(child: Text('لا يوجد حرفيون بهذه الفلاتر')),
            ),
          for (final w in list) card(w),
        ],
      ),
    );
  }

  Widget mapBody(List<Map<String, dynamic>> list) {
    final pins = pinsOf(list);
    final missing = list.length - pins.length;
    return Column(
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(14, 4, 14, 6),
          child: Row(
            children: [
              Expanded(
                child: Text(
                  missing > 0
                      ? '${pins.length} على الخريطة، و$missing لم يحدد موقعه (يظهر في القائمة فقط)'
                      : '${pins.length} حرفي على الخريطة',
                  style: const TextStyle(color: Colors.white60, fontSize: 12),
                ),
              ),
            ],
          ),
        ),
        Expanded(
          child: Padding(
            padding: const EdgeInsets.fromLTRB(12, 0, 12, 12),
            child: pins.isEmpty
                ? const Center(
                    child: Text('لا يوجد حرفيون بموقع محدد بهذه الفلاتر'))
                : WorkersMap(
                    pins: pins,
                    meLat: me?.latitude,
                    meLng: me?.longitude,
                  ),
          ),
        ),
      ],
    );
  }

  Widget body(List<Map<String, dynamic>> list) {
    if (loading) return const Center(child: CircularProgressIndicator());
    if (error != null) {
      return Center(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(error!, style: const TextStyle(color: Colors.redAccent)),
            const SizedBox(height: 10),
            FilledButton(onPressed: load, child: const Text('إعادة المحاولة')),
          ],
        ),
      );
    }
    return mapView ? mapBody(list) : listBody(list);
  }

  @override
  Widget build(BuildContext context) {
    final list = shown;
    return Scaffold(
      resizeToAvoidBottomInset: false,
      appBar: AppBar(
        title: Text('أقرب حرفي إليك، ${widget.name}'),
        backgroundColor: kBg,
      ),
      body: Column(
        children: [
          header(),
          Expanded(child: body(list)),
        ],
      ),
    );
  }
}
